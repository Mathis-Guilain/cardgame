class_name EventChoicePanel
extends PanelContainer
## Choix entre les événements proposés après un combat (zones 2 à 6).
## Affichage seulement : ZoneRun décide ce qui est proposé.

signal chosen(event_type: int)

const NAMES := {
	ZoneRun.EventType.SHOP: "Boutique",
	ZoneRun.EventType.CHEST: "Coffre",
	ZoneRun.EventType.ALTAR: "Autel de sacrifice",
	ZoneRun.EventType.UPGRADE: "Amélioration",
}
const DESCRIPTIONS := {
	ZoneRun.EventType.SHOP: "Acheter des cartes, retirer une carte de ton deck ou acheter une Ordure dorée.",
	ZoneRun.EventType.CHEST: "Un coffre t'attend : garde gratuitement 1 carte parmi 3.",
	ZoneRun.EventType.ALTAR: "Sacrifie une carte de ton deck pour greffer son sigil sur une autre.",
	ZoneRun.EventType.UPGRADE: "Un établi de garage : +1 ATK ou +1 PV sur une de tes cartes.",
}

var _choices_box: HBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.94)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "Deux chemins s'ouvrent… Lequel prends-tu ?"
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	_choices_box = HBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 14)
	_choices_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_choices_box)


func open(run: ZoneRun) -> void:
	for child: Node in _choices_box.get_children():
		_choices_box.remove_child(child)
		child.queue_free()
	for event_type: int in run.event_choices:
		var button := Button.new()
		button.custom_minimum_size = Vector2(260, 130)
		button.text = "%s\n\n%s" % [NAMES[event_type], DESCRIPTIONS[event_type]]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void: chosen.emit(event_type))
		_choices_box.add_child(button)
	visible = true
