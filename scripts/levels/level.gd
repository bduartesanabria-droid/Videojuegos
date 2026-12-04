extends Node2D

signal level_completed(level_number: int, coins: int)
signal game_over

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/Enemy.tscn")
const BOSS_SCENE := preload("res://scenes/enemies/ForestGuardian.tscn")
const COIN_SCENE := preload("res://scenes/objects/Coin.tscn")
const GOAL_SCENE := preload("res://scenes/objects/Goal.tscn")
const CRYSTAL_SCENE := preload("res://scenes/collectibles/Crystal.tscn")
const CHEST_SCENE := preload("res://scenes/objects/Chest.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/checkpoints/Checkpoint.tscn")
const TRAP_SCENE := preload("res://scenes/obstacles/Trap.tscn")
const MOVING_PLATFORM_SCENE := preload("res://scenes/objects/MovingPlatform.tscn")
const ENVIRONMENT_SCENE := preload("res://scenes/levels/Environment.tscn")
const LEVEL_DATA := preload("res://scripts/levels/level_data.gd")
const TILE_TEXTURE := preload("res://assets/escenarios/suelo.png")
const CAVE_TILE_TEXTURE := preload("res://assets/escenarios/tiles/roca.png")
const COIN_TEXTURE := preload("res://assets/objetos/moneda.png")
const GROUND_Y := 296.0
const PLAYER_SPAWN := Vector2(100, GROUND_Y - 22.0)

@export_range(1, 5) var level_number := 1

var coins_collected := 0
var total_coins := 0
var level_length := 0.0
var level_config: Dictionary = {}
var player: CharacterBody2D
var environment: Node2D
var goal: Area2D
var boss: CharacterBody2D
var hud_layer: CanvasLayer
var lives_label: Label
var coins_label: Label
var stats_label: Label
var boss_card: Panel
var boss_bar: ProgressBar
var boss_caption: Label
var boss_music_hook: AudioStreamPlayer
var _boss_defeated := false
var _finished := false


func _ready() -> void:
	level_number = clampi(level_number, 1, 5)
	level_config = LEVEL_DATA.get_level(level_number)
	level_length = float(level_config["length"])
	name = "Level%d_%s" % [level_number, String(level_config["name"]).replace(" ", "")]
	_build_level()
	if bool(level_config["boss"]) and GameState.has_collected(&"boss_forest_guardian"):
		_boss_defeated = true
		call_deferred("_on_goal_reached")


func _process(_delta: float) -> void:
	if not is_instance_valid(boss) or not is_instance_valid(player):
		return
	var boss_near := player.global_position.distance_to(boss.global_position) < 820.0
	if is_instance_valid(boss_card):
		boss_card.visible = boss_near or _boss_defeated
	if boss_near and boss_music_hook.stream != null and not boss_music_hook.playing:
		boss_music_hook.play()
	elif not boss_near and boss_music_hook.playing:
		boss_music_hook.stop()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or _finished:
		return
	if player.global_position.y > 520.0:
		player.take_damage(1)
	elif player.global_position.x < 14.0:
		player.global_position.x = 14.0
		player.velocity.x = maxf(player.velocity.x, 0.0)
	elif player.global_position.x > level_length - 14.0:
		player.global_position.x = level_length - 14.0
		player.velocity.x = minf(player.velocity.x, 0.0)


func _build_level() -> void:
	_add_background()
	_add_floor()
	_add_platforms()
	_add_collectibles()
	_add_enemies()
	_add_level_objects()
	_add_player()
	_add_boss()
	_add_goal()
	_add_hud()


func _add_background() -> void:
	environment = ENVIRONMENT_SCENE.instantiate()
	environment.level_number = level_number
	environment.name = "Environment"
	add_child(environment)


func _add_floor() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.name = "ContinuousGround"
	floor_body.position = Vector2(level_length * 0.5, GROUND_Y + 32.0)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(level_length, 64.0)
	collision.shape = shape
	floor_body.add_child(collision)
	add_child(floor_body)
	_tile_row(0.0, GROUND_Y, level_length)
	_add_world_boundary(0.0)
	_add_world_boundary(level_length)


func _add_world_boundary(at_x: float) -> void:
	var wall := StaticBody2D.new()
	wall.name = "WorldBoundary"
	wall.position = Vector2(at_x, 160.0)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24.0, 360.0)
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)


func _add_platforms() -> void:
	var platforms: Array = level_config["platforms"]
	for platform in platforms:
		_add_platform(float(platform.x), float(platform.y), float(platform.z))


