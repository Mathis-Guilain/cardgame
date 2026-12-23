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
	check(table._can_ring() and table._bell_glow.visible, "la cloche brille : on peut passer à la suite")
	check(table._room.mood in [Room.Mood.WON, Room.Mood.LOST], "la lumière montre la fin du combat")
	table._on_bell_clicked()
	check(table.combat.phase != Combat.Phase.ENDED or table._paths.visible, "on passe à la suite")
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


func test_whole_zone_through_table_with_a_purchase() -> void:
	var table := open_table()
	table.run.money = 20
	var count: int = table.run.zone.encounters.size()
	for i: int in count:
		check(table._encounter_title().begins_with("Combat %d/%d" % [i + 1, count]), "titre du combat %d" % (i + 1))
		force_end(table, true)
		check(table._paths.visible, "choix d'événement après le combat %d" % (i + 1))
		if i == 0:
			var forced: Array[int] = [ZoneRun.EventType.SHOP]
			table.run.event_choices = forced
			table._on_event_chosen(ZoneRun.EventType.SHOP)
			var wanted: CardData = table.run.shop_offer[0]
			table._shop.buy(wanted)
			check(table.run.deck.has(wanted), "la carte achetée est dans le deck")
			check_eq(table._money_label.text.contains(str(table.run.money)), true, "l'argent affiché est à jour")
			table._leave_button.press()
		else:
			table._demo_skip_event()
		check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat suivant commence")
	check(table._encounter_title().begins_with("Mini-boss"), "puis le mini-boss")
	force_end(table, true)
	var dialogue: DialoguePanel = table._dialogue
	check(dialogue.visible, "l'hermine prend la parole")
	check(table._guest_node != null, "la carte de l'hermine est sur la table")
	var speakers: Array[String] = []
	var lines: Array[String] = []
	var guard: int = 0
	while dialogue.visible and guard < 50:
		speakers.append(dialogue._speaker_label.text if dialogue._speaker_label.visible else "")
		lines.append(dialogue._text_label.text)
		dialogue.advance()
		guard += 1
	check(speakers.has("Hermine"), "c'est bien l'hermine qui parle")
	check_eq(lines[-1], "L'hermine rejoint ton deck.", "l'annonce est écrite dans la boîte de dialogue")
	check_eq(table.run.zone.resource_path, "res://data/zones/zone_2.tres", "puis on entre dans le garage")
	check(table.run.deck.has(load("res://data/cards/ermine.tres") as CardData), "l'hermine est dans le deck")
	table._new_run()
	check_eq(table.run.encounter_index, 0, "Recommencer : retour au premier combat")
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
	var slot_color: Color = (table._slot_chalks[0].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	check(slot_color == table.HIGHLIGHT[PlayInput.LaneState.TARGET], "le couloir cible est coloré")
	table._on_slot_clicked(0)
	check(table.combat.board.get_card(P, 0) == free_card, "la carte est posée")
	check(node.position.distance_to(table._slot_pos(P, 0)) < 0.01, "la carte 3D est dans le couloir")
	table.queue_free()


func test_balance_tilts_with_value() -> void:
	var table := open_table()
	table._show_balance(3)
	check(table._scale_beam.rotation.x > 0.0, "+3 : le fléau penche vers le joueur (devant)")
	check(table._needle.rotation.z > 0.0, "+3 : l'aiguille penche côté joueur")
	table._show_balance(-3)
	check(table._scale_beam.rotation.x < 0.0, "−3 : le fléau penche vers l'ennemi (au fond)")
	check(table._needle.rotation.z < 0.0, "−3 : l'aiguille penche côté ennemi")
	table.queue_free()


func test_first_strange_card_darkens_the_room() -> void:
	var table := open_table()
	for i: int in table.run.zone.encounters.size():
		force_end(table, true)
		table._demo_skip_event()
	check(table.run.is_boss_fight(), "combat contre le vieux monsieur")
	var turns: int = 0
	# Le joueur ne pose rien : le combat dure assez longtemps (résultat qui ne dépend pas du hasard).
	while not table._strange_seen and table.combat.phase != Combat.Phase.ENDED and turns < 4:
		table._on_draw_pressed()
		table._on_end_turn_pressed()
		turns += 1
	check(table._strange_seen, "la première carte étrange est arrivée")
	check_eq(table._room.day, 0.0, "la nuit est tombée")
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
	check_eq(table._room.mood, Room.Mood.NORMAL, "lumière normale au combat suivant (mais de nuit)")
	table.queue_free()


func test_zone_1_events_shop_and_lights() -> void:
	var table := open_table()
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	table._new_run(table.ZONE_1, cards, 30)
	check_eq(table._lamps.count(), 5, "5 lumières dans le décor")
	force_end(table, true)
	check(table._paths.visible, "choix d'événement après la victoire")
	var forced_shop: Array[int] = [ZoneRun.EventType.SHOP]  # tirage au hasard : on l'impose
	table.run.event_choices = forced_shop
	table._on_event_chosen(ZoneRun.EventType.SHOP)
	var shop: ShopChoice = table._shop
	check(shop.is_open and table._leave_button.visible, "la boutique s'ouvre")
	var card: CardData = table.run.shop_offer[0]
	shop.buy(card)
	check(table.run.deck.has(card), "achat : la carte est dans le deck")
	shop.select_to_remove(table.run.deck[0])
	var size_before: int = table.run.deck.size()
	shop.click_bin()
	check_eq(table.run.deck.size(), size_before - 1, "retrait d'une carte")
	shop.buy_golden()
	check(table.run.deck.has(load("res://data/cards/golden_trash.tres") as CardData), "Ordure dorée achetée")
	check(table._lamps.is_lit(0) and not table._lamps.is_lit(1), "la première lumière est allumée")
	table._leave_button.press()
	check(not shop.is_open, "la boutique se ferme")
	check_eq(table.run.encounter_index, 1, "combat suivant")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat commence")
	table.queue_free()


func test_balance_moves_only_at_checkpoints() -> void:
	var table := open_table()
	table._on_draw_pressed()
	var queued: int = table._queue.size()
	table.combat.board.balance.add_player_damage(2)
	check_eq(table._queue.size(), queued, "un coup ne fait pas bouger la balance tout de suite")
	check_eq(table._shown_balance, 0, "la balance affiche encore 0")
	table._balance_checkpoint()
	table._run_queue()
	check_eq(table._shown_balance, 2, "mise à jour au point de contrôle")
	check(table._needle.rotation.z > 0.0, "l'aiguille a bougé")
	check_eq(table._candies.count(1), 2, "2 bonbons sur le plateau du joueur")
	table.queue_free()


func test_balance_shows_final_value_after_each_turn() -> void:
	var table := open_table()
	for i: int in 3:
		if table.combat.phase == Combat.Phase.ENDED:
			break
		play_one_turn(table)
		check_eq(table._shown_balance, table.combat.board.balance.value, "tour %d : balance à jour en fin de tour" % (i + 1))
	table.queue_free()


func test_chest_on_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 0)
	force_end(table, true)
	var forced_chest: Array[int] = [ZoneRun.EventType.CHEST]  # tirage au hasard : on l'impose
	table.run.event_choices = forced_chest
	table._on_event_chosen(ZoneRun.EventType.CHEST)
	check(table._chest.visible, "le coffre apparaît")
	check_eq(table._chest_cards.size() + (1 if table._offered_item != null else 0), 3, "3 choix sortent du coffre (parfois un objet)")
	var chosen: Card3D = table._chest_cards[1]
	var data: CardData = chosen.card.data
	table._on_chest_card_clicked(chosen)
	check(table.run.deck.has(data), "la carte choisie est dans le deck")
	check(not table._chest.visible, "le coffre disparaît")
	check_eq(table.run.encounter_index, 1, "combat suivant")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat commence")
	table.queue_free()


func test_altar_on_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 0)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.ALTAR]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.ALTAR)
	var panel: AltarChoice = table._altar_choice
	check(panel.is_open and table._altar.visible, "l'autel apparaît")
	check(table._leave_button.visible and not table._bell.visible, "« Partir » remplace la cloche")
	var knight: int = -1
	var goblin: int = -1
	for i: int in table.run.deck.size():
		if table.run.deck[i].id == &"pan_knight" and knight == -1:
			knight = i
		if table.run.deck[i].id == &"goblin" and goblin == -1:
			goblin = i
	panel.select_sacrifice(knight)
	check(panel.sigil != null, "un seul sigil : choisi d'office")
	panel.select_receiver(goblin)
	check(table._altar_left != null and table._altar_right != null, "les deux cartes sont posées sur l'autel")
	check(table._graft_button.enabled, "greffe possible")
	var size_before: int = table.run.deck.size()
	table._on_graft_requested()
	check_eq(table.run.deck.size(), size_before - 1, "carte sacrifiée")
	var grafted: bool = false
	for card: CardData in table.run.deck:
		if card.id == &"goblin" and card.has_sigil(&"human_shield"):
			grafted = true
	check(grafted, "le Gobelin porte Bouclier humain")
	check(not table._graft_button.enabled, "une seule greffe")
	table._leave_button.press()
	check(not table._leave_button.visible, "« Partir » disparaît")
	check(not table._altar.visible, "l'autel disparaît")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "combat suivant")
	table.queue_free()


func test_upgrade_bench_on_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 0)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.UPGRADE)
	var panel: UpgradeChoice = table._upgrade_choice
	check(panel.is_open and table._bench.visible, "l'établi apparaît")
	check(not table._stat_buttons_shown(), "pas de carte choisie : pas de stat à cliquer")
	var goblin: int = -1
	for i: int in table.run.deck.size():
		if table.run.deck[i].id == &"goblin":
			goblin = i
			break
	panel.select_card(goblin)
	check(table._bench_card != null, "la carte est posée sur l'établi")
	check(table._stat_buttons_shown(), "ses deux stats sont mises en évidence")
	check(table._bench_card.is_lifted(Card3D.Part.ATTACK) and table._bench_card.is_lifted(Card3D.Part.HEALTH), "elles sont surélevées")
	var attack: int = table.run.deck[goblin].attack
	table._on_upgrade_requested(ZoneRun.UpgradeStat.ATTACK)
	check_eq(table.run.deck[goblin].attack, attack + 1, "+1 ATK")
	check(not table._stat_buttons_shown(), "une seule amélioration : plus de stat à cliquer")
	check(not table._bench_card.is_lifted(Card3D.Part.ATTACK), "elles se reposent")
	table._leave_button.press()
	check(not table._bench.visible, "l'établi disparaît")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "combat suivant")
	table.queue_free()


func test_card_shows_upgrades_and_grafts() -> void:
	var base := load("res://data/cards/goblin.tres") as CardData
	var shield := load("res://data/cards/pan_knight.tres") as CardData
	var card: CardData = base.duplicate() as CardData
	card.attack += 1
	card.attack_bonus = 1
	var sigils: Array[SigilData] = [shield.sigils[0]]
	card.sigils = sigils
	card.grafted_sigils = sigils.duplicate()
	var node := Card3D.new()
	node.show_card(CardInstance.new(card), Board.Side.PLAYER, false, card.attack)
	check(node._foil.visible, "encadrement gravé visible")
	check(node._attack_label.modulate == Card3D.TEXT_DARK, "ATK améliorée : pas de vert hors combat")
	check(node._health_label.modulate == Card3D.TEXT_DARK, "PV normaux")
	check_eq(node.written_sigils(), [shield.sigils[0].display_name], "le sigil greffé est écrit une seule fois")
	check((node._sigils.get_child(0) as Label3D).modulate == Card3D.TEXT_GRAFTED, "à l'encre rouge")
	node.show_card(CardInstance.new(base), Board.Side.PLAYER, false, base.attack)
	check(not node._foil.visible, "carte normale : pas d'encadrement")
	check(node._attack_label.modulate == Card3D.TEXT_DARK, "carte normale : ATK normale")
	node.free()


