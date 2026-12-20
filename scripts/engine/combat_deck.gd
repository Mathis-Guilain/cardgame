class_name CombatDeck
extends RefCounted
## Les cartes du joueur pendant UN combat : pioche, main, défausse, et pile d'Ordures.
##
## Règles appliquées ici (GAME_DESIGN.md, section 2) :
## - main de départ : 5 cartes du deck ; la main n'a pas de limite ensuite ;
## - on pioche dans le deck et dans la pile d'Ordures (illimitée) ;
## - si la pioche est vide, la défausse est mélangée et devient la pioche ;
## - les cartes mortes, sacrifiées ou défaussées vont dans la défausse,
##   sauf les Ordures, qui disparaissent (elles ne font pas partie du deck).
##
## Le DeckData d'origine n'est jamais modifié : le deck revient intact après le combat.
## Ce qu'on pioche à chaque tour (1 du deck + 1 Ordure) est géré par Combat.draw_turn().

signal card_drawn(card: CardInstance, from_trash: bool)
signal card_discarded(card: CardInstance)
signal discard_reshuffled()

const STARTING_HAND_SIZE: int = 5

## Cartes à piocher. La carte du dessus est la dernière du tableau.
var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []

var _trash_card: CardData
var _rng: RandomNumberGenerator


## `rng` permet aux tests d'obtenir toujours le même mélange.
func _init(deck: DeckData, trash_card: CardData, rng: RandomNumberGenerator = null) -> void:
	_trash_card = trash_card
	_rng = rng if rng != null else RandomNumberGenerator.new()
	for card_data: CardData in deck.cards:
		draw_pile.append(CardInstance.new(card_data))
	_shuffle(draw_pile)


## Pioche la main de départ (5 cartes du deck).
func draw_starting_hand() -> void:
	for i: int in STARTING_HAND_SIZE:
		draw_from_deck()


## Pioche la carte du dessus du deck et la met en main.
## Remélange la défausse si la pioche est vide. Renvoie null s'il n'y a plus rien.
func draw_from_deck() -> CardInstance:
	if draw_pile.is_empty():
		_reshuffle_discard()
	if draw_pile.is_empty():
		return null
	var card: CardInstance = draw_pile.pop_back()
	hand.append(card)
	card_drawn.emit(card, false)
	return card


## Pioche une Ordure (la pile est illimitée) et la met en main.
func draw_trash() -> CardInstance:
	var card := CardInstance.new(_trash_card)
	hand.append(card)
	card_drawn.emit(card, true)
	return card


## Retire une carte de la main (pour la poser). Renvoie false si elle n'y est pas.
func take_from_hand(card: CardInstance) -> bool:
	var index: int = hand.find(card)
	if index == -1:
		return false
	hand.remove_at(index)
	return true


## Envoie une carte à la défausse (carte morte, sacrifiée ou défaussée).
## Une Ordure disparaît au lieu d'aller dans la défausse.
func discard(card: CardInstance) -> void:
	if card == null:
		return
	if not is_trash(card) and not card.is_token:
		discard_pile.append(card)
	card_discarded.emit(card)


## Défausse toute la main puis pioche 5 cartes du deck.
## Les conditions (sacrifice d'une carte du terrain, pas au tour 1) sont vérifiées par Combat.
func discard_hand_and_redraw() -> void:
	var old_hand: Array[CardInstance] = hand.duplicate()
	hand.clear()
	for card: CardInstance in old_hand:
		discard(card)
	for i: int in STARTING_HAND_SIZE:
		draw_from_deck()


func is_trash(card: CardInstance) -> bool:
	return card.data == _trash_card


func _reshuffle_discard() -> void:
	if discard_pile.is_empty():
		return
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	_shuffle(draw_pile)
	discard_reshuffled.emit()


## Mélange de Fisher-Yates, avec notre générateur pour pouvoir le rejouer en test.
func _shuffle(cards: Array[CardInstance]) -> void:
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: CardInstance = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
