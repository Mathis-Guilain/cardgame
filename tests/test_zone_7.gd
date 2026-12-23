extends TestCase
## Zone 7, le vide blanc : cartes retrouvées, règles tournantes du boss final, carte de
## l'enfant et les deux fins.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const ZONE: String = "res://data/zones/zone_7.tres"


func make_data(attack: int, health: int, id: StringName = &"test") -> CardData:
	var data := CardData.new()
	data.id = id
	data.display_name = "Test"
	data.attack = attack
	data.health = health
	return data


func card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func make_combat(plan: EnemyPlan, seed_value: int = 1) -> Combat:
	var deck := DeckData.new()
	for i: int in 30:
		deck.cards.append(make_data(0, 5))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Combat.new(deck, card("trash"), rng, plan)


func make_run() -> ZoneRun:
	var run := ZoneRun.new(load(ZONE) as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	run.deck.append(card("ermine"))
	return run


func rules_plan() -> EnemyPlan:
	var plan := EnemyPlan.new()
	plan.rules_every = 3
	plan.falling_obstacle = card("toolbox")
	return plan


func next_turn(combat: Combat) -> void:
	combat.draw_turn()
	combat.end_turn()


func win_fight(run: ZoneRun, points: int = 40) -> void:
	var combat: Combat = run.create_combat(card("trash"))
	combat.start()
	combat.board.balance.add_player_damage(points)
	next_turn(combat)
	run.finish_combat(combat)


# --- Règles tournantes ------------------------------------------------------------

func test_rules_follow_the_zones_three_turns_each() -> void:
	var combat := make_combat(rules_plan())
	var started: Array = []
	var announced: Array = []
	combat.rule_started.connect(func(rule: int) -> void: started.append([combat.turn, rule]))
	combat.rule_announced.connect(func(rule: int) -> void: announced.append([combat.turn, rule]))
	combat.start()
	for i: int in 16:
		next_turn(combat)
	check_eq(started, [[1, 0], [4, 1], [7, 2], [10, 3], [13, 4], [16, 0]], "dans l'ordre des zones, puis on recommence")
	check_eq(announced.slice(0, 5), [[3, 1], [6, 2], [9, 3], [12, 4], [15, 0]], "annoncée un tour avant")


func test_only_one_rule_at_a_time() -> void:
	var combat := make_combat(rules_plan())
	var turned: Array[int] = []
	var fallen: Array[int] = []
	combat.board.lanes_turned.connect(func(_moves: Array[Dictionary]) -> void: turned.append(combat.turn))
	combat.obstacle_falling.connect(func(_side: int, _lane: int, _obstacle: CardInstance) -> void: fallen.append(combat.turn))
	combat.start()
	for turn: int in range(1, 16):
		var rule: int = combat.current_rule()
		check_eq(not combat.frost.is_empty(), rule == Combat.ZoneRule.FROST, "givre, tour %d" % turn)
		check_eq(not combat.board.echoes.is_empty(), rule == Combat.ZoneRule.ECHO, "écho, tour %d" % turn)
		check_eq(combat.fertile_lanes[P].size(), 2 if rule == Combat.ZoneRule.FERTILE else 0, "terre fertile, tour %d" % turn)
		check_eq(combat.turns_before_rule(), 3 - (turn - 1) % 3, "compte à rebours, tour %d" % turn)
		next_turn(combat)
	check_eq(fallen, [2, 3], "un objet tombe aux tours 2 et 3")
	check_eq(turned, [14, 15], "le disque tourne aux tours 14 et 15")


func test_fertile_ground_feeds_until_the_rule_changes() -> void:
	var combat := make_combat(rules_plan())
	combat.start()
	for i: int in 3:
		next_turn(combat)
	var lane: int = combat.fertile_lanes[P][0]
	combat.board.remove_card(P, lane)
	var plant := CardInstance.new(make_data(0, 5))
	combat.board.place_card(P, lane, plant)
	for i: int in 5:
		next_turn(combat)
	check_eq(plant.health, 8, "+1 aux tours 5, 6 et 7, puis plus rien")


# --- Cartes laissées derrière --------------------------------------------------------

func test_lost_cards_are_remembered() -> void:
	var run := ZoneRun.new(load("res://data/zones/zone_2.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	run.stage = ZoneRun.Stage.SHOP
	run.money = 20
	check(run.remove_card(card("goblin")), "un Gobelin jeté")
	run.stage = ZoneRun.Stage.ALTAR
	var victim: int = run.deck.find(card("pan_knight"))
	check(run.graft(victim, run.deck.find(card("goblin")), card("pan_knight").sigils[0]), "un Chevalier sacrifié")
	run.deck.append_array([card("wrench"), card("sergeant_bolt"), run.zone.golden_trash_card])
	run.gained_this_zone.append_array([card("wrench"), card("sergeant_bolt"), run.zone.golden_trash_card])
	run._apply_defeat_penalties()
	check_eq(run.lost_cards.map(func(data: CardData) -> StringName: return data.id), [&"goblin", &"pan_knight", &"wrench"], "jetée, sacrifiée, perdue ; ni l'allié (il revient), ni l'Ordure dorée")


func test_lost_cards_come_back_once_each() -> void:
	var run := make_run()
	run.lost_cards = [make_data(1, 1, &"a"), make_data(1, 1, &"b"), make_data(1, 1, &"c")]
	run.left_behind = [make_data(1, 1, &"x"), make_data(1, 1, &"y")]
	check_eq(run.recalled_cards(0).map(func(data: CardData) -> StringName: return data.id), [&"c", &"y", &"a"], "premier combat")
	check_eq(run.recalled_cards(1).map(func(data: CardData) -> StringName: return data.id), [&"b", &"x"], "deuxième combat")
	var combat: Combat = run.create_combat(card("trash"))
	var seen: Array[StringName] = []
	combat.board.card_placed.connect(func(side: int, _lane: int, placed: CardInstance) -> void:
		if side == E:
			seen.append(placed.data.id)
			check(placed.data.is_strange, "%s est corrompue" % placed.data.display_name))
	combat.start()
	for i: int in 7:
		combat.board.balance.value = 0
		for lane: int in Board.LANE_COUNT:
			combat.board.remove_card(E, lane)
		next_turn(combat)
	check_eq(seen.slice(0, 3), [&"c", &"y", &"a"], "tes cartes d'abord")
	check_eq(seen.size(), run.zone.encounters[0].placements.size(), "puis des corrompues de toutes les zones")
	for id: StringName in [&"a", &"c", &"y"]:
		check_eq(seen.count(id), 1, "%s ne revient qu'une fois" % id)


# --- Parcours --------------------------------------------------------------------

func test_zone_is_two_fights_then_the_boss() -> void:
	var run := make_run()
	run.money = 9
	check(run.begin_zone() and run.stage == ZoneRun.Stage.ARRIVAL, "l'hermine parle d'abord")
	check(run.end_arrival() and run.stage == ZoneRun.Stage.COMBAT, "premier combat")
	for i: int in 2:
		win_fight(run)
		check_eq(run.stage, ZoneRun.Stage.EVENT_CHOICE, "un choix après le combat %d" % (i + 1))
		var choices: Array[int] = run.event_choices.duplicate()
		choices.sort()
		check_eq(choices, [ZoneRun.EventType.ALTAR, ZoneRun.EventType.UPGRADE] as Array[int], "autel ou amélioration, rien d'autre")
		run.choose_event(ZoneRun.EventType.UPGRADE)
		run.leave_event()
	check(run.is_boss_fight(), "puis le boss")
	check_eq(run.money, 9, "aucun argent gagné")


func test_defeat_costs_nothing() -> void:
	var run := make_run()
	run.money = 9
	run.encounter_index = 2
	var deck_size: int = run.deck.size()
	var combat: Combat = run.create_combat(card("trash"))
	combat.start()
	combat.board.balance.add_enemy_damage(40)
	next_turn(combat)
	run.finish_combat(combat)
	check_eq([run.stage, run.encounter_index, run.money, run.deck.size()], [ZoneRun.Stage.COMBAT, 2, 9, deck_size], "on recommence devant le boss")


# --- La carte de l'enfant ------------------------------------------------------------

func child_fight() -> ZoneRun:
	var run := make_run()
	run.encounter_index = 2
	win_fight(run)
	check_eq(run.stage, ZoneRun.Stage.CHILD, "il sort une dernière carte")
	check(run.start_child_fight(), "face à l'enfant")
	return run


func test_child_can_be_freed() -> void:
	var run := child_fight()
	var combat: Combat = run.create_combat(card("trash"))
	combat.start()
	var child: CardInstance = combat.board.get_card(E, 1)
	check_eq([child.data.id, child.data.attack, child.health], [&"lost_child", 0, 10], "0/10")
	combat.board.place_card(P, 1, CardInstance.new(make_data(5, 5)))
	next_turn(combat)
	check_eq([combat.phase, combat.calm_turns, combat.board.balance.value], [Combat.Phase.DRAW, 0, 0], "la balance ne bouge pas")
	next_turn(combat)
	check(combat.phase == Combat.Phase.ENDED and not combat.spared, "la carte est détruite")
	run.finish_combat(combat)
	check(run.stage == ZoneRun.Stage.ENDING and not run.child_spared, "fin : l'enfant est libéré")


func test_child_fight_has_a_single_lane() -> void:
	var combat: Combat = child_fight().create_combat(card("trash"))
	combat.start()
	for lane: int in Board.LANE_COUNT:
		check_eq(combat.board.is_lane_free(P, lane), lane == 1, "couloir %d" % lane)
	combat.draw_turn()
	check(not combat.can_play_card(combat.player_cards.hand.back(), 0), "rien à côté de l'enfant")
	var child: CardInstance = combat.board.get_card(E, 1)
	var before: int = child.health
	for id: StringName in [&"double_strike", &"uncontrollable", &"ghost"]:  # jamais le vieux monsieur
		var data := make_data(2, 5)
		data.sigils = [load("res://data/sigils/%s.tres" % id) as SigilData] as Array[SigilData]
		combat.board.remove_card(P, 1)
		combat.board.place_card(P, 1, CardInstance.new(data))
		combat.board.resolve_attacks(P)
		check_eq(combat.board.balance.value, 0, "%s ne touche pas le vieux monsieur" % id)
	check_eq(child.health, before - 4, "Attaque double et Incontrôlable frappent l'enfant, Fantôme passe à travers")


func test_child_can_be_spared() -> void:
	var run := child_fight()
	var combat: Combat = run.create_combat(card("trash"))
	var calm: Array[int] = []
	combat.mercy_changed.connect(func(turns: int) -> void: calm.append(turns))
	combat.start()
	next_turn(combat)
	next_turn(combat)
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 5)))
	next_turn(combat)
	combat.board.remove_card(P, 1)
	for i: int in 2:
		next_turn(combat)
		check(combat.phase != Combat.Phase.ENDED, "pas encore")
	next_turn(combat)
	check_eq(calm, [1, 2, 0, 1, 2, 3], "un seul coup et on recompte")
	check(combat.phase == Combat.Phase.ENDED and combat.spared, "3 tours sans le toucher")
	run.finish_combat(combat)
	check(run.stage == ZoneRun.Stage.ENDING and run.child_spared, "fin : le vieux monsieur le rejoint")


