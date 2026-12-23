class_name ColdRoom
extends RefCounted
## Le décor de la zone 4 : une chambre froide de boucherie, trop grande, où tout a été
## oublié. Construit par Room dans `decor` ; ce qui se balance va dans `swaying`.

const FLOOR_Y: float = Room.FLOOR_Y
const WALL_Z: float = Room.WALL_Z
const INK: float = 0.012

const ICE := Color(0.66, 0.87, 0.97)
const SNOW := Color(0.93, 0.97, 1.0)


static func set_air(environment: Environment) -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.09, 0.13)
	environment.ambient_light_color = Color(0.46, 0.57, 0.68)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.2, 0.31, 0.4)
	environment.fog_density = 0.034


static func build(decor: Node3D, swaying: Array[Node3D]) -> void:
	Props.box(decor, Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.surface(&"wear", Color(0.42, 0.48, 0.52), Color(0.6, 0.67, 0.71), 0.9, 0.4, 1.2))
	_walls(decor)
	_shelves(decor)
	_hooks(decor, swaying)
	_icicles(decor)
	_snow(decor)
	_ice_block(decor, Vector3(-3.0, FLOOR_Y, -4.4))
	_crates(decor, Vector3(3.3, FLOOR_Y, -4.4))
	_side_piles(decor)
	# Un néon au fond, un coin bleu, et la lampe rouge de l'alarme.
	Props.box(decor, Vector3(2.6, 0.08, 0.14), Vector3(0, 3.05, WALL_Z + 0.9), Props.glowing(Color(0.8, 0.95, 1.0), 2.2))
	Props.light(decor, Vector3(0, 2.4, WALL_Z + 1.7), Color(0.72, 0.9, 1.0), 2.3, 7.5)
	Props.light(decor, Vector3(-5.2, 1.0, -3.6), Color(0.35, 0.6, 1.0), 1.5, 5.5)
	Props.light(decor, Vector3(5.3, 1.2, -3.6), Color(0.45, 0.8, 1.0), 1.2, 5.5)


## Des panneaux de métal blanc, un rail, du givre en bas des murs.
static func _walls(decor: Node3D) -> void:
	var panel: Material = Props.surface(&"plaster", Color(0.5, 0.57, 0.6), Color(0.42, 0.48, 0.5), 0.7, 0.35, 0.9)
	var joint: Material = Props.plain(Color(0.38, 0.48, 0.56), 0.4, 0.4)
	Props.box(decor, Vector3(16, 7, 0.3), Vector3(0, FLOOR_Y + 3.5, WALL_Z), panel)
	for side: float in [-1.0, 1.0]:
		Props.box(decor, Vector3(0.3, 7, 16), Vector3(side * 7.6, FLOOR_Y + 3.5, 0), panel)
		for i: int in 5:
			Props.box(decor, Vector3(0.05, 7, 0.07), Vector3(side * 7.44, FLOOR_Y + 3.5, WALL_Z + 1.9 * i), joint)
	for i: int in 9:
		Props.box(decor, Vector3(0.07, 7, 0.05), Vector3(-7.2 + 1.8 * i, FLOOR_Y + 3.5, WALL_Z + 0.16), joint)
	Props.box(decor, Vector3(16, 0.16, 0.1), Vector3(0, 1.75, WALL_Z + 0.2), joint)
	# Un thermomètre rond : l'aiguille est tout en bas.
	var dial := Node3D.new()
	dial.position = Vector3(-2.35, 2.45, WALL_Z + 0.26)
	decor.add_child(dial)
	Props.tube(dial, 0.42, 0.42, 0.08, Vector3.ZERO, Props.plain(SNOW, 0.5), 30).rotation.x = PI / 2.0
	Props.ring(dial, 0.38, 0.47, Vector3(0, 0, 0.03), Props.plain(Color(0.75, 0.2, 0.18), 0.4)).rotation.x = PI / 2.0
	for i: int in 9:
		var angle: float = lerpf(-2.1, 2.1, i / 8.0)
		var tick: MeshInstance3D = Props.box(dial, Vector3(0.025, 0.08, 0.01), Vector3(sin(angle) * 0.3, cos(angle) * 0.3, 0.05), Props.plain(Color(0.2, 0.45, 0.8) if i < 5 else Color(0.8, 0.25, 0.2)))
		tick.rotation.z = -angle
	Props.rod(dial, Vector3(0, 0, 0.06), Vector3(-0.2, -0.17, 0.06), 0.018, Props.plain(Color(0.1, 0.1, 0.14)))


