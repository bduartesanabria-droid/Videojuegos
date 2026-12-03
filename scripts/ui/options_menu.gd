extends Control

signal back_requested
signal rebind_requested(action: StringName)

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")
const PAGE_AUDIO := 0
const PAGE_SCREEN := 1
const PAGE_CONTROLS := 2
const PAGE_NAMES := ["AUDIO", "PANTALLA", "CONTROLES"]

var _content: Control
var _selected_page := PAGE_AUDIO
var _binding_buttons: Dictionary = {}
var _mute_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI_THEME.setup_root(self, Color("#bbcdb1"))
	UI_THEME.title(self, "OPCIONES", "Ajusta sonido, pantalla y controles")
	UI_THEME.panel(self, Rect2(31, 76, 578, 231), Color(0.025, 0.075, 0.058, 0.94))
	for index in PAGE_NAMES.size():
		var tab := UI_THEME.button(self, PAGE_NAMES[index], Rect2(78 + index * 162, 63, 154, 28), index == PAGE_AUDIO)
		tab.pressed.connect(_show_page.bind(index))
	_content = Control.new()
	_content.position = Vector2(49, 96)
	_content.size = Vector2(542, 192)
	add_child(_content)
	_show_page(PAGE_AUDIO)
	var back := UI_THEME.button(self, "VOLVER", Rect2(220, 318, 200, 30))
	back.pressed.connect(func() -> void: back_requested.emit())
	UI_THEME.fade_in(self)


func binding_updated(action: StringName) -> void:
	if not _binding_buttons.has(action):
		return
	var button := _binding_buttons[action] as Button
	button.text = SettingsManager.get_binding_label(action)


func _show_page(page: int) -> void:
	_selected_page = page
	for child in _content.get_children():
		child.queue_free()
	_binding_buttons.clear()
	match page:
		PAGE_AUDIO:
			_build_audio_page()
		PAGE_SCREEN:
			_build_screen_page()
		PAGE_CONTROLS:
			_build_controls_page()


func _build_audio_page() -> void:
	_add_volume_slider("VOLUMEN GENERAL", AudioManager.master_volume, 3, 10, func(value: float) -> void: AudioManager.set_master_volume(value))
	_add_volume_slider("MÚSICA", AudioManager.music_volume, 3, 58, func(value: float) -> void: AudioManager.set_music_volume(value))
	_add_volume_slider("EFECTOS", AudioManager.sfx_volume, 3, 106, func(value: float) -> void: AudioManager.set_sfx_volume(value))
	_mute_button = UI_THEME.button(_content, "SILENCIAR TODO" if not AudioManager.master_muted else "RESTAURAR SONIDO", Rect2(156, 145, 230, 31))
	_mute_button.pressed.connect(_toggle_mute)
	UI_THEME.label(_content, "Los ajustes se aplican al instante en esta sesión.", Rect2(20, 179, 500, 14), 8, Color("#d8e6ab"), HORIZONTAL_ALIGNMENT_CENTER)


func _add_volume_slider(title: String, current_value: float, x: float, y: float, callback: Callable) -> void:
	UI_THEME.label(_content, title, Rect2(x + 10, y, 150, 25), 9, Color("#fff4d2"))
	var slider := HSlider.new()
	slider.name = "VolumeSlider_%s" % title.replace(" ", "").replace("Ú", "U").replace("Ó", "O")
	slider.position = Vector2(x + 170, y + 1)
	slider.size = Vector2(260, 23)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = current_value
	slider.focus_mode = Control.FOCUS_ALL
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color("#405848")
	track_style.set_corner_radius_all(3)
	var track_highlight := StyleBoxFlat.new()
	track_highlight.bg_color = Color("#d5b95f")
	track_highlight.set_corner_radius_all(3)
	slider.add_theme_stylebox_override("slider", track_style)
	slider.add_theme_stylebox_override("grabber_area", track_highlight)
	slider.add_theme_stylebox_override("grabber_area_highlight", track_highlight)
	var track := ColorRect.new()
	track.position = Vector2(x + 187, y + 10)
	track.size = Vector2(225, 3)
	track.color = Color("#8f854e")
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(track)
	_content.add_child(slider)
	var value_label := UI_THEME.label(_content, "%d%%" % roundi(current_value * 100.0), Rect2(x + 440, y, 60, 25), 9, Color("#f5d276"), HORIZONTAL_ALIGNMENT_RIGHT)
	slider.value_changed.connect(func(value: float) -> void:
		callback.call(value)
		value_label.text = "%d%%" % roundi(value * 100.0)
	)


