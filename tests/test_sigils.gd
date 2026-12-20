extends TestCase
## Système de sigils et les 5 premiers : Planqué, Bouclier humain, Fouineur, Crabe, Infirmier.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"


func sigil(sigil_id: String) -> SigilData:
	return load("res://data/sigils/%s.tres" % sigil_id) as SigilData


## Carte de test avec, éventuellement, des sigils (ids de data/sigils/).
func make_card(attack: int, health: int, sigil_ids: Array[String] = [], card_name: String = "Test") -> CardInstance:
	var data := CardData.new()
	data.display_name = card_name
	data.attack = attack
	data.health = health
	for sigil_id: String in sigil_ids:
		data.sigils.append(sigil(sigil_id))
	return CardInstance.new(data)


# --- Registre ------------------------------------------------------------------

func test_registry_finds_the_five_sigils() -> void:
	for sigil_id: StringName in [&"hidden", &"human_shield", &"snooper", &"crab", &"nurse"]:
		check(SigilRegistry.has_behavior(sigil_id), "comportement trouvé pour %s" % sigil_id)


func test_sigil_without_script_is_ignored() -> void:
	check(not SigilRegistry.has_behavior(&"does_not_exist"), "pas de script pour un id inconnu")
	var data := CardData.new()
	data.health = 1
	var unknown := SigilData.new()
	unknown.id = &"does_not_exist"
	data.sigils.append(unknown)
	var card := CardInstance.new(data)
	check_eq(card.sigils.size(), 0, "la carte joue sans ce sigil")


func test_each_card_gets_its_own_sigil_instance() -> void:
	var a := make_card(1, 2, ["hidden"])
	var b := make_card(1, 2, ["hidden"])
	check(a.sigils[0] != b.sigils[0], "deux cartes, deux instances de sigil")


func test_base_cards_get_their_sigil_behavior() -> void:
	var archer := CardInstance.new(load("res://data/cards/clumsy_archer.tres") as CardData)
	check_eq(archer.sigils.size(), 1, "l'Archer maladroit a le comportement Crabe")


# --- Planqué -------------------------------------------------------------------

func test_hidden_card_does_not_attack_on_its_first_phase() -> void:
	var board := Board.new()
	var thief := make_card(1, 2, ["hidden"])
	board.place_card(P, 0, thief)
	check(thief.hidden, "planquée dès la pose")
	board.resolve_attacks(P)
	check_eq(board.balance.value, 0, "elle ne tape pas pendant son premier tour")


func test_attack_on_hidden_card_goes_to_balance() -> void:
	var board := Board.new()
	var thief := make_card(1, 2, ["hidden"])
	board.place_card(P, 0, thief)
	board.place_card(E, 0, make_card(3, 1))
	board.resolve_attacks(E)
	check_eq(thief.health, 2, "aucun dégât sur la carte planquée")
	check_eq(board.balance.value, -3, "les dégâts vont directement dans la balance")


func test_hidden_wears_off_at_next_own_phase() -> void:
	var board := Board.new()
	var thief := make_card(1, 2, ["hidden"])
	board.place_card(P, 0, thief)
	board.resolve_attacks(P)  # tour de pose : planquée
	board.resolve_attacks(E)
	board.resolve_attacks(P)  # tour suivant : redevenue normale, elle tape
	check(not thief.hidden, "plus planquée")
	check_eq(board.balance.value, 1, "elle tape au tour suivant")
	board.place_card(E, 0, make_card(1, 1))
	board.resolve_attacks(E)
	check_eq(thief.health, 1, "et elle peut prendre des dégâts")


func test_hidden_in_full_combat_lasts_the_turn_it_is_played() -> void:
	var plan := EnemyPlan.new()
	var brute := CardData.new()
	brute.display_name = "Brute"
	brute.attack = 2
	brute.health = 9
	plan.add(1, 0, brute)
	var deck := DeckData.new()
	var thief_data: CardData = load("res://data/cards/thief.tres") as CardData
	for i: int in 10:
		deck.cards.append(thief_data)
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData, null, plan)
	combat.start()
	combat.draw_card(false)
	var thief: CardInstance = combat.player_cards.hand[0]
	var junk: CardInstance = combat.player_cards.draw_trash()
	combat.play_card(junk, 3)
	var cost: Array[int] = [3]
	combat.play_card(thief, 0, cost)  # le Voleur coûte 1 sacrifice
	combat.end_turn()
	check_eq(thief.health, 2, "tour 1 : la Brute ne blesse pas le Voleur planqué")
	check_eq(combat.board.balance.value, -2, "ses 2 dégâts vont dans la balance")
	combat.draw_card(false)
	combat.end_turn()
	check_eq(combat.board.get_card(E, 0).health, 8, "tour 2 : le Voleur n'est plus planqué et tape la Brute")
	check(combat.board.get_card(P, 0) == null, "puis la Brute le touche : le Voleur (2 PV) meurt")
	check_eq(combat.board.balance.value, -2, "la balance n'a pas bougé au tour 2")


