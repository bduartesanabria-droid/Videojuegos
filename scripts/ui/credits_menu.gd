extends Control

signal back_requested

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI_THEME.setup_root(self, Color("#a6c58e"))
	UI_THEME.panel(self, Rect2(62, 42, 516, 270), Color(0.025, 0.075, 0.058, 0.96))
	UI_THEME.title(self, "CRÉDITOS", "Aventuras en el Bosque")
	UI_THEME.label(self, "Desarrollo", Rect2(106, 92, 428, 24), 14, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Proyecto Aventuras en el Bosque", Rect2(106, 116, 428, 22), 11, Color("#fff4d2"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Motor", Rect2(106, 150, 428, 20), 12, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Godot Engine 4.7.2 · MIT License", Rect2(106, 170, 428, 20), 10, Color("#fff4d2"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Gráficos", Rect2(106, 201, 428, 20), 12, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Hojas incluidas: autoría/licencia no especificadas. Icono original del proyecto: CC0 1.0.", Rect2(90, 221, 460, 28), 8, Color("#e0e8d1"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Audio", Rect2(106, 250, 428, 18), 11, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.label(self, "Música y efectos originales sintetizados · CC0 1.0", Rect2(90, 267, 460, 18), 8, Color("#e0e8d1"), HORIZONTAL_ALIGNMENT_CENTER)
	var back := UI_THEME.button(self, "VOLVER", Rect2(222, 318, 196, 29))
	back.pressed.connect(func() -> void: back_requested.emit())
	UI_THEME.fade_in(self)
	back.grab_focus()
