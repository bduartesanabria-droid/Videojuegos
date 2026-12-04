extends Area2D

signal crystal_collected(points: int)

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

@export var score_value := 50
@export var bob_height := 5.0
@export var bob_speed := 2.8
@export var crystal_color := Color("#73e5ff")
@export var persistence_id: StringName = &""

var _start_y := 0.0
var _time := 0.0
var _collected := false


func _ready() -> void:
	add_to_group("crystals")
	_start_y = position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	position.y = _start_y + sin(_time * bob_speed) * bob_height
	queue_redraw()


func _draw() -> void:
	var pulse := 0.12 + (sin(_time * 3.0) + 1.0) * 0.05
	var glow := PackedVector2Array([
		Vector2(0, -25), Vector2(17, 0), Vector2(0, 25), Vector2(-17, 0),
	])
	draw_colored_polygon(glow, Color(crystal_color, pulse))

	var gem := PackedVector2Array([
		Vector2(0, -20), Vector2(10, -5), Vector2(7, 14),
		Vector2(0, 20), Vector2(-8, 12), Vector2(-10, -5),
	])
	draw_colored_polygon(gem, crystal_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-2, -15), Vector2(3, -6), Vector2(-2, 2), Vector2(-6, -6),
	]), Color("#eaffff", 0.9))
	draw_polyline(PackedVector2Array([
		Vector2(0, -20), Vector2(10, -5), Vector2(7, 14), Vector2(0, 20),
		Vector2(-8, 12), Vector2(-10, -5), Vector2(0, -20),
	]), Color("#214c72"), 2.0)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)
	GameState.record_crystal(score_value, persistence_id)
	AudioManager.play_sfx(&"crystal", 35)
	crystal_collected.emit(score_value)
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, crystal_color, 14)
	queue_free()
