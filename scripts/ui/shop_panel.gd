class_name ShopPanel
extends PanelContainer
## Écran de la boutique (zones 2 à 6). Affichage seulement : les règles
## (prix, une fois par visite, jamais l'hermine) sont dans ZoneRun.

signal changed()
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Carte du deck choisie pour le service « retirer une carte ».
var to_remove: CardData = null

var _line_label: Label
var _money_label: Label
var _offer_box: HBoxContainer
var _deck_box: HFlowContainer
var _remove_button: Button
var _golden_button: Button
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
	title.text = "La boutique"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	box.add_child(_line_label)
	_money_label = Label.new()
	_money_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.85))
	box.add_child(_money_label)

	box.add_child(_section("Cartes à vendre (clique pour acheter) :"))
	_offer_box = HBoxContainer.new()
	_offer_box.add_theme_constant_override("separation", 10)
	box.add_child(_offer_box)

	box.add_child(_section("Services (une fois par visite) :"))
	var services := HBoxContainer.new()
	services.add_theme_constant_override("separation", 10)
	box.add_child(services)
	_remove_button = Button.new()
	_remove_button.pressed.connect(_on_remove_pressed)
	services.add_child(_remove_button)
	_golden_button = Button.new()
	_golden_button.pressed.connect(_on_golden_pressed)
	services.add_child(_golden_button)

	box.add_child(_section("Ton deck (clique une carte pour la choisir avant « Retirer ») :"))
	_deck_box = HFlowContainer.new()
	_deck_box.add_theme_constant_override("h_separation", 6)
	_deck_box.add_theme_constant_override("v_separation", 6)
	box.add_child(_deck_box)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	leave.pressed.connect(func() -> void: left.emit())
	box.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	to_remove = null
	_line_label.text = run.zone.shop_line
	_status_label.text = ""
	visible = true
	_refresh()


func buy(card: CardData) -> void:
	if run.buy_card(card):
		_status_label.text = "%s rejoint ton deck." % card.display_name
		changed.emit()
	else:
		_status_label.text = "Pas assez de %s pour %s." % [run.zone.currency_name, card.display_name]
	_refresh()


func select_to_remove(card: CardData) -> void:
	to_remove = null if to_remove == card else card
	_refresh()


func _on_remove_pressed() -> void:
	if to_remove != null and run.remove_card(to_remove):
		_status_label.text = "%s quitte ton deck." % to_remove.display_name
		to_remove = null
		changed.emit()
	_refresh()


func _on_golden_pressed() -> void:
	if run.buy_golden_trash():
		_status_label.text = "Une Ordure dorée rejoint ton deck."
		changed.emit()
	_refresh()


func _refresh() -> void:
	var currency: String = run.zone.currency_name
	_money_label.text = "Tes %s : %d" % [currency, run.money]
	for child: Node in _offer_box.get_children() + _deck_box.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()

	for card: CardData in run.shop_offer:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 120)
		button.text = "%s\n%s\nPrix : %d %s" % [MerchantPanel._card_summary(card), CardText.cost(card), card.price, currency]
		button.tooltip_text = CardText.tooltip(CardInstance.new(card))
		button.disabled = not run.can_buy_card(card)
		button.pressed.connect(buy.bind(card))
		_offer_box.add_child(button)
	if run.shop_offer.is_empty():
		_offer_box.add_child(_section("Tout est vendu !"))

	var price: int = run.zone.shop_service_price
	_remove_button.text = "Retirer %s (%d %s)" % [to_remove.display_name if to_remove != null else "une carte", price, currency]
	_remove_button.disabled = to_remove == null or not run.can_remove_card(to_remove)
	_golden_button.text = "Acheter une Ordure dorée (%d %s)" % [price, currency]
	_golden_button.disabled = not run.can_buy_golden_trash()
	if run.zone.golden_trash_card != null:
		_golden_button.tooltip_text = "Une Ordure (0/1) qui fait partie de ton deck : elle se pioche avec tes cartes, idéale pour payer les sacrifices."

	# Le deck, regroupé par carte : « Gobelin ×3 ».
	var counts: Dictionary = {}
	var order: Array[CardData] = []
	for card: CardData in run.deck:
		if not counts.has(card):
			counts[card] = 0
			order.append(card)
		counts[card] += 1
	for card: CardData in order:
		var button := Button.new()
		button.text = "%s ×%d" % [card.display_name, counts[card]]
		button.tooltip_text = CardText.tooltip(CardInstance.new(card))
		button.modulate = COLOR_SELECTED if card == to_remove else Color.WHITE
		button.disabled = run.removed_this_visit or not card.can_be_sacrificed
		button.pressed.connect(select_to_remove.bind(card))
		_deck_box.add_child(button)


func _section(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 17)
	return label
