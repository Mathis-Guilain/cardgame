extends Sigil
## Radin : si la carte est sur le terrain du joueur à la fin d'un combat gagné,
## +1 de monnaie (bonbons, dents, doigts ou yeux selon la zone).
## Plusieurs Radins se cumulent. Combat.money_earned() ne compte que le côté joueur.

const BONUS: int = 1


func bonus_money() -> int:
	return BONUS
