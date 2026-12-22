class_name PileDisplay
extends Node3D
## Montre les cartes d'une pile (deck ou défausse) en vraies cartes 3D, rangées dans
## un tiroir en bois doublé de feutre, au-dessus de la table. Affichage seulement.
##
## Les cartes identiques sont regroupées (« ×3 ») et triées par nom : on ne révèle
## jamais l'ordre de pioche. Un clic à côté des cartes (ou Échap) referme.

signal closed()

## Hauteur du tapis : au-dessus du plateau, de l'autel et de l'établi.
const HEIGHT: float = 0.45
const CENTER := Vector3(0, HEIGHT, 0.55)
## Le tapis couvre aussi la main du joueur.
const CLOTH_SIZE := Vector2(4.3, 3.9)
const SPACING_X: float = 0.7
const SPACING_Z: float = 0.98
## Place pour les cartes sur le tapis (sous le titre).
const AREA := Vector2(3.9, 2.7)
## Les cartes sont agrandies quand il y en a peu, au plus de ce facteur.
const MAX_SIZE: float = 1.4

var instant: bool = false
## Appelé quand la souris passe sur une carte (la table la soulève).
var on_hover: Callable

var _cards: Array[Card3D] = []
var _title: Label3D
var _subtitle: Label3D
var _empty: Label3D


func _ready() -> void:
	visible = false
	_build()


## Nombre de cartes posées (une par carte différente) : sert aux tests.
func card_count() -> int:
	return _cards.size()


func title_text() -> String:
	return _title.text


func is_empty_shown() -> bool:
	return _empty.visible


## Pose les cartes `cards` sur le tapis. `from` : d'où elles arrivent (la pile).
func show_pile(title: String, cards: Array[CardInstance], from: Vector3, subtitle: String = "") -> void:
	_clear()
	_subtitle.text = subtitle if subtitle != "" else "Survole une carte pour la lire"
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

	# On essaie chaque nombre de colonnes et on garde celui où les cartes sont les plus grandes.
	var columns: int = 1
	var size: float = _fit(order.size(), 1)
	for tried: int in range(2, order.size() + 1):
		if _fit(order.size(), tried) > size + 0.001:
			size = _fit(order.size(), tried)
			columns = tried
	var rows: int = ceili(order.size() / float(columns))
	for i: int in order.size():
		var data: CardData = order[i]
		var row: int = i / columns
		var in_row: int = mini(columns, order.size() - row * columns)
		var column: int = i % columns
		var target: Vector3 = CENTER + Vector3(
			(column - (in_row - 1) / 2.0) * SPACING_X * size,
			0.01,
			(row - (rows - 1) / 2.0) * SPACING_Z * size + 0.16)
		var node := Card3D.new()
		node.instant = instant
		add_child(node)
		node.global_position = from
		node.scale = Vector3(size, size, size)
		var card: CardInstance = examples[data]
		node.show_card(card, Board.Side.PLAYER, false, card.attack)
		if counts[data] > 1:
			node.add_child(_count_label(counts[data]))
		if on_hover.is_valid():
			node.hovered.connect(on_hover)
		node.move_to(target, 0.0, 0.25 + 0.02 * i)
		_cards.append(node)
	_title.text = "%s — %d carte%s" % [title, cards.size(), "s" if cards.size() > 1 else ""]
	_empty.visible = cards.is_empty()
	visible = true


## Taille des cartes pour que `count` cartes sur `columns` colonnes tiennent sur le tapis.
func _fit(count: int, columns: int) -> float:
	var rows: int = ceili(count / float(columns))
	var by_width: float = AREA.x / (SPACING_X * columns)
	var by_depth: float = AREA.y / (SPACING_Z * rows)
	return minf(MAX_SIZE, minf(by_width, by_depth))


func close() -> void:
	if not visible:
		return
	_clear()
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _clear() -> void:
	for node: Card3D in _cards:
		if on_hover.is_valid():
			on_hover.call(node, false)
		node.queue_free()
	_cards.clear()


