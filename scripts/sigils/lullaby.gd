extends Sigil
## Berceuse (Apaise) : tant qu'elle est en vie, les cartes ennemies en face d'elle
## et de ses deux voisines ont −1 d'attaque (jamais sous 0, voir Board.attack_of).
## Plusieurs Berceuses se cumulent.

const MALUS: int = 1


func opposing_attack_malus() -> int:
	return MALUS
