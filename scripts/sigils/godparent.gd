extends Sigil
## Parrain : tant qu'il est en vie, les cartes invoquées de son camp ont +1 d'attaque.

const BONUS: int = 1


func summoned_attack_bonus() -> int:
	return BONUS
