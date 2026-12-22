class_name VoidRoom
extends RefCounted
## Le décor de la zone 7 : rien. Du blanc jusqu'au bout, deux chaises, et très loin, ce qui
## reste des autres pièces, déjà presque effacé.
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
	# Ce qui reste des autres pièces, de plus en plus pâle.
	_garage_door(_relic(decor, Vector3(-9.5, FLOOR_Y, -14.0), 0.35))
	_greenhouse(_relic(decor, Vector3(9.8, FLOOR_Y, -15.5), -0.3))
	_snowman(_relic(decor, Vector3(5.6, FLOOR_Y, -10.8), -0.2))
	_doll_house(_relic(decor, Vector3(-5.6, FLOOR_Y, -11.4), 0.3))
	_projector(_relic(decor, Vector3(14.5, FLOOR_Y, -11.0), -0.6))
	for spot: Array in [[Vector3(-3.1, 3.5, -7.6), 0.4], [Vector3(3.4, 3.9, -8.2), -0.5], [Vector3(0.7, 4.6, -9.4), 0.2]]:
		_hanging_card(decor, spot[0], spot[1], swaying)
	Props.light(decor, Vector3(-3.0, 3.6, -1.6), Color(0.9, 0.94, 1.0), 1.1, 8.0)
	Props.light(decor, Vector3(3.0, 3.0, -2.2), Color(1.0, 0.96, 0.9), 0.9, 7.0)
	return ground


## Des traces de pas qui partent dans le blanc : des petites, et des toutes petites.
static func footprints(decor: Node3D) -> void:
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.27, 0.31, 0.4)
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i: int in 15:
		var z: float = -4.3 - 0.72 * i
		var x: float = -3.5 - 0.02 * i
		var side: float = -1.0 if i % 2 == 0 else 1.0
		Props.ball(decor, 0.15, Vector3(x + side * 0.16, FLOOR_Y + 0.015, z), look, Vector3(0.62, 0.05, 1.25))
		for k: int in 2:
			var step: float = -1.0 if (i + k) % 2 == 0 else 1.0
			Props.ball(decor, 0.055, Vector3(x - 0.7 + step * 0.09, FLOOR_Y + 0.015, z - 0.36 * k), look, Vector3(1.0, 0.08, 1.15))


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
	Props.ink(node, INK)


static func _relic(decor: Node3D, at: Vector3, turn: float) -> Node3D:
	_shadow(decor, at + Vector3(0, 0.01, 0), Vector2(2.2, 1.1), 0.16)
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	decor.add_child(node)
	return node


static func _pale(shade: float = 0.0) -> Material:
	return Props.plain(Color(0.84, 0.86, 0.9).darkened(shade), 0.9)


static func _garage_door(node: Node3D) -> void:
	Props.box(node, Vector3(4.6, 3.6, 0.2), Vector3(0, 1.8, 0), _pale())
	for i: int in 4:
		Props.box(node, Vector3(4.1, 0.7, 0.06), Vector3(0, 0.55 + 0.85 * i, 0.12), _pale(0.06))
	Props.ink(node, 0.02)


static func _greenhouse(node: Node3D) -> void:
	for x: float in [-1.8, -0.6, 0.6, 1.8]:
		Props.box(node, Vector3(0.1, 2.6, 0.1), Vector3(x, 1.3, 0), _pale(0.08))
	for y: float in [0.1, 1.35, 2.6]:
		Props.box(node, Vector3(3.7, 0.1, 0.1), Vector3(0, y, 0), _pale(0.08))
	for side: float in [-1.0, 1.0]:
		Props.rod(node, Vector3(side * 1.8, 2.6, 0), Vector3(0, 3.7, 0), 0.06, _pale(0.08))
	Props.ink(node, 0.02)


static func _snowman(node: Node3D) -> void:
	Props.ball(node, 0.8, Vector3(0, 0.6, 0), _pale())
	Props.ball(node, 0.55, Vector3(0, 1.7, 0), _pale())
	Props.ball(node, 0.38, Vector3(0, 2.5, 0), _pale())
	Props.tube(node, 0.3, 0.3, 0.4, Vector3(0, 2.98, 0), _pale(0.14))
	Props.tube(node, 0.46, 0.46, 0.05, Vector3(0, 2.8, 0), _pale(0.14))
	Props.ink(node, 0.016)


static func _doll_house(node: Node3D) -> void:
	Props.box(node, Vector3(1.8, 1.9, 0.8), Vector3(0, 0.95, 0), _pale())
	var roof := PrismMesh.new()
	roof.size = Vector3(2.2, 0.9, 1.0)
	Props.add(node, roof, Vector3(0, 2.35, 0), _pale(0.1))
	for i: int in 4:
		Props.box(node, Vector3(0.46, 0.5, 0.04), Vector3(-0.42 + 0.84 * (i % 2), 0.55 + 0.8 * (i / 2), 0.41), _pale(0.2))
	Props.ink(node, 0.016)


static func _projector(node: Node3D) -> void:
	Props.box(node, Vector3(1.4, 0.9, 0.6), Vector3(0, 2.0, 0), _pale(0.06))
	for x: float in [-0.4, 0.45]:
		Props.tube(node, 0.48, 0.48, 0.1, Vector3(x, 2.85, 0), _pale(0.1), 24).rotation.x = PI / 2.0
	for i: int in 3:
		Props.rod(node, Vector3(0, 1.6, 0), Vector3(cos(TAU * i / 3.0) * 0.9, 0, sin(TAU * i / 3.0) * 0.9), 0.06, _pale(0.1))
	Props.ink(node, 0.016)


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
	Props.ink(card, 0.01)
