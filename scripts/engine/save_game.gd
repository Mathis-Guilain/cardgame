class_name SaveGame
extends RefCounted
## Sauvegarde de la partie en cours (GAME_DESIGN.md, « Sauvegarde ») : une seule
## partie, dans un fichier JSON. Aucun affichage ici.
##
## On sauvegarde le parcours de la zone (ZoneRun) et quelques drapeaux de l'histoire,
## jamais le combat en cours : au retour, le combat recommence depuis le début.
##
## Les cartes et les sigils venant d'un fichier .tres sont enregistrés par leur
## chemin ; les cartes modifiées (améliorées, greffées, créées) en entier.

## Cartes qui n'existent plus : elles sortent aussi des anciennes sauvegardes (l'Esquimau,
## Mathis, 11e partie).
const RETIRED_CARDS: Array[String] = ["popsicle"]

const DEFAULT_PATH: String = "user://save.json"
const VERSION: int = 1


## Écrit la partie dans `path`. Rend vrai si tout s'est bien passé.
static func write(run: ZoneRun, flags: Dictionary, path: String = DEFAULT_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Sauvegarde impossible : %s" % path)
		return false
	file.store_string(JSON.stringify(to_dict(run, flags), "\t"))
	file.close()
	return true


static func exists(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func erase(path: String = DEFAULT_PATH) -> void:
	if exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Lit la sauvegarde : { "run": ZoneRun, "flags": Dictionary }, ou {} si elle
## n'existe pas ou est illisible.
static func read(path: String = DEFAULT_PATH) -> Dictionary:
	if not exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary or int((data as Dictionary).get("version", 0)) != VERSION:
		push_warning("Sauvegarde illisible : %s" % path)
		return {}
	var run: ZoneRun = from_dict(data as Dictionary)
	if run == null:
		return {}
	return { "run": run, "flags": (data as Dictionary).get("flags", {}) }


# --- Partie ↔ dictionnaire ----------------------------------------------------

static func to_dict(run: ZoneRun, flags: Dictionary) -> Dictionary:
	return {
		"version": VERSION,
		"flags": flags,
		"zone": run.zone.resource_path,
		"deck": _cards_to_list(run.deck),
		"money": run.money,
		"stage": run.stage,
		"encounter_index": run.encounter_index,
		"defeats_on_current": run.defeats_on_current,
		"gained_this_zone": _deck_indices(run.deck, run.gained_this_zone),
		"starter_cards": _cards_to_list(run.starter_cards),
		"zone_defeats": run.zone_defeats,
		"on_shortcut": run.on_shortcut,
		"last_defeat_money_lost": run.last_defeat_money_lost,
		"last_defeat_cards_lost": _cards_to_list(run.last_defeat_cards_lost),
		"last_defeat_cards_added": _cards_to_list(run.last_defeat_cards_added),
		"creation_offers": run.creation_offers.duplicate(true),
		"event_choices": run.event_choices.duplicate(),
		"shop_offer": _cards_to_list(run.shop_offer),
		"removed_this_visit": run.removed_this_visit,
		"golden_trash_bought_this_visit": run.golden_trash_bought_this_visit,
		"chest_offer": _cards_to_list(run.chest_offer),
		"chest_taken": _card_to_dict(run.chest_taken) if run.chest_taken != null else null,
		"grafted_this_visit": run.grafted_this_visit,
		"upgraded_this_visit": run.upgraded_this_visit,
		"offered_events": run.offered_events.duplicate(),
		"ally_joined": run.ally_joined,
		"ally_met": run.ally_met,
		# Un combat interrompu recommence : les objets utilisés pendant ce combat reviennent.
		"items": _item_paths(run.items + run.items_used if run.stage == ZoneRun.Stage.COMBAT else run.items),
		"item_offer": run.item_offer.resource_path if run.item_offer != null else "",
		"chest_item_taken": run.chest_item_taken,
		"left_behind": _cards_to_list(run.left_behind),
		"on_betrayal": run.on_betrayal,
		"betrayal_won": run.betrayal_won,
		"on_projection": run.on_projection,
		"lost_cards": _cards_to_list(run.lost_cards),
		"on_child": run.on_child,
		"child_spared": run.child_spared,
	}


static func from_dict(data: Dictionary) -> ZoneRun:
	var zone := load(str(data.get("zone", ""))) as ZoneData
	if zone == null:
		return null
	var run := ZoneRun.new(zone, DeckData.new())
	run.deck = _cards_from_list(data.get("deck", []))
	run.money = int(data.get("money", 0))
	run.stage = int(data.get("stage", ZoneRun.Stage.COMBAT))
	run.encounter_index = int(data.get("encounter_index", 0))
	run.defeats_on_current = int(data.get("defeats_on_current", 0))
	run.gained_this_zone.clear()
	# Une carte retirée du jeu a pu disparaître de la liste : on compte sur la liste écrite.
	var written: Array = data.get("deck", []) if data.get("deck", []) is Array else []
	for index: Variant in data.get("gained_this_zone", []):
		if int(index) >= 0 and int(index) < written.size():
			var before: int = _cards_from_list(written.slice(0, int(index))).size()
			if _cards_from_list([written[int(index)]]).size() == 1:
				run.gained_this_zone.append(run.deck[before])
	run.starter_cards = _cards_from_list(data.get("starter_cards", []))
	run.zone_defeats = int(data.get("zone_defeats", 0))
	run.on_shortcut = bool(data.get("on_shortcut", false))
	run.last_defeat_money_lost = int(data.get("last_defeat_money_lost", 0))
	run.last_defeat_cards_lost = _cards_from_list(data.get("last_defeat_cards_lost", []))
	run.last_defeat_cards_added = _cards_from_list(data.get("last_defeat_cards_added", []))
	for offer: Variant in data.get("creation_offers", []):
		run.creation_offers.append(_ints(offer))
	if run.stage == ZoneRun.Stage.CARD_CREATION and run.creation_offers.size() != 3:
		run.roll_creation_offers()  # ancienne sauvegarde
	run.event_choices = _ints(data.get("event_choices", []))
	run.shop_offer = _cards_from_list(data.get("shop_offer", []))
	run.removed_this_visit = bool(data.get("removed_this_visit", false))
	run.golden_trash_bought_this_visit = bool(data.get("golden_trash_bought_this_visit", false))
	run.chest_offer = _cards_from_list(data.get("chest_offer", []))
	var taken: Variant = data.get("chest_taken", null)
	run.chest_taken = _card_from_dict(taken as Dictionary) if taken is Dictionary else null
	run.grafted_this_visit = bool(data.get("grafted_this_visit", false))
	run.upgraded_this_visit = bool(data.get("upgraded_this_visit", false))
	run.offered_events = _ints(data.get("offered_events", []))
	run.ally_joined = bool(data.get("ally_joined", false))
	run.ally_met = bool(data.get("ally_met", false))
	run.items = _items_from_paths(data.get("items", []))
	var offered: Array[ItemData] = _items_from_paths([data.get("item_offer", "")])
	run.item_offer = null if offered.is_empty() else offered[0]
	run.chest_item_taken = bool(data.get("chest_item_taken", false))
	run.left_behind = _cards_from_list(data.get("left_behind", []))
	run.on_betrayal = bool(data.get("on_betrayal", false))
	run.betrayal_won = bool(data.get("betrayal_won", false))
	run.on_projection = bool(data.get("on_projection", false))
	run.lost_cards = _cards_from_list(data.get("lost_cards", []))
	run.on_child = bool(data.get("on_child", false))
	run.child_spared = bool(data.get("child_spared", false))
	if run.stage == ZoneRun.Stage.ALLY and zone.ally_card == null:
		run.skip_ally()  # sauvegarde d'avant : cette zone n'a plus d'allié
	return run


# --- Cartes -------------------------------------------------------------------

static func _card_to_dict(card: CardData) -> Dictionary:
	if card.resource_path != "":
		return { "path": card.resource_path }
	return {
		"id": String(card.id),
		"display_name": card.display_name,
		"attack": card.attack,
		"health": card.health,
		"sacrifice_cost": card.sacrifice_cost,
		"sigils": _sigil_paths(card.sigils),
		"grafted_sigils": _sigil_paths(card.grafted_sigils),
		"can_be_sacrificed": card.can_be_sacrificed,
		"is_permanent": card.is_permanent,
		"weak_name": card.weak_name,
		"price": card.price,
		"strange_name": card.strange_name,
		"attack_bonus": card.attack_bonus,
		"health_bonus": card.health_bonus,
		"is_created": card.is_created,
		"weak_art": card.weak_art.resource_path if card.weak_art != null else "",
		"art": card.art.resource_path if card.art != null else "",
		# Ce qui ne change jamais est relu dans le modèle de la carte.
		"model": _model_path(card),
		"drawing": Drawing.to_text(card.art),
	}


static func _card_from_dict(data: Dictionary) -> CardData:
	if data.has("path"):
		return load(str(data["path"])) as CardData if ResourceLoader.exists(str(data["path"])) else null
	if str(data.get("id", "")) in RETIRED_CARDS:
		return null
	var card := CardData.new()
	card.id = StringName(str(data.get("id", "")))
	card.display_name = str(data.get("display_name", ""))
	card.attack = int(data.get("attack", 0))
	card.health = int(data.get("health", 1))
	card.sacrifice_cost = int(data.get("sacrifice_cost", 0))
	card.sigils = _sigils_from_paths(data.get("sigils", []))
	card.grafted_sigils = _sigils_from_paths(data.get("grafted_sigils", []))
	card.can_be_sacrificed = bool(data.get("can_be_sacrificed", true))
	card.is_permanent = bool(data.get("is_permanent", false))
	card.weak_name = str(data.get("weak_name", ""))
	if card.id == &"ermine" and not data.has("is_permanent"):
		# Ancienne sauvegarde : l'hermine était « insacrifiable » même en combat.
		card.is_permanent = true
		card.can_be_sacrificed = true
	card.price = int(data.get("price", 0))
	card.strange_name = str(data.get("strange_name", ""))
	card.attack_bonus = int(data.get("attack_bonus", 0))
	card.health_bonus = int(data.get("health_bonus", 0))
	card.is_created = bool(data.get("is_created", false))
	var art_path: String = str(data.get("art", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		card.art = load(art_path) as Texture2D
	elif str(data.get("drawing", "")) != "":
		card.art = Drawing.from_text(str(data["drawing"]))
	elif card.id != &"created" and ResourceLoader.exists("res://data/cards/%s.tres" % card.id):
		# Ancienne sauvegarde, d'avant les dessins.
		card.art = (load("res://data/cards/%s.tres" % card.id) as CardData).art
	var weak_art_path: String = str(data.get("weak_art", ""))
	if weak_art_path != "" and ResourceLoader.exists(weak_art_path):
		card.weak_art = load(weak_art_path) as Texture2D
	var model_path: String = str(data.get("model", _model_path(card)))
	if model_path != "" and ResourceLoader.exists(model_path):
		var model := load(model_path) as CardData
		card.strange_art = model.strange_art
		card.summoned_card = model.summoned_card
		card.sacrifice_lines = model.sacrifice_lines
		card.upgrade_lines = model.upgrade_lines
		card.farewell_lines = model.farewell_lines
		card.placed_lines = model.placed_lines
		card.hurt_lines = model.hurt_lines
		card.death_lines = model.death_lines
		card.return_lines = model.return_lines
		card.boss_lines = model.boss_lines
		card.instrument = model.instrument
	return card


## Le fichier dont vient une carte améliorée ou greffée ("" pour une carte créée).
static func _model_path(card: CardData) -> String:
	var path: String = "res://data/cards/%s.tres" % card.id
	return path if not card.is_created and ResourceLoader.exists(path) else ""


static func _item_paths(items: Array[ItemData]) -> Array:
	return items.map(func(item: ItemData) -> String: return item.resource_path)


static func _items_from_paths(paths: Variant) -> Array[ItemData]:
	var items: Array[ItemData] = []
	if paths is Array:
		for path: Variant in paths:
			if str(path) != "" and ResourceLoader.exists(str(path)):
				items.append(load(str(path)) as ItemData)
	return items


static func _cards_to_list(cards: Array[CardData]) -> Array:
	var list: Array = []
	for card: CardData in cards:
		list.append(_card_to_dict(card))
	return list


static func _cards_from_list(list: Variant) -> Array[CardData]:
	var cards: Array[CardData] = []
	if list is Array:
		for entry: Variant in list:
			if entry is Dictionary:
				var card: CardData = _card_from_dict(entry as Dictionary)
				if card != null:
					cards.append(card)
	return cards


static func _sigil_paths(sigils: Array[SigilData]) -> Array:
	var paths: Array = []
	for sigil: SigilData in sigils:
		if sigil != null:
			paths.append(sigil.resource_path)
	return paths


static func _sigils_from_paths(paths: Variant) -> Array[SigilData]:
	var sigils: Array[SigilData] = []
	if paths is Array:
		for path: Variant in paths:
			var sigil := load(str(path)) as SigilData
			if sigil != null:
				sigils.append(sigil)
	return sigils


## Position de chaque carte de `cards` dans `deck` (chaque position une seule fois :
## deux Gobelins gagnés = deux positions différentes).
static func _deck_indices(deck: Array[CardData], cards: Array[CardData]) -> Array:
	var used: Array[int] = []
	for card: CardData in cards:
		for i: int in deck.size():
			if deck[i] == card and not used.has(i):
				used.append(i)
				break
	return used


static func _ints(list: Variant) -> Array[int]:
	var values: Array[int] = []
	if list is Array:
		for value: Variant in list:
			values.append(int(value))
	return values
