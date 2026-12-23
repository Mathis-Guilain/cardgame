class_name VoidRoom
extends RefCounted
## Le décor de la zone 7 : une page blanche. Les pièces traversées sont là, tout autour,
## esquissées au crayon ; elles s'effacent et se redessinent (voir Sketch et RoomLife).
## Construit par Room dans `decor` ; ce qui se balance va dans `swaying`.

const FLOOR_Y: float = Room.FLOOR_Y
const INK: float = 0.012

const WHITE := Color(0.95, 0.955, 0.97)
const CHAIR := Color(0.86, 0.87, 0.9)


static func set_air(environment: Environment) -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = WHITE
	environment.ambient_light_color = Color(0.86, 0.89, 0.96)
	environment.fog_enabled = true
	environment.fog_light_color = WHITE
	# La brume ne commence qu'au-delà de la table : les cartes restent nettes.
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 7.5
	environment.fog_depth_end = 34.0
	environment.fog_depth_curve = 0.75
	environment.fog_density = 0.95


## Rend la matière du sol, que Room éclaire en même temps que le ciel.
static func build(decor: Node3D, swaying: Array[Node3D]) -> StandardMaterial3D:
	# Le sol est de la couleur du ciel : on ne voit pas où il s'arrête.
	var ground := StandardMaterial3D.new()
	ground.albedo_color = WHITE
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Props.box(decor, Vector3(160, 0.2, 160), Vector3(0, FLOOR_Y - 0.1, -40), ground).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow(decor, Vector3(0, FLOOR_Y + 0.01, 0.2), Vector2(5.0, 3.4), 0.2)
	_chair(decor, Vector3(-4.9, FLOOR_Y, -3.6), 0.5)
	_chair(decor, Vector3(5.2, FLOOR_Y, -4.4), -0.7)
	_draw(decor, "Garage", Vector3(-7.4, FLOOR_Y, -9.6), 0.42, _garage)
	_draw(decor, "Greenhouse", Vector3(7.6, FLOOR_Y, -10.2), -0.4, _greenhouse)
	_draw(decor, "Freezer", Vector3(2.3, FLOOR_Y, -15.5), -0.1, _freezer)
	_draw(decor, "Attic", Vector3(-3.4, FLOOR_Y, -17.0), 0.12, _attic)
	_draw(decor, "Cinema", Vector3(12.0, FLOOR_Y, -4.2), -1.0, _cinema)
	_draw(decor, "Stand", Vector3(-11.6, FLOOR_Y, -3.6), 1.0, _stand)
	_draw(decor, "Path", Vector3(0, FLOOR_Y + 0.02, 0), 0.0, _path)
	_pencil(decor, Vector3(-3.5, FLOOR_Y, -5.4), 0.5)
	_eraser(decor, Vector3(3.9, FLOOR_Y, -5.9), -0.35)
	_paper_balls(decor)
	for spot: Array in [[Vector3(-3.1, 3.5, -7.6), 0.4], [Vector3(3.4, 3.9, -8.2), -0.5], [Vector3(0.7, 4.6, -9.4), 0.2]]:
		_hanging_card(decor, spot[0], spot[1], swaying)
	Props.light(decor, Vector3(-3.0, 3.6, -1.6), Color(0.9, 0.94, 1.0), 1.1, 8.0)
	Props.light(decor, Vector3(3.0, 3.0, -2.2), Color(1.0, 0.96, 0.9), 0.9, 7.0)
	return ground


## Des traces de pas qui partent dans le blanc : des petites, et des toutes petites.
static func footprints(decor: Node3D) -> void:
	_steps(decor, Vector3(-3.5, FLOOR_Y, -4.3), Vector3(-0.02, 0, -0.72), 15, Color(0.27, 0.31, 0.4))


## Les mêmes, dehors, devant le garage : elles s'en vont sur le côté.
static func steps_home(decor: Node3D) -> void:
	_steps(decor, Vector3(0.9, FLOOR_Y + 0.03, -5.4), Vector3(0.52, 0, 0.42), 13, Color(0.13, 0.12, 0.08))


