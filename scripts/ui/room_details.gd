class_name RoomDetails
extends RefCounted
## Tout ce qui rend un lieu habité et usé : feuillages, tuyaux, câbles, gravats, papiers,
## toiles d'araignée, taches… Ajouté par Room par-dessus le décor de chaque zone. Tout reste
## loin de la table (tests/test_view.gd le vérifie).

const FLOOR_Y: float = Room.FLOOR_Y
const WALL_Z: float = Room.WALL_Z

## Pour les vérifications sans fenêtre (Godot n'y garde pas les places d'un MultiMesh).
static var recorder: Dictionary = {}
static var recording: bool = false


static func add(place: StringName, decor: Node3D, swaying: Array[Node3D]) -> void:
	match place:
		&"stand": _stand(decor)
		&"garage": _garage(decor, swaying)
		&"greenhouse": _greenhouse(decor, swaying)
		&"cold_room": _cold_room(decor, swaying)
		&"attic": _attic(decor, swaying)
		&"memories": _memories(decor)
		&"void": _void(decor)


# --- Briques -------------------------------------------------------------------

## Beaucoup de fois la même forme, dessinées d'un coup, chacune un peu plus claire ou foncée.
static func many(parent: Node3D, mesh: Mesh, material: Material, spots: Array[Transform3D], seed_of: int = 1, vary: float = 0.35, shadows: bool = false) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_of
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = mesh
	crowd.instance_count = spots.size()
	for i: int in spots.size():
		crowd.set_instance_transform(i, spots[i])
		var light: float = 1.0 - vary * dice.randf()
		crowd.set_instance_color(i, Color(light, light * dice.randf_range(0.93, 1.0), light * dice.randf_range(0.85, 1.0)))
	if material is StandardMaterial3D:
		(material as StandardMaterial3D).vertex_color_use_as_albedo = true
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	if recording:
		recorder[node] = spots
	return node


## Une feuille pliée en son milieu, pointue (longueur 1, dans le sens de +Y).
static func leaf_mesh(wide: float = 0.5) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spine: Array[Vector3] = [Vector3.ZERO, Vector3(0, 0.35, 0.07), Vector3(0, 0.7, 0.05), Vector3(0, 1.0, -0.06)]
	var width: Array[float] = [0.05, 0.5, 0.36, 0.0]
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var a: Vector3 = spine[i]
			var b: Vector3 = spine[i + 1]
			var c: Vector3 = b + Vector3(side * width[i + 1] * wide, 0, 0.09 * width[i + 1])
			var d: Vector3 = a + Vector3(side * width[i] * wide, 0, 0.09 * width[i])
			for point: Vector3 in ([a, b, c, a, c, d] if side > 0.0 else [a, c, b, a, d, c]):
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


static func leaf_paint(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = Props.plain(color, 0.62)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.backlight_enabled = true
	material.backlight = Props.grade(color) * 0.45
	return material


## Du feuillage : `amount` feuilles sur chaque boule [centre, rayon] de `clumps`.
static func foliage(parent: Node3D, clumps: Array, amount: int, length: float, color: Color, seed_of: int = 3, wide: float = 0.5) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_of
	var spots: Array[Transform3D] = []
	var core: Material = Props.plain(color.darkened(0.7), 1.0)
	for clump: Array in clumps:
		Props.ball(parent, float(clump[1]) * 0.72, clump[0], core)
		for i: int in amount:
			var way := Vector3(dice.randfn(0.0, 1.0), dice.randfn(0.0, 1.0), dice.randfn(0.0, 1.0)).normalized()
			var hang: Vector3 = (way + Vector3(0, -0.55, 0) + Vector3(dice.randf(), dice.randf(), dice.randf()) * 0.7 - Vector3.ONE * 0.35).normalized()
			spots.append(Transform3D(_basis_along(hang, dice.randf() * TAU).scaled_local(Vector3.ONE * length * dice.randf_range(0.65, 1.25)), clump[0] + way * float(clump[1]) * dice.randf_range(0.66, 0.98)))
	many(parent, leaf_mesh(wide), leaf_paint(color), spots, seed_of, 0.55, true)


static func _basis_along(up: Vector3, turn: float) -> Basis:
	return Basis(Quaternion(Vector3.UP, up) if up.dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)) * Basis(Vector3.UP, turn)


## Un câble mou de `from` à `to`.
static func cable(parent: Node3D, from: Vector3, to: Vector3, sag: float, radius: float, material: Material) -> void:
	var last: Vector3 = from
	for i: int in range(1, 11):
		var t: float = i / 10.0
		var next: Vector3 = from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		Props.rod(parent, last, next, radius, material)
		last = next


