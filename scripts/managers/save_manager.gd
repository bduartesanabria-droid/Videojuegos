extends Node

signal profile_loaded(status: StringName)
signal save_finished(success: bool)

const SCHEMA_VERSION := 1
const DEFAULT_STORAGE_ROOT := "user://aventuras_en_el_bosque"
const VALID_ABILITY_IDS := [&"double_jump"]
const LIFETIME_KEYS := ["coins", "crystals", "enemies_defeated", "completed_runs"]

var storage_root := DEFAULT_STORAGE_ROOT
var profile: Dictionary = {}
var profile_status: StringName = &"new"
var last_error := ""
var _revision := 0
var _active_slot := -1
var _loading := false
var _save_pending := false
var _test_storage := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_profile()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		sync_run_from_game_state()
		save_now()


func load_profile() -> bool:
	var slot_a := _read_slot(0)
	var slot_b := _read_slot(1)
	var candidates: Array[Dictionary] = []
	if bool(slot_a["valid"]):
		candidates.append(slot_a)
	if bool(slot_b["valid"]):
		candidates.append(slot_b)

	if candidates.is_empty():
		profile = _default_profile()
		_revision = 0
		_active_slot = -1
		profile_status = &"corrupt" if bool(slot_a["exists"]) or bool(slot_b["exists"]) else &"new"
		last_error = "No se encontró un perfil válido." if profile_status == &"corrupt" else ""
	else:
		candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
			return int(left["revision"]) > int(right["revision"])
		)
		var selected: Dictionary = candidates[0]
		profile = (selected["data"] as Dictionary).duplicate(true)
		_revision = int(selected["revision"])
		_active_slot = int(selected["slot"])
		var has_invalid_slot := (bool(slot_a["exists"]) and not bool(slot_a["valid"])) or (bool(slot_b["exists"]) and not bool(slot_b["valid"]))
		profile_status = &"recovered_backup" if candidates.size() == 1 and has_invalid_slot else &"loaded"
		last_error = ""
	_apply_profile_to_game()
	profile_loaded.emit(profile_status)
	return profile_status != &"corrupt"


func set_test_storage(label: String, wipe: bool = true) -> void:
	storage_root = "user://etapa7_tests/%s" % label.validate_filename()
	_test_storage = true
	if wipe:
		for slot in 2:
			_remove_if_exists(_slot_path(slot))
			_remove_if_exists(_slot_path(slot) + ".tmp")
		load_profile()
	else:
		load_profile()


func clear_test_storage() -> void:
	if not _test_storage or not storage_root.begins_with("user://etapa7_tests/"):
		return
	var absolute_root := ProjectSettings.globalize_path(storage_root)
	if not DirAccess.dir_exists_absolute(absolute_root):
		_test_storage = false
		_save_pending = false
		_active_slot = -1
		_revision = 0
		profile.clear()
		return
	for filename in DirAccess.get_files_at(storage_root):
		if filename.begins_with("profile_a.json") or filename.begins_with("profile_b.json"):
			DirAccess.remove_absolute(absolute_root.path_join(filename))
	DirAccess.remove_absolute(absolute_root)
	_test_storage = false
	_save_pending = false
	_active_slot = -1
	_revision = 0
	profile.clear()


func is_slot_valid_for_tests(slot: int) -> bool:
	return bool(_read_slot(clampi(slot, 0, 1))["valid"])


func get_resumable_run() -> Dictionary:
	var run: Dictionary = profile.get("run", {})
	if not bool(run.get("active", false)):
		return {}
	return _run_to_snapshot(run)


func has_resumable_run() -> bool:
	return not get_resumable_run().is_empty()


func begin_new_run(starting_level: int) -> void:
	GameState.set("current_level", clampi(starting_level, 1, 5))
	var run: Dictionary = profile["run"]
	run["active"] = true
	run["current_level"] = clampi(starting_level, 1, 5)
	run["checkpoint_level"] = 0
	run["checkpoint_position"] = [100.0, 274.0]
	sync_run_from_game_state()
	save_now()


func resume_current_run(level_number: int) -> void:
	var run: Dictionary = profile["run"]
	run["active"] = true
	run["current_level"] = clampi(level_number, 1, 5)
	GameState.set("current_level", int(run["current_level"]))
	sync_run_from_game_state()
	save_now()


func resume_run() -> Dictionary:
	var snapshot := get_resumable_run()
	if snapshot.is_empty():
		return {}
	GameState.restore_run(snapshot)
	return snapshot


