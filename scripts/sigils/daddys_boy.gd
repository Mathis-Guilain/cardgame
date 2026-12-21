extends Sigil
## Fils à papa : à sa mort, invoque dans le même couloir une version plus faible
## de la carte : moitié de l'attaque et des PV (arrondi vers le bas, au moins 1 PV),
## mêmes sigils sauf Fils à papa (sinon elle reviendrait à l'infini).
## La version faible est marquée `is_weak_copy` pour que l'affichage la dessine
## différemment, et `is_token` : elle ne fait pas partie du deck.


func on_death(board: Board, card: CardInstance, side: int, lane: int) -> void:
	var weak_data := CardData.new()
	weak_data.id = card.data.id
	weak_data.display_name = card.data.weak_name if card.data.weak_name != "" else "%s junior" % card.data.display_name
	weak_data.attack = floori(card.data.attack / 2.0)
	weak_data.health = maxi(floori(card.data.health / 2.0), 1)
	weak_data.sacrifice_cost = card.data.sacrifice_cost
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null and sigil_data.id != data.id:
			weak_data.sigils.append(sigil_data)
	var weak := CardInstance.new(weak_data)
	weak.is_token = true
	weak.is_weak_copy = true
	board.place_card(side, lane, weak)
