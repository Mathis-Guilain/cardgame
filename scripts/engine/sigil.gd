class_name Sigil
extends RefCounted
## Base de tous les comportements de sigils.
##
## Chaque sigil est un script de scripts/sigils/ qui hérite de Sigil et qui
## porte le même nom que l'id de son SigilData (ex. crab.tres ↔ crab.gd).
## Il ne redéfinit que les fonctions dont il a besoin ; les autres ne font rien.
##
## Chaque carte posée a SA propre instance de sigil : un sigil peut donc garder
## un état (ex. Planqué se souvient s'il vient d'être posé).
##
## Le plateau appelle ces fonctions aux bons moments (voir board.gd).

## Le modèle de données de ce sigil (nom, description).
var data: SigilData


## La carte vient d'être posée sur le plateau (pas appelé quand elle se déplace).
func on_placed(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## La phase d'attaque du camp de la carte commence (avant toute action).
func on_attack_phase_start(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## C'est le tour de la carte d'agir (ordre gauche → droite), juste avant son attaque.
func on_activate(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## La carte a le droit d'attaquer ce tour-ci ?
func can_attack(_card: CardInstance) -> bool:
	return true


## La carte vient d'attaquer (dans la balance ou une carte).
func after_attack(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## Les attaques de cette carte touchent-elles quand même une carte Planqué ?
func ignores_hidden() -> bool:
	return false


## Cette carte attire-t-elle les attaques qui visent une carte Planqué de son camp ?
func is_human_shield() -> bool:
	return false