## Une conduite coudée le long de `points`, avec ses colliers.
static func pipe(parent: Node3D, points: Array[Vector3], radius: float, material: Material) -> void:
	for i: int in points.size() - 1:
		Props.rod(parent, points[i], points[i + 1], radius, material)
		Props.ball(parent, radius * 1.18, points[i], material)
		var way: Vector3 = (points[i + 1] - points[i]).normalized()
		for t: float in [0.12, 0.88]:
			var at: Vector3 = points[i].lerp(points[i + 1], t)
			Props.rod(parent, at - way * radius * 0.7, at + way * radius * 0.7, radius * 1.35, material)
	Props.ball(parent, radius * 1.18, points[-1], material)


## Une toile d'araignée en éventail dans un coin ; `side` : -1 à gauche, 1 à droite.
static func web(parent: Node3D, corner: Vector3, size: float, side: float) -> void:
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color(0.7, 0.7, 0.72, 0.32)
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.roughness = 0.4
	var node := Node3D.new()
	node.position = corner
	parent.add_child(node)
	var spokes: Array[Vector3] = []
	for i: int in 6:
		var angle: float = i * PI / 10.0
		spokes.append(Vector3(-side * cos(angle), -sin(angle), 0.12 * sin(angle * 2.0)) * size * (0.85 + 0.2 * sin(i * 2.3)))
		_thread(node, Vector3.ZERO, spokes[i], silk)
	for ring: int in range(1, 6):
		var t: float = ring / 5.5
		for i: int in 5:
			var a: Vector3 = spokes[i] * t
			var b: Vector3 = spokes[i + 1] * t
			var middle: Vector3 = (a + b) * 0.5 * 0.9
			_thread(node, a, middle, silk)
			_thread(node, middle, b, silk)


static func _thread(parent: Node3D, from: Vector3, to: Vector3, material: Material) -> void:
	var line: MeshInstance3D = Props.rod(parent, from, to, 0.0028, material)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Des débris au sol dans [x, z] : éclats, gravier, feuilles mortes ou papiers.
static func litter(parent: Node3D, mesh: Mesh, material: Material, amount: int, area: Rect2, seed_of: int, big: Vector2 = Vector2(0.6, 1.5), flat: bool = true, hole: Rect2 = Rect2()) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_of
	var spots: Array[Transform3D] = []
	while spots.size() < amount:
		var at := Vector3(dice.randf_range(area.position.x, area.end.x), FLOOR_Y + 0.012, dice.randf_range(area.position.y, area.end.y))
		if absf(at.x) < 2.6 and dice.randf() < 0.75:
			continue  # surtout le long des murs
		if hole.has_point(Vector2(at.x, at.z)):
			continue
		var tilt := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, (PI / 2.0 if flat else 0.0) + dice.randf_range(-0.25, 0.25))
		spots.append(Transform3D(tilt.scaled_local(Vector3.ONE * dice.randf_range(big.x, big.y)), at))
	many(parent, mesh, material, spots, seed_of, 0.6)


static func _chip(size: Vector3) -> PrismMesh:
	var mesh := PrismMesh.new()
	mesh.size = size
	mesh.left_to_right = 0.25
	return mesh


static func _sheet(size: Vector2) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, size.y, 0.004)
	return mesh


## Une flaque, ou une plaque de glace : lisse et sombre.
static func puddle(parent: Node3D, at: Vector3, size: Vector2, color: Color) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(color, 0.72)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.06
	water.metallic_specular = 0.9
	for i: int in 3:
		var spot: MeshInstance3D = Props.tube(parent, 0.5, 0.5, 0.006, at + Vector3(0.34 * size.x * sin(i * 2.1), 0.002 * i, 0.3 * size.y * cos(i * 2.6)), water, 28)
		spot.scale = Vector3(size.x * (1.0 - 0.22 * i), 1.0, size.y * (1.0 - 0.17 * i))
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Des planches appuyées contre le mur, de travers.
static func planks(parent: Node3D, at: Vector3, amount: int, color: Color) -> void:
	for i: int in amount:
		var tall: float = 2.1 + 0.35 * sin(i * 2.7)
		var board: MeshInstance3D = Props.box(parent, Vector3(0.2 + 0.05 * (i % 2), tall, 0.04), at + Vector3(i * 0.17, tall / 2.0, 0.05 * (i % 3)), Props.wood(color.darkened(0.12 * (i % 3)), 0.5, false, true))
		board.rotation = Vector3(-0.13, 0, 0.05 * sin(i * 1.9))


# --- Zone 1 : la lisière -----------------------------------------------------------