## De chaque côté, un mur de caisses prises dans une congère, assez haut pour qu'un manchot
## passe derrière sans qu'on le voie arriver.
static func _side_piles(decor: Node3D) -> void:
	var node := Node3D.new()
	decor.add_child(node)
	var white: Material = Props.speckle(SNOW, Color(0.8, 0.89, 0.96), 1.6, 30.0)
	var wood: Material = Props.wood(Color(0.42, 0.37, 0.33), 0.2, false, true)
	for side: float in [-1.0, 1.0]:
		var size: Array[Vector3] = [Vector3(0.95, 0.85, 0.7), Vector3(0.8, 0.95, 0.7), Vector3(0.9, 0.75, 0.65), Vector3(0.7, 0.62, 0.6), Vector3(0.8, 0.7, 0.6)]
		var at: Array[Vector3] = [Vector3(5.35, 0.42, -2.75), Vector3(6.3, 0.47, -2.8), Vector3(7.05, 0.37, -2.7), Vector3(5.75, 1.16, -2.78), Vector3(6.65, 1.27, -2.75)]
		for i: int in size.size():
			var crate: Node3D = Node3D.new()
			crate.position = Vector3(side * at[i].x, FLOOR_Y + at[i].y, at[i].z)
			crate.rotation.y = side * 0.13 * sin(i * 2.3)
			node.add_child(crate)
			Props.box(crate, size[i], Vector3.ZERO, wood)
			for y: float in [-0.3, 0.3]:
				Props.box(crate, Vector3(size[i].x + 0.03, 0.08, size[i].z + 0.03), Vector3(0, y * size[i].y, 0), Props.plain(Color(0.45, 0.5, 0.55), 0.5, 0.4))
			Props.ball(crate, 0.4, Vector3(0, size[i].y * 0.5, 0), white, Vector3(size[i].x * 1.2, 0.3, 0.9))
		for i: int in 5:  # la congère, au pied
			Props.ball(node, 0.62, Vector3(side * (4.95 + 0.6 * i), FLOOR_Y, -2.45 + 0.12 * sin(i * 2.0)), white, Vector3(1.0, 0.5 + 0.2 * (i % 2), 0.6))


