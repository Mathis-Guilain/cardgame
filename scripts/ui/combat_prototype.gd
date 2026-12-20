extends Control
## Prototype de combat en « boîtes grises » (étape 2).
##
## Toute l'interface est construite en code : la scène ne contient qu'un nœud.
## Aucune règle ici : on appelle l'API de Combat et on écoute ses signaux.
##
## Comment jouer :
##   1. Pioche (1 carte du deck + 1 Ordure).
##   Survole une carte pour voir ce que font ses sigils.
##   2. Clique une carte de ta main, puis :
##      - si elle coûte des sacrifices, clique les cartes du terrain à sacrifier ;
##      - clique le couloir où la poser (vert = possible).
##   3. « Fin du tour » : tes cartes attaquent, puis l'ennemi joue.

const STARTER_DECK: DeckData = preload("res://data/decks/starter_deck.tres")
const TRASH_CARD: CardData = preload("res://data/cards/trash.tres")
const ENEMY_PLAN: EnemyPlan = preload("res://data/enemies/training_enemy.tres")

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_SELECTED := Color(1.0, 0.85, 0.3)
const COLOR_SACRIFICE := Color(1.0, 0.45, 0.45)
const COLOR_CAN_SACRIFICE := Color(1.0, 0.75, 0.6)
const COLOR_TARGET := Color(0.55, 1.0, 0.55)

var combat: Combat
var input: PlayInput
var journal: CombatLog

var _turn_label: Label
var _balance_label: Label
var _balance_bar: ProgressBar
var _hint_label: Label
var _piles_label: Label
var _log_label: Label
var _enemy_lanes: Array[Button] = []
var _player_lanes: Array[Button] = []
var _hand_box: HBoxContainer
var _draw_button: Button
var _end_turn_button: Button
var _discard_hand_button: Button
var _cancel_button: Button
var _restart_button: Button


func _ready() -> void:
	_build_ui()
	_new_combat()


func _new_combat() -> void:
	combat = Combat.new(STARTER_DECK, TRASH_CARD, null, ENEMY_PLAN)
	input = PlayInput.new(combat)
	journal = CombatLog.new(combat)
	combat.start()
	_refresh()


# --- Actions du joueur (tout passe par PlayInput) ------------------------------

func _on_draw_pressed() -> void:
	var names: Array[String] = []
	for card: CardInstance in input.draw():
		names.append(card.data.display_name)
	if not names.is_empty():
		journal.add("Tu pioches : %s" % " + ".join(names))
	_refresh()


func _on_hand_card_pressed(card: CardInstance) -> void:
	input.press_hand_card(card)
	_refresh()


func _on_player_lane_pressed(lane: int) -> void:
	var was_discarding: bool = input.mode == PlayInput.Mode.DISCARD_HAND
	if input.press_player_lane(lane) and was_discarding:
		journal.add("Main défaussée, 5 nouvelles cartes !")
	_refresh()


func _on_discard_hand_pressed() -> void:
	input.start_discard_hand()
	_refresh()


func _on_end_turn_pressed() -> void:
	input.end_turn()
	_refresh()


func _on_cancel_pressed() -> void:
	input.cancel()
	_refresh()


# --- Affichage -----------------------------------------------------------------

func _refresh() -> void:
	var board: Board = combat.board
	var ended: bool = combat.phase == Combat.Phase.ENDED

	_turn_label.text = "Tour %d — %s" % [combat.turn, _phase_name()]
	var value: int = board.balance.value
	_balance_label.text = "Balance : %+d   (victoire à +7, défaite à −7)" % value
	_balance_bar.value = value
	_piles_label.text = "Deck : %d   Défausse : %d   Main : %d" % [
		combat.player_cards.draw_pile.size(), combat.player_cards.discard_pile.size(), combat.player_cards.hand.size()]

	for lane: int in Board.LANE_COUNT:
		_fill_lane_button(_enemy_lanes[lane], E, lane)
		_fill_lane_button(_player_lanes[lane], P, lane)
		_player_lanes[lane].modulate = _lane_color(input.lane_state(lane))

	for child: Node in _hand_box.get_children():
		_hand_box.remove_child(child)
		child.queue_free()
	for card: CardInstance in combat.player_cards.hand:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 110)
		button.text = _hand_card_text(card)
		button.tooltip_text = CardText.tooltip(card)
		button.modulate = COLOR_SELECTED if card == input.selected_card else COLOR_NORMAL
		button.disabled = ended
		button.pressed.connect(_on_hand_card_pressed.bind(card))
		_hand_box.add_child(button)

	_draw_button.disabled = not input.can_draw()
	_end_turn_button.disabled = not input.can_end_turn()
	_discard_hand_button.disabled = not input.can_discard_hand()
	_cancel_button.disabled = input.mode == PlayInput.Mode.NONE
	_restart_button.visible = ended

	_hint_label.text = input.hint()
	_log_label.text = journal.text()