func test_enemy_hidden_card_is_protected_during_player_attack() -> void:
	var plan := EnemyPlan.new()
	var sneaky := CardData.new()
	sneaky.display_name = "Fourbe"
	sneaky.attack = 1
	sneaky.health = 2
	sneaky.sigils.append(sigil("hidden"))
	plan.add(1, 0, sneaky)
	var mage := CardData.new()
	mage.display_name = "Mage"
	mage.attack = 2
	mage.health = 5
	var deck := DeckData.new()
	for i: int in 10:
		deck.cards.append(mage)
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData, null, plan)
	combat.start()
	combat.draw_card(false)
	combat.play_card(combat.player_cards.hand[0], 0)
	combat.end_turn()  # tour 1 : le joueur tape le couloir vide (+2), le Fourbe arrive planqué
	check_eq(combat.board.balance.value, 2, "tour 1 : +2, le Fourbe ne tape pas")
	combat.draw_card(false)
	combat.end_turn()  # tour 2 : le Mage tape le Fourbe planqué → balance ; le Fourbe tape le Mage
	var fourbe := combat.board.get_card(E, 0)
	check(fourbe != null and fourbe.health == 2, "le Fourbe planqué ne prend rien")
	check_eq(combat.board.balance.value, 4, "les 2 dégâts du Mage vont dans la balance")
	check_eq(combat.board.get_card(P, 0).health, 4, "le Fourbe tape au tour 2")


# --- Bouclier humain -----------------------------------------------------------

func test_shield_takes_attack_aimed_at_hidden_card() -> void:
	var board := Board.new()
	var thief := make_card(1, 2, ["hidden"])
	var knight := make_card(1, 3, ["human_shield"])
	board.place_card(P, 0, thief)
	board.place_card(P, 3, knight)
	board.place_card(E, 0, make_card(2, 1))
	board.resolve_attacks(E)
	check_eq(thief.health, 2, "la carte planquée est épargnée")
	check_eq(knight.health, 1, "le Bouclier humain prend les 2 dégâts, même loin")
	check_eq(board.balance.value, 0, "rien dans la balance")


func test_closest_shield_wins_and_left_breaks_ties() -> void:
	var board := Board.new()
	var left := make_card(0, 5, ["human_shield"], "Gauche")
	var right := make_card(0, 5, ["human_shield"], "Droite")
	board.place_card(P, 0, left)
	board.place_card(P, 1, make_card(0, 1, ["hidden"]))
	board.place_card(P, 2, right)
	check_eq(board.closest_human_shield(P, 1), 0, "égalité de distance : celui de gauche")
	board.remove_card(P, 0)
	check_eq(board.closest_human_shield(P, 1), 2, "il ne reste que celui de droite")


func test_shield_does_not_attract_normal_attacks() -> void:
	var board := Board.new()
	var knight := make_card(1, 3, ["human_shield"])
	board.place_card(P, 3, knight)
	board.place_card(E, 0, make_card(2, 1))
	board.resolve_attacks(E)
	check_eq(knight.health, 3, "le Bouclier n'attire pas une attaque sur un couloir vide")
	check_eq(board.balance.value, -2, "les dégâts vont dans la balance")


func test_hidden_shield_does_not_protect() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 2, ["hidden"]))
	board.place_card(P, 1, make_card(0, 3, ["human_shield", "hidden"]))
	board.place_card(E, 0, make_card(2, 1))
	board.resolve_attacks(E)
	check_eq(board.balance.value, -2, "un Bouclier planqué ne protège pas")


func test_killing_the_shield_sends_overflow_to_balance() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 2, ["hidden"]))
	board.place_card(P, 2, make_card(0, 1, ["human_shield"]))
	board.place_card(E, 0, make_card(4, 1))
	board.resolve_attacks(E)
	check(board.is_lane_free(P, 2), "le Bouclier meurt dans SON couloir")
	check(board.get_card(P, 0) != null, "la carte planquée est toujours là")
	check_eq(board.balance.value, -3, "4 dégâts - 1 PV = 3 dans la balance")


# --- Fouineur ------------------------------------------------------------------

func test_snooper_hits_hidden_card() -> void:
	var board := Board.new()
	var thief := make_card(0, 3, ["hidden"])
	board.place_card(P, 0, thief)
	board.place_card(P, 1, make_card(0, 5, ["human_shield"]))
	board.place_card(E, 0, make_card(2, 1, ["snooper"]))
	board.resolve_attacks(E)
	check_eq(thief.health, 1, "le Fouineur touche la carte planquée, Bouclier ignoré")


