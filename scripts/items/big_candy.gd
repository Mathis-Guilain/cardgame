extends Item
## Gros bonbon : ajoute 2 points du côté du joueur sur la balance.

const POINTS: int = 2


func use(combat: Combat, _side: int, _lane: int) -> void:
	combat.board.balance.add_player_damage(POINTS)