func test_deck_and_bell_replace_the_buttons() -> void:
	var table := open_table()
	check(table._deck_glow.visible and not table._bell_glow.visible, "au début du tour, seul le deck brille")
	table._on_bell_clicked()
	check_eq(table.combat.phase, Combat.Phase.DRAW, "sonner avant de piocher ne fait rien")
	table._on_deck_clicked(true)
	check(table._pile_display.visible, "clic droit sur le deck : on voit ses cartes")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "sans piocher")
	table._pile_display.close()
	var hand: int = table.combat.player_cards.hand.size()
	table._on_deck_clicked(false)
	check_eq(table.combat.player_cards.hand.size(), hand + 2, "clic gauche : 1 carte + 1 Ordure")
	check(not table._deck_glow.visible and table._bell_glow.visible, "puis la cloche brille")
	table._on_deck_clicked(false)
	check_eq(table.combat.player_cards.hand.size(), hand + 2, "on ne pioche pas deux fois")
	check(table._pile_display.visible, "plus rien à piocher : le clic montre le deck")
	table._pile_display.close()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	table.input.mode = PlayInput.Mode.CHOOSE_LANE
	table._unhandled_input(click)
	check_eq(table.input.mode, PlayInput.Mode.NONE, "clic droit : on repose la carte choisie")
	table._on_bell_clicked()
	check_eq(table.combat.turn, 2, "la cloche finit le tour")
	table.combat.board.balance.add_player_damage(5)  # rattrape ce que l'ennemi a marqué
	force_end(table, true)
	check(not table._bell.visible, "pas de cloche pendant un événement")
	table._on_deck_clicked(false)
	check(table._pile_display.visible, "hors combat, un simple clic montre le deck")
	table.queue_free()


## Mathis (7e partie) : regarder son deck ne doit plus se confondre avec piocher.
func test_deck_button_shows_the_deck_without_drawing() -> void:
	var table := open_table()
	check(table._deck_button.visible, "le bouton « Voir mon deck » est là dès le début du tour")
	var hand: int = table.combat.player_cards.hand.size()
	table._deck_button.pressed.emit()
	check(table._pile_display.visible, "le bouton ouvre le deck")
	check_eq(table.combat.player_cards.hand.size(), hand, "sans piocher")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "on peut encore piocher ensuite")
	var key := InputEventKey.new()
	key.keycode = KEY_D
	key.pressed = true
	table._input(key)
	check(not table._pile_display.visible, "la touche D referme")
	table._input(key)
	check(table._pile_display.visible, "et rouvre")
	table._pile_display.close()
	table._look(true)
	table._deck_button.pressed.emit()
	check(table._pile_display.visible and not table._looking, "quand on regarde en face, on revient d'abord à la table")
	table._pile_display.close()
	force_end(table, true)
	check(table._deck_button.visible, "le bouton reste entre les combats")
	table.queue_free()


func test_opponent_sits_in_front_of_the_table() -> void:
	var table := open_table()
	check(table._figure.visible, "l'adversaire est en face")
	check_eq(table._figure.look, &"child", "combat 1 : l'enfant")
	for zone: ZoneData in [table.ZONE_1, (table.ZONE_1 as ZoneData).next_zone]:
		for enemy: EnemyPlan in zone.encounters + [zone.boss]:
			table._figure.arrive(enemy.look)
			check(table._figure.visible, "%s a une silhouette" % enemy.opponent_name)
			check(not enemy.opening_lines.is_empty(), "%s a une phrase d'ouverture" % enemy.opponent_name)
	force_end(table, true)
	check(not table._figure.visible, "il part après le combat")
	table.queue_free()


func test_returning_visitor_says_another_line() -> void:
	var run := ZoneRun.new(load("res://data/zones/zone_1.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	run.encounter_index = 1
	var first: String = run.opening_line()
	run.encounter_index = 3
	check_eq(run.current_enemy(), run.zone.encounters[1], "la maman revient")
	check(run.opening_line() != first and run.opening_line() != "", "elle dit autre chose")


func test_talking_card_comes_to_the_front() -> void:
	var table := open_table()
	table._after_dialogue = func() -> void: pass
	table._dialogue.instant = true
	table._dialogue.play(table.FIRST_DEFEAT_DIALOGUE)
	check(table._talking_card != null and table._talking_card.is_raised(), "l'hermine passe au premier plan")
	while table._dialogue.visible:
		table._dialogue.advance()
	check(table._talking_card == null, "elle repart à la fin")
	table.queue_free()


func test_falling_object_becomes_a_card() -> void:
	var toolbox := load("res://data/cards/toolbox.tres") as CardData
	check(toolbox.falling_model != null, "la Boîte à outils a son objet en 3D")
	var object := toolbox.falling_model.instantiate() as FallingObject
	check(object != null, "c'est un objet qui tombe")
	if object != null:
		check(not object.find_children("*", "MeshInstance3D", true, false).is_empty(), "il est visible")
		object.free()


func test_two_talking_cards_stay_on_screen() -> void:
	var table := open_table()
	table._new_run((table.ZONE_1 as ZoneData).next_zone)
	table.run.deck.append(load("res://data/cards/ermine.tres"))
	table.run.encounter_index = 3
	table._new_combat()
	force_end(table, true)
	check(table._talkers.is_empty(), "narration : personne ne parle encore")
	var speakers: Array[String] = []
	while table._dialogue.visible:
		table._dialogue.advance()
		if table._dialogue.dialogue.lines[0].text.ends_with("rejoint ton deck."):
			table._dialogue.advance()  # la scène est finie : il reste l'annonce
			break
		check(table._talkers.size() == 2 and table._talkers.all(func(node: Card3D) -> bool: return node.is_raised()), "les deux cartes sont à l'écran")
		var speaker: String = table._dialogue.dialogue.lines[table._dialogue.index].speaker
		if speaker == "":
			check(table._talking_card == null, "narration : aucune ne se soulève")
			continue
		check_eq(table._talking_card.card.data.display_name, speaker, "celle qui parle est la bonne")
		for node: Card3D in table._talkers:
			if node != table._talking_card:
				check(node._raise_target.origin.y < table._talking_card._raise_target.origin.y, "elle est plus haute que l'autre")
		if not speakers.has(speaker):
			speakers.append(speaker)
	check_eq(speakers.size(), 2, "le Sergent et l'hermine parlent tous les deux")
	check(table._talkers.is_empty(), "elles repartent à la fin")
	table.queue_free()


func test_car_shadow_then_fall() -> void:
	var table := open_table()
	table._new_run((table.ZONE_1 as ZoneData).next_zone)
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	check(table._fall_shadow.visible, "l'ombre est là dès le tour 1")
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	if table.combat.phase != Combat.Phase.ENDED:
		check(not table._fall_shadow.visible, "elle part quand l'objet est tombé")
		check_nodes_match(table, "après la chute")
	table._new_combat()
	force_end(table, true)
	check(not table._fall_shadow.visible, "pas d'ombre après le combat")
	table.queue_free()


func test_sergeant_scene_and_boss_choice_on_the_table() -> void:
	var table := open_table()
	table._new_run((table.ZONE_1 as ZoneData).next_zone)
	table.run.encounter_index = 3
	table._new_combat()
	force_end(table, true)
	check(table._dialogue.visible and table._guest_node != null, "le Sergent arrive sur la table")
	table._dialogue.advance()
	check(table._talking_card == table._guest_node and table._guest_node.is_raised(), "il parle au premier plan")
	while table._dialogue.visible:
		table._dialogue.advance()
	check(table._paths.visible and table._guest_node == null, "puis les deux chemins")
	table._close_paths()
	table.run.stage = ZoneRun.Stage.COMBAT
	table.run.encounter_index = 5
	table._new_combat()
	force_end(table, true)
	check_eq(table._chest_cards.size(), 3, "3 cartes sur la table")
	var before: int = table.run.deck.size()
	table._on_boss_card_clicked(table._chest_cards[2])
	check_eq(table.run.deck.size(), before + 1, "la carte choisie rejoint le deck")
	check(table._chest_cards.is_empty(), "les autres sont parties")
	check_eq(table.run.zone.resource_path, "res://data/zones/zone_3.tres", "puis on entre dans la serre")
	table.queue_free()


func test_card_shows_skulls_and_plain_numbers() -> void:
	var node := Card3D.new()
	node.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(node)
	var mechanic := load("res://data/cards/mechanic.tres") as CardData
	node.show_card(CardInstance.new(mechanic), P, false, mechanic.attack)
	check_eq(node._skulls.get_child_count(), mechanic.sacrifice_cost, "une tête de mort par sacrifice")
	check_eq([node._attack_label.text, node._health_label.text], ["3", "2"], "seulement les chiffres")
	var goblin := load("res://data/cards/goblin.tres") as CardData
	node.show_card(CardInstance.new(goblin), P, false, goblin.attack)
	check_eq(node._skulls.get_child_count(), 0, "gratuit : aucune")
	node.queue_free()


func test_two_paths_show_the_events() -> void:
	var table := open_table()
	force_end(table, true)
	check(table._paths.visible and table._paths.active, "les deux chemins s'ouvrent")
	check(table._paths.find_children("*", "Label3D", true, false).is_empty(), "aucun texte")
	var wanted: int = table.run.event_choices[1]
	table._paths.hover(0)
	table._paths.hover(1)
	check(table._paths._spots[1].light_energy > table._paths._spots[0].light_energy, "seul le chemin survolé s'éclaire")
	check(table._camera.transform.is_equal_approx(table._camera_home), "la caméra reste sur la table")
	table._paths.pick(1)
	check(not table._paths.visible, "le décor disparaît")
	check(table._camera.transform.is_equal_approx(table._camera_home), "la caméra revient à la table")
	var stages: Dictionary = {
		ZoneRun.EventType.SHOP: ZoneRun.Stage.SHOP, ZoneRun.EventType.CHEST: ZoneRun.Stage.CHEST,
		ZoneRun.EventType.ALTAR: ZoneRun.Stage.ALTAR, ZoneRun.EventType.UPGRADE: ZoneRun.Stage.UPGRADE,
	}
	check_eq(table.run.stage, stages[wanted], "chemin de droite : le 2e événement")
	for event_type: int in stages:
		var prop: Node3D = table._event_prop(event_type)
		check(prop.find_children("*", "MeshInstance3D", true, false).size() > 2, "chaque événement a son objet")
		prop.free()
	table.queue_free()


func test_pile_display_shows_deck_and_discard() -> void:
	var table := open_table()
	var display: PileDisplay = table._pile_display
	check(not display.visible, "fermé au départ")
	table.open_pile("deck")
	check(display.visible, "clic sur le deck : les cartes sont étalées")
	check(display.title_text().contains("%d cartes" % table.combat.player_cards.draw_pile.size()), "nombre de cartes à piocher")
	var distinct: Dictionary = {}
	for card: CardInstance in table.combat.player_cards.draw_pile:
		distinct[card.data] = true
	check_eq(display.card_count(), distinct.size(), "une carte 3D par carte différente")
	check_nodes_match(table, "pendant l'affichage du deck")
	table.open_pile("discard")
	check(display.title_text().begins_with("Ta défausse — 0 carte"), "défausse vide au début")
	check(display.is_empty_shown(), "« Aucune carte. »")
	check_eq(display.card_count(), 0, "aucune carte posée")
	display.close()
	check(not display.visible, "fermé")
	force_end(table, true)
	table.open_pile("deck")
	check(display.title_text().begins_with("Ton deck — %d cartes" % table.run.deck.size()), "hors combat : tout le deck")
	display.close()
	table.queue_free()


func choice_node(table: Node, card_id: StringName) -> Card3D:
	for node: Card3D in table._choice_nodes:
		if table.run.deck[node.get_meta("deck_index")].id == card_id:
			return node
	return null


func test_altar_by_clicking_cards_on_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 0)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.ALTAR]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.ALTAR)
	check_eq(table._choice_nodes.size(), 6, "6 cartes différentes posées sur la table")
	var goblin: Card3D = choice_node(table, &"goblin")
	var knight: Card3D = choice_node(table, &"pan_knight")
	table._on_choice_clicked(goblin)
	check_eq(table._altar_choice.sacrifice_index, -1, "un Gobelin (sans sigil) ne peut pas être sacrifié")
	check(goblin._body_material.albedo_color != goblin._base_color, "il est assombri")
	table._on_choice_clicked(knight)
	check_eq(table._altar_choice.sacrifice_index, knight.get_meta("deck_index"), "1er clic : le sacrifice")
	check(table._altar_left != null, "il se pose sur l'autel")
	table._on_choice_clicked(goblin)
	check_eq(table._altar_choice.receiver_index, goblin.get_meta("deck_index"), "2e clic : celle qui reçoit")
	table._altar_right.clicked.emit(table._altar_right)
	check(table._altar_right == null and table._altar_choice.receiver_index == -1, "cliquer une carte de l'autel la retire")
	check(not table._graft_button.enabled, "plus de greffe possible")
	table._on_choice_clicked(goblin)
	table._graft_button.press()
	var grafted: int = 0
	for card: CardData in table.run.deck:
		if card.id == &"goblin" and card.has_sigil(&"human_shield"):
			grafted += 1
	check_eq(grafted, 1, "greffe faite")
	check_eq(table._choice_nodes.size(), 7, "les cartes sont reposées : le Gobelin greffé est une carte à part")
	table._leave_button.press()
	check(table._choice_nodes.is_empty(), "les cartes sont rangées en partant")
	table.queue_free()


