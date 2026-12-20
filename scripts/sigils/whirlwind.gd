extends Sigil
## Tourbillon (Tornade) : attaque normalement le couloir visé, puis frappe aussi
## les cartes des deux couloirs voisins avec la même force.
## Sur les voisins, seules les cartes visibles sont touchées (couloir vide ou carte
## Planqué : rien), et il n'y a pas de dégâts en trop dans la balance (board.gd).


func extra_target_lanes(aim_lane: int) -> Array[int]:
	var lanes: Array[int] = []
	for candidate: int in [aim_lane - 1, aim_lane + 1]:
		if Board.is_valid_lane(candidate):
			lanes.append(candidate)
	return lanes
