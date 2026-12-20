extends Sigil
## Fantôme : ses attaques traversent la carte en face et vont directement
## dans la balance. La carte en face ne prend rien (donc pas de Rancunier).


func attacks_through() -> bool:
	return true
