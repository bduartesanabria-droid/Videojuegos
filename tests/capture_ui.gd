extends SceneTree

const OUTPUT_DIRECTORY := "res://screenshots/etapa6"
var _main: Node
var _game_state: Node


func _initialize() -> void:
	_capture_screens.call_deferred()


func _capture_screens() -> void:
	_game_state = root.get_node_or_null("GameState")
	var save_manager := root.get_node_or_null("SaveManager")
	if _game_state == null or save_manager == null:
		push_error("No se encontraron los autoloads necesarios.")
		quit(1)
		return
	save_manager.call("set_test_storage", "capture_ui", true)
	var directory := ProjectSettings.globalize_path(OUTPUT_DIRECTORY)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("No se pudo crear la carpeta de capturas: " + directory)
		quit(1)
		return
	_game_state.call("reset_run")
	var main_scene := load("res://scenes/menus/Main.tscn") as PackedScene
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _wait_frames(18)
	await _save("menu_principal.png")

	_find_button(_main.get("ui_layer"), "SELECCIONAR NIVEL").pressed.emit()
	await _wait_frames(18)
	await _save("seleccion_niveles.png")

	_main.call("_show_main_menu")
	_find_button(_main.get("ui_layer"), "OPCIONES").pressed.emit()
	await _wait_frames(18)
	await _save("opciones_audio.png")
	_find_button(_main.get("ui_layer"), "PANTALLA").pressed.emit()
	await _wait_frames(3)
	await _save("opciones_pantalla.png")
	_find_button(_main.get("ui_layer"), "CONTROLES").pressed.emit()
	await _wait_frames(3)
	await _save("opciones_controles.png")

	_find_button(_main.get("ui_layer"), "VOLVER").pressed.emit()
	await _wait_frames(1)
	_find_button(_main.get("ui_layer"), "CRÉDITOS").pressed.emit()
	await _wait_frames(18)
	await _save("creditos.png")
	_find_button(_main.get("ui_layer"), "VOLVER").pressed.emit()
	await _wait_frames(1)

	_find_button(_main.get("ui_layer"), "JUGAR").pressed.emit()
	await _wait_frames(18)
	_main.call("_open_pause")
	await _wait_frames(16)
	await _save("pausa.png")
	_find_button(_main.get("ui_layer"), "CONTINUAR").pressed.emit()
	await _wait_frames(3)
	var level := _main.get("current_level") as Node
	level.call("_on_goal_reached")
	await _wait_frames(18)
	await _save("nivel_completado.png")
	_main.call("_show_result", true)
	await _wait_frames(18)
	await _save("victoria_final.png")

	print("Capturas de interfaz de Etapa 6 guardadas en ", OUTPUT_DIRECTORY)
	_main.queue_free()
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager != null:
		audio_manager.call("shutdown_for_exit")
	save_manager.call("clear_test_storage")
	await create_timer(0.8, true).timeout
	await _wait_frames(3)
	quit()


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "%s/%s" % [ProjectSettings.globalize_path(OUTPUT_DIRECTORY), file_name]
	var result := image.save_png(path)
	if result != OK:
		push_error("No se pudo guardar la captura: " + path)
	else:
		print(path)


func _wait_frames(frames: int) -> void:
	for index in frames:
		await process_frame


func _find_button(parent: Node, text: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == text:
			return button
	return null
