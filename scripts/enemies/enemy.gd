extends CharacterBody2D

signal defeated(score_reward: int)

const SLIME_TEXTURE := preload("res://assets/enemigos/slime.png")
const GOOMBA_TEXTURE := preload("res://assets/enemigos/goomba.png")
const CAMOUFLAGE_TEXTURE := preload("res://assets/escenarios/decoracion/arbusto.png")
const PROJECTILE_SCENE := preload("res://scenes/projectiles/Projectile.tscn")
const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

enum BehaviorMode { PATROL, CAMOUFLAGED, CHASER, SHOOTER, FLYER }

@export_enum("Patrulla", "Camuflado", "Perseguidor", "Tirador", "Volador")
var behavior_mode: int = BehaviorMode.PATROL
@export var patrol_min := 0.0
@export var patrol_max := 100.0
@export var speed := 48.0
@export var variant := 0
@export_range(1, 8) var health := 1
@export_range(1, 3) var contact_damage := 1
@export var detection_range := 220.0
@export var attack_range := 175.0
@export var attack_cooldown := 1.7
@export_range(0, 100) var score_reward := 20
@export var ambush_delay := 0.38
@export var ambush_active_time := 2.8
@export var projectile_speed := 300.0
@export var persistence_id: StringName = &""

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var cover_sprite: Sprite2D
var direction := -1.0
var _remaining_health := 1
var _attack_timer := 0.0
var _ambush_timer := 0.0
var _active_timer := 0.0
var _hurt_timer := 0.0
var _time := 0.0
var _home_y := 0.0
var _sprite_home := Vector2.ZERO
var _hidden := false
var _defeated := false
var _player: CharacterBody2D


func _ready() -> void:
	add_to_group("enemies")
	_remaining_health = health
	_home_y = global_position.y
	_sprite_home = sprite.position
	sprite.texture = SLIME_TEXTURE if variant % 2 == 0 else GOOMBA_TEXTURE
	sprite.scale = Vector2(0.42, 0.42) if variant % 2 == 0 else Vector2(0.38, 0.38)
	if behavior_mode == BehaviorMode.CAMOUFLAGED:
		cover_sprite = Sprite2D.new()
		cover_sprite.texture = CAMOUFLAGE_TEXTURE
		cover_sprite.position = Vector2(0, -9)
		cover_sprite.scale = Vector2(0.46, 0.46)
		cover_sprite.z_index = 2
		cover_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(cover_sprite)
	match behavior_mode:
		BehaviorMode.CAMOUFLAGED:
			_set_hidden(true)
			sprite.modulate = Color("#71875f")
		BehaviorMode.CHASER:
			sprite.modulate = Color("#d6a165")
		BehaviorMode.SHOOTER:
			sprite.modulate = Color("#bd86c7")
		BehaviorMode.FLYER:
			sprite.modulate = Color("#b1d5e4")
			_home_y = global_position.y - 48.0


func _physics_process(delta: float) -> void:
	if _defeated:
		return
	_time += delta
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		sprite.modulate = Color("#ffaaa0") if int(_hurt_timer * 24.0) % 2 == 0 else Color.WHITE
	else:
		_apply_behavior(delta)
		if behavior_mode == BehaviorMode.PATROL or behavior_mode == BehaviorMode.CAMOUFLAGED:
			sprite.modulate = Color("#71875f") if _hidden else Color.WHITE

	if behavior_mode == BehaviorMode.FLYER and not _hidden:
		sprite.position.y = _sprite_home.y + sin(_time * 3.0) * 2.5
	elif not _hidden:
		sprite.position.y = _sprite_home.y + sin(_time * 5.0) * 1.2
	sprite.flip_h = direction < 0.0


func _apply_behavior(delta: float) -> void:
	var player := _get_player()
	match behavior_mode:
		BehaviorMode.PATROL:
			_patrol(delta)
		BehaviorMode.CAMOUFLAGED:
			_process_ambush(delta, player)
		BehaviorMode.CHASER:
			_process_chaser(delta, player)
		BehaviorMode.SHOOTER:
			_process_shooter(delta, player)
		BehaviorMode.FLYER:
			_process_flyer(delta, player)


func _patrol(delta: float, speed_multiplier: float = 1.0) -> void:
	if global_position.x <= patrol_min:
		direction = 1.0
	elif global_position.x >= patrol_max:
		direction = -1.0
	velocity.x = direction * speed * speed_multiplier
	_apply_gravity(delta)
	move_and_slide()
	if is_on_wall():
		direction *= -1.0


