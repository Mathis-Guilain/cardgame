extends Sigil
## Attaque double : attaque les deux couloirs en diagonale, jamais celui d'en face.
## Chaque attaque est complète : dans la balance si le couloir est vide, dégâts en trop,
## Planqué, Rancunier… Au bord du plateau, il n'y a qu'une diagonale, donc une attaque.


func split_lanes(aim_lane: int) -> Array[int]:
	var lanes: Array[int] = []
	for candidate: int in [aim_lane - 1, aim_lane + 1]:
		if Board.is_valid_lane(candidate):
			lanes.append(candidate)
	return lanes