static func _stand(decor: Node3D) -> void:
	# Une forêt noire ferme l'horizon.
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.05
	trunk.bottom_radius = 0.2
	trunk.height = 9.0
	trunk.radial_segments = 6
	var trunks: Array[Transform3D] = []
	var needles: Array[Transform3D] = []
	for i: int in 58:
		var angle: float = lerpf(-1.25, 1.25, i / 57.0) + dice.randf_range(-0.03, 0.03)
		var far: float = dice.randf_range(12.0, 19.0)
		var foot := Vector3(sin(angle) * far * 1.25, FLOOR_Y, -cos(angle) * far - 2.0)
		if absf(foot.x) < 5.0 and foot.z > -11.0:
			continue
		var tall: float = dice.randf_range(0.75, 1.25)
		trunks.append(Transform3D(Basis().scaled(Vector3(tall, tall, tall)), foot + Vector3(0, 4.5 * tall, 0)))
		for k: int in 46:
			var up: float = k / 46.0
			var turn: float = k * 2.4 + i
			var out := Vector3(cos(turn), -0.42 - 0.2 * up, sin(turn)).normalized()
			needles.append(Transform3D(_basis_along(out, dice.randf()).scaled_local(Vector3.ONE * (2.3 * (1.0 - up) + 0.35) * tall), foot + Vector3(0, (1.4 + 7.4 * up) * tall, 0)))
	many(decor, trunk, Props.plain(Color(0.12, 0.09, 0.08), 1.0), trunks, 1)
	many(decor, leaf_mesh(0.42), leaf_paint(Color(0.07, 0.11, 0.09)), needles, 2, 0.6)
	# Herbes hautes, feuilles mortes, cailloux.
	var blades: Array[Transform3D] = []
	for i: int in 5200:
		var x: float = dice.randf_range(2.5, 10.5) * (1.0 if dice.randf() < 0.5 else -1.0)
		var at := Vector3(x, FLOOR_Y, dice.randf_range(-8.5, -1.5))
		var lean := Vector3(dice.randf_range(-0.45, 0.45), 1.0, dice.randf_range(-0.45, 0.45)).normalized()
		var patch: float = 0.55 + 0.45 * sin(x * 1.9) * cos(at.z * 2.3)
		blades.append(Transform3D(_basis_along(lean, dice.randf() * TAU).scaled_local(Vector3(0.16, 1.0, 0.5) * dice.randf_range(0.18, 0.5) * patch), at))
	many(decor, leaf_mesh(0.42), leaf_paint(Color(0.3, 0.34, 0.15)), blades, 5, 0.55)
	litter(decor, leaf_mesh(0.8), leaf_paint(Color(0.42, 0.25, 0.1)), 420, Rect2(-9, -6.2, 18, 5.5), 8, Vector2(0.07, 0.15))
	var pebble := SphereMesh.new()
	pebble.radius = 0.09
	pebble.height = 0.11
	pebble.radial_segments = 8
	pebble.rings = 5
	litter(decor, pebble, Props.plain(Color(0.4, 0.39, 0.37), 0.9), 160, Rect2(-6, -6.2, 12, 5.5), 9, Vector2(0.3, 1.4), false)
	# Du lierre et de la mousse montent sur la façade, et une lame de bardage pend.
	var ivy: Array = []
	for i: int in 26:
		ivy.append([Vector3(3.55 + 0.42 * sin(i * 2.1), FLOOR_Y + 0.15 + 0.155 * i, WALL_Z + 0.26), 0.2 - 0.004 * i])
	for i: int in 13:
		ivy.append([Vector3(-3.75 + 0.25 * sin(i * 1.7), FLOOR_Y + 0.12 + 0.14 * i, WALL_Z + 0.24), 0.17 - 0.005 * i])
	foliage(decor, ivy, 34, 0.15, Color(0.17, 0.27, 0.13), 21, 0.85)
	var loose: MeshInstance3D = Props.box(decor, Vector3(1.4, 0.2, 0.05), Vector3(-3.3, FLOOR_Y + 3.95, WALL_Z + 0.2), Props.wood(Color(0.36, 0.27, 0.3), 0.3))
	loose.rotation.z = -0.32
	planks(decor, Vector3(3.0, FLOOR_Y, WALL_Z + 0.35), 3, Color(0.42, 0.33, 0.25))
	# Une vieille souche et sa hache.
	var stump := Vector3(-4.3, FLOOR_Y, -3.7)
	Props.tube(decor, 0.3, 0.38, 0.5, stump + Vector3(0, 0.25, 0), Props.wood(Color(0.33, 0.24, 0.17), 0.12, false, true), 14)
	Props.rod(decor, stump + Vector3(0.05, 0.6, 0), stump + Vector3(0.6, 1.1, 0.1), 0.026, Props.wood(Color(0.5, 0.36, 0.22), 0.2))
	Props.box(decor, Vector3(0.24, 0.14, 0.035), stump + Vector3(0.02, 0.56, 0), Props.plain(Color(0.45, 0.45, 0.46), 0.4, 0.8)).rotation.z = 0.7


# --- Zone 2 : le garage ------------------------------------------------------------

