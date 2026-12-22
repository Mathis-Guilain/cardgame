class_name PathChoice
extends Node3D
## Choix entre les deux événements, posé sur la table : un chemin de pierres qui se
## sépare en deux, avec au bout l'objet de chaque événement en miniature (stand,
## coffre, autel, établi). Aucun texte, et la caméra ne bouge pas.
## Affichage seulement : ZoneRun décide ce qui est proposé.

signal chosen(event_type: int)

## Départ du chemin (côté joueur), séparation, et bout du chemin de droite.
const START := Vector3(0, 0, 2.3)
const FORK := Vector3(0, 0, 1.15)
const PATH_END := Vector3(1.2, 0, -0.55)
const TRUNK_STONES: int = 5
const BRANCH_STONES: int = 8
## Temps entre deux pierres qui se posent.
const STONE_STEP: float = 0.05

## Ne réagit à la souris que quand le chemin est posé.
var active: bool = false:
	set(value):
		active = value
		_refresh_lit()

## Chemin sous la souris (-1 = aucun).
var hovered: int = -1

var _decor: Node3D
var _choices: Array[int] = []
var _props: Array[Node3D] = []
var _prop_sizes: Array[float] = []
var _path_materials: Array[StandardMaterial3D] = []
var _spots: Array[SpotLight3D] = []
## Tout ce qui se pose pendant l'ouverture, dans l'ordre : [nœud, taille finale].
var _pieces: Array[Array] = []
var _prop_tweens: Array[Tween] = [null, null]


## `props` : pour chaque type d'événement, sa miniature (cette scène la garde).
func open(choices: Array[int], props: Dictionary, place: StringName) -> void:
	var outdoor: bool = place == &"stand"
	close()
	_choices = choices.duplicate()
	_decor = Node3D.new()
	add_child(_decor)
	var stone: Color = Color(0.66, 0.58, 0.45) if outdoor else Color(0.5, 0.5, 0.53)
	var trunk: StandardMaterial3D = _material(stone)
	for i: int in TRUNK_STONES:
		_add_stone(START.lerp(FORK, i / float(TRUNK_STONES - 1)), i, trunk)
	_build_signpost()
	Props.light(_decor, Vector3(0, 1.5, 1.7), Color(1.0, 0.78, 0.5), 1.3, 2.6)
	for i: int in _choices.size():
		_build_branch(i, stone)
	_build_scenery(place)
	for i: int in _choices.size():
		_place_prop(i, props[_choices[i]])
	visible = true


func close() -> void:
	visible = false
	_choices.clear()
	_props.clear()
	_prop_sizes.clear()
	_path_materials.clear()
	_spots.clear()
	_pieces.clear()
	hovered = -1
	active = false
	if _decor != null:
		_decor.queue_free()
		_decor = null


func pick(index: int) -> void:
	if not active or index >= _choices.size():
		return
	active = false
	chosen.emit(_choices[index])


func hover(index: int) -> void:
	hovered = index
	_refresh_lit()


