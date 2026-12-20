extends TestCase
## Sigils de l'étape 1.6 : Fils à papa, Rancunier, Chef de bande, Lent, Givrant,
## Incontrôlable, Infirmier à mi-temps, Infirmier en chef.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"


func sigil(sigil_id: String) -> SigilData:
	return load("res://data/sigils/%s.tres" % sigil_id) as SigilData


func make_data(attack: int, health: int, sigil_ids: Array[String] = [], card_name: String = "Test") -> CardData:
	var data := CardData.new()
	data.id = StringName(card_name.to_snake_case())
	data.display_name = card_name
	data.attack = attack
	data.health = health
	for sigil_id: String in sigil_ids:
		data.sigils.append(sigil(sigil_id))
	return data


func make_card(attack: int, health: int, sigil_ids: Array[String] = [], card_name: String = "Test") -> CardInstance:
	return CardInstance.new(make_data(attack, health, sigil_ids, card_name))


func test_registry_finds_the_eight_new_sigils() -> void:
	for sigil_id: StringName in [&"daddys_boy", &"spiteful", &"gang_leader", &"slow",
			&"freezing", &"uncontrollable", &"part_time_nurse", &"head_nurse"]:
		check(SigilRegistry.has_behavior(sigil_id), "comportement trouvé pour %s" % sigil_id)


# --- Fils à papa ---------------------------------------------------------------

func test_daddys_boy_leaves_a_weaker_copy() -> void:
	var board := Board.new()
	board.place_card(P, 1, make_card(4, 5, ["daddys_boy", "crab"], "Héritier"))
	board.place_card(E, 1, make_card(9, 1))
	board.resolve_attacks(E)
	var weak := board.get_card(P, 1)
	check(weak != null, "une version faible apparaît dans le même couloir")
	if weak == null:
		return
	check_eq(weak.attack, 2, "moitié de l'attaque (4 → 2)")
	check_eq(weak.health, 2, "moitié des PV (5 → 2)")
	check(weak.is_weak_copy, "marquée comme version faible pour l'affichage")
	check(weak.data.has_sigil(&"crab"), "elle garde ses autres sigils")
	check(not weak.data.has_sigil(&"daddys_boy"), "mais pas Fils à papa")


func test_weak_copy_has_at_least_one_health_and_does_not_respawn() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(1, 1, ["daddys_boy"]))
	board.place_card(E, 0, make_card(9, 1))
	board.resolve_attacks(E)
	var weak := board.get_card(P, 0)
	check(weak != null and weak.health == 1, "au moins 1 PV (1 → 1)")
	check(weak != null and weak.attack == 0, "attaque arrondie vers le bas (1 → 0)")
	board.resolve_attacks(E)
	check(board.is_lane_free(P, 0), "la version faible meurt pour de bon")


func test_weak_copy_does_not_attack_in_the_phase_it_appears() -> void:
	# L'Héritier (4/2) tape un Rancunier, meurt du renvoi pendant SA phase :
	# sa copie (2/1) apparaît mais ne doit pas attaquer dans cette même phase.
	var board := Board.new()
	var spiteful := make_card(0, 9, ["spiteful"])
	board.place_card(E, 0, spiteful)
	board.place_card(P, 0, make_card(4, 2, ["daddys_boy"], "Héritier"))
	board.resolve_attacks(P)
	var weak := board.get_card(P, 0)
	check(weak != null and weak.is_weak_copy, "la copie faible est apparue")
	check_eq(spiteful.health, 5, "seule l'attaque de l'original a touché (9 - 4)")


func test_original_goes_to_discard_but_weak_copy_vanishes() -> void:
	var deck := DeckData.new()
	for i: int in 10:
		deck.cards.append(make_data(2, 2, ["daddys_boy"], "Héritier"))
	var plan := EnemyPlan.new()
	plan.add(1, 0, make_data(9, 9, [], "Brute"))
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData, null, plan)
	combat.start()
	combat.draw_card(false)
	var original: CardInstance = combat.player_cards.hand[0]
	combat.play_card(original, 0)
	combat.end_turn()  # la Brute tue l'Héritier → copie faible (1/1)
	var weak := combat.board.get_card(P, 0)
	check(combat.player_cards.discard_pile.has(original), "l'original va dans la défausse")
	combat.draw_card(false)
	combat.end_turn()  # la Brute tue la copie
	check(weak != null and not combat.player_cards.discard_pile.has(weak), "la copie disparaît")


# --- Rancunier -----------------------------------------------------------------

func test_spiteful_returns_all_damage_to_attacker() -> void:
	var board := Board.new()
	var spiteful := make_card(0, 5, ["spiteful"])
	var attacker := make_card(3, 4)
	board.place_card(P, 0, spiteful)
	board.place_card(E, 0, attacker)
	board.resolve_attacks(E)
	check_eq(spiteful.health, 2, "le Rancunier prend 3 dégâts")
	check_eq(attacker.health, 1, "l'attaquant en reçoit 3 en retour")


