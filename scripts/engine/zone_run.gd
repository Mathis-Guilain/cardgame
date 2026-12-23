class_name ZoneRun
extends RefCounted
## Le parcours d'une zone : combats normaux, un événement entre deux combats, mini-boss.
##
## (GAME_DESIGN.md, sections 5 et 7) :
##   combat → choix de 2 événements (boutique, coffre, autel, amélioration) → combat…
##   → mini-boss (zone 1 : le vieux monsieur)
##   Victoire : +bonbons (seulement l'écart au-delà de 7, voir money_earned()).
##   Défaite en zone 1 : aucune pénalité, on rejoue le même combat.
##   Défaite dans les zones 2 à 6 (zone.defeat_resets_zone, section 6) : retour au
##   début de la zone, les cartes gagnées dans la zone partent, −50 % d'argent,
##   deck complété jusqu'à 10 cartes avec des cartes de départ. Puis événement
##   spécial : création d'une carte (ATK d'une carte, PV d'une autre, sigils d'une
##   troisième), que le joueur nomme et garde toujours. À partir de la 3e défaite
##   dans la zone, l'hermine propose un raccourci : coffre, autel, puis le mini-boss.
##   Victoire contre le mini-boss : la carte de récompense (l'hermine) rejoint le deck.
##   Allié de la zone (Sergent Boulon) : il rejoint le deck après le combat 4.
##   Après le mini-boss (zones 2 à 6), le joueur garde un des ennemis de la zone.
##   Trahison (zone 5) : scène (BETRAYAL) → combat bonus → adieux (FAREWELL) → combat 1.
##   Sacrifice (zone 6), après le choix de la carte : scène (PROJECTION) → combat écrit
##   d'avance → sacrifice (SACRIFICE) → fin de la zone.
##   Vide blanc (zone 7) : dialogue (ARRIVAL) → 2 combats, avec l'autel ou l'amélioration après
##   chacun → boss final → il sort l'enfant (CHILD) → combat → fin (ENDING). Ni argent, ni pénalité.
##
## Zones 2 à 6 (section 5) : entre deux combats, le joueur choisit entre 2 événements
## (pour l'instant seule la boutique existe). 7 lumières montrent la progression.
##
## Aucun affichage ici : l'interface appelle ces fonctions et écoute les signaux.

signal stage_changed(stage: int)
signal money_changed(money: int)

enum Stage { COMBAT, ZONE_DONE, EVENT_CHOICE, SHOP, CHEST, ALTAR, UPGRADE, CARD_CREATION, SHORTCUT_OFFER, ALLY, BOSS_CHOICE, BETRAYAL, FAREWELL, PROJECTION, SACRIFICE, ARRIVAL, CHILD, ENDING, COMPANION }
## Améliorations au maximum par carte, ATK et PV ensemble (Mathis, 10e partie).
const MAX_UPGRADES: int = 4

enum UpgradeStat { ATTACK, HEALTH }

## Événements possibles entre deux combats (zones 2 à 6).
enum EventType { SHOP, CHEST, ALTAR, UPGRADE }

## Événements déjà codés. Les autres arriveront dans la suite de l'étape 5.
const IMPLEMENTED_EVENTS: Array[int] = [EventType.SHOP, EventType.CHEST, EventType.ALTAR, EventType.UPGRADE]
## Événements proposés au moins une fois avant le mini-boss.
const GUARANTEED_EVENTS: Array[int] = [EventType.ALTAR, EventType.UPGRADE]

## Après une défaite avec pénalités, le deck est complété jusqu'à ce nombre de cartes.
const DECK_MINIMUM: int = 10

## À partir de ce nombre de défaites dans la zone, l'hermine propose le raccourci.
const SHORTCUT_DEFEATS: int = 3

## Longueur maximum du nom d'une carte créée.
const NAME_MAX_LENGTH: int = 20

## Création de carte : nombre de cartes du deck proposées pour chaque choix.
const CREATION_OFFER_SIZE: int = 3

## Nombre maximum de sigils sur une carte (autel).
const MAX_SIGILS: int = 3

## Nombre maximum d'objets posés sur la table.
const MAX_ITEMS: int = 3

## Une chance sur... qu'un coffre propose un objet à la place d'une carte.
const CHEST_ITEM_CHANCE: float = 0.4

## Nombre d'événements proposés au choix.
const EVENT_CHOICE_SIZE: int = 2