func sync_run_from_game_state() -> void:
	if _loading or profile.is_empty():
		return
	var run: Dictionary = profile["run"]
	if not bool(run.get("active", false)):
		return
	var snapshot: Dictionary = GameState.snapshot_run()
	run["score"] = int(snapshot["score"])
	run["coins"] = int(snapshot["coins"])
	run["crystals"] = int(snapshot["crystals"])
	run["lives"] = clampi(int(snapshot["lives"]), 0, 3)
	run["enemies_defeated"] = int(snapshot["enemies_defeated"])
	run["current_level"] = clampi(int(snapshot["current_level"]), 1, 5)
	run["checkpoint_level"] = clampi(int(snapshot["checkpoint_level"]), 0, 5)
	var checkpoint: Vector2 = snapshot["checkpoint_position"]
	run["checkpoint_position"] = [checkpoint.x, checkpoint.y]
	run["abilities"] = _ability_array(snapshot["unlocked_abilities"])
	run["collected_ids"] = _collected_id_array(snapshot.get("collected_ids", {}))
	_schedule_save()


func advance_after_level(completed_level: int) -> void:
	if completed_level >= 5:
		finish_run(true)
		return
	var run: Dictionary = profile["run"]
	run["active"] = true
	run["current_level"] = completed_level + 1
	run["checkpoint_level"] = 0
	run["checkpoint_position"] = [100.0, 274.0]
	GameState.current_level = completed_level + 1
	GameState.checkpoint_level = 0
	GameState.checkpoint_position = Vector2(100, 274)
	save_now()


func finish_run(won: bool) -> void:
	sync_run_from_game_state()
	var run: Dictionary = profile["run"]
	run["active"] = false
	update_best_score(int(GameState.get("score")))
	if won:
		record_lifetime_stat(&"completed_runs", 1)
	save_now()


func update_highest_unlocked_level(level_number: int) -> void:
	var progress: Dictionary = profile["progress"]
	progress["highest_unlocked_level"] = maxi(
		int(progress.get("highest_unlocked_level", 1)),
		clampi(level_number, 1, 5)
	)
	_schedule_save()


func update_best_score(score: int) -> void:
	var progress: Dictionary = profile["progress"]
	progress["best_score"] = maxi(int(progress.get("best_score", 0)), maxi(score, 0))
	GameState.set("best_score", int(progress["best_score"]))
	_schedule_save()


func record_lifetime_stat(stat_name: StringName, amount: int = 1) -> void:
	var key := String(stat_name)
	if key not in LIFETIME_KEYS:
		return
	var lifetime: Dictionary = profile["lifetime_statistics"]
	lifetime[key] = int(lifetime.get(key, 0)) + maxi(amount, 0)
	GameState.set("lifetime_statistics", lifetime.duplicate(true))
	_schedule_save()


func persist_ability(ability_id: StringName) -> void:
	if ability_id not in VALID_ABILITY_IDS:
		return
	var progress: Dictionary = profile["progress"]
	var abilities: Array = progress["abilities"]
	if String(ability_id) not in abilities:
		abilities.append(String(ability_id))
	_schedule_save()


func get_persistent_abilities() -> Dictionary:
	var abilities: Dictionary = {}
	var progress: Dictionary = profile.get("progress", {})
	for ability_id in progress.get("abilities", []):
		abilities[StringName(ability_id)] = true
	return abilities


func settings_changed() -> void:
	if _loading or profile.is_empty():
		return
	var settings: Dictionary = profile["settings"]
	settings["master_volume"] = float(AudioManager.get("master_volume"))
	settings["music_volume"] = float(AudioManager.get("music_volume"))
	settings["sfx_volume"] = float(AudioManager.get("sfx_volume"))
	settings["muted"] = bool(AudioManager.get("master_muted"))
	settings.merge(SettingsManager.export_settings(), true)
	_schedule_save()


