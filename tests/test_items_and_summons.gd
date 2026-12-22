extends TestCase
## Sigils d'invocation (Invocateur, Parrain, Fêtard), Maladroit, et objets à usage unique.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"


func make_card(attack: int, health: int, sigil_ids: Array[String] = [], card_name: String = "Test") -> CardInstance:
	var data := CardData.new()
	data.id = StringName(card_name.to_snake_case())
	data.display_name = card_name
	data.attack = attack
	data.health = health
	for sigil_id: String in sigil_ids:
		data.sigils.append(load("res://data/sigils/%s.tres" % sigil_id) as SigilData)
	return CardInstance.new(data)


func item(id: String) -> ItemData:
	return load("res://data/items/%s.tres" % id) as ItemData


func make_combat() -> Combat:
	var deck := DeckData.new()
	for i: int in 12:
		deck.cards.append(load("res://data/cards/goblin.tres") as CardData)
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData)
	combat.start()
	return combat


func make_run() -> ZoneRun:
	return ZoneRun.new(load("res://data/zones/zone_1.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)


# --- Invocations ---------------------------------------------------------------

func test_summoner_puts_a_weak_copy_on_its_left() -> void:
	var board := Board.new()
	var card := make_card(3, 5, ["summoner", "ghost"], "Mage")
	board.place_card(P, 2, card)
	var mini: CardInstance = board.get_card(P, 1)
	check(mini != null, "une carte à gauche")
	check_eq([mini.attack, mini.health], [1, 2], "moitié des stats, arrondie en bas")
	check_eq(mini.sigils.size(), 0, "sans sigil")
	check(mini.is_token and mini.is_summoned, "elle ne rejoint pas le deck")


func test_summoner_needs_a_free_lane_on_its_left() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(2, 2, ["summoner"]))
	check_eq(board.cards_of(P).size(), 1, "tout à gauche : rien")
	var blocker := make_card(1, 1)
	board.place_card(P, 1, blocker)
	board.place_card(P, 2, make_card(2, 2, ["summoner"]))
	check_eq(board.get_card(P, 1), blocker, "couloir occupé : rien")


func test_godparent_helps_only_summoned_cards_of_its_side() -> void:
	var board := Board.new()
	board.place_card(P, 3, make_card(1, 3, ["godparent"]))
	board.place_card(P, 1, make_card(2, 2, ["summoner"]))
	board.place_card(E, 1, make_card(2, 2, ["summoner"]))
	check_eq(board.attack_of(P, 0), 2, "la carte invoquée : 1 + 1")
	check_eq(board.attack_of(P, 1), 2, "une carte posée ne gagne rien")
	check_eq(board.attack_of(E, 0), 1, "rien pour l'adversaire")
	board.destroy_card(P, 3)
	check_eq(board.attack_of(P, 0), 1, "sans Parrain, le bonus s'en va")


func test_partygoer_grows_with_each_summon() -> void:
	var board := Board.new()
	var pinata := make_card(1, 3, ["partygoer"])
	board.place_card(P, 3, pinata)
	board.place_card(P, 2, make_card(1, 1))
	check_eq(pinata.attack, 1, "une carte posée ne compte pas")
	board.place_card(P, 1, make_card(2, 2, ["summoner"]))
	check_eq(pinata.attack, 2, "une invocation : +1")
	board.place_card(E, 1, make_card(2, 2, ["summoner"]))
	check_eq(pinata.attack, 2, "les invocations adverses ne comptent pas")


func test_daddys_boy_counts_as_a_summon() -> void:
	var board := Board.new()
	var pinata := make_card(1, 3, ["partygoer"])
	board.place_card(P, 3, pinata)
	board.place_card(P, 0, make_card(2, 3, ["daddys_boy"]))
	board.destroy_card(P, 0)
	check(board.get_card(P, 0) != null and board.get_card(P, 0).is_summoned, "le fils est invoqué")
	check_eq(pinata.attack, 2, "le Fêtard le compte")


# --- Maladroit -----------------------------------------------------------------

func test_clumsy_pushes_the_cards_on_its_way() -> void:
	var board := Board.new()
	var clumsy := make_card(1, 1, ["clumsy"])
	var next := make_card(1, 1)
	board.place_card(P, 0, clumsy)
	board.place_card(P, 1, next)
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, clumsy), 1, "il avance")
	check_eq(board.lane_of(P, next), 2, "la voisine est poussée")
	check_eq(board.balance.value, 2, "la voisine poussée attaque quand même, une seule fois")


func test_clumsy_is_blocked_by_the_edge() -> void:
	var board := Board.new()
	var clumsy := make_card(1, 1, ["clumsy"])
	board.place_card(P, 1, clumsy)
	board.place_card(P, 2, make_card(1, 1))
	board.place_card(P, 3, make_card(1, 1))
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, clumsy), 1, "file jusqu'au bord : personne ne bouge")


func test_clumsy_does_not_push_a_toolbox() -> void:
	var board := Board.new()
	var clumsy := make_card(1, 1, ["clumsy"])
	board.place_card(P, 0, clumsy)
	board.place_card(P, 1, CardInstance.new(load("res://data/cards/toolbox.tres") as CardData))
	board.resolve_attacks(P)
	check_eq(board.lane_of(P, clumsy), 0, "un obstacle ne se pousse pas")


# --- Objets --------------------------------------------------------------------