func test_altar_sigil_plates_and_right_click() -> void:
	var table := open_table()
	var twin := (load("res://data/cards/pan_knight.tres") as CardData).duplicate() as CardData
	var sigils: Array[SigilData] = twin.sigils.duplicate()
	sigils.append((load("res://data/cards/trainee_healer.tres") as CardData).sigils[0])
	twin.sigils = sigils
	table.run.deck.append(twin)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.ALTAR]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.ALTAR)
	table._altar_choice.click_card(table.run.deck.find(twin))
	check_eq(table._sigil_buttons.size(), 2, "deux sigils : deux plaques à côté de l'autel")
	check(table._altar_choice.sigil == null, "rien n'est choisi d'office")
	table._sigil_buttons[1].press()
	check(table._altar_choice.sigil == sigils[1], "la plaque choisit le sigil")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	table._unhandled_input(click)
	check(table._altar_left == null and table._sigil_buttons.is_empty(), "clic droit : l'autel est vidé")
	table.queue_free()


func test_no_text_during_a_normal_turn() -> void:
	var table := open_table()
	table._refresh_hud()
	check_eq(table._subtitle_label.text, "", "rien d'écrit avant de piocher")
	table._on_draw_pressed()
	check_eq(table._subtitle_label.text, "", "ni après")
	table.input.message = "Impossible de poser cette carte ici."
	table._refresh_hud()
	check_eq(table._subtitle_label.text, table.input.message, "seulement quand une action est refusée")
	table.queue_free()


func test_bench_by_clicking_cards_on_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 0)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.UPGRADE)
	var mage: Card3D = choice_node(table, &"little_mage")
	table._on_choice_clicked(mage)
	check_eq(table._upgrade_choice.card_index, mage.get_meta("deck_index"), "clic : carte choisie")
	check(table._bench_card != null, "elle se pose sur l'établi")
	table._bench_card.clicked.emit(table._bench_card)
	check(table._bench_card == null, "la cliquer sur l'établi la retire")
	table._on_choice_clicked(mage)
	table._on_upgrade_requested(ZoneRun.UpgradeStat.HEALTH)
	check_eq(table.run.deck[mage.get_meta("deck_index")].health_bonus, 1, "+1 PV")
	table._leave_button.press()
	check(table._choice_nodes.is_empty(), "les cartes sont rangées en partant")
	table.queue_free()


func test_candies_pile_up_for_each_side() -> void:
	var table := open_table()
	var points: Array[int] = [0, 3]
	table._show_balance(3, points)
	check_eq(table._candies.count(1), 3, "3 bonbons sur le plateau du joueur")
	check_eq(table._candies.count(0), 0, "aucun côté ennemi")
	points = [5, 3]
	table._show_balance(-2, points)
	check_eq(table._candies.count(1), 3, "les bonbons du joueur restent quand l'ennemi marque")
	check_eq(table._candies.count(0), 5, "5 bonbons côté ennemi")
	points = [30, 3]
	table._show_balance(-27, points)
	check_eq(table._candies.count(0), 30, "un bonbon par point, même quand le plateau déborde")
	check(table._camera.transform.is_equal_approx(table._camera_home), "en mode instantané, pas de zoom")
	table._new_combat()
	check_eq(table._candies.count(0) + table._candies.count(1), 0, "nouveau combat : plus de bonbons")
	table.queue_free()


func test_checkpoint_keeps_player_candies_when_enemy_scores() -> void:
	var table := open_table()
	table._on_draw_pressed()
	var balance: Balance = table.combat.board.balance
	balance.add_player_damage(4)
	table._balance_checkpoint()
	table._run_queue()
	balance.add_enemy_damage(3)
	table._balance_checkpoint()
	table._run_queue()
	check_eq(table._candies.count(1), 4, "4 bonbons du joueur")
	check_eq(table._candies.count(0), 3, "3 bonbons de l'ennemi")
	check_eq(table._shown_balance, 1, "la balance montre l'écart (+1)")
	table.queue_free()


func test_attack_boosted_by_neighbour_shows_green() -> void:
	var table := open_table()
	var board: Board = table.combat.board
	var goblin := CardInstance.new(load("res://data/cards/goblin.tres") as CardData)
	var leader := CardInstance.new(load("res://data/cards/playground_boss.tres") as CardData)
	board.place_card(P, 2, goblin)
	table._sync()
	var node: Card3D = table._nodes[goblin]
	check_eq(node._attack_label.modulate, Card3D.TEXT_DARK, "attaque normale : couleur normale")
	board.place_card(P, 3, leader)
	table._sync()
	check_eq(node._attack_label.text, str(goblin.attack + 1), "le Chef de bande ajoute 1")
	check_eq(node._attack_label.modulate, Card3D.TEXT_UPGRADED, "attaque boostée : en vert")
	board.remove_card(P, 3)
	table._sync()
	check_eq(node._attack_label.modulate, Card3D.TEXT_DARK, "le voisin parti : couleur normale")
	table.queue_free()


func test_shop_on_the_table() -> void:
	var table := open_table()
	var no_cards: Array[CardData] = []
	table._new_run(table.ZONE_1, no_cards, 30)
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.SHOP)
	check(table._counter.visible and table._bin.visible, "comptoir et poubelle sur la table")
	var offer: int = table.run.shop_offer.size()
	check_eq(table._shop_cards.size(), offer + 1, "les cartes à vendre + l'Ordure dorée")
	check_eq(table._price_tags.size(), offer + 1, "une étiquette de prix par carte")
	# Achat : clic sur la première carte du comptoir.
	var node: Card3D = table._shop_cards[0]
	var wanted: CardData = node.card.data
	table._on_shop_card_clicked(node)
	check(table.run.deck.has(wanted), "carte achetée")
	check_eq(table._shop_cards.size(), offer, "elle quitte le comptoir")
	# Poubelle : le deck est déjà étalé, on choisit une carte puis on clique la poubelle.
	check(table._choice_nodes.size() > 0, "le deck est posé sur la table")
	var before_bin: int = table.run.deck.size()
	table._on_bin_clicked()
	check_eq(table.run.deck.size(), before_bin, "poubelle sans carte choisie : rien n'est jeté")
	var goblin: Card3D = null
	for choice: Card3D in table._choice_nodes:
		if choice.card.data.id == &"goblin":
			goblin = choice
	var size_before: int = table.run.deck.size()
	table._on_choice_clicked(goblin)
	check(table._bin_label.text.begins_with("Jeter Gobelin"), "la poubelle propose de jeter la carte choisie")
	table._on_bin_clicked()
	check_eq(table.run.deck.size(), size_before - 1, "carte jetée")
	check(table._bin_label.text.contains("déjà utilisée"), "une fois par visite")
	table._leave_button.press()
	check_eq(table._choice_nodes.size(), 0, "le deck est rangé en partant")
	check(not table._counter.visible, "le comptoir disparaît")
	check_eq(table._shop_cards.size(), 0, "plus de carte sur le comptoir")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "combat suivant")
	table.queue_free()


func detail_texts(node: Card3D) -> Array[String]:
	var texts: Array[String] = []
	for label: Node in node._details.get_children():
		texts.append((label as Label3D).text)
	return texts


func test_hovered_card_rises_from_the_table() -> void:
	var table := open_table()
	var board: Board = table.combat.board
	var goblin := CardInstance.new(load("res://data/cards/goblin.tres") as CardData)
	var leader := CardInstance.new(load("res://data/cards/playground_boss.tres") as CardData)
	board.place_card(P, 1, goblin)
	board.place_card(P, 2, leader)
	table._sync()
	var node: Card3D = table._nodes[leader]
	var other: Card3D = table._nodes[goblin]
	var on_table: Vector3 = node._visual.global_position
	table._on_card_hovered(node, true)
	check(node.is_raised(), "survol : la carte se soulève")
	check(node._visual.global_position.y > on_table.y + 1.0, "bien au-dessus de la table")
	check(node.global_position.is_equal_approx(on_table), "sa zone sensible reste sur la table")
	check(detail_texts(node).has(leader.data.sigils[0].description), "l'explication du sigil est écrite dessus")
	table._on_card_hovered(other, true)
	table._on_card_hovered(node, false)
	check(other.is_raised() and not node.is_raised(), "une seule carte soulevée à la fois")
	check_eq(node._visual.global_position, on_table, "l'autre s'est reposée")
	check(node._sigils.visible and detail_texts(node).is_empty(), "avec son texte normal")
	table._busy = true
	table._update_raised_card()
	check(not other.is_raised(), "pendant une animation, tout reste sur la table")
	table._busy = false
	table._update_raised_card()
	check(other.is_raised(), "puis elle se soulève à nouveau")
	table.input.mode = PlayInput.Mode.CHOOSE_SACRIFICES
	table._update_raised_card()
	check(not other.is_raised(), "pendant le choix d'un couloir, rien ne cache la table")
	table.input.mode = PlayInput.Mode.NONE
	table._update_raised_card()
	table._on_card_hovered(other, false)
	check(not other.is_raised(), "la souris part : la carte se repose")
	table.queue_free()


func test_raised_card_text_always_fits() -> void:
	var table := open_table()
	var card := CardData.new()
	card.display_name = "Trois sigils"
	card.sacrifice_cost = 2
	card.attack_bonus = 1
	for id: String in ["uncontrollable", "whirlwind", "lullaby"]:
		card.sigils.append(load("res://data/sigils/%s.tres" % id) as SigilData)
	var node := Card3D.new()
	node.instant = true
	table.add_child(node)
	node.show_card(CardInstance.new(card), P, false, 1)
	node.raise(table._camera)
	var last := node._details.get_child(-1) as Label3D
	check(last.position.z < Card3D.LENGTH / 2.0 + node._slip_height, "trois sigils tiennent sur la languette")
	table.queue_free()


