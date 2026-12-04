extends Area2D

signal collected

const COIN_TEXTURE := preload("res://assets/objetos/moneda.png")
const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

@onready var sprite: Sprite2D = $Sprite2D
@export var persistence_id: StringName = &""
var _time := 0.0
var _start_y := 0.0


func _ready() -> void:
	add_to_group("coins")
	sprite.texture = COIN_TEXTURE
	sprite.scale = Vector2(0.48, 0.48)
	_start_y = position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	position.y = _start_y + sin(_time * 3.2) * 4.0


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position, Color("#ffe28a"), 10)
		GameState.record_coin(persistence_id)
		AudioManager.play_sfx(&"coin", 25)
		collected.emit()
		queue_free()
