extends SceneTree

var checks := 0
var failures := 0
var _main: Node
var _settings: Node
var _audio: Node
var _completed := false


func _initialize() -> void:
	_watchdog.call_deferred()
	_run_tests.call_deferred()


func _watchdog() -> void:
	await create_timer(90.0).timeout
	if not _completed:
		failures += 1
		push_error("La suite de interfaz superó el límite de 90 segundos.")
		_finish()


func _run_tests() -> void:
	print("=== Pruebas de interfaz y experiencia: Etapa 6 ===")
	_settings = root.get_node_or_null("SettingsManager")
	_audio = root.get_node_or_null("AudioManager")
	var save_manager := root.get_node_or_null("SaveManager")
	var game_state := root.get_node_or_null("GameState")
	_check(_settings != null, "SettingsManager está configurado")
	_check(_audio != null, "AudioManager está configurado")
	_check(save_manager != null, "SaveManager está configurado")
	_check(game_state != null, "GameState está disponible")
	if _settings == null or _audio == null or save_manager == null or game_state == null:
		_finish()
		return
	save_manager.call("set_test_storage", "ui", true)
	game_state.call("reset_run")

	var main_scene := load("res://scenes/menus/Main.tscn") as PackedScene
	_check(main_scene != null, "La escena Main existe")
	if main_scene == null:
		_finish()
		return
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _wait_frames(3)
	_check(String(_main.get("current_screen")) == "main", "Se muestra el menú principal al iniciar")
	for button_text in ["JUGAR", "SELECCIONAR NIVEL", "OPCIONES", "CRÉDITOS", "SALIR"]:
		_check(_find_button(_main.get("ui_layer"), button_text) != null, "El menú incluye «%s»" % button_text)
	_check(String(_audio.get("current_track")) == "menu", "El menú inicia su música original")
	_audio.call("play_sfx", &"coin")
	var any_sfx_playing := false
	var sfx_players: Array = _audio.get("_sfx_players")
	for sfx_player in sfx_players:
		var player := sfx_player as AudioStreamPlayer
		if player.playing:
			any_sfx_playing = true
	_check(any_sfx_playing, "AudioManager reproduce efectos en su pool")

	var levels_button := _find_button(_main.get("ui_layer"), "SELECCIONAR NIVEL")
	levels_button.pressed.emit()
	await process_frame
	_check(String(_main.get("current_screen")) == "levels", "Se abre la selección de niveles")
	var available_cards := _buttons_containing(_main.get("ui_layer"), "DISPONIBLE")
	var locked_cards := _buttons_containing(_main.get("ui_layer"), "BLOQUEADO")
	_check(available_cards.size() == 1, "Al inicio solo está disponible el primer nivel")
	_check(locked_cards.size() == 4, "Los otros cuatro niveles aparecen bloqueados")
	if not locked_cards.is_empty():
		locked_cards[0].pressed.emit()
	_check(_main.get("current_level") == null, "La interfaz no permite abrir un nivel bloqueado")
	if available_cards.is_empty():
		_finish()
		return
	available_cards[0].pressed.emit()
	await _wait_frames(3)
	_check(_main.get("current_level") != null and int(_main.get("level_number")) == 1, "Seleccionar el primer nivel carga su escena")
	_check(String(_audio.get("current_track")) == "forest", "El bosque inicia su pista propia")

	var current_level := _main.get("current_level") as Node
	var mover := _find_group_node(current_level, &"moving_platforms")
	var player := current_level.get("player") as CharacterBody2D
	player.call("_try_attack")
	await _wait_frames(2)
	var projectile := _find_group_node(current_level, &"player_projectiles") as Node2D
	_check(projectile != null, "La prueba crea un proyectil antes de pausar")
	var projectile_start := projectile.global_position if projectile != null else Vector2.ZERO
	var enemy := _find_group_node(current_level, &"enemies") as Node2D
	var enemy_start := enemy.global_position if enemy != null else Vector2.ZERO
	var lives_start := int(game_state.get("lives"))
	var mover_start := (mover as Node2D).global_position
	var pause_event := InputEventAction.new()
	pause_event.action = "pause"
	pause_event.pressed = true
	_main.call("_unhandled_input", pause_event)
	await process_frame
	_check(paused, "Escape abre el menú y pausa el árbol")
	_check(String(_main.get("current_screen")) == "pause", "La interfaz de pausa queda visible")
	for button_text in ["CONTINUAR", "REINICIAR NIVEL", "OPCIONES", "VOLVER AL MENÚ"]:
		_check(_find_button(_main.get("ui_layer"), button_text) != null, "La pausa incluye «%s»" % button_text)
	_main.call("_open_pause")
	_check(_buttons_containing(_main.get("ui_layer"), "CONTINUAR").size() == 1, "La pausa no crea superposiciones duplicadas")
	await create_timer(0.2, true).timeout
	_check((mover as Node2D).global_position.distance_to(mover_start) < 0.1, "La pausa detiene las plataformas móviles")
	_check(enemy != null and enemy.global_position.distance_to(enemy_start) < 0.1, "La pausa detiene los enemigos")
	_check(projectile != null and projectile.global_position.distance_to(projectile_start) < 0.1, "La pausa congela los proyectiles")
	_check(int(game_state.get("lives")) == lives_start, "El jugador no recibe daño mientras está en pausa")
	var continue_button := _find_button(_main.get("ui_layer"), "CONTINUAR")
	continue_button.pressed.emit()
	await _wait_frames(2)
	_check(not paused and _main.get("current_screen") == "", "Continuar reanuda y oculta la pausa")

	var original_score := int(game_state.get("score"))
	game_state.call("award_points", 777)
	_main.call("_open_pause")
	var restart_button := _find_button(_main.get("ui_layer"), "REINICIAR NIVEL")
	restart_button.pressed.emit()
	await _wait_frames(3)
	_check(not paused, "Reiniciar cierra la pausa")
	_check(_main.get("current_level") != null and int(game_state.get("score")) == original_score, "Reiniciar restaura el estado inicial del nivel")

	_main.call("_return_to_menu")
	await process_frame
	_find_button(_main.get("ui_layer"), "OPCIONES").pressed.emit()
	await process_frame
	_check(String(_main.get("current_screen")) == "options", "Se abre la pantalla de opciones")
	var master_slider := _main.get("active_screen").find_child("VolumeSlider_VOLUMENGENERAL", true, false) as HSlider
	_check(master_slider != null, "Las opciones tienen control de volumen general")
	if master_slider != null:
		master_slider.value = 0.42
		master_slider.value_changed.emit(0.42)
		_check(absf(float(_audio.get("master_volume")) - 0.42) < 0.01, "El volumen general se aplica")
	var music_slider := _main.get("active_screen").find_child("VolumeSlider_MUSICA", true, false) as HSlider
	var sfx_slider := _main.get("active_screen").find_child("VolumeSlider_EFECTOS", true, false) as HSlider
	_check(music_slider != null and sfx_slider != null, "Las opciones separan música y efectos")
	if music_slider != null:
		music_slider.value_changed.emit(0.31)
	_check(absf(float(_audio.get("music_volume")) - 0.31) < 0.01, "El volumen de música se aplica a su bus")
	if sfx_slider != null:
		sfx_slider.value_changed.emit(0.63)
	_check(absf(float(_audio.get("sfx_volume")) - 0.63) < 0.01, "El volumen de efectos se aplica a su bus")
	var mute_button := _find_button(_main.get("ui_layer"), "SILENCIAR TODO")
	mute_button.pressed.emit()
	_check(bool(_audio.get("master_muted")), "Silenciar activa el mute del bus Master")
	_find_button(_main.get("ui_layer"), "RESTAURAR SONIDO").pressed.emit()
	_check(not bool(_audio.get("master_muted")), "Restaurar sonido quita el mute")

	_find_button(_main.get("ui_layer"), "PANTALLA").pressed.emit()
	await process_frame
	var resolution := _main.get("active_screen").find_child("ResolutionSelect", true, false) as OptionButton
	var fullscreen := _main.get("active_screen").find_child("FullscreenToggle", true, false) as CheckBox
	var vsync := _main.get("active_screen").find_child("VSyncToggle", true, false) as CheckBox
	_check(resolution != null and resolution.item_count == 3, "Las opciones ofrecen tres resoluciones de ventana")
	_check(fullscreen != null and vsync != null, "Las opciones muestran pantalla completa y VSync")
	var screen_options: Node = _main.get("active_screen")
	resolution.item_selected.emit(1)
	_check(int(screen_options.get("selected_resolution_index")) == 1, "La resolución seleccionada se aplica en modo ventana")
	screen_options.call("_set_fullscreen", false)
	_check(not bool(screen_options.get("fullscreen_enabled")), "La opción de ventana se aplica")
	screen_options.call("_set_vsync", false)
	_check(not bool(screen_options.get("vsync_enabled")), "VSync se puede desactivar")
	screen_options.call("_set_vsync", true)

	_find_button(_main.get("ui_layer"), "CONTROLES").pressed.emit()
	await process_frame
	var rebind_attack := _main.get("active_screen").find_child("Rebind_attack", true, false) as Button
	_check(rebind_attack != null and rebind_attack.text == "F", "La pantalla muestra la tecla de ataque")
	if rebind_attack != null:
		rebind_attack.pressed.emit()
		var key_event := InputEventKey.new()
		key_event.pressed = true
		key_event.keycode = KEY_G
		key_event.physical_keycode = KEY_G
		_main.call("_input", key_event)
		_check(String(_settings.call("get_binding_label", &"attack")) == "G", "La tecla de ataque se puede reasignar")
	_settings.call("reset_bindings")
	_check(String(_settings.call("get_binding_label", &"attack")) == "F", "Los controles pueden restaurarse")
	_find_button(_main.get("ui_layer"), "VOLVER").pressed.emit()
	await process_frame
	_check(String(_main.get("current_screen")) == "main", "Opciones regresa al menú previo")

	_find_button(_main.get("ui_layer"), "CRÉDITOS").pressed.emit()
	await process_frame
	_check(String(_main.get("current_screen")) == "credits", "Se abre la pantalla de créditos")
	_check(_tree_contains_text(_main.get("active_screen"), "Godot Engine 4.7.2"), "Los créditos muestran el motor y versión")
	_check(_tree_contains_text(_main.get("active_screen"), "CC0 1.0"), "Los créditos declaran la licencia del audio original")
	_find_button(_main.get("ui_layer"), "VOLVER").pressed.emit()
	await process_frame

	_find_button(_main.get("ui_layer"), "JUGAR").pressed.emit()
	await _wait_frames(3)
	current_level = _main.get("current_level") as Node
	current_level.call("_on_goal_reached")
	await process_frame
	_check(int(game_state.get("highest_unlocked_level")) == 2, "Completar el primer nivel desbloquea el segundo")
	_check(_find_button(_main.get("ui_layer"), "CONTINUAR") != null, "La pantalla de nivel completado permite continuar")
	_main.call("_return_to_menu")
	_find_button(_main.get("ui_layer"), "SELECCIONAR NIVEL").pressed.emit()
	await process_frame
	_check(_buttons_containing(_main.get("ui_layer"), "DISPONIBLE").size() == 2, "La selección refleja el progreso desbloqueado")
	_check(_buttons_containing(_main.get("ui_layer"), "BLOQUEADO").size() == 3, "La selección mantiene bloqueados los niveles futuros")

	_check(_audio.get("current_track") != null, "El gestor conserva la pista activa")
	_check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "AudioManager crea buses separados")
	print("=== Resultado UI: %d comprobaciones, %d fallos ===" % [checks, failures])
	_finish()


func _wait_frames(frames: int) -> void:
	for index in frames:
		await process_frame


func _find_button(parent: Node, text: String) -> Button:
	if parent == null:
		return null
	for node in parent.find_children("*", "Button", true, false):
		var candidate := node as Button
		if candidate.text == text:
			return candidate
	return null


func _buttons_containing(parent: Node, text: String) -> Array[Button]:
	var result: Array[Button] = []
	for node in parent.find_children("*", "Button", true, false):
		var candidate := node as Button
		if candidate.text.contains(text):
			result.append(candidate)
	return result


func _find_group_node(parent: Node, group_name: StringName) -> Node:
	for child in parent.get_children():
		if child.is_in_group(group_name):
			return child
	return null


func _tree_contains_text(node: Node, expected_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text.contains(expected_text):
		return true
	for child in node.get_children():
		if _tree_contains_text(child, expected_text):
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
	_completed = true
	paused = false
	var save_manager := root.get_node_or_null("SaveManager")
	if save_manager != null:
		save_manager.call("clear_test_storage")
	if is_instance_valid(_main):
		_main.queue_free()
	_audio.call("shutdown_for_exit")
	await create_timer(0.8, true).timeout
	await _wait_frames(3)
	quit(1 if failures > 0 else 0)