func test_card_creation_after_a_hard_defeat() -> void:
	var table := open_table()
	var hard_zone := (table.ZONE_1 as ZoneData).duplicate() as ZoneData
	hard_zone.defeat_resets_zone = true
	var no_cards: Array[CardData] = []
	table._new_run(hard_zone, no_cards, 10)
	force_end(table, false)
	var panel: CreationChoice = table._creation_choice
	check(table._dialogue.visible, "première défaite : l'hermine explique")
	check(not panel.is_open, "la création attend la fin du dialogue")
	var speakers: Array[String] = []
	while table._dialogue.visible:
		speakers.append(table._dialogue._speaker_label.text)
		table._dialogue.advance()
	check(speakers.has("Hermine"), "c'est l'hermine qui parle")
	check(panel.is_open and table._forge.visible, "la création de carte s'ouvre après la défaite")
	check_eq(table._choice_nodes.size(), 3, "trois cartes proposées, pas tout le deck")
	var goblin: int = -1
	var knight: int = -1
	for i: int in table.run.deck.size():
		if table.run.deck[i].id == &"goblin" and goblin == -1:
			goblin = i
		if table.run.deck[i].id == &"pan_knight" and knight == -1:
			knight = i
	table.run.creation_offers = [[goblin], [knight], [knight]] as Array[Array]
	panel.click_card(knight)
	check_eq(panel.current_role(), CreationChoice.Role.ATTACK, "une carte non proposée est refusée")
	panel.click_card(goblin)
	panel.click_card(knight)
	check(not panel.can_create(), "il manque la carte des sigils")
	panel.click_card(knight)
	check(table._choice_nodes.is_empty(), "les 3 choix sont faits : plus de carte proposée")
	panel.undo()
	check_eq(panel.current_role(), CreationChoice.Role.SIGILS, "clic droit : on refait le dernier choix")
	panel.click_card(knight)
	check(not panel.can_create(), "pas encore de nom")
	check(table._create_button.visible and not table._create_button.enabled, "« Créer » éteint sans nom")
	for letter: String in ["G", "o", "b", "e", "l", "i", "e", "r", "r"]:
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.pressed = true
		table._input(key)
	var backspace := InputEventKey.new()
	backspace.keycode = KEY_BACKSPACE
	backspace.pressed = true
	table._input(backspace)
	check_eq(panel.card_name, "Gobelier", "le nom se tape au clavier, avec effacement")
	check(panel.can_create(), "prête")
	check_eq(table._forge_result._name_label.text, "Gobelier_", "l'aperçu porte le nom")
	var size_before: int = table.run.deck.size()
	table._create_button.press()
	check_eq(table.run.deck.size(), size_before + 1, "la carte rejoint le deck")
	var created: CardData = table.run.deck[table.run.deck.size() - 1]
	check_eq(created.display_name, "Gobelier", "nommée")
	check_eq(created.attack, 1, "ATK du Gobelin")
	check_eq(created.health, 3, "PV du Chevalier")
	check(not panel.is_open and not table._forge.visible, "la scène se ferme")
	check_eq(table.run.encounter_index, 0, "retour au premier combat")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat commence")
	table.queue_free()


func test_ermine_explains_only_the_first_defeat() -> void:
	var table := open_table()
	var hard_zone := (table.ZONE_1 as ZoneData).duplicate() as ZoneData
	hard_zone.defeat_resets_zone = true
	var no_cards: Array[CardData] = []
	table._new_run(hard_zone, no_cards, 0)
	force_end(table, false)
	while table._dialogue.visible:
		table._dialogue.advance()
	var panel: CreationChoice = table._creation_choice
	for i: int in 3:
		panel.click_card(table.run.creation_offers[i][0])
	panel.set_card_name("Une")
	table._create_button.press()
	force_end(table, false)
	check(not table._dialogue.visible, "deuxième défaite : pas de nouvelle explication")
	check(panel.is_open, "la création s'ouvre directement")
	check(table.run.stage != ZoneRun.Stage.ZONE_DONE, "pas de fin de zone par erreur")
	table.queue_free()


## Défaite dans une zone dure, dialogue passé, carte créée avec la 1re carte du deck.
func lose_and_create_on_table(table: Node3D) -> void:
	force_end(table, false)
	while table._dialogue.visible:
		table._dialogue.advance()
	var panel: CreationChoice = table._creation_choice
	for i: int in 3:
		panel.click_card(table.run.creation_offers[i][0])
	panel.set_card_name("Truc")
	table._create_button.press()


func test_shortcut_on_the_table() -> void:
	var table := open_table()
	var hard_zone := (table.ZONE_1 as ZoneData).duplicate() as ZoneData
	hard_zone.defeat_resets_zone = true
	var no_cards: Array[CardData] = []
	table._new_run(hard_zone, no_cards, 0)
	lose_and_create_on_table(table)
	lose_and_create_on_table(table)
	check(not table._dialogue.visible and not table._shortcut_panel.visible, "2e défaite : pas de raccourci")
	lose_and_create_on_table(table)
	check(table._dialogue.visible, "3e défaite : l'hermine parle du raccourci")
	while table._dialogue.visible:
		table._dialogue.advance()
	check(table._shortcut_panel.visible, "puis le choix oui / non")
	table._on_shortcut_chosen(true)
	check(not table._shortcut_panel.visible, "le choix disparaît")
	check_eq(table.run.stage, ZoneRun.Stage.CHEST, "un coffre")
	check(table._chest.visible, "le coffre est sur la table")
	table._on_chest_card_clicked(table._chest_cards[0])
	check(table._altar_choice.is_open and table._altar.visible, "puis l'autel")
	table._leave_button.press()
	check(table.run.is_boss_fight(), "puis le mini-boss")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat commence")
	table.queue_free()


func test_refusing_the_shortcut_restarts_the_zone() -> void:
	var table := open_table()
	var hard_zone := (table.ZONE_1 as ZoneData).duplicate() as ZoneData
	hard_zone.defeat_resets_zone = true
	var no_cards: Array[CardData] = []
	table._new_run(hard_zone, no_cards, 0)
	for i: int in 3:
		lose_and_create_on_table(table)
	while table._dialogue.visible:
		table._dialogue.advance()
	table._on_shortcut_chosen(false)
	check_eq(table.run.encounter_index, 0, "refusé : premier combat de la zone")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le combat commence")
	table.queue_free()


## Un fichier par processus : on peut lancer plusieurs parts des tests en même temps.
static var TEST_SAVE: String = "user://test_table_save_%d.json" % OS.get_process_id()


## Table qui sauvegarde dans un fichier de test.
func open_saving_table() -> Node3D:
	var table := open_table()
	table.save_path = TEST_SAVE
	table.autosave = true
	return table


func test_table_saves_and_resumes_in_the_shop() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_saving_table()
	table._new_run(table.ZONE_1, [] as Array[CardData], 20)
	force_end(table, true)
	check(SaveGame.exists(TEST_SAVE), "sauvegarde après la victoire")
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.SHOP)
	var bought: CardData = table._shop_cards[0].card.data
	table._on_shop_card_clicked(table._shop_cards[0])
	var money: int = table.run.money
	var offer: int = table.run.shop_offer.size()
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game(), "la partie est reprise")
	check_eq(again.run.stage, ZoneRun.Stage.SHOP, "dans la boutique")
	check(again._shop.is_open and again._counter.visible, "le comptoir est sur la table")
	check_eq(again.run.money, money, "même argent")
	check(again.run.deck.has(bought), "la carte achetée est dans le deck")
	check_eq(again._shop_cards.size(), offer + 1, "les cartes restantes et l'Ordure dorée")
	again._leave_button.press()
	check_eq(again.combat.phase, Combat.Phase.DRAW, "on part vers le combat suivant")
	check_eq(again.run.encounter_index, 1, "le 2e combat")
	again.queue_free()
	SaveGame.erase(TEST_SAVE)


func test_resume_in_combat_restarts_the_combat() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_saving_table()
	force_end(table, true)
	table._demo_skip_event()
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game(), "reprise")
	check_eq(again.run.encounter_index, 1, "au 2e combat")
	check_eq(again.combat.turn, 1, "le combat recommence au tour 1")
	check_eq(again.combat.phase, Combat.Phase.DRAW, "phase de pioche")
	again.queue_free()
	SaveGame.erase(TEST_SAVE)


func test_tests_never_touch_the_real_save() -> void:
	var table := open_table()
	check(not table.autosave, "la table des tests ne sauvegarde pas")
	table.queue_free()


func test_title_menu_continue_and_new_game() -> void:
	SaveGame.erase(TEST_SAVE)
	var tree := Engine.get_main_loop() as SceneTree
	var menu := TitleMenu.new()
	menu.save_path = TEST_SAVE
	tree.root.add_child(menu)
	check(not menu._continue_button.visible, "pas de sauvegarde : pas de « Continuer »")
	menu.free()
	# Une partie sauvegardée au 2e combat.
	var table := open_saving_table()
	force_end(table, true)
	table._demo_skip_event()
	table.queue_free()
	menu = TitleMenu.new()
	menu.save_path = TEST_SAVE
	tree.root.add_child(menu)
	check(menu._continue_button.visible, "sauvegarde : « Continuer » apparaît")
	menu._on_new_game_pressed()
	check(menu._confirm.visible, "« Nouvelle partie » demande confirmation")
	check(SaveGame.exists(TEST_SAVE), "rien n'est effacé avant la confirmation")
	menu._confirm.hide()
	menu.free()
	SaveGame.erase(TEST_SAVE)


func test_entering_zone_2_keeps_deck_and_money() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_saving_table()
	table._new_run(table.ZONE_1, [] as Array[CardData], 9)
	while not table.run.is_boss_fight():
		force_end(table, true)
		table._demo_skip_event()
	force_end(table, true)
	var cards: Array[CardData] = table.run.deck.duplicate()
	var money: int = table.run.money
	while table._dialogue.visible:
		table._dialogue.advance()
	check_eq(table.run.zone.resource_path, "res://data/zones/zone_2.tres", "on est dans la zone 2")
	check_eq(table.run.deck, cards, "même deck, hermine comprise")
	check_eq(table.run.money, money, "même argent")
	check_eq(table.combat.phase, Combat.Phase.DRAW, "le premier combat commence")
	check_nodes_match(table, "zone 2")
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game(), "la partie est reprise")
	check_eq(again.run.zone.resource_path, "res://data/zones/zone_2.tres", "toujours en zone 2")
	check_eq(again.run.deck.size(), cards.size(), "avec le même deck")
	again.queue_free()
	SaveGame.erase(TEST_SAVE)


# --- Objets, bourse, flèche, dessin (3e partie) ----------------------------------

const SCISSORS: ItemData = preload("res://data/items/scissors.tres")
const TRASH_BAG: ItemData = preload("res://data/items/trash_bag.tres")
const BIG_CANDY: ItemData = preload("res://data/items/big_candy.tres")


func put(table: Node3D, side: int, lane: int, id: String) -> CardInstance:
	var card := CardInstance.new(load("res://data/cards/%s.tres" % id) as CardData)
	table.combat.board.remove_card(side, lane)
	table.combat.board.place_card(side, lane, card)
	return card


