class_name TableLook
extends RefCounted
## L'habillage de la table, différent dans chaque zone : comptoir rayé au stand, établi au
## garage, planches moussues dans la serre, inox givré dans la chambre froide, vieille malle
## et tapis usé au grenier, laque et velours dans la salle des souvenirs, bois délavé qui
## s'effrite dans le vide. La taille et les places des cartes ne changent jamais.

const TOP := Vector3(8.2, 0.2, 5.6)
const CENTER_Z: float = 0.3
## Les rebords : devant, derrière (Z) et sur les côtés (X).
const BACK_Z: float = -2.56
const FRONT_Z: float = 3.16
const SIDE_X: float = 4.17
const MAT := Vector2(3.86, 2.42)
const LEG_HEIGHT: float = 1.7


## Refait la table dans `root` (qui ne contient que ça).
static func dress(place: StringName, root: Node3D) -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.queue_free()
	match place:
		&"stand": _stand(root)
		&"greenhouse": _greenhouse(root)
		&"cold_room": _cold_room(root)
		&"attic": _attic(root)
		&"memories": _memories(root)
		&"void": _void(root)
		_: _garage(root)


# --- Briques -------------------------------------------------------------------

static func _body(root: Node3D, top: Material, rim: Material, legs: Material) -> void:
	Props.box(root, TOP, Vector3(0, -0.1, CENTER_Z), top)
	for z: float in [BACK_Z, FRONT_Z]:
		Props.box(root, Vector3(8.5, 0.27, 0.16), Vector3(0, -0.105, z), rim)
	for x: float in [-SIDE_X, SIDE_X]:
		Props.box(root, Vector3(0.16, 0.27, 5.88), Vector3(x, -0.105, CENTER_Z), rim)
		for z: float in [-2.2, 2.8]:
			Props.box(root, Vector3(0.26, LEG_HEIGHT, 0.26), Vector3(x * 0.93, -1.05, z), legs)


## Le tapis de jeu et son filet.
static func _mat(root: Node3D, cloth: Material, line: Material, width: float = 0.02) -> void:
	Props.box(root, Vector3(MAT.x, 0.006, MAT.y), Vector3.ZERO, cloth)
	for side: float in [-1.0, 1.0]:
		Props.box(root, Vector3(MAT.x - 0.1, 0.008, width), Vector3(0, 0, side * (MAT.y / 2.0 - 0.05)), line)
		Props.box(root, Vector3(width, 0.008, MAT.y - 0.08), Vector3(side * (MAT.x / 2.0 - 0.05), 0, 0), line)


## Beaucoup de fois la même forme, dessinées d'un coup.
static func _many(root: Node3D, mesh: PrimitiveMesh, material: Material, spots: Array[Transform3D]) -> void:
	mesh.material = material
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = mesh
	crowd.instance_count = spots.size()
	for i: int in spots.size():
		crowd.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	root.add_child(node)


static func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _ball_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return mesh


static func _at(spot: Vector3, size: Vector3 = Vector3.ONE, turn: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled_local(size), spot)


# --- Les zones -----------------------------------------------------------------

## Comptoir de fête foraine : planches claires, rebord rayé rouge et crème, ampoules.
static func _stand(root: Node3D) -> void:
	var red: Material = Props.plain(Color(0.68, 0.16, 0.14), 0.6)
	_body(root, Props.wood(Color(0.56, 0.35, 0.2), 0.56), red, Props.wood(Color(0.36, 0.2, 0.12), 0.3))
	var stripes: Array[Transform3D] = []
	for i: int in 14:
		for z: float in [BACK_Z, FRONT_Z]:
			stripes.append(_at(Vector3(-3.9 + i * 0.6, -0.105, z)))
	for i: int in 9:
		for x: float in [-SIDE_X, SIDE_X]:
			stripes.append(_at(Vector3(x, -0.105, -2.1 + i * 0.6), Vector3.ONE, PI / 2.0))
	_many(root, _box_mesh(Vector3(0.3, 0.278, 0.168)), Props.plain(Color(0.95, 0.88, 0.72), 0.65), stripes)
	var bulbs: Array[Transform3D] = []
	for x: float in [-SIDE_X, SIDE_X]:
		for z: float in [BACK_Z, FRONT_Z]:
			bulbs.append(_at(Vector3(x, 0.09, z)))
	_many(root, _ball_mesh(0.085), Props.glowing(Color(1.0, 0.78, 0.38), 1.4), bulbs)
	_mat(root, Props.speckle(Color(0.13, 0.24, 0.2), Color(0.1, 0.19, 0.17), 2.0, 90.0), Props.plain(Color(0.78, 0.58, 0.26), 0.5, 0.3))


