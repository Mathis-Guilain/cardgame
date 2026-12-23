class_name UpgradeChoice
extends RefCounted
## La carte choisie à l'établi. Pas d'affichage ici (voir combat_table.gd) ;
## les règles sont dans ZoneRun.

signal selection_changed()

var run: ZoneRun
var is_open: bool = false
## Index dans run.deck (-1 = rien de choisi).
var card_index: int = -1
## Message affiché après l'amélioration.
var result_text: String = ""


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	card_index = -1
	result_text = ""
	is_open = true


## Clic sur une carte de la table, ou sur celle posée sur l'établi (qui la retire).
func click_card(index: int) -> void:
	if can_pick(index):
		select_card(index)


## Une carte déjà améliorée ZoneRun.MAX_UPGRADES fois ne peut plus l'être.
func can_pick(index: int) -> bool:
	return not run.upgraded_this_visit and not run.is_fully_upgraded(index)


func select_card(index: int) -> void:
	card_index = -1 if card_index == index else index
	selection_changed.emit()


## Phrase d'aide, courte.
func hint() -> String:
	if result_text != "":
		return result_text
	if range(run.deck.size()).all(run.is_fully_upgraded):
		return "Toutes tes cartes sont améliorées au maximum."
	return "Clique la carte à améliorer." if card_index == -1 else "Clique le chiffre à augmenter."