static func _garage(decor: Node3D, swaying: Array[Node3D]) -> void:
	var rust: Material = Props.plain(Color(0.42, 0.27, 0.2), 0.75, 0.5)
	var black: Material = Props.plain(Color(0.06, 0.06, 0.065), 0.6)
	pipe(decor, [Vector3(-7.3, 2.9, 0.5), Vector3(-7.3, 2.9, -6.0), Vector3(-2.3, 2.9, -6.05), Vector3(-2.3, 3.9, -6.05)] as Array[Vector3], 0.085, rust)
	pipe(decor, [Vector3(-7.25, 2.55, 0.5), Vector3(-7.25, 2.55, -6.05), Vector3(-6.7, 2.55, -6.05), Vector3(-6.7, FLOOR_Y, -6.05)] as Array[Vector3], 0.05, rust)
	pipe(decor, [Vector3(7.3, FLOOR_Y, -5.7), Vector3(7.3, 3.2, -5.7), Vector3(7.3, 3.2, 1.0)] as Array[Vector3], 0.07, rust)
	for line: Array in [[Vector3(-5.0, 3.45, -5.2), Vector3(-1.7, 3.45, -5.4), 0.5], [Vector3(-1.7, 3.45, -4.9), Vector3(1.7, 3.45, -5.0), 0.35], [Vector3(1.7, 3.45, -5.3), Vector3(5.0, 3.45, -5.0), 0.6]]:
		cable(decor, line[0], line[1], line[2], 0.016, black)
	# De la tôle rouillée clouée sur un trou du mur, des planches, un fût.
	var tin: MeshInstance3D = Props.box(decor, Vector3(0.05, 2.3, 2.5), Vector3(-7.4, FLOOR_Y + 1.2, -3.4), Props.surface(&"iron", Color(0.42, 0.32, 0.26), Color(0.34, 0.33, 0.33), 1.2, 0.8, 1.6))
	tin.rotation.x = 0.04
	planks(decor, Vector3(-6.95, FLOOR_Y, -5.9), 5, Color(0.36, 0.27, 0.2))
	for drum: Array in [[Vector3(-6.2, FLOOR_Y, -3.0), Color(0.18, 0.3, 0.33)], [Vector3(6.55, FLOOR_Y, -4.7), Color(0.42, 0.2, 0.13)]]:
		var paint: Material = Props.surface(&"rust", drum[1], (drum[1] as Color).darkened(0.35), 2.5, 0.9, 0.6)
		Props.tube(decor, 0.36, 0.36, 1.05, drum[0] + Vector3(0, 0.53, 0), paint, 26)
		for y: float in [0.03, 0.36, 0.7, 1.05]:
			Props.ring(decor, 0.34, 0.385, drum[0] + Vector3(0, y, 0), paint)
		Props.tube(decor, 0.05, 0.05, 0.04, drum[0] + Vector3(0.18, 1.07, 0.06), rust, 12)
	# L'étau au bout de l'établi, des bocaux de vis, une pile de journaux.
	var vice := Vector3(2.75, -0.47, WALL_Z + 1.05)
	var iron: Material = Props.plain(Color(0.2, 0.25, 0.28), 0.5, 0.6)
	Props.box(decor, Vector3(0.24, 0.22, 0.3), vice + Vector3(0, 0.11, 0), iron)
	for z: float in [-0.12, 0.14]:
		Props.box(decor, Vector3(0.3, 0.16, 0.07), vice + Vector3(0, 0.28, z), iron)
	Props.rod(decor, vice + Vector3(-0.17, 0.12, 0.27), vice + Vector3(0.17, 0.12, 0.27), 0.014, iron)
	for i: int in 9:
		Props.box(decor, Vector3(0.42, 0.028, 0.32), Vector3(-5.6 + 0.01 * (i % 3), FLOOR_Y + 0.015 + 0.03 * i, -3.0), Props.plain(Color(0.55, 0.5, 0.4).darkened(0.07 * (i % 3)), 0.95)).rotation.y = 0.12 * sin(i * 2.2)
	litter(decor, _chip(Vector3(0.09, 0.07, 0.03)), Props.plain(Color(0.36, 0.31, 0.27), 0.95), 260, Rect2(-7.2, -6.0, 14.4, 6.0), 4)
	litter(decor, _sheet(Vector2(0.28, 0.4)), Props.plain(Color(0.55, 0.5, 0.4), 0.95), 16, Rect2(-7.0, -5.8, 14.0, 4.5), 6, Vector2(0.7, 1.1))
	puddle(decor, Vector3(5.6, FLOOR_Y + 0.004, -3.1), Vector2(1.3, 0.8), Color(0.03, 0.03, 0.035))
	web(decor, Vector3(-7.35, 3.3, WALL_Z + 0.35), 1.5, -1.0)
	web(decor, Vector3(7.35, 3.3, WALL_Z + 0.35), 1.7, 1.0)
	web(decor, Vector3(-3.05, 2.3, WALL_Z + 0.32), 0.7, -1.0)
	_chain(decor, swaying, Vector3(3.6, 3.4, -4.9), 9, iron)


