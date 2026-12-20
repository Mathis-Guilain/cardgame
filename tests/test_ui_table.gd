extends TestCase
## Tests de la table 3D (étape 3), en mode instantané (sans animations).

const SCENE: String = "res://scenes/combat_table.tscn"
const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY


func open_table() -> Node3D:
	var table: Node3D = (load(SCENE) as PackedScene).instantiate() as Node3D
	table.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(table)
	return table


## Chaque carte de la main et du plateau a exactement un Card3D, et rien d'autre.
func check_nodes_match(table: Node3D, when: String) -> void:
	var combat: Combat = table.combat
	var expected: Array[CardInstance] = combat.player_cards.hand.duplicate()
	for side: int in [P, E]:
		expected.append_array(combat.board.cards_of(side))
	check_eq(table._nodes.size(), expected.size(), "%s : une carte 3D par carte visible" % when)
	for card: CardInstance in expected:
		check(table._nodes.has(card), "%s : %s a sa carte 3D" % [when, card.data.display_name])


func play_one_turn(table: Node3D) -> void:
	table._on_draw_pressed()
	var combat: Combat = table.combat
	for card: CardInstance in combat.player_cards.hand.duplicate():
		if combat.phase != Combat.Phase.PLAY:
			return
		table._on_card_clicked(table._nodes[card])
		if table.input.mode == PlayInput.Mode.CHOOSE_SACRIFICES:
			for lane: int in Board.LANE_COUNT:
				if table.input.mode == PlayInput.Mode.CHOOSE_SACRIFICES and combat.board.get_card(P, lane) != null:
					table._on_slot_clicked(lane)
		if table.input.mode == PlayInput.Mode.CHOOSE_LANE:
			for lane: int in Board.LANE_COUNT:
				if table.input.mode == PlayInput.Mode.CHOOSE_LANE and table.input.lane_state(lane) != PlayInput.LaneState.NORMAL:
					table._on_slot_clicked(lane)
		table.input.cancel()
	table._on_end_turn_pressed()


func test_table_starts_with_hand_and_enemy_setup() -> void:
	var table := open_table()
	check_eq(table.combat.phase, Combat.Phase.DRAW, "phase de pioche")
	check_nodes_match(table, "au départ")
	var gobelin: Card3D = table._nodes[table.combat.board.get_card(E, 1)]
	check(gobelin.position.distance_to(table._slot_pos(E, 1)) < 0.01, "le Gobelin ennemi est dans son couloir")
	table.queue_free()


func test_full_combat_on_table_ends() -> void:
	var table := open_table()
	var turns: int = 0
	while table.combat.phase != Combat.Phase.ENDED and turns < 40:
		play_one_turn(table)
		check_nodes_match(table, "tour %d" % (turns + 1))
		turns += 1
	check_eq(table.combat.phase, Combat.Phase.ENDED, "le combat se termine (en %d tours)" % turns)
	check(table._continue_button.visible, "le bouton Continuer apparaît")
	check(table._end_label.visible, "le message de fin s'affiche")
	table._on_continue_pressed()
	check(table.combat.phase != Combat.Phase.ENDED or table._merchant.visible, "on passe à la suite")
	table.queue_free()


## Termine le combat en cours en forçant la balance, puis clique « Continuer ».
func force_end(table: Node3D, player_wins: bool) -> void:
	var balance: Balance = table.combat.board.balance
	if player_wins:
		balance.add_player_damage(Balance.WIN_GAP)
	else:
		balance.add_enemy_damage(Balance.WIN_GAP)
	table.combat._check_end()
	table._run_queue()
	table._on_continue_pressed()


func test_defeat_replays_same_combat_with_a_line() -> void:
	var table := open_table()
	var first: Combat = table.combat
	force_end(table, false)
	check(table.combat != first, "nouveau combat")
	check_eq(table.run.encounter_index, 0, "même adversaire")
	check(table._defeat_line != "", "une réplique après la défaite")
	check(table.journal.text().contains(table._defeat_line), "la réplique est dans le journal")
	check_nodes_match(table, "après la défaite")
	table.queue_free()


