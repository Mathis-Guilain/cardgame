class_name AltarPanel
extends PanelContainer
## Panneau de l'autel de sacrifice (en bas de l'écran ; l'autel 3D est au-dessus).
## Affichage seulement : les règles de la greffe sont dans ZoneRun.
##
## 1. Choisis la carte à sacrifier (elle doit avoir un sigil).
## 2. Choisis la carte qui reçoit le sigil.
## 3. Choisis le sigil si la carte sacrifiée en a plusieurs.
## 4. « Greffer » (ou « Partir » sans rien faire).

signal selection_changed()
signal graft_requested()
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Index dans run.deck (-1 = rien de choisi).
var sacrifice_index: int = -1
var receiver_index: int = -1
var sigil: SigilData = null

var _sacrifice_box: HFlowContainer
var _receiver_box: HFlowContainer
var _sigil_box: HBoxContainer
var _status_label: Label
var _graft_button: Button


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
	title.text = "L'autel de sacrifice"
	title.add_theme_font_size_override("font_size", 19)
	box.add_child(title)
	box.add_child(_section("1. La carte à sacrifier (elle doit avoir un sigil) :"))
	_sacrifice_box = _flow()
	box.add_child(_sacrifice_box)
	box.add_child(_section("2. La carte qui reçoit le sigil :"))
	_receiver_box = _flow()
	box.add_child(_receiver_box)
	box.add_child(_section("3. Le sigil à greffer :"))
	_sigil_box = HBoxContainer.new()
	_sigil_box.add_theme_constant_override("separation", 6)
	box.add_child(_sigil_box)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	_graft_button = Button.new()
	_graft_button.text = "Greffer"
	_graft_button.pressed.connect(func() -> void: graft_requested.emit())
	buttons.add_child(_graft_button)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.pressed.connect(func() -> void: left.emit())
	buttons.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	clear_selection()
	visible = true


func clear_selection() -> void:
	sacrifice_index = -1
	receiver_index = -1
	sigil = null
	refresh()


func select_sacrifice(index: int) -> void:
	sacrifice_index = -1 if sacrifice_index == index else index
	if receiver_index == sacrifice_index:
		receiver_index = -1
	sigil = null
	if sacrifice_index != -1 and run.deck[sacrifice_index].sigils.size() == 1:
		sigil = run.deck[sacrifice_index].sigils[0]
	refresh()
	selection_changed.emit()


func select_receiver(index: int) -> void:
	receiver_index = -1 if receiver_index == index else index
	refresh()
	selection_changed.emit()


func select_sigil(chosen: SigilData) -> void:
	sigil = chosen
	refresh()


func set_status(text: String) -> void:
	_status_label.text = text


func refresh() -> void:
	for child: Node in _sacrifice_box.get_children() + _receiver_box.get_children() + _sigil_box.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	var done: bool = run.grafted_this_visit
	# Une seule ligne par carte identique (les 3 Gobelins = « Gobelin ×3 »).
	var seen: Dictionary = {}
	for i: int in run.deck.size():
		var card: CardData = run.deck[i]
		if seen.has(card):
			seen[card] += 1
			continue
		seen[card] = 1
	var first_index: Dictionary = {}
	for i: int in run.deck.size():
		if not first_index.has(run.deck[i]):
			first_index[run.deck[i]] = i
	for card: CardData in first_index.keys():
		var index: int = first_index[card]
		var label: String = "%s ×%d" % [card.display_name, seen[card]]
		var sacrifice := _card_button(label, card, index == sacrifice_index)
		sacrifice.disabled = done or not run.can_sacrifice_at_altar(index)
		sacrifice.pressed.connect(select_sacrifice.bind(index))
		_sacrifice_box.add_child(sacrifice)
		var receiver := _card_button(label, card, index == receiver_index)
		receiver.disabled = done or index == sacrifice_index or (sigil != null and not run.can_receive_sigil(index, sigil))
		receiver.pressed.connect(select_receiver.bind(index))
		_receiver_box.add_child(receiver)
	if sacrifice_index != -1:
		for option: SigilData in run.deck[sacrifice_index].sigils:
			var button := Button.new()
			button.text = option.display_name
			button.tooltip_text = option.description
			button.modulate = COLOR_SELECTED if option == sigil else Color.WHITE
			button.disabled = done
			button.pressed.connect(select_sigil.bind(option))
			_sigil_box.add_child(button)
	_graft_button.disabled = done or sigil == null or not run.can_graft(sacrifice_index, receiver_index, sigil)
	if done:
		return
	if sacrifice_index == -1:
		_status_label.text = "Choisis la carte à sacrifier."
	elif sigil == null:
		_status_label.text = "Choisis le sigil à greffer."
	elif receiver_index == -1:
		_status_label.text = "Choisis la carte qui reçoit « %s »." % sigil.display_name
	elif not run.can_receive_sigil(receiver_index, sigil):
		_status_label.text = "%s ne peut pas recevoir « %s » (déjà ce sigil, ou déjà %d sigils)." % [
			run.deck[receiver_index].display_name, sigil.display_name, ZoneRun.MAX_SIGILS]
	else:
		_status_label.text = "%s sera sacrifié(e) : « %s » passe sur %s." % [
			run.deck[sacrifice_index].display_name, sigil.display_name, run.deck[receiver_index].display_name]


func _card_button(text: String, card: CardData, selected: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = CardText.tooltip(CardInstance.new(card))
	button.modulate = COLOR_SELECTED if selected else Color.WHITE
	button.add_theme_font_size_override("font_size", 14)
	return button


func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 2)
	return flow


func _section(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	return label
