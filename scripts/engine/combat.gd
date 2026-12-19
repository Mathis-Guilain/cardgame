class_name Combat
extends RefCounted
## Un combat : relie le plateau, la balance et les cartes du joueur.
##
## Pour l'instant (étape 1.3), il gère :
## - le numéro du tour ;
## - l'envoi des cartes du joueur mortes à la défausse ;
## - la défausse de la main contre le sacrifice d'une carte du terrain.
## Le déroulé complet du tour (6 phases) viendra à l'étape 1.4.

var board: Board = Board.new()
var player_cards: CombatDeck

## Numéro du tour en cours, à partir de 1.
var turn: int = 1


func _init(deck: DeckData, trash_card: CardData, rng: RandomNumberGenerator = null) -> void:
	player_cards = CombatDeck.new(deck, trash_card, rng)
	board.card_died.connect(_on_card_died)


## Vrai si le joueur peut défausser sa main en sacrifiant la carte du couloir `lane`.
func can_discard_hand_for_sacrifice(lane: int) -> bool:
	return turn > 1 and board.get_card(Board.Side.PLAYER, lane) != null


## Sacrifie la carte du joueur dans `lane`, défausse la main et repioche 5 cartes.
## Renvoie false (et ne fait rien) si c'est interdit : tour 1, ou couloir vide.
func discard_hand_for_sacrifice(lane: int) -> bool:
	if not can_discard_hand_for_sacrifice(lane):
		return false
	var sacrificed: CardInstance = board.remove_card(Board.Side.PLAYER, lane)
	player_cards.discard(sacrificed)
	player_cards.discard_hand_and_redraw()
	return true


func _on_card_died(side: int, _lane: int, card: CardInstance) -> void:
	if side == Board.Side.PLAYER:
		player_cards.discard(card)
