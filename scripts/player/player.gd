extends CharacterBody2D

signal health_changed(lives: int)
signal died

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")
const PROJECTILE_SCENE := preload("res://scenes/projectiles/Projectile.tscn")
const IDLE_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/idle_0.png"),
	preload("res://assets/personajes/animaciones/idle_1.png"),
	preload("res://assets/personajes/animaciones/idle_2.png"),
	preload("res://assets/personajes/animaciones/idle_3.png"),
]
const WALK_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/walk_0.png"),
	preload("res://assets/personajes/animaciones/walk_1.png"),
	preload("res://assets/personajes/animaciones/walk_2.png"),
	preload("res://assets/personajes/animaciones/walk_3.png"),
]
const RUN_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/run_0.png"),
	preload("res://assets/personajes/animaciones/run_1.png"),
	preload("res://assets/personajes/animaciones/run_2.png"),
	preload("res://assets/personajes/animaciones/run_3.png"),
]
const JUMP_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/jump_0.png"),
	preload("res://assets/personajes/animaciones/jump_1.png"),
	preload("res://assets/personajes/animaciones/jump_2.png"),
	preload("res://assets/personajes/animaciones/jump_3.png"),
]
const FALL_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/fall_0.png"),
	preload("res://assets/personajes/animaciones/fall_1.png"),
	preload("res://assets/personajes/animaciones/fall_2.png"),
	preload("res://assets/personajes/animaciones/fall_3.png"),
]
const DAMAGE_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/fall_0.png"),
]
const ATTACK_FRAMES: Array[Texture2D] = [
	preload("res://assets/personajes/animaciones/attack_0.png"),
	preload("res://assets/personajes/animaciones/attack_1.png"),
	preload("res://assets/personajes/animaciones/attack_2.png"),
]

@export var move_speed := 205.0
@export var run_speed := 310.0
@export var ground_acceleration := 2600.0
@export var air_acceleration := 1400.0
@export var ground_friction := 2200.0
@export var air_friction := 500.0
@export var jump_strength := 425.0
@export var double_jump_unlocked := false
@export var coyote_duration := 0.12
@export var jump_buffer_duration := 0.14
@export var max_fall_speed := 700.0
@export var attack_cooldown := 0.36
@export var max_projectiles := 4
@export var attack_key: Key = KEY_F

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var lives := 3
var invulnerability_time := 0.0
var facing_left := false
var jumps_remaining := 1
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _damage_animation_timer := 0.0
var _damage_lock_timer := 0.0
var _attack_animation_timer := 0.0
var _attack_cooldown_timer := 0.0
var _accept_was_down := false
var _attack_was_down := false
var _is_dead := false


func _ready() -> void:
	add_to_group("player")
	_build_animations()
	lives = int(GameState.get("lives"))
	if GameState.has_ability(&"double_jump"):
		double_jump_unlocked = true
	GameState.ability_unlocked.connect(_on_ability_unlocked)
	sprite.scale = Vector2(0.48, 0.48)
	sprite.position = Vector2(0, -20)
	sprite.play("idle")


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	var grounded_before_move := is_on_floor()
	if grounded_before_move:
		_coyote_timer = coyote_duration
		jumps_remaining = _maximum_jumps()
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	var direction := 0.0
	if Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
		direction -= 1.0
	if Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
		direction += 1.0
	direction = clampf(direction, -1.0, 1.0)

	var run_requested := Input.is_action_pressed("run")
	var target_speed := run_speed if run_requested else move_speed
	var horizontal_acceleration := ground_acceleration if grounded_before_move else air_acceleration
	var horizontal_friction := ground_friction if grounded_before_move else air_friction
	if _damage_lock_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, horizontal_friction * delta)
	elif direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * target_speed, horizontal_acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, horizontal_friction * delta)

	var jump_down := Input.is_action_pressed("jump")
	var accept_down := Input.is_action_pressed("ui_accept")
	var jump_pressed := Input.is_action_just_pressed("jump")
	jump_pressed = jump_pressed or (accept_down and not _accept_was_down)
	_accept_was_down = accept_down

	if jump_pressed:
		_jump_buffer_timer = jump_buffer_duration
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	var jump_held := jump_down or accept_down
	var attack_down := Input.is_action_pressed("attack")
	if not InputMap.has_action("attack"):
		attack_down = Input.is_key_pressed(attack_key)
	var attack_pressed := attack_down and not _attack_was_down
	_attack_was_down = attack_down
	if attack_pressed:
		_try_attack()

	if _jump_buffer_timer > 0.0:
		if grounded_before_move or _coyote_timer > 0.0:
			velocity.y = -jump_strength
			jumps_remaining = _maximum_jumps() - 1
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			AudioManager.play_sfx(&"jump", 70)
		elif double_jump_unlocked and jumps_remaining > 0:
			velocity.y = -jump_strength * 0.9
			jumps_remaining -= 1
			_jump_buffer_timer = 0.0
			AudioManager.play_sfx(&"jump", 70)

	if not grounded_before_move or velocity.y < 0.0:
		var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
		var gravity_scale := 1.0
		if velocity.y < 0.0:
			gravity_scale = 0.72 if jump_held else 1.8
		velocity.y += gravity * gravity_scale * delta
	else:
		velocity.y = 0.0
	velocity.y = minf(velocity.y, max_fall_speed)

	if direction != 0.0:
		facing_left = direction < 0.0
	sprite.flip_h = facing_left

	var was_falling := velocity.y > 0.0
	move_and_slide()
	_check_enemy_collisions(was_falling)
	if was_falling and not grounded_before_move and is_on_floor():
		VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, 20), Color("#d7c09a"), 6)
	_update_animation(run_requested)

	if invulnerability_time > 0.0:
		invulnerability_time = maxf(invulnerability_time - delta, 0.0)
		sprite.visible = int(invulnerability_time * 12.0) % 2 == 0
	else:
		sprite.visible = true
	if _damage_animation_timer > 0.0:
		_damage_animation_timer = maxf(_damage_animation_timer - delta, 0.0)
	if _damage_lock_timer > 0.0:
		_damage_lock_timer = maxf(_damage_lock_timer - delta, 0.0)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	if _attack_animation_timer > 0.0:
		_attack_animation_timer = maxf(_attack_animation_timer - delta, 0.0)


