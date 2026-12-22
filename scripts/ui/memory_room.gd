class_name MemoryRoom
extends RefCounted
## Le décor de la zone 6 : un tout petit cinéma, qui ne passe qu'un seul film.
## Construit par Room dans `decor` ; ce qui se balance va dans `swaying`.

const FLOOR_Y: float = Room.FLOOR_Y
const WALL_Z: float = Room.WALL_Z
const INK: float = 0.012

const VELVET := Color(0.56, 0.12, 0.17)
const GOLD := Color(0.8, 0.6, 0.27)
## Où est l'écran, et d'où part la lumière du projecteur.
const SCREEN := Vector3(3.55, 1.72, WALL_Z + 0.42)
const LENS := Vector3(-3.95, 2.35, WALL_Z + 1.35)


static func set_air(environment: Environment) -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.015, 0.03)
	environment.ambient_light_color = Color(0.52, 0.36, 0.42)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.22, 0.09, 0.12)
	environment.fog_density = 0.026


static func build(decor: Node3D, swaying: Array[Node3D]) -> MovieScreen:
	Props.box(decor, Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.speckle(Color(0.3, 0.09, 0.13), Color(0.24, 0.07, 0.11), 1.2, 18.0))
	Props.box(decor, Vector3(1.8, 0.02, 9.0), Vector3(0, FLOOR_Y + 0.01, -3.5), Props.speckle(Color(0.5, 0.36, 0.2), Color(0.44, 0.3, 0.17), 1.6, 24.0))
	_walls(decor)
	_curtains(decor)
	var screen := MovieScreen.new()
	screen.position = SCREEN
	decor.add_child(screen)
	_projector(decor)
	_beam(decor)
	_popcorn(decor, Vector3(-2.75, FLOOR_Y, -5.35))
	for side: float in [-1.0, 1.0]:
		for row: int in 2:
			for k: int in 2:
				_seat(decor, Vector3(side * (5.0 + 1.12 * k + 0.25 * row), FLOOR_Y, -1.75 - 1.75 * row))
	for spot: Array in [[Vector3(-1.75, 4.35, -4.6), 0.0], [Vector3(1.7, 4.45, -4.2), 1.4]]:
		_paper_star(decor, spot[0], spot[1], swaying)
	Props.light(decor, Vector3(0, 2.2, WALL_Z + 1.9), Color(1.0, 0.66, 0.5), 1.5, 6.0)
	Props.light(decor, Vector3(-4.6, 1.2, WALL_Z + 1.8), Color(1.0, 0.7, 0.42), 1.2, 5.0)
	return screen


## Des murs rouge sombre, une plinthe dorée, des appliques.
static func _walls(decor: Node3D) -> void:
	var paper: Material = Props.speckle(Color(0.36, 0.13, 0.18), Color(0.31, 0.1, 0.15), 1.6, 14.0)
	var gold: Material = Props.plain(GOLD, 0.4, 0.4)
	Props.box(decor, Vector3(16, 8, 0.3), Vector3(0, FLOOR_Y + 4.0, WALL_Z), paper)
	var trims := Node3D.new()
	decor.add_child(trims)
	for side: float in [-1.0, 1.0]:
		Props.box(decor, Vector3(0.3, 8, 16), Vector3(side * 7.6, FLOOR_Y + 4.0, 0), paper)
		Props.box(trims, Vector3(0.1, 0.12, 14), Vector3(side * 7.42, 0.1, 0), gold)
		var lamp := Node3D.new()  # une applique en forme de coquillage
		lamp.position = Vector3(side * 7.35, 1.6, -3.4)
		trims.add_child(lamp)
		Props.ball(lamp, 0.3, Vector3.ZERO, Props.glowing(Color(1.0, 0.72, 0.42), 1.2), Vector3(0.4, 1.0, 1.0))
		Props.box(lamp, Vector3(0.16, 0.1, 0.5), Vector3(0, -0.3, 0), gold)
	Props.box(trims, Vector3(15, 0.12, 0.1), Vector3(0, 0.1, WALL_Z + 0.18), gold)
	Props.ink(trims, INK)