## Les pierres se posent une à une depuis le joueur, puis les objets apparaissent.
## Rend la durée (sans Tempo).
func play_opening(delay: float) -> float:
	var at: float = delay
	for piece: Array in _pieces:
		var node: Node3D = piece[0]
		node.scale = Vector3.ONE * 0.01
		var pop: Tween = node.create_tween()
		pop.tween_property(node, "scale", piece[1], Tempo.of(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(Tempo.of(at))
		if node is MeshInstance3D:  # une pierre
			Sounds.play(&"stone", Tempo.of(at), 0.12)
		at += STONE_STEP
	return at + 0.25


## L'objet choisi grandit et prend sa place (`target`) ; tout le reste rentre dans la table.
## Rend la durée (sans Tempo).
func play_choice(event_type: int, target: Vector3) -> float:
	var picked: Node3D = _props[_choices.find(event_type)]
	for tween: Tween in _prop_tweens:
		if tween != null:
			tween.kill()
	for piece: Array in _pieces:
		var node: Node3D = piece[0]
		if node != picked:
			node.create_tween().tween_property(node, "scale", Vector3.ONE * 0.01, Tempo.of(0.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for spot: SpotLight3D in _spots:
		spot.create_tween().tween_property(spot, "light_energy", 0.0, Tempo.of(0.4))
	var move: Tween = picked.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(picked, "position", target, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	move.tween_property(picked, "rotation:y", 0.0, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	move.tween_property(picked, "scale", Vector3.ONE, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	return 0.95


func _side_of(index: int) -> float:
	return -1.0 if index == 0 else 1.0


## Les pierres du chemin survolé s'éclairent et son objet grossit un peu.
func _refresh_lit() -> void:
	for i: int in _spots.size():
		var lit: bool = active and i == hovered
		_path_materials[i].emission_energy_multiplier = 0.45 if lit else 0.0
		_spots[i].light_energy = 9.0 if lit else 3.0
		if not active:
			continue
		if _prop_tweens[i] != null:
			_prop_tweens[i].kill()
		_prop_tweens[i] = _props[i].create_tween()
		_prop_tweens[i].tween_property(_props[i], "scale", Vector3.ONE * _prop_sizes[i] * (1.15 if lit else 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_branch(index: int, stone: Color) -> void:
	var side: float = _side_of(index)
	var end := Vector3(side * PATH_END.x, 0, PATH_END.z)
	var material: StandardMaterial3D = _material(stone)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.75, 0.35)
	material.emission_energy_multiplier = 0.0
	_path_materials.append(material)
	# Le chemin tourne vers son côté, puis remonte vers l'objet.
	var bend := Vector3(side * 1.15, 0, FORK.z - 0.1)
	for i: int in BRANCH_STONES:
		var t: float = (i + 1) / float(BRANCH_STONES + 1)
		_add_stone(FORK.lerp(bend, t).lerp(bend.lerp(end, t), t), i + 7 * (index + 1), material)

	var spot := SpotLight3D.new()
	spot.position = end + Vector3(0, 3.0, 1.2)
	spot.light_color = Color(1.0, 0.85, 0.6)
	spot.spot_range = 5.0
	spot.spot_angle = 20.0
	_decor.add_child(spot)
	spot.basis = Basis.looking_at(end - spot.position)
	_spots.append(spot)

	# Toute la moitié de la table est cliquable.
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.85, 0.9, 2.6)
	shape.shape = box
	area.position = Vector3(side * 1.0, 0.45, 0.0)
	area.add_child(shape)
	area.mouse_entered.connect(hover.bind(index))
	area.mouse_exited.connect(func() -> void:
		if hovered == index:
			hover(-1))
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			pick(index))
	_decor.add_child(area)


func _place_prop(index: int, prop: Node3D) -> void:
	prop.position = Vector3(_side_of(index) * PATH_END.x, 0, PATH_END.z)
	prop.rotation.y = -_side_of(index) * 0.2
	_decor.add_child(prop)
	_props.append(prop)
	_prop_sizes.append(prop.scale.x)
	_pieces.append([prop, prop.scale])


## Une pierre plate, un peu décalée et tournée (`order` rend chacune différente).
func _add_stone(at: Vector3, order: int, material: StandardMaterial3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.115
	mesh.height = 0.03
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.material = material
	var stone := MeshInstance3D.new()
	stone.mesh = mesh
	stone.position = at + Vector3(0.05 * sin(order * 2.4), 0.015, 0)
	stone.rotation.y = order * 1.3
	_add_piece(stone, Vector3(1.15 + 0.2 * sin(order * 1.7), 1.0, 0.85))


func _add_piece(node: Node3D, size: Vector3 = Vector3.ONE) -> void:
	node.scale = size
	_decor.add_child(node)
	_pieces.append([node, size])


## Petit poteau à deux flèches, sans rien d'écrit.
func _build_signpost() -> void:
	var wood := Color(0.42, 0.28, 0.16)
	var post := Node3D.new()
	post.position = FORK + Vector3(0, 0, -0.35)
	_add_box(post, Vector3(0.045, 0.42, 0.045), Vector3(0, 0.21, 0), wood)
	for side: float in [-1.0, 1.0]:
		var plank: MeshInstance3D = _add_box(post, Vector3(0.28, 0.1, 0.025), Vector3(side * 0.12, 0.4 if side < 0 else 0.26, 0.05), wood.lightened(0.25))
		plank.rotation = Vector3(-0.9, 0, -side * 0.08)  # penchée vers la caméra
		var tip: MeshInstance3D = _add_box(plank, Vector3(0.071, 0.071, 0.025), Vector3(side * 0.14, 0, 0), wood.lightened(0.25))
		tip.rotation.z = PI / 4.0
	_add_piece(post)


## Au stand : quelques petits sapins. Au garage : des cartons. Dans la serre : des pots.
## Dans la chambre froide : des blocs de glace. Au grenier : des piles de livres.
func _build_scenery(place: StringName) -> void:
	for spot: Vector3 in [Vector3(0.0, 0.34, 0.0), Vector3(-0.28, 0.24, -0.35), Vector3(0.3, 0.28, -0.3), Vector3(-0.62, 0.26, 1.75), Vector3(0.66, 0.3, 1.8)]:
		var tall: float = spot.y  # y sert de taille
		var node := Node3D.new()
		node.position = Vector3(spot.x, 0, spot.z)
		if place == &"stand":
			_add_box(node, Vector3(0.04, 0.08, 0.04), Vector3(0, 0.04, 0), Color(0.3, 0.2, 0.12))
			for level: int in 3:
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = tall * (0.45 - 0.1 * level)
				cone.height = tall * 0.6
				cone.material = _material(Color(0.13, 0.3, 0.17).lightened(0.06 * level))
				var leaves := MeshInstance3D.new()
				leaves.mesh = cone
				leaves.position.y = 0.07 + tall * (0.3 + 0.32 * level)
				node.add_child(leaves)
		elif place == &"greenhouse":
			Props.tube(node, tall * 0.42, tall * 0.3, tall * 0.55, Vector3(0, tall * 0.28, 0), Props.plain(Color(0.72, 0.36, 0.22)))
			Props.ring(node, tall * 0.36, tall * 0.48, Vector3(0, tall * 0.55, 0), Props.plain(Color(0.78, 0.42, 0.27)))
			for i: int in 6:
				var blade: MeshInstance3D = Props.ball(node, tall * 0.42, Vector3(cos(i * 1.05) * tall * 0.26, tall * (0.85 + 0.08 * (i % 2)), sin(i * 1.05) * tall * 0.26), Props.plain(Color(0.24, 0.5, 0.24).lightened(0.08 * (i % 3))), Vector3(0.28, 1.0, 0.12))
				blade.rotation = Vector3(0.0, -i * 1.05, -0.55)
			Props.ink(node, 0.008)
		elif place == &"cold_room":
			var ice: MeshInstance3D = Props.box(node, Vector3(tall * 0.8, tall * 0.8, tall * 0.8), Vector3(0, tall * 0.36, 0), Props.plain(Color(0.6, 0.85, 0.97), 0.08))
			ice.rotation = Vector3(0.08, spot.x * 2.0, 0.1)
			Props.ball(node, tall * 0.5, Vector3(0, tall * 0.76, 0), Props.plain(ColdRoom.SNOW), Vector3(1.05, 0.35, 1.05))
			Props.ball(node, tall * 0.7, Vector3(tall * 0.2, 0, tall * 0.2), Props.plain(ColdRoom.SNOW), Vector3(1.2, 0.3, 1.0))
			Props.ink(node, 0.008)
		elif place == &"attic":
			for i: int in 3:  # des livres, une valise en haut
				var book: MeshInstance3D = Props.box(node, Vector3(tall * (0.95 - 0.1 * i), tall * 0.22, tall * 0.7), Vector3(0, tall * (0.12 + 0.23 * i), 0), Props.plain([Color(0.55, 0.24, 0.26), Color(0.28, 0.42, 0.5), Color(0.72, 0.52, 0.28)][(i + int(spot.x > 0.0)) % 3]))
				book.rotation.y = 0.5 * sin(i * 2.1 + spot.x * 5.0)
			Props.ball(node, tall * 0.13, Vector3(0, tall * 0.85, 0), Props.plain(Color(0.78, 0.24, 0.28)))
			Props.ink(node, 0.008)
		elif place == &"memories":
			for i: int in 3:  # des boîtes de film, un cornet de pop-corn dessus
				Props.tube(node, tall * (0.5 - 0.05 * i), tall * (0.5 - 0.05 * i), tall * 0.17, Vector3(0.02 * sin(i * 2.0), tall * (0.09 + 0.18 * i), 0), Props.plain(Color(0.7, 0.72, 0.77), 0.3, 0.5), 22)
			Props.tube(node, tall * 0.2, tall * 0.13, tall * 0.4, Vector3(0, tall * 0.74, 0), Props.plain(Color(0.8, 0.2, 0.2)), 12)
			for i: int in 5:
				Props.ball(node, tall * 0.1, Vector3(cos(i * 1.3) * tall * 0.11, tall * 0.97, sin(i * 1.3) * tall * 0.11), Props.plain(Color(1.0, 0.94, 0.75)))
			Props.ink(node, 0.008)
		elif place == &"void":
			for i: int in 2:  # des cartes vierges plantées là
				var blank: MeshInstance3D = Props.box(node, Vector3(tall * 0.62, tall * 0.9, 0.014), Vector3(tall * 0.42 * i, tall * (0.42 - 0.06 * i), -tall * 0.2 * i), Props.plain(Color(0.93, 0.92, 0.89)))
				blank.rotation = Vector3(-0.14, spot.x * 1.5 + 0.4 * i, 0.12 - 0.26 * i)
			Props.ink(node, 0.008)
		else:
			_add_box(node, Vector3(tall, tall * 0.75, tall), Vector3(0, tall * 0.375, 0), Color(0.55, 0.4, 0.24))
			_add_box(node, Vector3(tall * 0.2, 0.004, tall), Vector3(0, tall * 0.75 + 0.002, 0), Color(0.75, 0.62, 0.42))
			node.rotation.y = spot.x * 2.0 + 0.3
		_add_piece(node)


func _add_box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
