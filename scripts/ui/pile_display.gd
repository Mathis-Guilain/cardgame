class_name PileDisplay
extends Node3D
## Montre les cartes d'une pile (deck ou défausse) en vraies cartes 3D, posées
## sur un tapis sombre au-dessus de la table. Affichage seulement.
##
## Les cartes identiques sont regroupées (« ×3 ») et triées par nom : on ne révèle
## jamais l'ordre de pioche. Un clic sur le tapis (ou Échap) referme.

signal closed()

## Hauteur du tapis : au-dessus du plateau, de l'autel et de l'établi.
const HEIGHT: float = 0.45
const CENTER := Vector3(0, HEIGHT, 0.55)
## Le tapis couvre aussi la main du joueur.
const CLOTH_SIZE := Vector2(4.3, 3.9)
const SPACING_X: float = 0.7
const SPACING_Z: float = 0.98
## Place pour les cartes sur le tapis (sous le titre).
const AREA := Vector2(4.1, 2.75)
## Les cartes sont agrandies quand il y en a peu, au plus de ce facteur.
const MAX_SIZE: float = 1.4

var instant: bool = false
## Appelé quand la souris passe sur une carte (pour l'infobulle de la table).
var on_hover: Callable

var _cards: Array[Card3D] = []
var _title: Label3D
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
func show_pile(title: String, cards: Array[CardInstance], from: Vector3) -> void:
	_clear()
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
			(row - (rows - 1) / 2.0) * SPACING_Z * size + 0.2)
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


func _count_label(count: int) -> Label3D:
	var label := Label3D.new()
	label.text = "×%d" % count
	label.font_size = 44
	label.pixel_size = 0.004
	label.outline_size = 8
	label.modulate = Color(1.0, 0.92, 0.7)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.position = Vector3(Card3D.WIDTH / 2.0 - 0.06, Card3D.THICKNESS + 0.01, Card3D.LENGTH / 2.0 - 0.02)
	return label


func _build() -> void:
	var cloth := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(CLOTH_SIZE.x, 0.02, CLOTH_SIZE.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.13, 0.08, 0.1)
	mesh.material = material
	cloth.mesh = mesh
	cloth.position = CENTER - Vector3(0, 0.01, 0)
	add_child(cloth)
	# Le tapis attrape les clics (et cache les cartes de la table dessous) : un clic referme.
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CLOTH_SIZE.x, 0.02, CLOTH_SIZE.y)
	shape.shape = box
	area.position = cloth.position
	area.add_child(shape)
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(area)

	_title = _flat_label(44, Color(1.0, 0.9, 0.65))
	_title.position = CENTER + Vector3(0, 0.01, -CLOTH_SIZE.y / 2.0 + 0.16)
	var help := _flat_label(32, Color(0.75, 0.68, 0.6))
	help.text = "Survole une carte pour la lire · clic sur le tapis ou Échap pour fermer"
	help.position = CENTER + Vector3(0, 0.01, -CLOTH_SIZE.y / 2.0 + 0.36)
	_empty = _flat_label(40, Color(0.8, 0.75, 0.7))
	_empty.text = "Aucune carte."
	_empty.position = CENTER + Vector3(0, 0.01, 0)


func _flat_label(font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.pixel_size = 0.004
	label.outline_size = 6
	label.modulate = color
	label.rotation_degrees = Vector3(-90, 0, 0)
	add_child(label)
	return label
