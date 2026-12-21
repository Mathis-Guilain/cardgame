class_name CreationChoice
extends RefCounted
## Création de carte après une défaite (zones 2 à 6) : ce que le joueur a choisi et le
## nom qu'il tape. Pas d'affichage ici (voir combat_table.gd) ; les règles sont dans ZoneRun.
##
## 1er clic : la carte qui donne son ATTAQUE. 2e : ses PV. 3e : ses sigils.
## Puis on tape un nom (obligatoire) au clavier.

signal selection_changed()

## Les trois rôles, dans l'ordre des clics.
enum Role { ATTACK, HEALTH, SIGILS }

const ROLE_NAMES: Array[String] = ["l'attaque", "les PV", "les sigils"]

var run: ZoneRun
var is_open: bool = false
## Index dans run.deck pour chaque rôle (-1 = pas encore choisi).
var picks: Array[int] = [-1, -1, -1]
var card_name: String = ""


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	picks = [-1, -1, -1]
	card_name = ""
	is_open = true


## Le choix en cours (Role), ou -1 si les trois cartes sont choisies.
func current_role() -> int:
	return picks.find(-1)


func is_naming() -> bool:
	return is_open and current_role() == -1


## Clic sur une des cartes proposées : elle prend le prochain rôle libre.
## Rend true si elle a été prise.
func click_card(index: int) -> bool:
	var next: int = current_role()
	if next == -1 or not run.creation_offers[next].has(index):
		return false
	picks[next] = index
	selection_changed.emit()
	return true


## Clic droit : revient au choix précédent.
func undo() -> void:
	var last: int = (3 if current_role() == -1 else current_role()) - 1
	if last < 0:
		return
	picks[last] = -1
	selection_changed.emit()


func set_card_name(text: String) -> void:
	card_name = text.left(ZoneRun.NAME_MAX_LENGTH)
	selection_changed.emit()


## Touche du clavier pendant qu'on nomme la carte. Rend true si elle a servi.
func type_key(key: InputEventKey) -> bool:
	if not is_naming() or not key.pressed:
		return false
	if key.keycode == KEY_BACKSPACE:
		set_card_name(card_name.left(-1))
		return true
	# Ctrl seul = raccourci clavier ; Ctrl + Alt = AltGr, qui écrit des caractères.
	if key.unicode < 32 or key.unicode == 127 or (key.ctrl_pressed and not key.alt_pressed):
		return false
	set_card_name(card_name + char(key.unicode))
	return true


func can_create() -> bool:
	return is_open and run.can_create_card(picks[Role.ATTACK], picks[Role.HEALTH], picks[Role.SIGILS], card_name)


## Phrase d'aide, courte.
func hint() -> String:
	var next: int = current_role()
	if next != -1:
		return "Clique la carte qui donne %s." % ROLE_NAMES[next]
	return "Tape son nom au clavier."
