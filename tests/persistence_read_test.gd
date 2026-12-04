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
	_check(save_manager != null and game_state != null and audio_manager != null and settings_manager != null, "Los administradores se cargan en un proceso nuevo")
	if save_manager == null or game_state == null or audio_manager == null or settings_manager == null:
		_finish()
		return
	save_manager.call("set_test_storage", "persistence", false)
	_check(String(save_manager.get("profile_status")) == "loaded", "El perfil sobrevive al cierre y reapertura")
	_check(int(game_state.get("score")) == 530, "Se recupera la puntuación de la partida")
	_check(int(game_state.get("best_score")) == 530, "Se conserva la mejor puntuación")
	_check(int(game_state.get("coins")) == 1 and int(game_state.get("crystals")) == 1, "Se conservan monedas y cristales")
	_check(int(game_state.get("enemies_defeated")) == 1, "Se conserva el conteo de enemigos")
	var lifetime: Dictionary = game_state.get("lifetime_statistics")
	_check(int(lifetime.get("coins")) == 1 and int(lifetime.get("crystals")) == 1 and int(lifetime.get("enemies_defeated")) == 1, "Se conservan las estadísticas acumuladas")
	_check(int(game_state.get("highest_unlocked_level")) == 2, "Se conserva el nivel desbloqueado")
	_check(game_state.call("has_ability", &"double_jump"), "Se conserva la habilidad desbloqueada")
	_check(game_state.call("has_collected", &"level_1_coin_000"), "Se conserva el registro de recompensas recogidas")
	_check((game_state.get("checkpoint_position") as Vector2).distance_to(Vector2(812, 274)) < 1.0, "Se conserva el checkpoint activo")
	_check(int(game_state.get("lives")) == 2 and int(game_state.get("current_level")) == 1, "Se recuperan vidas y nivel actual")
	var resumed_run: Dictionary = save_manager.call("get_resumable_run")
	_check(not resumed_run.is_empty(), "El estado guardado permite continuar la partida")
	_check(absf(float(audio_manager.get("master_volume")) - 0.42) < 0.01, "Se recupera el volumen general")
	_check(absf(float(audio_manager.get("music_volume")) - 0.31) < 0.01, "Se recupera el volumen de música")
	_check(absf(float(audio_manager.get("sfx_volume")) - 0.63) < 0.01, "Se recupera el volumen de efectos")
	_check(bool(audio_manager.get("master_muted")), "Se recupera el mute")
	_check(int(settings_manager.get("resolution_index")) == 1 and not bool(settings_manager.get("vsync")), "Se recupera la configuración de pantalla")
	_check(bool(settings_manager.get("fullscreen")), "Se recupera la preferencia de pantalla completa")
	_check(String(settings_manager.call("get_binding_label", &"attack")) == "G", "Se recuperan los controles reasignados")

	var main_scene := load("res://scenes/menus/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _wait_frames(3)
	var continue_button := _find_button(main.get("ui_layer"), "CONTINUAR PARTIDA")
	_check(continue_button != null, "El menú ofrece continuar cuando hay una partida activa")
	if continue_button != null:
		continue_button.pressed.emit()
		await _wait_frames(4)
		var resumed_level := main.get("current_level") as Node
		var resumed_player: CharacterBody2D
		if resumed_level != null:
			resumed_player = resumed_level.get("player") as CharacterBody2D
		_check(resumed_level != null and int(resumed_level.get("level_number")) == 1, "Continuar carga el nivel guardado")
		_check(resumed_player != null and resumed_player.global_position.distance_to(Vector2(812, 274)) < 2.0, "Continuar reaparece en el checkpoint guardado")
		if resumed_level != null:
			var active_coins := 0
			for child in resumed_level.get_children():
				if child.is_in_group("coins"):
					active_coins += 1
			_check(active_coins == int(resumed_level.get("total_coins")) - 1, "Reanudar omite los objetos ya recogidos y no duplica recompensas")
		save_manager.call("save_now")
	main.queue_free()
	await _wait_frames(3)

	var active_slot := int(save_manager.get("_active_slot"))
	var active_path: String = save_manager.call("get_slot_path", active_slot)
	_write_text(active_path, "{ corrupto")
	_check(bool(save_manager.call("reload_profile")), "Un slot corrupto se recupera usando su copia válida")
	_check(String(save_manager.get("profile_status")) == "recovered_backup", "El estado informa la recuperación de respaldo")
	_check(int(game_state.get("score")) == 530 and int(game_state.get("highest_unlocked_level")) == 2, "La recuperación no pierde datos válidos")
	var fallback_slot := int(save_manager.get("_active_slot"))
	_check(bool(save_manager.call("is_slot_valid_for_tests", fallback_slot)), "El slot de respaldo sigue íntegro")
	var bad_slot := 1 - fallback_slot
	_check(bool(save_manager.call("save_now")), "Se puede volver a guardar después de recuperar el respaldo")
	_check(bool(save_manager.call("is_slot_valid_for_tests", fallback_slot)), "El nuevo guardado no sobrescribe la copia válida recuperada")
	_check(bool(save_manager.call("is_slot_valid_for_tests", bad_slot)), "El slot dañado se sustituye por una nueva copia validada")

	for slot in 2:
		_write_text(save_manager.call("get_slot_path", slot), "{ inválido")
	_check(not bool(save_manager.call("reload_profile")), "Dos archivos corruptos no cierran el juego")
	_check(String(save_manager.get("profile_status")) == "corrupt", "El perfil corrupto se identifica")
	_check(int(game_state.get("highest_unlocked_level")) == 1, "El perfil inválido vuelve a valores seguros")
	var warning_scene := load("res://scenes/menus/Main.tscn") as PackedScene
	var warning_main := warning_scene.instantiate()
	root.add_child(warning_main)
	await _wait_frames(2)
	_check(_tree_contains_text(warning_main, "No se pudo leer el guardado"), "El menú informa de un perfil corrupto sin cerrar")
	warning_main.queue_free()
	await _wait_frames(2)

	var legacy_data := {"highest_unlocked_level": 3, "best_score": 777}
	var legacy_envelope := {
		"schema_version": 0,
		"revision": 90,
		"data": legacy_data,
		"checksum": save_manager.call("checksum_for_test", legacy_data),
	}
	_write_text(save_manager.call("get_slot_path", 0), JSON.stringify(legacy_envelope))
	_check(bool(save_manager.call("reload_profile")), "La migración acepta el formato anterior")
	_check(int(game_state.get("highest_unlocked_level")) == 3 and int(game_state.get("best_score")) == 777, "La migración conserva progreso reconocible")
	print("=== Lectura, recuperación y migración: %d comprobaciones, %d fallos ===" % [checks, failures])
	save_manager.call("clear_test_storage")
	await create_timer(0.8, true).timeout
	_finish()


func _write_text(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo escribir el archivo de prueba: " + path)
		return
	file.store_string(contents)
	file.close()


func _wait_frames(frames: int) -> void:
	for index in frames:
		await process_frame


func _find_button(parent: Node, text: String) -> Button:
	if parent == null:
		return null
	for node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == text:
			return button
	return null


func _tree_contains_text(node: Node, text: String) -> bool:
	if node is Label and (node as Label).text.contains(text):
		return true
	for child in node.get_children():
		if _tree_contains_text(child, text):
			return true
	return false


func _check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _finish() -> void:
	audio_manager.call("shutdown_for_exit")
	quit(1 if failures > 0 else 0)