static func _steps(decor: Node3D, from: Vector3, stride: Vector3, amount: int, color: Color) -> void:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var walk := Node3D.new()
	walk.position = from
	walk.basis = Basis.looking_at(stride.normalized(), Vector3.UP)
	decor.add_child(walk)
	var long: float = stride.length()
	for i: int in amount:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		Props.ball(walk, 0.15, Vector3(side * 0.16, 0.015, -long * i), look, Vector3(0.62, 0.05, 1.25))
		for k: int in 2:
			var step: float = -1.0 if (i + k) % 2 == 0 else 1.0
			Props.ball(walk, 0.055, Vector3(-0.7 + step * 0.09, 0.015, -long * (i + 0.5 * k)), look, Vector3(1.0, 0.08, 1.15))


## Une ombre douce posée par terre (le sol, lui, n'en reçoit pas).
static func _shadow(parent: Node3D, at: Vector3, size: Vector2, strength: float) -> void:
	for i: int in 4:
		var look := StandardMaterial3D.new()
		look.albedo_color = Color(0.35, 0.4, 0.5, strength * 0.3)
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.render_priority = i
		var disc := CylinderMesh.new()
		var width: float = 1.0 - 0.17 * i
		disc.top_radius = width
		disc.bottom_radius = width
		disc.height = 0.002
		disc.radial_segments = 40
		var node: MeshInstance3D = Props.add(parent, disc, at + Vector3(0, 0.003 * i, 0), look)
		node.scale = Vector3(size.x, 1.0, size.y)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _chair(decor: Node3D, at: Vector3, turn: float) -> void:
	_shadow(decor, at + Vector3(0, 0.01, 0), Vector2(0.95, 0.75), 0.3)
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	decor.add_child(node)
	var look: Material = Props.plain(CHAIR, 0.7)
	Props.box(node, Vector3(1.0, 0.1, 0.95), Vector3(0, 1.0, 0), look)
	for x: float in [-0.42, 0.42]:
		Props.box(node, Vector3(0.09, 1.0, 0.09), Vector3(x, 0.5, 0.4), look)
		Props.box(node, Vector3(0.09, 2.3, 0.09), Vector3(x, 1.15, -0.42), look)
	for y: float in [1.45, 1.8, 2.15]:
		Props.box(node, Vector3(0.84, 0.14, 0.05), Vector3(0, y, -0.42), look)


## Une pièce au crayon : `strokes` la dessine dans son repère, vers nous.
static func _draw(decor: Node3D, title: String, at: Vector3, turn: float, strokes: Callable) -> void:
	var place := Transform3D(Basis(Vector3.UP, turn), at)
	var sketch := Sketch.new(place.affine_inverse() * Vector3(0, 2.2, 3.6), title.hash())
	strokes.call(sketch)
	sketch.finish(decor, title).transform = place


static func _garage(pen: Sketch) -> void:
	pen.rect(Vector3(0, 1.75, 0), Vector2(5.4, 3.5), 1.2)
	pen.line(Vector3(-3.1, 3.4, 0.1), Vector3(0, 5.0, 0.1), 1.4)
	pen.line(Vector3(0, 5.0, 0.1), Vector3(3.1, 3.4, 0.1), 1.4)
	pen.rect(Vector3(0, 1.45, 0.08), Vector2(4.0, 2.9), 1.3)
	pen.wash(Vector3(0, 1.95, 0.05), Vector2(3.9, 1.9), Color(0.78, 0.42, 0.28))
	for i: int in 5:  # la porte est restée à moitié ouverte
		pen.line(Vector3(-2.0, 2.65 - 0.36 * i, 0.1), Vector3(2.0, 2.65 - 0.36 * i, 0.1), 0.9)
	pen.hatch(Vector3(0, 0.5, 0.02), Vector2(3.7, 0.95), 0.13, 0.8)
	pen.loop(Vector3(0, 4.15, 0.12), Vector3(0.36, 0, 0), Vector3(0, 0.36, 0))
	pen.line(Vector3(0, 4.15, 0.12), Vector3(0.0, 4.4, 0.12), 0.7)
	pen.line(Vector3(0, 4.15, 0.12), Vector3(0.18, 4.05, 0.12), 0.7)
	# Une roue de secours, un bidon ; la voiture n'a pas été dessinée.
	pen.loop(Vector3(3.5, 0.6, 0.6), Vector3(0.6, 0, 0), Vector3(0, 0.6, 0), 1.2)
	pen.loop(Vector3(3.5, 0.6, 0.6), Vector3(0.26, 0, 0), Vector3(0, 0.26, 0))
	pen.rect(Vector3(-3.2, 0.5, 0.5), Vector2(0.7, 1.0))
	pen.hatch(Vector3(-3.2, 0.42, 0.5), Vector2(0.55, 0.7), 0.12)


