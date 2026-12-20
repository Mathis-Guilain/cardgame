class_name UpgradePanel
extends PanelContainer
## Panneau de l'amélioration (en bas de l'écran ; l'établi 3D est au-dessus).
## Affichage seulement : les règles sont dans ZoneRun.
##
## 1. Choisis la carte à améliorer.
## 2. « +1 ATK » ou « +1 PV » (ou « Partir » sans rien faire).

signal selection_changed()
signal upgrade_requested(stat: int)
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Index dans run.deck (-1 = rien de choisi).
var card_index: int = -1

var _cards_box: HFlowContainer
var _status_label: Label
var _attack_button: Button
var _health_button: Button


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -330
	offset_right = 520
	offset_top = -14
	offset_bottom = -14
	# Le panneau grandit vers le haut : ses boutons restent toujours visibles.
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.07, 0.94)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	var title := Label.new()
	title.text = "L'établi"
	title.add_theme_font_size_override("font_size", 19)
	box.add_child(title)
	var section := Label.new()
	section.text = "Choisis la carte à améliorer (seul cet exemplaire change) :"
	section.add_theme_font_size_override("font_size", 13)
	box.add_child(section)
	_cards_box = HFlowContainer.new()
	_cards_box.add_theme_constant_override("h_separation", 5)
	_cards_box.add_theme_constant_override("v_separation", 2)
	box.add_child(_cards_box)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	_attack_button = Button.new()
	_attack_button.text = "+1 ATK"
	_attack_button.pressed.connect(func() -> void: upgrade_requested.emit(ZoneRun.UpgradeStat.ATTACK))
	buttons.add_child(_attack_button)
	_health_button = Button.new()
	_health_button.text = "+1 PV"
	_health_button.pressed.connect(func() -> void: upgrade_requested.emit(ZoneRun.UpgradeStat.HEALTH))
	buttons.add_child(_health_button)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.pressed.connect(func() -> void: left.emit())
	buttons.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	card_index = -1
	refresh()
	visible = true


func select_card(index: int) -> void:
	card_index = -1 if card_index == index else index
	refresh()
	selection_changed.emit()


func set_status(text: String) -> void:
	_status_label.text = text


func refresh() -> void:
	for child: Node in _cards_box.get_children():
		_cards_box.remove_child(child)
		child.queue_free()
	var done: bool = run.upgraded_this_visit
	# Une ligne par carte identique (les 3 Gobelins = « Gobelin ×3 ») ;
	# un exemplaire déjà amélioré est une carte à part, avec ses propres stats.
	var counts: Dictionary = {}
	var first_index: Dictionary = {}
	for i: int in run.deck.size():
		var card: CardData = run.deck[i]
		counts[card] = counts.get(card, 0) + 1
		if not first_index.has(card):
			first_index[card] = i
	for card: CardData in first_index.keys():
		var index: int = first_index[card]
		var button := Button.new()
		button.text = "%s %d/%d ×%d" % [card.display_name, card.attack, card.health, counts[card]]
		button.tooltip_text = CardText.tooltip(CardInstance.new(card))
		button.modulate = COLOR_SELECTED if index == card_index else Color.WHITE
		button.add_theme_font_size_override("font_size", 14)
		button.disabled = done
		button.pressed.connect(select_card.bind(index))
		_cards_box.add_child(button)
	var can: bool = not done and run.can_upgrade(card_index)
	_attack_button.disabled = not can
	_health_button.disabled = not can
	if done:
		return
	if card_index == -1:
		_status_label.text = "Choisis une carte."
	else:
		_status_label.text = "%s : +1 ATK ou +1 PV ?" % run.deck[card_index].display_name
