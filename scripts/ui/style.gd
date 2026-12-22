class_name Style
extends RefCounted
## Les polices du jeu, en un seul endroit. Ce sont des polices déjà présentes sur
## Windows : rien à installer. Si elles manquent, Godot prend la sienne.

static var _title: SystemFont
static var _body: SystemFont


## Écriture à la main : noms des cartes, chiffres, titres.
static func title_font() -> Font:
	if _title == null:
		_title = _make(["Segoe Print", "Comic Sans MS"], 700)
	return _title


## Texte courant, lisible en petit.
static func body_font() -> Font:
	if _body == null:
		_body = _make(["Trebuchet MS", "Segoe UI"], 400)
	return _body


## Donne cette police aux textes 3D qui n'en choisissent pas, et aux fenêtres.
static func apply(tree: SceneTree) -> void:
	ThemeDB.fallback_font = body_font()
	tree.root.theme = theme()


## Thème de l'interface 2D.
static func theme() -> Theme:
	var made := Theme.new()
	made.default_font = body_font()
	return made


## Un gros bouton de menu.
static func menu_button(parent: Container, text: String, color: Color, callback: Callable) -> Button:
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


static func _make(names: Array[String], weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.generate_mipmaps = true
	return font