func test_spiteful_returns_damage_even_when_it_dies() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 1, ["spiteful"]))
	var attacker := make_card(3, 3)
	board.place_card(E, 0, attacker)
	board.resolve_attacks(E)
	check(board.is_lane_free(P, 0), "le Rancunier meurt")
	check(board.is_lane_free(E, 0), "l'attaquant meurt aussi des 3 dégâts renvoyés")


func test_two_spiteful_cards_do_not_loop() -> void:
	var board := Board.new()
	var mine := make_card(1, 9, ["spiteful"])
	var theirs := make_card(2, 9, ["spiteful"])
	board.place_card(P, 0, mine)
	board.place_card(E, 0, theirs)
	board.resolve_attacks(E)
	check_eq(mine.health, 7, "le mien prend 2")
	check_eq(theirs.health, 7, "le leur prend 2 en retour, et ça s'arrête là")


func test_spiteful_attacker_killed_by_return_does_not_move() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 9, ["spiteful"]))
	board.place_card(E, 0, make_card(2, 1, ["crab"]))
	board.resolve_attacks(E)
	check(board.is_lane_free(E, 0) and board.is_lane_free(E, 1), "le Crabe meurt du renvoi et ne bouge pas")


# --- Chef de bande -------------------------------------------------------------

func test_gang_leader_boosts_both_neighbours() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(1, 1))
	board.place_card(P, 1, make_card(1, 1, ["gang_leader"]))
	board.place_card(P, 2, make_card(1, 1))
	board.place_card(P, 3, make_card(1, 1))
	check_eq(board.attack_of(P, 0), 2, "voisine de gauche : 1 + 1")
	check_eq(board.attack_of(P, 1), 1, "le Chef lui-même : pas de bonus")
	check_eq(board.attack_of(P, 2), 2, "voisine de droite : 1 + 1")
	check_eq(board.attack_of(P, 3), 1, "carte non voisine : 1")
	board.resolve_attacks(P)
	check_eq(board.balance.value, 6, "2 + 1 + 2 + 1 dans la balance")


func test_gang_leader_bonus_ends_with_him() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(1, 1))
	board.place_card(P, 1, make_card(0, 1, ["gang_leader"]))
	board.remove_card(P, 1)
	check_eq(board.attack_of(P, 0), 1, "Chef parti : plus de bonus")


func test_two_gang_leaders_stack() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 1, ["gang_leader"]))
	board.place_card(P, 1, make_card(1, 1))
	board.place_card(P, 2, make_card(0, 1, ["gang_leader"]))
	check_eq(board.attack_of(P, 1), 3, "entourée de deux Chefs : 1 + 1 + 1")


# --- Lent ----------------------------------------------------------------------

func test_slow_card_waits_one_turn() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(2, 3, ["slow"]))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 0, "tour de pose : pas d'attaque")
	board.resolve_attacks(P)
	check_eq(board.balance.value, 2, "tour suivant : elle attaque")
	board.resolve_attacks(P)
	check_eq(board.balance.value, 4, "puis à chaque tour")


func test_slow_enemy_card_waits_its_arrival_turn() -> void:
	var plan := EnemyPlan.new()
	plan.add(1, 0, make_data(3, 9, ["slow"], "Escargot"))
	var deck := DeckData.new()
	for i: int in 10:
		deck.cards.append(make_data(0, 9))
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData, null, plan)
	combat.start()
	combat.draw_card(false)
	combat.end_turn()
	check_eq(combat.board.balance.value, 0, "tour 1 : l'Escargot arrive et n'attaque pas")
	combat.draw_card(false)
	combat.end_turn()
	check_eq(combat.board.balance.value, -3, "tour 2 : il attaque")


# --- Givrant -------------------------------------------------------------------

func test_freezing_freezes_opposite_enemy_and_still_attacks() -> void:
	var board := Board.new()
	var victim := make_card(2, 5)
	board.place_card(P, 0, make_card(1, 3, ["freezing"]))
	board.place_card(E, 0, victim)
	board.resolve_attacks(P)
	check_eq(victim.health, 4, "le Givrant attaque aussi")
	check_eq(victim.frozen_phases, 1, "la carte en face est gelée")
	board.resolve_attacks(E)
	check_eq(board.get_card(P, 0).health, 3, "la carte gelée n'attaque pas")
	check_eq(victim.frozen_phases, 0, "le gel est fini")


func test_frozen_card_sigils_do_not_act() -> void:
	var board := Board.new()
	var hurt := make_card(0, 3)
	hurt.take_damage(2)
	board.place_card(E, 0, make_card(0, 3, ["nurse"]))
	board.place_card(E, 1, hurt)
	board.place_card(P, 0, make_card(0, 3, ["freezing"]))
	board.resolve_attacks(P)
	board.resolve_attacks(E)
	check_eq(hurt.health, 1, "l'Infirmier gelé ne soigne pas")
	board.resolve_attacks(E)
	check_eq(hurt.health, 2, "dégelé, il soigne de nouveau")