## Une chaîne et son crochet, qui se balancent.
static func _chain(decor: Node3D, swaying: Array[Node3D], at: Vector3, links: int, material: Material) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	swaying.append(node)
	for i: int in links:
		var link: MeshInstance3D = Props.ring(node, 0.026, 0.046, Vector3(0, -0.075 * i, 0), material)
		link.rotation = Vector3(PI / 2.0, 0, 0) if i % 2 == 0 else Vector3(PI / 2.0, 0, PI / 2.0)
		link.scale.z = 1.35
	var hook := Vector3(0, -0.075 * links, 0)
	for i: int in 7:
		var a: float = -PI / 2.0 + i * PI / 6.0 * 1.3
		var b: float = a + PI / 6.0 * 1.3
		Props.rod(node, hook + Vector3(cos(a), sin(a) - 1.0, 0) * 0.11, hook + Vector3(cos(b), sin(b) - 1.0, 0) * 0.11, 0.017, material)


# --- Zone 3 : la serre --------------------------------------------------------------

static func _greenhouse(decor: Node3D, swaying: Array[Node3D]) -> void:
	# Des lianes tombent du toit, chargées de feuilles.
	var stem: Material = Props.plain(Color(0.2, 0.22, 0.12), 0.9)
	for i: int in 9:
		var node := Node3D.new()
		node.position = Vector3(-6.4 + 1.6 * i, 3.6 - 0.25 * absf(i - 4) * 0.3, -5.3 + 0.7 * sin(i * 2.1))
		decor.add_child(node)
		swaying.append(node)
		var long: float = 1.1 + 0.75 * absf(sin(i * 1.7))
		var clumps: Array = []
		var last := Vector3.ZERO
		for k: int in range(1, 9):
			var next := Vector3(0.09 * sin(k * 1.3 + i), -long * k / 8.0, 0.08 * cos(k * 1.7))
			Props.rod(node, last, next, 0.013, stem)
			clumps.append([next, 0.075])
			last = next
		foliage(node, clumps, 11, 0.2, Color(0.2, 0.34, 0.15).lerp(Color(0.34, 0.36, 0.14), 0.5 + 0.5 * sin(i * 2.9)), 40 + i, 0.6)
	# Du lierre sur le muret, de la mousse, des mauvaises herbes.
	var ivy: Array = []
	for i: int in 40:
		ivy.append([Vector3(-7.2 + 0.37 * i, FLOOR_Y + 0.75 + 0.3 * sin(i * 1.9), WALL_Z + 0.2), 0.2 + 0.06 * sin(i * 2.7)])
	foliage(decor, ivy, 26, 0.17, Color(0.18, 0.3, 0.13), 31, 0.85)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var hatch := Rect2(Room.FLOOR_HATCH.x, Room.FLOOR_HATCH.z, 0, 0).grow(Room.HATCH_SIZE / 2.0 + 0.2)
	var weeds: Array[Transform3D] = []
	for i: int in 1500:
		var side: float = 1.0 if dice.randf() < 0.5 else -1.0
		var at := Vector3(side * dice.randf_range(0.7, 7.2), FLOOR_Y, dice.randf_range(-6.2, -2.4))
		var lean := Vector3(dice.randf_range(-0.6, 0.6), 1.0, dice.randf_range(-0.6, 0.6)).normalized()
		if hatch.has_point(Vector2(at.x, at.z)):
			continue
		weeds.append(Transform3D(_basis_along(lean, dice.randf() * TAU).scaled_local(Vector3(0.3, 1.0, 0.6) * dice.randf_range(0.12, 0.42)), at))
	many(decor, leaf_mesh(0.45), leaf_paint(Color(0.24, 0.35, 0.15)), weeds, 6, 0.55)
	litter(decor, leaf_mesh(0.8), leaf_paint(Color(0.4, 0.28, 0.12)), 300, Rect2(-7, -6, 14, 5.5), 7, Vector2(0.08, 0.18), true, hatch)
	# Des pots cassés, une flaque, un arrosoir rouillé oublié.
	var clay: Material = Props.surface(&"plaster", Color(0.5, 0.28, 0.19), Color(0.36, 0.24, 0.17), 3.0, 1.6)
	litter(decor, _chip(Vector3(0.22, 0.17, 0.025)), clay, 34, Rect2(-6.8, -5.9, 13.6, 3.6), 11, Vector2(0.5, 1.2), true, hatch)
	for i: int in 5:
		var pot: MeshInstance3D = Props.tube(decor, 0.19, 0.13, 0.3, Vector3([-6.2, -5.7, 5.9, 6.4, 6.1][i], FLOOR_Y + (0.15 if i % 2 == 0 else 0.17), [-3.4, -3.2, -3.6, -3.4, -3.1][i]), clay, 18)
		if i % 2 == 1:
			pot.rotation = Vector3(PI / 2.0, i * 1.3, 0)
	puddle(decor, Vector3(-5.2, FLOOR_Y + 0.004, -2.9), Vector2(1.7, 0.9), Color(0.05, 0.08, 0.06))
	puddle(decor, Vector3(4.9, FLOOR_Y + 0.004, -2.6), Vector2(1.1, 0.7), Color(0.05, 0.08, 0.06))
	pipe(decor, [Vector3(-7.3, FLOOR_Y + 1.15, 1.0), Vector3(-7.3, FLOOR_Y + 1.15, -6.1), Vector3(7.3, FLOOR_Y + 1.15, -6.15)] as Array[Vector3], 0.045, Props.plain(Color(0.36, 0.32, 0.24), 0.7, 0.5))
	web(decor, Vector3(-7.3, 3.2, WALL_Z + 0.3), 1.3, -1.0)


