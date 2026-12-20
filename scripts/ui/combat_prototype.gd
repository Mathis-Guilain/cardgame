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
const LOG_LINES: int = 14

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_SELECTED := Color(1.0, 0.85, 0.3)
const COLOR_SACRIFICE := Color(1.0, 0.45, 0.45)
const COLOR_CAN_SACRIFICE := Color(1.0, 0.75, 0.6)
const COLOR_TARGET := Color(0.55, 1.0, 0.55)

enum Mode { NONE, CHOOSE_SACRIFICES, CHOOSE_LANE, DISCARD_HAND }

var combat: Combat

var _mode: int = Mode.NONE
var _selected_card: CardInstance = null
var _sacrifice_lanes: Array[int] = []
var _log: Array[String] = []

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


# --- Démarrage -----------------------------------------------------------------

func _new_combat() -> void:
	combat = Combat.new(STARTER_DECK, TRASH_CARD, null, ENEMY_PLAN)
	_log.clear()
	_connect_log_signals()
	combat.start()
	_reset_selection()
	_refresh()


func _connect_log_signals() -> void:
	var board: Board = combat.board
	combat.turn_started.connect(func(turn: int) -> void: _add_log("— Tour %d —" % turn))
	combat.combat_ended.connect(_on_combat_ended)
	board.card_placed.connect(func(side: int, lane: int, card: CardInstance) -> void:
		_add_log("%s pose %s (couloir %d)" % [_side_name(side), card.data.display_name, lane + 1]))
	board.card_attacked.connect(func(_side: int, _lane: int, attacker: CardInstance, target: CardInstance, damage: int) -> void:
		_add_log("%s frappe %s : −%d PV" % [attacker.data.display_name, target.data.display_name, damage]))
	board.direct_damage.connect(func(side: int, lane: int, amount: int) -> void:
		var attacker: CardInstance = board.get_card(side, lane)
		var attacker_name: String = attacker.data.display_name if attacker != null else "?"
		_add_log("%s : %d dans la balance (%s)" % [attacker_name, amount, _side_name(side)]))
	board.attack_redirected.connect(func(_side: int, _from: int, shield_lane: int) -> void:
		_add_log("Bouclier humain ! L'attaque part vers le couloir %d" % (shield_lane + 1)))
	board.card_died.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		_add_log("%s meurt" % card.data.display_name))
	board.card_healed.connect(func(_side: int, _lane: int, card: CardInstance, amount: int) -> void:
		_add_log("%s est soigné(e) : +%d PV" % [card.data.display_name, amount]))
	board.card_frozen.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		_add_log("%s est gelé(e)" % card.data.display_name))
	board.card_moved.connect(func(_side: int, _from: int, to_lane: int, card: CardInstance) -> void:
		_add_log("%s se déplace au couloir %d" % [card.data.display_name, to_lane + 1]))
	board.card_revived.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		_add_log("%s se recoud et revient !" % card.data.display_name))


# --- Actions du joueur ---------------------------------------------------------

func _on_draw_pressed() -> void:
	var names: Array[String] = []
	for card: CardInstance in combat.draw_turn():
		names.append(card.data.display_name)
	if not names.is_empty():
		_add_log("Tu pioches : %s" % " + ".join(names))
	_refresh()


func _on_hand_card_pressed(card: CardInstance) -> void:
	if combat.phase != Combat.Phase.PLAY:
		_hint("Pioche d'abord une carte.")
		return
	if _selected_card == card:
		_reset_selection()
		_refresh()
		return
	_reset_selection()
	_selected_card = card
	var cost: int = card.data.sacrifice_cost
	if cost == 0:
		_mode = Mode.CHOOSE_LANE
	elif combat.board.cards_of(P).size() < cost:
		_reset_selection()
		_hint("%s coûte %d sacrifice(s) : pas assez de cartes sur le terrain." % [card.data.display_name, cost])
		return
	else:
		_mode = Mode.CHOOSE_SACRIFICES
	_refresh()


func _on_player_lane_pressed(lane: int) -> void:
	match _mode:
		Mode.CHOOSE_SACRIFICES:
			if combat.board.get_card(P, lane) == null:
				return
			if _sacrifice_lanes.has(lane):
				_sacrifice_lanes.erase(lane)
			else:
				_sacrifice_lanes.append(lane)
			if _sacrifice_lanes.size() == _selected_card.data.sacrifice_cost:
				_mode = Mode.CHOOSE_LANE
		Mode.CHOOSE_LANE:
			if not combat.play_card(_selected_card, lane, _sacrifice_lanes):
				_hint("Impossible de poser cette carte ici.")
				return
			_reset_selection()
		Mode.DISCARD_HAND:
			if combat.discard_hand_for_sacrifice(lane):
				_add_log("Main défaussée, 5 nouvelles cartes !")
				_reset_selection()
	_refresh()


func _on_discard_hand_pressed() -> void:
	_reset_selection()
	_mode = Mode.DISCARD_HAND
	_refresh()


func _on_end_turn_pressed() -> void:
	_reset_selection()
	combat.end_turn()
	_refresh()


func _on_cancel_pressed() -> void:
	_reset_selection()
	_refresh()


func _on_combat_ended(outcome: int) -> void:
	if outcome == Balance.Outcome.PLAYER_WON:
		_add_log("VICTOIRE ! +%d bonbon(s)" % combat.money_earned())
	else:
		_add_log("Défaite… Rejoue le combat !")


