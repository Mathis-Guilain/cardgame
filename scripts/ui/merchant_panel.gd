class_name MerchantPanel
extends PanelContainer
## Écran du marchand (surcouche 2D). Affichage seulement : les règles de
## l'achat sont dans ZoneRun (can_buy_from_merchant / buy_from_merchant).
##
## Clique une carte du marchand pour l'acheter, autant que tes bonbons le
## permettent, puis « Partir ».

signal bought()
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Dernière carte achetée (pour le message), null au début de la visite.
var last_bought: CardData = null

var _line_label: Label
var _money_label: Label
var _offer_box: HBoxContainer
var _status_label: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(900, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.94)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "Le marchand"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	box.add_child(_line_label)
	_money_label = Label.new()
	_money_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.85))
	box.add_child(_money_label)

	box.add_child(_section("Ses cartes (clique pour acheter) :"))
	_offer_box = HBoxContainer.new()
	_offer_box.add_theme_constant_override("separation", 10)
	box.add_child(_offer_box)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.pressed.connect(func() -> void: left.emit())
	buttons.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	last_bought = null
	_line_label.text = run.zone.merchant_line
	visible = true
	_refresh()


func buy(card: CardData) -> void:
	if run.buy_from_merchant(card):
		last_bought = card
		bought.emit()
	_refresh()


func _refresh() -> void:
	_money_label.text = "Tes bonbons : %d" % run.money
	for child: Node in _offer_box.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()

	for card: CardData in run.merchant_offer:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 120)
		button.text = "%s\n%s\nPrix : %d bonbon(s)" % [_card_summary(card), CardText.cost(card), card.price]
		button.tooltip_text = CardText.tooltip(CardInstance.new(card))
		button.disabled = not run.can_buy_from_merchant(card)
		button.pressed.connect(buy.bind(card))
		_offer_box.add_child(button)

	_status_label.text = _status()


func _status() -> String:
	if run.merchant_offer.is_empty():
		return "Il n'a plus rien à vendre. Il range son classeur."
	if last_bought != null:
		return "Marché conclu : %s rejoint ton deck !" % last_bought.display_name
	var affordable: bool = false
	for card: CardData in run.merchant_offer:
		affordable = affordable or run.can_buy_from_merchant(card)
	if not affordable:
		return "Pas assez de bonbons. Gagne avec plus d'écart sur la balance pour en avoir !"
	return "Clique une carte pour l'acheter (survole-la pour voir ses sigils)."


static func _card_summary(card: CardData) -> String:
	var text: String = "%s\nATK %d   PV %d" % [card.display_name, card.attack, card.health]
	var sigils: String = CardText.sigil_names(card)
	if sigils != "":
		text += "\n" + sigils
	return text


func _section(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 17)
	return label