var zone: ZoneData
var rng: RandomNumberGenerator

## Cartes du joueur (sa collection). Modifiée par les événements et les récompenses.
var deck: Array[CardData] = []
var money: int = 0
var stage: int = Stage.COMBAT

## Numéro du combat en cours : 0..encounters.size()-1, puis encounters.size() = mini-boss.
var encounter_index: int = 0

## Nombre de défaites sur le combat en cours (pour varier les répliques).
var defeats_on_current: int = 0

## Cartes gagnées dans cette zone (achetées, coffre, Ordure dorée) : elles partent
## en cas de défaite avec pénalités.
var gained_this_zone: Array[CardData] = []
## Cartes du deck de départ : on y pioche pour compléter le deck après une défaite.
var starter_cards: Array[CardData] = []
## Nombre de défaites avec pénalités dans cette zone.
var zone_defeats: int = 0
## Vrai pendant le raccourci (coffre puis autel, avant le mini-boss).
var on_shortcut: bool = false
## Ce que la dernière défaite a coûté (pour l'affichage).
var last_defeat_money_lost: int = 0
var last_defeat_cards_lost: Array[CardData] = []
var last_defeat_cards_added: Array[CardData] = []
## Création de carte : numéros (dans `deck`) des cartes proposées pour l'attaque,
## les PV et les sigils, tirées au hasard après la défaite.
var creation_offers: Array[Array] = []


## Événements proposés au choix (EventType).
var event_choices: Array[int] = []

## Boutique : cartes encore en vente pendant la visite en cours.
var shop_offer: Array[CardData] = []
## Services déjà utilisés pendant cette visite (une fois chacun, provisoire).
var removed_this_visit: bool = false
var golden_trash_bought_this_visit: bool = false

## Coffre : les 3 cartes proposées, et celle que le joueur a gardée (null avant son choix).
var chest_offer: Array[CardData] = []
var chest_taken: CardData = null

## Objets à usage unique du joueur (MAX_ITEMS au plus), et ceux déjà utilisés dans le
## combat en cours : ils reviennent si ce combat recommence sans pénalité.
var items: Array[ItemData] = []
var items_used: Array[ItemData] = []
## Objet proposé par la boutique ou le coffre en ce moment (null : aucun).
var item_offer: ItemData = null
## Coffre : vrai si le joueur a gardé l'objet au lieu d'une carte.
var chest_item_taken: bool = false

## Autel : vrai une fois la greffe faite pendant cette visite (une seule, gratuite).
var grafted_this_visit: bool = false

## Amélioration : vrai une fois l'amélioration faite pendant cette visite.
var upgraded_this_visit: bool = false

## Événements déjà proposés dans cette zone (pour la garantie avant le boss).
var offered_events: Array[int] = []

## Allié de la zone : vrai s'il a rejoint le deck depuis la dernière défaite, et vrai
## si le joueur l'a déjà rencontré (il s'en souvient quand il revient).
var ally_joined: bool = false
var ally_met: bool = false

## Ennemis que le joueur n'a pas choisis après un mini-boss : ils reviendront
## corrompus dans la zone suivante.
var left_behind: Array[CardData] = []

## Trahison : vrai pendant le combat bonus contre la carte qui a quitté le deck, puis le
## résultat de ce combat (pour la scène d'adieux).
var on_betrayal: bool = false
var betrayal_won: bool = false

## Vrai pendant le combat contre la projection du vieux monsieur (zone 6).
var on_projection: bool = false

## Cartes perdues en route : sacrifiées à l'autel, jetées, ou reprises après une défaite.
## Avec `left_behind`, ce sont elles qu'on retrouve dans le vide blanc.
var lost_cards: Array[CardData] = []

## Vrai pendant le combat contre la carte de l'enfant, puis ce que le joueur en a fait.
var on_child: bool = false
var child_spared: bool = false


func _init(zone_data: ZoneData, starting_deck: DeckData, random: RandomNumberGenerator = null) -> void:
	zone = zone_data
	rng = random if random != null else RandomNumberGenerator.new()
	deck = starting_deck.cards.duplicate()
	starter_cards = deck.duplicate()


func is_boss_fight() -> bool:
	return encounter_index >= zone.encounters.size()