func _process_chaser(delta: float, player: CharacterBody2D) -> void:
	if not is_instance_valid(player) or global_position.distance_to(player.global_position) > detection_range:
		_patrol(delta, 0.75)
		return
	var difference := player.global_position.x - global_position.x
	direction = signf(difference) if absf(difference) > 2.0 else direction
	if absf(difference) > 20.0:
		velocity.x = direction * speed * 1.45
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 3.0 * delta)
	_apply_gravity(delta)
	move_and_slide()


func _process_shooter(delta: float, player: CharacterBody2D) -> void:
	if not is_instance_valid(player):
		_patrol(delta, 0.55)
		return
	var difference := player.global_position - global_position
	if difference.length() <= detection_range:
		direction = signf(difference.x) if absf(difference.x) > 2.0 else direction
		velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		if difference.length() <= attack_range and _attack_timer <= 0.0:
			_shoot_at(player.global_position)
	else:
		_patrol(delta, 0.55)


func _process_flyer(delta: float, player: CharacterBody2D) -> void:
	var difference_x := 0.0
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= detection_range:
		difference_x = player.global_position.x - global_position.x
	elif global_position.x <= patrol_min:
		direction = 1.0
	elif global_position.x >= patrol_max:
		direction = -1.0
	if absf(difference_x) > 2.0:
		direction = signf(difference_x)
	velocity.x = direction * speed * 0.72
	var next_x := global_position.x + velocity.x * delta
	if next_x <= patrol_min:
		global_position.x = patrol_min
		direction = 1.0
	elif next_x >= patrol_max:
		global_position.x = patrol_max
		direction = -1.0
	else:
		global_position.x = next_x
	global_position.y = _home_y + sin(_time * 2.2) * 26.0


func _process_ambush(delta: float, player: CharacterBody2D) -> void:
	if _hidden:
		velocity = Vector2.ZERO
		if is_instance_valid(player) and global_position.distance_to(player.global_position) <= detection_range:
			_ambush_timer += delta
			if _ambush_timer >= ambush_delay:
				_set_hidden(false)
				_active_timer = ambush_active_time
				var tween := create_tween()
				sprite.scale = Vector2(0.2, 0.2)
				tween.tween_property(sprite, "scale", Vector2(0.42, 0.42), 0.16)
				VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, Color("#b5e66f"), 8)
		else:
			_ambush_timer = 0.0
		return

	_active_timer -= delta
	if is_instance_valid(player):
		var difference := player.global_position.x - global_position.x
		if absf(difference) > 2.0:
			direction = signf(difference)
		velocity.x = direction * speed * 1.2
	else:
		velocity.x = direction * speed
	_apply_gravity(delta)
	move_and_slide()
	if _active_timer <= 0.0 and (not is_instance_valid(player) or global_position.distance_to(player.global_position) > detection_range * 1.35):
		_set_hidden(true)
		_ambush_timer = 0.0


func _shoot_at(target: Vector2) -> void:
	var projectile := PROJECTILE_SCENE.instantiate()
	projectile.faction = 1
	projectile.damage = contact_damage
	projectile.speed = projectile_speed
	var travel_direction := (target - global_position).normalized()
	get_parent().add_child(projectile)
	projectile.launch(global_position + travel_direction * 21.0, travel_direction)
	AudioManager.play_sfx(&"shoot", 150)
	_attack_timer = attack_cooldown


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) * delta


func _get_player() -> CharacterBody2D:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	return _player


func _set_hidden(hidden: bool) -> void:
	_hidden = hidden
	sprite.visible = not hidden
	if is_instance_valid(cover_sprite):
		cover_sprite.visible = hidden
	collision_shape.set_deferred("disabled", hidden)
	set_collision_layer_value(1, not hidden)
	set_collision_mask_value(1, not hidden)


func take_damage(amount: int = 1) -> void:
	if _defeated or _hidden:
		return
	_remaining_health = maxi(_remaining_health - maxi(amount, 1), 0)
	if _remaining_health <= 0:
		_die()
	else:
		_hurt_timer = 0.22


func stomp() -> void:
	take_damage(1)


func _die() -> void:
	if _defeated:
		return
	_defeated = true
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	collision_shape.set_deferred("disabled", true)
	GameState.mark_collected(persistence_id)
	defeated.emit(score_reward)
	AudioManager.play_sfx(&"enemy_defeat", 70)
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, Color("#f3d16f"), 10)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 0.12), 0.14)
	tween.tween_callback(queue_free)