## Un jeton de laiton dans le coin de la carte : « ×2 ».
func _count_label(count: int) -> Node3D:
	var token := Node3D.new()
	token.position = Vector3(Card3D.WIDTH / 2.0 - 0.05, Card3D.THICKNESS + 0.012, -Card3D.LENGTH / 2.0 + 0.05)
	Props.tube(token, 0.1, 0.105, 0.02, Vector3.ZERO, Props.plain(Color(0.86, 0.64, 0.27), 0.35, 0.5), 28)
	Props.tube(token, 0.083, 0.083, 0.022, Vector3(0, 0.001, 0), Props.plain(Color(0.28, 0.12, 0.13), 0.6), 28)
	var label := Label3D.new()
	label.text = "×%d" % count
	label.font = Style.title_font()
	label.font_size = 56
	label.pixel_size = 0.0019
	label.outline_size = 0
	label.modulate = Color(1.0, 0.92, 0.72)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.position = Vector3(0, 0.014, 0)
	token.add_child(label)
	return token


func _build() -> void:
	# La table s'assombrit derrière le tiroir.
	var veil: Material = Props.plain(Color(0.02, 0.01, 0.03, 0.6))
	(veil as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(veil as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shade: MeshInstance3D = Props.box(self, Vector3(16, 0.002, 12), CENTER - Vector3(0, 0.13, 0), veil)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le tiroir : fond de feutre, filet doré, bords de bois et coins de laiton.
	var size: Vector2 = CLOTH_SIZE
	Props.box(self, Vector3(size.x, 0.02, size.y), CENTER - Vector3(0, 0.01, 0), Props.speckle(Color(0.2, 0.1, 0.13), Color(0.16, 0.075, 0.1), 2.0, 90.0))
	var gold: Material = Props.plain(Color(0.78, 0.58, 0.28), 0.45, 0.35)
	var wood: Material = Props.wood(Color(0.4, 0.24, 0.14), 0.3)
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(size.x - 0.2, 0.006, 0.014), CENTER + Vector3(0, 0.001, side * (size.y / 2.0 - 0.1)), gold)
		Props.box(self, Vector3(0.014, 0.006, size.y - 0.2), CENTER + Vector3(side * (size.x / 2.0 - 0.1), 0.001, 0), gold)
		Props.box(self, Vector3(size.x + 0.28, 0.16, 0.14), CENTER + Vector3(0, -0.02, side * (size.y / 2.0 + 0.07)), wood)
		Props.box(self, Vector3(0.14, 0.16, size.y), CENTER + Vector3(side * (size.x / 2.0 + 0.07), -0.02, 0), wood)
		for front: float in [-1.0, 1.0]:
			Props.box(self, Vector3(0.2, 0.17, 0.2), CENTER + Vector3(side * (size.x / 2.0 + 0.05), -0.018, front * (size.y / 2.0 + 0.05)), gold)
	# Le tiroir attrape les clics (et cache les cartes de la table dessous) : un clic referme.
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16, 0.02, 12)
	shape.shape = box
	area.position = CENTER - Vector3(0, 0.01, 0)
	area.add_child(shape)
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(area)
	# Le titre est gravé sur une plaque de laiton.
	var plate: Vector3 = CENTER + Vector3(0, 0.02, -size.y / 2.0 + 0.2)
	Props.box(self, Vector3(2.5, 0.03, 0.27), plate, gold)
	Props.box(self, Vector3(2.42, 0.032, 0.2), plate + Vector3(0, 0.001, 0), Props.plain(Color(0.93, 0.82, 0.58), 0.5))
	for x: float in [-1.17, 1.17]:
		Props.ball(self, 0.022, plate + Vector3(x, 0.018, 0), Props.plain(Color(0.45, 0.32, 0.16), 0.4, 0.5), Vector3(1, 0.4, 1))
	_title = _flat_label(60, Color(0.25, 0.13, 0.08))
	_title.font = Style.title_font()
	_title.pixel_size = 0.0025
	_title.position = plate + Vector3(0, 0.02, 0)
	_subtitle = _flat_label(44, Color(0.88, 0.76, 0.66))
	_subtitle.pixel_size = 0.0024
	_subtitle.position = CENTER + Vector3(0, 0.01, -size.y / 2.0 + 0.45)
	var help := _flat_label(40, Color(0.72, 0.6, 0.52))
	help.pixel_size = 0.0022
	help.text = "Clique à côté des cartes pour refermer"
	help.position = CENTER + Vector3(0, 0.01, size.y / 2.0 - 0.19)
	_empty = _flat_label(60, Color(0.88, 0.76, 0.66))
	_empty.font = Style.title_font()
	_empty.pixel_size = 0.0028
	_empty.text = "Aucune carte."
	_empty.position = CENTER + Vector3(0, 0.01, 0)


func _flat_label(font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.pixel_size = 0.004
	label.outline_size = 0
	label.modulate = color
	label.rotation_degrees = Vector3(-90, 0, 0)
	add_child(label)
	return label