## Phrase d'ouverture de l'adversaire du combat en cours ("" s'il ne dit rien).
## Un visiteur qui revient dans la zone dit sa phrase suivante.
func opening_line() -> String:
	var enemy: EnemyPlan = current_enemy()
	if enemy == null or enemy.opening_lines.is_empty():
		return ""
	var already_met: int = zone.encounters.slice(0, encounter_index).count(enemy)
	return enemy.opening_lines[mini(already_met, enemy.opening_lines.size() - 1)]


## Plan de l'adversaire du combat en cours.
func current_enemy() -> EnemyPlan:
	if on_betrayal:
		return zone.traitor_plan
	if on_projection:
		return zone.projection_plan
	if on_child:
		return zone.child_plan
	return zone.boss if is_boss_fight() else zone.encounters[encounter_index]


## Crée le combat en cours (pas encore démarré : appeler start()).
func create_combat(trash_card: CardData) -> Combat:
	var combat_deck := DeckData.new()
	combat_deck.cards = deck.duplicate()
	var combat := Combat.new(combat_deck, trash_card, rng, current_enemy())
	combat.start_obstacle = zone.start_obstacle
	combat.fertile_cells = zone.fertile_cells
	combat.frost_cells = zone.frost_cells
	combat.echo_lanes = 0 if on_betrayal else zone.echo_lanes
	combat.disc_every = 0 if on_projection else zone.disc_every
	combat.left_behind = left_behind.slice(-2)  # les deux refusées de la zone d'avant
	if zone.recalls_lost_cards:
		combat.left_behind = recalled_cards(encounter_index)
		combat.left_behind_once = true
	return combat


## À appeler quand le combat en cours est terminé.
func finish_combat(combat: Combat) -> void:
	if stage != Stage.COMBAT or combat.phase != Combat.Phase.ENDED:
		return
	if on_betrayal:
		# Ni argent ni pénalité, gagné ou perdu, et les objets utilisés reviennent.
		on_betrayal = false
		betrayal_won = combat.outcome == Balance.Outcome.PLAYER_WON
		give_back_items()
		_set_stage(Stage.FAREWELL)
		return
	if on_projection:
		# Ce combat n'a pas de gagnant : la scène continue, et les objets reviennent.
		on_projection = false
		give_back_items()
		_set_stage(Stage.SACRIFICE)
		return
	if on_child:
		on_child = false
		child_spared = combat.spared
		_set_stage(Stage.ENDING)
		return
	if combat.outcome != Balance.Outcome.PLAYER_WON:
		defeats_on_current += 1
		if zone.defeat_resets_zone:
			items_used.clear()
			_apply_defeat_penalties()
			_set_stage(Stage.CARD_CREATION)
			return
		give_back_items()
		stage_changed.emit(stage)  # zone 1 : même combat, on recommence
		return
	defeats_on_current = 0
	items_used.clear()
	if not zone.is_empty_place:
		_add_money(zone.win_bonus + combat.money_earned())
	if is_boss_fight():
		if zone.reward_card != null:
			deck.append(zone.reward_card)
		if zone.child_plan != null:
			_set_stage(Stage.CHILD)
			return
		_set_stage(Stage.ZONE_DONE if zone.boss_choice_cards.is_empty() else Stage.BOSS_CHOICE)
		return
	if _ally_is_waiting() and encounter_index + 1 >= zone.ally_after:
		_set_stage(Stage.ALLY)
		return
	_open_event_choice()


# --- Vide blanc (zone 7) -----------------------------------------------------------

## Les cartes que le joueur retrouve au combat `index` : tout ce qu'il a perdu ou laissé, les
## plus récentes d'abord, partagé entre les combats de la zone.
func recalled_cards(index: int) -> Array[CardData]:
	var fights: int = maxi(zone.encounters.size(), 1)
	var mine: Array[CardData] = []
	for i: int in maxi(lost_cards.size(), left_behind.size()):  # un peu des deux
		if i % fights != index:
			continue
		if i < lost_cards.size():
			mine.append(lost_cards[-1 - i])
		if i < left_behind.size():
			mine.append(left_behind[-1 - i])
	return mine


## Le dialogue d'arrivée est fini : premier combat.
func end_arrival() -> bool:
	if stage != Stage.ARRIVAL:
		return false
	_set_stage(Stage.COMBAT)
	return true


## Il a sorti sa dernière carte.
func start_child_fight() -> bool:
	if stage != Stage.CHILD:
		return false
	on_child = true
	_set_stage(Stage.COMBAT)
	return true