func test_whole_zone_through_table_with_a_trade() -> void:
	var table := open_table()
	table.run.money = 20
	for i: int in 3:
		check(table._opponent_label.text.begins_with("Combat %d/3" % (i + 1)), "titre du combat %d" % (i + 1))
		force_end(table, true)
		var merchant: MerchantPanel = table._merchant
		check(merchant.visible, "le marchand s'ouvre après le combat %d" % (i + 1))
		if i == 0:
			var wanted: CardData = table.run.merchant_offer[0]
			merchant.select_wanted(wanted)
			merchant.select_given(table.run.deck[0])
			check(not merchant._trade_button.disabled, "échange possible")
			merchant._on_trade_pressed()
			check(table.run.deck.has(wanted), "la carte achetée est dans le deck")
		merchant.left.emit()
		check(not merchant.visible, "le marchand se ferme")
		check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat suivant commence")
	check(table._opponent_label.text.begins_with("Mini-boss"), "puis le mini-boss")
	force_end(table, true)
	var dialogue: DialoguePanel = table._dialogue
	check(dialogue.visible, "l'hermine prend la parole")
	check(not table._zone_done_panel.visible, "le panneau de fin attend la fin du dialogue")
	check(table._ermine_node != null, "la carte de l'hermine est sur la table")
	var speakers: Array[String] = []
	var guard: int = 0
	while dialogue.visible and guard < 50:
		speakers.append(dialogue._speaker_label.text if dialogue._speaker_label.visible else "")
		dialogue.advance()
		guard += 1
	check(speakers.has("Hermine"), "c'est bien l'hermine qui parle")
	check(table._zone_done_panel.visible, "zone terminée")
	check(table.run.deck.has(load("res://data/cards/ermine.tres") as CardData), "l'hermine est dans le deck")
	table._new_run()
	check_eq(table.run.encounter_index, 0, "Recommencer : retour au premier combat")
	check(not table._zone_done_panel.visible, "le panneau de fin disparaît")
	table.queue_free()


func test_selected_card_is_raised_and_target_lanes_glow() -> void:
	var table := open_table()
	table._on_draw_pressed()
	var free_card: CardInstance = null
	for card: CardInstance in table.combat.player_cards.hand:
		if card.data.sacrifice_cost == 0:
			free_card = card
	check(free_card != null, "une carte gratuite en main")
	var node: Card3D = table._nodes[free_card]
	var before: float = node.position.y
	table._on_card_clicked(node)
	check(node.position.y > before, "la carte choisie se soulève")
	check_eq(table.input.lane_state(0), PlayInput.LaneState.TARGET, "le couloir 1 est une cible")
	var slot_color: Color = (table._player_slots[0].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	check(slot_color == table.HIGHLIGHT[PlayInput.LaneState.TARGET], "le couloir cible est coloré")
	table._on_slot_clicked(0)
	check(table.combat.board.get_card(P, 0) == free_card, "la carte est posée")
	check(node.position.distance_to(table._slot_pos(P, 0)) < 0.01, "la carte 3D est dans le couloir")
	table.queue_free()


func test_balance_tilts_with_value() -> void:
	var table := open_table()
	table._show_balance(3)
	check(table._scale_beam.rotation.z < 0.0, "+3 : le fléau penche côté joueur")
	table._show_balance(-3)
	check(table._scale_beam.rotation.z > 0.0, "−3 : le fléau penche côté ennemi")
	table.queue_free()


func test_first_strange_card_darkens_the_room() -> void:
	var table := open_table()
	for i: int in 3:
		force_end(table, true)
		table._merchant.left.emit()
	check(table.run.is_boss_fight(), "combat contre le vieux monsieur")
	var light_before: float = table._lamp.light_energy
	var turns: int = 0
	while not table._strange_seen and table.combat.phase != Combat.Phase.ENDED and turns < 4:
		play_one_turn(table)
		turns += 1
	check(table._strange_seen, "la première carte étrange est arrivée")
	check(table._lamp.light_energy < light_before, "la lumière a baissé")
	check(table.journal.text().contains("Celle-là"), "la réplique sombre est dans le journal")
	var found: bool = false
	for card: CardInstance in table.combat.board.cards_of(E):
		if card.data.is_strange:
			found = true
			var node: Card3D = table._nodes[card]
			check(node._frame.visible, "cadre violet autour de la carte étrange")
			check_eq(node._name_label.text, card.data.display_name, "après la mutation, elle porte son nom étrange")
	check(found or table.combat.phase == Combat.Phase.ENDED, "la carte étrange est sur la table")
	table._new_combat()
	check_eq(table._lamp.light_energy, 3.0, "lumière normale au combat suivant")
	table.queue_free()
