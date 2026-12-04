extends Control

signal play_requested
signal continue_requested
signal levels_requested
signal options_requested
signal credits_requested
signal quit_requested

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")
const HERO_TEXTURE := preload("res://assets/personajes/idle_0.png")

var _background: TextureRect
var _hero: Sprite2D
var _crystal: Polygon2D
var _time := 0.0
var _has_continue := false
var _save_status := "new"


func configure(has_continue: bool, save_status: String = "new") -> void:
	_has_continue = has_continue
	_save_status = save_status


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI_THEME.setup_root(self, Color("#c1dbb2"))
	_background = get_node("MenuBackground") as TextureRect
	_background.scale = Vector2(1.05, 1.05)
	_background.position = Vector2(-16, -8)
	var shade := get_node("MenuShade") as ColorRect
	shade.color = Color(0.015, 0.055, 0.045, 0.45)

	UI_THEME.panel(self, Rect2(19, 18, 346, 324), Color(0.025, 0.075, 0.058, 0.9))
	UI_THEME.label(self, "UNA AVENTURA DE PLATAFORMAS", Rect2(39, 38, 300, 20), 9, Color("#d8e6ab"))
	UI_THEME.label(self, "AVENTURAS", Rect2(34, 60, 350, 47), 32, Color("#fff4d1"))
	UI_THEME.label(self, "EN EL BOSQUE", Rect2(37, 105, 350, 38), 24, Color("#f3c95f"))
	UI_THEME.label(self, "EXPLORA  ·  SALTA  ·  DESCUBRE", Rect2(39, 148, 300, 20), 10, Color("#f0f3db"))
	var accent := ColorRect.new()
	accent.position = Vector2(39, 171)
	accent.size = Vector2(285, 3)
	accent.color = Color("#e7bd53")
	add_child(accent)

	var button_start_y := 187.0
	if _has_continue:
		var continue_button := UI_THEME.button(self, "CONTINUAR PARTIDA", Rect2(42, 181, 282, 27), true)
		continue_button.pressed.connect(func() -> void: continue_requested.emit())
		button_start_y = 211.0
	var play_button := UI_THEME.button(self, "JUGAR", Rect2(42, button_start_y, 282, 27 if _has_continue else 29), not _has_continue)
	play_button.pressed.connect(func() -> void: play_requested.emit())
	var level_button := UI_THEME.button(self, "SELECCIONAR NIVEL", Rect2(42, button_start_y + 32, 282, 27 if _has_continue else 29))
	level_button.pressed.connect(func() -> void: levels_requested.emit())
	var options_button := UI_THEME.button(self, "OPCIONES", Rect2(42, button_start_y + 64, 282, 27 if _has_continue else 29))
	options_button.pressed.connect(func() -> void: options_requested.emit())
	var final_row_y := button_start_y + 96
	var credits_button := UI_THEME.button(self, "CRÉDITOS", Rect2(42, final_row_y, 136 if _has_continue else 136, 27 if _has_continue else 29))
	credits_button.pressed.connect(func() -> void: credits_requested.emit())
	var quit_button := UI_THEME.button(self, "SALIR", Rect2(188, final_row_y, 136, 27 if _has_continue else 29))
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	if _save_status == "corrupt":
		UI_THEME.label(self, "AVISO: No se pudo leer el guardado. Se iniciará una partida nueva.", Rect2(22, 344, 596, 14), 7, Color("#ffd2bd"), HORIZONTAL_ALIGNMENT_CENTER)
	elif _save_status == "recovered_backup":
		UI_THEME.label(self, "Se recuperó el progreso desde una copia de respaldo.", Rect2(22, 344, 596, 14), 7, Color("#ffe28a"), HORIZONTAL_ALIGNMENT_CENTER)

	var ground_shadow := ColorRect.new()
	ground_shadow.position = Vector2(389, 308)
	ground_shadow.size = Vector2(166, 9)
	ground_shadow.color = Color(0.035, 0.07, 0.035, 0.65)
	add_child(ground_shadow)
	_hero = Sprite2D.new()
	_hero.texture = HERO_TEXTURE
	_hero.position = Vector2(468, 254)
	_hero.scale = Vector2(0.76, 0.76)
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_hero)
	_crystal = Polygon2D.new()
	_crystal.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(13, -7), Vector2(10, 14),
		Vector2(0, 22), Vector2(-10, 14), Vector2(-13, -7),
	])
	_crystal.color = Color("#68dcf4")
	_crystal.position = Vector2(553, 190)
	add_child(_crystal)
	var crystal_shine := Polygon2D.new()
	crystal_shine.polygon = PackedVector2Array([Vector2(-2, -15), Vector2(3, -6), Vector2(-2, 1), Vector2(-6, -7)])
	crystal_shine.color = Color("#f0ffff", 0.85)
	_crystal.add_child(crystal_shine)
	UI_THEME.label(self, "640 × 360  ·  CINCO NIVELES  ·  TRES VIDAS", Rect2(358, 324, 267, 18), 8, Color("#fff0bd"), HORIZONTAL_ALIGNMENT_CENTER)
	UI_THEME.fade_in(self)
	play_button.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	_hero.position.y = 254.0 + sin(_time * 1.7) * 2.5
	_crystal.position.y = 190.0 + sin(_time * 2.2) * 5.0
	_background.position.x = -16.0 + sin(_time * 0.22) * 3.0