## Retient une carte qui quitte le deck pour de bon.
func _remember_lost(card: CardData) -> void:
	if zone.golden_trash_card == null or card.id != zone.golden_trash_card.id:
		lost_cards.append(card)


# --- Objets --------------------------------------------------------------------

func has_room_for_item() -> bool:
	return items.size() < MAX_ITEMS


## L'objet vient d'être utilisé pendant un combat.
func spend_item(item: ItemData) -> bool:
	if not items.has(item):
		return false
	items.erase(item)
	items_used.append(item)
	return true


## Le combat recommence comme s'il n'avait pas eu lieu : les objets utilisés reviennent.
func give_back_items() -> void:
	items.append_array(items_used)
	items_used.clear()


func can_buy_item() -> bool:
	return stage == Stage.SHOP and item_offer != null and has_room_for_item() and money >= item_offer.price


func buy_item() -> bool:
	if not can_buy_item():
		return false
	items.append(item_offer)
	_add_money(-item_offer.price)
	item_offer = null
	return true


## Garde l'objet du coffre, à la place d'une carte.
func take_chest_item() -> bool:
	if stage != Stage.CHEST or item_offer == null or chest_taken != null or not has_room_for_item():
		return false
	items.append(item_offer)
	item_offer = null
	chest_item_taken = true
	return true


# --- Trahison (zone 5) -----------------------------------------------------------

## À appeler en entrant dans la zone : si la carte qui trahit est dans le deck, elle le
## quitte (améliorée ou greffée, c'est toujours elle). Rend vrai si une scène doit se jouer
## (dans le vide blanc : le dialogue d'arrivée).
## Elle ne revient jamais, donc la scène n'arrive qu'une fois.
func begin_zone() -> bool:
	if zone.arrival_dialogue != null and stage == Stage.COMBAT and encounter_index == 0:
		_set_stage(Stage.ARRIVAL)
		return true
	if stage != Stage.COMBAT or encounter_index > 0:
		return false
	if zone.traitor_card == null or zone.traitor_plan == null:
		return _begin_companion_scene()
	var kept: Array[CardData] = deck.filter(func(card: CardData) -> bool: return card.id != zone.traitor_card.id)
	if kept.size() == deck.size():
		return _begin_companion_scene()
	deck = kept
	_set_stage(Stage.BETRAYAL)
	return true


## Une carte du deck a quelque chose à dire en entrant dans la zone (le Sergent Boulon).
func _begin_companion_scene() -> bool:
	if zone.companion_card == null or zone.companion_dialogue == null:
		return false
	for card: CardData in deck:
		if card.id == zone.companion_card.id:
			_set_stage(Stage.COMPANION)
			return true
	return false


## La petite scène est finie : place au combat 1.
func end_companion_scene() -> bool:
	if stage != Stage.COMPANION:
		return false
	_set_stage(Stage.COMBAT)
	return true


## La scène est finie : le combat bonus commence.
func start_betrayal_fight() -> bool:
	if stage != Stage.BETRAYAL:
		return false
	on_betrayal = true
	_set_stage(Stage.COMBAT)
	return true


## Les adieux sont finis : la zone commence vraiment, au combat 1.
func end_betrayal() -> bool:
	if stage != Stage.FAREWELL:
		return false
	_set_stage(Stage.COMBAT)
	_begin_companion_scene()
	return true


# --- Allié et choix après le mini-boss ------------------------------------------

func _ally_is_waiting() -> bool:
	return zone.ally_card != null and not ally_joined


## Scène à jouer quand l'allié arrive : la rencontre, ou son retour après une défaite.
func ally_scene() -> DialogueData:
	return zone.ally_return_dialogue if ally_met and zone.ally_return_dialogue != null else zone.ally_dialogue


## L'allié rejoint le deck (à la fin de sa scène). Comme les autres cartes gagnées dans
## la zone, il repart en cas de défaite ; il reviendra après le même combat.
func welcome_ally() -> bool:
	if stage != Stage.ALLY:
		return false
	ally_joined = true
	ally_met = true
	deck.append(zone.ally_card)
	gained_this_zone.append(zone.ally_card)
	if is_boss_fight():
		_set_stage(Stage.COMBAT)  # il est arrivé par le raccourci
	else:
		_open_event_choice()
	return true


## Il n'y a personne à libérer ici : on passe directement à la suite.
func skip_ally() -> void:
	if is_boss_fight():
		_set_stage(Stage.COMBAT)
	else:
		_open_event_choice()