static func _greenhouse(pen: Sketch) -> void:
	for z: float in [-1.6, 1.6]:
		var thick: float = 0.6 if z < 0.0 else 1.2
		pen.rect(Vector3(0, 1.4, z), Vector2(5.0, 2.8), thick)
		pen.line(Vector3(-2.5, 2.8, z), Vector3(0, 4.3, z), thick)
		pen.line(Vector3(0, 4.3, z), Vector3(2.5, 2.8, z), thick)
		for x: float in [-1.25, 0.0, 1.25]:
			pen.line(Vector3(x, 0, z), Vector3(x, 4.3 - absf(x) * 0.6, z), thick * 0.7)
	for spot: Vector2 in [Vector2(-2.5, 2.8), Vector2(0, 4.3), Vector2(2.5, 2.8), Vector2(-2.5, 0), Vector2(2.5, 0)]:
		pen.line(Vector3(spot.x, spot.y, -1.6), Vector3(spot.x, spot.y, 1.6), 0.8)
	pen.wash(Vector3(-0.5, 1.2, 0), Vector2(3.2, 2.2), Color(0.42, 0.62, 0.34))
	pen.wash(Vector3(1.5, 0.8, 0.4), Vector2(1.4, 1.4), Color(0.6, 0.72, 0.36))
	for plant: Array in [[-1.6, 1.7, 7], [-0.2, 2.5, 9], [1.3, 1.5, 6]]:  # des plantes, d'un seul geste
		var root := Vector3(plant[0], 0, 0.6)
		var top: Vector3 = root + Vector3(0, plant[1], 0)
		pen.path([root, root.lerp(top, 0.5) + Vector3(0.09, 0, 0), top] as Array[Vector3], 1.2)
		for k: int in int(plant[2]):
			var way: float = lerpf(-1.9, 1.9, float(k) / (int(plant[2]) - 1))
			var tip: Vector3 = top + Vector3(sin(way) * 1.0, cos(way) * 0.55 - 0.15, 0)
			var middle: Vector3 = top.lerp(tip, 0.55)
			pen.path([top, middle + Vector3(0, 0.2, 0), tip, middle - Vector3(0, 0.02, 0), top] as Array[Vector3], 0.8, Color(0.27, 0.4, 0.3))


