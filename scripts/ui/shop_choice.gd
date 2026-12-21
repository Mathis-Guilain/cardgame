class_name ShopChoice
extends RefCounted
## Ce que le joueur fait à la boutique : acheter, ou choisir la carte à jeter.
## Pas d'affichage ici (voir combat_table.gd) ; les règles (prix, une fois par
## visite, jamais l'hermine) sont dans ZoneRun.

signal changed()

var run: ZoneRun
var is_open: bool = false
## Carte du deck choisie pour être jetée (service « retirer une carte »).
var to_remove: CardData = null
## Phrase d'aide : l'accueil du vendeur, puis ce qui vient de se passer.
var status_text: String = ""


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	to_remove = null
	status_text = run.zone.shop_line
	is_open = true


func buy(card: CardData) -> bool:
	if run.buy_card(card):
		status_text = "%s rejoint ton deck." % card.display_name
		changed.emit()
		return true
	status_text = "Pas assez de %s." % run.zone.currency_name
	changed.emit()
	return false


func buy_golden() -> bool:
	if run.buy_golden_trash():
		status_text = "Une Ordure dorée rejoint ton deck."
		changed.emit()
		return true
	status_text = "Pas assez de %s." % run.zone.currency_name
	changed.emit()
	return false


func buy_item() -> bool:
	var item: ItemData = run.item_offer
	if run.buy_item():
		status_text = "%s : un clic pendant un combat pour t'en servir." % item.display_name
		changed.emit()
		return true
	status_text = "Tu as déjà %d objets." % ZoneRun.MAX_ITEMS if not run.has_room_for_item() else "Pas assez de %s." % run.zone.currency_name
	changed.emit()
	return false


## Le joueur peut-il jeter cette carte du deck ?
func can_pick(index: int) -> bool:
	return run.can_remove_card(run.deck[index])


## Clic sur une carte du deck : on la choisit ; recliquer annule.
func select_to_remove(card: CardData) -> void:
	to_remove = null if to_remove == card else card
	status_text = "" if to_remove == null else "Clique la poubelle pour jeter %s." % to_remove.display_name
	changed.emit()


## Clic sur la poubelle. Rend true si la carte choisie vient d'être jetée : le deck a
## changé, c'est à la table de le reposer (pas de signal `changed` dans ce cas).
func click_bin() -> bool:
	if run.removed_this_visit:
		status_text = "La poubelle ne sert qu'une fois par visite."
	elif run.money < run.zone.shop_service_price:
		status_text = "Pas assez de %s." % run.zone.currency_name
	elif to_remove == null:
		status_text = "Clique d'abord une de tes cartes."
	elif run.remove_card(to_remove):
		status_text = "%s part à la poubelle." % to_remove.display_name
		to_remove = null
		return true
	changed.emit()
	return false


## Texte affiché au-dessus de la poubelle (le prix est montré en logos par la table).
func bin_text() -> String:
	if run.removed_this_visit:
		return "Poubelle\n(déjà utilisée)"
	if to_remove != null:
		return "Jeter %s ?" % to_remove.display_name
	return "Jeter une carte"
