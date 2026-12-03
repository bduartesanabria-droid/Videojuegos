extends Area2D

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

@export var speed := 420.0
@export var damage := 1
@export var max_distance := 620.0

var faction := 0 # 0 = jugador, 1 = enemigo.
var direction := Vector2.RIGHT
var _origin := Vector2.ZERO
var _launched := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if faction == 0:
		add_to_group("projectiles")
		add_to_group("player_projectiles")
	else:
		add_to_group("projectiles")
		add_to_group("enemy_projectiles")
	queue_redraw()


func launch(start_position: Vector2, travel_direction: Vector2) -> void:
	direction = travel_direction.normalized()
	global_position = start_position
	_origin = start_position
	rotation = direction.angle()
	_launched = true
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _launched:
		return
	global_position += direction * speed * delta
	if global_position.distance_to(_origin) >= max_distance:
		queue_free()


func _draw() -> void:
	var color := Color("#a8f06a") if faction == 0 else Color("#ff785f")
	var points := PackedVector2Array([
		Vector2(-10, -3), Vector2(-4, -6), Vector2(5, -4),
		Vector2(10, 0), Vector2(5, 4), Vector2(-4, 6), Vector2(-10, 3),
	])
	draw_colored_polygon(points, color)
	draw_line(Vector2(-4, 0), Vector2(5, 0), Color("#fff3c4"), 2.0)


func _on_body_entered(body: Node2D) -> void:
	if faction == 0:
		if body.is_in_group("player"):
			return
		if body.is_in_group("enemies"):
			if body.has_method("take_damage"):
				body.take_damage(damage)
			VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, Color("#caff8c"), 6)
			queue_free()
		elif body is StaticBody2D or body is TileMapLayer:
			queue_free()
	else:
		if body.is_in_group("player"):
			if body.has_method("take_damage"):
				body.take_damage(damage)
			VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, Color("#ff9a79"), 6)
			queue_free()
		elif body is StaticBody2D or body is TileMapLayer:
			queue_free()
