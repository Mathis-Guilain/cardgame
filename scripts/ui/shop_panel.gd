class_name ShopPanel
extends PanelContainer
## Petit panneau de la boutique (en bas de l'écran) : la phrase du vendeur, ce qui
## vient de se passer et « Partir ». Les cartes à vendre, l'Ordure dorée et la
## poubelle sont sur la table (voir combat_table.gd).
## Affichage seulement : les règles (prix, une fois par visite, jamais l'hermine)
## sont dans ZoneRun.

signal changed()
signal left()

const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Carte du deck choisie pour être jetée (service « retirer une carte »).
var to_remove: CardData = null
## Le deck est étalé sur la table pour choisir la carte à jeter.
var choosing_removal: bool = false

var _line_label: Label
var _status_label: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -330
	offset_right = 520
	offset_top = -14
	offset_bottom = -14
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.94)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var title := Label.new()
	title.text = "La boutique"
	title.add_theme_font_size_override("font_size", 19)
	box.add_child(title)
	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	box.add_child(_line_label)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var leave := Button.new()
	leave.text = "Partir (combat suivant)"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	leave.pressed.connect(func() -> void: left.emit())
	box.add_child(leave)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	to_remove = null
	choosing_removal = false
	_line_label.text = run.zone.shop_line
	_status_label.text = "Clique une carte du comptoir pour l'acheter. La poubelle : jeter une carte de ton deck."
	visible = true


func status_text() -> String:
	return _status_label.text


func buy(card: CardData) -> bool:
	if run.buy_card(card):
		_status_label.text = "%s rejoint ton deck." % card.display_name
		changed.emit()
		return true
	_status_label.text = "Pas assez de %s pour %s." % [run.zone.currency_name, card.display_name]
	return false


## Clic sur la poubelle. Rend true si une carte vient d'être jetée.
## 1er clic : le deck s'étale. Une carte choisie : on la jette. Sinon : on range le deck.
func click_bin() -> bool:
	if run.removed_this_visit:
		_status_label.text = "La poubelle ne sert qu'une fois par visite."
		return false
	if not choosing_removal:
		choosing_removal = true
		to_remove = null
		_status_label.text = "Clique la carte à jeter, puis la poubelle (%d %s)." % [run.zone.shop_service_price, run.zone.currency_name]
		return false
	if to_remove == null:
		choosing_removal = false
		_status_label.text = "Tu ranges ton deck."
		return false
	return _on_remove_pressed()


## Le joueur peut-il choisir cette carte du deck pour la jeter ?
func can_pick(index: int) -> bool:
	return choosing_removal and not run.removed_this_visit and run.deck[index].can_be_sacrificed and not run.deck[index].is_permanent


func select_to_remove(card: CardData) -> void:
	to_remove = null if to_remove == card else card
	if to_remove == null:
		_status_label.text = "Clique la carte à jeter, puis la poubelle."
	elif run.can_remove_card(to_remove):
		_status_label.text = "Clique la poubelle pour jeter %s." % to_remove.display_name
	else:
		_status_label.text = "Tu ne peux pas jeter %s (pas assez de %s ?)." % [to_remove.display_name, run.zone.currency_name]


func _on_remove_pressed() -> bool:
	if to_remove != null and run.remove_card(to_remove):
		_status_label.text = "%s part à la poubelle." % to_remove.display_name
		to_remove = null
		choosing_removal = false
		changed.emit()
		return true
	return false


func _on_golden_pressed() -> bool:
	if run.buy_golden_trash():
		_status_label.text = "Une Ordure dorée rejoint ton deck : elle se pioche avec tes cartes, idéale pour payer les sacrifices."
		changed.emit()
		return true
	_status_label.text = "Pas assez de %s pour l'Ordure dorée." % run.zone.currency_name
	return false


## Texte affiché au-dessus de la poubelle.
func bin_text() -> String:
	var price: String = "%d %s" % [run.zone.shop_service_price, run.zone.currency_name]
	if run.removed_this_visit:
		return "Poubelle\n(déjà utilisée)"
	if to_remove != null:
		return "Jeter %s ?\n%s — clic ici" % [to_remove.display_name, price]
	if choosing_removal:
		return "Choisis la carte à jeter\n(clic ici : ranger)"
	return "Jeter une carte\n%s" % price