## Deux étagères de fer pleines de boîtes que personne n'a rouvertes.
static func _shelves(decor: Node3D) -> void:
	var node := Node3D.new()
	decor.add_child(node)
	var iron: Material = Props.plain(Color(0.5, 0.57, 0.63), 0.35, 0.5)
	var boxes: Array[Color] = [Color(0.86, 0.42, 0.36), Color(0.95, 0.8, 0.4), Color(0.4, 0.68, 0.6), Color(0.85, 0.6, 0.72), Color(0.5, 0.6, 0.85)]
	for side: float in [-1.0, 1.0]:
		var center := Vector3(side * 5.0, FLOOR_Y, WALL_Z + 0.85)
		for x: float in [-1.6, 1.6]:
			for z: float in [-0.4, 0.4]:
				Props.box(node, Vector3(0.08, 4.4, 0.08), center + Vector3(x, 2.2, z), iron)
		for level: int in 4:
			var y: float = 0.45 + 1.15 * level
			Props.box(node, Vector3(3.3, 0.07, 0.95), center + Vector3(0, y, 0), iron)
			Props.box(node, Vector3(3.2, 0.05, 0.9), center + Vector3(0, y + 0.05, 0), Props.plain(SNOW))
			var x: float = -1.35
			for i: int in 5:
				var look: Material = Props.plain(boxes[(i + level * 2 + int(side > 0.0)) % 5].lerp(ICE, 0.22), 0.7)
				var tall: float = 0.36 + 0.13 * ((i * 3 + level) % 4)
				if (i + level) % 4 == 3:  # une grosse boîte de conserve
					Props.tube(node, 0.21, 0.21, tall, center + Vector3(x, y + 0.08 + tall / 2.0, 0.1), look)
					Props.tube(node, 0.215, 0.215, 0.04, center + Vector3(x, y + 0.08 + tall, 0.1), iron)
				else:
					Props.box(node, Vector3(0.48, tall, 0.4), center + Vector3(x, y + 0.08 + tall / 2.0, 0.08), look).rotation.y = 0.12 * sin(i * 2.0 + level)
					Props.box(node, Vector3(0.3, tall * 0.4, 0.02), center + Vector3(x, y + 0.08 + tall / 2.0, 0.3), Props.plain(SNOW))
				Props.ball(node, 0.2, center + Vector3(x, y + 0.09 + tall, 0.08), Props.plain(SNOW), Vector3(1.1, 0.25, 0.9))
				x += 0.67


## Un rail au plafond, des crochets, des jambons sous leur filet. Ils se balancent.
static func _hooks(decor: Node3D, swaying: Array[Node3D]) -> void:
	var iron: Material = Props.plain(Color(0.45, 0.5, 0.56), 0.3, 0.6)
	Props.rod(decor, Vector3(-7.4, 3.75, -4.6), Vector3(7.4, 3.75, -4.6), 0.06, iron)
	for i: int in 6:
		var pivot := Node3D.new()
		pivot.position = Vector3([-5.9, -4.3, -2.9, 2.7, 4.2, 5.8][i], 3.7, -4.6)
		decor.add_child(pivot)
		swaying.append(pivot)
		var low: float = -0.55 - 0.2 * (i % 3)
		Props.rod(pivot, Vector3.ZERO, Vector3(0, low, 0), 0.022, iron)
		Props.ring(pivot, 0.05, 0.085, Vector3(0, low - 0.04, 0), iron).rotation.x = PI / 2.0
		if i == 3:
			Props.rod(pivot, Vector3(0, low - 0.1, 0), Vector3(0.02, low - 0.32, 0), 0.03, iron)  # un crochet vide
		else:
			var meat: Material = Props.plain([Color(0.76, 0.4, 0.36), Color(0.83, 0.56, 0.45)][i % 2].lerp(ICE, 0.15), 0.6)
			Props.ball(pivot, 0.34, Vector3(0, low - 0.72, 0), meat, Vector3(0.82, 1.25, 0.7))
			Props.ball(pivot, 0.17, Vector3(0, low - 0.3, 0), meat, Vector3(0.7, 1.3, 0.7))
			for k: int in 4:  # le filet
				Props.ring(pivot, 0.235, 0.255, Vector3(0, low - 0.42 - 0.17 * k, 0), Props.plain(Color(0.95, 0.9, 0.78))).scale = Vector3(1.0 + 0.12 * sin(k * 1.1), 1, 0.92)
			Props.ball(pivot, 0.24, Vector3(0, low - 0.5, 0), Props.plain(SNOW), Vector3(0.95, 0.4, 0.8))


static func _icicles(decor: Node3D) -> void:
	var node := Node3D.new()
	decor.add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var ice: Material = Props.plain(ICE, 0.06)
	for i: int in 34:
		var long: float = rng.randf_range(0.25, 0.95)
		var x: float = -7.2 + 0.436 * i
		Props.tube(node, rng.randf_range(0.05, 0.1), 0.0, long, Vector3(x, 1.68 - long / 2.0 if i % 2 == 0 and absf(x) < 3.2 else 4.0 - long / 2.0, WALL_Z + 0.32), ice, 7)
	for i: int in 12:  # au bord du rail
		var long: float = rng.randf_range(0.12, 0.4)
		Props.tube(node, 0.035, 0.0, long, Vector3(-6.6 + 1.2 * i, 3.7 - long / 2.0, -4.6), ice, 6)