func test_items_are_used_with_one_click() -> void:
	var table := open_table()
	table.run.items.assign([SCISSORS, TRASH_BAG, BIG_CANDY])
	table._refresh_hud()
	check_eq(table._item_models.size(), 3, "3 objets sur la table")
	var hand: int = table.combat.player_cards.hand.size()
	table._on_item_clicked(table._item_models[1])
	check_eq(table.combat.player_cards.hand.size(), hand + 2, "sac poubelle : 2 Ordures en main")
	table._on_item_clicked(table._item_models[1])
	check_eq(table._shown_balance, 2, "gros bonbon : la balance montre +2")
	var enemy: CardInstance = put(table, E, 0, "pan_knight")
	table._run_queue()
	table._on_item_clicked(table._item_models[0])
	check(table._aimed_item != null and table.combat.board.get_card(E, 0) == enemy, "ciseaux : on choisit d'abord une cible")
	table._on_card_clicked(table._nodes[enemy])
	check(table.combat.board.get_card(E, 0) == null, "ciseaux : la carte ennemie est détruite")
	check(table._item_models.is_empty() and table.run.items.is_empty(), "plus d'objet sur la table")
	check_nodes_match(table, "après les objets")
	table.queue_free()


func test_scissors_can_be_cancelled() -> void:
	var table := open_table()
	table.run.items.assign([SCISSORS])
	put(table, E, 0, "goblin")
	table._run_queue()
	table._on_item_clicked(table._item_models[0])
	table._on_item_clicked(table._item_models[0])
	check(table._aimed_item == null, "un deuxième clic annule")
	check_eq(table.run.items.size(), 1, "l'objet n'est pas dépensé")
	table.queue_free()


func test_item_from_the_shop_and_the_chest() -> void:
	var table := open_table()
	table.run.money = 10
	force_end(table, true)
	var shop: Array[int] = [ZoneRun.EventType.SHOP]
	table.run.event_choices = shop
	table._on_event_chosen(ZoneRun.EventType.SHOP)
	check(table._offered_item != null, "un objet sur le comptoir")
	var price: int = table._offered_item.item.price
	var before: int = table.run.money
	table._on_shop_item_clicked(table._offered_item)
	check_eq(table.run.money, before - price, "l'objet est payé")
	check_eq(table._item_models.size(), 1, "il est posé sur la table")
	table._on_shop_left()
	force_end(table, true)
	var chest: Array[int] = [ZoneRun.EventType.CHEST]
	table.run.event_choices = chest
	table.run.choose_event(ZoneRun.EventType.CHEST)
	table.run.item_offer = SCISSORS
	table._close_paths()
	table._open_chest_scene()
	var deck: int = table.run.deck.size()
	table._on_chest_item_clicked(table._offered_item)
	check_eq(table._item_models.size(), 2, "l'objet du coffre rejoint les autres")
	check_eq(table.run.deck.size(), deck, "à la place d'une carte")
	check(table._chest_cards.is_empty() and not table._chest.visible, "le coffre est rangé")
	table.queue_free()


func test_neighbor_bonus_is_shown_at_once() -> void:
	var table := open_table()
	var goblin: CardInstance = put(table, E, 1, "goblin")
	table._run_queue()
	var node: Card3D = table._nodes[goblin]
	var before: String = node._attack_label.text
	put(table, E, 2, "playground_boss")
	# On joue seulement la file, sans l'alignement final : c'est elle qui doit le montrer.
	while not table._queue.is_empty():
		(table._queue.pop_front() as Callable).call()
	check(node._attack_label.text != before, "le bonus du Chef de bande se voit dès qu'il est posé")
	check_eq(node._attack_label.text, str(table.combat.board.attack_of(E, 1)), "avec la bonne valeur")
	table.queue_free()


func test_raised_card_has_no_shadow() -> void:
	var table := open_table()
	var card: CardInstance = put(table, P, 0, "goblin")
	table._run_queue()
	var node: Card3D = table._nodes[card]
	node.raise(table._camera)
	check_eq(node._body.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "pas d'ombre en l'air")
	node.lower()
	check_eq(node._body.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "l'ombre revient sur la table")
	table.queue_free()


func test_only_the_path_is_lit_between_fights() -> void:
	var table := open_table()
	check(table._player_slots[0].visible and table._arrow.visible, "couloirs et flèche en combat")
	var light: float = table._lamp.light_energy
	force_end(table, true)
	check(not table._player_slots[0].visible and not table._enemy_slots[0].visible, "les couloirs disparaissent")
	check(not table._arrow.visible, "la flèche aussi")
	check(table._lamp.light_energy < light * 0.3, "la pièce est sombre")
	table._demo_skip_event()
	check(table._player_slots[0].visible, "ils reviennent au combat suivant")
	check_eq(table._lamp.light_energy, light, "et la lumière aussi")
	table.queue_free()


func test_drawing_goes_on_the_created_card() -> void:
	var sheet := DrawingSheet.new()
	check(sheet.result() == null, "feuille vide : pas de dessin")
	sheet.color = Color.RED
	sheet.stroke(Vector2(50, 50), Vector2(100, 50))
	check(sheet.image.get_pixel(75, 50).is_equal_approx(Color.RED), "le trait est sur l'image")
	sheet.stroke(Vector2(-20, -20), Vector2(400, 300))  # hors de la feuille : rien ne casse
	var art: Texture2D = sheet.result()
	check(art != null and Drawing.to_text(art) != "", "le dessin peut être sauvegardé")
	sheet.clear()
	check(sheet.result() == null, "effacé")
	sheet.free()


func test_attack_jumps_towards_its_real_target() -> void:
	var table := open_table()
	check(is_zero_approx(table._reach(P, 1, 1).x), "en face : tout droit")
	check(table._reach(P, 1, 3).x > 0.5, "deux couloirs à droite : vers la droite")
	check(table._reach(P, 3, 2).x < -0.2, "vers la gauche")
	check(table._reach(P, 1, 1).z < 0.0 and table._reach(E, 1, 1).z > 0.0, "chacun vers l'autre camp")
	table.queue_free()


func test_ermine_speaks_when_sacrificed() -> void:
	var table := open_table()
	var ermine: CardInstance = put(table, P, 0, "ermine")
	table._run_queue()
	table.combat.board.remove_card(P, 0)
	table._run_queue()
	var said: bool = false
	for line: String in table.journal.lines:
		said = said or ermine.data.sacrifice_lines.any(func(l: String) -> bool: return line.contains(l))
	check(said, "sa phrase est dans le journal")
	table.queue_free()


func test_allies_speak_when_upgraded() -> void:
	var table := open_table()
	for id: String in ["ermine", "sergeant_bolt"]:
		var data := load("res://data/cards/%s.tres" % id) as CardData
		var before: int = table.journal.lines.size()
		table._card_says(data, data.upgrade_lines)
		check(table.journal.lines.size() == before + 1, "%s parle" % id)
	table.queue_free()


func test_scale_is_empty_after_the_zone() -> void:
	var table := open_table()
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	force_end(table, true)
	check_eq(table.run.stage, ZoneRun.Stage.ZONE_DONE, "zone finie")
	check(table._candies.count(0) + table._candies.count(1) == 0, "plus un bonbon sur la balance")
	table.queue_free()


func test_day_then_night_at_first_strange_card() -> void:
	var table := open_table()
	check_eq(table._room.day, 1.0, "zone 1 : il fait jour")
	check(table._room._sun.visible, "le soleil brille")
	table._darken_room()
	check_eq(table._room.day, 0.0, "première carte étrange : la nuit")
	table._new_combat()
	check_eq(table._room.day, 0.0, "elle reste au combat suivant")
	table._new_run()
	check_eq(table._room.day, 1.0, "nouvelle partie : il refait jour")
	table.queue_free()


func test_pause_menu() -> void:
	var table := open_table()
	var tree: SceneTree = table.get_tree()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	table._opening = false
	table._unhandled_input(escape)
	check(table._pause.is_open() and tree.paused, "Échap : le jeu est en pause")
	table._pause._input(escape)
	check(not table._pause.is_open() and not tree.paused, "Échap encore : on reprend")
	table._on_draw_pressed()
	table._on_card_clicked(table._nodes[table.combat.player_cards.hand[0]])
	if table.input.mode != PlayInput.Mode.NONE:
		table._unhandled_input(escape)
		check(not table._pause.is_open(), "une carte choisie : Échap l'annule d'abord")
	table.queue_free()


func test_full_screen_is_remembered() -> void:
	var before: String = Sounds.settings_path
	Sounds.settings_path = "user://test_settings_screen.cfg"
	check(not SettingsBox.full_screen(), "fenêtre par défaut")
	SettingsBox.set_full_screen(true)
	Sounds.set_volume(0.4)
	check(SettingsBox.full_screen(), "plein écran gardé, même si le volume change")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sounds.settings_path))
	Sounds.settings_path = before
	Sounds._apply_volume(Sounds.volume())


# --- 5e partie : musique, regard, serre --------------------------------------------

func press(key_code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key_code
	event.keycode = key_code
	event.pressed = true
	return event


func test_look_at_the_opponent_and_back() -> void:
	var table := open_table()
	table._opening = false
	table._on_draw_pressed()
	var home: Transform3D = table._camera_home
	check(table._look_button.visible, "le bouton pour lever les yeux est là")
	table._unhandled_input(press(KEY_W))
	check(table._looking and table._camera.transform != home, "Z : on lève les yeux")
	table._unhandled_input(press(KEY_ESCAPE))
	check(not table._looking and not table._pause.is_open(), "Échap : retour à la table, sans pause")
	check(table._camera.transform.is_equal_approx(home), "la caméra est revenue")
	table._look(true)
	table._on_end_turn_pressed()
	check(not table._looking, "on revient à la table quand il s'y passe quelque chose")
	table.queue_free()


func test_no_look_outside_a_fight() -> void:
	var table := open_table()
	table.combat.board.balance.add_player_damage(Balance.WIN_GAP)
	table.combat._check_end()
	table._run_queue()
	table._on_continue_pressed()
	table._unhandled_input(press(KEY_W))
	check(not table._looking, "pas d'adversaire à regarder entre deux combats")
	check(not table._look_button.visible, "pas de bouton non plus")
	table.queue_free()


func test_music_follows_the_cards_in_play() -> void:
	var table := open_table()
	table._opening = false
	check_eq(table._music._playing.size(), 0, "plateau du joueur vide : aucun instrument en plus")
	var card := CardInstance.new(load("res://data/cards/goblin.tres") as CardData)
	table.combat.board.place_card(P, 2, card)
	table._run_queue()
	var track: StringName = Music.instrument_of(card.data)
	check(table._music.wanted_volume(track) > 0.0, "la carte posée joue son instrument")
	table.combat.board.deal_damage(P, 2, 99)
	table._run_queue()
	check_eq(table._music.wanted_volume(track), 0.0, "elle s'en va : l'instrument s'arrête")
	table.queue_free()


func test_each_zone_and_the_bosses_have_their_own_music() -> void:
	var table := open_table()
	var music: Music = table._music
	var heard: Array[StringName] = []
	var zone: ZoneData = table.ZONE_1
	while zone != null:
		table._new_run(zone)
		heard.append(music.theme)
		check(Music.THEMES.has(music.theme), "%s a sa musique" % zone.display_name)
		check_eq(music.wanted_volume(music.theme), 1.0, "on l'entend")
		skip_dialogue(table)
		table.run.encounter_index = zone.encounters.size()
		table._new_combat()
		check_eq(music.theme, &"boss", "le boss a la sienne")
		check_eq(music.wanted_volume(heard[-1]), 0.0, "et celle de la zone s'efface")
		zone = zone.next_zone
	for theme: StringName in heard:
		check_eq(heard.count(theme), 1, "une musique par zone")
	table.queue_free()


func test_music_gets_darker() -> void:
	var table := open_table()
	table._opening = false
	check_eq(table._music.darkness, 0.0, "début : tout va bien")
	table._darken_room()
	check(table._music.darkness >= 0.5, "la nuit : plus sombre")
	var second: ZoneData = (table.ZONE_1 as ZoneData).next_zone
	table._new_run(second.next_zone)
	var third: float = table._music.darkness
	check(third > second.darkness, "la serre est plus sombre que le garage")
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	check(table._music.darkness > third, "le boss encore plus")
	table.queue_free()


func test_every_card_has_an_instrument() -> void:
	for file: String in ResourceLoader.list_directory("res://data/cards"):
		var card := load("res://data/cards/" + file) as CardData
		check(Music.INSTRUMENTS.has(card.instrument), "%s : instrument connu" % file)
	for track: StringName in Music.LONG_TRACKS + Music.INSTRUMENTS:
		check(ResourceLoader.exists(Music.PATH % [track, "res"]), "la piste %s existe" % track)
	var made := CardData.new()
	made.display_name = "Ma carte"
	check(Music.INSTRUMENTS.has(Music.instrument_of(made)), "une carte créée a un instrument")


func test_music_volume_is_remembered() -> void:
	var before: String = Sounds.settings_path
	Sounds.settings_path = "user://test_settings_music.cfg"
	check_eq(Music.volume(), Music.DEFAULT_VOLUME, "volume par défaut")
	Music.set_volume(0.2)
	Sounds.set_volume(0.9)
	check(is_equal_approx(Music.volume(), 0.2), "gardé à part du volume des sons")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sounds.settings_path))
	Sounds.settings_path = before
	Sounds._apply_volume(Sounds.volume())
	Music._apply_volume(Music.volume())


