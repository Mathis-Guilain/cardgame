class_name ChestModel
extends Node3D
## Le coffre des événements : une vieille malle au couvercle bombé, cerclée de fer, avec son
## cadenas, ses poignées et une doublure de velours. `lid` tourne pour l'ouvrir ; une lueur sort
## quand il est ouvert. Affichage seulement.

const SIZE := Vector3(1.06, 0.45, 0.62)
const WALL: float = 0.045
const ARCH: float = 0.2
const STAVES: int = 9

var lid: Node3D

var _glow: OmniLight3D


func _init() -> void:
	var oak: Material = Props.wood(Color(0.42, 0.25, 0.13), 0.13)
	var dark: Material = Props.wood(Color(0.27, 0.16, 0.09), 0.2)
	var iron: Material = Props.plain(Color(0.2, 0.19, 0.2), 0.5, 0.5)
	var brass: Material = Props.plain(Color(0.76, 0.56, 0.25), 0.36, 0.5)
	var velvet: Material = Props.plain(Color(0.38, 0.07, 0.09), 0.95)
	var half: Vector3 = SIZE / 2.0
	# Le bas : quatre parois autour d'un vrai creux doublé de velours, sur un socle.
	Props.box(self, Vector3(SIZE.x + 0.07, 0.06, SIZE.z + 0.07), Vector3(0, 0.03, 0), dark)
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(SIZE.x, SIZE.y - 0.05, WALL), Vector3(0, SIZE.y / 2.0 + 0.025, side * (half.z - WALL / 2.0)), oak)
		Props.box(self, Vector3(WALL, SIZE.y - 0.05, SIZE.z - WALL), Vector3(side * (half.x - WALL / 2.0), SIZE.y / 2.0 + 0.025, 0), oak)
		Props.box(self, Vector3(SIZE.x - 0.1, SIZE.y - 0.1, 0.012), Vector3(0, SIZE.y / 2.0 + 0.03, side * (half.z - WALL - 0.006)), velvet)
		Props.box(self, Vector3(0.012, SIZE.y - 0.1, SIZE.z - 0.1), Vector3(side * (half.x - WALL - 0.006), SIZE.y / 2.0 + 0.03, 0), velvet)
	for i: int in 6:  # le fond, en coussins
		Props.ball(self, 0.13, Vector3(-0.36 + 0.36 * (i % 3), 0.1, -0.12 + 0.24 * (i / 3)), velvet, Vector3(1.4, 0.5, 1.0))
	# Le fer : cornières, cerclages, rivets.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Props.box(self, Vector3(0.09, SIZE.y - 0.02, 0.016), Vector3(x * (half.x - 0.04), SIZE.y / 2.0 + 0.01, z * (half.z + 0.004)), iron)
			Props.box(self, Vector3(0.016, SIZE.y - 0.02, 0.09), Vector3(x * (half.x + 0.004), SIZE.y / 2.0 + 0.01, z * (half.z - 0.04)), iron)
	for y: float in [0.1, SIZE.y - 0.03]:
		_rim(self, y, iron)
		for i: int in 7:
			_rivet(self, Vector3(-0.45 + 0.15 * i, y, half.z + 0.016), brass)
	for x: float in [-0.27, 0.27]:
		Props.box(self, Vector3(0.07, SIZE.y - 0.03, 0.018), Vector3(x, SIZE.y / 2.0 + 0.01, half.z + 0.006), iron)
		_rivet(self, Vector3(x, 0.2, half.z + 0.018), brass)
		_rivet(self, Vector3(x, 0.32, half.z + 0.018), brass)
	# Une poignée de chaque côté.
	for side: float in [-1.0, 1.0]:
		var grip: MeshInstance3D = Props.ring(self, 0.055, 0.075, Vector3(side * (half.x + 0.022), 0.25, 0), iron)
		grip.rotation.z = PI / 2.0 + side * 0.15
		Props.box(self, Vector3(0.03, 0.05, 0.09), Vector3(side * (half.x + 0.012), 0.315, 0), brass)
	# La plaque de la serrure.
	Props.box(self, Vector3(0.17, 0.17, 0.014), Vector3(0, 0.33, half.z + 0.012), brass)
	Props.ball(self, 0.018, Vector3(0, 0.335, half.z + 0.02), Props.plain(Color(0.05, 0.03, 0.03)), Vector3(1, 1, 0.4))
	Props.box(self, Vector3(0.013, 0.05, 0.006), Vector3(0, 0.305, half.z + 0.021), Props.plain(Color(0.05, 0.03, 0.03)))

	_build_lid(oak, dark, iron, brass, velvet)
	_glow = Props.light(self, Vector3(0, 0.35, 0.05), Color(1.0, 0.72, 0.34), 0.0, 1.8)