func test_freezing_does_not_touch_allies() -> void:
	var board := Board.new()
	var ally := make_card(1, 3)
	board.place_card(P, 0, make_card(0, 3, ["freezing"]))
	board.place_card(P, 1, ally)
	board.resolve_attacks(P)
	check_eq(ally.frozen_phases, 0, "aucune alliée n'est gelée")


func test_frozen_card_thaws_after_one_own_phase() -> void:
	var board := Board.new()
	var victim := make_card(1, 9)
	board.place_card(E, 0, victim)
	board.place_card(P, 0, make_card(0, 9, ["freezing"]))
	board.resolve_attacks(P)
	board.resolve_attacks(E)
	check_eq(board.balance.value, 0, "gelée : pas d'attaque")
	board.remove_card(P, 0)
	board.resolve_attacks(E)
	check_eq(board.balance.value, -1, "dégelée : elle attaque")


# --- Incontrôlable -------------------------------------------------------------

func test_uncontrollable_only_targets_front_or_neighbours() -> void:
	var board := Board.new()
	board.rng.seed = 123
	var hits: Dictionary = {}
	board.place_card(P, 0, make_card(1, 99, ["uncontrollable"]))
	for lane: int in Board.LANE_COUNT:
		board.place_card(E, lane, make_card(0, 999, [], "Cible %d" % lane))
	board.card_attacked.connect(
		func(_s: int, _l: int, _a: CardInstance, target: CardInstance, _d: int) -> void:
			hits[target.data.display_name] = true)
	for i: int in 60:
		board.resolve_attacks(P)
	check(hits.has("Cible 0"), "il touche parfois en face")
	check(hits.has("Cible 1"), "il touche parfois le voisin")
	check(not hits.has("Cible 2") and not hits.has("Cible 3"), "jamais plus loin")


func test_uncontrollable_in_the_middle_has_three_choices() -> void:
	var board := Board.new()
	board.rng.seed = 7
	var counts: Dictionary = {}
	board.place_card(P, 1, make_card(1, 99, ["uncontrollable"]))
	for lane: int in Board.LANE_COUNT:
		board.place_card(E, lane, make_card(0, 999, [], "Cible %d" % lane))
	board.card_attacked.connect(
		func(_s: int, _l: int, _a: CardInstance, target: CardInstance, _d: int) -> void:
			counts[target.data.display_name] = counts.get(target.data.display_name, 0) + 1)
	for i: int in 300:
		board.resolve_attacks(P)
	for target_name: String in ["Cible 0", "Cible 1", "Cible 2"]:
		var hits: int = counts.get(target_name, 0)
		check(hits > 70 and hits < 130, "%s touchée environ 1 fois sur 3 (%d/300)" % [target_name, hits])
	check(not counts.has("Cible 3"), "jamais le couloir 3")


func test_uncontrollable_empty_target_goes_to_balance() -> void:
	var board := Board.new()
	board.rng.seed = 1
	board.place_card(P, 0, make_card(2, 9, ["uncontrollable"]))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 2, "couloir visé vide : dégâts dans la balance")


# --- Variantes d'Infirmier -----------------------------------------------------

func test_part_time_nurse_heals_most_wounded_every_other_turn() -> void:
	var board := Board.new()
	var left := make_card(0, 5)
	var right := make_card(0, 5)
	left.take_damage(1)
	right.take_damage(3)
	board.place_card(P, 0, left)
	board.place_card(P, 1, make_card(0, 3, ["part_time_nurse"]))
	board.place_card(P, 2, right)
	board.resolve_attacks(P)
	check_eq(right.health, 3, "1er tour : la plus blessée (droite) +1")
	check_eq(left.health, 4, "l'autre ne bouge pas")
	board.resolve_attacks(P)
	check_eq(right.health, 3, "2e tour : repos")
	board.resolve_attacks(P)
	check_eq(right.health, 4, "3e tour : il soigne de nouveau")


func test_part_time_nurse_tie_goes_left() -> void:
	var board := Board.new()
	var left := make_card(0, 5)
	var right := make_card(0, 5)
	left.take_damage(2)
	right.take_damage(2)
	board.place_card(P, 0, left)
	board.place_card(P, 1, make_card(0, 3, ["part_time_nurse"]))
	board.place_card(P, 2, right)
	board.resolve_attacks(P)
	check_eq(left.health, 4, "égalité : celle de gauche")
	check_eq(right.health, 3, "celle de droite attend")


func test_head_nurse_heals_every_ally() -> void:
	var board := Board.new()
	var allies: Array[CardInstance] = []
	for lane: int in [0, 2, 3]:
		var ally := make_card(0, 5)
		ally.take_damage(2)
		allies.append(ally)
		board.place_card(P, lane, ally)
	var chief := make_card(0, 5, ["head_nurse"])
	chief.take_damage(2)
	board.place_card(P, 1, chief)
	board.resolve_attacks(P)
	for ally: CardInstance in allies:
		check_eq(ally.health, 4, "chaque alliée +1, même loin")
	check_eq(chief.health, 3, "il ne se soigne pas lui-même")
