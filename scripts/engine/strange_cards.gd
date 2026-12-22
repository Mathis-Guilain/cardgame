class_name StrangeCards
extends RefCounted
## Les versions étranges des cartes du joueur, posées par le vieux monsieur
## (GAME_DESIGN.md, section 7, « Zone 1 : détails ») :
## +1 ATK, +1 PV, mêmes sigils, nom inquiétant. Jamais l'hermine.

const ATTACK_BONUS: int = 1
const HEALTH_BONUS: int = 1


## Crée la version étrange de `original` (le modèle d'origine n'est pas modifié).
static func make(original: CardData) -> CardData:
	var strange: CardData = original.duplicate() as CardData
	strange.sigils = original.sigils.duplicate()  # garde aussi les sigils greffés
	strange.grafted_sigils = original.grafted_sigils.duplicate()
	strange.attack = original.attack + ATTACK_BONUS
	strange.health = original.health + HEALTH_BONUS
	strange.display_name = original.strange_name if original.strange_name != "" else "%s ?" % original.display_name
	strange.is_strange = true
	if original.strange_art != null:
		strange.art = original.strange_art
	elif original.is_created:
		strange.art = Drawing.haunt(original.art)
	strange.original = original
	strange.price = 0
	return strange


## Version corrompue d'une carte d'une zone précédente (zones 2 à 7) : mêmes bonus
## qu'une carte étrange, mais elle arrive déjà transformée (pas d'`original` à imiter).
static func corrupt(card: CardData) -> CardData:
	var corrupted: CardData = make(card)
	corrupted.original = null
	return corrupted


## Cartes du deck qui peuvent être copiées (pas l'hermine).
static func candidates(deck: DeckData) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in deck.cards:
		if card != null and card.can_be_sacrificed and not card.is_permanent and not card.is_strange:
			result.append(card)
	return result


## Version étrange d'une carte du deck tirée au hasard, ou null si aucune ne convient.
static func pick(deck: DeckData, rng: RandomNumberGenerator) -> CardData:
	var pool: Array[CardData] = candidates(deck)
	if pool.is_empty():
		return null
	return make(pool[rng.randi_range(0, pool.size() - 1)])
