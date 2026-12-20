class_name PileViewer
extends PanelContainer
## Fenêtre qui montre les cartes d'une pile (deck ou défausse).
## Affichage seulement. Le deck est montré trié par nom : on ne révèle jamais
## l'ordre de pioche.

const COLUMNS: int = 5

var _title_label: Label
var _grid: GridContainer
var _empty_label: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(880, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.06, 0.95)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 24)
	box.add_child(_title_label)
	var help := Label.new()
	help.text = "Survole une carte pour lire ses sigils."
	help.add_theme_font_size_override("font_size", 14)
	help.add_theme_color_override("font_color", Color(0.8, 0.75, 0.65))
	box.add_child(help)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	_empty_label = Label.new()
	_empty_label.text = "Aucune carte."
	box.add_child(_empty_label)
	var close := Button.new()
	close.text = "Fermer"
	close.pressed.connect(hide)
	box.add_child(close)


## Ouvre la fenêtre avec les cartes `cards`, regroupées (« Gobelin ×3 ») et triées par nom.
func show_pile(title: String, cards: Array[CardInstance]) -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var counts: Dictionary = {}
	var examples: Dictionary = {}
	for card: CardInstance in cards:
		counts[card.data] = counts.get(card.data, 0) + 1
		if not examples.has(card.data):
			examples[card.data] = card
	var order: Array = counts.keys()
	order.sort_custom(func(a: CardData, b: CardData) -> bool:
		if a.display_name != b.display_name:
			return a.display_name < b.display_name
		return a.is_modified() and not b.is_modified())
	for data: CardData in order:
		_grid.add_child(_tile(examples[data], counts[data]))
	_title_label.text = "%s (%d carte%s)" % [title, cards.size(), "s" if cards.size() > 1 else ""]
	_empty_label.visible = cards.is_empty()
	visible = true


## Nombre de lignes affichées (une par carte différente) : sert aux tests.
func tile_count() -> int:
	return _grid.get_child_count()


func _tile(card: CardInstance, count: int) -> Button:
	var data: CardData = card.data
	var button := Button.new()
	button.custom_minimum_size = Vector2(160, 92)
	button.focus_mode = Control.FOCUS_NONE
	var lines: Array[String] = ["%s ×%d" % [data.display_name, count], "ATK %d   PV %d" % [data.attack, data.health]]
	var sigils: String = CardText.sigil_names(data)
	if sigils != "":
		lines.append(sigils)
	lines.append(CardText.cost(data))
	button.text = "\n".join(lines)
	button.tooltip_text = CardText.tooltip(card)
	button.add_theme_font_size_override("font_size", 13)
	if data.is_modified():
		# Même code couleur que sur les cartes : doré = améliorée ou greffée.
		button.add_theme_color_override("font_color", Card3D.TEXT_GRAFTED_ON_DARK)
	return button