## Garde un des ennemis de la zone après le mini-boss.
func take_boss_card(card: CardData) -> bool:
	if stage != Stage.BOSS_CHOICE or not zone.boss_choice_cards.has(card):
		return false
	deck.append(card)
	for other: CardData in zone.boss_choice_cards:
		if other != card:
			left_behind.append(other)
	_set_stage(Stage.PROJECTION if _has_hero() else Stage.ZONE_DONE)
	return true


# --- Sacrifice (zone 6) ----------------------------------------------------------

## Vrai si la carte qui se sacrifie est dans le deck (améliorée ou greffée, c'est toujours elle).
func _has_hero() -> bool:
	return zone.hero_card != null and zone.projection_plan != null \
		and deck.any(func(card: CardData) -> bool: return card.id == zone.hero_card.id)


## La projection a parlé : le combat écrit d'avance commence.
func start_projection_fight() -> bool:
	if stage != Stage.PROJECTION:
		return false
	on_projection = true
	_set_stage(Stage.COMBAT)
	return true


## La scène est finie : la carte a quitté le deck pour toujours, les autres sont sauvées.
func end_sacrifice() -> bool:
	if stage != Stage.SACRIFICE:
		return false
	deck = deck.filter(func(card: CardData) -> bool: return card.id != zone.hero_card.id)
	_set_stage(Stage.ZONE_DONE)
	return true


## Défaite dans les zones 2 à 6 : retour au début de la zone, les cartes gagnées
## dans la zone partent (avec leurs greffes), on perd la moitié de l'argent (arrondi
## en bas) et le deck est complété jusqu'à DECK_MINIMUM avec des cartes de départ.
## Tout le reste est gardé (poubelle, greffes et améliorations des anciennes cartes).
func _apply_defeat_penalties() -> void:
	zone_defeats += 1
	last_defeat_cards_lost.clear()
	for card: CardData in gained_this_zone:
		if deck.has(card):
			deck.erase(card)
			last_defeat_cards_lost.append(card)
			if card != zone.ally_card:  # l'allié, lui, revient
				_remember_lost(card)
	gained_this_zone.clear()
	last_defeat_money_lost = money / 2
	_add_money(-last_defeat_money_lost)
	last_defeat_cards_added.clear()
	while deck.size() < DECK_MINIMUM and not starter_cards.is_empty():
		var card: CardData = starter_cards[rng.randi_range(0, starter_cards.size() - 1)]
		deck.append(card)
		last_defeat_cards_added.append(card)
	encounter_index = 0
	defeats_on_current = 0
	offered_events.clear()
	ally_joined = false
	roll_creation_offers()


## Tire au hasard les cartes proposées pour chacun des 3 choix. Jamais deux fois la
## même carte dans un choix (un seul Gobelin). Pour les sigils, on propose d'abord des
## cartes qui en ont un.
func roll_creation_offers() -> void:
	creation_offers.clear()
	for role: int in 3:
		var preferred: Array[int] = []
		var others: Array[int] = []
		for i: int in deck.size():
			if deck.find(deck[i]) != i:
				continue  # autre exemplaire d'une carte déjà comptée
			if role == 2 and deck[i].sigils.is_empty():
				others.append(i)
			else:
				preferred.append(i)
		var offer: Array[int] = []
		for pool: Array[int] in [preferred, others]:
			while offer.size() < CREATION_OFFER_SIZE and not pool.is_empty():
				offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		creation_offers.append(offer)


## Vrai si la carte n° `index` est proposée pour ce choix (0 = attaque, 1 = PV, 2 = sigils).
func _is_offered(role: int, index: int) -> bool:
	return role < creation_offers.size() and creation_offers[role].has(index) and _valid_index(index)


## Création de carte (après une défaite) : vrai si les 3 cartes sources sont proposées et
## que le nom n'est pas vide (au plus NAME_MAX_LENGTH caractères).
func can_create_card(attack_index: int, health_index: int, sigil_index: int, card_name: String) -> bool:
	var trimmed: String = card_name.strip_edges()
	return stage == Stage.CARD_CREATION \
		and _is_offered(0, attack_index) and _is_offered(1, health_index) and _is_offered(2, sigil_index) \
		and trimmed != "" and trimmed.length() <= NAME_MAX_LENGTH


