extends Sigil
## Chef de bande : +1 d'attaque à ses deux voisines directes, tant qu'il est en vie.
## Pour une variante plus forte, copier ce script et changer BONUS.

const BONUS: int = 1


func neighbour_attack_bonus() -> int:
	return BONUS