## Les grands rideaux : derrière l'adversaire, et de chaque côté de l'écran.
static func _curtains(decor: Node3D) -> void:
	var node := Node3D.new()
	decor.add_child(node)
	var red: Material = Props.plain(VELVET, 0.75)
	var deep: Material = Props.plain(VELVET.darkened(0.28), 0.8)
	var gold: Material = Props.plain(GOLD, 0.4, 0.4)
	var halves: Array[Node3D] = []
	for half: String in ["CurtainLeft", "CurtainRight"]:  # derrière l'adversaire : ils s'ouvrent à la fin
		var cloth := Node3D.new()
		cloth.name = half
		decor.add_child(cloth)
		halves.append(cloth)
	for i: int in 15:
		Props.tube(halves[0 if i < 8 else 1], 0.13, 0.17, 5.2, Vector3(-1.62 + 0.232 * i, FLOOR_Y + 2.6, WALL_Z + 0.42 + 0.05 * (i % 2)), red if i % 2 == 0 else deep, 10)
	for cloth: Node3D in halves:
		Props.ink(cloth, INK)
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var x: float = SCREEN.x + side * (1.78 + 0.2 * i)
			if x > 1.75:
				Props.tube(node, 0.12, 0.16, 5.0, Vector3(x, FLOOR_Y + 2.5, WALL_Z + 0.46 + 0.05 * (i % 2)), red if i % 2 == 0 else deep, 10)
	for i: int in 11:  # le bandeau à festons
		Props.ball(node, 0.42, Vector3(-4.9 + 1.0 * i, 3.72, WALL_Z + 0.5), red if i % 2 == 0 else deep, Vector3(1.25, 1.0, 0.28))
		Props.ball(node, 0.06, Vector3(-4.4 + 1.0 * i, 3.46, WALL_Z + 0.6), gold)
	Props.box(node, Vector3(12, 0.5, 0.3), Vector3(0, 4.1, WALL_Z + 0.45), deep)
	Props.box(node, Vector3(12, 0.08, 0.34), Vector3(0, 3.84, WALL_Z + 0.46), gold)
	Props.ink(node, INK)


## Le projecteur, sur son pied : deux bobines, et une lentille qui ne s'éteint jamais.
static func _projector(decor: Node3D) -> void:
	var node := Node3D.new()
	node.position = LENS
	node.rotation.y = -0.16
	decor.add_child(node)
	var iron: Material = Props.plain(Color(0.24, 0.27, 0.31), 0.45, 0.4)
	var brass: Material = Props.plain(GOLD, 0.35, 0.5)
	Props.box(node, Vector3(0.95, 0.62, 0.42), Vector3(-0.62, 0, 0), iron)
	Props.tube(node, 0.11, 0.15, 0.34, Vector3(-0.03, 0.04, 0), brass, 20).rotation.z = -PI / 2.0
	Props.ball(node, 0.1, Vector3(0.13, 0.04, 0), Props.glowing(Color(1.0, 0.92, 0.7), 2.4), Vector3(0.5, 1, 1))
	for i: int in 3:
		Props.box(node, Vector3(0.03, 0.3, 0.02), Vector3(-0.95 + 0.1 * i, 0, 0.215), brass)
	for i: int in 3:
		var angle: float = TAU * i / 3.0 + 0.4
		Props.rod(node, Vector3(-0.6, -0.3, 0), Vector3(-0.6 + cos(angle) * 0.7, FLOOR_Y - LENS.y, sin(angle) * 0.7), 0.045, Props.wood(Color(0.4, 0.26, 0.18), 0.1))
	Props.ink(node, INK)


## Une bobine de film, dessinée face au joueur.
static func reel(parent: Node3D, at: Vector3, radius: float) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	var steel: Material = Props.plain(Color(0.72, 0.75, 0.8), 0.3, 0.5)
	Props.tube(node, radius * 0.86, radius * 0.86, 0.07, Vector3.ZERO, Props.plain(Color(0.16, 0.1, 0.1), 0.4), 28).rotation.x = PI / 2.0
	Props.ring(node, radius * 0.88, radius, Vector3(0, 0, 0.03), steel).rotation.x = PI / 2.0
	for i: int in 3:
		var angle: float = TAU * i / 3.0
		Props.box(node, Vector3(radius * 1.8, radius * 0.2, 0.02), Vector3(0, 0, 0.05), steel).rotation.z = angle
	Props.tube(node, radius * 0.2, radius * 0.2, 0.05, Vector3(0, 0, 0.06), Props.plain(GOLD, 0.35, 0.5), 16).rotation.x = PI / 2.0
	Props.ink(node, 0.01)
	return node