## Établi : bois taché de cambouis, cornières en acier boulonnées, réglette et bande de chantier.
static func _garage(root: Node3D) -> void:
	var steel: Material = Props.speckle(Color(0.36, 0.38, 0.4), Color(0.28, 0.29, 0.31), 3.0, 60.0)
	_body(root, Props.wood(Color(0.33, 0.25, 0.19), 0.7), steel, steel)
	var bolts: Array[Transform3D] = []
	for i: int in 10:
		bolts.append(_at(Vector3(-3.78 + i * 0.84, 0.03, BACK_Z), Vector3(1, 0.5, 1)))
	for i: int in 6:
		for x: float in [-SIDE_X, SIDE_X]:
			bolts.append(_at(Vector3(x, 0.03, -1.9 + i * 0.9), Vector3(1, 0.5, 1)))
	_many(root, _ball_mesh(0.042), Props.plain(Color(0.66, 0.67, 0.68), 0.35, 0.5), bolts)
	# Bande jaune et noire sur le rebord de devant.
	Props.box(root, Vector3(8.36, 0.004, 0.13), Vector3(0, 0.031, FRONT_Z), Props.plain(Color(0.86, 0.64, 0.12), 0.7))
	var bands: Array[Transform3D] = []
	for i: int in 26:
		bands.append(Transform3D(Basis(Vector3.UP, 0.7), Vector3(-4.05 + i * 0.324, 0.0335, FRONT_Z)))
	_many(root, _box_mesh(Vector3(0.1, 0.004, 0.15)), Props.plain(Color(0.09, 0.085, 0.08), 0.8), bands)
	# De l'huile, à peine plus sombre que le bois : rien qui ressemble à l'ombre d'une chute.
	for spot: Array in [[Vector3(3.5, 0.001, -2.1), 0.2], [Vector3(3.2, 0.001, -2.25), 0.09], [Vector3(-3.7, 0.001, -2.0), 0.14]]:
		var stain: MeshInstance3D = Props.tube(root, spot[1], spot[1], 0.004, spot[0], Props.plain(Color(0.23, 0.17, 0.13), 0.45), 24)
		stain.scale = Vector3(1.3, 1, 0.75)
	_mat(root, Props.speckle(Color(0.15, 0.16, 0.17), Color(0.11, 0.115, 0.12), 6.0, 120.0), Props.plain(Color(0.84, 0.62, 0.14), 0.6), 0.03)


## Vieilles planches verdies : mousse sur les bords, une liane qui court, un carré d'herbe.
static func _greenhouse(root: Node3D) -> void:
	var old: Material = Props.wood(Color(0.31, 0.29, 0.18), 0.46)
	_body(root, Props.wood(Color(0.42, 0.37, 0.24), 0.4), old, old)
	var moss: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	for i: int in 54:
		var along: float = i / 54.0
		var side: int = i % 4
		var slide: float = fposmod(along * 7.3, 1.0) * 2.0 - 1.0
		var spot := Vector3(slide * 4.1, 0.02, BACK_Z if side == 0 else FRONT_Z) if side < 2 else Vector3(-SIDE_X if side == 2 else SIDE_X, 0.02, CENTER_Z + slide * 2.8)
		var big: float = 0.6 + 0.7 * fposmod(along * 13.7, 1.0)
		moss.append(_at(spot, Vector3(1.5, 0.42, 1.0) * big, along * 40.0))
	_many(root, _ball_mesh(0.1), Props.speckle(Color(0.27, 0.4, 0.15), Color(0.18, 0.3, 0.11), 14.0, 90.0), moss)
	# La liane sur les deux côtés et le fond.
	var stem: Material = Props.plain(Color(0.2, 0.36, 0.14))
	for side: float in [-1.0, 1.0]:
		var last := Vector3(side * SIDE_X, 0.05, 2.9)
		for i: int in range(1, 12):
			var next := Vector3(side * (SIDE_X + 0.07 * sin(i * 1.9)), 0.06 + 0.02 * (i % 2), 2.9 - i * 0.49)
			Props.rod(root, last, next, 0.018, stem)
			leaves.append(_at(next + Vector3(0.06 * (1 if i % 2 == 0 else -1), 0.02, 0), Vector3(1.0, 0.22, 0.62), i * 2.4))
			last = next
	_many(root, _ball_mesh(0.105), Props.plain(Color(0.38, 0.6, 0.24), 0.7), leaves)
	_mat(root, Props.speckle(Color(0.17, 0.27, 0.11), Color(0.12, 0.2, 0.08), 9.0, 130.0), Props.plain(Color(0.6, 0.48, 0.28), 0.9), 0.035)