func test_snooper_is_attackable() -> void:
	var board := Board.new()
	var snooper := make_card(1, 3, ["snooper"])
	board.place_card(E, 0, snooper)
	board.place_card(P, 0, make_card(2, 1))
	board.resolve_attacks(P)
	check_eq(snooper.health, 1, "le Fouineur prend des dégâts normalement")


# --- Crabe ---------------------------------------------------------------------

func test_crab_moves_right_after_attacking() -> void:
	var board := Board.new()
	var crab := make_card(1, 1, ["crab"])
	board.place_card(P, 1, crab)
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, crab), 2, "le Crabe est passé du couloir 1 au 2")
	check_eq(board.balance.value, 1, "il n'a attaqué qu'une fois")


func test_crab_stays_on_last_lane() -> void:
	var board := Board.new()
	var crab := make_card(1, 1, ["crab"])
	board.place_card(P, 3, crab)
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, crab), 3, "tout à droite : il reste")


func test_crab_stays_if_right_lane_is_occupied() -> void:
	var board := Board.new()
	var crab := make_card(1, 1, ["crab"])
	board.place_card(P, 0, crab)
	board.place_card(P, 1, make_card(0, 1))
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, crab), 0, "couloir de droite occupé : il reste")


func test_crab_does_not_attack_twice_and_order_is_kept() -> void:
	var board := Board.new()
	var crab := make_card(1, 1, ["crab"])
	var other := make_card(1, 1)
	board.place_card(P, 0, crab)
	board.place_card(P, 2, other)
	board.resolve_attacks(P)
	check_eq(board.balance.value, 2, "2 cartes, 2 attaques en tout")
	check_eq(board.lane_of(P, crab), 1, "le Crabe a avancé d'un seul couloir")


func test_crab_does_not_move_without_attacking() -> void:
	var board := Board.new()
	var lazy := make_card(0, 1, ["crab"])
	board.place_card(P, 0, lazy)
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, lazy), 0, "0 d'attaque : pas d'attaque, pas de déplacement")
	var hidden_crab := make_card(1, 1, ["crab", "hidden"])
	board.place_card(P, 2, hidden_crab)
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, hidden_crab), 2, "planqué : pas d'attaque, pas de déplacement")


# --- Infirmier -----------------------------------------------------------------

func test_nurse_heals_both_neighbours_by_one() -> void:
	var board := Board.new()
	var left := make_card(0, 3)
	var right := make_card(0, 3)
	var far := make_card(0, 3)
	left.take_damage(2)
	right.take_damage(2)
	far.take_damage(2)
	board.place_card(P, 0, left)
	board.place_card(P, 1, make_card(0, 3, ["nurse"]))
	board.place_card(P, 2, right)
	board.place_card(P, 3, far)
	board.resolve_attacks(P)
	check_eq(left.health, 2, "voisine de gauche : +1")
	check_eq(right.health, 2, "voisine de droite : +1")
	check_eq(far.health, 1, "carte non voisine : rien")


func test_nurse_does_not_heal_beyond_starting_health() -> void:
	var board := Board.new()
	var neighbour := make_card(0, 3)
	board.place_card(P, 0, make_card(0, 3, ["nurse"]))
	board.place_card(P, 1, neighbour)
	board.resolve_attacks(P)
	check_eq(neighbour.health, 3, "déjà au maximum : reste à 3")


func test_nurse_heals_only_during_its_side_phase() -> void:
	var board := Board.new()
	var neighbour := make_card(0, 3)
	neighbour.take_damage(1)
	board.place_card(P, 0, make_card(0, 3, ["nurse"]))
	board.place_card(P, 1, neighbour)
	board.resolve_attacks(E)
	check_eq(neighbour.health, 2, "pas de soin pendant la phase de l'ennemi")
	board.resolve_attacks(P)
	check_eq(neighbour.health, 3, "soin pendant la phase de son camp")


func test_nurse_acts_in_left_to_right_order() -> void:
	# L'Infirmier (couloir 0) soigne avant que le couloir 1 agisse.
	var board := Board.new()
	var events: Array[String] = []
	board.card_healed.connect(func(_s: int, lane: int, _c: CardInstance, _a: int) -> void: events.append("soin %d" % lane))
	board.direct_damage.connect(func(_s: int, lane: int, _a: int) -> void: events.append("attaque %d" % lane))
	var hurt := make_card(1, 3)
	hurt.take_damage(1)
	board.place_card(P, 0, make_card(0, 3, ["nurse"]))
	board.place_card(P, 1, hurt)
	board.resolve_attacks(P)
	check_eq(events, ["soin 1", "attaque 1"] as Array[String], "soin du couloir 0, puis attaque du couloir 1")
