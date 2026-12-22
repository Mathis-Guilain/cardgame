class_name ProgressLamps
extends Node3D
## L'avancée dans la zone : une lumière par combat, dans le décor, au mur derrière
## l'adversaire. Chaque zone a la sienne. Stand : lampions pendus sous le toit ; garage :
## phares vissés sur une poutre ; serre : fleurs d'une liane qui s'ouvrent ; chambre
## froide : un grand thermomètre qui remonte ; grenier : une maison de poupées dont les
## fenêtres s'allument ; salle des souvenirs : une pellicule, un souvenir par image ; vide
## blanc : des portes sans mur, qui s'ouvrent. Affichage seulement.

## Devant le mur du fond.
const BACK_Z: float = Room.WALL_Z + 0.42

var _place: StringName = &""
var _looks: Array[StandardMaterial3D] = []
var _colors: Array[Color] = []
var _lit: Array[bool] = []
## Ce qui change en plus de la couleur : { numéro : Callable(allumée) }.
var _effects: Dictionary = {}


func count() -> int:
	return _looks.size()


func is_lit(index: int) -> bool:
	return _lit[index]


func build(place: StringName, amount: int) -> void:
	if place == _place and amount == count():
		return
	_place = place
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_looks.clear()
	_colors.clear()
	_lit.clear()
	_effects.clear()
	match place:
		&"stand": _lanterns(amount)
		&"greenhouse": _flowers(amount)
		&"cold_room": _thermometer(amount)
		&"attic": _doll_house(amount)
		&"memories": _film_strip(amount)
		&"void": _doors(amount)
		_: _headlights(amount)
	Props.ink(self, 0.012)
	_lit.resize(amount)
	for i: int in amount:
		set_lit(i, false)


func set_lit(index: int, lit: bool) -> void:
	if index < 0 or index >= count():
		return
	_lit[index] = lit
	var look: StandardMaterial3D = _looks[index]
	look.albedo_color = _colors[index] if lit else _colors[index].darkened(0.68)
	look.emission = _colors[index] if lit else Color.BLACK
	look.emission_energy_multiplier = 0.85 if lit else 0.0
	if _effects.has(index):
		(_effects[index] as Callable).call(lit)


static func _x(index: int, amount: int, spacing: float) -> float:
	return (index - (amount - 1) / 2.0) * spacing


func _bulb(color: Color) -> StandardMaterial3D:
	var look: StandardMaterial3D = Props.plain(color, 0.7)
	look.emission_enabled = true
	_looks.append(look)
	_colors.append(color)
	return look


## Stand : des lampions de papier pendus à une corde, sous le toit du garage.
func _lanterns(amount: int) -> void:
	var rope: Material = Props.plain(Color(0.16, 0.12, 0.1))
	var gold: Material = Props.plain(Color(0.86, 0.66, 0.3), 0.4, 0.4)
	var colors: Array[Color] = [Color(1.0, 0.7, 0.25), Color(1.0, 0.42, 0.34), Color(0.42, 0.8, 1.0), Color(0.58, 0.95, 0.45), Color(0.95, 0.52, 0.88)]
	var before := Vector3(_x(-1, amount, 1.12) + 0.35, 3.42, BACK_Z)
	for i: int in amount + 1:
		var end: bool = i == amount
		var top := Vector3(_x(i, amount, 1.12) - (0.35 if end else 0.0), 3.42 if end else 3.3 - 0.05 * (1 - absi(i - amount / 2) % 2), BACK_Z)
		Props.rod(self, before, top, 0.016, rope)
		before = top
		if end:
			break
		var at: Vector3 = top + Vector3(0, -0.34, 0)
		var color: Color = colors[i % colors.size()]
		Props.ball(self, 0.23, at, _bulb(color), Vector3(1.0, 0.86, 1.0))
		for k: int in 3:  # les plis du papier
			var y: float = -0.1 + 0.1 * k
			Props.ring(self, 0.218 - 0.022 * absi(k - 1), 0.232 - 0.022 * absi(k - 1), at + Vector3(0, y, 0), Props.plain(color.darkened(0.45)))
		for side: float in [-1.0, 1.0]:
			Props.tube(self, 0.09, 0.09, 0.05, at + Vector3(0, side * 0.2, 0), gold, 14)
		Props.tube(self, 0.012, 0.035, 0.16, at + Vector3(0, -0.3, 0), Props.plain(Color(0.8, 0.2, 0.2)), 8)


