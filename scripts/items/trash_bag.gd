extends Item
## Sac poubelle : ajoute 2 Ordures dans la main.

const COUNT: int = 2


func use(combat: Combat, _side: int, _lane: int) -> void:
	for i: int in COUNT:
		combat.player_cards.draw_trash()
