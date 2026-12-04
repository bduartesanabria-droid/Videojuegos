extends SceneTree

const OUTPUT_DIRECTORY := "res://screenshots/etapa4"

var _game_state: Node
var _save_manager: Node
var _level_scene: PackedScene


func _initialize() -> void:
	_capture_stage4.call_deferred()


func _capture_stage4() -> void:
	_game_state = root.get_node_or_null("GameState")
	_save_manager = root.get_node_or_null("SaveManager")
	_level_scene = load("res://scenes/levels/Level.tscn") as PackedScene
	if _game_state == null or _save_manager == null:
		push_error("No se encontraron los autoloads necesarios para capturar.")
		quit(1)
		return
	_save_manager.call("set_test_storage", "capture_stage4", true)
	var absolute_directory := ProjectSettings.globalize_path(OUTPUT_DIRECTORY)
	if DirAccess.make_dir_recursive_absolute(absolute_directory) != OK:
		push_error("No se pudo crear la carpeta de capturas: " + absolute_directory)
		quit(1)
		return

	var level := await _new_level(1)
	var player := level.get("player") as CharacterBody2D
	player.global_position = Vector2(1000, 274)
	await _wait_physics(24)
	await _save_capture("cristal_cofre_checkpoint.png")
	var checkpoint := _find_group_node(level, "checkpoints")
	if checkpoint != null:
		player.global_position = checkpoint.global_position + Vector2(0, -22)
		player.velocity = Vector2.ZERO
		await _wait_physics(5)
		await _save_capture("checkpoint_activado.png")
	_dispose_level(level)

	level = await _new_level(1)
	player = level.get("player") as CharacterBody2D
	var target := _find_enemy_in_range(level, 1200.0, 1500.0)
	if target != null:
		target.set("speed", 0.0)
		player.global_position = target.global_position + Vector2(-120, 0)
		player.velocity = Vector2.ZERO
		await _wait_physics(3)
		player.call("_try_attack")
		await _wait_physics(1)
		await _save_capture("ataque_proyectil.png")
	else:
		push_error("No se encontró enemigo para capturar el ataque.")
		quit(1)
		return
	_dispose_level(level)

	level = await _new_level(2)
	player = level.get("player") as CharacterBody2D
	player.global_position = Vector2(850, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(18)
	await _save_capture("plataforma_trampa_cofre.png")
	_dispose_level(level)

	level = await _new_level(2)
	player = level.get("player") as CharacterBody2D
	var ambusher := _find_enemy_by_behavior(level, 1)
	if ambusher != null:
		player.global_position = ambusher.global_position + Vector2(-58, 0)
		player.velocity = Vector2.ZERO
		await _wait_physics(26)
		await _save_capture("enemigo_camuflado.png")
	else:
		push_error("No se encontró enemigo camuflado para capturar.")
		quit(1)
		return
	_dispose_level(level)

	level = await _new_level(2)
	player = level.get("player") as CharacterBody2D
	var shooter := _find_enemy_by_behavior(level, 3)
	if shooter != null:
		player.global_position = shooter.global_position + Vector2(-110, -80)
		player.velocity = Vector2.ZERO
		shooter.set("_attack_timer", 0.0)
		await _wait_physics(4)
		await _save_capture("enemigo_tirador.png")
	else:
		push_error("No se encontró enemigo tirador para capturar.")
		quit(1)
		return
	_dispose_level(level)

	level = await _new_level(3)
	player = level.get("player") as CharacterBody2D
	player.global_position = Vector2(650, 274)
	await _wait_physics(16)
	await _save_capture("cristales_cueva.png")
	_dispose_level(level)

	print("Capturas de Etapa 4 guardadas en ", OUTPUT_DIRECTORY)
	_save_manager.call("clear_test_storage")
	quit()


func _new_level(level_number: int) -> Node2D:
	_game_state.call("reset_run")
	var level := _level_scene.instantiate() as Node2D
	level.level_number = level_number
	root.add_child(level)
	await _wait_physics(3)
	return level


func _dispose_level(level: Node) -> void:
	level.queue_free()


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
	for frame in frames:
		await physics_frame


func _find_enemy_in_range(level: Node, minimum_x: float, maximum_x: float) -> Node:
	for child in level.get_children():
		if child.is_in_group("enemies") and child.global_position.x >= minimum_x and child.global_position.x <= maximum_x:
			return child
	return null


func _find_enemy_by_behavior(level: Node, behavior_mode: int) -> Node:
	for child in level.get_children():
		if child.is_in_group("enemies") and int(child.get("behavior_mode")) == behavior_mode:
			return child
	return null


func _find_group_node(level: Node, group_name: StringName) -> Node:
	for child in level.get_children():
		if child.is_in_group(group_name):
			return child
	return null
