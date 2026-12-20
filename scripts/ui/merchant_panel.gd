class_name MerchantPanel
extends PanelContainer
## Écran du marchand (surcouche 2D). Affichage seulement : les règles de
## l'échange sont dans ZoneRun (can_trade / trade).
##
## 1. Clique une carte du marchand (en haut).
## 2. Clique la carte de ton deck que tu donnes (en bas).
## 3. « Échanger » (ou « Partir » sans rien échanger).

signal traded()
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
var wanted: CardData = null
var given: CardData = null

var _line_label: Label
var _money_label: Label
var _offer_box: HBoxContainer
var _deck_box: HFlowContainer
var _status_label: Label
var _trade_button: Button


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

	box.add_child(_section("Ses cartes (clique celle que tu veux) :"))
	_offer_box = HBoxContainer.new()
	_offer_box.add_theme_constant_override("separation", 10)
	box.add_child(_offer_box)

	box.add_child(_section("Ta carte à donner :"))
	_deck_box = HFlowContainer.new()
	_deck_box.add_theme_constant_override("h_separation", 6)
	_deck_box.add_theme_constant_override("v_separation", 6)
	box.add_child(_deck_box)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	_trade_button = Button.new()
	_trade_button.text = "Échanger"
	_trade_button.pressed.connect(_on_trade_pressed)
	buttons.add_child(_trade_button)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.pressed.connect(func() -> void: left.emit())
	buttons.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	wanted = null
	given = null
	_line_label.text = run.zone.merchant_line
	visible = true
	_refresh()


func select_wanted(card: CardData) -> void:
	wanted = null if wanted == card else card
	_refresh()


func select_given(card: CardData) -> void:
	given = null if given == card else card
	_refresh()


func _on_trade_pressed() -> void:
	if wanted == null or given == null:
		return
	if run.trade(given, wanted):
		wanted = null
		given = null
		traded.emit()
	_refresh()


func _refresh() -> void:
	_money_label.text = "Tes bonbons : %d" % run.money
	for child: Node in _offer_box.get_children() + _deck_box.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()

	for card: CardData in run.merchant_offer:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 120)
		button.text = "%s\n%s\nPrix : %d bonbon(s)" % [_card_summary(card), CardText.cost(card), card.price]
		button.tooltip_text = CardText.tooltip(CardInstance.new(card))
		button.modulate = COLOR_SELECTED if card == wanted else Color.WHITE
		button.disabled = run.traded_this_visit
		button.pressed.connect(select_wanted.bind(card))
		_offer_box.add_child(button)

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
		button.modulate = COLOR_SELECTED if card == given else Color.WHITE
		button.disabled = run.traded_this_visit or not card.can_be_sacrificed
		button.pressed.connect(select_given.bind(card))
		_deck_box.add_child(button)

	_trade_button.disabled = wanted == null or given == null or not run.can_trade(given, wanted)
	_status_label.text = _status()


func _status() -> String:
	if run.traded_this_visit:
		return "Marché conclu ! Il range son classeur."
	if wanted == null:
		return "Choisis une de ses cartes."
	if run.money < wanted.price:
		return "Pas assez de bonbons pour %s (il en faut %d)." % [wanted.display_name, wanted.price]
	if given == null:
		return "Choisis la carte que tu lui donnes."
	return "Tu donnes %s + %d bonbon(s), tu reçois %s." % [given.display_name, wanted.price, wanted.display_name]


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
