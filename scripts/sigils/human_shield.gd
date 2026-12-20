extends Sigil
## Bouclier humain : une attaque qui vise une carte Planqué de son camp est
## redirigée vers lui (le plus proche, où qu'il soit). La redirection elle-même
## est faite par board.gd, qui demande simplement « es-tu un Bouclier humain ? ».


func is_human_shield() -> bool:
	return true
