extends CharacterBody2D

signal health_changed(current_health: int, maximum_health: int)
signal phase_changed(phase: int)
signal defeated(score_reward: int)

const PROJECTILE_SCENE := preload("res://scenes/projectiles/Projectile.tscn")
const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

enum CombatState { WAITING, TELEGRAPH, ATTACKING, RECOVERY, DEFEATED }
enum AttackPattern { ROOT_STRIKE, CHARGE, SEED_VOLLEY }

@export_range(6, 40) var maximum_health := 20
@export_range(1, 200) var score_reward := 300
@export var arena_min_x := 3890.0
@export var arena_max_x := 4280.0
@export var contact_damage := 1

var health := 20
var phase := 1
var vulnerable := false
var current_state: CombatState = CombatState.WAITING
var current_attack: AttackPattern = AttackPattern.ROOT_STRIKE

var _state_timer := 1.0
var _hit_cooldown := 0.0
var _attack_direction := -1.0
var _attack_hit_applied := false
var _time := 0.0
var _hurt_flash := 0.0
var _defeat_started := false
var _player: CharacterBody2D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	health = maximum_health
	health_changed.emit(health, maximum_health)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if current_state == CombatState.DEFEATED:
		return
	_time += delta
	_hit_cooldown = maxf(_hit_cooldown - delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_update_phase()

	if not is_on_floor():
		velocity.y += float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) * delta
	else:
		velocity.y = 0.0

	if current_state == CombatState.WAITING:
		var nearby_player := _get_player()
		if not is_instance_valid(nearby_player) or global_position.distance_to(nearby_player.global_position) > 720.0:
			velocity.x = 0.0
			move_and_slide()
			_clamp_to_arena()
			return

	match current_state:
		CombatState.WAITING:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_begin_telegraph()
		CombatState.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_start_attack()
		CombatState.ATTACKING:
			_update_attack(delta)
		CombatState.RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				vulnerable = false
				current_state = CombatState.WAITING
				_state_timer = maxf(0.35, 1.15 - float(phase - 1) * 0.3)
		CombatState.DEFEATED:
			return

	move_and_slide()
	_clamp_to_arena()
	queue_redraw()


func _begin_telegraph() -> void:
	current_attack = (int(current_attack) + 1) % 3
	var player := _get_player()
	if is_instance_valid(player):
		_attack_direction = signf(player.global_position.x - global_position.x)
		if is_zero_approx(_attack_direction):
			_attack_direction = -1.0
	current_state = CombatState.TELEGRAPH
	_state_timer = maxf(0.38, 0.7 - float(phase - 1) * 0.1)
	_attack_hit_applied = false


func _start_attack() -> void:
	current_state = CombatState.ATTACKING
	match current_attack:
		AttackPattern.ROOT_STRIKE:
			_state_timer = 0.34
			_hit_player_in_range(128.0)
		AttackPattern.CHARGE:
			_state_timer = maxf(0.34, 0.56 - float(phase - 1) * 0.06)
			velocity.x = _attack_direction * (235.0 + float(phase - 1) * 42.0)
		AttackPattern.SEED_VOLLEY:
			_state_timer = 0.42
			_fire_seed_volley()


func _update_attack(delta: float) -> void:
	_state_timer -= delta
	if current_attack == AttackPattern.CHARGE:
		velocity.x = _attack_direction * (235.0 + float(phase - 1) * 42.0)
		if not _attack_hit_applied:
			_hit_player_in_range(52.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
	if _state_timer <= 0.0:
		current_state = CombatState.RECOVERY
		vulnerable = true
		_state_timer = 1.12 if phase == 1 else 0.94 if phase == 2 else 0.78


func _hit_player_in_range(reach: float) -> void:
	var player := _get_player()
	if not is_instance_valid(player) or _attack_hit_applied:
		return
	if absf(player.global_position.x - global_position.x) <= reach and absf(player.global_position.y - global_position.y) <= 68.0:
		player.take_damage(contact_damage)
		_attack_hit_applied = true
		VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), player.global_position, Color("#ff986b"), 8)


