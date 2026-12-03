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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	return true


func reset_bindings() -> void:
	for action: StringName in DEFAULT_BINDINGS:
		InputMap.action_erase_events(action)
		for keycode: Key in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _key_event(keycode))
	bindings_changed.emit()


func _key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.keycode = keycode
	return event
