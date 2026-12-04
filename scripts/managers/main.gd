extends Node2D

const LEVEL_SCENES: Array[PackedScene] = [
	preload("res://scenes/levels/BosqueTranquilo.tscn"),
	preload("res://scenes/levels/BosqueProfundo.tscn"),
	preload("res://scenes/levels/CuevaMisteriosa.tscn"),
	preload("res://scenes/levels/PantanoPeligroso.tscn"),
	preload("res://scenes/levels/GuardianDelBosque.tscn"),
]
const MAIN_MENU_SCENE := preload("res://scenes/ui/MainMenu.tscn")
const LEVEL_SELECT_SCENE := preload("res://scenes/ui/LevelSelectMenu.tscn")
const OPTIONS_SCENE := preload("res://scenes/ui/OptionsMenu.tscn")
const PAUSE_SCENE := preload("res://scenes/ui/PauseMenu.tscn")
const CREDITS_SCENE := preload("res://scenes/ui/CreditsMenu.tscn")
const RESULTS_SCENE := preload("res://scenes/ui/ResultsMenu.tscn")
const MUSIC_BY_LEVEL: Array[StringName] = [&"forest", &"deep_forest", &"cave", &"swamp", &"boss"]

var current_level: Node2D
var ui_layer: CanvasLayer
var active_screen: Control
var level_number := 1
var selected_level := 1
var collected_coins := 0
var retry_level_number := 1
var current_screen: StringName = &""

var _paused := false
var _waiting_rebind_action: StringName = &""
var _options_return_screen: StringName = &"main"
var _level_entry_snapshot: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioManager.play_music(&"menu")
	_show_main_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.sync_run_from_game_state()
		SaveManager.save_now()


func _input(event: InputEvent) -> void:
	if _waiting_rebind_action.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if SettingsManager.rebind_action(_waiting_rebind_action, key_event):
			if is_instance_valid(active_screen) and active_screen.has_method("binding_updated"):
				active_screen.call("binding_updated", _waiting_rebind_action)
			_waiting_rebind_action = &""
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		return
	if current_level != null:
		if _paused:
			if current_screen == &"pause":
				_resume_game()
			elif current_screen == &"options":
				_show_pause_menu()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
	elif current_screen == &"options" or current_screen == &"credits" or current_screen == &"levels":
		_show_main_menu()
		get_viewport().set_input_as_handled()


func _show_main_menu() -> void:
	var main_menu := MAIN_MENU_SCENE.instantiate() as Control
	main_menu.call("configure", SaveManager.has_resumable_run(), String(SaveManager.get("profile_status")))
	_set_screen_node(main_menu, &"main")
	active_screen.play_requested.connect(_start_game)
	active_screen.continue_requested.connect(_continue_run)
	active_screen.levels_requested.connect(_show_level_select)
	active_screen.options_requested.connect(_open_main_options)
	active_screen.credits_requested.connect(_show_credits)
	active_screen.quit_requested.connect(_quit_game)
	AudioManager.play_music(&"menu")


func _show_level_select() -> void:
	_set_screen(LEVEL_SELECT_SCENE, &"levels")
	active_screen.level_selected.connect(_start_selected_level)
	active_screen.back_requested.connect(_show_main_menu)


func _open_main_options() -> void:
	_open_options(&"main")


func _open_options(return_to: StringName) -> void:
	_options_return_screen = return_to
	_set_screen(OPTIONS_SCENE, &"options")
	active_screen.back_requested.connect(_return_from_options)
	active_screen.rebind_requested.connect(_begin_rebinding)


func _return_from_options() -> void:
	if _paused:
		_show_pause_menu()
	elif _options_return_screen == &"levels":
		_show_level_select()
	else:
		_show_main_menu()


func _show_credits() -> void:
	_set_screen(CREDITS_SCENE, &"credits")
	active_screen.back_requested.connect(_show_main_menu)


func _set_screen(scene: PackedScene, screen_name: StringName) -> void:
	_ensure_ui_layer()
	for child in ui_layer.get_children():
		child.queue_free()
	active_screen = scene.instantiate() as Control
	active_screen.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_layer.add_child(active_screen)
	current_screen = screen_name


func _ensure_ui_layer() -> void:
	if is_instance_valid(ui_layer):
		return
	ui_layer = CanvasLayer.new()
	ui_layer.name = "InterfaceLayer"
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)


func _clear_ui() -> void:
	if is_instance_valid(ui_layer):
		ui_layer.queue_free()
	ui_layer = null
	active_screen = null
	current_screen = &""


func _start_game() -> void:
	_start_level_fresh(1)


func _start_selected_level(requested_level: int) -> void:
	if requested_level < 1 or requested_level > int(GameState.get("highest_unlocked_level")):
		AudioManager.play_sfx(&"damage")
		return
	_start_level_fresh(requested_level)


func _start_level_fresh(starting_level: int) -> void:
	if _paused:
		get_tree().paused = false
		_paused = false
	AudioManager.set_music_ducked(false)
	GameState.reset_run()
	level_number = clampi(starting_level, 1, LEVEL_SCENES.size())
	selected_level = level_number
	collected_coins = 0
	SaveManager.begin_new_run(level_number)
	_load_level()