func _fire_seed_volley() -> void:
	var player := _get_player()
	if not is_instance_valid(player):
		return
	var base_direction := (player.global_position - global_position).normalized()
	var spread := 0.2 if phase < 3 else 0.29
	for angle in [-spread, 0.0, spread]:
		var projectile := PROJECTILE_SCENE.instantiate()
		projectile.faction = 1
		projectile.speed = 250.0 + float(phase - 1) * 32.0
		projectile.damage = 1
		get_parent().add_child(projectile)
		var travel_direction := base_direction.rotated(angle)
		projectile.launch(global_position + travel_direction * 42.0 + Vector2(0, -32), travel_direction)
	AudioManager.play_sfx(&"shoot", 260)


func _update_phase() -> void:
	var next_phase := 1 if health > maximum_health * 0.66 else 2 if health > maximum_health * 0.33 else 3
	if next_phase != phase:
		phase = next_phase
		phase_changed.emit(phase)
		VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, -45), Color("#e8a4ff"), 20)


func _clamp_to_arena() -> void:
	if global_position.x < arena_min_x:
		global_position.x = arena_min_x
		velocity.x = 0.0
	elif global_position.x > arena_max_x:
		global_position.x = arena_max_x
		velocity.x = 0.0


func _get_player() -> CharacterBody2D:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	return _player


func take_damage(_amount: int = 1) -> void:
	if current_state == CombatState.DEFEATED or not vulnerable or _hit_cooldown > 0.0:
		return
	health = maxi(health - 1, 0)
	_hit_cooldown = 0.16
	_hurt_flash = 0.22
	health_changed.emit(health, maximum_health)
	AudioManager.play_sfx(&"boss_hit", 80)
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, -36), Color("#fff1a8"), 12)
	if health <= 0:
		_die()


func stomp() -> void:
	take_damage(1)


func _die() -> void:
	if _defeat_started:
		return
	_defeat_started = true
	current_state = CombatState.DEFEATED
	vulnerable = false
	velocity = Vector2.ZERO
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	$CollisionShape2D.set_deferred("disabled", true)
	GameState.mark_collected(&"boss_forest_guardian")
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, -40), Color("#ffe28a"), 34)
	defeated.emit(score_reward)
	AudioManager.play_sfx(&"boss_defeat")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.75)
	tween.parallel().tween_property(self, "scale", Vector2(1.25, 0.15), 0.75)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var body_color := Color("#fff1a8") if _hurt_flash > 0.0 else Color("#67513e")
	var leaf_color := Color("#8ab34d") if phase == 1 else Color("#cb7953") if phase == 2 else Color("#a56ad0")
	if current_state == CombatState.TELEGRAPH:
		leaf_color = Color("#f3d16f") if int(_time * 12.0) % 2 == 0 else Color("#ff8b67")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-31, -8), Vector2(-27, -49), Vector2(-17, -67), Vector2(-5, -72),
		Vector2(9, -70), Vector2(24, -54), Vector2(31, -12), Vector2(23, -3),
		Vector2(-23, -3),
	]), body_color)
	draw_rect(Rect2(-27, -51, 54, 15), leaf_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -52), Vector2(-36, -69), Vector2(-15, -64),
		Vector2(-4, -75), Vector2(5, -64), Vector2(25, -72), Vector2(22, -52),
	]), Color("#526d38"))
	draw_rect(Rect2(-17, -44, 9, 8), Color("#fff3c4"))
	draw_rect(Rect2(8, -44, 9, 8), Color("#fff3c4"))
	draw_rect(Rect2(-13, -42, 4, 5), Color("#342a2b"))
	draw_rect(Rect2(10, -42, 4, 5), Color("#342a2b"))
	draw_rect(Rect2(-12, -24, 24, 6), Color("#352a2a"))
	draw_rect(Rect2(-25, -18, 50, 9), Color("#8b6341"))
	draw_rect(Rect2(-22, -9, 15, 8), Color("#42352d"))
	draw_rect(Rect2(7, -9, 15, 8), Color("#42352d"))
	if vulnerable:
		draw_rect(Rect2(-10, -61, 20, 4), Color("#fff3a3"))
	if current_state == CombatState.TELEGRAPH:
		draw_arc(Vector2(0, -3), 54.0, 0.0, TAU, 24, Color("#ffe17a", 0.85), 2.0)