func save_now() -> bool:
	if _loading or profile.is_empty():
		return false
	var directory_result := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage_root))
	if directory_result != OK:
		last_error = "No se pudo crear el directorio de guardado."
		save_finished.emit(false)
		return false
	_save_pending = false
	settings_changed()
	_save_pending = false
	var slots := [_read_slot(0), _read_slot(1)]
	if _active_slot >= 0 and bool(slots[_active_slot]["valid"]):
		if _checksum(slots[_active_slot]["data"]) == _checksum(profile):
			var other_slot := 1 - _active_slot
			if bool(slots[other_slot]["valid"]) and _checksum(slots[other_slot]["data"]) == _checksum(profile):
				last_error = ""
				return true
			# Mirror the current valid profile into the damaged or stale slot.
			_save_pending = false
	var target := _choose_target_slot(slots)
	var next_revision := maxi(_revision, maxi(int(slots[0]["revision"]), int(slots[1]["revision"]))) + 1
	var envelope := {
		"schema_version": SCHEMA_VERSION,
		"revision": next_revision,
		"data": profile.duplicate(true),
		"checksum": _checksum(profile),
	}
	var temp_path := _slot_path(target) + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo crear el archivo temporal de guardado."
		save_finished.emit(false)
		return false
	file.store_string(JSON.stringify(envelope))
	file.flush()
	file.close()

	var verify := _read_envelope(temp_path, target)
	if not bool(verify["valid"]):
		last_error = "La verificación del archivo temporal falló."
		save_finished.emit(false)
		return false

	var target_path := _slot_path(target)
	if bool(slots[target]["exists"]):
		if not bool(slots[target]["valid"]):
			_preserve_corrupt_file(target_path)
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(target_path))
		if remove_error != OK:
			last_error = "No se pudo reemplazar el slot de guardado."
			save_finished.emit(false)
			return false
	var rename_error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp_path),
		ProjectSettings.globalize_path(target_path)
	)
	if rename_error != OK:
		last_error = "No se pudo confirmar el archivo de guardado."
		save_finished.emit(false)
		return false

	var final_check := _read_slot(target)
	if not bool(final_check["valid"]) or int(final_check["revision"]) != next_revision:
		last_error = "El archivo final no pasó la validación."
		save_finished.emit(false)
		return false
	_revision = next_revision
	_active_slot = target
	profile_status = &"saved"
	last_error = ""
	save_finished.emit(true)
	return true


func reload_profile() -> bool:
	return load_profile()


func get_slot_path(slot: int) -> String:
	return _slot_path(clampi(slot, 0, 1))


func checksum_for_test(data: Dictionary) -> String:
	return _checksum(data)


func _schedule_save() -> void:
	if _loading or _save_pending or profile.is_empty():
		return
	_save_pending = true
	_flush_after_delay.call_deferred()


func _flush_after_delay() -> void:
	await get_tree().create_timer(0.35, true).timeout
	if _save_pending:
		save_now()


func _choose_target_slot(slots: Array) -> int:
	var first_valid := bool(slots[0]["valid"])
	var second_valid := bool(slots[1]["valid"])
	if first_valid and second_valid:
		return 0 if int(slots[0]["revision"]) <= int(slots[1]["revision"]) else 1
	if first_valid:
		return 1
	if second_valid:
		return 0
	return 0 if _active_slot != 0 else 1


func _read_slot(slot: int) -> Dictionary:
	return _read_envelope(_slot_path(slot), slot)


func _read_envelope(path: String, slot: int) -> Dictionary:
	var exists := FileAccess.file_exists(path)
	var result := {"valid": false, "exists": exists, "revision": 0, "data": {}, "slot": slot}
	if not exists:
		return result
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return result
	var parser := JSON.new()
	var parse_result := parser.parse(file.get_as_text())
	file.close()
	if parse_result != OK:
		return result
	var parsed: Variant = parser.data
	if not parsed is Dictionary:
		return result
	var envelope := parsed as Dictionary
	var version := int(envelope.get("schema_version", -1))
	var revision := int(envelope.get("revision", -1))
	var raw_data: Variant = envelope.get("data", null)
	if revision < 0 or not raw_data is Dictionary:
		return result
	var raw_dict := raw_data as Dictionary
	if String(envelope.get("checksum", "")) != _checksum(raw_dict):
		return result
	if version > SCHEMA_VERSION or version < 0:
		return result
	var migrated := _migrate_profile(version, raw_dict)
	if not _validate_profile(migrated):
		return result
	result["valid"] = true
	result["revision"] = revision
	result["data"] = migrated
	return result


