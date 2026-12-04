extends SceneTree

const OUTPUT_DIRECTORY := "res://screenshots/etapa5"
const LEVEL_PATHS := [
	"res://scenes/levels/BosqueTranquilo.tscn",
	"res://scenes/levels/BosqueProfundo.tscn",
	"res://scenes/levels/CuevaMisteriosa.tscn",
	"res://scenes/levels/PantanoPeligroso.tscn",
	"res://scenes/levels/GuardianDelBosque.tscn",
]

var _game_state: Node
var _save_manager: Node


func _initialize() -> void:
	_capture_levels.call_deferred()


func _capture_levels() -> void:
	_game_state = root.get_node_or_null("GameState")
	_save_manager = root.get_node_or_null("SaveManager")
	if _game_state == null or _save_manager == null:
		push_error("No se encontraron los autoloads necesarios para capturar.")
		quit(1)
		return
	_save_manager.call("set_test_storage", "capture_levels", true)
	var absolute_directory := ProjectSettings.globalize_path(OUTPUT_DIRECTORY)
	if DirAccess.make_dir_recursive_absolute(absolute_directory) != OK:
		push_error("No se pudo crear la carpeta de capturas: " + absolute_directory)
		quit(1)
		return

	for index in LEVEL_PATHS.size():
		_game_state.call("reset_run")
		var packed_scene := load(LEVEL_PATHS[index]) as PackedScene
		if packed_scene == null:
			push_error("No se pudo cargar la escena: " + LEVEL_PATHS[index])
			quit(1)
			return
		var level := packed_scene.instantiate() as Node2D
		root.add_child(level)
		await _wait_physics(4)
		await _save_capture("nivel_%02d_inicio.png" % (index + 1))

		var secret_chest := _find_group_node(level, &"secrets")
		if secret_chest != null:
			var player := level.get("player") as CharacterBody2D
			player.global_position = secret_chest.global_position + Vector2(-45, -20)
			player.velocity = Vector2.ZERO
			_center_camera_on_player(player)
			await _wait_physics(22)
			await _save_capture("nivel_%02d_ruta_secreta.png" % (index + 1))

		if index == 4:
			var player := level.get("player") as CharacterBody2D
			var boss := level.get("boss") as CharacterBody2D
			player.set("_is_dead", true)
			(player.get_node("AnimatedSprite2D") as AnimatedSprite2D).visible = true
			player.global_position = boss.global_position + Vector2(-140, -22)
			player.velocity = Vector2.ZERO
			_center_camera_on_player(player)
			for frame in 360:
				await physics_frame
				if bool(boss.get("vulnerable")):
					break
			await _wait_physics(8)
			await _save_capture("jefe_guardian_fase1.png")
			player.set("_is_dead", false)
			player.set("facing_left", false)
			player.call("_try_attack")
			await _wait_physics(12)
			await _save_capture("jefe_guardian_impacto.png")

		level.queue_free()
		await process_frame

	print("Capturas de Etapa 5 guardadas en ", OUTPUT_DIRECTORY)
	_save_manager.call("clear_test_storage")
	quit()


func _save_capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "%s/%s" % [ProjectSettings.globalize_path(OUTPUT_DIRECTORY), file_name]
	var result := image.save_png(path)
	if result != OK:
		push_error("No se pudo guardar la captura: " + path)
	else:
		print(path)


func _wait_physics(frames: int) -> void:
	for index in frames:
		await physics_frame


func _center_camera_on_player(player: CharacterBody2D) -> void:
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	camera.drag_horizontal_enabled = false
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()


func _find_group_node(parent: Node, group_name: StringName) -> Node:
	for child in parent.get_children():
		if child.is_in_group(group_name) and not child.is_queued_for_deletion():
			return child
	return null
