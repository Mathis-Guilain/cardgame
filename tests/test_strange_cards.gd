extends TestCase
## Tests des versions étranges du vieux monsieur (étape 4.3).

const TRASH: String = "res://data/cards/trash.tres"
const ERMINE: String = "res://data/cards/ermine.tres"
const KNIGHT: String = "res://data/cards/pan_knight.tres"
const OLD_MAN: String = "res://data/enemies/zone1_old_man.tres"
const E: int = Board.Side.ENEMY


func test_strange_copy_is_stronger_and_renamed() -> void:
	var knight := load(KNIGHT) as CardData
	var strange: CardData = StrangeCards.make(knight)
	check_eq([strange.attack, strange.health], [knight.attack + 1, knight.health + 1], "+1 ATK, +1 PV")
	check_eq(strange.display_name, "Chevalier sans visage", "nom inquiétant")
	check(strange.is_strange, "marquée étrange")
	check(strange.has_sigil(&"human_shield"), "garde ses sigils")
	check_eq(knight.attack, 1, "le modèle d'origine n'est pas modifié")
	check(not knight.is_strange, "l'original reste normal")


func test_strange_copy_without_name_gets_question_mark() -> void:
	var data := CardData.new()
	data.display_name = "Bidule"
	check_eq(StrangeCards.make(data).display_name, "Bidule ?", "nom par défaut")


func test_ermine_is_never_copied() -> void:
	var deck := DeckData.new()
	deck.cards = [load(ERMINE) as CardData]
	check(StrangeCards.pick(deck, RandomNumberGenerator.new()) == null, "seulement l'hermine : aucune copie")
	deck.cards.append(load(KNIGHT) as CardData)
	for i: int in 20:
		var copy: CardData = StrangeCards.pick(deck, RandomNumberGenerator.new())
		check(copy != null and copy.id == &"pan_knight", "toujours une copie du Chevalier, jamais de l'hermine")


func test_all_cards_with_strange_names() -> void:
	for path: String in ["goblin", "pan_knight", "little_mage", "clumsy_archer", "thief", "trainee_healer"]:
		var data := load("res://data/cards/%s.tres" % path) as CardData
		check(data.strange_name != "", "%s a un nom étrange" % data.display_name)


func test_old_man_places_strange_copy_of_player_card_on_turn_one() -> void:
	var deck := DeckData.new()
	for i: int in 10:
		deck.cards.append(load(KNIGHT) as CardData)
	var combat := Combat.new(deck, load(TRASH) as CardData, null, load(OLD_MAN) as EnemyPlan)
	combat.start()
	check_eq(combat.board.cards_of(E).size(), 3, "trois cartes au départ")
	combat.draw_turn()
	combat.end_turn()  # l'ennemi pose ses cartes du tour 1
	var strange: Array = combat.board.cards_of(E).filter(func(card: CardInstance) -> bool: return card.data.is_strange)
	check_eq(strange.size(), 1, "une carte étrange dès la fin du tour 1")
	if not strange.is_empty():
		check_eq(strange[0].data.display_name, "Chevalier sans visage", "copie d'une carte du joueur")


func test_strange_copy_remembers_its_original() -> void:
	var knight := load(KNIGHT) as CardData
	check(StrangeCards.make(knight).original == knight, "la copie connaît sa carte d'origine")


func test_end_turn_announces_its_steps() -> void:
	var deck := DeckData.new()
	for i: int in 10:
		deck.cards.append(load(KNIGHT) as CardData)
	var combat := Combat.new(deck, load(TRASH) as CardData)
	var steps: Array[int] = []
	combat.step_started.connect(func(step: int) -> void: steps.append(step))
	combat.start()
	combat.draw_turn()
	combat.end_turn()
	check_eq(steps, [Combat.Step.PLAYER_ATTACK, Combat.Step.ENEMY_TURN] as Array[int], "attaque du joueur puis tour de l'ennemi")


func test_strange_card_has_its_scary_drawing() -> void:
	var goblin := load("res://data/cards/goblin.tres") as CardData
	check(goblin.strange_art != null, "le Gobelin a un dessin étrange")
	check_eq(StrangeCards.make(goblin).art, goblin.strange_art, "la carte étrange le montre")
