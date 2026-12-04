extends Control

signal continue_requested
signal restart_requested
signal options_requested
signal menu_requested

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.035, 0.028, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	UI_THEME.panel(self, Rect2(162, 46, 316, 270), Color(0.025, 0.075, 0.058, 0.96))
	UI_THEME.title(self, "PAUSA", "El bosque espera")
	var resume := UI_THEME.button(self, "CONTINUAR", Rect2(200, 104, 240, 34), true)
	resume.pressed.connect(func() -> void: continue_requested.emit())
	var restart := UI_THEME.button(self, "REINICIAR NIVEL", Rect2(200, 146, 240, 32))
	restart.pressed.connect(func() -> void: restart_requested.emit())
	var options := UI_THEME.button(self, "OPCIONES", Rect2(200, 186, 240, 32))
	options.pressed.connect(func() -> void: options_requested.emit())
	var menu := UI_THEME.button(self, "VOLVER AL MENÚ", Rect2(200, 226, 240, 32))
	menu.pressed.connect(func() -> void: menu_requested.emit())
	UI_THEME.label(self, "ESC  ·  REANUDAR", Rect2(188, 274, 264, 19), 9, Color("#d8e6ab"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.fade_in(self, 0.16)
	resume.grab_focus()
