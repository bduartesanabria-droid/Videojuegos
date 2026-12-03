extends RefCounted

const FOREST_BACKGROUND := preload("res://assets/escenarios/bosque.png")


static func setup_root(root: Control, background_tint: Color = Color.WHITE) -> void:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var background := TextureRect.new()
	background.name = "MenuBackground"
	background.texture = FOREST_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.modulate = background_tint
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	var shade := ColorRect.new()
	shade.name = "MenuShade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.018, 0.045, 0.042, 0.48)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)


static func panel(parent: Node, rect: Rect2, tint: Color = Color(0.035, 0.09, 0.075, 0.95)) -> Panel:
	var panel_node := Panel.new()
	panel_node.position = rect.position
	panel_node.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color("#d5b95f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 3
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	panel_node.add_theme_stylebox_override("panel", style)
	parent.add_child(panel_node)
	return panel_node


static func label(
	parent: Node,
	text: String,
	rect: Rect2,
	font_size: int = 14,
	color: Color = Color("#fff4d2"),
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var label_node := Label.new()
	label_node.text = text
	label_node.position = rect.position
	label_node.size = rect.size
	label_node.horizontal_alignment = align
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_node.add_theme_font_size_override("font_size", font_size)
	label_node.add_theme_color_override("font_color", color)
	label_node.add_theme_color_override("font_outline_color", Color("#20352d"))
	label_node.add_theme_constant_override("outline_size", 2)
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label_node)
	return label_node


static func button(
	parent: Node,
	text: String,
	rect: Rect2,
	primary: bool = false,
	disabled: bool = false
) -> Button:
	var button_node := Button.new()
	button_node.text = text
	button_node.position = rect.position
	button_node.size = rect.size
	button_node.disabled = disabled
	button_node.focus_mode = Control.FOCUS_ALL
	button_node.add_theme_font_size_override("font_size", 13 if primary else 11)
	button_node.add_theme_color_override("font_color", Color("#26362a"))
	button_node.add_theme_color_override("font_hover_color", Color("#1b2b25"))
	button_node.add_theme_color_override("font_pressed_color", Color("#1b2b25"))
	var normal := _button_style(Color("#edc45e") if primary else Color("#d5b96f"))
	var hover := _button_style(Color("#ffe28a") if primary else Color("#f0d98f"))
	var pressed := _button_style(Color("#d4a84e") if primary else Color("#c7ab5a"))
	var disabled_style := _button_style(Color("#59665b"))
	button_node.add_theme_stylebox_override("normal", normal)
	button_node.add_theme_stylebox_override("hover", hover)
	button_node.add_theme_stylebox_override("pressed", pressed)
	button_node.add_theme_stylebox_override("focus", hover)
	button_node.add_theme_stylebox_override("disabled", disabled_style)
	if disabled:
		button_node.add_theme_color_override("font_disabled_color", Color("#b2b7a4"))
	button_node.mouse_entered.connect(_on_button_hover.bind(button_node))
	button_node.mouse_exited.connect(_on_button_exit.bind(button_node))
	button_node.pressed.connect(func() -> void: AudioManager.play_sfx(&"ui_accept"))
	parent.add_child(button_node)
	return button_node


static func title(parent: Node, text: String, subtitle: String = "") -> void:
	label(parent, text, Rect2(24, 16, 592, 32), 23, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
	if not subtitle.is_empty():
		label(parent, subtitle, Rect2(36, 47, 568, 19), 10, Color("#d8e6ab"), HORIZONTAL_ALIGNMENT_CENTER)


static func fade_in(node: CanvasItem, duration: float = 0.22) -> void:
	node.modulate.a = 0.0
	var tween := node.create_tween()
	tween.tween_property(node, "modulate:a", 1.0, duration)


static func _button_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#fff0b3")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	return style


static func _on_button_hover(button_node: Button) -> void:
	if button_node.disabled:
		return
	var tween := button_node.create_tween()
	tween.tween_property(button_node, "scale", Vector2(1.035, 1.035), 0.09)
	AudioManager.play_sfx(&"ui_hover", 55)


static func _on_button_exit(button_node: Button) -> void:
	var tween := button_node.create_tween()
	tween.tween_property(button_node, "scale", Vector2.ONE, 0.09)