func _migrate_profile(version: int, data: Dictionary) -> Dictionary:
	if version == SCHEMA_VERSION:
		return data.duplicate(true)
	if version == 0:
		var migrated := _default_profile()
		if data.has("highest_unlocked_level"):
			migrated["progress"]["highest_unlocked_level"] = clampi(int(data["highest_unlocked_level"]), 1, 5)
		if data.has("best_score"):
			migrated["progress"]["best_score"] = maxi(int(data["best_score"]), 0)
		if data.has("settings") and data["settings"] is Dictionary:
			migrated["settings"].merge(data["settings"], true)
		if data.has("run") and data["run"] is Dictionary:
			migrated["run"].merge(data["run"], true)
		return migrated
	return {}


func _validate_profile(data: Dictionary) -> bool:
	if not data.get("progress") is Dictionary:
		return false
	if not data.get("lifetime_statistics") is Dictionary:
		return false
	if not data.get("settings") is Dictionary:
		return false
	if not data.get("run") is Dictionary:
		return false
	var progress: Dictionary = data["progress"]
	if not _integer_in_range(progress.get("highest_unlocked_level"), 1, 5):
		return false
	if not _integer_in_range(progress.get("best_score"), 0, 2147483647):
		return false
	if not _valid_abilities(progress.get("abilities", [])):
		return false
	var lifetime: Dictionary = data["lifetime_statistics"]
	for key in LIFETIME_KEYS:
		if not _integer_in_range(lifetime.get(key, 0), 0, 2147483647):
			return false
	var settings: Dictionary = data["settings"]
	for key in ["master_volume", "music_volume", "sfx_volume"]:
		if not _number_in_range(settings.get(key), 0.0, 1.0):
			return false
	for key in ["muted", "fullscreen", "vsync"]:
		if typeof(settings.get(key)) != TYPE_BOOL:
			return false
	if not _integer_in_range(settings.get("resolution_index"), 0, 2):
		return false
	if not _valid_controls(settings.get("controls", {})):
		return false
	var run: Dictionary = data["run"]
	for key in ["active"]:
		if typeof(run.get(key)) != TYPE_BOOL:
			return false
	for key in ["score", "coins", "crystals", "enemies_defeated"]:
		if not _integer_in_range(run.get(key), 0, 2147483647):
			return false
	if not _integer_in_range(run.get("lives"), 0, 3):
		return false
	if not _integer_in_range(run.get("current_level"), 1, 5):
		return false
	if not _integer_in_range(run.get("checkpoint_level"), 0, 5):
		return false
	var checkpoint: Variant = run.get("checkpoint_position")
	if not checkpoint is Array or (checkpoint as Array).size() != 2:
		return false
	for coordinate in checkpoint:
		if not _number_in_range(coordinate, -10000.0, 10000.0):
			return false
	return _valid_abilities(run.get("abilities", [])) and _valid_collected_ids(run.get("collected_ids", []))


func _valid_controls(controls: Variant) -> bool:
	if not controls is Dictionary:
		return false
	var allowed: Array[StringName] = SettingsManager.get_control_names()
	for action in (controls as Dictionary):
		if StringName(action) not in allowed:
			return false
		var codes: Variant = controls[action]
		if not codes is Array or (codes as Array).size() > 8:
			return false
		for keycode in codes:
			if not _integer_in_range(keycode, 1, 2147483647):
				return false
	return true


func _valid_abilities(value: Variant) -> bool:
	if not value is Array or (value as Array).size() > 32:
		return false
	for ability in value:
		if StringName(ability) not in VALID_ABILITY_IDS:
			return false
	return true


func _valid_collected_ids(value: Variant) -> bool:
	if not value is Array or (value as Array).size() > 2000:
		return false
	for persistence_id in value:
		if typeof(persistence_id) != TYPE_STRING or String(persistence_id).length() > 96:
			return false
	return true


