class_name Jungle
extends RefCounted
## Ce qui entoure la serre : une jungle serrée contre les vitres, sur trois côtés. On ne voit
## ni l'horizon ni le bord du décor ; une trouée laisse passer le soleil.

const FLOOR_Y: float = Room.FLOOR_Y
const WALL_Z: float = Room.WALL_Z
## Le milieu de la trouée, et sa demi-largeur.
const GAP_X: float = 5.6
const GAP: float = 3.4


static func build(decor: Node3D, swaying: Array[Node3D]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	_backdrop(decor, 17.0, 6.6, Color(0.42, 0.5, 0.3), 1.0)
	_backdrop(decor, 13.6, 5.2, Color(0.2, 0.32, 0.17), 4.0)
	_trunks(decor, dice)
	_wall_of_leaves(decor, dice)
	_crowns(decor, dice)
	_plants(decor, dice)
	_ferns_and_flowers(decor, dice)
	_vines(decor, swaying)


## Un point du fer à cheval autour de la serre : `along` de -1 (à gauche, vers nous) à 1 (à
## droite, vers nous), en passant par le fond ; `far` : la distance aux vitres.
static func spot(along: float, far: float) -> Vector3:
	var side: float = 7.6 + far
	var back: float = WALL_Z - far
	var front: float = 5.0
	var depth: float = front - back
	var whole: float = 2.0 * depth + 2.0 * side
	var at: float = (along * 0.5 + 0.5) * whole
	if at < depth:
		return Vector3(-side, FLOOR_Y, front - at)
	if at < depth + 2.0 * side:
		return Vector3(-side + at - depth, FLOOR_Y, back)
	return Vector3(side, FLOOR_Y, back + at - depth - 2.0 * side)


## Vaut 1 dans la trouée du soleil, 0 ailleurs.
static func _opening(at: Vector3) -> float:
	return smoothstep(GAP * 1.5, GAP * 0.5, absf(at.x - GAP_X * (absf(at.z) + 4.0) / 18.0)) if at.z < WALL_Z - 0.5 else 0.0


## Le fond : un rideau vert uni, à la cime irrégulière. Il bouche tous les trous.
static func _backdrop(decor: Node3D, far: float, tall: float, color: Color, turn: float) -> void:
	var tops: Array[Vector3] = []
	const STEPS: int = 150
	for i: int in STEPS + 1:
		var foot: Vector3 = spot(lerpf(-1.0, 1.0, float(i) / STEPS), far - 7.0)
		var high: float = tall + 1.1 * sin(i * 0.31 + turn) + 0.6 * sin(i * 0.83 + turn * 2.0) + 0.35 * sin(i * 2.1)
		tops.append(foot + Vector3(0, lerpf(high, 3.0 + 0.3 * sin(i * 1.3), _opening(foot)), 0))
	var paint: StandardMaterial3D = Props.plain(color, 1.0)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tools: Array[SurfaceTool] = []
	for part: int in 3:  # à gauche, au fond, à droite
		tools.append(SurfaceTool.new())
		tools[part].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[part].set_smooth_group(0)
	for i: int in STEPS:
		var a := Vector3(tops[i].x, FLOOR_Y - 0.3, tops[i].z)
		var b := Vector3(tops[i + 1].x, FLOOR_Y - 0.3, tops[i + 1].z)
		var middle: Vector3 = (a + b) / 2.0
		var part: int = 1 if middle.z < WALL_Z - far + 7.05 else (0 if middle.x < 0.0 else 2)
		for point: Vector3 in [a, tops[i], tops[i + 1], a, tops[i + 1], b]:
			tools[part].add_vertex(point)
	for tool: SurfaceTool in tools:
		tool.generate_normals()
		tool.set_material(paint)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		decor.add_child(node)


## De gros troncs, avec leurs racines en ailerons.
static func _trunks(decor: Node3D, dice: RandomNumberGenerator) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.8
	trunk.bottom_radius = 1.0
	trunk.height = 1.0
	trunk.radial_segments = 9
	var spots: Array[Transform3D] = []
	for i: int in 34:
		var foot: Vector3 = spot(lerpf(-0.95, 0.95, i / 33.0), dice.randf_range(1.8, 5.2))
		if _opening(foot) > 0.15:
			continue  # rien devant le soleil
		var thick: float = dice.randf_range(0.14, 0.42)
		var tall: float = 11.0
		var lean := Basis(Vector3(0, 0, 1), dice.randf_range(-0.1, 0.1))
		spots.append(Transform3D(lean * Basis.from_scale(Vector3(thick, tall, thick)), foot + Vector3(0, tall / 2.0, 0)))
		for k: int in 4:
			var out := Vector3(cos(k * 1.6 + i), 0, sin(k * 1.6 + i))
			spots.append(Transform3D(RoomDetails._basis_along((Vector3(0, 1.0, 0) - out * 0.55).normalized(), 0.0) * Basis.from_scale(Vector3(thick * 0.35, 1.5, thick * 0.35)), foot + out * thick * 1.5 + Vector3(0, 0.45, 0)))
	RoomDetails.many(decor, trunk, Props.surface(&"wood", Color(0.33, 0.27, 0.19), Color(0.22, 0.3, 0.16), 1.2, 0.6), spots, 8, 0.4)


## Des milliers de feuilles, du sol à la cime, de plus en plus claires vers le haut.
static func _wall_of_leaves(decor: Node3D, dice: RandomNumberGenerator) -> void:
	var tones: Array[Color] = [Color(0.1, 0.2, 0.1), Color(0.18, 0.32, 0.14), Color(0.34, 0.46, 0.17)]
	for layer: int in 3:
		var leaves: Array[Transform3D] = []
		for i: int in 2400:
			var foot: Vector3 = spot(dice.randf_range(-1.0, 1.0), [4.4, 3.0, 1.9][layer] + dice.randf_range(-0.7, 0.7))
			var top: float = lerpf([6.8, 5.6, 4.2][layer], [2.6, 2.0, 1.5][layer], _opening(foot))
			var high: float = top * pow(dice.randf(), [0.8, 0.9, 1.25][layer])
			var toward := Vector3(-foot.x * 0.12, 0, 1.0 if foot.z < WALL_Z else 0.0)
			var way: Vector3 = (toward + Vector3(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.1, 0.5), dice.randf_range(-0.5, 0.6))).normalized()
			leaves.append(Transform3D(RoomDetails._basis_along(way, dice.randf() * TAU).scaled_local(Vector3.ONE * dice.randf_range(0.55, 1.15)), foot + Vector3(0, high, 0)))
		RoomDetails.many(decor, RoomDetails.leaf_mesh(0.62), RoomDetails.leaf_paint(tones[layer]), leaves, 50 + layer, 0.5)