## Garage : des phares de voiture récupérés, vissés sur une poutre de tôle.
func _headlights(amount: int) -> void:
	var spacing: float = 1.02
	var steel: Material = Props.plain(Color(0.38, 0.41, 0.45), 0.4, 0.6)
	var chrome: Material = Props.plain(Color(0.78, 0.8, 0.84), 0.2, 0.7)
	var length: float = amount * spacing + 0.3
	var y: float = 2.24
	Props.box(self, Vector3(length, 0.2, 0.08), Vector3(0, y, BACK_Z), steel)
	for side: float in [-1.0, 1.0]:
		for i: int in 3:  # bandes jaunes de chantier
			Props.box(self, Vector3(0.06, 0.205, 0.085), Vector3(side * (length / 2.0 - 0.08 - 0.12 * i), y, BACK_Z), Props.plain(Color(0.92, 0.7, 0.16), 0.5)).rotation.z = 0.3
	for i: int in amount:
		var at := Vector3(_x(i, amount, spacing), y, BACK_Z + 0.1)
		Props.tube(self, 0.25, 0.17, 0.16, at, chrome, 24).rotation.x = PI / 2.0
		Props.ring(self, 0.2, 0.265, at + Vector3(0, 0, 0.08), chrome).rotation.x = PI / 2.0
		Props.ball(self, 0.205, at + Vector3(0, 0, 0.07), _bulb(Color(1.0, 0.8, 0.42)), Vector3(1, 1, 0.38))
		for k: int in 3:  # les stries du verre
			Props.box(self, Vector3(0.012, 0.32 - 0.07 * absi(k - 1), 0.012), at + Vector3(0.09 * (k - 1), 0, 0.15 - 0.012 * absi(k - 1)), Props.plain(Color(0.55, 0.45, 0.3)))
		if i < amount - 1:
			Props.rod(self, at + Vector3(0.26, -0.04, -0.04), at + Vector3(spacing - 0.26, 0.04, -0.04), 0.018, Props.plain(Color(0.7, 0.16, 0.12), 0.5))


## Serre : une liane court sur la vitre ; ses fleurs sont en bouton, puis s'ouvrent.
func _flowers(amount: int) -> void:
	var stem: Material = Props.plain(Color(0.25, 0.46, 0.2))
	var spacing: float = 1.06
	var before := Vector3(_x(0, amount, spacing) - 0.9, 2.78, BACK_Z)
	for i: int in (amount + 1) * 4:
		var x: float = _x(0, amount, spacing) - 0.7 + (amount * spacing + 0.5) * i / (amount * 4.0 + 3.0)
		var next := Vector3(x, 2.97 + 0.13 * sin(x * 2.9), BACK_Z)
		Props.rod(self, before, next, 0.03, stem)
		if i % 2 == 0:
			var leaf: MeshInstance3D = Props.ball(self, 0.13, next + Vector3(0.04, 0.12 * (1 if i % 4 == 0 else -1), 0.02), Props.plain(Color(0.32, 0.58, 0.26)), Vector3(0.6, 1.2, 0.25))
			leaf.rotation.z = 0.7 * (1 if i % 4 == 0 else -1)
		before = next
	for i: int in amount:
		var x: float = _x(i, amount, spacing)
		var flower := Node3D.new()
		flower.position = Vector3(x, 3.01 + 0.13 * sin(x * 2.9), BACK_Z + 0.12)
		add_child(flower)
		var petals: StandardMaterial3D = _bulb([Color(1.0, 0.55, 0.8), Color(0.55, 1.0, 0.8), Color(1.0, 0.85, 0.4)][i % 3])
		var open := Node3D.new()
		flower.add_child(open)
		for k: int in 6:
			var angle: float = TAU * k / 6.0
			var petal: MeshInstance3D = Props.ball(open, 0.15, Vector3(cos(angle), sin(angle), 0) * 0.17, petals, Vector3(1.0, 0.68, 0.3))
			petal.rotation.z = angle
		Props.ball(open, 0.1, Vector3(0, 0, 0.05), Props.glowing(Color(1.0, 0.9, 0.55), 0.7), Vector3(1, 1, 0.7))
		var bud := Node3D.new()
		flower.add_child(bud)
		Props.ball(bud, 0.12, Vector3(0, 0.05, 0), petals, Vector3(0.75, 1.25, 0.75))
		for side: float in [-1.0, 1.0]:
			Props.ball(bud, 0.09, Vector3(side * 0.06, -0.05, 0.04), stem, Vector3(0.6, 1.3, 0.6)).rotation.z = side * 0.35
		_effects[i] = func(lit: bool) -> void:
			open.visible = lit
			bud.visible = not lit


