class_name Credits
extends ColorRect
## Le générique, après une des deux fins : quelques lignes qui apparaissent sur du blanc.
## Un clic passe à la page suivante ; la dernière rend la main (`finished`).

signal finished()

const INK := Color(0.2, 0.2, 0.26)
const PAGE_TIME: float = 3.4

## Une page = un titre et une ligne plus petite. {title} : le nom du jeu, {ending} : la fin vue.
const PAGES: Array[Array] = [
	["{ending}", ""],
	["{title}", "Un jeu de Mathis"],
	["Fabriqué avec Godot Engine", "godotengine.org/license"],
	["Photos de matières : Poly Haven", "polyhaven.com, domaine public (CC0)"],
	["Merci d'avoir joué.", "Et si tu vois un stand devant un garage…"],
]

var page: int = -1

var _ending: String = ""
var _box: VBoxContainer
var _big: Label
var _small: Label
var _tween: Tween


func _init() -> void:
	color = Color(0.97, 0.97, 0.98)
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 14)
	center.add_child(_box)
	_big = _label(44)
	_big.add_theme_font_override("font", Style.title_font())
	_small = _label(20)
	_small.modulate.a = 0.75
	gui_input.connect(_on_gui_input)


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	_box.add_child(label)
	return label


func play(ending: String) -> void:
	_ending = ending
	page = -1
	visible = true
	_box.modulate.a = 0.0
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 1.6)
	_tween.tween_callback(next)


func next() -> void:
	if not visible:
		return
	if _tween != null:
		_tween.kill()
	modulate.a = 1.0
	page += 1
	if page >= PAGES.size():
		finished.emit()
		return
	var words: Dictionary = { "ending": _ending, "title": ProjectSettings.get_setting("application/config/name", "JeuCartes") }
	_big.text = String(PAGES[page][0]).format(words)
	_small.text = String(PAGES[page][1]).format(words)
	_small.visible = _small.text != ""
	_box.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_box, "modulate:a", 1.0, 0.7)
	_tween.tween_interval(PAGE_TIME)
	_tween.tween_property(_box, "modulate:a", 0.0, 0.7)
	_tween.tween_callback(next)


func _on_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		next()