static func _freezer(pen: Sketch) -> void:
	pen.box(Vector3(2.6, 0.75, 0), Vector3(3.0, 1.5, 1.4), 1.3)
	pen.wash(Vector3(2.6, 0.8, 0.7), Vector2(2.8, 1.3), Color(0.5, 0.7, 0.85))
	pen.line(Vector3(1.1, 1.5, -0.7), Vector3(1.5, 3.0, -1.0), 1.1)
	pen.line(Vector3(4.1, 1.5, -0.7), Vector3(4.5, 3.0, -1.0), 1.1)
	pen.line(Vector3(1.5, 3.0, -1.0), Vector3(4.5, 3.0, -1.0), 1.1)
	for i: int in 9:  # des stalactites
		var x: float = 1.2 + 0.35 * i
		pen.path([Vector3(x, 1.45, 0.72), Vector3(x + 0.08, 1.05 - 0.12 * (i % 3), 0.72), Vector3(x + 0.16, 1.45, 0.72)] as Array[Vector3], 0.7)
	# Le bonhomme de neige, son chapeau, une branche en moins.
	pen.loop(Vector3(-0.9, 0.9, 0.3), Vector3(1.05, 0, 0), Vector3(0, 0.92, 0), 1.3)
	pen.loop(Vector3(-0.9, 2.35, 0.3), Vector3(0.72, 0, 0), Vector3(0, 0.66, 0), 1.3)
	pen.loop(Vector3(-0.9, 3.4, 0.3), Vector3(0.5, 0, 0), Vector3(0, 0.48, 0), 1.3)
	pen.line(Vector3(-1.6, 3.8, 0.35), Vector3(-0.2, 3.8, 0.35), 1.5)
	pen.rect(Vector3(-0.9, 4.2, 0.35), Vector2(0.85, 0.75), 1.2)
	pen.hatch(Vector3(-0.95, 4.2, 0.35), Vector2(0.75, 0.65), 0.09, 0.9)
	pen.path([Vector3(-1.6, 2.5, 0.4), Vector3(-2.4, 2.9, 0.4), Vector3(-2.7, 3.4, 0.4)] as Array[Vector3], 1.1)
	pen.line(Vector3(-0.9, 3.36, 0.8), Vector3(-0.35, 3.26, 0.8), 1.4, Color(0.85, 0.46, 0.2))
	for x: float in [-1.08, -0.74]:
		pen.loop(Vector3(x, 3.55, 0.8), Vector3(0.05, 0, 0), Vector3(0, 0.06, 0), 1.6)
	pen.wash(Vector3(-0.9, 2.85, 0.5), Vector2(1.5, 0.3), Color(0.8, 0.28, 0.26))


static func _attic(pen: Sketch) -> void:
	pen.line(Vector3(-5.2, 0, 0), Vector3(0, 7.2, 0), 1.6)
	pen.line(Vector3(0, 7.2, 0), Vector3(5.2, 0, 0), 1.6)
	pen.line(Vector3(-2.9, 3.2, 0), Vector3(2.9, 3.2, 0), 1.3)
	pen.line(Vector3(0, 3.2, 0), Vector3(0, 7.2, 0), 1.1)
	pen.loop(Vector3(1.05, 4.35, 0), Vector3(0.62, 0, 0), Vector3(0, 0.62, 0), 1.2)
	pen.line(Vector3(0.43, 4.35, 0), Vector3(1.67, 4.35, 0), 0.8)
	pen.line(Vector3(1.05, 3.73, 0), Vector3(1.05, 4.97, 0), 0.8)
	# L'armoire à glace, la porte entrouverte.
	pen.box(Vector3(-1.5, 1.35, 0.4), Vector3(1.7, 2.7, 0.7), 1.3)
	pen.line(Vector3(-0.65, 2.65, 0.8), Vector3(0.0, 2.5, 1.5), 1.1)
	pen.line(Vector3(0.0, 2.5, 1.5), Vector3(0.0, 0.1, 1.5), 1.1)
	pen.line(Vector3(0.0, 0.1, 1.5), Vector3(-0.65, 0.05, 0.8), 1.1)
	pen.hatch(Vector3(-1.5, 1.3, 0.76), Vector2(1.2, 2.0), 0.2, 0.6)
	pen.wash(Vector3(-1.5, 1.4, 0.7), Vector2(1.6, 2.4), Color(0.86, 0.64, 0.34))
	for i: int in 3:
		pen.box(Vector3(2.4 - 0.12 * i, 0.3 + 0.55 * i, 0.4), Vector3(1.4 - 0.25 * i, 0.5, 0.7), 0.9)


