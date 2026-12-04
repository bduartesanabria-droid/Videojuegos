extends Control

signal continue_requested
signal retry_requested
signal menu_requested

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

var result_data: Dictionary = {}


func configure(data: Dictionary) -> void:
	result_data = data.duplicate(true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var won := bool(result_data.get("won", false))
	var final_victory := bool(result_data.get("final", false))
	UI_THEME.setup_root(self, Color("#adc597") if won else Color("#6a7667"))
	UI_THEME.panel(self, Rect2(75, 38, 490, 284), Color(0.025, 0.075, 0.058, 0.97))
	var title_text := "¡BOSQUE SALVADO!" if final_victory else "¡NIVEL COMPLETADO!" if won else "FIN DE LA AVENTURA"
	UI_THEME.title(self, title_text, "La aventura continúa" if won and not final_victory else "Gracias por jugar" if final_victory else "Puedes volver a intentarlo")

	var score := int(result_data.get("score", 0))
	var best_score := int(result_data.get("best_score", score))
	var coins := int(result_data.get("coins", 0))
	var crystals := int(result_data.get("crystals", 0))
	var enemies := int(result_data.get("enemies_defeated", 0))
	var lives := int(result_data.get("lives", 0))
	var lifetime: Dictionary = result_data.get("lifetime_statistics", {})
	var level := int(result_data.get("level", 1))
	if won and not final_victory:
		UI_THEME.label(self, "FASE %02d COMPLETADA" % level, Rect2(105, 88, 430, 25), 15, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
		UI_THEME.label(self, "Monedas recogidas: %d" % coins, Rect2(100, 121, 440, 22), 11, Color("#fff4d2"), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UI_THEME.label(self, "PUNTUACIÓN   %06d" % score, Rect2(105, 94, 430, 23), 13, Color("#f5d276"), HORIZONTAL_ALIGNMENT_CENTER)
		UI_THEME.label(self, "Monedas  %d     Cristales  %d" % [coins, crystals], Rect2(100, 122, 440, 21), 11, Color("#fff4d2"), HORIZONTAL_ALIGNMENT_CENTER)
		UI_THEME.label(self, "Enemigos derrotados  %d     Vidas  %d" % [enemies, lives], Rect2(96, 149, 448, 21), 10, Color("#d8e6ab"), HORIZONTAL_ALIGNMENT_CENTER)
		UI_THEME.label(self, "RÉCORD PERSONAL   %06d" % best_score, Rect2(105, 173, 430, 20), 10, Color("#e8d78d"), HORIZONTAL_ALIGNMENT_CENTER)
		if final_victory:
			UI_THEME.label(
				self,
				"ACUMULADO  ·  M %d  C %d  E %d" % [
					int(lifetime.get("coins", 0)),
					int(lifetime.get("crystals", 0)),
					int(lifetime.get("enemies_defeated", 0)),
				],
				Rect2(96, 193, 448, 18),
				8,
				Color("#d8e6ab"),
				HORIZONTAL_ALIGNMENT_CENTER
			)

	var primary_text := "CONTINUAR" if won and not final_victory else "JUGAR DE NUEVO" if final_victory else "REINTENTAR NIVEL"
	var primary_y := 190.0 if won and not final_victory else 215.0 if final_victory else 203.0
	var primary := UI_THEME.button(self, primary_text, Rect2(181, primary_y, 278, 34), true)
	if won and not final_victory:
		primary.pressed.connect(func() -> void: continue_requested.emit())
	else:
		primary.pressed.connect(func() -> void: retry_requested.emit())
	var retry := UI_THEME.button(self, "REINTENTAR NIVEL", Rect2(181, 230, 278, 30))
	retry.visible = won and not final_victory
	retry.pressed.connect(func() -> void: retry_requested.emit())
	var menu_y := 267.0 if won and not final_victory else 284.0 if final_victory else 251.0
	var menu := UI_THEME.button(self, "MENÚ PRINCIPAL", Rect2(181, menu_y, 278, 30))
	menu.pressed.connect(func() -> void: menu_requested.emit())
	UI_THEME.fade_in(self)
	primary.grab_focus()
