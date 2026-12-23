class_name Style
extends RefCounted
## Les polices du jeu, en un seul endroit. Ce sont des polices déjà présentes sur
## Windows : rien à installer. Si elles manquent, Godot prend la sienne.

static var _title: SystemFont
static var _body: SystemFont
static var _print: FontVariation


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


## L'encre des menus, et le papier clair des boutons.
const INK := Color(0.13, 0.09, 0.08)
const INK_RED := Color(0.45, 0.1, 0.08)
const PAPER := Color(0.8, 0.72, 0.56)


## Caractères d'imprimerie : les menus, comme une vieille affiche.
static func print_font() -> Font:
	if _print == null:
		_print = FontVariation.new()
		_print.base_font = _make(["Rockwell", "Georgia"], 700)
		_print.spacing_glyph = 1
	return _print


## Thème de l'interface 2D : un bouton ordinaire est une étiquette de papier.
static func theme() -> Theme:
	var made := Theme.new()
	made.default_font = body_font()
	made.set_font("font", "Button", print_font())
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = { "normal": PAPER, "hover": INK, "pressed": INK_RED, "disabled": PAPER.darkened(0.45), "hover_pressed": INK_RED }[state]
		style.border_color = INK
		style.set_border_width_all(2)
		style.set_corner_radius_all(2)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 3
		made.set_stylebox(state, "Button", style)
	for state: String in ["font_color", "font_focus_color"]:
		made.set_color(state, "Button", INK)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		made.set_color(state, "Button", PAPER.lightened(0.15))
	made.set_color("font_disabled_color", "Button", INK.lightened(0.25))
	return made


## Un texte imprimé à l'encre, centré.
static func ink_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", print_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	return label


## Le petit ornement entre deux parties d'une affiche : filet, losange, filet.
static func ornament(parent: Container) -> void:
	var line := Control.new()
	line.custom_minimum_size = Vector2(0, 18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		var middle: Vector2 = line.size / 2.0
		for side: float in [-1.0, 1.0]:
			line.draw_line(middle + Vector2(side * 14.0, 0), middle + Vector2(side * line.size.x * 0.4, 0), INK, 1.6, true)
		line.draw_colored_polygon(PackedVector2Array([middle + Vector2(-7, 0), middle + Vector2(0, -5), middle + Vector2(7, 0), middle + Vector2(0, 5)]), INK))
	parent.add_child(line)


## Une ligne de menu : du texte imprimé. Sous la souris, elle s'inverse, papier sur encre.
static func menu_button(parent: Container, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(290, 46)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", print_font())
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for state: String in ["hover", "pressed"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = INK if state == "hover" else INK_RED
		bar.set_corner_radius_all(1)
		bar.skew = Vector2(0.02, 0.0)
		button.add_theme_stylebox_override(state, bar)
	button.add_theme_color_override("font_color", INK)
	for state: String in ["font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, PAPER.lightened(0.15))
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