# --- Zone 4 : la chambre froide ------------------------------------------------------

static func _cold_room(decor: Node3D, swaying: Array[Node3D]) -> void:
	var steel: Material = Props.plain(Color(0.5, 0.55, 0.58), 0.4, 0.6)
	var rust: Material = Props.plain(Color(0.4, 0.27, 0.2), 0.75, 0.5)
	for y: float in [2.75, 2.45, 2.15]:
		pipe(decor, [Vector3(-7.3, y, 1.0), Vector3(-7.3, y, -6.05), Vector3(-2.4, y, -6.1)] as Array[Vector3], 0.05, steel)
	pipe(decor, [Vector3(7.3, 2.75, 1.0), Vector3(7.3, 2.75, -6.05), Vector3(2.4, 2.75, -6.1)] as Array[Vector3], 0.07, rust)
	# Le givre pend des tuyaux.
	var icicle := CylinderMesh.new()
	icicle.top_radius = 0.03
	icicle.bottom_radius = 0.0
	icicle.height = 0.3
	icicle.radial_segments = 6
	var frost: Array[Transform3D] = []
	for i: int in 90:
		var t: float = fposmod(i * 0.618, 1.0)
		var tall: float = 0.4 + 1.1 * fposmod(i * 0.377, 1.0)
		var at := Vector3(lerpf(-7.0, -2.5, t), 2.1 - 0.15 * tall, -6.08) if i % 2 == 0 else Vector3(lerpf(2.5, 7.0, t), 2.69 - 0.15 * tall, -6.08)
		frost.append(Transform3D(Basis().scaled(Vector3(1, tall, 1)), at))
	many(decor, icicle, Props.plain(Color(0.7, 0.82, 0.88), 0.15), frost, 3, 0.2)
	# Coulures de rouille sous les joints, grille d'évacuation, plaques de glace.
	var stain: Material = Props.plain(Color(0.33, 0.21, 0.15), 0.9)
	for i: int in 14:
		Props.box(decor, Vector3(0.03 + 0.02 * (i % 3), 0.5 + 0.5 * absf(sin(i * 2.1)), 0.004), Vector3(-6.6 + 1.0 * i, 1.35 - 0.25 * absf(sin(i * 2.1)), WALL_Z + 0.155), stain)
	var drain := Vector3(4.9, FLOOR_Y + 0.01, -2.7)
	Props.box(decor, Vector3(0.9, 0.012, 0.5), drain, Props.plain(Color(0.03, 0.03, 0.035)))
	for i: int in 9:
		Props.box(decor, Vector3(0.035, 0.02, 0.5), drain + Vector3(-0.4 + 0.1 * i, 0.012, 0), steel)
	puddle(decor, Vector3(-5.0, FLOOR_Y + 0.004, -2.8), Vector2(1.9, 1.0), Color(0.3, 0.38, 0.42))
	puddle(decor, Vector3(5.4, FLOOR_Y + 0.004, -3.6), Vector2(1.5, 1.1), Color(0.25, 0.32, 0.36))
	litter(decor, _chip(Vector3(0.12, 0.1, 0.07)), Props.plain(Color(0.66, 0.77, 0.82), 0.15), 170, Rect2(-7.2, -6.0, 14.4, 5.5), 13, Vector2(0.3, 1.3), false)
	# Le compresseur, qui n'a jamais été éteint.
	var unit := Vector3(6.5, FLOOR_Y, -3.0)
	var shell: Material = Props.surface(&"rust", Color(0.4, 0.44, 0.44), Color(0.32, 0.34, 0.34), 1.5, 0.6, 0.5)
	Props.box(decor, Vector3(1.1, 1.1, 0.9), unit + Vector3(0, 0.6, 0), shell)
	Props.ring(decor, 0.3, 0.36, unit + Vector3(-0.1, 0.65, 0.46), steel).rotation.x = PI / 2.0
	for i: int in 6:
		Props.box(decor, Vector3(0.62, 0.02, 0.02), unit + Vector3(-0.1, 0.42 + 0.092 * i, 0.47), steel)
	Props.ball(decor, 0.03, unit + Vector3(0.42, 0.95, 0.46), Props.glowing(Color(1.0, 0.2, 0.12), 2.0))
	_chain(decor, swaying, Vector3(-4.1, 2.9, -4.6), 11, steel)
	_chain(decor, swaying, Vector3(4.3, 2.9, -5.1), 14, steel)


