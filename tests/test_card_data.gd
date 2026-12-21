extends TestCase
## Vérifie que les cartes de data/cards/ se chargent et correspondent à GAME_DESIGN.md.

const CARDS_DIR: String = "res://data/cards"

## Valeurs attendues, recopiées du tableau de GAME_DESIGN.md (section 3).
## id : [nom affiché, attaque, PV, coût en sacrifices, sigil ou &""]
const EXPECTED: Dictionary = {
	&"pan_knight": ["Chevalier à la casserole", 1, 3, 0, &"human_shield"],
	&"little_mage": ["Petit mage", 2, 1, 1, &""],
	&"clumsy_archer": ["Archer maladroit", 2, 1, 1, &"clumsy"],
	&"thief": ["Voleur", 1, 2, 1, &"hidden"],
	&"trainee_healer": ["Soigneur stagiaire", 0, 3, 0, &"nurse"],
	&"goblin": ["Gobelin", 1, 1, 0, &""],
	&"trash": ["Ordure", 0, 1, 0, &""],
}


func test_every_card_file_loads_as_card_data() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(CARDS_DIR)
	check(files.size() > 0, "aucune carte trouvée dans data/cards")
	for file_name: String in files:
		if not file_name.ends_with(".tres"):
			continue
		var card: CardData = load(CARDS_DIR.path_join(file_name)) as CardData
		check(card != null, "%s n'est pas une CardData" % file_name)
		if card == null:
			continue
		check_eq(String(card.id), file_name.get_basename(), "%s : l'id doit être le nom du fichier" % file_name)
		check(card.health >= 1, "%s : une carte doit avoir au moins 1 PV" % file_name)
		for sigil: SigilData in card.sigils:
			check(sigil != null and sigil.id != &"", "%s : sigil vide ou sans id" % file_name)


func test_base_cards_match_game_design() -> void:
	for card_id: StringName in EXPECTED:
		var card: CardData = load(CARDS_DIR.path_join(String(card_id) + ".tres")) as CardData
		check(card != null, "carte manquante : %s" % card_id)
		if card == null:
			continue
		var expected: Array = EXPECTED[card_id]
		check_eq(card.display_name, expected[0], "%s : nom" % card_id)
		check_eq(card.attack, expected[1], "%s : attaque" % card_id)
		check_eq(card.health, expected[2], "%s : PV" % card_id)
		check_eq(card.sacrifice_cost, expected[3], "%s : coût" % card_id)
		var sigil_id: StringName = expected[4]
		if sigil_id == &"":
			check_eq(card.sigils.size(), 0, "%s : ne doit pas avoir de sigil" % card_id)
		else:
			check_eq(card.sigils.size(), 1, "%s : nombre de sigils" % card_id)
			check(card.has_sigil(sigil_id), "%s : doit avoir le sigil %s" % [card_id, sigil_id])


func test_has_sigil_is_false_for_missing_sigil() -> void:
	var goblin: CardData = load(CARDS_DIR.path_join("goblin.tres")) as CardData
	check(not goblin.has_sigil(&"crab"), "le Gobelin ne doit pas avoir Crabe")