func test_child_cannot_be_cut_or_pushed() -> void:
	var child: CardData = card("lost_child")
	check(not child.can_be_moved, "ni ciseaux, ni Maladroit")
	check(not child.can_be_sacrificed, "ni copie étrange")


func test_save_keeps_the_end_of_the_story() -> void:
	var run := child_fight()
	run.lost_cards = [card("goblin")]
	var copy: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(run, {}))) as Dictionary)
	check(copy.on_child and copy.current_enemy() == copy.zone.child_plan, "face à l'enfant")
	check_eq(copy.lost_cards, [card("goblin")] as Array[CardData], "les cartes perdues")
	copy.child_spared = true
	check(SaveGame.from_dict(SaveGame.to_dict(copy, {})).child_spared, "la fin choisie")


func test_zone_data_is_complete() -> void:
	var zone := load(ZONE) as ZoneData
	check_eq(zone.encounters.size(), 2, "2 combats")
	check_eq(zone.boss.rules_every, 3, "les règles changent toutes les 3 tours")
	check_eq(zone.boss.rule_lines.size(), Combat.RULE_COUNT, "une phrase par règle")
	check(zone.next_zone == null, "c'est la fin")
	for data: DialogueData in [zone.arrival_dialogue, zone.child_dialogue, zone.freed_dialogue, zone.spared_dialogue]:
		check(data != null and data.lines.size() >= 5, "dialogue écrit")
	check((load("res://data/zones/zone_6.tres") as ZoneData).next_zone == zone, "on y vient de la salle des souvenirs")