func test_greenhouse_shows_its_fertile_soil() -> void:
	var table := open_table()
	table._opening = false
	check(not (table._soils[P][0] as Node3D).visible, "pas de terre au stand")
	var third: ZoneData = (table.ZONE_1 as ZoneData).next_zone.next_zone
	table._new_run(third)
	check_eq(table._room._place, &"greenhouse", "on est dans la serre")
	check(table._candies.teeth, "la balance reçoit des dents")
	for side: int in [P, E]:
		var shown: int = 0
		for lane: int in Board.LANE_COUNT:
			var soil: Node3D = table._soils[side][lane]
			check_eq(soil.visible, table.combat.is_fertile(side, lane), "la terre se voit là où elle agit")
			shown += int(soil.visible)
		check_eq(shown, 2, "2 cases par camp")
	table.run.encounter_index = third.encounters.size()
	table._new_combat()
	for lane: int in Board.LANE_COUNT:
		check((table._soils[P][lane] as Node3D).visible and (table._soils[E][lane] as Node3D).visible, "plante géante : tout est fertile")
	table.queue_free()


func test_every_opponent_has_a_figure() -> void:
	var table := open_table()
	var zone: ZoneData = table.ZONE_1
	while zone != null:
		for plan: EnemyPlan in zone.encounters + [zone.boss, zone.traitor_plan, zone.projection_plan]:
			if plan == null:
				continue
			table._figure.arrive(plan.look)
			check(table._figure.visible, "%s a un visage" % plan.opponent_name)
		zone = zone.next_zone
	table.queue_free()


# --- 6e partie ------------------------------------------------------------------

func test_hidden_card_shows_itself_at_the_right_time() -> void:
	var table := open_table()
	table._on_draw_pressed()
	var board: Board = table.combat.board
	for lane: int in Board.LANE_COUNT:
		board.remove_card(E, lane)
	var thief := CardInstance.new(load("res://data/cards/thief.tres") as CardData)
	board.place_card(P, 0, thief)
	table._run_queue()
	var node: Card3D = table._nodes[thief]
	check(node.is_hiding(), "posée : elle est sous son carton")
	table._on_end_turn_pressed()
	check(not thief.hidden, "au tour suivant, la règle la montre")
	check(not node.is_hiding(), "et le carton est parti")
	table.queue_free()


func test_crybaby_goblin_lands_in_hand() -> void:
	var table := open_table()
	table._on_draw_pressed()
	var board: Board = table.combat.board
	for lane: int in Board.LANE_COUNT:
		board.remove_card(E, lane)
	board.place_card(P, 0, CardInstance.new(load("res://data/cards/chatty_mushroom.tres") as CardData))
	board.place_card(E, 0, CardInstance.new(load("res://data/cards/goblin.tres") as CardData))
	table._run_queue()
	var before: int = table.combat.player_cards.hand.size()
	table._on_end_turn_pressed()
	check_eq(table.combat.player_cards.hand.size(), before + 1, "un Gobelin arrive dans la main")
	check_nodes_match(table, "après les pleurs")
	table.queue_free()


func test_every_zone_has_a_living_room() -> void:
	var table := open_table()
	var zone: ZoneData = table.ZONE_1
	while zone != null:
		table._new_run(zone)
		check(table._room.life != null and table._room.life.visitor_count() > 0, "%s : il s'y passe des choses" % zone.display_name)
		table._room.life.call_everyone()
		table._room.life._process(0.5)
		check_eq(table._lamps.count(), zone.encounters.size(), "%s : une lumière par combat" % zone.display_name)
		zone = zone.next_zone
	table.queue_free()


# --- Zone 4 -----------------------------------------------------------------------

func open_cold_room() -> Node3D:
	var table := open_table()
	table._opening = false
	table._new_run((table.ZONE_1 as ZoneData).next_zone.next_zone.next_zone)
	return table


func test_cold_room_shows_the_frost() -> void:
	var table := open_cold_room()
	check_eq(table._room._place, &"cold_room", "on est dans la chambre froide")
	check(table._candies.teeth, "la monnaie : toujours des dents")
	for turn: int in 2:
		check(table.combat.phase != Combat.Phase.ENDED, "le combat continue (tour %d)" % turn)
		var shown: int = 0
		for side: int in [P, E]:
			for lane: int in Board.LANE_COUNT:
				var frost: Node3D = table._frosts[side][lane]
				check_eq(frost.visible, table.combat.is_frosted(side, lane), "le givre se voit là où il va prendre")
				shown += int(frost.visible)
		check_eq(shown, 1, "une case par tour")
		table._on_draw_pressed()
		table._on_end_turn_pressed()
	table._new_run(table.ZONE_1)
	for side: int in [P, E]:
		for frost: Node3D in table._frosts[side]:
			check(not frost.visible, "plus de givre ailleurs")
	table.queue_free()


func test_egg_hatches_on_the_table() -> void:
	var table := open_cold_room()
	var board: Board = table.combat.board
	for lane: int in Board.LANE_COUNT:
		board.remove_card(E, lane)
	table._on_draw_pressed()
	board.place_card(P, 3, CardInstance.new(load("res://data/cards/egg.tres") as CardData))
	table._run_queue()
	for lane: int in Board.LANE_COUNT:
		board.remove_card(E, lane)
	board.get_card(P, 3).max_health = 99
	board.get_card(P, 3).health = 99
	table._on_end_turn_pressed()
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	check_eq(board.get_card(P, 3).data.id, &"chick", "le Poussin est là")
	check_nodes_match(table, "après l'éclosion")
	table.queue_free()


# --- Zone 5 -----------------------------------------------------------------------

func open_attic(with_gnome: bool = false) -> Node3D:
	var table := open_table()
	table._opening = false
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	if with_gnome:
		cards.append(load("res://data/cards/garden_gnome.tres") as CardData)
	table._new_run(load("res://data/zones/zone_5.tres") as ZoneData, cards, 9)
	return table


func test_attic_shows_the_echo() -> void:
	var table := open_attic()
	check_eq(table._room._place, &"attic", "on est dans le grenier")
	check(table._candies.fingers and not table._candies.teeth, "la monnaie : des doigts")
	for turn: int in 2:
		var shown: int = 0
		for lane: int in Board.LANE_COUNT:
			check_eq(table._echoes[lane].visible, table.combat.is_echoing(lane), "les ondes sont sur le bon couloir")
			shown += int(table._echoes[lane].visible)
		check_eq(shown, 1, "un couloir par tour")
		check_eq(table._help(), "", "rien d'écrit : on le découvre")
		table._on_draw_pressed()
		table._on_end_turn_pressed()
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	check_eq(table._echoes.filter(func(echo: Node3D) -> bool: return echo.visible).size(), 2, "le miroir : deux couloirs")
	table._new_run(table.ZONE_1)
	for echo: Node3D in table._echoes:
		check(not echo.visible, "pas d'écho ailleurs")
	table.queue_free()


func test_gnome_betrayal_is_played_from_start_to_end() -> void:
	for won: bool in [true, false]:
		var table := open_attic(true)
		check_eq(table.run.stage, ZoneRun.Stage.BETRAYAL, "en entrant, la Naine parle")
		check(table._dialogue.visible and not table._figure.visible, "personne en face pour l'instant")
		check(not table._bell.visible, "pas de combat pendant la scène")
		while table._dialogue.visible:
			table._dialogue.advance()
		check(table.run.on_betrayal and table.combat.phase == Combat.Phase.DRAW, "puis elle se bat")
		check_eq(table._figure.look, &"gnome", "elle est assise en face")
		check_eq(table._encounter_title(), "La Naine de jardin", "ce n'est pas un combat de la zone")
		force_end(table, won)
		check_eq(table.run.stage, ZoneRun.Stage.FAREWELL, "gagné ou perdu : les adieux")
		while table._dialogue.visible:
			table._dialogue.advance()
		check_eq(table.run.stage, ZoneRun.Stage.COMBAT, "la zone commence")
		check(not table.run.on_betrayal and table.run.encounter_index == 0, "au combat 1")
		check_eq(table._figure.look, &"tin_soldier", "contre le soldat de plomb")
		check_eq(table.run.money, 9, "l'argent n'a pas changé")
		check(table._nodes.values().all(func(node: Card3D) -> bool: return node.visible), "toutes les cartes sont là")
		table.queue_free()


func test_betrayal_and_farewell_can_be_resumed() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_saving_table()
	table._opening = false
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	cards.append(load("res://data/cards/garden_gnome.tres") as CardData)
	table._new_run(load("res://data/zones/zone_5.tres") as ZoneData, cards, 9)
	table._autosave()
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game(), "reprise pendant la trahison")
	check(again.run.stage == ZoneRun.Stage.BETRAYAL and again._dialogue.visible, "la Naine reparle")
	check(not again._figure.visible, "et personne n'est encore en face")
	while again._dialogue.visible:
		again._dialogue.advance()
	check(again.run.on_betrayal, "le combat commence")
	again.queue_free()
	var fighting := open_saving_table()
	check(fighting.load_saved_game() and fighting.run.on_betrayal, "reprise pendant son combat")
	check_eq(fighting._figure.look, &"gnome", "contre elle")
	force_end(fighting, false)
	fighting.queue_free()
	var last := open_saving_table()
	check(last.load_saved_game() and last.run.stage == ZoneRun.Stage.FAREWELL, "reprise pendant les adieux")
	while last._dialogue.visible:
		last._dialogue.advance()
	check(last.run.stage == ZoneRun.Stage.COMBAT and not last.run.on_betrayal, "la zone commence")
	check_eq(last.run.money, 9, "l'argent est intact")
	last.queue_free()
	SaveGame.erase(TEST_SAVE)


# --- Zone 6 -----------------------------------------------------------------------

func open_memories(with_sergeant: bool = true) -> Node3D:
	var table := open_table()
	table._opening = false
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	cards.append(load("res://data/cards/ermine.tres") as CardData)
	if with_sergeant:
		cards.append(load("res://data/cards/sergeant_bolt.tres") as CardData)
	table._new_run(load("res://data/zones/zone_6.tres") as ZoneData, cards, 9)
	while table._dialogue.visible:  # le Sergent a quelque chose à dire en entrant
		table._dialogue.advance()
	return table


