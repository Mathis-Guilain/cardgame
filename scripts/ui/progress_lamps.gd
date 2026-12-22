class_name ProgressLamps
extends Node3D
## L'avancée dans la zone : une lumière par combat, incrustée dans la table et assortie au
## décor. Stand : ampoules de fête foraine ; garage : voyants vissés sur une plaque ;
## serre : champignons qui poussent sur une racine et s'allument ; chambre froide : glaçons
## pris dans le givre. Affichage seulement.

const SPACING: float = 0.45

var _place: StringName = &""
var _looks: Array[StandardMaterial3D] = []
var _colors: Array[Color] = []
var _lit: Array[bool] = []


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
	var length: float = (amount - 1) * SPACING + 0.36
	match place:
		&"stand": _fair(amount, length)
		&"greenhouse": _mushrooms(amount)
		&"cold_room": _ice_cubes(amount, length)
		_: _pilot_lights(amount, length)
	_lit.resize(amount)
	for i: int in amount:
		set_lit(i, false)


func set_lit(index: int, lit: bool) -> void:
	if index < 0 or index >= count():
		return
	_lit[index] = lit
	var look: StandardMaterial3D = _looks[index]
	look.albedo_color = _colors[index] if lit else _colors[index].darkened(0.5 if _place == &"cold_room" else 0.72)
	look.emission = _colors[index] if lit else Color.BLACK
	look.emission_energy_multiplier = 1.7 if lit else 0.0


func _x(index: int, amount: int) -> float:
	return (index - (amount - 1) / 2.0) * SPACING


func _bulb(color: Color) -> StandardMaterial3D:
	var look: StandardMaterial3D = Props.plain(color, 0.15)
	look.emission_enabled = true
	_looks.append(look)
	_colors.append(color)
	return look


## Une plaque de bois verni sertie de laiton, avec des ampoules de couleur.
func _fair(amount: int, length: float) -> void:
	var brass: Material = Props.plain(Color(0.84, 0.62, 0.27), 0.35, 0.5)
	Props.box(self, Vector3(length, 0.012, 0.24), Vector3(0, 0.003, 0), Props.plain(Color(0.4, 0.1, 0.1), 0.35))
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(length, 0.02, 0.016), Vector3(0, 0.004, side * 0.12), brass)
		Props.tube(self, 0.12, 0.12, 0.014, Vector3(side * length / 2.0, 0.004, 0), brass, 24)
		Props.tube(self, 0.1, 0.1, 0.016, Vector3(side * length / 2.0, 0.004, 0), Props.plain(Color(0.4, 0.1, 0.1), 0.35), 24)
		Props.ball(self, 0.04, Vector3(side * length / 2.0, 0.01, 0), brass, Vector3(1, 0.4, 1))
	var colors: Array[Color] = [Color(1.0, 0.74, 0.3), Color(1.0, 0.42, 0.36), Color(0.45, 0.82, 1.0), Color(0.6, 0.95, 0.5), Color(0.95, 0.55, 0.9)]
	for i: int in amount:
		var at := Vector3(_x(i, amount), 0.012, 0)
		Props.ring(self, 0.066, 0.094, at, brass)
		Props.ball(self, 0.07, at, _bulb(colors[i % colors.size()]), Vector3(1, 0.75, 1))
		if i < amount - 1:
			for k: int in 3:
				Props.ball(self, 0.011, at + Vector3(SPACING * (0.35 + 0.15 * k), 0, 0), brass)


