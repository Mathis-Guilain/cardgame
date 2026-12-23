class_name NamePlate
extends CenterContainer
## Le nom d'un boss qui arrive, imprimé sur une bande de papier en bas de l'écran.

var _paper: PaperPanel
var _name: Label
var _tween: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -190
	offset_bottom = -60
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_paper = PaperPanel.new(30.0)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_name = Style.ink_label("", 40)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", 46)
	room.add_theme_constant_override("margin_right", 46)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(_name)
	_paper.add_child(room)


func show_name(text: String) -> void:
	_name.text = text
	visible = true
	modulate.a = 0.0
	_name.modulate.a = 0.0
	_play()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_property(_name, "modulate:a", 1.0, 0.3)  # l'encre apparaît ensuite


func hide_name() -> void:
	if not visible:
		return
	_play()
	_tween.tween_interval(0.5)
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(hide)


func _play() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