## La carte qui serait créée (sans l'ajouter au deck) : sert aussi à l'aperçu.
## ATK et PV actuels (améliorations comprises), tous les sigils de la 3e carte,
## coût = le plus élevé des 3. Les cartes sources restent dans le deck.
func preview_created_card(attack_index: int, health_index: int, sigil_index: int, card_name: String) -> CardData:
	var card := CardData.new()
	card.id = &"created"
	card.display_name = card_name.strip_edges()
	card.is_created = true
	card.attack = deck[attack_index].attack if _valid_index(attack_index) else 0
	card.health = deck[health_index].health if _valid_index(health_index) else 1
	var sigils: Array[SigilData] = []
	if _valid_index(sigil_index):
		sigils = deck[sigil_index].sigils.duplicate()
	card.sigils = sigils
	var cost: int = 0
	for index: int in [attack_index, health_index, sigil_index]:
		if _valid_index(index):
			cost = maxi(cost, deck[index].sacrifice_cost)
	card.sacrifice_cost = cost
	return card


## Crée la carte et l'ajoute au deck ; elle n'est jamais perdue (pas « gagnée dans la zone »).
## Puis le combat reprend au début de la zone.
func create_card(attack_index: int, health_index: int, sigil_index: int, card_name: String, drawing: Texture2D = null) -> CardData:
	if not can_create_card(attack_index, health_index, sigil_index, card_name):
		return null
	var card: CardData = preview_created_card(attack_index, health_index, sigil_index, card_name)
	card.art = drawing
	deck.append(card)
	if zone_defeats >= SHORTCUT_DEFEATS:
		_set_stage(Stage.SHORTCUT_OFFER)
	else:
		_set_stage(Stage.COMBAT)
	return card


## Raccourci accepté : on saute les combats normaux ; un coffre, puis un autel,
## puis le mini-boss.
func accept_shortcut() -> bool:
	if stage != Stage.SHORTCUT_OFFER:
		return false
	on_shortcut = true
	_open_chest()
	return true


## Raccourci refusé : on recommence la zone normalement (il sera reproposé à la défaite suivante).
func refuse_shortcut() -> bool:
	if stage != Stage.SHORTCUT_OFFER:
		return false
	_set_stage(Stage.COMBAT)
	return true


func _valid_index(index: int) -> bool:
	return index >= 0 and index < deck.size()


## Remplace la carte n° `index` du deck par sa copie modifiée (greffe, amélioration).
## Si la carte avait été gagnée dans la zone, la copie l'est aussi. Quand le deck a
## plusieurs exemplaires identiques, on suppose que c'est un ancien qui est modifié
## (le choix le plus favorable au joueur).
func _replace_in_deck(index: int, modified: CardData) -> void:
	var old: CardData = deck[index]
	if gained_this_zone.count(old) >= deck.count(old):
		gained_this_zone.erase(old)
		gained_this_zone.append(modified)
	deck[index] = modified


## Retire la carte n° `index` du deck (sacrifice à l'autel).
func _remove_from_deck(index: int) -> void:
	var old: CardData = deck[index]
	if gained_this_zone.count(old) >= deck.count(old):
		gained_this_zone.erase(old)
	deck.remove_at(index)


## Nombre de combats normaux gagnés (= lumières allumées).
func combats_won() -> int:
	if stage == Stage.ARRIVAL or stage == Stage.COMPANION or stage == Stage.BETRAYAL or stage == Stage.FAREWELL or stage == Stage.COMBAT or stage == Stage.CARD_CREATION or stage == Stage.SHORTCUT_OFFER or on_shortcut:
		return encounter_index
	return mini(encounter_index + 1, zone.encounters.size())


# --- Choix d'événement (zones 2 à 6) -------------------------------------------

func choose_event(event_type: int) -> bool:
	if stage != Stage.EVENT_CHOICE or not event_choices.has(event_type):
		return false
	match event_type:
		EventType.SHOP:
			_open_shop()
			return true
		EventType.CHEST:
			_open_chest()
			return true
		EventType.ALTAR:
			grafted_this_visit = false
			_set_stage(Stage.ALTAR)
			return true
		EventType.UPGRADE:
			upgraded_this_visit = false
			_set_stage(Stage.UPGRADE)
			return true
	return false