static func _cinema(pen: Sketch) -> void:
	pen.rect(Vector3(0, 3.1, 0), Vector2(5.2, 3.0), 1.5)
	pen.rect(Vector3(0, 3.1, 0.02), Vector2(4.8, 2.6), 0.8)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:  # les plis du rideau
			var x: float = side * (2.75 + 0.28 * i)
			pen.path([Vector3(x, 4.9, 0.2), Vector3(x + side * 0.1, 3.2, 0.2), Vector3(x - side * 0.06, 1.6, 0.2), Vector3(x + side * 0.08, 0.2, 0.2)] as Array[Vector3], 1.1)
		pen.wash(Vector3(side * 3.3, 2.6, 0.15), Vector2(1.3, 4.6), Color(0.76, 0.24, 0.26))
	pen.line(Vector3(-4.2, 4.95, 0.2), Vector3(4.2, 4.95, 0.2), 1.4)
	for row: int in 2:
		for i: int in 5 - row:
			var at := Vector3(-2.2 + 1.1 * i + 0.55 * row, 0, 1.6 + 1.3 * row)
			pen.path([at + Vector3(-0.4, 0, 0), at + Vector3(-0.42, 1.0, 0), at + Vector3(-0.2, 1.3, 0), at + Vector3(0.2, 1.3, 0), at + Vector3(0.42, 1.0, 0), at + Vector3(0.4, 0, 0)] as Array[Vector3], 1.2)
			pen.line(at + Vector3(-0.42, 0.55, 0), at + Vector3(0.42, 0.55, 0), 0.8)


static func _stand(pen: Sketch) -> void:
	pen.box(Vector3(0, 0.65, 0), Vector3(3.8, 1.3, 1.0), 1.3)
	for x: float in [-1.8, 1.8]:
		pen.line(Vector3(x, 1.3, 0.4), Vector3(x, 3.3, 0.4), 1.2)
	pen.line(Vector3(-2.2, 3.3, 0.8), Vector3(2.2, 3.3, 0.8), 1.3)
	pen.line(Vector3(-1.9, 4.1, -0.2), Vector3(1.9, 4.1, -0.2), 1.3)
	for i: int in 8:  # l'auvent rayé
		var x: float = -2.2 + 4.4 * i / 7.0
		pen.line(Vector3(x, 3.3, 0.8), Vector3(x * 0.86, 4.1, -0.2), 0.9)
		if i < 7:
			pen.path([Vector3(x, 3.3, 0.82), Vector3(x + 0.31, 3.02, 0.82), Vector3(x + 0.63, 3.3, 0.82)] as Array[Vector3], 1.0)
			if i % 2 == 0:
				pen.wash(Vector3(x + 0.3, 3.62, 0.3), Vector2(0.6, 0.8), Color(0.85, 0.32, 0.28))
	pen.rect(Vector3(0, 0.7, 0.55), Vector2(2.2, 0.7))
	pen.hatch(Vector3(0, 0.7, 0.56), Vector2(1.8, 0.4), 0.2, 0.8)


## Le chemin parcouru, en pointillés : il part de la table et passe d'une pièce à l'autre.
static func _path(pen: Sketch) -> void:
	var stops: Array[Vector3] = [Vector3(-10.0, 0, -4.0), Vector3(-7.2, 0, -8.0), Vector3(-1.8, 0, -9.0), Vector3(6.6, 0, -8.3), Vector3(2.4, 0, -13.2), Vector3(-3.0, 0, -14.6), Vector3(3.0, 0, -7.2), Vector3(10.4, 0, -4.4), Vector3(2.2, 0, -4.9)]
	var curve := Curve3D.new()
	for i: int in stops.size():
		var along: Vector3 = (stops[mini(i + 1, stops.size() - 1)] - stops[maxi(i - 1, 0)]) * 0.18
		curve.add_point(stops[i], -along, along)
	var at: float = 0.0
	while at < curve.get_baked_length() - 0.4:
		pen.path([curve.sample_baked(at), curve.sample_baked(at + 0.18), curve.sample_baked(at + 0.36)] as Array[Vector3], 1.6, Color(0.76, 0.32, 0.28))
		at += 0.72


