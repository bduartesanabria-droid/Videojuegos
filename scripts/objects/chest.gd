extends Area2D

signal opened(reward_type: int, amount: int)

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")

enum RewardType { COINS, CRYSTALS, ABILITY }

@export_enum("Monedas", "Cristales", "Habilidad") var reward_type: int = RewardType.COINS
@export_range(1, 25) var reward_amount := 5
@export var ability_id: StringName = &"double_jump"
@export var secret_cache := false
@export var persistence_id: StringName = &""

var _opened := false
var _time := 0.0
var _open_progress := 0.0
var _secret_revealed := false


func _ready() -> void:
	add_to_group("chests")
	if secret_cache:
		add_to_group("secrets")
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if secret_cache and not _secret_revealed and not _opened:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 78.0:
			_secret_revealed = true
			queue_redraw()
	if not _opened:
		queue_redraw()


func _draw() -> void:
	if secret_cache and not _secret_revealed and not _opened:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-27, 0), Vector2(-24, -18), Vector2(-15, -25),
			Vector2(-5, -20), Vector2(4, -29), Vector2(17, -22),
			Vector2(25, -12), Vector2(28, 0),
		]), Color("#41683c"))
		draw_rect(Rect2(-21, -8, 12, 6), Color("#5d8a47"))
		draw_rect(Rect2(8, -15, 8, 5), Color("#739c50"))
		return
	var lid_color := Color("#d3a34f") if _opened else Color("#a96b35")
	var body_color := Color("#8b4e2c")
	draw_rect(Rect2(-22, -13, 44, 13), body_color)
	draw_rect(Rect2(-22, -14, 44, 3), Color("#e8bf62"))
	draw_rect(Rect2(-4, -11, 8, 8), Color("#f3d16f"))
	draw_set_transform(Vector2(0, -18), -_open_progress * 0.72, Vector2.ONE)
	draw_rect(Rect2(-20, -6, 40, 12), lid_color)
	draw_rect(Rect2(-19, -6, 38, 2), Color("#f3d16f"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _opened and int(_time * 2.0) % 4 == 0:
		draw_rect(Rect2(13, -26, 3, 3), Color("#fff4b0"))


func _on_body_entered(body: Node2D) -> void:
	if _opened or not body.is_in_group("player"):
		return
	if GameState.has_collected(persistence_id):
		queue_free()
		return
	_opened = true
	GameState.mark_collected(persistence_id)
	set_deferred("monitoring", false)
	var open_tween := create_tween()
	open_tween.tween_method(_set_open_progress, 0.0, 1.0, 0.28)
	match reward_type:
		RewardType.COINS:
			AudioManager.play_sfx(&"chest")
			for index in reward_amount:
				GameState.record_coin()
		RewardType.CRYSTALS:
			AudioManager.play_sfx(&"chest")
			for index in reward_amount:
				GameState.record_crystal()
		RewardType.ABILITY:
			AudioManager.play_sfx(&"ability")
			GameState.unlock_ability(ability_id)
			GameState.award_points(100)
	VISUAL_EFFECTS.spawn_pixel_burst(get_parent(), global_position + Vector2(0, -18), Color("#ffe28a"), 18)
	opened.emit(reward_type, reward_amount)
	queue_redraw()


func _set_open_progress(progress: float) -> void:
	_open_progress = progress
	queue_redraw()