func _fill_lane_button(button: Button, side: int, lane: int) -> void:
	var card: CardInstance = combat.board.get_card(side, lane)
	if card == null:
		button.text = "Couloir %d\n\n— vide —" % (lane + 1)
		button.tooltip_text = ""
		return
	button.tooltip_text = CardText.tooltip(card)
	var lines: Array[String] = [card.data.display_name]
	lines.append("ATK %d   PV %d/%d" % [combat.board.attack_of(side, lane), card.health, card.max_health])
	var sigils: String = CardText.sigil_names(card.data)
	if sigils != "":
		lines.append(sigils)
	var states: String = CardText.states(card)
	if states != "":
		lines.append(states)
	button.text = "\n".join(lines)


func _lane_color(state: int) -> Color:
	match state:
		PlayInput.LaneState.CAN_SACRIFICE:
			return COLOR_CAN_SACRIFICE
		PlayInput.LaneState.SACRIFICE:
			return COLOR_SACRIFICE
		PlayInput.LaneState.TARGET:
			return COLOR_TARGET
		PlayInput.LaneState.SACRIFICE_TARGET:
			return COLOR_SACRIFICE.lerp(COLOR_TARGET, 0.5)
	return COLOR_NORMAL


func _hand_card_text(card: CardInstance) -> String:
	var lines: Array[String] = [card.data.display_name, "ATK %d   PV %d" % [card.attack, card.health], CardText.cost(card.data)]
	var sigils: String = CardText.sigil_names(card.data)
	if sigils != "":
		lines.append(sigils)
	return "\n".join(lines)


func _phase_name() -> String:
	match combat.phase:
		Combat.Phase.DRAW:
			return "pioche"
		Combat.Phase.PLAY:
			return "pose tes cartes"
		Combat.Phase.ENDED:
			return "combat terminé"
	return ""


# --- Construction de l'interface ----------------------------------------------

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side_name: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side_name, 16)
	add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	margin.add_child(columns)

	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 10)
	columns.add_child(main)

	_turn_label = Label.new()
	_turn_label.add_theme_font_size_override("font_size", 22)
	main.add_child(_turn_label)

	_balance_label = Label.new()
	main.add_child(_balance_label)
	_balance_bar = ProgressBar.new()
	_balance_bar.min_value = -Balance.WIN_GAP
	_balance_bar.max_value = Balance.WIN_GAP
	_balance_bar.step = 1
	_balance_bar.show_percentage = false
	_balance_bar.custom_minimum_size = Vector2(0, 18)
	main.add_child(_balance_bar)

	main.add_child(_section_label("Ennemi"))
	main.add_child(_lane_row(_enemy_lanes, false))
	main.add_child(_section_label("Toi"))
	main.add_child(_lane_row(_player_lanes, true))

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_color_override("font_color", COLOR_SELECTED)
	main.add_child(_hint_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	main.add_child(actions)
	_draw_button = _action_button(actions, "Piocher (1 carte + 1 Ordure)", _on_draw_pressed)
	_end_turn_button = _action_button(actions, "Fin du tour", _on_end_turn_pressed)
	_discard_hand_button = _action_button(actions, "Défausser ma main (sacrifice)", _on_discard_hand_pressed)
	_cancel_button = _action_button(actions, "Annuler", _on_cancel_pressed)
	_restart_button = _action_button(actions, "Rejouer", _new_combat)

	_piles_label = Label.new()
	main.add_child(_piles_label)

	main.add_child(_section_label("Ta main"))
	var hand_scroll := ScrollContainer.new()
	hand_scroll.custom_minimum_size = Vector2(0, 125)
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(hand_scroll)
	_hand_box = HBoxContainer.new()
	_hand_box.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(_hand_box)

	var side_panel := VBoxContainer.new()
	side_panel.custom_minimum_size = Vector2(330, 0)
	columns.add_child(side_panel)
	side_panel.add_child(_section_label("Journal"))
	_log_label = Label.new()
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_child(_log_label)


func _lane_row(buttons: Array[Button], clickable: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for lane: int in Board.LANE_COUNT:
		var button := Button.new()
		button.custom_minimum_size = Vector2(170, 105)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if clickable:
			button.pressed.connect(_on_player_lane_pressed.bind(lane))
		else:
			# Pas de clic sur les cartes ennemies, mais le survol affiche l'infobulle.
			button.focus_mode = Control.FOCUS_NONE
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			button.button_mask = 0
		row.add_child(button)
		buttons.append(button)
	return row


func _action_button(parent: Container, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	return label
