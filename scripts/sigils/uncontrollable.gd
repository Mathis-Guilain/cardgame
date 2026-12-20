extends Sigil
## Incontrôlable : attaque au hasard le couloir en face ou un couloir voisin,
## avec des chances égales. Au bord du plateau, il n'a que 2 choix.


func choose_target_lane(board: Board, _card: CardInstance, _side: int, lane: int) -> int:
	var choices: Array[int] = []
	for candidate: int in [lane - 1, lane, lane + 1]:
		if Board.is_valid_lane(candidate):
			choices.append(candidate)
	return choices[board.rng.randi_range(0, choices.size() - 1)]
