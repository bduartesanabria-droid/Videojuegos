extends Node

signal stats_changed(score: int, coins: int, crystals: int)
signal checkpoint_changed(level_number: int, position: Vector2)
signal ability_unlocked(ability_id: StringName)
signal progression_changed(highest_unlocked_level: int)

@export var coin_score := 10
@export var crystal_score := 50
@export var enemy_score := 20

var score := 0
var coins := 0
var crystals := 0
var lives := 3
var enemies_defeated := 0
var current_level := 1
var highest_unlocked_level := 1
var checkpoint_level := 0
var checkpoint_position := Vector2.ZERO
var unlocked_abilities: Dictionary = {}


func reset_run() -> void:
	score = 0
	coins = 0
	crystals = 0
	lives = 3
	enemies_defeated = 0
	current_level = 1
	checkpoint_level = 0
	checkpoint_position = Vector2.ZERO
	unlocked_abilities.clear()
	stats_changed.emit(score, coins, crystals)


func begin_level(level_number: int, spawn_position: Vector2) -> void:
	current_level = level_number
	if checkpoint_level != level_number:
		set_checkpoint(level_number, spawn_position)


func unlock_next_level(completed_level: int) -> void:
	var next_level := clampi(completed_level + 1, 1, 5)
	if next_level <= highest_unlocked_level:
		return
	highest_unlocked_level = next_level
	progression_changed.emit(highest_unlocked_level)


func snapshot_run() -> Dictionary:
	return {
		"score": score,
		"coins": coins,
		"crystals": crystals,
		"lives": lives,
		"enemies_defeated": enemies_defeated,
		"current_level": current_level,
		"checkpoint_level": checkpoint_level,
		"checkpoint_position": checkpoint_position,
		"unlocked_abilities": unlocked_abilities.duplicate(true),
	}


func restore_run(snapshot: Dictionary) -> void:
	score = int(snapshot.get("score", 0))
	coins = int(snapshot.get("coins", 0))
	crystals = int(snapshot.get("crystals", 0))
	lives = int(snapshot.get("lives", 3))
	enemies_defeated = int(snapshot.get("enemies_defeated", 0))
	current_level = int(snapshot.get("current_level", 1))
	checkpoint_level = int(snapshot.get("checkpoint_level", 0))
	checkpoint_position = snapshot.get("checkpoint_position", Vector2.ZERO)
	unlocked_abilities = snapshot.get("unlocked_abilities", {}).duplicate(true)
	stats_changed.emit(score, coins, crystals)
	for ability_id in unlocked_abilities:
		ability_unlocked.emit(ability_id)


func record_coin() -> void:
	coins += 1
	_award(coin_score)


func record_crystal(points: int = -1) -> void:
	crystals += 1
	_award(crystal_score if points < 0 else points)


func record_enemy_defeat(points: int = -1) -> void:
	enemies_defeated += 1
	_award(enemy_score if points < 0 else points)


func award_points(points: int) -> void:
	_award(maxi(points, 0))


func _award(points: int) -> void:
	score += points
	stats_changed.emit(score, coins, crystals)


func set_checkpoint(level_number: int, position: Vector2) -> void:
	checkpoint_level = level_number
	checkpoint_position = position
	checkpoint_changed.emit(level_number, position)


func get_respawn_position(level_number: int, fallback: Vector2) -> Vector2:
	if checkpoint_level == level_number:
		return checkpoint_position
	return fallback


func unlock_ability(ability_id: StringName) -> void:
	if unlocked_abilities.has(ability_id):
		return
	unlocked_abilities[ability_id] = true
	ability_unlocked.emit(ability_id)


func has_ability(ability_id: StringName) -> bool:
	return bool(unlocked_abilities.get(ability_id, false))