func _integer_in_range(value: Variant, minimum: int, maximum: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	return float(value) >= minimum and float(value) <= maximum and is_equal_approx(float(value), roundf(float(value)))


func _number_in_range(value: Variant, minimum: float, maximum: float) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return number >= minimum and number <= maximum


func _default_profile() -> Dictionary:
	return {
		"progress": {
			"highest_unlocked_level": 1,
			"best_score": 0,
			"abilities": [],
		},
		"lifetime_statistics": {
			"coins": 0,
			"crystals": 0,
			"enemies_defeated": 0,
			"completed_runs": 0,
		},
		"settings": {
			"master_volume": 0.9,
			"music_volume": 0.55,
			"sfx_volume": 0.8,
			"muted": false,
			"resolution_index": SettingsManager.resolution_index,
			"fullscreen": SettingsManager.fullscreen,
			"vsync": SettingsManager.vsync,
			"controls": SettingsManager.export_bindings(),
		},
		"run": {
			"active": false,
			"score": 0,
			"coins": 0,
			"crystals": 0,
			"lives": 3,
			"enemies_defeated": 0,
			"current_level": 1,
			"checkpoint_level": 0,
			"checkpoint_position": [100.0, 274.0],
			"abilities": [],
			"collected_ids": [],
		},
	}


func _apply_profile_to_game() -> void:
	_loading = true
	var progress: Dictionary = profile["progress"]
	GameState.highest_unlocked_level = int(progress["highest_unlocked_level"])
	GameState.best_score = int(progress["best_score"])
	GameState.lifetime_statistics = profile["lifetime_statistics"].duplicate(true)
	GameState.unlocked_abilities = get_persistent_abilities()
	var run: Dictionary = profile["run"]
	if bool(run.get("active", false)):
		GameState.restore_run(_run_to_snapshot(run))
	else:
		GameState.reset_run()
	var settings: Dictionary = profile["settings"]
	AudioManager.set_master_volume(float(settings["master_volume"]))
	AudioManager.set_music_volume(float(settings["music_volume"]))
	AudioManager.set_sfx_volume(float(settings["sfx_volume"]))
	AudioManager.set_muted(bool(settings["muted"]))
	SettingsManager.import_settings(settings)
	_loading = false


func _run_to_snapshot(run: Dictionary) -> Dictionary:
	var saved_abilities: Dictionary = {}
	for ability in run.get("abilities", []):
		saved_abilities[StringName(ability)] = true
	var position: Array = run.get("checkpoint_position", [100.0, 274.0])
	return {
		"score": int(run.get("score", 0)),
		"coins": int(run.get("coins", 0)),
		"crystals": int(run.get("crystals", 0)),
		"lives": clampi(int(run.get("lives", 3)), 0, 3),
		"enemies_defeated": int(run.get("enemies_defeated", 0)),
		"current_level": clampi(int(run.get("current_level", 1)), 1, 5),
		"checkpoint_level": clampi(int(run.get("checkpoint_level", 0)), 0, 5),
		"checkpoint_position": Vector2(float(position[0]), float(position[1])),
		"unlocked_abilities": saved_abilities,
		"collected_ids": _collected_dictionary(run.get("collected_ids", [])),
	}


func _ability_array(abilities: Dictionary) -> Array:
	var result: Array[String] = []
	for ability in abilities:
		if bool(abilities[ability]) and StringName(ability) in VALID_ABILITY_IDS:
			result.append(String(ability))
	return result


func _collected_id_array(collected: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for persistence_id in collected:
		if bool(collected[persistence_id]):
			result.append(String(persistence_id))
	return result


func _collected_dictionary(values: Array) -> Dictionary:
	var result: Dictionary = {}
	for persistence_id in values:
		result[StringName(persistence_id)] = true
	return result


func _checksum(data: Dictionary) -> String:
	return _canonical_json(data).sha256_text()


func _canonical_json(value: Variant) -> String:
	match typeof(value):
		TYPE_DICTIONARY:
			var dictionary := value as Dictionary
			var keys: Array = dictionary.keys()
			keys.sort()
			var pairs: Array[String] = []
			for key in keys:
				pairs.append(JSON.stringify(String(key)) + ":" + _canonical_json(dictionary[key]))
			return "{" + ",".join(pairs) + "}"
		TYPE_ARRAY:
			var values: Array[String] = []
			for item in value:
				values.append(_canonical_json(item))
			return "[" + ",".join(values) + "]"
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(String(value))
		TYPE_FLOAT:
			var number := float(value)
			if absf(number) < 9007199254740991.0 and is_equal_approx(number, roundf(number)):
				return str(int(roundf(number)))
			return String.num(number, 17)
		TYPE_INT:
			return str(value)
		TYPE_BOOL:
			return "true" if bool(value) else "false"
		_:
			return "null"


func _slot_path(slot: int) -> String:
	return "%s/profile_%s.json" % [storage_root, "a" if slot == 0 else "b"]


func _preserve_corrupt_file(path: String) -> void:
	var archive_path := "%s.corrupt_%d" % [path, Time.get_unix_time_from_system()]
	if FileAccess.file_exists(path) and not FileAccess.file_exists(archive_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(archive_path))


func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
