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


static func _make(names: Array[String], weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.generate_mipmaps = true
	return font
