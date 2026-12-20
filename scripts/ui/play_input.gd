class_name PlayInput
extends RefCounted
## Ce que le joueur est en train de faire avec la souris pendant un combat :
## choisir une carte, ses sacrifices, puis son couloir ; ou défausser sa main.
##
## Partagé par toutes les interfaces (boîtes grises, table 3D) : elles traduisent
## les clics en appels ici et lisent `hint()` / `lane_state()` pour l'affichage.
## Aucune règle de jeu ici non plus : tout passe par Combat.

enum Mode { NONE, CHOOSE_SACRIFICES, CHOOSE_LANE, DISCARD_HAND }

## Comment afficher un couloir du joueur.
enum LaneState { NORMAL, CAN_SACRIFICE, SACRIFICE, TARGET, SACRIFICE_TARGET }

const P: int = Board.Side.PLAYER

var combat: Combat
var mode: int = Mode.NONE
var selected_card: CardInstance = null
var sacrifice_lanes: Array[int] = []

## Dernier message ponctuel (ex. « impossible ici »), effacé à la prochaine action.
var message: String = ""


func _init(target_combat: Combat) -> void:
	combat = target_combat


func reset() -> void:
	mode = Mode.NONE
	selected_card = null
	sacrifice_lanes.clear()


## Pioche du tour. Renvoie les cartes piochées.
func draw() -> Array[CardInstance]:
	message = ""
	reset()
	return combat.draw_turn()


## Clic sur une carte de la main.
func press_hand_card(card: CardInstance) -> void:
	message = ""
	if combat.phase != Combat.Phase.PLAY:
		message = "Pioche d'abord."
		return
	if selected_card == card:
		reset()
		return
	reset()
	var cost: int = card.data.sacrifice_cost
	if cost > 0 and combat.board.cards_of(P).size() < cost:
		message = "%s coûte %d sacrifice(s) : pas assez de cartes sur le terrain." % [card.data.display_name, cost]
		return
	selected_card = card
	mode = Mode.CHOOSE_LANE if cost == 0 else Mode.CHOOSE_SACRIFICES


## Clic sur un couloir du joueur. Renvoie true si une carte a été posée ou la main défaussée.
func press_player_lane(lane: int) -> bool:
	message = ""
	match mode:
		Mode.CHOOSE_SACRIFICES:
			if combat.board.get_card(P, lane) == null:
				return false
			if sacrifice_lanes.has(lane):
				sacrifice_lanes.erase(lane)
			else:
				sacrifice_lanes.append(lane)
			if sacrifice_lanes.size() == selected_card.data.sacrifice_cost:
				mode = Mode.CHOOSE_LANE
		Mode.CHOOSE_LANE:
			if not combat.play_card(selected_card, lane, sacrifice_lanes):
				message = "Impossible de poser cette carte ici."
				return false
			reset()
			return true
		Mode.DISCARD_HAND:
			if combat.discard_hand_for_sacrifice(lane):
				reset()
				return true
	return false


func start_discard_hand() -> void:
	message = ""
	reset()
	mode = Mode.DISCARD_HAND


func end_turn() -> void:
	message = ""
	reset()
	combat.end_turn()


func cancel() -> void:
	message = ""
	reset()


func can_draw() -> bool:
	return combat.phase == Combat.Phase.DRAW


func can_end_turn() -> bool:
	return combat.phase == Combat.Phase.PLAY


func can_discard_hand() -> bool:
	return combat.phase == Combat.Phase.PLAY and combat.turn > 1 and not combat.board.cards_of(P).is_empty()


func lane_state(lane: int) -> int:
	var has_card: bool = combat.board.get_card(P, lane) != null
	match mode:
		Mode.CHOOSE_SACRIFICES:
			if sacrifice_lanes.has(lane):
				return LaneState.SACRIFICE
			if has_card:
				return LaneState.CAN_SACRIFICE
		Mode.CHOOSE_LANE:
			if sacrifice_lanes.has(lane):
				return LaneState.SACRIFICE_TARGET
			if combat.can_play_card(selected_card, lane, sacrifice_lanes):
				return LaneState.TARGET
		Mode.DISCARD_HAND:
			if has_card:
				return LaneState.CAN_SACRIFICE
	return LaneState.NORMAL


## Phrase d'aide à afficher au joueur.
func hint() -> String:
	if message != "":
		return message
	if combat.phase == Combat.Phase.ENDED:
		if combat.outcome == Balance.Outcome.PLAYER_WON:
			return "Victoire ! Tu gagnes %d bonbon(s). Clique « Rejouer » pour recommencer." % combat.money_earned()
		return "Défaite… Clique « Rejouer » pour retenter le combat."
	match mode:
		Mode.CHOOSE_SACRIFICES:
			return "Clique %d carte(s) de ton terrain à sacrifier pour %s (%d/%d)." % [
				selected_card.data.sacrifice_cost, selected_card.data.display_name,
				sacrifice_lanes.size(), selected_card.data.sacrifice_cost]
		Mode.CHOOSE_LANE:
			return "Clique un couloir vert pour poser %s." % selected_card.data.display_name
		Mode.DISCARD_HAND:
			return "Clique la carte de ton terrain à sacrifier pour défausser ta main et repiocher 5 cartes."
	if combat.phase == Combat.Phase.DRAW:
		return "Pioche : 1 carte de ton deck + 1 Ordure (0/1, faite pour être sacrifiée)."
	return "Clique une carte de ta main pour la poser, puis « Fin du tour »."