func _add_platform(x: float, top: float, width: float) -> void:
	var body := StaticBody2D.new()
	body.name = "RoutePlatform"
	body.add_to_group("route_platforms")
	body.position = Vector2(x + width * 0.5, top + 32.0)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 64.0)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	_tile_row(x, top, width)


func _tile_row(start_x: float, top: float, width: float) -> void:
	var count := ceili(width / 64.0)
	var tile_texture := CAVE_TILE_TEXTURE if level_number == 3 else TILE_TEXTURE
	for index in count:
		var tile := Sprite2D.new()
		tile.texture = tile_texture
		tile.position = Vector2(start_x + index * 64.0 + 32.0, top + 32.0)
		tile.scale = Vector2(0.92, 0.92)
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(tile)


func _add_collectibles() -> void:
	var coin_positions: Array = level_config["coins"]
	total_coins = coin_positions.size()
	for index in coin_positions.size():
		var persistence_id := StringName("level_%d_coin_%03d" % [level_number, index])
		if GameState.has_collected(persistence_id):
			continue
		var coin := COIN_SCENE.instantiate()
		coin.position = coin_positions[index]
		coin.persistence_id = persistence_id
		coin.collected.connect(_on_coin_collected)
		add_child(coin)

	for index in level_config["crystals"].size():
		var persistence_id := StringName("level_%d_crystal_%03d" % [level_number, index])
		if GameState.has_collected(persistence_id):
			continue
		var crystal := CRYSTAL_SCENE.instantiate()
		crystal.position = level_config["crystals"][index]
		crystal.persistence_id = persistence_id
		crystal.crystal_collected.connect(_on_crystal_collected)
		add_child(crystal)


func _add_enemies() -> void:
	for index in level_config["enemies"].size():
		var data: Dictionary = level_config["enemies"][index]
		var persistence_id := StringName("level_%d_enemy_%02d" % [level_number, index])
		if GameState.has_collected(persistence_id):
			continue
		var enemy := ENEMY_SCENE.instantiate()
		enemy.name = "Enemy_%02d" % (index + 1)
		enemy.persistence_id = persistence_id
		enemy.variant = index + level_number
		enemy.behavior_mode = int(data["mode"])
		enemy.health = int(data["health"])
		enemy.speed = float(data["speed"])
		enemy.contact_damage = 1 if level_number < 4 else 2
		enemy.detection_range = 190.0 + level_number * 10.0
		enemy.attack_range = 155.0 + level_number * 6.0
		enemy.projectile_speed = 275.0 + level_number * 9.0
		enemy.patrol_min = maxf(45.0, float(data["x"]) - 110.0)
		enemy.patrol_max = minf(level_length - 45.0, float(data["x"]) + 110.0)
		enemy.position = Vector2(float(data["x"]), GROUND_Y - 13.0)
		enemy.defeated.connect(_on_enemy_defeated)
		add_child(enemy)


func _add_level_objects() -> void:
	for checkpoint_position in level_config["checkpoints"]:
		var checkpoint := CHECKPOINT_SCENE.instantiate()
		checkpoint.level_number = level_number
		checkpoint.position = checkpoint_position
		checkpoint.is_active = (
			GameState.checkpoint_level == level_number
			and GameState.checkpoint_position.distance_to(checkpoint_position + checkpoint.respawn_offset) < 1.0
		)
		add_child(checkpoint)

	for index in level_config["chests"].size():
		var data: Dictionary = level_config["chests"][index]
		var persistence_id := StringName("level_%d_chest_%02d" % [level_number, index])
		if GameState.has_collected(persistence_id):
			continue
		var chest := CHEST_SCENE.instantiate()
		chest.name = "SecretChest_%02d" % index if bool(data["secret"]) else "Chest_%02d" % index
		chest.persistence_id = persistence_id
		chest.position = data["position"]
		chest.reward_type = int(data["reward"])
		chest.reward_amount = int(data["amount"])
		chest.secret_cache = bool(data["secret"])
		if chest.reward_type == 2:
			chest.ability_id = &"double_jump"
		add_child(chest)

	for index in level_config["traps"].size():
		var data: Dictionary = level_config["traps"][index]
		var trap := TRAP_SCENE.instantiate()
		trap.name = "Trap_%02d" % index
		trap.position = Vector2(float(data["x"]), GROUND_Y)
		trap.damage = int(data["damage"])
		add_child(trap)

	for index in level_config["moving_platforms"].size():
		var data: Dictionary = level_config["moving_platforms"][index]
		var platform := MOVING_PLATFORM_SCENE.instantiate()
		platform.name = "MovingPlatform_%02d" % index
		platform.position = Vector2(float(data["x"]), float(data["y"]))
		platform.movement_axis = int(data["axis"])
		platform.travel_distance = float(data["distance"])
		platform.speed = float(data["speed"])
		add_child(platform)


