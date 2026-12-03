extends Area2D

signal reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	# Portal de madera con marco de piedra, dibujado en bloques tipo pixel art.
	draw_rect(Rect2(-25, -58, 50, 10), Color("#85936a"))
	draw_rect(Rect2(-30, -48, 10, 48), Color("#9ba579"))
	draw_rect(Rect2(20, -48, 10, 48), Color("#9ba579"))
	draw_rect(Rect2(-20, -44, 40, 44), Color("#693b27"))
	draw_rect(Rect2(-14, -38, 28, 38), Color("#301f24"))
	draw_rect(Rect2(5, -31, 5, 5), Color("#f5d76e"))
	draw_rect(Rect2(-30, -20, 10, 10), Color("#aab184"))
	draw_rect(Rect2(20, -20, 10, 10), Color("#aab184"))
	draw_rect(Rect2(-34, 0, 68, 8), Color("#77664b"))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		AudioManager.play_sfx(&"portal", 500)
		reached.emit()
