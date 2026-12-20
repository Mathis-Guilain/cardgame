extends Sigil
## Fouineur : ignore Planqué et Bouclier humain. Il touche toujours la carte en
## face de lui, même planquée. Il reste lui-même attaquable normalement.


func ignores_hidden() -> bool:
	return true
