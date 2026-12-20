extends TestCase
## Test « fumée » de l'interface de combat : on joue des parties entières en
## appelant les mêmes fonctions que les clics, pour vérifier que rien ne casse.

const SCENE: String = "res://scenes/combat_prototype.tscn"
const P: int = Board.Side.PLAYER


func open_ui() -> Control:
	var ui: Control = (load(SCENE) as PackedScene).instantiate() as Control
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	return ui


## Joue un tour par l'interface : pioche, pose tout ce qui est possible, fin du tour.
func play_one_turn(ui: Control) -> void:
	ui._on_draw_pressed()
	var combat: Combat = ui.combat
	for card: CardInstance in combat.player_cards.hand.duplicate():
		if combat.phase != Combat.Phase.PLAY:
			return
		ui._on_hand_card_pressed(card)
		if ui.input.mode == PlayInput.Mode.CHOOSE_SACRIFICES:
			for lane: int in Board.LANE_COUNT:
				if ui.input.mode == PlayInput.Mode.CHOOSE_SACRIFICES and combat.board.get_card(P, lane) != null:
					ui._on_player_lane_pressed(lane)
		if ui.input.mode == PlayInput.Mode.CHOOSE_LANE:
			for lane: int in Board.LANE_COUNT:
				if ui.input.mode == PlayInput.Mode.CHOOSE_LANE and combat.can_play_card(card, lane, ui.input.sacrifice_lanes):
					ui._on_player_lane_pressed(lane)
		ui._on_cancel_pressed()
	ui._on_end_turn_pressed()


func test_full_combat_through_ui_ends() -> void:
	var ui := open_ui()
	check(ui.combat.phase == Combat.Phase.DRAW, "le combat démarre en phase de pioche")
	var turns: int = 0
	while ui.combat.phase != Combat.Phase.ENDED and turns < 40:
		play_one_turn(ui)
		turns += 1
	check_eq(ui.combat.phase, Combat.Phase.ENDED, "le combat se termine (en %d tours)" % turns)
	check(ui._restart_button.visible, "le bouton Rejouer apparaît")
	ui.queue_free()


func test_restart_starts_a_fresh_combat() -> void:
	var ui := open_ui()
	var first: Combat = ui.combat
	play_one_turn(ui)
	ui._new_combat()
	check(ui.combat != first, "nouveau combat")
	check_eq(ui.combat.turn, 1, "retour au tour 1")
	check_eq(ui.combat.player_cards.hand.size(), 5, "nouvelle main de 5")
	ui.queue_free()


func test_discard_hand_through_ui() -> void:
	var ui := open_ui()
	play_one_turn(ui)
	if ui.combat.phase == Combat.Phase.ENDED:
		ui.queue_free()
		return
	ui._on_draw_pressed()
	var lane: int = -1
	for candidate: int in Board.LANE_COUNT:
		if ui.combat.board.get_card(P, candidate) != null:
			lane = candidate
	check(lane != -1, "au moins une carte sur le terrain après le tour 1")
	ui._on_discard_hand_pressed()
	ui._on_player_lane_pressed(lane)
	check_eq(ui.combat.player_cards.hand.size(), 5, "main défaussée : 5 nouvelles cartes")
	ui.queue_free()


func test_cards_show_sigil_tooltips() -> void:
	var ui := open_ui()
	var hand_buttons: Array[Node] = ui._hand_box.get_children()
	for i: int in ui.combat.player_cards.hand.size():
		var card: CardInstance = ui.combat.player_cards.hand[i]
		var tooltip: String = CardText.tooltip(card)
		check(tooltip.begins_with(card.data.display_name), "l'infobulle commence par le nom")
		for sigil_data: SigilData in card.data.sigils:
			check(tooltip.contains(sigil_data.description), "%s : description du sigil affichée" % card.data.display_name)
	check(hand_buttons.size() > 0, "des boutons de main existent")
	check((hand_buttons[0] as Button).tooltip_text != "", "le bouton a une infobulle")
	var enemy_button: Button = ui._enemy_lanes[1]
	check(enemy_button.tooltip_text.contains("Gobelin"), "la carte ennemie a aussi une infobulle")
	ui.queue_free()
