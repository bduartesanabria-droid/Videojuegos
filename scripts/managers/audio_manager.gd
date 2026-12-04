extends Node

const MUSIC_PATHS := {
	&"menu": "res://assets/audio/music/menu.wav",
	&"forest": "res://assets/audio/music/forest.wav",
	&"deep_forest": "res://assets/audio/music/deep_forest.wav",
	&"cave": "res://assets/audio/music/cave.wav",
	&"swamp": "res://assets/audio/music/swamp.wav",
	&"boss": "res://assets/audio/music/boss.wav",
	&"victory": "res://assets/audio/music/victory.wav",
}

const SFX_PATHS := {
	&"jump": "res://assets/audio/sfx/jump.wav",
	&"coin": "res://assets/audio/sfx/coin.wav",
	&"crystal": "res://assets/audio/sfx/crystal.wav",
	&"shoot": "res://assets/audio/sfx/shoot.wav",
	&"damage": "res://assets/audio/sfx/damage.wav",
	&"enemy_defeat": "res://assets/audio/sfx/enemy_defeat.wav",
	&"chest": "res://assets/audio/sfx/chest.wav",
	&"checkpoint": "res://assets/audio/sfx/checkpoint.wav",
	&"ability": "res://assets/audio/sfx/ability.wav",
	&"portal": "res://assets/audio/sfx/portal.wav",
	&"boss_hit": "res://assets/audio/sfx/boss_hit.wav",
	&"boss_defeat": "res://assets/audio/sfx/boss_defeat.wav",
	&"ui_hover": "res://assets/audio/sfx/ui_hover.wav",
	&"ui_accept": "res://assets/audio/sfx/ui_accept.wav",
	&"pause": "res://assets/audio/sfx/pause.wav",
}

const SFX_POOL_SIZE := 12

var current_track: StringName = &""
var master_muted := false
var master_volume := 0.9
var music_volume := 0.55
var sfx_volume := 0.8
var music_ducked := false
var music_tracks: Dictionary = {}
var sound_effects: Dictionary = {}

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _last_played_msec: Dictionary = {}
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(&"Music")
	_ensure_bus(&"SFX")
	for track_name in MUSIC_PATHS:
		music_tracks[track_name] = load(MUSIC_PATHS[track_name])
	for sound_name in SFX_PATHS:
		sound_effects[sound_name] = load(SFX_PATHS[sound_name])
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	add_child(_music_player)
	for index in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SFX_%02d" % index
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)
	for track in music_tracks.values():
		var stream := track as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	set_master_volume(master_volume)
	set_music_volume(music_volume)
	set_sfx_volume(sfx_volume)


func play_music(track_name: StringName) -> void:
	if not music_tracks.has(track_name):
		push_warning("Pista de música desconocida: " + String(track_name))
		return
	if current_track == track_name and _music_player.playing:
		return
	current_track = track_name
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	if _music_player.playing:
		_fade_tween = create_tween()
		_fade_tween.tween_property(_music_player, "volume_db", -48.0, 0.14)
		_fade_tween.tween_callback(_start_current_track)
	else:
		_start_current_track()


func stop_music(fade_seconds: float = 0.2) -> void:
	if not is_instance_valid(_music_player) or not _music_player.playing:
		return
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", -48.0, fade_seconds)
	_fade_tween.tween_callback(_music_player.stop)
	current_track = &""


func stop_all() -> void:
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	if is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	for player in _sfx_players:
		player.stop()
		player.stream = null
	current_track = &""


func shutdown_for_exit() -> void:
	stop_all()
	if is_instance_valid(_music_player):
		_music_player.queue_free()
	for player in _sfx_players:
		if is_instance_valid(player):
			player.queue_free()
	music_tracks.clear()
	sound_effects.clear()


func play_sfx(sound_name: StringName, cooldown_msec: int = 0) -> void:
	if not sound_effects.has(sound_name):
		return
	var now := Time.get_ticks_msec()
	if cooldown_msec > 0 and now - int(_last_played_msec.get(sound_name, 0)) < cooldown_msec:
		return
	_last_played_msec[sound_name] = now
	for player in _sfx_players:
		if not player.playing:
			player.stream = sound_effects[sound_name]
			player.play()
			return


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume(&"Master", master_volume)
	_notify_settings_changed()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume(&"Music", music_volume)
	if is_instance_valid(_music_player) and _music_player.playing and (
		not is_instance_valid(_fade_tween) or not _fade_tween.is_running()
	):
		_music_player.volume_db = _music_target_db()
	_notify_settings_changed()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume(&"SFX", sfx_volume)
	_notify_settings_changed()


func set_muted(muted: bool) -> void:
	master_muted = muted
	var index := AudioServer.get_bus_index("Master")
	if index >= 0:
		AudioServer.set_bus_mute(index, muted)
	_notify_settings_changed()


func toggle_muted() -> bool:
	set_muted(not master_muted)
	return master_muted


func set_music_ducked(ducked: bool) -> void:
	music_ducked = ducked
	if is_instance_valid(_music_player) and _music_player.playing:
		_music_player.volume_db = _music_target_db()


func _start_current_track() -> void:
	_music_player.stream = music_tracks[current_track]
	_music_player.volume_db = -48.0
	_music_player.play()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", _music_target_db(), 0.28)


func _music_target_db() -> float:
	var target := linear_to_db(maxf(music_volume, 0.0001))
	return target - 12.0 if music_ducked else target


func _set_bus_volume(bus_name: StringName, value: float) -> void:
	var index := AudioServer.get_bus_index(String(bus_name))
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))


func _ensure_bus(bus_name: StringName) -> void:
	var index := AudioServer.get_bus_index(String(bus_name))
	if index >= 0:
		return
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, String(bus_name))
	AudioServer.set_bus_send(index, "Master")


func _notify_settings_changed() -> void:
	if is_instance_valid(SaveManager):
		SaveManager.settings_changed()
