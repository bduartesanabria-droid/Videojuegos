extends AnimatableBody2D

@export_enum("Horizontal", "Vertical") var movement_axis := 0
@export_range(20.0, 240.0) var travel_distance := 110.0
@export_range(20.0, 180.0) var speed := 58.0
@export_range(0.0, 2.0) var pause_at_ends := 0.35

var _start_position := Vector2.ZERO
var _phase := 0.0
var _wait_timer := 0.0
var _direction := 1.0


func _ready() -> void:
	add_to_group("moving_platforms")
	_start_position = position
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _wait_timer > 0.0:
		_wait_timer = maxf(_wait_timer - delta, 0.0)
		return
	var axis := Vector2.RIGHT if movement_axis == 0 else Vector2.UP
	_phase += speed * _direction * delta
	if absf(_phase) >= travel_distance:
		_phase = signf(_phase) * travel_distance
		_direction *= -1.0
		_wait_timer = pause_at_ends
	position = _start_position + axis * _phase


func _draw() -> void:
	draw_rect(Rect2(-56, -8, 112, 16), Color("#9b6135"))
	draw_rect(Rect2(-56, -9, 112, 5), Color("#6a9c45"))
	for x in [-42.0, -14.0, 14.0, 42.0]:
		draw_rect(Rect2(x, -2, 4, 4), Color("#70472e"))