## Le crayon qui a tout dessiné, abandonné par terre.
static func _pencil(decor: Node3D, at: Vector3, turn: float) -> void:
	_shadow(decor, at + Vector3(0, 0.01, 0), Vector2(1.5, 0.4), 0.3)
	var node := Node3D.new()
	node.position = at + Vector3(0, 0.15, 0)
	node.rotation = Vector3(0, turn, PI / 2.0)
	decor.add_child(node)
	Props.tube(node, 0.15, 0.15, 1.9, Vector3.ZERO, Props.plain(Color(0.88, 0.68, 0.26), 0.45), 6)
	Props.tube(node, 0.15, 0.045, 0.34, Vector3(0, -1.12, 0), Props.plain(Color(0.87, 0.74, 0.56), 0.8), 6)
	Props.tube(node, 0.045, 0.0, 0.11, Vector3(0, -1.34, 0), Props.plain(Color(0.16, 0.16, 0.2), 0.5), 6)
	Props.tube(node, 0.157, 0.157, 0.2, Vector3(0, 1.04, 0), Props.plain(Color(0.7, 0.72, 0.76), 0.3, 0.6), 14)
	Props.tube(node, 0.145, 0.15, 0.2, Vector3(0, 1.23, 0), Props.plain(Color(0.88, 0.5, 0.5), 0.8), 14)


static func _eraser(decor: Node3D, at: Vector3, turn: float) -> void:
	_shadow(decor, at + Vector3(0, 0.01, 0), Vector2(0.75, 0.5), 0.3)
	var node := Node3D.new()
	node.position = at + Vector3(0, 0.17, 0)
	node.rotation.y = turn
	decor.add_child(node)
	Props.box(node, Vector3(0.95, 0.32, 0.5), Vector3.ZERO, Props.plain(Color(0.9, 0.62, 0.62), 0.85))
	Props.box(node, Vector3(0.52, 0.335, 0.515), Vector3(-0.2, 0, 0), Props.plain(Color(0.35, 0.47, 0.66), 0.7))
	for i: int in 14:  # les peluches de gomme
		Props.rod(decor, at + Vector3(0.75 + 0.11 * (i % 5), 0.03, -0.35 + 0.17 * (i / 3)), at + Vector3(0.82 + 0.11 * (i % 5), 0.03, -0.31 + 0.17 * (i / 3)), 0.016, Props.plain(Color(0.7, 0.52, 0.55)))


## Des dessins ratés, en boule.
static func _paper_balls(decor: Node3D) -> void:
	var paper: Material = Props.plain(Color(0.9, 0.9, 0.88), 0.95)
	for spot: Vector3 in [Vector3(-2.5, 0.2, -6.4), Vector3(4.9, 0.17, -5.0), Vector3(1.6, 0.18, -7.4), Vector3(-5.8, 0.2, -5.6)]:
		_shadow(decor, Vector3(spot.x, FLOOR_Y + 0.01, spot.z), Vector2(0.34, 0.26), 0.26)
		for i: int in 6:
			var chunk: MeshInstance3D = Props.box(decor, Vector3(0.28, 0.22, 0.25), Vector3(spot.x, FLOOR_Y + spot.y, spot.z) + Vector3(sin(i * 2.1), 0.4 * cos(i * 1.7), cos(i * 2.9)) * 0.06, paper)
			chunk.rotation = Vector3(i * 1.1, i * 0.7, i * 1.9)


## Une carte vierge pendue à un fil dont on ne voit pas le bout.
static func _hanging_card(decor: Node3D, at: Vector3, turn: float, swaying: Array[Node3D]) -> void:
	var node := Node3D.new()
	node.position = at + Vector3(0, 6.0, 0)
	decor.add_child(node)
	swaying.append(node)
	Props.rod(node, Vector3.ZERO, Vector3(0, -5.6, 0), 0.008, Props.plain(Color(0.6, 0.63, 0.7)))
	var card := Node3D.new()
	card.position = Vector3(0, -6.0, 0)
	card.rotation.y = turn
	node.add_child(card)
	Props.box(card, Vector3(0.56, 0.8, 0.02), Vector3.ZERO, Props.plain(Color(0.92, 0.9, 0.86)))
