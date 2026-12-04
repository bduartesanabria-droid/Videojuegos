extends Control

signal level_selected(level_number: int)
signal back_requested

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")
const LEVEL_NAMES := [
	"Bosque tranquilo",
	"Bosque profundo",
	"Cueva misteriosa",
	"Pantano peligroso",
	"Guardián del bosque",
]
const LEVEL_ART := [
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/cueva.png"),
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/decoracion/ruinas_piedra.png"),
]
const LEVEL_TINTS := [
	Color("#bde59d"), Color("#819978"), Color("#aaa8e1"), Color("#a5b16b"), Color("#d8ad69"),
]

var _highest_unlocked := 1
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI_THEME.setup_root(self, Color("#a9c394"))
	UI_THEME.title(self, "SELECCIONAR NIVEL", "La aventura abre nuevos caminos al completar cada fase")
	UI_THEME.panel(self, Rect2(15, 70, 610, 235), Color(0.025, 0.075, 0.058, 0.91))
	_highest_unlocked = int(GameState.get("highest_unlocked_level"))
	var positions := [
		Vector2(26, 82), Vector2(225, 82), Vector2(424, 82),
		Vector2(125, 188), Vector2(324, 188),
	]
	for index in LEVEL_NAMES.size():
		var number := index + 1
		var available := number <= _highest_unlocked
		var status := "DISPONIBLE" if available else "BLOQUEADO"
		var caption := "%02d  ·  %s\n%s" % [number, LEVEL_NAMES[index].to_upper(), status]
		var card_rect := Rect2(positions[index], Vector2(190, 96))
		var art := TextureRect.new()
		art.position = card_rect.position
		art.size = card_rect.size
		art.texture = LEVEL_ART[index]
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.modulate = LEVEL_TINTS[index]
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		var shade := ColorRect.new()
		shade.position = card_rect.position
		shade.size = card_rect.size
		shade.color = Color(0.015, 0.045, 0.035, 0.52 if available else 0.78)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		var button := UI_THEME.button(self, caption, card_rect, available, not available)
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.03, 0.08, 0.06, 0.4)
		card_style.border_color = Color("#d5b95f")
		card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(3)
		var card_hover := card_style.duplicate() as StyleBoxFlat
		card_hover.bg_color = Color(0.12, 0.24, 0.13, 0.56)
		button.add_theme_stylebox_override("normal", card_style)
		button.add_theme_stylebox_override("hover", card_hover)
		button.add_theme_stylebox_override("pressed", card_hover)
		button.add_theme_font_size_override("font_size", 9)
		button.add_theme_color_override("font_color", Color("#fff4d2"))
		button.add_theme_color_override("font_disabled_color", Color("#b2b7a4"))
		button.add_theme_color_override("font_outline_color", Color("#20352d"))
		button.add_theme_constant_override("outline_size", 2)
		button.pressed.connect(_on_level_pressed.bind(number))
		_buttons.append(button)
	var back := UI_THEME.button(self, "VOLVER", Rect2(230, 316, 180, 30))
	back.pressed.connect(func() -> void: back_requested.emit())
	GameState.progression_changed.connect(_refresh_unlocks)
	UI_THEME.fade_in(self)
	_buttons[0].grab_focus()


func _on_level_pressed(level_number: int) -> void:
	if level_number > int(GameState.get("highest_unlocked_level")):
		return
	level_selected.emit(level_number)


func _refresh_unlocks(highest_unlocked: int) -> void:
	_highest_unlocked = highest_unlocked
	for index in _buttons.size():
		var available := index + 1 <= highest_unlocked
		_buttons[index].disabled = not available
		_buttons[index].text = "%02d  ·  %s\n%s" % [
			index + 1,
			LEVEL_NAMES[index].to_upper(),
			"DISPONIBLE" if available else "BLOQUEADO",
		]
