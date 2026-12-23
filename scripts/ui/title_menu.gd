class_name TitleMenu
extends Control
## Menu au lancement du jeu : « Continuer » (si une partie est sauvegardée),
## « Nouvelle partie » (efface la sauvegarde, après confirmation), « Quitter ».
## Les démonstrations (options « -- --demo… ») lancent directement la table, sans sauvegarde.

const TABLE_SCENE: PackedScene = preload("res://scenes/combat_table.tscn")

var save_path: String = SaveGame.DEFAULT_PATH

var _continue_button: Button
var _poster: PaperPanel
var _confirm: PaperPanel
var _volume_slider: HSlider
## Le décor 3D derrière les boutons.
var _world: Node3D


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--demo"):
			_start_table(false, false)
			return
	if DebugMenu.in_debug_build():
		save_path = DebugMenu.SAVE_PATH
	_build()
	if DebugMenu.is_enabled():
		add_child(DebugMenu.new())


func _build() -> void:
	add_child(Sounds.new())
	add_child(Music.new())
	theme = Style.theme()
	Style.apply(get_tree())
	_build_background()
	# L'affiche à gauche, punaisée un peu de travers ; la porte du garage reste visible à droite.
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = 60
	center.offset_right = 500
	center.rotation = -0.012
	add_child(center)
	_poster = PaperPanel.new(44.0)
	center.add_child(_poster)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_poster.add_child(box)
	box.add_child(Style.ink_label(ProjectSettings.get_setting("application/config/name", "JeuCartes"), 50))
	Style.ornament(box)
	_continue_button = Style.menu_button(box, "Continuer", func() -> void: _start_table(true, true))
	_continue_button.visible = SaveGame.exists(save_path)
	Style.menu_button(box, "Nouvelle partie", _on_new_game_pressed)
	Style.menu_button(box, "Quitter", func() -> void: get_tree().quit())
	Style.ornament(box)
	var settings := SettingsBox.new()
	box.add_child(settings)
	_volume_slider = settings.volume_slider
	SettingsBox.apply_full_screen(SettingsBox.full_screen())
	_build_confirm(center)


## La question avant d'effacer la partie : une autre feuille, posée à la place de l'affiche.
func _build_confirm(center: Container) -> void:
	_confirm = PaperPanel.new(44.0)
	_confirm.visible = false
	_confirm.visibility_changed.connect(func() -> void: _poster.visible = not _confirm.visible)
	center.add_child(_confirm)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_confirm.add_child(box)
	box.add_child(Style.ink_label("Nouvelle partie", 32))
	Style.ornament(box)
	box.add_child(Style.ink_label("Ta partie en cours\nsera effacée.", 21))
	Style.ornament(box)
	Style.menu_button(box, "Oui, effacer", _start_new_game)
	Style.menu_button(box, "Non", func() -> void: _confirm.hide())


## Le garage en plein jour (tout va bien, pour l'instant), et trois cartes qui flottent devant.
func _build_background() -> void:
	_world = Node3D.new()
	add_child(_world)
	var room := Room.new()
	_world.add_child(room)
	room.build(&"stand")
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


func _on_new_game_pressed() -> void:
	if SaveGame.exists(save_path):
		_confirm.show()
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