func beat_turntable(table: Node3D) -> void:
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	force_end(table, true)
	table._on_boss_card_clicked(table._chest_cards[0])


func test_disc_turns_the_cards_on_the_table() -> void:
	var table := open_memories()
	check_eq(table._room._place, &"memories", "on est dans la salle des souvenirs")
	check(table._candies.eyes and not table._candies.fingers, "la monnaie : des yeux")
	check(table._disc.visible and not table._disc.warning, "le tourne-disque est là, sans flèches")
	check_eq(table._disc.turns, 2, "il compte les tours")
	table.combat.board.place_card(P, 3, CardInstance.new(load("res://data/cards/record_player.tres") as CardData))
	var sitting: CardInstance = table.combat.board.get_card(P, 3)
	sitting.max_health = 99
	sitting.health = 99
	table.combat.board.balance.add_player_damage(4)  # de quoi tenir jusque-là
	table._run_queue()
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	check(table._disc.warning and table._disc._band.is_visible_in_tree(), "un tour avant : les flèches du ruban s'allument")
	check(table._help() == "", "et rien d'écrit : on le découvre")
	check_nodes_match(table, "avant la rotation")
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	check(table.combat.board.get_card(P, 0) == sitting, "la carte de droite revient à gauche")
	check_nodes_match(table, "après la rotation")
	check(not table._disc.warning, "les flèches s'éteignent")
	table._new_run(table.ZONE_1)
	check(not table._disc.visible, "pas de disque ailleurs")
	table.queue_free()


func test_memories_follow_the_fights() -> void:
	var table := open_memories()
	var zone: ZoneData = table.run.zone
	check_eq(table._room.screen.picture, zone.memories[0], "au début, le décompte")
	force_end(table, true)
	check_eq(table._room.screen.picture, zone.memories[1], "un combat gagné : un souvenir")
	check(not table._dialogue.visible, "et personne ne le commente")
	table.queue_free()


func test_sergeant_sacrifice_is_played_from_start_to_end() -> void:
	var table := open_memories()
	beat_turntable(table)
	check_eq(table.run.stage, ZoneRun.Stage.PROJECTION, "le vieux monsieur sort de l'écran")
	check(table._figure.visible and table._figure.look == &"projection", "il est en face")
	check_eq(table._encounter_title(), "La projection", "ce n'est plus la platine")
	var money: int = table.run.money
	while table._dialogue.visible:
		table._dialogue.advance()
	check(table.run.on_projection and table.combat.phase == Combat.Phase.DRAW, "on se bat")
	check(not table._disc.visible, "le disque s'est arrêté")
	var turns: int = 0
	while table.run.stage == ZoneRun.Stage.COMBAT and turns < 6:
		table._on_draw_pressed()
		table._on_end_turn_pressed()
		turns += 1
	check(turns <= 4, "4 tours au plus")
	check_eq(table.combat.outcome, Balance.Outcome.ENEMY_WON, "on ne peut que perdre")
	check_eq(table.run.stage, ZoneRun.Stage.SACRIFICE, "et la scène continue toute seule")
	check(table._dialogue.visible and table._nodes.is_empty(), "il a pris toutes les cartes")
	var said: String = ""
	while table._dialogue.visible and table._room.screen.burnt == false:
		said = table._dialogue.dialogue.lines[table._dialogue.index].speaker
		table._dialogue.advance()
	check_eq(said, "Sergent Boulon", "c'est lui qui a le dernier mot")
	check(table._room.screen.burnt and not table._figure.visible, "le film a brûlé")
	while table._dialogue.visible and table.run.stage == ZoneRun.Stage.SACRIFICE:
		table._dialogue.advance()
	check(table.run.zone.is_empty_place and table.run.stage == ZoneRun.Stage.ARRIVAL, "la zone est finie : on passe la porte blanche")
	check(not table.run.deck.any(func(card: CardData) -> bool: return card.id == &"sergeant_bolt"), "le Sergent n'est plus là")
	check_eq(table.run.money, money, "l'argent n'a pas bougé")
	table.queue_free()


func test_without_the_sergeant_the_zone_just_ends() -> void:
	var table := open_memories(false)
	beat_turntable(table)
	check(table.run.zone.is_empty_place, "pas de scène : la zone suivante")
	check(not table._figure.visible, "personne en face")
	table.queue_free()


func test_sacrifice_can_be_resumed() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_saving_table()
	table._opening = false
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	cards.append(load("res://data/cards/ermine.tres") as CardData)
	cards.append(load("res://data/cards/sergeant_bolt.tres") as CardData)
	table._new_run(load("res://data/zones/zone_6.tres") as ZoneData, cards, 9)
	while table._dialogue.visible:  # le Sergent a quelque chose à dire en entrant
		table._dialogue.advance()
	beat_turntable(table)
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game() and again.run.stage == ZoneRun.Stage.PROJECTION, "reprise devant la projection")
	check(again._dialogue.visible and again._figure.look == &"projection", "elle reparle")
	while again._dialogue.visible:
		again._dialogue.advance()
	again.queue_free()
	var fighting := open_saving_table()
	check(fighting.load_saved_game() and fighting.run.on_projection, "reprise pendant le combat")
	for turn: int in 4:
		fighting._on_draw_pressed()
		fighting._on_end_turn_pressed()
	fighting.queue_free()
	var last := open_saving_table()
	check(last.load_saved_game() and last.run.stage == ZoneRun.Stage.SACRIFICE, "reprise pendant le sacrifice")
	check(last._dialogue.visible and last._figure.visible, "la scène reprend")
	while last._dialogue.visible and last.run.stage == ZoneRun.Stage.SACRIFICE:
		last._dialogue.advance()
	check(last.run.zone.is_empty_place, "jusqu'à la fin")
	last.queue_free()
	SaveGame.erase(TEST_SAVE)


# --- Zone 7 : le vide blanc et la fin --------------------------------------------------

func open_void(table: Node3D = open_table()) -> Node3D:
	table._opening = false
	var cards: Array[CardData] = table.STARTER_DECK.cards.duplicate()
	cards.append(load("res://data/cards/ermine.tres") as CardData)
	table._new_run(load("res://data/zones/zone_7.tres") as ZoneData, cards, 9, [] as Array[CardData], [load("res://data/cards/goblin.tres") as CardData] as Array[CardData])
	return table


func skip_dialogue(table: Node3D) -> void:
	while table._dialogue.visible:
		table._dialogue.advance()


## Bat le boss final, puis va jusqu'au combat contre la carte de l'enfant.
func reach_child(table: Node3D) -> void:
	skip_dialogue(table)
	table.run.encounter_index = table.run.zone.encounters.size()
	table._new_combat()
	force_end(table, true)


func test_void_starts_with_the_story() -> void:
	var table := open_void()
	check_eq(table._room._place, &"void", "tout est blanc")
	check_eq(table.run.stage, ZoneRun.Stage.ARRIVAL, "l'hermine fait le point")
	check(table._dialogue.visible and not table._purse.visible, "elle parle, et la bourse n'est plus là")
	skip_dialogue(table)
	check_eq(table.run.stage, ZoneRun.Stage.COMBAT, "puis on se bat")
	check_eq(table._figure.look, &"forgotten", "contre les cartes laissées")
	check_eq(table._lamps.count(), 2, "deux portes")
	force_end(table, true)
	check_eq(table.run.stage, ZoneRun.Stage.EVENT_CHOICE, "un choix après le combat")
	check(table._lamps.is_lit(0) and not table._lamps.is_lit(1), "la première porte s'ouvre")
	table.queue_free()


func test_rule_wheel_follows_the_boss() -> void:
	var table := open_void()
	skip_dialogue(table)
	table.run.encounter_index = 2
	table._new_combat()
	check_eq(table._encounter_title(), "Boss final : Le vieux monsieur", "le titre")
	check(table._wheel.visible and table._wheel.rule == 0 and table._wheel.turns == 3, "la roue montre les obstacles")
	for rule: int in [1, 2, 3, 4]:
		for i: int in 3:
			table.combat.board.balance.player_points = 0
			table.combat.board.balance.enemy_points = 0
			table.combat.board.balance.value = 0
			for lane: int in Board.LANE_COUNT:
				table.combat.board.remove_card(E, lane)
			table._run_queue()
			if i == 2:
				check_eq(table._wheel.next_rule, rule, "la règle %d est annoncée" % rule)
				check(table._help() == "", "mais rien n'est écrit")
			table._on_draw_pressed()
			table._on_end_turn_pressed()
		check_eq(table._wheel.rule, rule, "règle %d" % rule)
		check_eq((table._soils[P] as Array).any(func(soil: Node3D) -> bool: return soil.visible), rule == 1, "la terre, règle %d" % rule)
		check_eq(table._disc.visible, rule == 4, "les flèches du disque, règle %d" % rule)
	table._new_run(table.ZONE_1)
	check(not table._wheel.visible and table._purse.visible, "rien de tout ça ailleurs")
	table.queue_free()


func test_freeing_the_child() -> void:
	var table := open_void()
	reach_child(table)
	check_eq(table.run.stage, ZoneRun.Stage.CHILD, "il sort une dernière carte")
	check(table._figure.visible and table._dialogue.visible, "il en parle")
	skip_dialogue(table)
	check(table.run.on_child and table.combat.phase == Combat.Phase.DRAW, "face à l'enfant")
	check_eq(table._music.theme, &"void", "sans la musique de boss")
	for lane: int in Board.LANE_COUNT:
		check_eq([table._player_slots[lane].visible, table._enemy_slots[lane].visible], [lane == 1, lane == 1], "une seule colonne, %d" % lane)
	check_eq(table._player_slots[1].position.x, 0.0, "au milieu de la table")
	var child: CardInstance = table.combat.board.get_card(E, 1)
	child.health = 1
	table.combat.board.place_card(P, 1, CardInstance.new(load("res://data/cards/goblin.tres") as CardData))
	table._on_draw_pressed()
	table._on_end_turn_pressed()
	check(table.run.stage == ZoneRun.Stage.ENDING and not table.run.child_spared, "libéré : la fin vient toute seule")
	table._dialogue.advance()
	check(table._child_figure.visible and table._figure.visible, "l'enfant est là, à côté du vieux monsieur")
	while table._child_figure.visible:
		table._dialogue.advance()
	check(table._figure.visible and table._scene_props.size() == 1, "il reste seul, avec les traces de pas")
	skip_dialogue(table)
	check(table._credits.visible, "le générique")
	table.queue_free()


func test_sparing_the_child() -> void:
	var table := open_void()
	reach_child(table)
	skip_dialogue(table)
	for turn: int in 3:
		check_eq(table.run.stage, ZoneRun.Stage.COMBAT, "tour %d" % (turn + 1))
		table._on_draw_pressed()
		table._on_end_turn_pressed()
	check(table.run.stage == ZoneRun.Stage.ENDING and table.run.child_spared, "épargné")
	check(table._scene_cards.size() == 1 and table._figure.visible, "sa carte reste sur la table")
	var speakers: Array[String] = []
	while table._dialogue.visible:
		if not table._figure.visible:
			for node: Card3D in table._talkers:
				if not speakers.has(node.card.data.display_name):
					speakers.append(node.card.data.display_name)
		table._dialogue.advance()
	speakers.sort()
	check_eq(speakers, ["Hermine", "L'enfant", "Vieux monsieur"], "ils sont trois à parler")
	check_eq(table._scene_cards.size(), 3, "trois cartes sur la table")
	check(table._credits.visible, "le générique")
	table._new_run(table.ZONE_1)
	check(table._scene_cards.is_empty() and not table._credits.visible, "une nouvelle partie repart de zéro")
	table.queue_free()