## La lumière qui va du projecteur à l'écran, à peine visible.
static func _beam(decor: Node3D) -> void:
	var half := Vector3(MovieScreen.SIZE.x / 2.0, MovieScreen.SIZE.y / 2.0, 0)
	var corners: Array[Vector3] = [SCREEN + Vector3(-half.x, -half.y, 0.1), SCREEN + Vector3(half.x, -half.y, 0.1), SCREEN + Vector3(half.x, half.y, 0.1), SCREEN + Vector3(-half.x, half.y, 0.1)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		for point: Array in [[LENS + Vector3(0.16, 0.04, 0), 0.1], [corners[i], 0.006], [corners[(i + 1) % 4], 0.006]]:
			tool.set_color(Color(1.0, 0.88, 0.66, point[1]))
			tool.add_vertex(point[0])
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.vertex_color_use_as_albedo = true
	light.disable_receive_shadows = true
	var node := MeshInstance3D.new()
	node.name = "Beam"
	node.mesh = tool.commit()
	node.material_override = light
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decor.add_child(node)


## Une machine à pop-corn. Personne n'a compté depuis quand il est là.
static func _popcorn(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = 0.2
	decor.add_child(node)
	var red: Material = Props.plain(Color(0.76, 0.18, 0.18), 0.4)
	var gold: Material = Props.plain(GOLD, 0.35, 0.5)
	Props.box(node, Vector3(0.95, 1.6, 0.75), Vector3(0, 0.8, 0), red)
	Props.box(node, Vector3(1.05, 0.08, 0.85), Vector3(0, 1.64, 0), gold)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.34, 0.34]:
			Props.box(node, Vector3(0.05, 0.95, 0.05), Vector3(x, 2.14, z), gold)
	Props.box(node, Vector3(1.05, 0.1, 0.85), Vector3(0, 2.66, 0), red)
	Props.ball(node, 0.36, Vector3(0, 2.72, 0), red, Vector3(1.3, 0.6, 1.0))
	Props.box(node, Vector3(0.86, 0.7, 0.04), Vector3(0, 2.1, -0.32), Props.glowing(Color(1.0, 0.8, 0.45), 0.8))
	for i: int in 26:
		Props.ball(node, 0.085, Vector3(-0.36 + 0.105 * (i % 8), 1.75 + 0.1 * (i / 8) + 0.03 * sin(i * 3.1), 0.2 * sin(i * 1.7)), Props.glowing(Color(1.0, 0.92, 0.7).darkened(0.06 * (i % 3)), 0.22), Vector3(1.0, 0.85 + 0.2 * (i % 2), 1.0))
	Props.ink(node, INK)


static func _seat(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	var red: Material = Props.plain(VELVET.lightened(0.05), 0.7)
	var wood: Material = Props.wood(Color(0.34, 0.2, 0.15), 0.1)
	Props.box(node, Vector3(0.82, 0.2, 0.75), Vector3(0, 0.55, -0.1), red)  # tourné vers l'écran
	Props.ball(node, 0.45, Vector3(0, 1.1, 0.32), red, Vector3(0.95, 1.25, 0.3))
	for side: float in [-1.0, 1.0]:
		Props.box(node, Vector3(0.12, 0.75, 0.75), Vector3(side * 0.49, 0.42, -0.05), wood)
	Props.ink(node, INK)


## Une étoile en papier au bout d'un fil.
static func _paper_star(decor: Node3D, at: Vector3, turn: float, swaying: Array[Node3D]) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	swaying.append(node)
	Props.rod(node, Vector3.ZERO, Vector3(0, -0.9, 0), 0.008, Props.plain(Color(0.9, 0.85, 0.75)))
	for i: int in 5:
		var angle: float = TAU * i / 5.0 + PI / 2.0 + turn
		Props.tube(node, 0.0, 0.08, 0.2, Vector3(cos(angle) * 0.13, -1.05 + sin(angle) * 0.13, 0), Props.plain(Color(0.98, 0.84, 0.45)), 5).rotation.z = angle - PI / 2.0
	Props.ball(node, 0.1, Vector3(0, -1.05, 0), Props.plain(Color(0.98, 0.84, 0.45)), Vector3(1, 1, 0.5))
	Props.ink(node, INK)