func test_every_item_has_an_effect() -> void:
	for file: String in DirAccess.get_files_at("res://data/items"):
		var data := load("res://data/items/" + file) as ItemData
		check(data != null and Item.create(data) != null, "%s a un effet" % file)
		check_eq(String(data.id), file.get_basename(), "l'id est le nom du fichier")


func test_scissors_destroy_an_enemy_card() -> void:
	var combat := make_combat()
	var victim := make_card(1, 9)
	combat.board.place_card(E, 1, victim)
	combat.board.place_card(P, 1, make_card(1, 1))
	combat.board.place_card(E, 2, CardInstance.new(load("res://data/cards/toolbox.tres") as CardData))
	check(not combat.use_item(item("scissors")), "il faut une cible")
	check(not combat.use_item(item("scissors"), P, 1), "pas ses propres cartes")
	check(not combat.use_item(item("scissors"), E, 2), "pas un obstacle")
	check(combat.use_item(item("scissors"), E, 1), "une carte ennemie")
	check(combat.board.is_lane_free(E, 1), "elle est détruite")


func test_trash_bag_and_big_candy() -> void:
	var combat := make_combat()
	var before: int = combat.player_cards.hand.size()
	check(combat.use_item(item("trash_bag")), "le sac s'utilise")
	check_eq(combat.player_cards.hand.size(), before + 2, "2 Ordures en main")
	check(combat.use_item(item("big_candy")), "le bonbon s'utilise")
	check_eq(combat.board.balance.value, 2, "2 points")
	combat.board.balance.add_player_damage(9)
	combat._check_end()
	check(not combat.use_item(item("big_candy")), "plus rien après la fin du combat")


func test_items_are_bought_and_limited_to_three() -> void:
	var run := make_run()
	run.money = 20
	run._open_shop()
	check(run.item_offer != null, "la boutique propose un objet")
	var price: int = run.item_offer.price
	check(run.buy_item(), "achat")
	check_eq([run.items.size(), run.money], [1, 20 - price], "l'objet est à nous, l'argent est dépensé")
	check(not run.buy_item(), "un seul par visite")
	run.items = [item("scissors"), item("scissors"), item("scissors")] as Array[ItemData]
	run.item_offer = item("big_candy")
	check(not run.buy_item(), "pas plus de 3")


func test_chest_sometimes_offers_an_item() -> void:
	var run := make_run()
	var with_item: int = 0
	for i: int in 200:
		run._open_chest()
		check_eq(run.chest_offer.size() + (1 if run.item_offer != null else 0), 3, "toujours 3 choix")
		with_item += 1 if run.item_offer != null else 0
	check(with_item > 40 and with_item < 120, "parfois un objet (%d sur 200)" % with_item)
	while run.item_offer == null:
		run._open_chest()
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.CHEST, "on ne part pas sans choisir")
	check(run.take_chest_item(), "on prend l'objet")
	check(not run.take_chest_card(run.chest_offer[0]), "une seule chose par coffre")
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "puis on repart")


func test_used_items_come_back_when_the_fight_restarts() -> void:
	var run := make_run()
	run.items = [item("scissors"), item("big_candy")] as Array[ItemData]
	var combat: Combat = run.create_combat(load(TRASH_CARD) as CardData)
	combat.start()
	run.spend_item(item("big_candy"))
	check_eq(run.items.size(), 1, "utilisé")
	var saved: ZoneRun = SaveGame.from_dict(SaveGame.to_dict(run, {}))
	check_eq(saved.items.size(), 2, "partie quittée en plein combat : il revient")
	combat.board.balance.add_enemy_damage(9)
	combat._check_end()
	run.finish_combat(combat)
	check_eq(run.items.size(), 2, "défaite en zone 1, sans pénalité : il revient")
	combat = run.create_combat(load(TRASH_CARD) as CardData)
	combat.start()
	run.spend_item(item("big_candy"))
	combat.board.balance.add_player_damage(9)
	combat._check_end()
	run.finish_combat(combat)
	check_eq([run.items.size(), run.items_used.size()], [1, 0], "victoire : il est perdu pour de bon")


# --- Dessin du joueur ----------------------------------------------------------

func test_a_drawing_is_saved_with_the_created_card() -> void:
	var run := make_run()
	var image := Image.create(30, 20, false, Image.FORMAT_RGB8)
	image.fill(Color.RED)
	run.stage = ZoneRun.Stage.CARD_CREATION
	run.roll_creation_offers()
	var card: CardData = run.create_card(run.creation_offers[0][0], run.creation_offers[1][0], run.creation_offers[2][0], "Bob", Drawing.from_image(image))
	check(card.art != null, "la carte a son dessin")
	var saved: ZoneRun = SaveGame.from_dict(SaveGame.to_dict(run, {}))
	check(saved.deck[-1].art != null, "il revient avec la sauvegarde")
	check_eq(Drawing.to_text(saved.deck[-1].art), Drawing.to_text(card.art), "c'est le même dessin")


func test_magician_summons_a_rabbit() -> void:
	var board := Board.new()
	board.place_card(P, 1, CardInstance.new(load("res://data/cards/birthday_magician.tres") as CardData))
	var rabbit: CardInstance = board.get_card(P, 0)
	check(rabbit != null and rabbit.data.id == &"rabbit", "un lapin à sa gauche")
	check(rabbit.is_token and rabbit.is_summoned, "invoqué : il ne rejoint pas le deck")