## Des congères au pied des murs.
static func _snow(decor: Node3D) -> void:
	var white: Material = Props.speckle(SNOW, Color(0.8, 0.89, 0.96), 1.6, 30.0)
	for i: int in 13:
		Props.ball(decor, 0.8, Vector3(-7.0 + 1.17 * i, FLOOR_Y, WALL_Z + 0.75 + 0.3 * sin(i * 1.9)), white, Vector3(1.4, 0.4 + 0.18 * (i % 3), 0.8))
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			Props.ball(decor, 0.75, Vector3(side * 7.1, FLOOR_Y, -4.6 + 1.35 * i), white, Vector3(0.8, 0.35 + 0.2 * (i % 2), 1.3))


## Un gros bloc de glace. Il y a un poisson dedans, et il n'a pas l'air surpris.
static func _ice_block(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = 0.35
	decor.add_child(node)
	Props.ball(node, 0.26, Vector3(-0.05, 0.62, 0.0), Props.plain(Color(0.95, 0.6, 0.35)), Vector3(1.35, 0.85, 0.5))
	Props.tube(node, 0.0, 0.2, 0.3, Vector3(0.42, 0.62, 0.0), Props.plain(Color(0.9, 0.48, 0.28)), 4).rotation.z = PI / 2.0
	Props.ball(node, 0.07, Vector3(-0.24, 0.68, 0.12), Props.plain(SNOW))
	Props.ball(node, 0.032, Vector3(-0.25, 0.68, 0.18), Props.plain(Color.BLACK))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.86, 1.0, 0.42)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var block: MeshInstance3D = Props.box(node, Vector3(1.35, 1.15, 0.8), Vector3(0, 0.58, 0), glass)
	block.set_meta(&"no_ink", true)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.4, 0.4]:
			Props.rod(node, Vector3(x, 0, z), Vector3(x, 1.16, z), 0.014, Props.plain(SNOW, 0.2))
	for y: float in [0.02, 1.16]:
		for z: float in [-0.4, 0.4]:
			Props.rod(node, Vector3(-0.68, y, z), Vector3(0.68, y, z), 0.014, Props.plain(SNOW, 0.2))
		for x: float in [-0.68, 0.68]:
			Props.rod(node, Vector3(x, y, -0.4), Vector3(x, y, 0.4), 0.014, Props.plain(SNOW, 0.2))


## Des cageots de bois recouverts de neige, et une pelle.
static func _crates(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	var wood: Material = Props.wood(Color(0.62, 0.45, 0.28), 0.16)
	for spot: Array in [[Vector3(0, 0.3, 0), 0.2], [Vector3(0.95, 0.3, -0.2), -0.25], [Vector3(0.4, 0.92, -0.1), 0.45]]:
		var crate := Node3D.new()
		crate.position = spot[0]
		crate.rotation.y = spot[1]
		node.add_child(crate)
		Props.box(crate, Vector3(0.8, 0.56, 0.62), Vector3.ZERO, wood)
		Props.ball(crate, 0.4, Vector3(0, 0.29, 0), Props.plain(SNOW), Vector3(1.0, 0.24, 0.78))
	Props.rod(node, Vector3(1.75, 0.0, 0.25), Vector3(1.95, 1.6, -0.1), 0.03, Props.wood(Color(0.7, 0.5, 0.3), 0.1))
	Props.box(node, Vector3(0.42, 0.5, 0.05), Vector3(1.72, 0.16, 0.28), Props.plain(Color(0.8, 0.25, 0.2), 0.4))