func _open_event_choice() -> void:
	var pool: Array[int] = GUARANTEED_EVENTS.duplicate() if zone.is_empty_place else IMPLEMENTED_EVENTS.duplicate()
	event_choices.clear()
	# Garantie : les événements pas encore proposés sont imposés s'il ne reste
	# plus assez de choix avant le boss (celui-ci compris) pour les placer un par un.
	var missing: Array[int] = []
	for event_type: int in GUARANTEED_EVENTS:
		if not offered_events.has(event_type) and pool.has(event_type):
			missing.append(event_type)
	var choices_left: int = zone.encounters.size() - encounter_index
	var forced: int = mini(missing.size() - (choices_left - 1), EVENT_CHOICE_SIZE)
	while forced > 0:
		var event_type: int = missing.pop_at(rng.randi_range(0, missing.size() - 1))
		event_choices.append(event_type)
		pool.erase(event_type)
		forced -= 1
	while not pool.is_empty() and event_choices.size() < EVENT_CHOICE_SIZE:
		event_choices.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	event_choices.shuffle()
	for event_type: int in event_choices:
		if not offered_events.has(event_type):
			offered_events.append(event_type)
	_set_stage(Stage.EVENT_CHOICE)


# --- Boutique ------------------------------------------------------------------

func can_buy_card(card: CardData) -> bool:
	return stage == Stage.SHOP and shop_offer.has(card) and money >= card.price


## Achète une carte proposée : elle rejoint le deck.
func buy_card(card: CardData) -> bool:
	if not can_buy_card(card):
		return false
	shop_offer.erase(card)
	deck.append(card)
	gained_this_zone.append(card)
	_add_money(-card.price)
	return true


## Vrai si on peut payer pour retirer `card` du deck (jamais l'hermine, jamais la dernière carte).
func can_remove_card(card: CardData) -> bool:
	return stage == Stage.SHOP \
		and not removed_this_visit \
		and deck.has(card) \
		and card.can_be_sacrificed and not card.is_permanent \
		and deck.size() > 1 \
		and money >= zone.shop_service_price


func remove_card(card: CardData) -> bool:
	if not can_remove_card(card):
		return false
	var index: int = deck.find(card)
	_remove_from_deck(index)
	_remember_lost(card)
	removed_this_visit = true
	_add_money(-zone.shop_service_price)
	return true


func can_buy_golden_trash() -> bool:
	return stage == Stage.SHOP \
		and zone.golden_trash_card != null \
		and not golden_trash_bought_this_visit \
		and money >= zone.shop_service_price


func buy_golden_trash() -> bool:
	if not can_buy_golden_trash():
		return false
	deck.append(zone.golden_trash_card)
	gained_this_zone.append(zone.golden_trash_card)
	golden_trash_bought_this_visit = true
	_add_money(-zone.shop_service_price)
	return true


func _open_shop() -> void:
	var pool: Array[CardData] = zone.merchant_cards.duplicate()
	shop_offer.clear()
	removed_this_visit = false
	golden_trash_bought_this_visit = false
	while not pool.is_empty() and shop_offer.size() < zone.merchant_offer_size:
		shop_offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	item_offer = null if zone.items.is_empty() else zone.items[rng.randi_range(0, zone.items.size() - 1)]
	_set_stage(Stage.SHOP)


# --- Autel de sacrifice --------------------------------------------------------

## Vrai si la carte n° `index` du deck peut être sacrifiée à l'autel (elle a un sigil).
func can_sacrifice_at_altar(index: int) -> bool:
	if index < 0 or index >= deck.size():
		return false
	var card: CardData = deck[index]
	return card.can_be_sacrificed and not card.is_permanent and not card.sigils.is_empty()


## Vrai si la carte n° `index` peut recevoir `sigil` (moins de 3 sigils, pas déjà ce sigil).
func can_receive_sigil(index: int, sigil: SigilData) -> bool:
	if index < 0 or index >= deck.size() or sigil == null:
		return false
	var card: CardData = deck[index]
	return card.sigils.size() < MAX_SIGILS and not card.has_sigil(sigil.id)


func can_graft(sacrifice_index: int, receiver_index: int, sigil: SigilData) -> bool:
	return stage == Stage.ALTAR \
		and not grafted_this_visit \
		and sacrifice_index != receiver_index \
		and can_sacrifice_at_altar(sacrifice_index) \
		and deck[sacrifice_index].sigils.has(sigil) \
		and can_receive_sigil(receiver_index, sigil)


