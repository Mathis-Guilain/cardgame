class_name SettingsBox
extends PanelContainer
## Les réglages du jeu : volume, musique et plein écran (F11). Le même bloc sert au menu du début
## et au menu pause. Tout est gardé dans `Sounds.settings_path`, à part de la partie.

var volume_slider: HSlider
var music_slider: HSlider
var full_screen_box: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	volume_slider = _add_slider(box, "Volume", Sounds.volume())
	# Un petit son à chaque changement, pour entendre le résultat.
	volume_slider.value_changed.connect(func(value: float) -> void:
		Sounds.set_volume(value)
		Sounds.play(&"candy"))
	music_slider = _add_slider(box, "Musique", Music.volume())
	music_slider.value_changed.connect(Music.set_volume)
	full_screen_box = Style.menu_button(box, "", func() -> void: pass)
	full_screen_box.toggle_mode = true
	full_screen_box.custom_minimum_size.y = 36
	full_screen_box.add_theme_font_size_override("font_size", 18)
	full_screen_box.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	full_screen_box.add_theme_stylebox_override("hover_pressed", full_screen_box.get_theme_stylebox("hover"))
	full_screen_box.add_theme_color_override("font_pressed_color", Style.INK)
	full_screen_box.add_theme_color_override("font_hover_pressed_color", Style.PAPER.lightened(0.15))
	full_screen_box.button_pressed = full_screen()
	_show_full_screen(full_screen_box.button_pressed)
	full_screen_box.toggled.connect(func(on: bool) -> void:
		_show_full_screen(on)
		set_full_screen(on))


func _add_slider(box: Control, title: String, value: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var label: Label = Style.ink_label(title, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 88
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	_ink_slider(slider)
	row.add_child(slider)
	return slider


## Un trait d'encre, et un losange qu'on pousse.
func _ink_slider(slider: HSlider) -> void:
	for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var line := StyleBoxLine.new()
		line.color = Color(Style.INK, 0.4 if part == "slider" else 1.0)
		line.thickness = 2 if part == "slider" else 4
		slider.add_theme_stylebox_override(part, line)
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		var stamp := Image.create_empty(22, 22, false, Image.FORMAT_RGBA8)
		for y: int in 22:
			for x: int in 22:
				var far: float = absf(x - 10.5) + absf(y - 10.5)
				stamp.set_pixel(x, y, Color(Style.INK_RED if part == "grabber_highlight" else Style.INK, clampf(10.5 - far, 0.0, 1.0)))
		slider.add_theme_icon_override(part, ImageTexture.create_from_image(stamp))


func _show_full_screen(on: bool) -> void:
	full_screen_box.text = "Plein écran : %s (F11)" % ("oui" if on else "non")


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		full_screen_box.button_pressed = not full_screen_box.button_pressed
		get_viewport().set_input_as_handled()


static func full_screen() -> bool:
	var settings := ConfigFile.new()
	settings.load(Sounds.settings_path)
	return bool(settings.get_value("display", "full_screen", false))


static func set_full_screen(on: bool) -> void:
	var settings := ConfigFile.new()
	settings.load(Sounds.settings_path)
	settings.set_value("display", "full_screen", on)
	settings.save(Sounds.settings_path)
	apply_full_screen(on)


static func apply_full_screen(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var now: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if now != on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