## Le couvercle : des lattes en arc entre deux joues de bois. Il tourne autour du bord arrière.
func _build_lid(oak: Material, dark: Material, iron: Material, brass: Material, velvet: Material) -> void:
	lid = Node3D.new()
	lid.position = Vector3(0, SIZE.y, -SIZE.z / 2.0)
	add_child(lid)
	var middle := Node3D.new()
	middle.position = Vector3(0, 0.0, SIZE.z / 2.0)
	lid.add_child(middle)
	for i: int in STAVES:
		_stave(middle, i, SIZE.x, 0.035, 0.0, oak if i % 2 == 0 else dark)
		for x: float in [-0.485, -0.27, 0.27, 0.485]:
			_stave(middle, i, 0.075, 0.018, 0.022, iron, x)
			if i % 2 == 1:
				_rivet(middle, Vector3(x, 0, 0) + _arc(float(i) + 0.5, 0.035), brass)
	for side: float in [-1.0, 1.0]:  # les joues, en tranches
		for i: int in 5:
			var low: float = i / 5.0
			var wide: float = sqrt(1.0 - pow(low + 0.1, 2.0)) * (SIZE.z - 0.02)
			Props.box(middle, Vector3(0.04, ARCH / 5.0 + 0.004, wide), Vector3(side * (SIZE.x / 2.0 - 0.024), ARCH * (low + 0.1), 0), oak)
	Props.box(middle, Vector3(SIZE.x - 0.08, 0.01, SIZE.z - 0.06), Vector3(0, 0.02, 0), velvet)
	_rim(middle, 0.012, iron)
	# Le moraillon, et le cadenas qui pend.
	Props.box(middle, Vector3(0.075, 0.13, 0.016), Vector3(0, -0.035, SIZE.z / 2.0 + 0.024), iron)
	_rivet(middle, Vector3(0, 0.012, SIZE.z / 2.0 + 0.034), brass)


## Un point de l'arc du couvercle, `out` mètres au-dessus du bois.
static func _arc(step: float, out: float) -> Vector3:
	var angle: float = PI * step / STAVES
	return Vector3(0, sin(angle) * (ARCH + out), -cos(angle) * (SIZE.z / 2.0 + out))


func _stave(parent: Node3D, index: int, wide: float, thick: float, out: float, material: Material, x: float = 0.0) -> void:
	var a: Vector3 = _arc(index, out)
	var b: Vector3 = _arc(index + 1, out)
	var piece: MeshInstance3D = Props.box(parent, Vector3(wide, thick, a.distance_to(b) + 0.012), (a + b) / 2.0 + Vector3(x, 0, 0), material)
	piece.rotation.x = -atan2(b.y - a.y, b.z - a.z)


## Un cercle de fer autour de la malle, sans boucher le creux.
func _rim(parent: Node3D, y: float, material: Material) -> void:
	for side: float in [-1.0, 1.0]:
		Props.box(parent, Vector3(SIZE.x + 0.025, 0.045, 0.02), Vector3(0, y, side * (SIZE.z / 2.0 + 0.004)), material)
		Props.box(parent, Vector3(0.02, 0.045, SIZE.z + 0.025), Vector3(side * (SIZE.x / 2.0 + 0.004), y, 0), material)


func _rivet(parent: Node3D, at: Vector3, material: Material) -> void:
	Props.ball(parent, 0.013, at, material)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_glow.light_energy = 1.5 * clampf(-lid.rotation.x / 1.6, 0.0, 1.0)