## Table d'inox : reflets froids, bord de glace, stalactites et givre dans les coins.
static func _cold_room(root: Node3D) -> void:
	var ice: StandardMaterial3D = Props.plain(Color(0.68, 0.86, 0.95), 0.12)
	ice.emission_enabled = true
	ice.emission = Color(0.12, 0.2, 0.26)
	var steel: Material = Props.speckle(Color(0.42, 0.5, 0.56), Color(0.36, 0.44, 0.5), 1.2, 25.0)
	_body(root, steel, ice, Props.plain(Color(0.4, 0.46, 0.5), 0.35, 0.4))
	# Les soudures entre les plaques.
	for x: float in [-2.6, 2.6]:
		Props.box(root, Vector3(0.02, 0.004, 5.5), Vector3(x, 0.0, CENTER_Z), Props.plain(Color(0.24, 0.3, 0.34)))
	var spikes: Array[Transform3D] = []
	for i: int in 34:
		var long: float = 0.5 + 0.9 * fposmod(i * 0.618, 1.0)
		spikes.append(_at(Vector3(-4.1 + i * 0.25, -0.23 - 0.13 * long, FRONT_Z + 0.03), Vector3(1, long, 1)))
	var spike := CylinderMesh.new()
	spike.top_radius = 0.045
	spike.bottom_radius = 0.0
	spike.height = 0.26
	spike.radial_segments = 8
	_many(root, spike, ice, spikes)
	var snow: Array[Transform3D] = []
	for x: float in [-1.0, 1.0]:
		for z: float in [BACK_Z + 0.12, FRONT_Z - 0.12]:
			for i: int in 5:
				snow.append(_at(Vector3(x * (SIDE_X - 0.1 - 0.17 * i), 0.0, z + 0.05 * (i % 2)), Vector3(1.6, 0.55, 1.2) * (1.1 - 0.17 * i)))
	_many(root, _ball_mesh(0.13), Props.plain(Color(0.9, 0.95, 1.0), 0.95), snow)
	_mat(root, Props.speckle(Color(0.12, 0.2, 0.28), Color(0.09, 0.16, 0.24), 3.0, 100.0), Props.plain(Color(0.75, 0.88, 0.96), 0.3), 0.02)


## Dessus de malle : bois presque noir, coins de laiton, napperon de dentelle et tapis à franges.
static func _attic(root: Node3D) -> void:
	var trunk: Material = Props.wood(Color(0.2, 0.13, 0.12), 0.3)
	_body(root, Props.wood(Color(0.33, 0.21, 0.17), 0.36), trunk, trunk)
	var brass: Material = Props.plain(Color(0.6, 0.45, 0.22), 0.45, 0.4)
	for x: float in [-SIDE_X, SIDE_X]:
		for z: float in [BACK_Z, FRONT_Z]:
			Props.box(root, Vector3(0.42, 0.29, 0.42), Vector3(x - signf(x) * 0.12, -0.105, z - signf(z) * 0.12), brass)
			Props.ball(root, 0.045, Vector3(x - signf(x) * 0.12, 0.045, z - signf(z) * 0.12), brass)
	# La dentelle dépasse devant et derrière.
	var lace: Array[Transform3D] = []
	for i: int in 28:
		for z: float in [BACK_Z + 0.1, FRONT_Z - 0.1]:
			lace.append(_at(Vector3(-3.78 + i * 0.28, 0.001, z)))
	var scallop := CylinderMesh.new()
	scallop.top_radius = 0.15
	scallop.bottom_radius = 0.15
	scallop.height = 0.006
	scallop.radial_segments = 16
	_many(root, scallop, Props.plain(Color(0.66, 0.6, 0.5), 0.95), lace)
	var holes: Array[Transform3D] = []
	for spot: Transform3D in lace:
		holes.append(_at(spot.origin + Vector3(0, 0.001, 0)))
	var hole := CylinderMesh.new()
	hole.top_radius = 0.05
	hole.bottom_radius = 0.05
	hole.height = 0.007
	hole.radial_segments = 10
	_many(root, hole, Props.plain(Color(0.2, 0.13, 0.11), 0.95), holes)
	# Un tapis mité, avec ses franges.
	_mat(root, Props.speckle(Color(0.27, 0.13, 0.2), Color(0.2, 0.1, 0.16), 5.0, 110.0), Props.plain(Color(0.55, 0.42, 0.3), 0.95), 0.045)
	var fringe: Array[Transform3D] = []
	for i: int in 30:
		for side: float in [-1.0, 1.0]:
			if (i * 7 + int(side)) % 9 != 0:  # il en manque
				fringe.append(_at(Vector3(side * (MAT.x / 2.0 + 0.05), 0.0, -1.16 + i * 0.08), Vector3.ONE, 0.25 * sin(i * 2.7)))
	_many(root, _box_mesh(Vector3(0.12, 0.006, 0.022)), Props.plain(Color(0.6, 0.5, 0.38), 0.95), fringe)