func _toggle_mute() -> void:
	var muted := AudioManager.toggle_muted()
	_mute_button.text = "RESTAURAR SONIDO" if muted else "SILENCIAR TODO"
	AudioManager.play_sfx(&"ui_accept")


func _build_screen_page() -> void:
	UI_THEME.label(_content, "RESOLUCIÓN DE VENTANA", Rect2(20, 10, 230, 27), 10, Color("#fff4d2"))
	var resolution := OptionButton.new()
	resolution.name = "ResolutionSelect"
	resolution.position = Vector2(280, 9)
	resolution.size = Vector2(220, 30)
	resolution.add_item("1280 × 720", 0)
	resolution.add_item("1600 × 900", 1)
	resolution.add_item("1920 × 1080", 2)
	var option_style := StyleBoxFlat.new()
	option_style.bg_color = Color("#d5b95f")
	option_style.border_color = Color("#fff0b3")
	option_style.set_border_width_all(2)
	option_style.set_corner_radius_all(2)
	resolution.add_theme_stylebox_override("normal", option_style)
	resolution.add_theme_stylebox_override("hover", option_style)
	resolution.add_theme_color_override("font_color", Color("#26362a"))
	resolution.add_theme_font_size_override("font_size", 10)
	var current_size := DisplayServer.window_get_size()
	var current_item := 0 if current_size.x <= 1280 else 1 if current_size.x <= 1600 else 2
	resolution.select(current_item)
	resolution.item_selected.connect(_on_resolution_selected)
	_content.add_child(resolution)
	var fullscreen := CheckBox.new()
	fullscreen.name = "FullscreenToggle"
	fullscreen.text = "PANTALLA COMPLETA"
	fullscreen.position = Vector2(20, 56)
	fullscreen.size = Vector2(240, 28)
	fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.add_theme_color_override("font_color", Color("#fff4d2"))
	fullscreen.add_theme_font_size_override("font_size", 10)
	fullscreen.toggled.connect(_set_fullscreen)
	_content.add_child(fullscreen)
	var vsync := CheckBox.new()
	vsync.name = "VSyncToggle"
	vsync.text = "SINCRONIZACIÓN VERTICAL"
	vsync.position = Vector2(20, 93)
	vsync.size = Vector2(270, 28)
	vsync.button_pressed = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	vsync.add_theme_color_override("font_color", Color("#fff4d2"))
	vsync.add_theme_font_size_override("font_size", 10)
	vsync.toggled.connect(_set_vsync)
	_content.add_child(vsync)
	UI_THEME.label(_content, "Resolución interna fija: 640 × 360 · Pixel Art sin deformación.", Rect2(20, 142, 495, 24), 9, Color("#d8e6ab"))


func _on_resolution_selected(index: int) -> void:
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_size(sizes[index])


func _set_fullscreen(enabled: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _set_vsync(enabled: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)


func _build_controls_page() -> void:
	var actions := SettingsManager.get_control_names()
	for index in actions.size():
		var action: StringName = actions[index]
		var y := 1.0 + index * 22.0
		UI_THEME.label(_content, SettingsManager.get_control_name(action), Rect2(8, y, 225, 24), 9, Color("#fff4d2"))
		var button := UI_THEME.button(_content, SettingsManager.get_binding_label(action), Rect2(302, y, 210, 23))
		button.name = "Rebind_%s" % String(action)
		button.add_theme_font_size_override("font_size", 9)
		button.pressed.connect(func() -> void:
			button.text = "PRESIONA UNA TECLA…"
			rebind_requested.emit(action)
		)
		_binding_buttons[action] = button
	UI_THEME.label(_content, "Las flechas y Escape siguen disponibles como accesos rápidos.", Rect2(9, 137, 520, 17), 8, Color("#d8e6ab"), HORIZONTAL_ALIGNMENT_CENTER)
	var reset := UI_THEME.button(_content, "RESTAURAR CONTROLES", Rect2(153, 158, 224, 26))
	reset.pressed.connect(func() -> void:
		SettingsManager.reset_bindings()
		for action in actions:
			binding_updated(action)
	)