## Une plaque de tôle vissée dans le bois, un fil qui court, et des voyants.
func _pilot_lights(amount: int, length: float) -> void:
	var steel: Material = Props.plain(Color(0.42, 0.45, 0.48), 0.4, 0.6)
	var black: Material = Props.plain(Color(0.07, 0.07, 0.08), 0.5)
	Props.box(self, Vector3(length + 0.2, 0.014, 0.22), Vector3(0, 0.003, 0), steel)
	for side: float in [-1.0, 1.0]:
		for i: int in 3:  # bandes jaunes et noires aux deux bouts
			var stripe: MeshInstance3D = Props.box(self, Vector3(0.028, 0.016, 0.2), Vector3(side * (length / 2.0 + 0.02) + 0.05 * (i - 1), 0.003, 0), Props.plain(Color(0.92, 0.7, 0.16), 0.5))
			stripe.rotation.y = 0.35
		for z: float in [-0.085, 0.085]:
			Props.tube(self, 0.013, 0.013, 0.02, Vector3(side * (length / 2.0 - 0.06), 0.004, z), Props.plain(Color(0.72, 0.74, 0.76), 0.3, 0.7), 8)
	for i: int in amount:
		var at := Vector3(_x(i, amount), 0.012, 0)
		Props.tube(self, 0.085, 0.09, 0.02, at, black, 6)
		Props.ball(self, 0.055, at + Vector3(0, 0.008, 0), _bulb(Color(1.0, 0.6, 0.16)), Vector3(1, 0.7, 1))
		if i < amount - 1:
			Props.rod(self, at + Vector3(0.09, 0, 0.02), at + Vector3(SPACING - 0.09, 0, -0.02), 0.008, Props.plain(Color(0.7, 0.16, 0.12), 0.5))


## Une racine a traversé le bois ; ses champignons s'allument un par un.
func _mushrooms(amount: int) -> void:
	var bark: Material = Props.plain(Color(0.36, 0.25, 0.16))
	var moss: Material = Props.speckle(Color(0.3, 0.46, 0.2), Color(0.22, 0.36, 0.16), 8.0, 60.0)
	var from := Vector3(_x(0, amount) - 0.3, 0, 0.06)
	for i: int in amount + 1:
		var to := Vector3(_x(i, amount) + (0.0 if i < amount else -0.12), 0.012, 0.05 * sin(i * 2.4))
		Props.rod(self, from, to, 0.024 - 0.002 * absi(i - amount / 2), bark)
		if i % 2 == 0:
			Props.rod(self, to, to + Vector3(0.12, -0.012, 0.13 * (1 if i % 4 == 0 else -1)), 0.012, bark)
		from = to
		if i == amount:
			break
		Props.ball(self, 0.1, to, moss, Vector3(1.0, 0.22, 0.8))
		Props.tube(self, 0.022, 0.032, 0.09, to + Vector3(0, 0.045, 0), Props.plain(Color(0.93, 0.88, 0.75)), 10)
		var cap: Material = _bulb([Color(0.45, 1.0, 0.75), Color(1.0, 0.6, 0.85)][i % 2])
		Props.ball(self, 0.078, to + Vector3(0, 0.09, 0), cap, Vector3(1, 0.68, 1))
		for k: int in 3:
			Props.ball(self, 0.014, to + Vector3(0.045 * cos(k * 2.1), 0.128, 0.045 * sin(k * 2.1)), Props.plain(Color(0.98, 0.96, 0.88)), Vector3(1, 0.5, 1))


## Une traînée de givre sur la table, et des glaçons qui s'allument.
func _ice_cubes(amount: int, length: float) -> void:
	var frost: Material = Props.plain(Color(0.88, 0.95, 1.0), 0.5)
	Props.ball(self, 0.12, Vector3.ZERO, frost, Vector3(length * 4.4, 0.06, 0.95)).set_meta(&"no_ink", true)
	for i: int in 9:
		Props.ball(self, 0.06, Vector3(lerpf(-0.5, 0.5, i / 8.0) * length, 0.003, 0.09 * sin(i * 2.3)), frost, Vector3(1.8, 0.2, 1.0))
	for i: int in amount:
		var cube := Node3D.new()
		cube.position = Vector3(_x(i, amount), 0.052, 0)
		cube.rotation = Vector3(0.12 * sin(i * 2.0), 0.5 + i, 0.14 * cos(i * 3.0))
		add_child(cube)
		Props.box(cube, Vector3(0.115, 0.095, 0.115), Vector3.ZERO, _bulb([Color(0.45, 0.85, 1.0), Color(0.72, 0.78, 1.0)][i % 2]))
		Props.ball(cube, 0.045, Vector3(0.01, 0.048, 0), frost, Vector3(1.2, 0.3, 1.0))