func _add_player() -> void:
	GameState.begin_level(level_number, PLAYER_SPAWN)
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	player.position = GameState.get_respawn_position(level_number, PLAYER_SPAWN)
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_on_player_died)
	add_child(player)

	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.drag_horizontal_enabled = true
	camera.drag_left_margin = 0.28
	camera.drag_right_margin = 0.65
	camera.limit_left = 0
	camera.limit_right = int(level_length)
	camera.limit_top = 180
	camera.limit_bottom = 180
	player.add_child(camera)
	camera.make_current()
	environment.attach_ambient_particles(camera)


func _add_boss() -> void:
	if not bool(level_config["boss"]):
		return
	if GameState.has_collected(&"boss_forest_guardian"):
		_boss_defeated = true
		return
	boss = BOSS_SCENE.instantiate()
	boss.name = "ForestGuardian"
	boss.position = level_config["boss_position"]
	boss.arena_min_x = float(level_config["boss_min_x"])
	boss.arena_max_x = float(level_config["boss_max_x"])
	boss.health_changed.connect(_on_boss_health_changed)
	boss.defeated.connect(_on_boss_defeated)
	add_child(boss)

	boss_music_hook = AudioStreamPlayer.new()
	boss_music_hook.name = "BossMusicHook"
	boss_music_hook.volume_db = -8.0
	add_child(boss_music_hook)


func _add_goal() -> void:
	goal = GOAL_SCENE.instantiate()
	goal.name = "LevelExit"
	goal.position = Vector2(level_length - 105.0, GROUND_Y)
	goal.reached.connect(_on_goal_reached)
	if is_instance_valid(boss):
		goal.set_deferred("monitoring", false)
		goal.modulate = Color("#797a71")
	add_child(goal)


func _add_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)
	var level_card := _hud_card(Vector2(10, 9), Vector2(252, 46))
	hud_layer.add_child(level_card)
	hud_layer.add_child(_make_label("FASE  %02d  /  05" % level_number, Vector2(20, 12), Vector2(145, 17), 11, Color("#f5d276")))
	hud_layer.add_child(_make_label(String(level_config["name"]).to_upper(), Vector2(20, 28), Vector2(230, 18), 11, Color("#fff4d2")))
	var stats_card := _hud_card(Vector2(10, 58), Vector2(252, 25))
	hud_layer.add_child(stats_card)
	stats_label = _make_label("", Vector2(18, 62), Vector2(238, 17), 10, Color("#f5d276"))
	hud_layer.add_child(stats_label)
	GameState.stats_changed.connect(_refresh_stats_hud)
	GameState.ability_unlocked.connect(_on_ability_unlocked)
	_refresh_stats_hud(GameState.score, GameState.coins, GameState.crystals)

	var status_card := _hud_card(Vector2(466, 9), Vector2(164, 46))
	hud_layer.add_child(status_card)
	hud_layer.add_child(_make_label("VIDAS", Vector2(488, 12), Vector2(58, 14), 9, Color("#d7e4c0")))
	lives_label = _make_label("", Vector2(484, 27), Vector2(70, 20), 13, Color("#ff8b79"))
	hud_layer.add_child(lives_label)
	_on_health_changed(int(GameState.get("lives")))
	var coin_icon := Sprite2D.new()
	coin_icon.texture = COIN_TEXTURE
	coin_icon.position = Vector2(558, 32)
	coin_icon.scale = Vector2(0.26, 0.26)
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud_layer.add_child(coin_icon)
	coins_label = _make_label("%02d" % GameState.coins, Vector2(570, 26), Vector2(54, 16), 10, Color("#f5d76e"))
	hud_layer.add_child(coins_label)
	var help_back := _hud_card(Vector2(446, 326), Vector2(184, 24))
	hud_layer.add_child(help_back)
	hud_layer.add_child(_make_label("ESC MENÚ   ·   F ATACAR", Vector2(454, 330), Vector2(168, 16), 9, Color("#edf0d8")))

	if is_instance_valid(boss):
		_add_boss_hud()


