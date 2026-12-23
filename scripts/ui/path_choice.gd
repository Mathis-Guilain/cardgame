class_name PathChoice
extends Node3D
## Choix entre les deux événements, posé sur la table : la maquette d'un petit terrain aux
## couleurs de la zone. Un sentier pavé s'y sépare en deux, avec au bout l'objet de chaque
## événement en miniature (stand, coffre, autel, établi). Les lanternes du chemin survolé
## s'allument. Aucun texte, et la caméra ne bouge pas.
## Affichage seulement : ZoneRun décide ce qui est proposé.

signal chosen(event_type: int)

## Départ du chemin (côté joueur), séparation, et bout du chemin de droite.
const START := Vector3(0, 0, 2.3)
const FORK := Vector3(0, 0, 1.15)
const PATH_END := Vector3(1.2, 0, -0.55)
## Le socle de la maquette : demi-largeur, bords du fond et de devant, épaisseur sous le sol.
const HALF: float = 1.7
const BACK: float = -1.2
const FRONT: float = 2.4
## Largeur du sentier, et temps entre deux rangées de pavés.
const PATH_WIDTH: float = 0.17
const ROW_STEP: float = 0.055
const LANTERNS: int = 3
const CREAM := Color(0.82, 0.76, 0.62)
## Où poussent sapins, cartons, pots… : x et z sont la place, y la taille.
const SCENERY: Array[Vector3] = [
	Vector3(0.0, 0.36, 0.1), Vector3(-0.3, 0.25, -0.3), Vector3(0.33, 0.3, -0.24), Vector3(0.05, 0.27, -0.62), Vector3(-0.42, 0.34, -0.9), Vector3(0.45, 0.32, -0.95),
	Vector3(-0.62, 0.27, 1.8), Vector3(0.66, 0.31, 1.85), Vector3(-1.05, 0.35, 1.62), Vector3(1.12, 0.29, 1.58), Vector3(-1.45, 0.26, 2.1), Vector3(1.48, 0.33, 2.05), Vector3(-0.95, 0.2, 2.15), Vector3(1.0, 0.21, 2.18),
	Vector3(-0.4, 0.2, 0.42), Vector3(0.42, 0.19, 0.45),
]

## Couleurs du terrain de chaque zone : [sol, sol des bosses, terre du sentier, pavés, tranche].
const LANDS: Dictionary = {
	&"stand": [Color(0.24, 0.33, 0.15), Color(0.34, 0.4, 0.2), Color(0.42, 0.31, 0.2), Color(0.66, 0.6, 0.5), Color(0.3, 0.2, 0.13)],
	&"garage": [Color(0.3, 0.3, 0.32), Color(0.4, 0.39, 0.4), Color(0.22, 0.21, 0.22), Color(0.6, 0.57, 0.5), Color(0.24, 0.23, 0.24)],
	&"greenhouse": [Color(0.24, 0.2, 0.12), Color(0.24, 0.38, 0.17), Color(0.4, 0.3, 0.19), Color(0.68, 0.45, 0.34), Color(0.22, 0.15, 0.1)],
	&"cold_room": [Color(0.68, 0.76, 0.83), Color(0.84, 0.9, 0.95), Color(0.46, 0.58, 0.67), Color(0.62, 0.82, 0.93), Color(0.42, 0.56, 0.68)],
	&"attic": [Color(0.4, 0.27, 0.19), Color(0.5, 0.35, 0.25), Color(0.44, 0.15, 0.16), Color(0.72, 0.54, 0.34), Color(0.27, 0.17, 0.12)],
	&"memories": [Color(0.33, 0.1, 0.13), Color(0.43, 0.14, 0.17), Color(0.16, 0.12, 0.14), Color(0.8, 0.66, 0.36), Color(0.2, 0.08, 0.1)],
	&"void": [Color(0.82, 0.82, 0.84), Color(0.9, 0.9, 0.92), Color(0.66, 0.67, 0.71), Color(0.95, 0.95, 0.96), Color(0.7, 0.7, 0.74)],
}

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
## Pour chaque chemin, le verre de ses lanternes et la lueur qu'elles jettent au sol.
var _glasses: Array[StandardMaterial3D] = []
var _glows: Array[OmniLight3D] = []
## Le tracé du tronc et des deux chemins, en points serrés.
var _routes: Array[PackedVector3Array] = []
var _hills := FastNoiseLite.new()
## Tout ce qui se pose pendant l'ouverture : [nœud, taille finale, quand].
var _pieces: Array[Array] = []
var _prop_tweens: Array[Tween] = [null, null]