# --- Zone 5 : le grenier --------------------------------------------------------------

static func _attic(decor: Node3D, swaying: Array[Node3D]) -> void:
	var old: Color = Color(0.3, 0.21, 0.17)
	planks(decor, Vector3(-7.1, FLOOR_Y, -5.6), 5, old)
	planks(decor, Vector3(6.1, FLOOR_Y, -5.8), 4, old.lightened(0.05))
	# Des tapis roulés, des cartons à chapeau, une malle de plus.
	for i: int in 3:
		var cloth: Material = Props.surface(&"hessian", [Color(0.42, 0.16, 0.14), Color(0.22, 0.25, 0.3), Color(0.42, 0.34, 0.2)][i], [Color(0.3, 0.1, 0.1), Color(0.3, 0.27, 0.22), Color(0.3, 0.2, 0.13)][i], 6.0, 2.0)
		Props.rod(decor, Vector3(-6.3 + 0.12 * i, FLOOR_Y + 0.16 + 0.24 * (i / 2), -2.6 - 0.32 * (i % 2)), Vector3(-4.3 + 0.1 * i, FLOOR_Y + 0.16 + 0.24 * (i / 2), -2.9 - 0.32 * (i % 2)), 0.155, cloth)
	for i: int in 4:
		var wide: float = 0.36 - 0.045 * i
		var at := Vector3(6.35 + 0.05 * sin(i * 2.0), FLOOR_Y + 0.15 + 0.29 * i, -3.2)
		var card: Material = Props.surface(&"wallpaper", [Color(0.42, 0.3, 0.3), Color(0.32, 0.36, 0.33), Color(0.46, 0.39, 0.26), Color(0.34, 0.24, 0.3)][i], Color(0.3, 0.25, 0.2), 2.0, 1.0)
		Props.tube(decor, wide, wide, 0.25, at, card, 28)
		Props.tube(decor, wide + 0.02, wide + 0.02, 0.07, at + Vector3(0, 0.11, 0), card, 28)
	# Des lettres et des photos éparpillées, des clous, de la poussière en moutons.
	litter(decor, _sheet(Vector2(0.2, 0.28)), Props.plain(Color(0.58, 0.51, 0.38), 0.95), 46, Rect2(-7.0, -6.0, 14.0, 5.0), 15, Vector2(0.6, 1.1))
	litter(decor, _sheet(Vector2(0.14, 0.1)), Props.plain(Color(0.33, 0.28, 0.23), 0.6), 30, Rect2(-6.5, -5.8, 13.0, 4.6), 16, Vector2(0.8, 1.2))
	litter(decor, _chip(Vector3(0.1, 0.05, 0.03)), Props.plain(Color(0.27, 0.19, 0.14), 0.95), 200, Rect2(-7.2, -6.0, 14.4, 5.6), 17)
	var fluff := SphereMesh.new()
	fluff.radius = 0.08
	fluff.height = 0.07
	fluff.radial_segments = 8
	fluff.rings = 5
	litter(decor, fluff, Props.plain(Color(0.36, 0.34, 0.32), 1.0), 70, Rect2(-7.2, -6.1, 14.4, 5.0), 18, Vector2(0.4, 1.5), false)
	for spot: Array in [[Vector3(-7.3, 3.4, WALL_Z + 0.35), 2.0, -1.0], [Vector3(7.3, 3.4, WALL_Z + 0.35), 1.8, 1.0], [Vector3(-2.9, 3.6, WALL_Z + 0.4), 1.0, -1.0], [Vector3(3.2, 3.6, WALL_Z + 0.4), 1.2, 1.0]]:
		web(decor, spot[0], spot[1], spot[2])
	# Des bouquets séchés pendent d'une poutre.
	for i: int in 4:
		var bunch := Node3D.new()
		bunch.position = Vector3([-5.0, -4.2, 4.3, 5.0][i], 2.75, -5.1)
		decor.add_child(bunch)
		swaying.append(bunch)
		Props.rod(bunch, Vector3.ZERO, Vector3(0, -0.35, 0), 0.006, Props.plain(Color(0.5, 0.42, 0.28)))
		foliage(bunch, [[Vector3(0, -0.6, 0), 0.13], [Vector3(0.03, -0.78, 0), 0.17]], 46, 0.17, Color(0.42, 0.3, 0.18), 60 + i, 0.4)


