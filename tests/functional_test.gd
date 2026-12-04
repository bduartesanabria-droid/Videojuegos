extends SceneTree

var checks := 0
var failures := 0
var game_state: Node
var boss_patterns_seen: Dictionary = {}
var boss_phases_seen: Dictionary = {}
var boss_damage_count := 0
var _completed := false
var _main_instance: Node


func _initialize() -> void:
	_watchdog.call_deferred()
	_run_tests.call_deferred()


func _watchdog() -> void:
	await create_timer(90.0).timeout
	if not _completed:
		failures += 1
		push_error("La suite superó el límite de 90 segundos.")
		_finish()


func _run_tests() -> void:
	print("=== Pruebas funcionales: Aventuras en el Bosque / Etapa 5 ===")
	game_state = root.get_node_or_null("GameState")
	_check(game_state != null, "GameState continúa configurado como autoload")
	if game_state == null:
		_finish()
		return
	var save_manager := root.get_node_or_null("SaveManager")
	_check(save_manager != null, "SaveManager continúa configurado como autoload")
	if save_manager == null:
		_finish()
		return
	save_manager.call("set_test_storage", "functional", true)
	game_state.call("reset_run")
	if not InputMap.has_action("run"):
		InputMap.add_action("run")
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")

	var main_scene := load("res://scenes/menus/Main.tscn") as PackedScene
	_check(main_scene != null, "La escena principal existe")
	if main_scene == null:
		_finish()
		return
	var main := main_scene.instantiate()
	_main_instance = main
	root.add_child(main)
	await _wait_physics(2)
	var start_button := _find_button(main.get("ui_layer"), "JUGAR")
	_check(start_button != null, "El menú inicia la aventura")
	if start_button == null:
		_finish()
		return
	start_button.pressed.emit()
	await _wait_physics(5)

	for level_number in range(1, 6):
		var level := main.get("current_level") as Node
		_check(level != null and int(level.get("level_number")) == level_number, "Se instancia el nivel %d" % level_number)
		if level == null:
			break
		var audio_manager := root.get_node_or_null("AudioManager")
		var expected_music: Array[StringName] = [&"forest", &"deep_forest", &"cave", &"swamp", &"boss"]
		_check(audio_manager != null and StringName(audio_manager.get("current_track")) == expected_music[level_number - 1], "El nivel %d selecciona su música" % level_number)
		await _test_level(level, level_number)
		if level_number == 1:
			await _test_stage4_gameplay(level)
		elif level_number == 2:
			await _test_double_jump_and_shooter(level)
		elif level_number == 3:
			await _test_cave_rewards(level)
		elif level_number == 4:
			_test_swamp_difficulty(level)
		else:
			await _test_final_boss(level)
			if main.get("current_level") != null:
				_check(false, "Vencer al Guardián completa la aventura")
				continue
			_check(true, "Vencer al Guardián completa la aventura")
			_check(int(main.get("level_number")) == 5, "La secuencia final no intenta cargar un sexto nivel")
			var result_layer := main.get("ui_layer") as CanvasLayer
			_check(_find_button(result_layer, "JUGAR DE NUEVO") != null, "La victoria permite reiniciar")
			_check(StringName(audio_manager.get("current_track")) == &"victory", "La victoria cambia a su pista musical")
			_check(_tree_contains_text(result_layer, "Enemigos derrotados"), "La pantalla final presenta estadísticas de combate")
			var retry := _find_button(result_layer, "JUGAR DE NUEVO")
			if retry == null:
				continue
			retry.pressed.emit()
			await _wait_physics(5)
			_check(int(main.get("level_number")) == 1 and int(game_state.get("score")) == 0, "Reiniciar comienza una partida nueva")
			_check(int(game_state.get("lives")) == 3 and game_state.call("has_ability", &"double_jump"), "Reiniciar restablece vidas y conserva habilidades persistentes")
			var restarted_level := main.get("current_level") as Node
			var restarted_player := restarted_level.get("player") as CharacterBody2D
			for hit in 3:
				restarted_player.set("invulnerability_time", 0.0)
				restarted_player.take_damage(1)
			await _wait_physics(3)
			_check(main.get("current_level") == null, "Perder las tres vidas muestra la derrota")
			var menu_button := _find_button(main.get("ui_layer"), "MENÚ PRINCIPAL")
			_check(menu_button != null, "La derrota ofrece regresar al menú")
			if menu_button == null:
				continue
			menu_button.pressed.emit()
			await _wait_physics(2)
			_check(main.get("current_level") == null and main.get("ui_layer") != null, "El menú vuelve a estar disponible")
			var escape := InputEventAction.new()
			escape.action = "ui_cancel"
			escape.pressed = true
			main.call("_unhandled_input", escape)
			_check(main.get("current_level") == null, "Escape regresa al menú después de la victoria")
			continue

		var score_before_transition := int(game_state.get("score"))
		var coins_before_transition := int(game_state.get("coins"))
		var crystals_before_transition := int(game_state.get("crystals"))
		var lives_before_transition := int(game_state.get("lives"))
		var goal := level.get("goal") as Area2D
		var player := level.get("player") as CharacterBody2D
		player.global_position = goal.global_position + Vector2(0, -22)
		player.velocity = Vector2.ZERO
		await _wait_physics(5)
		_check(main.get("current_level") == null, "El portal completa el nivel %d" % level_number)
		_check(int(game_state.get("score")) == score_before_transition, "La puntuación se conserva al salir del nivel %d" % level_number)
		_check(int(game_state.get("coins")) == coins_before_transition, "Las monedas se conservan al salir del nivel %d" % level_number)
		_check(int(game_state.get("crystals")) == crystals_before_transition, "Los cristales se conservan al salir del nivel %d" % level_number)
		_check(int(game_state.get("lives")) == lives_before_transition, "Las vidas se conservan al salir del nivel %d" % level_number)
		var continue_button := _find_button(main.get("ui_layer"), "CONTINUAR")
		_check(continue_button != null, "Se muestra continuar después del nivel %d" % level_number)
		if continue_button == null:
			break
		continue_button.pressed.emit()
		await _wait_physics(5)

	print("=== Resultado: %d comprobaciones, %d fallos ===" % [checks, failures])
	_finish()