func test_ending_can_be_resumed_then_erases_the_save() -> void:
	SaveGame.erase(TEST_SAVE)
	var table := open_void(open_saving_table())
	check(table.run.stage == ZoneRun.Stage.ARRIVAL, "arrivée")
	table.queue_free()
	var again := open_saving_table()
	check(again.load_saved_game() and again.run.stage == ZoneRun.Stage.ARRIVAL and again._dialogue.visible, "reprise à l'arrivée")
	check_eq(again.run.lost_cards.size(), 1, "les cartes perdues sont gardées")
	reach_child(again)
	again.queue_free()
	var facing := open_saving_table()
	check(facing.load_saved_game() and facing.run.stage == ZoneRun.Stage.CHILD, "reprise devant la dernière carte")
	skip_dialogue(facing)
	facing.queue_free()
	var fighting := open_saving_table()
	check(fighting.load_saved_game() and fighting.run.on_child, "reprise face à l'enfant")
	for turn: int in 3:
		fighting._on_draw_pressed()
		fighting._on_end_turn_pressed()
	fighting.queue_free()
	var last := open_saving_table()
	check(last.load_saved_game() and last.run.stage == ZoneRun.Stage.ENDING, "reprise pendant la fin")
	check(last._scene_cards.size() == 1, "la carte de l'enfant est là")
	check(SaveGame.exists(TEST_SAVE), "pas encore effacée")
	skip_dialogue(last)
	last._refresh_hud()
	check(not SaveGame.exists(TEST_SAVE), "après la fin, plus de partie à continuer")
	last.queue_free()


func test_demos_never_erase_the_save() -> void:
	var table := open_void()
	table.save_path = TEST_SAVE
	SaveGame.write(table.run, {}, TEST_SAVE)
	table.run.child_spared = true
	table._show_credits()
	check(SaveGame.exists(TEST_SAVE), "sans sauvegarde automatique, on ne touche à rien")
	table.queue_free()
	SaveGame.erase(TEST_SAVE)


func test_credits_go_page_by_page() -> void:
	var credits := Credits.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(credits)
	var done: Array[bool] = []
	credits.finished.connect(func() -> void: done.append(true))
	credits.play()
	for i: int in Credits.PAGES.size():
		credits.next()
		check(done.is_empty() and credits.page == i, "page %d" % (i + 1))
	credits.next()
	check_eq(done.size(), 1, "puis le menu")
	credits.queue_free()


# --- Retours de la 8e partie ----------------------------------------------------------

func test_table_changes_with_the_zone() -> void:
	var table := open_table()
	var zone: ZoneData = table.ZONE_1
	var seen: Array[StringName] = []
	while zone != null:
		table._new_run(zone)
		table._new_combat()
		check_eq(table._table_place, zone.place_name(), "la table de « %s »" % zone.display_name)
		check(table._table_top.get_child_count() > 4, "elle est bien construite")
		check(not seen.has(table._table_place), "différente des autres")
		seen.append(table._table_place)
		zone = zone.next_zone
	table.queue_free()


func test_lamp_lights_up_without_moving_the_camera() -> void:
	var table := open_table()
	force_end(table, true)
	check(table._lamps.is_lit(0), "la première lumière est allumée")
	check(table._camera.transform.is_equal_approx(table._camera_home), "la caméra n'a pas bougé")
	table.queue_free()


func test_opponents_have_a_last_word() -> void:
	var table := open_table()
	var enemy: EnemyPlan = table.run.current_enemy()
	table.combat.board.balance.add_player_damage(Balance.WIN_GAP)
	table.combat._check_end()
	table._run_queue()
	var log: CombatLog = table.journal
	table._on_continue_pressed()
	check(enemy.beaten_lines.any(func(line: String) -> bool: return log.text().contains(line)), "le perdant dit une dernière phrase")
	table.queue_free()


func test_caught_card_changes_side_on_the_table() -> void:
	var table := open_table()
	var board: Board = table.combat.board
	for lane: int in Board.LANE_COUNT:
		board.remove_card(E, lane)
	var foe := CardInstance.new(load("res://data/cards/goblin.tres") as CardData)
	var claw := CardInstance.new(load("res://data/cards/plush_claw.tres") as CardData)
	board.place_card(E, 2, foe)
	board.place_card(P, 2, claw)
	table._run_queue()
	board.resolve_attacks(P)
	board.resolve_attacks(P)
	table._run_queue()
	check(board.get_card(P, 2) == foe, "attrapée")
	check(not table._nodes.has(claw), "la pince a disparu de la table")
	check((table._nodes[foe] as Card3D).position.is_equal_approx(table._slot_pos(P, 2)), "la carte est posée dans notre camp")
	table.queue_free()


func test_upgraded_cards_shine_more_and_more() -> void:
	var node := Card3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(node)
	var data: CardData = (load("res://data/cards/goblin.tres") as CardData).duplicate()
	node.show_card(CardInstance.new(data), P, false, data.attack)
	check(not node._foil.visible, "carte normale : pas d'encadrement")
	for level: int in range(1, ZoneRun.MAX_UPGRADES + 1):
		data.attack_bonus = level
		node.show_card(CardInstance.new(data), P, false, data.attack)
		check(node._foil.visible, "un encadrement gravé")
		check_eq(node._foil_material.get_shader_parameter("marks"), float(level), "une encoche par amélioration")
	node.queue_free()


func test_sigil_names_never_overlap() -> void:
	var node := Card3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(node)
	var all: Array[SigilData] = []
	for file: String in DirAccess.get_files_at("res://data/sigils"):
		all.append(load("res://data/sigils/" + file.trim_suffix(".remap")) as SigilData)
	all.sort_custom(func(a: SigilData, b: SigilData) -> bool: return a.display_name.length() > b.display_name.length())
	for count: int in range(1, 7):  # avec les noms les plus longs
		var data: CardData = (load("res://data/cards/goblin.tres") as CardData).duplicate()
		data.sigils = all.slice(0, count)
		node.show_card(CardInstance.new(data), P, false, data.attack)
		var boxes: Array[Rect2] = []
		for label: Label3D in node._sigils.get_children():
			var size: Vector2 = Style.body_font().get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size) * Card3D.TEXT_PIXEL
			boxes.append(Rect2(Vector2(label.position.x, label.position.z) - size / 2.0, size))
		check_eq(boxes.size(), count, "%d sigils : tous écrits" % count)
		for i: int in boxes.size():
			check(absf(boxes[i].get_center().x) + boxes[i].size.x / 2.0 <= Card3D.WIDTH / 2.0, "%d sigils : dans la carte" % count)
			for k: int in i:
				check(not boxes[i].grow(-0.002).intersects(boxes[k].grow(-0.002)), "%d sigils : « %s » ne touche pas « %s »" % [count, all[i].display_name, all[k].display_name])
	node.queue_free()


func test_bench_refuses_a_card_with_four_upgrades() -> void:
	var table := open_table()
	force_end(table, true)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	table.run.event_choices = forced
	table._on_event_chosen(ZoneRun.EventType.UPGRADE)
	var full: CardData = table.run.deck[0].duplicate() as CardData
	full.attack_bonus = 3
	full.health_bonus = 1
	table.run.deck[0] = full
	check(not table._upgrade_choice.can_pick(0) and table._upgrade_choice.can_pick(1), "4 améliorations : on ne peut plus la choisir")
	table.queue_free()


func test_freed_child_rewinds_every_room_then_the_sun() -> void:
	var table := open_void()
	reach_child(table)
	table.run.child_spared = false
	table.run.stage = ZoneRun.Stage.ENDING
	table._dialogue.visible = false
	table.instant = false
	table._room.instant = true
	table._leave_the_white()
	var seen: Array[StringName] = []
	for step: int in 400:
		if table._credits.visible:
			break
		table._walk.custom_step(0.08)
		if seen.is_empty() or seen.back() != table._room._place:
			seen.append(table._room._place)
	check_eq(seen, [&"void", &"memories", &"attic", &"cold_room", &"greenhouse", &"garage", &"stand"], "toutes les salles, à l'envers")
	check(table._credits.visible and table._room._bright, "le soleil, puis le générique")
	check(table._flock._released and table._flock.amount() >= 15, "les cartes de chaque salle sortent du garage et s'envolent")
	check(not table._bell.visible and not table._figure.visible and not table._table_top.visible, "il n'y a plus de stand")
	table.instant = true
	table._new_run(table.ZONE_1)
	check(table._bell.visible and table._table_top.visible and not table._room._bright and not table._transition.visible, "une nouvelle partie remet tout")
	table.queue_free()


func test_spared_child_fades_slowly_into_white() -> void:
	var table := open_void()
	reach_child(table)
	table.run.child_spared = true
	table.run.stage = ZoneRun.Stage.ENDING
	table._dialogue.visible = false
	table.instant = false
	table._scene_cards.clear()
	for card: CardData in [table._child_card(), table.run.zone.old_man_card, table.run.deck[0]]:
		table._put_scene_card(card)
	table._lay_hat()
	table._leave_the_white()
	table._walk.custom_step(3.0)
	check(table._table_top.visible and table._transition.modulate.a < 0.1, "d'abord la table, les trois cartes et le chapeau")
	table._walk.custom_step(4.0)
	check(not table._table_top.visible and not table._room._decor.visible and table._hat.visible and table._transition.modulate.a < 0.1, "puis les cartes et le chapeau, seuls dans le blanc")
	table._walk.custom_step(5.5)
	var hat_is_gone := true
	for part: Node in table._hat.find_children("*", "MeshInstance3D", true, false):
		hat_is_gone = hat_is_gone and not (part as MeshInstance3D).visible
	check(hat_is_gone and table._transition.modulate.a < 0.1, "puis seulement les trois cartes")
	var eye: Transform3D = table._camera.global_transform
	for node: Card3D in table._scene_cards.values():
		check(node.visible and node.global_position.y > 1.0 and node.global_basis.y.normalized().dot((eye.origin - node.global_position).normalized()) > 0.85, "%s se tient face à nous" % node.card.data.display_name)
	check_eq(table._room._place, &"void", "on reste dans le blanc")
	table._walk.custom_step(9.5)
	check(table._credits.visible and is_equal_approx(table._transition.modulate.a, 1.0), "enfin, tout est blanc")
	table.instant = true
	table._new_run(table.ZONE_1)
	check(table._room._decor.visible and table._table_top.visible, "une nouvelle partie remet le décor")
	table.queue_free()


func test_defeat_has_its_own_music() -> void:
	var table := open_table()
	table._new_run(load("res://data/zones/zone_2.tres") as ZoneData)
	table._new_combat()
	check(not table._music.lost, "musique normale pendant le combat")
	table.combat.board.balance.add_enemy_damage(Balance.WIN_GAP)
	table.combat._check_end()
	table._run_queue()
	check(table._music.lost, "musique de défaite dès que c'est perdu")
	check(table._music._defeat_player.stream != null, "le morceau existe")
	table.queue_free()


func test_only_characters_say_farewell() -> void:
	for file: String in DirAccess.get_files_at("res://data/cards"):
		if not file.ends_with(".tres"):
			continue
		var data := load("res://data/cards/" + file) as CardData
		var speaks: bool = data.id in [&"ermine", &"sergeant_bolt", &"garden_gnome", &"rag_doll", &"music_box"]
		check_eq(not data.farewell_lines.is_empty(), speaks, "%s" % data.display_name)