func _build_animations() -> void:
	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")
	_add_animation(sprite_frames, "idle", IDLE_FRAMES, 5.0, true)
	_add_animation(sprite_frames, "walk", WALK_FRAMES, 9.0, true)
	_add_animation(sprite_frames, "run", RUN_FRAMES, 13.0, true)
	_add_animation(sprite_frames, "jump", JUMP_FRAMES, 12.0, false)
	_add_animation(sprite_frames, "fall", FALL_FRAMES, 9.0, true)
	_add_animation(sprite_frames, "attack", ATTACK_FRAMES, 16.0, false)
	# No existe una hoja de daño: se reutiliza una pose de caída y el código añade retroceso/destello.
	_add_animation(sprite_frames, "damage", DAMAGE_FRAMES, 8.0, false)
	sprite.sprite_frames = sprite_frames


func _add_animation(
	sprite_frames: SpriteFrames,
	animation_name: StringName,
	textures: Array[Texture2D],
	fps: float,
	loop: bool
) -> void:
	sprite_frames.add_animation(animation_name)
	sprite_frames.set_animation_speed(animation_name, fps)
	sprite_frames.set_animation_loop(animation_name, loop)
	for frame_texture in textures:
		sprite_frames.add_frame(animation_name, frame_texture)


func _maximum_jumps() -> int:
	return 2 if double_jump_unlocked else 1


func _try_attack() -> void:
	if _is_dead or _attack_cooldown_timer > 0.0:
		return
	if get_tree().get_nodes_in_group("player_projectiles").size() >= max_projectiles:
		return
	var projectile := PROJECTILE_SCENE.instantiate()
	projectile.faction = 0
	get_parent().add_child(projectile)
	var direction := Vector2.LEFT if facing_left else Vector2.RIGHT
	projectile.launch(global_position + Vector2(direction.x * 22.0, -8.0), direction)
	AudioManager.play_sfx(&"shoot", 45)
	_attack_cooldown_timer = attack_cooldown
	_attack_animation_timer = 0.22


func _on_ability_unlocked(ability_id: StringName) -> void:
	if ability_id == &"double_jump":
		double_jump_unlocked = true
		jumps_remaining = _maximum_jumps()


func take_damage(amount: int = 1) -> void:
	_take_hit(amount)


func _check_enemy_collisions(was_falling: bool) -> void:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var other := collision.get_collider()
		if not other is Node or not other.is_in_group("enemies"):
			continue
		if was_falling and global_position.y < other.global_position.y - 8.0:
			other.stomp()
			velocity.y = -jump_strength * 0.48
		else:
			_take_hit(int(other.get("contact_damage")))


func _take_hit(amount: int = 1) -> void:
	if invulnerability_time > 0.0 or _is_dead:
		return
	var hit_position := global_position
	lives = maxi(lives - maxi(amount, 1), 0)
	GameState.set("lives", lives)
	AudioManager.play_sfx(&"damage", 120)
	invulnerability_time = 1.4
	_damage_animation_timer = 0.32
	_damage_lock_timer = 0.16
	velocity.x = 150.0 if facing_left else -150.0
	velocity.y = -160.0
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), hit_position, Color("#ff8b79"), 8)
	health_changed.emit(lives)
	if lives > 0:
		global_position = GameState.get_respawn_position(GameState.current_level, global_position)
		velocity = Vector2.ZERO
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
	elif lives <= 0:
		_is_dead = true
		died.emit()


func _update_animation(run_requested: bool) -> void:
	var next_animation := "idle"
	if _damage_animation_timer > 0.0:
		next_animation = "damage"
	elif _attack_animation_timer > 0.0:
		next_animation = "attack"
	elif not is_on_floor():
		next_animation = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 12.0:
		next_animation = "run" if run_requested else "walk"
	if sprite.animation != next_animation:
		sprite.play(next_animation)

	if _damage_animation_timer > 0.0:
		sprite.modulate = Color("#ff8b79") if int(_damage_animation_timer * 24.0) % 2 == 0 else Color.WHITE
	else:
		sprite.modulate = Color.WHITE
