extends Sigil
## Fils à papa : à sa mort, invoque dans le même couloir une version plus faible
## de la carte, avec les mêmes sigils sauf Fils à papa (sinon elle reviendrait à l'infini).


func on_death(board: Board, card: CardInstance, side: int, lane: int) -> void:
	var kept: Array[SigilData] = []
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null and sigil_data.id != data.id:
			kept.append(sigil_data)
	var weak_name: String = card.data.weak_name if card.data.weak_name != "" else "%s junior" % card.data.display_name
	board.summon_card(side, lane, card.make_weak(weak_name, kept))
