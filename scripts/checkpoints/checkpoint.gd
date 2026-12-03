extends Area2D

signal activated(position: Vector2)

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

@export_range(1, 5) var level_number := 1
@export var respawn_offset := Vector2(0, -22)

var is_active := false


func _ready() -> void:
	add_to_group("checkpoints")
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	var flag_color := Color("#f5d76e") if is_active else Color("#a94f3b")
	draw_rect(Rect2(-3, -62, 6, 62), Color("#62442f"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(2, -60), Vector2(32, -52), Vector2(2, -39),
	]), flag_color)
	draw_rect(Rect2(-10, -1, 20, 4), Color("#604a35"))


func _on_body_entered(body: Node2D) -> void:
	if is_active or not body.is_in_group("player"):
		return
	is_active = true
	GameState.set_checkpoint(level_number, global_position + respawn_offset)
	AudioManager.play_sfx(&"checkpoint")
	activated.emit(GameState.checkpoint_position)
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, -48), Color("#ffe28a"), 12)
	queue_redraw()
