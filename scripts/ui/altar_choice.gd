class_name AltarChoice
extends RefCounted
## Ce que le joueur a choisi à l'autel : la carte à sacrifier, celle qui reçoit, le sigil.
## Pas d'affichage ici (voir combat_table.gd) ; les règles de la greffe sont dans ZoneRun.

signal selection_changed()

var run: ZoneRun
var is_open: bool = false
## Index dans run.deck (-1 = rien de choisi).
var sacrifice_index: int = -1
var receiver_index: int = -1
var sigil: SigilData = null
## Message affiché après la greffe.
var result_text: String = ""


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	is_open = true
	result_text = ""
	sacrifice_index = -1
	receiver_index = -1
	sigil = null


func clear_selection() -> void:
	if run.grafted_this_visit:
		return
	sacrifice_index = -1
	receiver_index = -1
	sigil = null
	selection_changed.emit()


func can_graft() -> bool:
	return is_open and sigil != null and run.can_graft(sacrifice_index, receiver_index, sigil)


## Sigils à proposer : seulement si la carte sacrifiée en a plusieurs.
func sigil_options() -> Array[SigilData]:
	var options: Array[SigilData] = []
	if is_open and sacrifice_index != -1 and not run.grafted_this_visit and run.deck[sacrifice_index].sigils.size() > 1:
		options.assign(run.deck[sacrifice_index].sigils)
	return options


## Phrase d'aide, courte.
func hint() -> String:
	if result_text != "":
		return result_text
	if sacrifice_index == -1:
		return "Clique la carte à sacrifier."
	if sigil == null:
		return "Choisis le sigil à garder."
	if receiver_index == -1:
		return "Clique la carte qui reçoit « %s »." % sigil.display_name
	if not run.can_receive_sigil(receiver_index, sigil):
		return "%s ne peut pas recevoir « %s »." % [run.deck[receiver_index].display_name, sigil.display_name]
	return "Appuie sur « Greffer »."


## Clic sur une carte du deck posée sur la table : 1er clic = sacrifice,
## 2e clic = celle qui reçoit. Recliquer une carte choisie (ou celle posée sur l'autel) l'enlève.
func click_card(index: int) -> void:
	if run.grafted_this_visit:
		return
	if index == sacrifice_index:
		select_sacrifice(index)
	elif index == receiver_index:
		select_receiver(index)
	elif sacrifice_index == -1:
		if run.can_sacrifice_at_altar(index):
			select_sacrifice(index)
	elif can_pick(index):
		select_receiver(index)


## Vrai si cliquer la carte n° `index` ferait quelque chose maintenant.
func can_pick(index: int) -> bool:
	if run.grafted_this_visit:
		return false
	if index == sacrifice_index or index == receiver_index:
		return true
	if sacrifice_index == -1:
		return run.can_sacrifice_at_altar(index)
	if sigil != null:
		return run.can_receive_sigil(index, sigil)
	for option: SigilData in run.deck[sacrifice_index].sigils:
		if run.can_receive_sigil(index, option):
			return true
	return false


func select_sacrifice(index: int) -> void:
	sacrifice_index = -1 if sacrifice_index == index else index
	if receiver_index == sacrifice_index:
		receiver_index = -1
	sigil = null
	if sacrifice_index != -1 and run.deck[sacrifice_index].sigils.size() == 1:
		sigil = run.deck[sacrifice_index].sigils[0]
	selection_changed.emit()


func select_receiver(index: int) -> void:
	receiver_index = -1 if receiver_index == index else index
	selection_changed.emit()


func select_sigil(chosen: SigilData) -> void:
	sigil = chosen
	selection_changed.emit()