func _continue_run() -> void:
	var resumed := SaveManager.resume_run()
	if resumed.is_empty():
		_show_main_menu()
		return
	level_number = clampi(int(resumed.get("current_level", 1)), 1, LEVEL_SCENES.size())
	selected_level = level_number
	collected_coins = int(GameState.get("coins"))
	_load_level()


func _load_level() -> void:
	if is_instance_valid(current_level):
		current_level.queue_free()
	current_level = null
	_clear_ui()
	_level_entry_snapshot = GameState.snapshot_run()
	var next_level := LEVEL_SCENES[level_number - 1].instantiate() as Node2D
	next_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	next_level.level_completed.connect(_on_level_completed)
	next_level.game_over.connect(_on_game_over)
	current_level = next_level
	add_child(current_level)
	AudioManager.play_music(MUSIC_BY_LEVEL[level_number - 1])


func _on_level_completed(completed_level: int, _coins: int) -> void:
	GameState.unlock_next_level(completed_level)
	collected_coins = GameState.coins
	if completed_level >= LEVEL_SCENES.size():
		SaveManager.finish_run(true)
		retry_level_number = 1
		AudioManager.play_music(&"victory")
		_show_result(true)
		return
	retry_level_number = completed_level
	SaveManager.advance_after_level(completed_level)
	level_number = completed_level + 1
	_show_intermission(completed_level)


func _on_game_over() -> void:
	_show_result(false)


func _show_intermission(completed_level: int) -> void:
	_remove_level()
	AudioManager.play_sfx(&"portal")
	var data := _result_data(true, false, completed_level)
	_show_results(data)


func _show_result(won: bool) -> void:
	retry_level_number = 1 if won else level_number
	if not won:
		SaveManager.finish_run(false)
	_remove_level()
	var data := _result_data(won, won, level_number)
	_show_results(data)


func _show_results(data: Dictionary) -> void:
	var result := RESULTS_SCENE.instantiate() as Control
	result.configure(data)
	_set_screen_node(result, &"results")
	result.continue_requested.connect(_load_level)
	result.retry_requested.connect(_retry_level)
	result.menu_requested.connect(_return_to_menu)


func _result_data(won: bool, final_result: bool, completed_level: int) -> Dictionary:
	return {
		"won": won,
		"final": final_result,
		"level": completed_level,
		"score": GameState.score,
		"coins": GameState.coins,
		"crystals": GameState.crystals,
		"enemies_defeated": GameState.enemies_defeated,
		"lives": GameState.lives,
		"best_score": GameState.best_score,
		"lifetime_statistics": GameState.lifetime_statistics.duplicate(true),
	}


func _set_screen_node(screen: Control, screen_name: StringName) -> void:
	_ensure_ui_layer()
	for child in ui_layer.get_children():
		child.queue_free()
	active_screen = screen
	active_screen.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_layer.add_child(active_screen)
	current_screen = screen_name


func _open_pause() -> void:
	if current_level == null or _paused:
		return
	_paused = true
	get_tree().paused = true
	AudioManager.set_music_ducked(true)
	AudioManager.play_sfx(&"pause")
	_show_pause_menu()


func _show_pause_menu() -> void:
	_set_screen(PAUSE_SCENE, &"pause")
	active_screen.continue_requested.connect(_resume_game)
	active_screen.restart_requested.connect(_retry_level)
	active_screen.options_requested.connect(func() -> void: _open_options(&"pause"))
	active_screen.menu_requested.connect(_return_to_menu)


func _resume_game() -> void:
	_paused = false
	get_tree().paused = false
	AudioManager.set_music_ducked(false)
	AudioManager.play_sfx(&"ui_accept")
	_clear_ui()


func _retry_level() -> void:
	if current_level == null:
		if retry_level_number == 1 and current_screen == &"results" and GameState.current_level == 5:
			_start_level_fresh(1)
		elif not _level_entry_snapshot.is_empty():
			GameState.restore_run(_level_entry_snapshot)
			level_number = retry_level_number
			SaveManager.resume_current_run(level_number)
			_load_level()
		else:
			_start_level_fresh(1)
		return
	GameState.restore_run(_level_entry_snapshot)
	_paused = false
	get_tree().paused = false
	AudioManager.set_music_ducked(false)
	_load_level()


func _return_to_menu() -> void:
	_paused = false
	get_tree().paused = false
	AudioManager.set_music_ducked(false)
	if current_level != null:
		SaveManager.sync_run_from_game_state()
		SaveManager.save_now()
	_remove_level()
	_show_main_menu()


func _remove_level() -> void:
	if is_instance_valid(current_level):
		current_level.queue_free()
	current_level = null
	if _paused:
		get_tree().paused = false
		_paused = false
	_clear_ui()


func _begin_rebinding(action: StringName) -> void:
	_waiting_rebind_action = action


func _quit_game() -> void:
	AudioManager.play_sfx(&"ui_accept")
	SaveManager.sync_run_from_game_state()
	SaveManager.save_now()
	get_tree().quit()


func _show_title() -> void:
	_return_to_menu()
