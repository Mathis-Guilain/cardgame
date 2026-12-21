class_name TitleMenu
extends Control
## Menu au lancement du jeu : « Continuer » (si une partie est sauvegardée),
## « Nouvelle partie » (efface la sauvegarde, après confirmation), « Quitter ».
## Les démonstrations (options « -- --demo… ») lancent directement la table, sans sauvegarde.

const TABLE_SCENE: PackedScene = preload("res://scenes/combat_table.tscn")

var save_path: String = SaveGame.DEFAULT_PATH

var _continue_button: Button
var _confirm: ConfirmationDialog
var _volume_slider: HSlider
## Le décor 3D derrière les boutons.
var _world: Node3D


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--demo"):
			_start_table(false, false)
			return
	_build()


func _build() -> void:
	add_child(Sounds.new())
	theme = Style.theme()
	Style.apply(get_tree())
	_build_background()
	var center := CenterContainer.new()
	# Les boutons à gauche, la porte du garage reste visible à droite.
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = 70
	center.offset_right = 430
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = ProjectSettings.get_setting("application/config/name", "JeuCartes")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_font_override("font", Style.title_font())
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.06))
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	box.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)
	_continue_button = _menu_button(box, "Continuer", Color(0.3, 0.62, 0.3), func() -> void: _start_table(true, true))
	_continue_button.visible = SaveGame.exists(save_path)
	_menu_button(box, "Nouvelle partie", Color(0.86, 0.68, 0.3), _on_new_game_pressed)
	_menu_button(box, "Quitter", Color(0.45, 0.4, 0.36), func() -> void: get_tree().quit())
	_build_volume(box)
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Nouvelle partie"
	_confirm.dialog_text = "Ta partie en cours sera effacée. Recommencer depuis le début ?"
	_confirm.ok_button_text = "Oui, effacer"
	_confirm.cancel_button_text = "Non"
	_confirm.confirmed.connect(_start_new_game)
	add_child(_confirm)


## Le garage au crépuscule, et trois cartes qui flottent devant.
func _build_background() -> void:
	_world = Node3D.new()
	add_child(_world)
	var room := Room.new()
	_world.add_child(room)
	room.build(true)
	var camera := Camera3D.new()
	camera.fov = 50.0
	_world.add_child(camera)
	camera.position = Vector3(-1.3, 0.3, 1.6)
	camera.look_at(Vector3(-1.1, 0.7, -6.0))
	camera.current = true
	var ids: Array[String] = ["goblin", "ermine", "stand_mascot"]
	for i: int in ids.size():
		var data := load("res://data/cards/%s.tres" % ids[i]) as CardData
		var card := Card3D.new()
		_world.add_child(card)
		card.show_card(CardInstance.new(data), Board.Side.PLAYER, false, data.attack)
		card.position = Vector3(-0.5 + 0.72 * i, 0.35 + 0.12 * (i % 2), -1.6)
		card.rotation = Vector3(deg_to_rad(82.0), 0, 0)
		card.rotate_z(0.14 - 0.14 * i)
		var float_tween: Tween = card.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		float_tween.tween_property(card, "position:y", card.position.y + 0.07, 1.7 + 0.3 * i)
		float_tween.tween_property(card, "position:y", card.position.y, 1.7 + 0.3 * i)
	Props.light(_world, Vector3(0.6, 1.4, 0.4), Color(1.0, 0.86, 0.66), 2.2, 5.0)
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mood := ShaderMaterial.new()
	mood.shader = preload("res://art/shaders/mood.gdshader")
	vignette.material = mood
	add_child(vignette)


## Réglage du volume : un petit son à chaque changement, pour entendre le résultat.
func _build_volume(parent: Container) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = "Volume"
	label.add_theme_font_size_override("font_size", 20)
	row.add_child(label)
	_volume_slider = HSlider.new()
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.value = Sounds.volume()
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_volume_slider.focus_mode = Control.FOCUS_NONE
	_volume_slider.value_changed.connect(func(value: float) -> void:
		Sounds.set_volume(value)
		Sounds.play(&"candy"))
	row.add_child(_volume_slider)


func _menu_button(parent: Container, text: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 24)
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color.lightened(0.15) if state == "hover" else (color.darkened(0.2) if state == "pressed" else color)
		style.set_corner_radius_all(12)
		style.set_border_width_all(3)
		style.border_color = color.darkened(0.45)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func() -> void: Sounds.play(&"button"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _on_new_game_pressed() -> void:
	if SaveGame.exists(save_path):
		_confirm.popup_centered()
	else:
		_start_new_game()


func _start_new_game() -> void:
	SaveGame.erase(save_path)
	_start_table(true, false)


## Remplace le menu par la table de jeu.
func _start_table(saving: bool, resume: bool) -> void:
	if _world != null:
		_world.free()  # deux décors en même temps se gêneraient
		_world = null
	var table: Node = TABLE_SCENE.instantiate()
	table.autosave = saving
	table.save_path = save_path
	table.resume_save = resume
	var tree: SceneTree = get_tree()
	tree.root.add_child.call_deferred(table)
	tree.set_deferred("current_scene", table)
	queue_free()