## Sacrifie la carte n° `sacrifice_index` et greffe `sigil` sur la carte n° `receiver_index`.
## Seul cet exemplaire reçoit le sigil : on en fait une copie modifiée.
func graft(sacrifice_index: int, receiver_index: int, sigil: SigilData) -> bool:
	if not can_graft(sacrifice_index, receiver_index, sigil):
		return false
	var receiver: CardData = deck[receiver_index]
	var grafted: CardData = receiver.duplicate() as CardData
	var sigils: Array[SigilData] = receiver.sigils.duplicate()
	sigils.append(sigil)
	grafted.sigils = sigils
	var marks: Array[SigilData] = receiver.grafted_sigils.duplicate()
	marks.append(sigil)
	grafted.grafted_sigils = marks
	_replace_in_deck(receiver_index, grafted)
	_remember_lost(deck[sacrifice_index])
	_remove_from_deck(sacrifice_index)
	grafted_this_visit = true
	return true


# --- Amélioration ---------------------------------------------------------------

func can_upgrade(index: int) -> bool:
	return stage == Stage.UPGRADE and not upgraded_this_visit and index >= 0 and index < deck.size() \
		and not is_fully_upgraded(index)


## Vrai si la carte a déjà reçu toutes les améliorations possibles (les greffes ne comptent pas).
func is_fully_upgraded(index: int) -> bool:
	return deck[index].attack_bonus + deck[index].health_bonus >= MAX_UPGRADES


## +1 ATK ou +1 PV sur la carte n° `index`. Seul cet exemplaire est amélioré :
## on en fait une copie modifiée (les fichiers .tres ne changent jamais).
func upgrade(index: int, stat: int) -> bool:
	if not can_upgrade(index):
		return false
	var upgraded: CardData = deck[index].duplicate() as CardData
	upgraded.sigils = deck[index].sigils.duplicate()
	upgraded.grafted_sigils = deck[index].grafted_sigils.duplicate()
	if stat == UpgradeStat.ATTACK:
		upgraded.attack += 1
		upgraded.attack_bonus += 1
	else:
		upgraded.health += 1
		upgraded.health_bonus += 1
	_replace_in_deck(index, upgraded)
	upgraded_this_visit = true
	return true


# --- Coffre --------------------------------------------------------------------

## Garde une des cartes du coffre (gratuite, une seule).
func take_chest_card(card: CardData) -> bool:
	if stage != Stage.CHEST or chest_taken != null or chest_item_taken or not chest_offer.has(card):
		return false
	chest_taken = card
	deck.append(card)
	gained_this_zone.append(card)
	return true


func _open_chest() -> void:
	var pool: Array[CardData] = zone.merchant_cards.duplicate()
	chest_offer.clear()
	chest_taken = null
	while not pool.is_empty() and chest_offer.size() < zone.merchant_offer_size:
		chest_offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	# Parfois, un objet prend la place d'une carte (s'il reste de la place sur la table).
	item_offer = null
	chest_item_taken = false
	if not zone.items.is_empty() and has_room_for_item() and chest_offer.size() > 1 and rng.randf() < CHEST_ITEM_CHANCE:
		chest_offer.pop_back()
		item_offer = zone.items[rng.randi_range(0, zone.items.size() - 1)]
	_set_stage(Stage.CHEST)


## Quitte l'événement en cours (boutique, coffre, autel, amélioration) : passe au combat suivant.
## Le coffre ne se quitte qu'après avoir gardé une carte.
func leave_event() -> void:
	if not [Stage.SHOP, Stage.CHEST, Stage.ALTAR, Stage.UPGRADE].has(stage):
		return
	if stage == Stage.CHEST and chest_taken == null and not chest_item_taken and not chest_offer.is_empty():
		return
	shop_offer.clear()
	chest_offer.clear()
	chest_taken = null
	chest_item_taken = false
	item_offer = null
	event_choices.clear()
	if on_shortcut:
		if stage == Stage.CHEST:
			grafted_this_visit = false
			_set_stage(Stage.ALTAR)
			return
		on_shortcut = false
		encounter_index = zone.encounters.size()  # droit au mini-boss
		# Le combat où l'allié se libère a été sauté : il arrive maintenant.
		_set_stage(Stage.ALLY if _ally_is_waiting() else Stage.COMBAT)
		return
	encounter_index += 1
	_set_stage(Stage.COMBAT)


func _add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)


func _set_stage(new_stage: int) -> void:
	stage = new_stage
	stage_changed.emit(stage)