## Tout en haut, les couronnes des grands arbres.
static func _crowns(decor: Node3D, dice: RandomNumberGenerator) -> void:
	var leaves: Array[Transform3D] = []
	for i: int in 46:
		var middle: Vector3 = spot(dice.randf_range(-1.0, 1.0), dice.randf_range(1.6, 5.5)) + Vector3(0, dice.randf_range(7.6, 9.8), 0)
		if _opening(middle) > 0.0:
			continue
		for k: int in 26:
			var out := Vector3(dice.randfn(0.0, 1.0), dice.randfn(0.0, 0.5), dice.randfn(0.0, 1.0)).normalized()
			leaves.append(Transform3D(RoomDetails._basis_along((out + Vector3(0, -0.6, 0)).normalized(), dice.randf() * TAU).scaled_local(Vector3.ONE * dice.randf_range(0.7, 1.3)), middle + out * 1.1))
	RoomDetails.many(decor, RoomDetails.leaf_mesh(0.6), RoomDetails.leaf_paint(Color(0.26, 0.4, 0.15)), leaves, 58, 0.5)


## Au premier rang, collées aux vitres : des bouquets de feuilles géantes et des palmes.
static func _plants(decor: Node3D, dice: RandomNumberGenerator) -> void:
	var giant: Array[Transform3D] = []
	var palms: Array[Transform3D] = []
	for i: int in 58:
		var foot: Vector3 = spot(lerpf(-0.98, 0.98, i / 57.0) + dice.randf_range(-0.01, 0.01), dice.randf_range(0.9, 1.9))
		var low: float = 1.0 - 0.45 * _opening(foot)
		var stem: float = dice.randf_range(0.5, 2.1) * low
		if i % 3 == 0:  # un palmier : des palmes de petites feuilles
			for k: int in 8:
				var turn: float = TAU * k / 8.0 + i
				var last: Vector3 = foot + Vector3(0, stem + 0.7, 0)
				for n: int in 11:
					var t: float = n / 10.0
					var at: Vector3 = last + Vector3(cos(turn) * 1.35 * t, 0.75 * t - 1.35 * t * t, sin(turn) * 1.35 * t)
					for side: float in [-1.0, 1.0]:
						var out := Vector3(cos(turn + side * 1.1), -0.35, sin(turn + side * 1.1)).normalized()
						palms.append(Transform3D(RoomDetails._basis_along(out, 0.0).scaled_local(Vector3(0.42, 1.0, 0.6) * (0.55 * sin(PI * (0.15 + 0.75 * t)))), at))
		else:
			for k: int in 9:
				var turn: float = k * 2.4 + i
				var up: float = dice.randf_range(0.35, 1.3)
				giant.append(Transform3D(RoomDetails._basis_along(Vector3(cos(turn), up, sin(turn)).normalized(), dice.randf() * 0.6).scaled_local(Vector3.ONE * dice.randf_range(1.1, 1.9) * low), foot + Vector3(0, stem * 0.35 * dice.randf(), 0)))
	RoomDetails.many(decor, RoomDetails.leaf_mesh(0.5), RoomDetails.leaf_paint(Color(0.24, 0.44, 0.18)), giant, 61, 0.45, true)
	RoomDetails.many(decor, RoomDetails.leaf_mesh(0.42), RoomDetails.leaf_paint(Color(0.4, 0.52, 0.2)), palms, 62, 0.4, true)