## `props` : pour chaque type d'événement, sa miniature (cette scène la garde).
func open(choices: Array[int], props: Dictionary, place: StringName) -> void:
	close()
	_choices = choices.duplicate()
	_decor = Node3D.new()
	add_child(_decor)
	var land: Array = LANDS.get(place, LANDS[&"garage"])
	_hills.seed = 7
	_hills.frequency = 0.62
	_trace_routes()
	_build_land(land)
	_pave(0, land[3], 0.3)
	_build_signpost()
	Props.light(_decor, Vector3(0, 1.9, 1.3), Color(1.0, 0.8, 0.56), 2.2, 4.6)
	for i: int in _choices.size():
		_build_branch(i, land[3])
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
	_glasses.clear()
	_glows.clear()
	_routes.clear()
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


## Le terrain sort de la table, le sentier se pave jusqu'aux objets, et tout pousse autour.
## Rend la durée (sans Tempo).
func play_opening(delay: float) -> float:
	var end: float = delay
	for piece: Array in _pieces:
		var node: Node3D = piece[0]
		var at: float = delay + float(piece[2])
		node.scale = Vector3.ONE * 0.01
		var pop: Tween = node.create_tween()
		pop.tween_property(node, "scale", piece[1], Tempo.of(0.28)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(Tempo.of(at))
		if node.has_meta(&"stone"):
			Sounds.play(&"stone", Tempo.of(at), 0.12)
		end = maxf(end, at)
	return end + 0.28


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
	for spot: Light3D in _spots + _glows:
		spot.create_tween().tween_property(spot, "light_energy", 0.0, Tempo.of(0.4))
	var move: Tween = picked.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(picked, "position", target, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	move.tween_property(picked, "rotation:y", 0.0, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	move.tween_property(picked, "scale", Vector3.ONE, Tempo.of(0.7)).set_delay(Tempo.of(0.2))
	return 0.95


func _side_of(index: int) -> float:
	return -1.0 if index == 0 else 1.0


## Les lanternes du chemin survolé s'allument, ses pavés luisent, et son objet grossit un peu.
func _refresh_lit() -> void:
	for i: int in _spots.size():
		var lit: bool = active and i == hovered
		_path_materials[i].emission_energy_multiplier = 0.45 if lit else 0.0
		_spots[i].light_energy = 9.0 if lit else 3.5
		_glasses[i].emission_energy_multiplier = 3.2 if lit else 0.35
		_glows[i].light_energy = 1.7 if lit else 0.15
		if not active:
			continue
		if _prop_tweens[i] != null:
			_prop_tweens[i].kill()
		_prop_tweens[i] = _props[i].create_tween()
		_prop_tweens[i].tween_property(_props[i], "scale", Vector3.ONE * _prop_sizes[i] * (1.15 if lit else 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_branch(index: int, stone: Color) -> void:
	var side: float = _side_of(index)
	var end := Vector3(side * PATH_END.x, 0, PATH_END.z)
	var material: StandardMaterial3D = Props.plain(stone, 0.75)
	material.emission_enabled = true
	material.emission = Color(0.8, 0.5, 0.2)
	material.emission_energy_multiplier = 0.0
	_path_materials.append(material)
	_pave(index + 1, stone, 0.3 + 7 * ROW_STEP, material)
	_build_lanterns(index)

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
	prop.position = Vector3(_side_of(index) * PATH_END.x, _height(_side_of(index) * PATH_END.x, PATH_END.z), PATH_END.z)
	prop.rotation.y = -_side_of(index) * 0.2
	_decor.add_child(prop)
	_props.append(prop)
	_prop_sizes.append(prop.scale.x)
	_pieces.append([prop, prop.scale, 1.15])


# --- Le terrain ------------------------------------------------------------------

## Le tronc va tout droit ; chaque chemin tourne vers son côté, puis remonte vers l'objet.
func _trace_routes() -> void:
	var trunk := PackedVector3Array()
	for i: int in 25:
		var t: float = i / 24.0
		trunk.append((START + Vector3(0, 0, 0.06)).lerp(FORK, t) + Vector3(0.07 * sin(t * PI * 1.4), 0, 0))
	_routes.append(trunk)
	for side: float in [-1.0, 1.0]:
		var bend := Vector3(side * 1.3, 0, FORK.z - 0.05)
		var end := Vector3(side * PATH_END.x, 0, PATH_END.z + 0.3)
		var branch := PackedVector3Array()
		for i: int in 33:
			var t: float = i / 32.0
			branch.append(trunk[-1].lerp(bend, t).lerp(bend.lerp(end, t), t))
		_routes.append(branch)


## Distance au sentier (ou à la clairière d'un objet) : 0 dessus.
func _off_path(x: float, z: float) -> float:
	var spot := Vector3(x, 0, z)
	var best: float = INF
	for route: PackedVector3Array in _routes:
		for i: int in range(0, route.size(), 2):
			best = minf(best, route[i].distance_to(spot))
	for side: float in [-1.0, 1.0]:
		best = minf(best, maxf(Vector3(side * PATH_END.x, 0, PATH_END.z).distance_to(spot) - 0.42, 0.0))
	return best


## Hauteur du terrain : plat sur le sentier, bosselé ailleurs.
func _height(x: float, z: float) -> float:
	var away: float = smoothstep(PATH_WIDTH, 0.62, _off_path(x, z))
	return 0.05 + away * (0.035 + 0.16 * maxf(_hills.get_noise_2d(x, z) + 0.32, 0.0))


## Le sol en relief et ses tranches, comme un morceau de terre découpé, dans un cadre de bois.
func _build_land(land: Array) -> void:
	const COLUMNS: int = 60
	const ROWS: int = 64
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := PackedFloat32Array()
	for row: int in ROWS + 1:
		for column: int in COLUMNS + 1:
			var x: float = lerpf(-HALF, HALF, column / float(COLUMNS))
			var z: float = lerpf(BACK, FRONT, row / float(ROWS))
			var high: float = _height(x, z)
			heights.append(high)
			var off: float = _off_path(x, z)
			var tone: Color = (land[0] as Color).lerp(land[1], smoothstep(0.08, 0.17, high))
			tone = (land[2] as Color).lerp(tone, smoothstep(PATH_WIDTH * 0.85, PATH_WIDTH * 1.35, off + 0.03 * _hills.get_noise_2d(x * 7.0, z * 7.0)))
			tool.set_color(Props.grade(tone).srgb_to_linear())
			tool.add_vertex(Vector3(x, high, z))
	for row: int in ROWS:
		for column: int in COLUMNS:
			var a: int = row * (COLUMNS + 1) + column
			var b: int = a + COLUMNS + 1
			for corner: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(corner)
	tool.generate_normals()
	var ground: StandardMaterial3D = Props.plain(Color.WHITE, 0.92)
	ground.albedo_color = Color(1.35, 1.35, 1.35)
	ground.vertex_color_use_as_albedo = true
	var island := Node3D.new()
	var soil := MeshInstance3D.new()
	soil.mesh = tool.commit()
	soil.material_override = ground
	island.add_child(soil)
	# Les tranches de devant et des côtés (celle du fond ne se voit pas).
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims: Array = [
		range(COLUMNS + 1).map(func(i: int) -> int: return ROWS * (COLUMNS + 1) + i),
		range(ROWS + 1).map(func(i: int) -> int: return i * (COLUMNS + 1)),
		range(ROWS + 1).map(func(i: int) -> int: return (ROWS - i) * (COLUMNS + 1) + COLUMNS),
	]
	for rim: Array in rims:
		for i: int in rim.size() - 1:
			var spots: Array[Vector3] = []
			for corner: int in [rim[i], rim[i + 1]]:
				@warning_ignore("integer_division")
				var row: int = corner / (COLUMNS + 1)
				spots.append(Vector3(lerpf(-HALF, HALF, corner % (COLUMNS + 1) / float(COLUMNS)), heights[corner], lerpf(BACK, FRONT, row / float(ROWS))))
			var low_a := Vector3(spots[0].x, 0, spots[0].z)
			var low_b := Vector3(spots[1].x, 0, spots[1].z)
			for point: Vector3 in [spots[0], spots[1], low_b, spots[0], low_b, low_a]:
				edge.add_vertex(point)
	edge.generate_normals()
	var cut := MeshInstance3D.new()
	cut.mesh = edge.commit()
	var earth: StandardMaterial3D = Props.plain(land[4], 0.95)
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cut.material_override = earth
	island.add_child(cut)
	var frame: Material = Props.wood(Color(0.3, 0.19, 0.12), 0.3)
	var middle: float = (BACK + FRONT) / 2.0
	for side: float in [-1.0, 1.0]:
		Props.box(island, Vector3(0.07, 0.075, FRONT - BACK + 0.14), Vector3(side * (HALF + 0.035), 0.0375, middle), frame)
	for z: float in [BACK - 0.035, FRONT + 0.035]:
		Props.box(island, Vector3(HALF * 2.0, 0.075, 0.07), Vector3(0, 0.0375, z), frame)
	_add_piece(island, 0.0)


## Des rangées de pavés ronds le long d'un tracé (0 : le tronc, 1 et 2 : les chemins).
func _pave(route: int, stone: Color, from: float, material: StandardMaterial3D = null) -> void:
	if material == null:
		material = Props.plain(stone, 0.75)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11 + route
	var points: PackedVector3Array = _routes[route]
	var step: int = 3
	for i: int in range(1, points.size() - 1, step):
		var along: Vector3 = (points[i + 1] - points[i - 1]).normalized()
		var across := Vector3(along.z, 0, -along.x)
		var row := Node3D.new()
		row.position = Vector3(points[i].x, 0.05, points[i].z)
		row.set_meta(&"stone", true)
		for k: int in 3:
			var slide: Vector3 = across * ((k - 1) * 0.098 + dice.randf_range(-0.012, 0.012)) + along * dice.randf_range(-0.02, 0.02) + along * (0.035 if k == 1 else 0.0)
			var pebble: MeshInstance3D = Props.ball(row, 0.05, slide, material, Vector3(dice.randf_range(0.88, 1.1), 0.42, dice.randf_range(0.8, 1.05)))
			pebble.rotation.y = dice.randf() * TAU
		@warning_ignore("integer_division")
		_add_piece(row, from + ROW_STEP * (i / step))


## Trois petites lanternes au bord du chemin : elles s'allument quand on le survole.
func _build_lanterns(index: int) -> void:
	var side: float = _side_of(index)
	var glass: StandardMaterial3D = Props.glowing(Color(1.0, 0.68, 0.3), 0.35)
	_glasses.append(glass)
	var iron: Material = Props.plain(Color(0.12, 0.11, 0.12), 0.5, 0.4)
	var points: PackedVector3Array = _routes[index + 1]
	for i: int in LANTERNS:
		var k: int = [9, 18, 27][i]
		var along: Vector3 = (points[k + 1] - points[k - 1]).normalized()
		# À l'extérieur du virage, puis à l'intérieur.
		var at: Vector3 = points[k] + Vector3(along.z, 0, -along.x) * 0.25 * side * (1.0 if i == 1 else -1.0)
		var post := Node3D.new()
		post.position = Vector3(at.x, _height(at.x, at.z), at.z)
		Props.tube(post, 0.011, 0.015, 0.24, Vector3(0, 0.12, 0), iron, 8)
		Props.ball(post, 0.036, Vector3(0, 0.275, 0), glass, Vector3(1, 1.15, 1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Props.tube(post, 0.008, 0.05, 0.035, Vector3(0, 0.33, 0), iron, 8)
		Props.tube(post, 0.036, 0.03, 0.014, Vector3(0, 0.237, 0), iron, 8)
		_add_piece(post, 0.75 + 0.12 * i)
	var glow: OmniLight3D = Props.light(_decor, points[18] + Vector3(0, 0.42, 0), Color(1.0, 0.7, 0.36), 0.15, 1.9)
	_glows.append(glow)


func _add_piece(node: Node3D, when: float) -> void:
	_decor.add_child(node)
	_pieces.append([node, node.scale, when])


## Petit poteau à deux flèches, sans rien d'écrit.
func _build_signpost() -> void:
	var wood := Color(0.42, 0.28, 0.16)
	var post := Node3D.new()
	post.position = Vector3(FORK.x, _height(FORK.x, FORK.z - 0.36), FORK.z - 0.36)
	_add_box(post, Vector3(0.045, 0.42, 0.045), Vector3(0, 0.21, 0), wood)
	for side: float in [-1.0, 1.0]:
		var plank: MeshInstance3D = _add_box(post, Vector3(0.28, 0.1, 0.025), Vector3(side * 0.12, 0.4 if side < 0 else 0.26, 0.05), wood.lightened(0.25))
		plank.rotation = Vector3(-0.9, 0, -side * 0.08)  # penchée vers la caméra
		var tip: MeshInstance3D = _add_box(plank, Vector3(0.071, 0.071, 0.025), Vector3(side * 0.14, 0, 0), wood.lightened(0.25))
		tip.rotation.z = PI / 4.0
	_add_piece(post, 0.6)


## Au stand : quelques petits sapins. Au garage : des cartons. Dans la serre : des pots.
## Dans la chambre froide : des blocs de glace. Au grenier : des piles de livres.
func _build_scenery(place: StringName) -> void:
	var order: int = 0
	for spot: Vector3 in SCENERY:
		var tall: float = spot.y  # y sert de taille
		var node := Node3D.new()
		node.position = Vector3(spot.x, _height(spot.x, spot.z) - 0.01, spot.z)
		order += 1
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
		elif place == &"cold_room":
			var ice: MeshInstance3D = Props.box(node, Vector3(tall * 0.8, tall * 0.8, tall * 0.8), Vector3(0, tall * 0.36, 0), Props.plain(Color(0.6, 0.85, 0.97), 0.08))
			ice.rotation = Vector3(0.08, spot.x * 2.0, 0.1)
			Props.ball(node, tall * 0.5, Vector3(0, tall * 0.76, 0), Props.plain(ColdRoom.SNOW), Vector3(1.05, 0.35, 1.05))
			Props.ball(node, tall * 0.7, Vector3(tall * 0.2, 0, tall * 0.2), Props.plain(ColdRoom.SNOW), Vector3(1.2, 0.3, 1.0))
		elif place == &"attic":
			for i: int in 3:  # des livres, une valise en haut
				var book: MeshInstance3D = Props.box(node, Vector3(tall * (0.95 - 0.1 * i), tall * 0.22, tall * 0.7), Vector3(0, tall * (0.12 + 0.23 * i), 0), Props.plain([Color(0.55, 0.24, 0.26), Color(0.28, 0.42, 0.5), Color(0.72, 0.52, 0.28)][(i + int(spot.x > 0.0)) % 3]))
				book.rotation.y = 0.5 * sin(i * 2.1 + spot.x * 5.0)
			Props.ball(node, tall * 0.13, Vector3(0, tall * 0.85, 0), Props.plain(Color(0.78, 0.24, 0.28)))
		elif place == &"memories":
			for i: int in 3:  # des boîtes de film, un cornet de pop-corn dessus
				Props.tube(node, tall * (0.5 - 0.05 * i), tall * (0.5 - 0.05 * i), tall * 0.17, Vector3(0.02 * sin(i * 2.0), tall * (0.09 + 0.18 * i), 0), Props.plain(Color(0.7, 0.72, 0.77), 0.3, 0.5), 22)
			Props.tube(node, tall * 0.2, tall * 0.13, tall * 0.4, Vector3(0, tall * 0.74, 0), Props.plain(Color(0.8, 0.2, 0.2)), 12)
			for i: int in 5:
				Props.ball(node, tall * 0.1, Vector3(cos(i * 1.3) * tall * 0.11, tall * 0.97, sin(i * 1.3) * tall * 0.11), Props.plain(Color(1.0, 0.94, 0.75)))
		elif place == &"void":
			for i: int in 2:  # des cartes vierges plantées là
				var blank: MeshInstance3D = Props.box(node, Vector3(tall * 0.62, tall * 0.9, 0.014), Vector3(tall * 0.42 * i, tall * (0.42 - 0.06 * i), -tall * 0.2 * i), Props.plain(Color(0.93, 0.92, 0.89)))
				blank.rotation = Vector3(-0.14, spot.x * 1.5 + 0.4 * i, 0.12 - 0.26 * i)
		else:
			_add_box(node, Vector3(tall, tall * 0.75, tall), Vector3(0, tall * 0.375, 0), Color(0.55, 0.4, 0.24))
			_add_box(node, Vector3(tall * 0.2, 0.004, tall), Vector3(0, tall * 0.75 + 0.002, 0), Color(0.75, 0.62, 0.42))
			node.rotation.y = spot.x * 2.0 + 0.3
		_add_piece(node, 0.45 + 0.05 * order)
	_build_undergrowth(place)


## Ce qui jonche le sol : herbe, gravats, mousse, neige, papiers…
func _build_undergrowth(place: StringName) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	var tufts: bool = place in [&"stand", &"greenhouse"]
	var spots: Array[Transform3D] = []
	for i: int in (900 if tufts else 240):
		var x: float = dice.randf_range(-HALF + 0.05, HALF - 0.05)
		var z: float = dice.randf_range(BACK + 0.05, FRONT - 0.05)
		if _off_path(x, z) < PATH_WIDTH * 1.25:
			continue
		var turn := Basis(Vector3.UP, dice.randf() * TAU)
		if tufts:
			turn = turn * Basis(Vector3.RIGHT, dice.randf_range(-0.5, 0.5))
		spots.append(Transform3D(turn.scaled_local(Vector3.ONE * dice.randf_range(0.6, 1.3)), Vector3(x, _height(x, z), z)))
	var litter := Node3D.new()
	var mesh: Mesh
	var paint: Material
	if tufts:
		var blade := CylinderMesh.new()
		blade.top_radius = 0.0
		blade.bottom_radius = 0.009
		blade.height = 0.085
		blade.radial_segments = 4
		blade.rings = 0
		mesh = blade
		paint = Props.plain(Color(0.36, 0.46, 0.2), 0.9)
	elif place in [&"attic", &"memories", &"void"]:  # des bouts de papier
		mesh = Props.box_mesh(Vector3(0.05, 0.004, 0.034), Props.plain(CREAM, 0.9))
		paint = Props.plain(CREAM, 0.9)
	else:  # des cailloux, ou des boules de neige
		var pebble := SphereMesh.new()
		pebble.radius = 0.017
		pebble.height = 0.024
		pebble.radial_segments = 8
		pebble.rings = 4
		mesh = pebble
		paint = Props.plain(ColdRoom.SNOW if place == &"cold_room" else Color(0.42, 0.4, 0.38), 0.9)
	RoomDetails.many(litter, mesh, paint, spots, 5, 0.45)
	_add_piece(litter, 0.4)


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