## Chambre froide : un long thermomètre couché ; le rouge avance d'un cran par combat.
func _thermometer(amount: int) -> void:
	var spacing: float = 0.54
	var middle := Vector3(-0.1, 2.5, BACK_Z)
	var length: float = amount * spacing
	var white: Material = Props.plain(Color(0.93, 0.97, 1.0), 0.5)
	Props.box(self, Vector3(length + 0.4, 0.62, 0.08), middle + Vector3(-0.08, 0, -0.02), white)
	Props.box(self, Vector3(length + 0.25, 0.09, 0.05), middle + Vector3(0, -0.12, 0.04), Props.plain(Color(0.25, 0.34, 0.44), 0.2))
	var red: Material = Props.glowing(Color(1.0, 0.24, 0.18), 1.0)
	var start: float = middle.x - length / 2.0 - 0.1
	Props.ball(self, 0.15, Vector3(start, middle.y - 0.12, BACK_Z + 0.06), red, Vector3(1, 1, 0.6))
	var column := Node3D.new()
	column.position = Vector3(start, middle.y - 0.12, BACK_Z + 0.07)
	add_child(column)
	var fluid: MeshInstance3D = Props.box(column, Vector3(1.0, 0.06, 0.05), Vector3(0.5, 0, 0), red)
	fluid.set_meta(&"no_ink", true)
	for i: int in amount:
		var at := middle + Vector3(_x(i, amount, spacing), 0.1, 0.06)
		Props.ring(self, 0.13, 0.17, at, Props.plain(Color(0.4, 0.5, 0.6), 0.3, 0.4)).rotation.x = PI / 2.0
		Props.ball(self, 0.135, at, _bulb([Color(0.4, 0.8, 1.0), Color(0.55, 0.9, 0.85), Color(1.0, 0.85, 0.45), Color(1.0, 0.62, 0.3), Color(1.0, 0.4, 0.28)][i % 5]), Vector3(1, 1, 0.45))
		Props.box(self, Vector3(0.02, 0.1, 0.02), middle + Vector3(_x(i, amount, spacing), -0.23, 0.04), Props.plain(Color(0.2, 0.3, 0.45)))
		_effects[i] = func(_on: bool) -> void:
			var reached: int = _lit.count(true)
			column.scale.x = 0.12 + (0.0 if reached == 0 else 0.1 + spacing * (reached - 0.5))
	for i: int in 9:  # du givre sur le bord
		Props.tube(self, 0.045, 0.0, 0.16 + 0.07 * (i % 3), middle + Vector3(-length / 2.0 + length * i / 8.0, -0.38 - 0.03 * (i % 3), 0.0), Props.plain(Color(0.75, 0.91, 1.0), 0.1), 6)


## Grenier : une longue maison de poupées sur une étagère. Quelqu'un vit derrière chaque
## fenêtre allumée.
func _doll_house(amount: int) -> void:
	var spacing: float = 0.74
	var length: float = amount * spacing + 0.2
	var base: float = 2.42
	var wall: Material = Props.wood(Color(0.72, 0.46, 0.5), 0.12)
	var trim: Material = Props.plain(Color(0.95, 0.88, 0.74))
	Props.box(self, Vector3(length + 0.7, 0.07, 0.5), Vector3(0, base - 0.04, BACK_Z), Props.wood(Color(0.4, 0.26, 0.17), 0.3))
	Props.box(self, Vector3(length, 0.62, 0.3), Vector3(0, base + 0.31, BACK_Z), wall)
	var roof := PrismMesh.new()
	roof.size = Vector3(length + 0.3, 0.42, 0.44)
	Props.add(self, roof, Vector3(0, base + 0.83, BACK_Z), Props.wood(Color(0.34, 0.3, 0.46), 0.1))
	Props.box(self, Vector3(0.14, 0.34, 0.14), Vector3(length * 0.27, base + 0.95, BACK_Z), Props.plain(Color(0.6, 0.32, 0.26)))
	for i: int in amount:
		var at := Vector3(_x(i, amount, spacing), base + 0.33, BACK_Z + 0.155)
		Props.box(self, Vector3(0.46, 0.5, 0.02), at, trim)
		Props.box(self, Vector3(0.38, 0.42, 0.02), at + Vector3(0, 0, 0.012), _bulb(Color(1.0, 0.78, 0.4)))
		var someone := Node3D.new()  # une ombre derrière la vitre
		someone.position = at + Vector3(0.05 * sin(i * 2.4), -0.21, 0.026)
		add_child(someone)
		var dark: Material = Props.plain(Color(0.16, 0.08, 0.1))
		Props.ball(someone, 0.08, Vector3(0, 0.23 + 0.02 * (i % 2), 0), dark, Vector3(1, 1, 0.1))
		Props.ball(someone, 0.1, Vector3(0, 0.1, 0), dark, Vector3(1.0, 0.95, 0.08))
		if i % 2 == 1:
			for side: float in [-1.0, 1.0]:  # celui-ci a des oreilles
				Props.ball(someone, 0.035, Vector3(side * 0.055, 0.34, 0), dark, Vector3(0.7, 1.4, 0.1))
		Props.box(self, Vector3(0.022, 0.42, 0.02), at + Vector3(0, 0, 0.04), trim)
		Props.box(self, Vector3(0.38, 0.022, 0.02), at + Vector3(0, 0.03, 0.04), trim)
		_effects[i] = func(lit: bool) -> void: someone.visible = lit