## Laque sombre, velours rouge et or ; les bords sont une pellicule de film.
static func _memories(root: Node3D) -> void:
	var lacquer: Material = Props.plain(Color(0.07, 0.05, 0.06), 0.3)
	_body(root, Props.wood(Color(0.3, 0.11, 0.08), 1.4), lacquer, lacquer)
	var frames: Array[Transform3D] = []
	for i: int in 34:
		for z: float in [BACK_Z, FRONT_Z]:
			frames.append(_at(Vector3(-4.05 + i * 0.2455, 0.031, z)))
	for i: int in 22:
		for x: float in [-SIDE_X, SIDE_X]:
			frames.append(_at(Vector3(x, 0.031, -2.3 + i * 0.2455)))
	_many(root, _box_mesh(Vector3(0.1, 0.004, 0.08)), Props.plain(Color(0.86, 0.78, 0.6), 0.6), frames)
	var gold: Material = Props.plain(Color(0.84, 0.62, 0.26), 0.35, 0.45)
	for side: float in [-1.0, 1.0]:
		Props.box(root, Vector3(8.1, 0.01, 0.025), Vector3(0, 0.0, CENTER_Z + side * 2.74), gold)
	_mat(root, Props.speckle(Color(0.36, 0.05, 0.08), Color(0.27, 0.035, 0.06), 4.0, 140.0), gold, 0.03)
	var knobs: Array[Transform3D] = []
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			knobs.append(_at(Vector3(x * (MAT.x / 2.0 - 0.05), 0.0, z * (MAT.y / 2.0 - 0.05)), Vector3(1, 0.4, 1)))
	_many(root, _ball_mesh(0.07), gold, knobs)


## La seule chose qui reste : un bois délavé dont le bord s'en va en morceaux.
static func _void(root: Node3D) -> void:
	var faded: Material = Props.wood(Color(0.97, 0.965, 0.95), 0.56)
	Props.box(root, TOP, Vector3(0, -0.1, CENTER_Z), faded)
	var crumbs: Array[Transform3D] = []
	for i: int in 90:
		var edge: int = i % 4
		var slide: float = fposmod(i * 0.618, 1.0) * 2.0 - 1.0
		var away: float = pow(fposmod(i * 0.377, 1.0), 2.0) * 1.1
		var spot := Vector3(slide * 4.1, 0, (BACK_Z - away) if edge == 0 else (FRONT_Z + away)) if edge < 2 else Vector3((SIDE_X + away) * (1.0 if edge == 2 else -1.0), 0, CENTER_Z + slide * 2.8)
		var size: float = 1.25 - 0.95 * away / 1.1
		spot.y = -0.1 - 0.5 * away * fposmod(i * 0.73, 1.0)
		crumbs.append(Transform3D(Basis.from_euler(Vector3(away * i, i * 1.3 * minf(away * 3.0, 1.0), away * 2.0)).scaled_local(Vector3.ONE * size), spot))
	_many(root, _box_mesh(Vector3(0.2, 0.18, 0.2)), Props.plain(Color(0.93, 0.925, 0.92), 0.9), crumbs)
	_mat(root, Props.speckle(Color(0.86, 0.86, 0.87), Color(0.8, 0.8, 0.82), 2.0, 90.0), Props.plain(Color(0.42, 0.42, 0.46), 0.8))