func _reset_selection() -> void:
	_mode = Mode.NONE
	_selected_card = null
	_sacrifice_lanes.clear()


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
		_player_lanes[lane].modulate = _player_lane_color(lane)

	for child: Node in _hand_box.get_children():
		child.queue_free()
	for card: CardInstance in combat.player_cards.hand:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 110)
		button.text = _hand_card_text(card)
		button.tooltip_text = _card_tooltip(card)
		button.modulate = COLOR_SELECTED if card == _selected_card else COLOR_NORMAL
		button.disabled = ended
		button.pressed.connect(_on_hand_card_pressed.bind(card))
		_hand_box.add_child(button)

	var drawing: bool = combat.phase == Combat.Phase.DRAW
	var playing: bool = combat.phase == Combat.Phase.PLAY
	_draw_button.disabled = not drawing
	_end_turn_button.disabled = not playing
	_discard_hand_button.disabled = not playing or combat.turn <= 1 or board.cards_of(P).is_empty()
	_cancel_button.disabled = _mode == Mode.NONE
	_restart_button.visible = ended

	_hint_label.text = _current_hint()
	_log_label.text = "\n".join(_log)


func _fill_lane_button(button: Button, side: int, lane: int) -> void:
	var card: CardInstance = combat.board.get_card(side, lane)
	if card == null:
		button.text = "Couloir %d\n\n— vide —" % (lane + 1)
		button.tooltip_text = ""
		return
	button.tooltip_text = _card_tooltip(card)
	var lines: Array[String] = [card.data.display_name]
	lines.append("ATK %d   PV %d/%d" % [combat.board.attack_of(side, lane), card.health, card.max_health])
	var sigils: String = _sigil_names(card.data)
	if sigils != "":
		lines.append(sigils)
	var states: Array[String] = []
	if card.hidden:
		states.append("[Planqué]")
	if card.frozen_phases > 0:
		states.append("[Gelé]")
	if card.is_weak_copy:
		states.append("[Version faible]")
	if not states.is_empty():
		lines.append(" ".join(states))
	button.text = "\n".join(lines)


func _player_lane_color(lane: int) -> Color:
	var card: CardInstance = combat.board.get_card(P, lane)
	match _mode:
		Mode.CHOOSE_SACRIFICES:
			if _sacrifice_lanes.has(lane):
				return COLOR_SACRIFICE
			if card != null:
				return COLOR_CAN_SACRIFICE
		Mode.CHOOSE_LANE:
			if _sacrifice_lanes.has(lane):
				return COLOR_SACRIFICE.lerp(COLOR_TARGET, 0.5)
			if combat.can_play_card(_selected_card, lane, _sacrifice_lanes):
				return COLOR_TARGET
		Mode.DISCARD_HAND:
			if card != null:
				return COLOR_CAN_SACRIFICE
	return COLOR_NORMAL


func _hand_card_text(card: CardInstance) -> String:
	var lines: Array[String] = [card.data.display_name, "ATK %d   PV %d" % [card.attack, card.health]]
	var cost: int = card.data.sacrifice_cost
	lines.append("Gratuit" if cost == 0 else "Coût : %d sacrifice%s" % [cost, "s" if cost > 1 else ""])
	var sigils: String = _sigil_names(card.data)
	if sigils != "":
		lines.append(sigils)
	return "\n".join(lines)


## Texte affiché au survol : chaque sigil avec son explication, et les états.
func _card_tooltip(card: CardInstance) -> String:
	var lines: Array[String] = [card.data.display_name]
	if card.data.sigils.is_empty():
		lines.append("Aucun sigil.")
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null:
			lines.append("• %s : %s" % [sigil_data.display_name, sigil_data.description])
	if card.hidden:
		lines.append("[Planqué] ne tape pas et ne prend pas de dégâts ce tour-ci.")
	if card.frozen_phases > 0:
		lines.append("[Gelé] ne fera rien à son prochain tour.")
	if card.is_weak_copy:
		lines.append("[Version faible] invoquée par Fils à papa.")
	return "\n".join(lines)


func _sigil_names(data: CardData) -> String:
	var names: Array[String] = []
	for sigil_data: SigilData in data.sigils:
		if sigil_data != null:
			names.append(sigil_data.display_name)
	return ", ".join(names)


func _current_hint() -> String:
	if combat.phase == Combat.Phase.ENDED:
		if combat.outcome == Balance.Outcome.PLAYER_WON:
			return "Victoire ! Tu gagnes %d bonbon(s). Clique « Rejouer » pour recommencer." % combat.money_earned()
		return "Défaite… Clique « Rejouer » pour retenter le combat."
	match _mode:
		Mode.CHOOSE_SACRIFICES:
			return "Clique %d carte(s) de ton terrain à sacrifier pour %s (%d/%d)." % [
				_selected_card.data.sacrifice_cost, _selected_card.data.display_name,
				_sacrifice_lanes.size(), _selected_card.data.sacrifice_cost]
		Mode.CHOOSE_LANE:
			return "Clique un couloir vert pour poser %s." % _selected_card.data.display_name
		Mode.DISCARD_HAND:
			return "Clique la carte de ton terrain à sacrifier pour défausser ta main et repiocher 5 cartes."
	if combat.phase == Combat.Phase.DRAW:
		return "Pioche : 1 carte de ton deck + 1 Ordure (0/1, faite pour être sacrifiée)."
	return "Clique une carte de ta main pour la poser, puis « Fin du tour »."


func _hint(text: String) -> void:
	_hint_label.text = text


func _add_log(line: String) -> void:
	_log.append(line)
	while _log.size() > LOG_LINES:
		_log.pop_front()


func _phase_name() -> String:
	match combat.phase:
		Combat.Phase.DRAW:
			return "pioche"
		Combat.Phase.PLAY:
			return "pose tes cartes"
		Combat.Phase.ENDED:
			return "combat terminé"
	return ""


func _side_name(side: int) -> String:
	return "Toi" if side == P else "Ennemi"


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
