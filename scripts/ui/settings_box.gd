class_name SettingsBox
extends PanelContainer
## Les réglages du jeu : volume, musique et plein écran (F11). Le même bloc sert au menu du début
## et au menu pause. Tout est gardé dans `Sounds.settings_path`, à part de la partie.

var volume_slider: HSlider
var music_slider: HSlider
var full_screen_box: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.07, 0.1, 0.78)
	back.set_corner_radius_all(12)
	back.set_content_margin_all(14)
	add_theme_stylebox_override("panel", back)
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
	full_screen_box = Button.new()
	full_screen_box.toggle_mode = true
	full_screen_box.focus_mode = Control.FOCUS_NONE
	full_screen_box.add_theme_font_size_override("font_size", 20)
	full_screen_box.button_pressed = full_screen()
	_show_full_screen(full_screen_box.button_pressed)
	full_screen_box.toggled.connect(func(on: bool) -> void:
		_show_full_screen(on)
		set_full_screen(on))
	box.add_child(full_screen_box)


func _add_slider(box: Control, title: String, value: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 82
	label.add_theme_font_size_override("font_size", 20)
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	return slider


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
