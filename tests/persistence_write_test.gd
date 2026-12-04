extends SceneTree

var checks := 0
var failures := 0
var save_manager: Node
var game_state: Node
var audio_manager: Node
var settings_manager: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	save_manager = root.get_node_or_null("SaveManager")
	game_state = root.get_node_or_null("GameState")
	audio_manager = root.get_node_or_null("AudioManager")
	settings_manager = root.get_node_or_null("SettingsManager")
	_check(save_manager != null and game_state != null and audio_manager != null and settings_manager != null, "Los administradores están cargados")
	if save_manager == null or game_state == null or audio_manager == null or settings_manager == null:
		_finish()
		return
	save_manager.call("set_test_storage", "persistence", true)
	game_state.call("reset_run")
	save_manager.call("begin_new_run", 1)
	game_state.call("award_points", 450)
	game_state.call("record_coin")
	game_state.call("record_crystal")
	game_state.call("record_enemy_defeat")
	game_state.call("unlock_ability", &"double_jump")
	game_state.call("mark_collected", &"level_1_coin_000")
	game_state.call("unlock_next_level", 1)
	game_state.call("set_checkpoint", 1, Vector2(812.0, 274.0))
	game_state.call("set_lives", 2)

	audio_manager.call("set_master_volume", 0.42)
	audio_manager.call("set_music_volume", 0.31)
	audio_manager.call("set_sfx_volume", 0.63)
	audio_manager.call("set_muted", true)
	settings_manager.call("set_resolution", 1)
	settings_manager.call("set_fullscreen", true)
	settings_manager.call("set_vsync", false)
	var attack_binding := InputEventKey.new()
	attack_binding.physical_keycode = KEY_G
	attack_binding.keycode = KEY_G
	settings_manager.call("rebind_action", &"attack", attack_binding)
	save_manager.call("sync_run_from_game_state")
	var first_save := bool(save_manager.call("save_now"))
	_check(first_save, "El primer perfil se escribe y valida")
	_check(bool(save_manager.call("save_now")), "La segunda copia rotativa también queda válida")
	_check(bool(save_manager.call("is_slot_valid_for_tests", 0)), "El slot A contiene un perfil íntegro")
	_check(bool(save_manager.call("is_slot_valid_for_tests", 1)), "El slot B contiene un perfil íntegro")
	_check(int(save_manager.get("_revision")) >= 3, "Los dos slots terminan con revisiones consecutivas")
	_check(FileAccess.file_exists(save_manager.call("get_slot_path", 0)), "Los archivos se escriben en user://")
	print("=== Escritura de guardado: %d comprobaciones, %d fallos ===" % [checks, failures])
	await _wait_and_finish()


func _wait_and_finish() -> void:
	audio_manager.call("shutdown_for_exit")
	await create_timer(0.8, true).timeout
	_finish()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _finish() -> void:
	quit(1 if failures > 0 else 0)