static func _ferns_and_flowers(decor: Node3D, dice: RandomNumberGenerator) -> void:
	var ferns: Array[Transform3D] = []
	for i: int in 1500:
		var foot: Vector3 = spot(dice.randf_range(-1.0, 1.0), dice.randf_range(0.35, 2.0))
		var lean := Vector3(dice.randf_range(-0.9, 0.9), 1.0, dice.randf_range(-0.9, 0.9)).normalized()
		ferns.append(Transform3D(RoomDetails._basis_along(lean, dice.randf() * TAU).scaled_local(Vector3(0.45, 1.0, 0.6) * dice.randf_range(0.5, 1.25)), foot))
	RoomDetails.many(decor, RoomDetails.leaf_mesh(0.45), RoomDetails.leaf_paint(Color(0.2, 0.36, 0.13)), ferns, 63, 0.5)
	var blooms: Array[Color] = [Color(0.86, 0.22, 0.2), Color(0.94, 0.55, 0.16), Color(0.86, 0.4, 0.62)]
	for kind: int in 3:
		var petals: Array[Transform3D] = []
		for i: int in 11:
			var middle: Vector3 = spot(dice.randf_range(-0.8, 0.8), dice.randf_range(0.7, 1.3)) + Vector3(0, dice.randf_range(0.9, 3.4), 0)
			var size: float = dice.randf_range(0.2, 0.34)
			for k: int in 6:
				var turn: float = TAU * k / 6.0
				petals.append(Transform3D(RoomDetails._basis_along(Vector3(cos(turn), sin(turn), 0.45).normalized(), 0.0).scaled_local(Vector3.ONE * size), middle))
		RoomDetails.many(decor, RoomDetails.leaf_mesh(0.8), RoomDetails.leaf_paint(blooms[kind]), petals, 64 + kind, 0.25)


## Des lianes tendues d'un arbre à l'autre, avec leurs feuilles.
static func _vines(decor: Node3D, swaying: Array[Node3D]) -> void:
	var bark: Material = Props.plain(Color(0.26, 0.22, 0.13), 0.95)
	for i: int in 7:
		var x: float = -8.4 + 2.5 * i
		if absf(x - GAP_X * 0.6) < 1.4:
			continue  # rien devant le soleil
		var node := Node3D.new()
		node.position = Vector3(x, 4.4, WALL_Z - 1.1)
		decor.add_child(node)
		swaying.append(node)
		RoomDetails.cable(node, Vector3.ZERO, Vector3(2.4, 0.3, -0.4), 0.55 + 0.25 * (i % 3), 0.035, bark)
		RoomDetails.foliage(node, [[Vector3(0.7, -0.75, -0.1), 0.2], [Vector3(1.3, -0.85, -0.2), 0.24], [Vector3(1.9, -0.5, -0.3), 0.2]], 26, 0.32, Color(0.3, 0.44, 0.16), 70 + i, 0.6)
