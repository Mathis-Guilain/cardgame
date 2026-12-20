class_name CreationPanel
extends PanelContainer
## Panneau de la création de carte, après une défaite dans les zones 2 à 6 (en bas
## de l'écran). Les cartes du deck sont posées sur la table et on clique dessus
## (voir combat_table.gd). Affichage seulement : les règles sont dans ZoneRun.
##
## 1er clic : la carte qui donne son ATTAQUE. 2e : ses PV. 3e : ses sigils.
## Puis on tape un nom (obligatoire) et « Créer ».

signal selection_changed()
signal create_requested()

## Les trois rôles, dans l'ordre des clics.
enum Role { ATTACK, HEALTH, SIGILS }

const ROLE_NAMES: Array[String] = ["l'attaque", "les PV", "les sigils"]
const COLOR_SELECTED := Color(1.0, 0.85, 0.3)

var run: ZoneRun
## Index dans run.deck pour chaque rôle (-1 = pas encore choisi).
var picks: Array[int] = [-1, -1, -1]

var _intro_label: Label
var _status_label: Label
var _name_edit: LineEdit
var _create_button: Button


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -330
	offset_right = 520
	offset_top = -14
	offset_bottom = -14
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.08, 0.95)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var title := Label.new()
	title.text = "Une carte naît de ta défaite"
	title.add_theme_font_size_override("font_size", 19)
	box.add_child(title)
	_intro_label = Label.new()
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.75))
	box.add_child(_intro_label)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	box.add_child(_status_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var name_title := Label.new()
	name_title.text = "Son nom :"
	row.add_child(name_title)
	_name_edit = LineEdit.new()
	_name_edit.max_length = ZoneRun.NAME_MAX_LENGTH
	_name_edit.placeholder_text = "obligatoire, %d lettres max." % ZoneRun.NAME_MAX_LENGTH
	_name_edit.custom_minimum_size = Vector2(260, 0)
	_name_edit.text_changed.connect(func(_text: String) -> void:
		refresh()
		selection_changed.emit())
	_name_edit.text_submitted.connect(func(_text: String) -> void:
		if not _create_button.disabled:
			create_requested.emit())
	row.add_child(_name_edit)
	_create_button = Button.new()
	_create_button.text = "Créer la carte"
	_create_button.pressed.connect(func() -> void: create_requested.emit())
	row.add_child(_create_button)
	var reset := Button.new()
	reset.text = "Recommencer le choix"
	reset.pressed.connect(reset_picks)
	row.add_child(reset)


func open(zone_run: ZoneRun) -> void:
	run = zone_run
	picks = [-1, -1, -1]
	_name_edit.text = ""
	_intro_label.text = _defeat_summary()
	visible = true
	refresh()


func card_name() -> String:
	return _name_edit.text


func set_card_name(text: String) -> void:
	_name_edit.text = text
	refresh()
	selection_changed.emit()


## Le rôle de la carte n° `index` (-1 si elle n'est pas choisie). Une même carte
## peut servir à plusieurs rôles : on rend le premier.
func role_of(index: int) -> int:
	return picks.find(index)


## Clic sur une carte du deck posée sur la table : elle prend le prochain rôle libre.
func click_card(index: int) -> void:
	var next: int = picks.find(-1)
	if next == -1:
		return
	picks[next] = index
	refresh()
	selection_changed.emit()


func reset_picks() -> void:
	picks = [-1, -1, -1]
	refresh()
	selection_changed.emit()


func can_pick(_index: int) -> bool:
	return picks.has(-1)


func can_create() -> bool:
	return run != null and run.can_create_card(picks[Role.ATTACK], picks[Role.HEALTH], picks[Role.SIGILS], card_name())


func refresh() -> void:
	_create_button.disabled = not can_create()
	var next: int = picks.find(-1)
	if next != -1:
		_status_label.text = "Clique la carte qui donne %s à la nouvelle carte." % ROLE_NAMES[next]
	elif card_name().strip_edges() == "":
		_status_label.text = "Donne-lui un nom (tu ne pourras plus le changer)."
	else:
		_status_label.text = "« %s » est prête : clique « Créer la carte »." % card_name().strip_edges()


## Ce que la défaite a coûté, en une phrase.
func _defeat_summary() -> String:
	var parts: Array[String] = ["Défaite : retour au début de la zone."]
	if run.last_defeat_money_lost > 0:
		parts.append("Tu perds %d %s." % [run.last_defeat_money_lost, run.zone.currency_name])
	if not run.last_defeat_cards_lost.is_empty():
		var names: Array[String] = []
		for card: CardData in run.last_defeat_cards_lost:
			names.append(card.display_name)
		parts.append("Retournent dans l'ombre : %s." % ", ".join(names))
	if not run.last_defeat_cards_added.is_empty():
		parts.append("%d cartes de départ complètent ton deck." % run.last_defeat_cards_added.size())
	parts.append("En échange, crée une carte à partir de trois des tiennes.")
	return " ".join(parts)