func _test_level(level: Node, level_number: int) -> void:
	var expected_names := [
		"Bosque Tranquilo", "Bosque Profundo", "Cueva Misteriosa",
		"Pantano Peligroso", "Guardián del Bosque",
	]
	var expected_lengths := [4100.0, 4900.0, 5200.0, 5700.0, 4700.0]
	_check(String(level.get("level_config")["name"]) == expected_names[level_number - 1], "El nivel %d tiene identidad y datos propios" % level_number)
	var length := float(level.get("level_length"))
	_check(is_equal_approx(length, expected_lengths[level_number - 1]) and length > 3800.0, "El nivel %d tiene un recorrido extenso de %d px" % [level_number, int(length)])

	var player := level.get("player") as CharacterBody2D
	_check(player != null and player.is_in_group("player"), "El nivel %d coloca al protagonista" % level_number)
	if player == null:
		return
	var sprite := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_check(sprite != null and sprite.is_playing(), "El nivel %d conserva las animaciones del protagonista" % level_number)
	if sprite != null:
		var animations_ready := true
		for animation_name in ["idle", "walk", "run", "jump", "fall", "attack", "damage"]:
			if not sprite.sprite_frames.has_animation(animation_name):
				animations_ready = false
		_check(animations_ready, "El nivel %d carga las animaciones de combate y movimiento" % level_number)
	_check(player.global_position.distance_to(Vector2(100, 274)) < 2.0, "El nivel %d comienza en un punto seguro" % level_number)
	var goal := level.get("goal") as Area2D
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	_check(camera != null and camera.position_smoothing_enabled, "El nivel %d usa cámara suavizada" % level_number)
	if camera != null:
		_check(camera.limit_left == 0 and camera.limit_right == int(length), "La cámara del nivel %d respeta sus límites" % level_number)
		_check(camera.limit_bottom == 180, "La cámara del nivel %d mantiene el encuadre vertical" % level_number)
		var camera_start := camera.get_screen_center_position().x
		player.set("invulnerability_time", 10.0)
		player.global_position = Vector2(1050, 274)
		await _wait_physics(18)
		_check(absf(camera.get_screen_center_position().x - camera_start) > 60.0, "La cámara sigue al protagonista en el nivel %d" % level_number)
		var test_camera_right := minf(length, 2500.0)
		camera.limit_right = int(test_camera_right)
		player.global_position = Vector2(test_camera_right - 80.0, 274)
		await _wait_physics(18)
		_check(camera.get_screen_center_position().x <= test_camera_right - 320.0 + 3.0, "La cámara no muestra espacio fuera del límite derecho del nivel %d" % level_number)
		camera.limit_right = int(length)
		player.global_position = Vector2(100, 274)
		player.velocity = Vector2.ZERO
		player.set("invulnerability_time", 0.0)
		await _wait_physics(3)

	var environment := level.get_node_or_null("Environment")
	var parallax := environment.get_node_or_null("ParallaxBackground") as ParallaxBackground if environment != null else null
	_check(parallax != null and _parallax_layer_count(parallax) >= 2, "El nivel %d conserva capas Parallax" % level_number)
	_check(environment != null and int(environment.get("level_number")) == level_number, "El nivel %d carga el bioma correspondiente" % level_number)
	_check(goal != null and goal.global_position.x > length - 150.0, "El nivel %d tiene portal en su tramo final" % level_number)
	_check(level.get_node_or_null("ContinuousGround") != null, "El nivel %d tiene suelo y límites físicos" % level_number)

	var enemies := _enemies(level)
	_check(enemies.size() >= 4, "El nivel %d contiene enemigos distribuidos por el recorrido" % level_number)
	var enemy_positions_safe := true
	for enemy in enemies:
		if enemy.global_position.x < 400.0:
			enemy_positions_safe = false
		for hazard in level.get_children():
			if hazard.is_in_group("hazards") and absf(enemy.global_position.x - hazard.global_position.x) < 80.0:
				enemy_positions_safe = false
	_check(enemy_positions_safe, "El nivel %d no coloca enemigos sobre peligros inevitables" % level_number)
	var modes: Dictionary = {}
	for enemy in enemies:
		modes[int(enemy.get("behavior_mode"))] = true
	_check(modes.size() >= (1 if level_number == 1 else 3), "El nivel %d combina comportamientos de enemigo" % level_number)
	var expected_special_mode := 0 if level_number == 1 else 1 if level_number == 2 else 4 if level_number == 3 else 3 if level_number == 4 else 2
	_check(modes.has(expected_special_mode), "El nivel %d incluye su comportamiento característico" % level_number)

	_check(_find_signal_node(level, &"collected") != null, "El nivel %d ofrece monedas" % level_number)
	_check(_group_count(level, &"crystals") >= 3, "El nivel %d contiene cristales recogibles" % level_number)
	_check(_group_count(level, &"chests") >= 2, "El nivel %d incluye cofres" % level_number)
	_check(_group_count(level, &"secrets") >= 1, "El nivel %d contiene una recompensa secreta opcional" % level_number)
	var secret_chest := _find_group_node(level, &"secrets")
	_check(secret_chest != null and _secret_chest_has_route(level, secret_chest), "El secreto del nivel %d está en una ruta elevada opcional" % level_number)
	if secret_chest != null:
		player.set("invulnerability_time", 100.0)
		player.global_position = secret_chest.global_position + Vector2(-55, -20)
		player.velocity = Vector2.ZERO
		await _wait_physics(6)
		_check(bool(secret_chest.get("_secret_revealed")), "El secreto del nivel %d se revela al explorar su ruta" % level_number)
		player.global_position = Vector2(100, 274)
		player.velocity = Vector2.ZERO
		player.set("invulnerability_time", 0.0)
		await _wait_physics(2)
	_check(_group_count(level, &"checkpoints") >= 1, "El nivel %d incluye checkpoints" % level_number)
	_check(_group_count(level, &"hazards") >= 2, "El nivel %d combina trampas y recorrido" % level_number)
	var moving_platform := _find_group_node(level, &"moving_platforms") as AnimatableBody2D
	_check(moving_platform != null, "El nivel %d utiliza plataformas móviles" % level_number)
	if moving_platform != null:
		var initial_position := moving_platform.global_position
		await _wait_physics(48)
		_check(moving_platform.global_position.distance_to(initial_position) > 2.0, "Una plataforma móvil recorre su ruta en el nivel %d" % level_number)
	if level_number == 2:
		var horizontal_platform := _find_horizontal_platform(level)
		if horizontal_platform != null:
			player.global_position = horizontal_platform.global_position + Vector2(0, -31)
			player.velocity = Vector2.ZERO
			await _wait_physics(5)
			var relative_x := player.global_position.x - horizontal_platform.global_position.x
			await _wait_physics(14)
			_check(player.is_on_floor() and absf((player.global_position.x - horizontal_platform.global_position.x) - relative_x) < 14.0, "La plataforma móvil transporta al protagonista")

	var boss := _find_group_node(level, &"bosses")
	_check((boss != null) == (level_number == 5), "El jefe aparece exclusivamente en el nivel final")
	if level_number == 5:
		_check(is_instance_valid(level.get("boss_music_hook")), "La arena incluye el punto de integración de música de jefe")
		_check(not goal.monitoring, "El portal final permanece bloqueado mientras vive el jefe")


