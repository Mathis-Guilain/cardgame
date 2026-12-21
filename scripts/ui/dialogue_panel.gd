class_name DialoguePanel
extends PanelContainer
## Boîte de dialogue en bas de l'écran. Le texte s'écrit lettre par lettre ;
## un clic (ou « Suivant ») affiche tout le texte, puis passe à la réplique suivante.

signal finished()
## Une réplique commence (`speaker` vide = narration).
signal line_shown(speaker: String)

## Lettres affichées par seconde (avant Tempo).
const LETTERS_PER_SECOND: float = 45.0

const COLOR_SPEAKER := Color(1.0, 0.85, 0.3)
const COLOR_NARRATION := Color(0.8, 0.78, 0.75)

## Vrai : le texte s'affiche d'un coup (tests).
var instant: bool = false

var dialogue: DialogueData
var index: int = -1

var _speaker_label: Label
var _text_label: Label
var _next_button: Button
var _tween: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	# Décalée à droite pour ne pas cacher le journal (en bas à gauche).
	offset_left = -340
	offset_right = 400
	offset_top = -190
	offset_bottom = -24
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.05, 0.92)
	style.border_color = Color(0.45, 0.38, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 20)
	_speaker_label.add_theme_color_override("font_color", COLOR_SPEAKER)
	box.add_child(_speaker_label)
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.add_theme_font_size_override("font_size", 19)
	box.add_child(_text_label)
	_next_button = Button.new()
	_next_button.text = "Suivant ▸"
	_next_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_button.pressed.connect(advance)
	box.add_child(_next_button)
	gui_input.connect(_on_gui_input)


func play(data: DialogueData) -> void:
	dialogue = data
	index = -1
	visible = true
	advance()


## Un clic : finit d'écrire la réplique en cours, ou passe à la suivante.
func advance() -> void:
	Sounds.hush()
	if _tween != null and _tween.is_running():
		_tween.kill()
		_text_label.visible_ratio = 1.0
		return
	index += 1
	if dialogue == null or index >= dialogue.lines.size():
		visible = false
		finished.emit()
		return
	_show_line(dialogue.lines[index])


## Temps que met une réplique à s'écrire.
static func reading_time(text: String) -> float:
	return Tempo.of(text.length() / LETTERS_PER_SECOND)


func is_last_line() -> bool:
	return dialogue != null and index >= dialogue.lines.size() - 1


func _show_line(line: DialogueLine) -> void:
	line_shown.emit(line.speaker)
	var narration: bool = line.speaker == ""
	_speaker_label.visible = not narration
	_speaker_label.text = line.speaker
	_text_label.text = line.text
	_text_label.add_theme_color_override("font_color", COLOR_NARRATION if narration else Color.WHITE)
	_next_button.text = "Fermer" if is_last_line() else "Suivant ▸"
	if instant:
		_text_label.visible_ratio = 1.0
		return
	_text_label.visible_ratio = 0.0
	var duration: float = reading_time(line.text)
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_ratio", 1.0, duration)


func _on_gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		advance()