# --- Zone 6 : la salle des souvenirs ----------------------------------------------------

static func _memories(decor: Node3D) -> void:
	# Des boiseries en bas des murs, et le papier peint qui se décolle.
	var panel: Material = Props.wood(Color(0.26, 0.13, 0.1), 0.6, false, true)
	var trim: Material = Props.wood(Color(0.32, 0.17, 0.12), 2.0)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var x: float = side * (3.0 + 1.2 * i)
			Props.box(decor, Vector3(1.08, 1.15, 0.05), Vector3(x, FLOOR_Y + 0.75, WALL_Z + 0.18), panel)
			Props.box(decor, Vector3(0.8, 0.85, 0.05), Vector3(x, FLOOR_Y + 0.75, WALL_Z + 0.2), trim)
			Props.box(decor, Vector3(0.05, 1.15, 1.35), Vector3(side * 7.42, FLOOR_Y + 0.75, -5.4 + 1.5 * i), panel)
			Props.box(decor, Vector3(0.05, 0.85, 1.05), Vector3(side * 7.4, FLOOR_Y + 0.75, -5.4 + 1.5 * i), trim)
		Props.box(decor, Vector3(4.9, 0.09, 0.12), Vector3(side * 4.95, FLOOR_Y + 1.38, WALL_Z + 0.2), trim)
		Props.box(decor, Vector3(0.12, 0.09, 6.4), Vector3(side * 7.4, FLOOR_Y + 1.38, -3.2), trim)
		var strip: MeshInstance3D = Props.box(decor, Vector3(0.5, 1.0, 0.01), Vector3(side * 6.4, 2.1, WALL_Z + 0.3), Props.surface(&"wallpaper", Color(0.36, 0.16, 0.18), Color(0.4, 0.3, 0.24), 1.5, 0.8))
		strip.rotation = Vector3(0.35, 0, side * 0.12)
		# Une affiche déchirée dans son cadre.
		Props.box(decor, Vector3(0.96, 1.36, 0.05), Vector3(side * 5.2, 0.75, WALL_Z + 0.18), trim)
		Props.box(decor, Vector3(0.82, 1.2, 0.02), Vector3(side * 5.2, 0.75, WALL_Z + 0.215), Props.surface(&"wallpaper", Color(0.5, 0.4, 0.26), Color(0.4, 0.18, 0.14), 1.6, 1.2))
		web(decor, Vector3(side * 7.3, 3.4, WALL_Z + 0.35), 1.5, side)
	# De la pellicule déroulée, des tickets, du plâtre tombé du plafond.
	var film: Material = Props.plain(Color(0.07, 0.05, 0.045), 0.3)
	for roll: int in 4:
		var middle := Vector3([-5.4, -4.4, 4.6, 5.8][roll], FLOOR_Y + 0.03, [-3.0, -4.6, -3.2, -4.4][roll])
		var last: Vector3 = middle
		for i: int in range(1, 34):
			var angle: float = i * 0.52 + roll
			var next: Vector3 = middle + Vector3(cos(angle) * (0.12 + 0.017 * i), 0.05 * absf(sin(i * 0.7)), sin(angle) * (0.1 + 0.014 * i))
			Props.box(decor, Vector3(0.012, 0.055, last.distance_to(next) + 0.01), (last + next) / 2.0, film).look_at_from_position((last + next) / 2.0, next + Vector3(0, 0.0001, 0), Vector3.UP)
			last = next
	litter(decor, _sheet(Vector2(0.12, 0.06)), Props.plain(Color(0.56, 0.46, 0.32), 0.95), 60, Rect2(-7.0, -6.0, 14.0, 5.0), 19)
	litter(decor, _chip(Vector3(0.12, 0.09, 0.04)), Props.plain(Color(0.5, 0.45, 0.4), 0.95), 120, Rect2(-7.2, -6.0, 14.4, 5.0), 20)


# --- Zone 7 : le vide -----------------------------------------------------------------------

static func _void(decor: Node3D) -> void:
	# Des cartes vides et des éclats de bois, à demi avalés par le blanc.
	litter(decor, _sheet(Vector2(0.3, 0.44)), Props.plain(Color(0.9, 0.9, 0.9), 0.9), 40, Rect2(-9, -9, 18, 7), 23, Vector2(0.7, 1.1))
	litter(decor, _chip(Vector3(0.3, 0.1, 0.05)), Props.plain(Color(0.7, 0.7, 0.71), 0.9), 70, Rect2(-9, -9, 18, 7), 24, Vector2(0.4, 1.4), false)