func _test_stage4_gameplay(level: Node) -> void:
	var player := level.get("player") as CharacterBody2D
	player.global_position = Vector2(1650, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	var walk_start := player.global_position.x
	Input.action_press("ui_right")
	await _wait_physics(9)
	Input.action_release("ui_right")
	var walk_distance := player.global_position.x - walk_start
	_check(walk_distance > 12.0, "El protagonista camina con controles horizontales")
	player.global_position = Vector2(1650, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	var run_start := player.global_position.x
	Input.action_press("ui_right")
	Input.action_press("run")
	await _wait_physics(10)
	Input.action_release("ui_right")
	Input.action_release("run")
	var run_distance := player.global_position.x - run_start
	_check(run_distance > walk_distance + 5.0, "Correr supera la velocidad normal")
	player.global_position = Vector2(1650, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	Input.action_press("ui_accept")
	await _wait_physics(1)
	Input.action_release("ui_accept")
	_check(player.velocity.y < 0.0, "El salto básico sigue funcionando")
	player.global_position = Vector2(1650, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	player.global_position = Vector2(390, 222)
	player.velocity = Vector2.ZERO
	for frame in 12:
		await physics_frame
		if player.is_on_floor():
			break
	_check(player.is_on_floor(), "El protagonista puede aterrizar sobre una plataforma")
	Input.action_press("ui_right")
	for frame in 32:
		await physics_frame
		if not player.is_on_floor():
			break
	Input.action_release("ui_right")
	_check(not player.is_on_floor(), "El protagonista puede salir por el borde de una plataforma")
	Input.action_press("ui_accept")
	await _wait_physics(1)
	Input.action_release("ui_accept")
	_check(player.velocity.y < 0.0, "El salto de coyote funciona al abandonar una plataforma")
	player.global_position = Vector2(1650, 260)
	player.velocity = Vector2(0, 250)
	Input.action_press("jump")
	await _wait_physics(1)
	Input.action_release("jump")
	await _wait_physics(10)
	_check(player.velocity.y < 0.0, "El salto en buffer se ejecuta al aterrizar")

	var coin := _find_signal_node(level, &"collected")
	var coins_before := int(game_state.get("coins"))
	var score_before_coin := int(game_state.get("score"))
	player.global_position = coin.global_position
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	_check(int(game_state.get("coins")) == coins_before + 1, "Recoger una moneda incrementa el inventario")
	_check(int(game_state.get("score")) == score_before_coin + int(game_state.get("coin_score")), "La moneda suma su puntuación")
	_check((level.get("coins_label") as Label).text == "%02d" % (coins_before + 1), "El HUD actualiza el contador de monedas")

	var crystal := _find_group_node(level, &"crystals")
	var crystals_before := int(game_state.get("crystals"))
	var crystal_score_before := int(game_state.get("score"))
	player.global_position = crystal.global_position
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	_check(int(game_state.get("crystals")) == crystals_before + 1, "El cristal se registra una sola vez")
	_check(int(game_state.get("score")) == crystal_score_before + int(game_state.get("crystal_score")), "El cristal suma puntuación")

	var chest := _find_group_node(level, &"chests")
	var chest_coins_before := int(game_state.get("coins"))
	chest.call("_on_body_entered", player)
	_check(bool(chest.get("_opened")), "El cofre se abre al tocarlo")
	_check(int(game_state.get("coins")) == chest_coins_before + 5, "El cofre entrega una recompensa")
	chest.call("_on_body_entered", player)
	_check(int(game_state.get("coins")) == chest_coins_before + 5, "El cofre no duplica la recompensa")

	var secret_chest := _find_group_node(level, &"secrets")
	var secret_crystals_before := int(game_state.get("crystals"))
	secret_chest.call("_on_body_entered", player)
	_check(int(game_state.get("crystals")) == secret_crystals_before + 1, "El cofre secreto entrega su cristal")
	secret_chest.call("_on_body_entered", player)
	_check(int(game_state.get("crystals")) == secret_crystals_before + 1, "El cofre secreto no duplica el premio")

	var checkpoint := _find_group_node(level, &"checkpoints")
	checkpoint.call("_on_body_entered", player)
	_check((game_state.get("checkpoint_position") as Vector2).distance_to(checkpoint.global_position + Vector2(0, -22)) < 1.0, "El checkpoint registra una reaparición segura")

	var stomp_enemy := _find_enemy_at(level, 2300.0)
	var stomp_enemy_id := stomp_enemy.get_instance_id() if is_instance_valid(stomp_enemy) else -1
	if stomp_enemy != null:
		stomp_enemy.set("speed", 0.0)
		var lives_before_stomp := int(player.get("lives"))
		player.global_position = stomp_enemy.global_position + Vector2(0, -70)
		player.velocity = Vector2.ZERO
		await physics_frame
		player.velocity.y = 500.0
		await _wait_physics(18)
		_check(not is_instance_valid(stomp_enemy) or stomp_enemy.is_queued_for_deletion(), "El pisotón derrota a un enemigo")
		_check(int(player.get("lives")) == lives_before_stomp, "El pisotón no quita vidas")
	else:
		_check(false, "El nivel inicial ofrece un enemigo para probar el pisotón")

	var projectile_enemy := _find_enemy_other_than(level, stomp_enemy_id)
	if projectile_enemy != null:
		projectile_enemy.set("speed", 0.0)
		player.global_position = projectile_enemy.global_position + Vector2(-65, -1)
		player.velocity = Vector2.ZERO
		player.set("facing_left", false)
		player.call("_try_attack")
		_check(_count_group(&"player_projectiles") > 0, "El ataque crea un proyectil del jugador")
		await _wait_physics(1)
		_check((player.get_node("AnimatedSprite2D") as AnimatedSprite2D).animation == "attack", "El ataque usa su animación")
		await _wait_physics(18)
		_check(not is_instance_valid(projectile_enemy) or projectile_enemy.is_queued_for_deletion(), "El proyectil derrota al enemigo")
		player.set("max_projectiles", 2)
		for shot in 5:
			player.set("_attack_cooldown_timer", 0.0)
			player.call("_try_attack")
		_check(_count_group(&"player_projectiles") == 2, "El límite de proyectiles simultáneos se respeta")
		var active_projectiles := get_nodes_in_group("player_projectiles")
		if not active_projectiles.is_empty():
			var expiring_projectile := active_projectiles[0]
			expiring_projectile.set("max_distance", 1.0)
			await physics_frame
			_check(not is_instance_valid(expiring_projectile) or expiring_projectile.is_queued_for_deletion(), "Los proyectiles se eliminan al agotar su alcance")
		for projectile in get_nodes_in_group("player_projectiles"):
			projectile.queue_free()
		player.set("max_projectiles", 4)
		await _wait_physics(2)
	else:
		_check(false, "El nivel inicial ofrece un blanco para el proyectil")

	var trap := _find_group_node(level, &"hazards")
	game_state.set("lives", 3)
	player.set("lives", 3)
	player.set("invulnerability_time", 0.0)
	trap.call("_on_body_entered", player)
	_check(int(player.get("lives")) == 2 and int(game_state.get("lives")) == 2, "El daño actualiza las vidas persistentes")
	_check((level.get("lives_label") as Label).text == "♥ ♥", "El HUD refleja el daño")
	_check(player.global_position.distance_to(game_state.get("checkpoint_position")) < 2.0, "El daño reaparece en el checkpoint")
	await _wait_physics(1)
	_check((player.get_node("AnimatedSprite2D") as AnimatedSprite2D).animation == "damage", "El daño activa la animación de reacción")
	player.set("invulnerability_time", 0.0)
	trap.call("_on_body_entered", player)
	_check(int(player.get("lives")) == 2, "La trampa respeta su cooldown")


func _test_double_jump_and_shooter(level: Node) -> void:
	var player := level.get("player") as CharacterBody2D
	player.set("invulnerability_time", 100.0)
	var ambusher := _find_enemy_by_behavior(level, 1)
	_check(ambusher != null and not (ambusher.get_node("Sprite2D") as Sprite2D).visible, "El enemigo camuflado espera oculto")
	if ambusher != null:
		player.global_position = ambusher.global_position + Vector2(-30, 0)
		await _wait_physics(32)
		_check((ambusher.get_node("Sprite2D") as Sprite2D).visible, "El enemigo camuflado se revela al detectar al jugador")
		player.global_position = Vector2(100, 274)
		player.velocity = Vector2.ZERO
		await _wait_physics(180)
		_check(not (ambusher.get_node("Sprite2D") as Sprite2D).visible, "El enemigo vuelve a ocultarse tras la emboscada")
	var chaser := _find_enemy_by_behavior(level, 2)
	_check(chaser != null, "El bosque profundo contiene un perseguidor")
	if chaser != null:
		var chaser_start: float = chaser.global_position.x
		player.global_position = chaser.global_position + Vector2(155, -15)
		await _wait_physics(18)
		_check(chaser.global_position.x > chaser_start, "El perseguidor busca al jugador")

	var chest := _find_group_node(level, &"chests")
	_check(int(chest.get("reward_type")) == 2, "El bosque profundo contiene el cofre de habilidad")
	chest.call("_on_body_entered", player)
	_check(game_state.call("has_ability", &"double_jump"), "El cofre desbloquea el doble salto")
	_check(bool(player.get("double_jump_unlocked")), "La habilidad persiste en el protagonista")
	_check((level.get("stats_label") as Label).text.contains("DOBLE SALTO"), "El HUD comunica la habilidad desbloqueada")
	player.global_position = Vector2(1600, 274)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	Input.action_press("ui_accept")
	await _wait_physics(1)
	Input.action_release("ui_accept")
	await _wait_physics(3)
	Input.action_press("ui_accept")
	await _wait_physics(1)
	Input.action_release("ui_accept")
	_check(int(player.get("jumps_remaining")) == 0 and player.velocity.y < 0.0, "El doble salto funciona durante la partida")

	var shooter := _find_enemy_by_behavior(level, 3)
	_check(shooter != null, "El bosque profundo incluye un enemigo tirador")
	if shooter != null:
		game_state.set("lives", 3)
		player.set("lives", 3)
		player.set("invulnerability_time", 0.0)
		player.global_position = shooter.global_position + Vector2(-60, -9)
		player.velocity = Vector2.ZERO
		shooter.set("_attack_timer", 0.0)
		await _wait_physics(2)
		_check(_count_group(&"enemy_projectiles") > 0, "El enemigo de distancia dispara proyectiles")
		await _wait_physics(30)
		_check(int(player.get("lives")) == 2 and int(game_state.get("lives")) == 2, "El proyectil enemigo causa daño una sola vez")


func _test_cave_rewards(level: Node) -> void:
	var chest := _find_group_node(level, &"chests")
	chest.call("_on_body_entered", level.get("player"))
	_check(int(game_state.get("crystals")) >= 3, "El cofre de la cueva recompensa cristales")
	var flyers := 0
	var shooters := 0
	for enemy in _enemies(level):
		if int(enemy.get("behavior_mode")) == 4:
			flyers += 1
		elif int(enemy.get("behavior_mode")) == 3:
			shooters += 1
	_check(flyers >= 2, "La cueva incluye amenazas voladoras")
	_check(shooters >= 2, "La cueva incluye enemigos de ataque a distancia")
	var sturdy := false
	for enemy in _enemies(level):
		if int(enemy.get("health")) >= 2:
			sturdy = true
	_check(sturdy, "La cueva exige más de un impacto contra algunos enemigos")
	var tough_enemy := _find_enemy_by_health(level, 2)
	if tough_enemy != null:
		tough_enemy.take_damage(1)
		_check(int(tough_enemy.get("_remaining_health")) > 0, "El primer impacto no derrota a un enemigo resistente")
	else:
		_check(false, "La cueva tiene un enemigo resistente para probar el daño acumulado")
	var flyer := _find_enemy_by_behavior(level, 4)
	if flyer != null:
		var starting_height: float = flyer.global_position.y
		await _wait_physics(60)
		_check(absf(flyer.global_position.y - starting_height) > 2.0, "El enemigo volador cambia de altura")
	else:
		_check(false, "La cueva tiene enemigos voladores")
	await _wait_physics(1)


func _test_swamp_difficulty(level: Node) -> void:
	var maximum_health := 0
	var combined_traps := 0
	for enemy in _enemies(level):
		maximum_health = maxi(maximum_health, int(enemy.get("health")))
	for trap in level.get_children():
		if trap.is_in_group("hazards") and int(trap.get("damage")) >= 2:
			combined_traps += 1
	_check(maximum_health >= 3, "El pantano incluye enemigos resistentes")
	_check(combined_traps >= 3, "El pantano combina trampas de mayor daño")
	_check(_group_count(level, &"checkpoints") >= 3, "El nivel difícil distribuye checkpoints estratégicos")


func _test_final_boss(level: Node) -> void:
	var boss := _find_group_node(level, &"bosses")
	var player := level.get("player") as CharacterBody2D
	var defeated_before := int(game_state.get("enemies_defeated"))
	_check(boss != null, "La arena del Guardián instancia al jefe")
	if boss == null:
		return
	var maximum_health := int(boss.get("maximum_health"))
	_check(maximum_health >= 18, "El jefe tiene una barra de vida de varias fases")
	var health_bar := level.get("boss_bar") as ProgressBar
	_check(health_bar != null and int(health_bar.max_value) == maximum_health, "El HUD muestra la vida total del jefe")
	boss.phase_changed.connect(_on_boss_phase_changed)
	player.set("invulnerability_time", 100.0)
	player.global_position = boss.global_position + Vector2(-150, -22)
	player.velocity = Vector2.ZERO
	await _wait_physics(4)
	_check(bool(level.get("boss_card").visible), "La barra aparece al entrar en la arena")

	var health_before_invulnerable_hit := int(boss.get("health"))
	boss.take_damage(999)
	_check(int(boss.get("health")) == health_before_invulnerable_hit, "Los ataques del jugador no atraviesan la defensa")

	var vulnerable_wait := 0
	while not bool(boss.get("vulnerable")) and vulnerable_wait < 360:
		await physics_frame
		vulnerable_wait += 1
	_record_boss_pattern(boss)
	_check(bool(boss.get("vulnerable")), "El jefe abre una ventana de vulnerabilidad tras atacar")
	if bool(boss.get("vulnerable")):
		var before_projectile := int(boss.get("health"))
		player.global_position = boss.global_position + Vector2(-110, -22)
		player.velocity = Vector2.ZERO
		player.set("facing_left", false)
		player.call("_try_attack")
		await _wait_physics(14)
		if int(boss.get("health")) < before_projectile:
			boss_damage_count += 1
		_check(int(boss.get("health")) == before_projectile - 1, "Un proyectil hace solo un punto de daño durante la ventana")
		_check(int(health_bar.value) == int(boss.get("health")), "La barra de vida del jefe sigue su daño")

	var frames := 0
	while is_instance_valid(boss) and int(boss.get("health")) > 0 and frames < 2400:
		await physics_frame
		frames += 1
		_record_boss_pattern(boss)
		if bool(boss.get("vulnerable")) and float(boss.get("_hit_cooldown")) <= 0.0:
			var health_before := int(boss.get("health"))
			boss.take_damage(999)
			if int(boss.get("health")) < health_before:
				boss_damage_count += 1
	_check(not is_instance_valid(boss) or int(boss.get("health")) == 0, "El combate permite derrotar al Guardián por etapas")
	_check(boss_damage_count >= maximum_health, "El jefe requiere impactos repetidos y no puede caer de un disparo")
	_check(boss_phases_seen.has(2) and boss_phases_seen.has(3), "El jefe cambia de fase al perder vida")
	_check(boss_patterns_seen.size() == 3, "El jefe utiliza tres patrones de ataque diferenciados")
	_check(_count_group(&"enemy_projectiles") > 0 or boss_patterns_seen.has(2), "El jefe ejecuta ataques a distancia")
	await _wait_physics(8)
	_check(bool(level.get("_boss_defeated")), "La derrota del jefe abre la salida")
	_check((level.get("goal") as Area2D).monitoring, "El portal se activa al vencer al jefe")
	_check(int(game_state.get("enemies_defeated")) == defeated_before + 1, "El jefe suma exactamente una derrota a las estadísticas")
	_check(String(level.get("boss_caption").text).contains("DERROTADO"), "El HUD anuncia la victoria sobre el Guardián")
	_check(_tree_contains_name(level, "PixelBurst"), "La derrota del jefe genera un efecto de victoria")
	await _wait_physics(60)


func _on_boss_phase_changed(phase: int) -> void:
	boss_phases_seen[phase] = true


func _record_boss_pattern(boss: Node) -> void:
	if int(boss.get("current_state")) == 2:
		boss_patterns_seen[int(boss.get("current_attack"))] = true


func _wait_physics(frames: int) -> void:
	for index in frames:
		await physics_frame


func _find_button(parent: Node, button_text: String) -> Button:
	if parent == null:
		return null
	for node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == button_text:
			return button
	return null


func _find_signal_node(parent: Node, signal_name: StringName) -> Node:
	for child in parent.get_children():
		if child.has_signal(signal_name) and not child.is_queued_for_deletion():
			return child
	return null


func _find_group_node(parent: Node, group_name: StringName) -> Node:
	for child in parent.get_children():
		if child.is_in_group(group_name) and not child.is_queued_for_deletion():
			return child
	return null


func _find_enemy_by_behavior(parent: Node, behavior: int) -> Node:
	for enemy in _enemies(parent):
		if int(enemy.get("behavior_mode")) == behavior:
			return enemy
	return null


func _find_enemy_at(parent: Node, minimum_x: float) -> Node:
	for enemy in _enemies(parent):
		if enemy.global_position.x >= minimum_x:
			return enemy
	return null


func _find_enemy_other_than(parent: Node, excluded_instance_id: int) -> Node:
	for enemy in _enemies(parent):
		if enemy.get_instance_id() != excluded_instance_id:
			return enemy
	return null


func _find_enemy_by_health(parent: Node, minimum_health: int) -> Node:
	for enemy in _enemies(parent):
		if int(enemy.get("health")) >= minimum_health:
			return enemy
	return null


func _find_horizontal_platform(parent: Node) -> AnimatableBody2D:
	for platform in parent.get_children():
		if platform.is_in_group("moving_platforms") and int(platform.get("movement_axis")) == 0:
			return platform as AnimatableBody2D
	return null


func _enemies(parent: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in parent.get_children():
		if child.is_in_group("enemies") and not child.is_in_group("bosses") and not child.is_queued_for_deletion():
			result.append(child)
	return result


func _group_count(parent: Node, group_name: StringName) -> int:
	var count := 0
	for child in parent.get_children():
		if child.is_in_group(group_name) and not child.is_queued_for_deletion():
			count += 1
	return count


func _count_group(group_name: StringName) -> int:
	return get_nodes_in_group(group_name).size()


func _secret_chest_has_route(level: Node, chest: Node) -> bool:
	var config: Dictionary = level.get("level_config")
	for platform in config["platforms"]:
		var left: float = float(platform.x)
		var right: float = left + float(platform.z)
		if chest.position.x >= left and chest.position.x <= right and absf(chest.position.y - float(platform.y)) < 1.0:
			return true
	return false


func _parallax_layer_count(parallax: ParallaxBackground) -> int:
	var count := 0
	for child in parallax.get_children():
		if child is ParallaxLayer:
			count += 1
	return count


func _tree_contains_text(node: Node, text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text.contains(text):
		return true
	for child in node.get_children():
		if _tree_contains_text(child, text):
			return true
	return false


func _tree_contains_name(node: Node, expected_name: String) -> bool:
	if node.name == expected_name:
		return true
	for child in node.get_children():
		if _tree_contains_name(child, expected_name):
			return true
	return false


func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)


func _finish() -> void:
	_completed = true
	print("=== Resultado: %d comprobaciones, %d fallos ===" % [checks, failures])
	var save_manager := root.get_node_or_null("SaveManager")
	if save_manager != null:
		save_manager.call("clear_test_storage")
	if is_instance_valid(_main_instance):
		_main_instance.queue_free()
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager != null:
		audio_manager.call("shutdown_for_exit")
	await create_timer(0.8, true).timeout
	await _wait_physics(3)
	quit(1 if failures > 0 else 0)
