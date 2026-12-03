extends Area2D

@export_range(1, 3) var damage := 1
@export var damage_cooldown := 1.0

var _cooldown_by_player: Dictionary = {}


func _ready() -> void:
	add_to_group("hazards")
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	for instance_id in _cooldown_by_player.keys():
		_cooldown_by_player[instance_id] = maxf(float(_cooldown_by_player[instance_id]) - delta, 0.0)


func _draw() -> void:
	var spike_color := Color("#c9d0b1")
	for index in 5:
		var x := -29.0 + index * 12.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0), Vector2(x + 6, -20), Vector2(x + 12, 0),
		]), spike_color)
		draw_line(Vector2(x + 6, -20), Vector2(x + 6, 0), Color("#3d5541"), 1.0)
	draw_rect(Rect2(-30, 0, 60, 5), Color("#60402e"))


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or not body.has_method("take_damage"):
		return
	var instance_id := body.get_instance_id()
	if float(_cooldown_by_player.get(instance_id, 0.0)) > 0.0:
		return
	_cooldown_by_player[instance_id] = damage_cooldown
	body.take_damage(damage)