## Salle des souvenirs : une longue pellicule tendue devant le rideau. Chaque combat gagné
## développe une image.
func _film_strip(amount: int) -> void:
	var spacing: float = 0.7
	var length: float = amount * spacing + 0.16
	var middle := Vector3(-0.35, 2.92, BACK_Z + 0.12)
	var film: Material = Props.plain(Color(0.12, 0.08, 0.09), 0.35)
	Props.box(self, Vector3(length, 0.66, 0.05), middle, film)
	for side: float in [-1.0, 1.0]:
		var reel: Node3D = MemoryRoom.reel(self, middle + Vector3(side * (length / 2.0 + 0.2), 0, 0.02), 0.4)
		reel.rotation.z = side * 0.5
		for i: int in amount * 4:  # les perforations
			Props.box(self, Vector3(0.075, 0.06, 0.02), middle + Vector3(-length / 2.0 + (i + 0.5) * length / (amount * 4.0), side * 0.275, 0.024), Props.plain(Color(0.92, 0.84, 0.68))).set_meta(&"no_ink", true)
	for i: int in amount:
		var look: StandardMaterial3D = _bulb(Color(0.95, 0.9, 0.8))
		var path: String = "res://art/memories/memory_%d.svg" % (i + 1)
		if ResourceLoader.exists(path):
			look.albedo_texture = load(path)
			look.emission_texture = look.albedo_texture
			look.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.62, 0.41)
		Props.add(self, sheet, middle + Vector3(_x(i, amount, spacing), 0, 0.03), look).set_meta(&"no_ink", true)


## Vide blanc : une porte par combat, debout toute seule. Gagner l'ouvre, et une lumière chaude
## en sort.
func _doors(amount: int) -> void:
	var white: Material = Props.plain(Color(0.9, 0.91, 0.94), 0.6)
	for i: int in amount:
		var frame := Node3D.new()
		frame.position = Vector3(_x(i, amount, 4.4), Room.FLOOR_Y, BACK_Z - 0.4)
		frame.rotation.y = -signf(frame.position.x) * 0.25
		add_child(frame)
		for x: float in [-0.72, 0.72]:
			Props.box(frame, Vector3(0.14, 2.95, 0.2), Vector3(x, 1.47, 0), white)
		Props.box(frame, Vector3(1.58, 0.14, 0.2), Vector3(0, 2.98, 0), white)
		Props.box(frame, Vector3(1.3, 2.86, 0.02), Vector3(0, 1.45, -0.06), _bulb(Color(1.0, 0.8, 0.5))).set_meta(&"no_ink", true)
		var door := Node3D.new()
		door.position = Vector3(-0.65, 0, 0.04)
		frame.add_child(door)
		Props.box(door, Vector3(1.3, 2.86, 0.07), Vector3(0.65, 1.45, 0), white)
		for y: float in [0.85, 2.05]:
			Props.box(door, Vector3(0.86, 0.9, 0.03), Vector3(0.65, y, 0.035), Props.plain(Color(0.84, 0.86, 0.9), 0.6))
		Props.ball(door, 0.05, Vector3(1.15, 1.4, 0.07), Props.plain(Color(0.8, 0.6, 0.25), 0.3, 0.6))
		_effects[i] = func(lit: bool) -> void: door.rotation.y = -1.85 if lit else 0.0
