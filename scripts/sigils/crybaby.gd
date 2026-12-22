extends Sigil
## Pleurnichard : chaque fois qu'une attaque la touche, même si elle en meurt, la carte
## appelle une petite carte (SigilData.called_card : un Gobelin) pour la durée du combat.
## Chez le joueur elle arrive en main ; chez l'adversaire, dans un couloir libre à son
## prochain tour de pose.


func on_hit_by_attack(board: Board, card: CardInstance, side: int, lane: int,
		_attacker: CardInstance, _attacker_lane: int, _damage: int) -> void:
	if data.called_card != null:
		board.call_card(side, lane, card, data.called_card)