func _add_boss_hud() -> void:
	boss_card = _hud_card(Vector2(178, 88), Vector2(284, 42))
	boss_card.name = "BossHealthCard"
	boss_card.visible = false
	hud_layer.add_child(boss_card)
	boss_caption = _make_label("GUARDIÁN · FASE 1", Vector2(12, 3), Vector2(260, 14), 9, Color("#f5d276"))
	boss_card.add_child(boss_caption)
	boss_bar = ProgressBar.new()
	boss_bar.name = "BossHealthBar"
	boss_bar.position = Vector2(12, 22)
	boss_bar.size = Vector2(260, 12)
	boss_bar.min_value = 0
	boss_bar.max_value = float(boss.get("maximum_health"))
	boss_bar.value = float(boss.get("health"))
	boss_bar.show_percentage = false
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color("#b54f48")
	fill_style.set_corner_radius_all(2)
	boss_bar.add_theme_stylebox_override("fill", fill_style)
	var background_style := StyleBoxFlat.new()
	background_style.bg_color = Color("#3d302d")
	background_style.set_corner_radius_all(2)
	boss_bar.add_theme_stylebox_override("background", background_style)
	boss_card.add_child(boss_bar)
	boss.phase_changed.connect(_on_boss_phase_changed)


func _hud_card(pos: Vector2, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.085, 0.075, 0.9)
	style.border_color = Color("#d5b95f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_label(text: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = dimensions
	label.pivot_offset = dimensions * 0.5
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#20352d"))
	label.add_theme_constant_override("outline_size", 1)
	return label


func _on_coin_collected() -> void:
	coins_collected += 1
	coins_label.text = "%02d" % GameState.coins
	_pulse_hud(coins_label)


func _on_crystal_collected(_points: int) -> void:
	_refresh_stats_hud(GameState.score, GameState.coins, GameState.crystals)
	_pulse_hud(stats_label)


func _on_enemy_defeated(points: int) -> void:
	GameState.record_enemy_defeat(points)


func _refresh_stats_hud(score: int, coins: int, crystals: int) -> void:
	if is_instance_valid(stats_label):
		var ability_text := "  ·  DOBLE SALTO" if GameState.has_ability(&"double_jump") else ""
		stats_label.text = "PTS %06d  ·  CR %02d%s" % [score, crystals, ability_text]
	if is_instance_valid(coins_label):
		coins_label.text = "%02d" % coins


func _on_ability_unlocked(_ability_id: StringName) -> void:
	_refresh_stats_hud(GameState.score, GameState.coins, GameState.crystals)


func _on_health_changed(lives: int) -> void:
	if not is_instance_valid(lives_label):
		return
	var hearts := ""
	for index in lives:
		hearts += "♥ "
	lives_label.text = hearts.strip_edges()
	_pulse_hud(lives_label)


func _on_boss_health_changed(current_health: int, maximum_health: int) -> void:
	if is_instance_valid(boss_bar):
		boss_bar.max_value = maximum_health
		boss_bar.value = current_health


func _on_boss_phase_changed(phase: int) -> void:
	if is_instance_valid(boss_caption):
		boss_caption.text = "GUARDIÁN · FASE %d" % phase


func _on_boss_defeated(points: int) -> void:
	_boss_defeated = true
	GameState.record_enemy_defeat(points)
	AudioManager.play_sfx(&"portal")
	if is_instance_valid(boss_card):
		boss_card.visible = true
	if is_instance_valid(boss_caption):
		boss_caption.text = "GUARDIÁN DERROTADO · PORTAL ABIERTO"
	if is_instance_valid(goal):
		goal.modulate = Color.WHITE
		goal.set_deferred("monitoring", true)
	var victory_sequence := create_tween()
	victory_sequence.tween_interval(0.9)
	victory_sequence.tween_callback(_on_goal_reached)


func _pulse_hud(control: Control) -> void:
	if not is_instance_valid(control):
		return
	var tween := create_tween()
	tween.tween_property(control, "scale", Vector2(1.16, 1.16), 0.08)
	tween.tween_property(control, "scale", Vector2.ONE, 0.13)


func _on_player_died() -> void:
	if not _finished:
		_finished = true
		game_over.emit()


func _on_goal_reached() -> void:
	if _finished:
		return
	if is_instance_valid(boss) and not _boss_defeated:
		return
	_finished = true
	level_completed.emit(level_number, coins_collected)
