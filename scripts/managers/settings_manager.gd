extends Node

signal bindings_changed

const DEFAULT_BINDINGS := {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"jump": [KEY_SPACE, KEY_W, KEY_UP, KEY_ENTER],
	&"run": [KEY_SHIFT],
	&"attack": [KEY_F],
	&"pause": [KEY_ESCAPE],
}

const CONTROL_NAMES := {
	&"move_left": "Mover a la izquierda",
	&"move_right": "Mover a la derecha",
	&"jump": "Saltar",
	&"run": "Correr",
	&"attack": "Atacar",
	&"pause": "Pausa",
}

var resolution_index := 0
var fullscreen := false
var vsync := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	vsync = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	var current_size := DisplayServer.window_get_size()
	resolution_index = 0 if current_size.x <= 1280 else 1 if current_size.x <= 1600 else 2
	for action: StringName in DEFAULT_BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			for keycode: Key in DEFAULT_BINDINGS[action]:
				InputMap.action_add_event(action, _key_event(keycode))


func get_control_names() -> Array[StringName]:
	var result: Array[StringName] = []
	for action: StringName in DEFAULT_BINDINGS:
		result.append(action)
	return result


func get_control_name(action: StringName) -> String:
	return String(CONTROL_NAMES.get(action, action))


func get_binding_label(action: StringName) -> String:
	var names: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			var keycode := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
			names.append(OS.get_keycode_string(keycode))
	return " / ".join(names) if not names.is_empty() else "Sin asignar"


func rebind_action(action: StringName, event: InputEventKey) -> bool:
	if not DEFAULT_BINDINGS.has(action):
		return false
	var replacement := event.duplicate() as InputEventKey
	replacement.pressed = false
	replacement.echo = false
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, replacement)
	bindings_changed.emit()
	_notify_settings_changed()
	return true


func reset_bindings() -> void:
	for action: StringName in DEFAULT_BINDINGS:
		InputMap.action_erase_events(action)
		for keycode: Key in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _key_event(keycode))
	bindings_changed.emit()
	_notify_settings_changed()


func export_settings() -> Dictionary:
	return {
		"resolution_index": resolution_index,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"controls": export_bindings(),
	}


func export_bindings() -> Dictionary:
	var bindings: Dictionary = {}
	for action: StringName in DEFAULT_BINDINGS:
		var keycodes: Array[int] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key_event := event as InputEventKey
				var keycode := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
				keycodes.append(int(keycode))
		bindings[String(action)] = keycodes
	return bindings


func import_settings(data: Dictionary) -> void:
	resolution_index = clampi(int(data.get("resolution_index", 0)), 0, 2)
	fullscreen = bool(data.get("fullscreen", false))
	vsync = bool(data.get("vsync", true))
	import_bindings(data.get("controls", {}))
	_apply_display_settings()


func import_bindings(data: Dictionary) -> void:
	for action: StringName in DEFAULT_BINDINGS:
		var saved_events: Variant = data.get(String(action), null)
		if not saved_events is Array or (saved_events as Array).is_empty():
			continue
		var keycodes: Array[int] = []
		for value in saved_events:
			var keycode := int(value)
			if keycode > KEY_NONE and keycode <= 2147483647:
				keycodes.append(keycode)
		if keycodes.is_empty():
			continue
		InputMap.action_erase_events(action)
		for keycode in keycodes:
			InputMap.action_add_event(action, _key_event(keycode))
	bindings_changed.emit()


func set_resolution(value: int) -> void:
	resolution_index = clampi(value, 0, 2)
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_size(_resolution_size(resolution_index))
	_notify_settings_changed()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if not fullscreen:
		DisplayServer.window_set_size(_resolution_size(resolution_index))
	_notify_settings_changed()


func set_vsync(enabled: bool) -> void:
	vsync = enabled
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	_notify_settings_changed()


func _resolution_size(index: int) -> Vector2i:
	var sizes: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	return sizes[clampi(index, 0, sizes.size() - 1)]


func _apply_display_settings() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if not fullscreen:
		DisplayServer.window_set_size(_resolution_size(resolution_index))


func _notify_settings_changed() -> void:
	if is_instance_valid(SaveManager):
		SaveManager.settings_changed()


func _key_event(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.keycode = keycode
	return event
