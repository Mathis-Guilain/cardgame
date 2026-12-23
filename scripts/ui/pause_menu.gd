class_name PauseMenu
extends CanvasLayer
## Le menu pause (Échap ou le bouton en haut à droite) : le jeu s'arrête, on règle le
## son et le plein écran, on reprend ou on quitte. Affichage seulement.

const TITLE_SCENE: String = "res://scenes/title_menu.tscn"

var settings: SettingsBox

var _screen: Control
var _open_button: Button


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_open_button = Button.new()
	_open_button.text = "Pause"
	_open_button.focus_mode = Control.FOCUS_NONE
	_open_button.theme = Style.theme()
	_open_button.add_theme_font_size_override("font_size", 16)
	_open_button.modulate.a = 0.85
	_open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_open_button.pressed.connect(open)
	add_child(_open_button)
	_screen = Control.new()
	_screen.theme = Style.theme()
	_screen.visible = false
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var shade := ColorRect.new()  # assombrit la table et arrête les clics
	shade.color = Color(0.05, 0.03, 0.06, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)
	var paper := PaperPanel.new(46.0)
	center.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	paper.add_child(box)
	box.add_child(Style.ink_label("Pause", 44))
	Style.ornament(box)
	Style.menu_button(box, "Reprendre", close)
	Style.menu_button(box, "Menu principal", _to_title)
	Style.menu_button(box, "Quitter le jeu", func() -> void: get_tree().quit())
	Style.ornament(box)
	settings = SettingsBox.new()
	box.add_child(settings)
	Style.ornament(box)
	var note: Label = Style.ink_label("La partie est sauvegardée entre les combats :\nun combat en cours reprendra à son début.", 14)
	note.add_theme_font_override("font", Style.body_font())
	box.add_child(note)


func is_open() -> bool:
	return _screen.visible


func open() -> void:
	_screen.visible = true
	_open_button.visible = false
	get_tree().paused = true


func close() -> void:
	_screen.visible = false
	_open_button.visible = true
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _to_title() -> void:
	close()
	go_to_title()


func go_to_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)


## La table disparaît pendant une pause : le jeu ne doit pas rester figé.
func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
