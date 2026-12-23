class_name RoomLife
extends Node3D
## La vie autour de la table : ce qui bouge tout le temps (feuilles, papillons, canard…) et
## ce qui passe de temps en temps (un chat, une souris, des oiseaux…). Affichage seulement.
##
## Chaque habitant est un petit nœud et une fonction appelée à chaque image avec le temps
## écoulé. Ceux qui passent (`_visit`) attendent un moment au hasard entre deux passages.

const FLOOR_Y: float = Room.FLOOR_Y
const INK: float = 0.011

## 1 = plein jour, 0 = nuit : les papillons dorment, les yeux s'allument.
var day: float = 1.0

var _time: float = 0.0
var _dice := RandomNumberGenerator.new()
## À appeler à chaque image : func(temps: float) -> void.
var _always: Array[Callable] = []
## Les passages : { move: Callable(avancée de 0 à 1), time: durée, wait: attente, left, node }.
var _visits: Array[Dictionary] = []


func _init(place: StringName) -> void:
	match place:
		&"stand": _stand()
		&"greenhouse": _greenhouse()
		&"cold_room": _cold_room()
		&"attic": _attic()
		&"memories": _memories()
		&"void": _void()
		_: _garage()


func _process(delta: float) -> void:
	_time += delta
	for move: Callable in _always:
		move.call(_time)
	for visit: Dictionary in _visits:
		_advance_visit(visit, delta)


## Fait passer tout de suite tous les visiteurs (captures d'écran, tests).
func call_everyone() -> void:
	for visit: Dictionary in _visits:
		visit["left"] = 0.0


func visitor_count() -> int:
	return _visits.size()


## `node` apparaît pendant `time` secondes, puis attend de `wait` à 2 × `wait` secondes.
func _visit(node: Node3D, time: float, wait: float, move: Callable) -> void:
	node.visible = false
	_visits.append({ "node": node, "time": time, "wait": wait, "move": move, "at": -1.0, "left": _dice.randf_range(0.3, 1.0) * wait })


func _advance_visit(visit: Dictionary, delta: float) -> void:
	var node: Node3D = visit["node"]
	if visit["at"] < 0.0:
		visit["left"] -= delta
		if visit["left"] > 0.0:
			return
		visit["at"] = 0.0
		node.visible = true
	visit["at"] += delta / float(visit["time"])
	if visit["at"] >= 1.0:
		visit["at"] = -1.0
		visit["left"] = _dice.randf_range(1.0, 2.0) * float(visit["wait"])
		node.visible = false
		return
	(visit["move"] as Callable).call(float(visit["at"]))


func _node(at: Vector3, parent: Node3D = self) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


# --- Zone 1 : le jardin ----------------------------------------------------------

func _stand() -> void:
	_falling(Color(0.95, 0.62, 0.22), Color(0.6, 0.75, 0.25), 22, Vector3(6.5, 0.4, 2.6), Vector3(0, 3.4, -3.2), 0.05)
	for i: int in 4:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_butterfly(Vector3(side * (4.9 + 0.35 * i), FLOOR_Y + 1.0 + 0.2 * i, -2.0 - 0.5 * i), [Color(0.95, 0.55, 0.3), Color(0.55, 0.7, 1.0), Color(1.0, 0.85, 0.4), Color(0.95, 0.6, 0.8)][i], true)
	_paddling_pool(Vector3(5.45, FLOOR_Y, -1.5))
	_picnic(Vector3(-5.5, FLOOR_Y, -1.35))
	_pinwheel(Vector3(4.75, FLOOR_Y, -3.0))
	# Le chat du voisin traverse le jardin, derrière l'adversaire.
	var cat: Node3D = _animal(Color(0.92, 0.55, 0.24), 0.5, true)
	# Il sort d'une haie et rentre dans l'autre (voir Room._side_hedges).
	_visit(cat, 15.0, 12.0, _walk_across.bind(cat, Vector3(-9.6, FLOOR_Y + 0.02, -4.2), Vector3(9.6, FLOOR_Y + 0.02, -4.1), 4.5))
	var flock: Node3D = _node(Vector3.ZERO)
	for i: int in 3:
		_bird(flock, Vector3(-0.7 * absi(i - 1), 0.25 * i, -0.6 * i))
	_visit(flock, 14.0, 10.0, func(at: float) -> void:
		flock.position = Vector3(lerpf(-21.0, 21.0, at), 5.2 + 0.5 * sin(at * 7.0), -11.0)
		flock.visible = day > 0.4)


## Une piscine gonflable, et un canard qui y tourne en rond.
func _paddling_pool(at: Vector3) -> void:
	var pool: Node3D = _node(at)
	for i: int in 3:
		Props.ring(pool, 0.6, 0.84, Vector3(0, 0.1 + 0.15 * i, 0), Props.plain([Color(0.3, 0.62, 0.9), Color(0.98, 0.95, 0.88), Color(0.95, 0.45, 0.42)][i], 0.4))
	Props.tube(pool, 0.68, 0.68, 0.02, Vector3(0, 0.36, 0), Props.plain(Color(0.35, 0.75, 0.9), 0.08, 0.1), 28)
	var duck: Node3D = _node(Vector3(0, 0.4, 0), pool)
	var yellow: Material = Props.plain(Color(1.0, 0.82, 0.2), 0.4)
	Props.ball(duck, 0.15, Vector3.ZERO, yellow, Vector3(1.25, 0.8, 1.0))
	Props.ball(duck, 0.1, Vector3(0.12, 0.16, 0), yellow)
	Props.tube(duck, 0.0, 0.045, 0.09, Vector3(0.24, 0.15, 0), Props.plain(Color(0.95, 0.45, 0.15))).rotation.z = -PI / 2.0
	Props.tube(duck, 0.0, 0.06, 0.12, Vector3(-0.2, 0.07, 0), yellow).rotation.z = 0.8
	for z: float in [-0.055, 0.055]:
		Props.ball(duck, 0.016, Vector3(0.19, 0.19, z), Props.plain(Color.BLACK, 0.2))
	_always.append(func(time: float) -> void:
		var turn: float = time * 0.35
		duck.position = Vector3(cos(turn) * 0.36, 0.42 + 0.015 * sin(time * 2.1), -sin(turn) * 0.36)
		duck.rotation = Vector3(0.09 * sin(time * 1.7), turn + PI / 2.0, 0.07 * sin(time * 2.3)))


## Une nappe à carreaux, un panier, et des fourmis qui emportent un bonbon.
func _picnic(at: Vector3) -> void:
	var place: Node3D = _node(at)
	place.rotation.y = 0.3
	Props.box(place, Vector3(1.7, 0.012, 1.5), Vector3(0, 0.03, 0), Props.plain(Color(0.97, 0.93, 0.86)))
	for i: int in 5:
		Props.box(place, Vector3(0.16, 0.012, 1.5), Vector3(-0.68 + 0.34 * i, 0.032, 0), Props.plain(Color(0.88, 0.34, 0.32)))
		if i < 4:
			Props.box(place, Vector3(1.7, 0.012, 0.16), Vector3(0, 0.034, -0.52 + 0.34 * i), Props.plain(Color(0.78, 0.24, 0.24)))
	var things: Node3D = _node(Vector3.ZERO, place)
	var wicker: Material = Props.wood(Color(0.74, 0.52, 0.28), 0.07)
	Props.box(things, Vector3(0.62, 0.32, 0.42), Vector3(-0.32, 0.2, -0.25), wicker)
	Props.ring(things, 0.25, 0.29, Vector3(-0.32, 0.36, -0.25), wicker).rotation.x = PI / 2.0
	Props.tube(things, 0.1, 0.13, 0.36, Vector3(0.36, 0.22, -0.3), Props.plain(Color(1.0, 0.9, 0.4), 0.15))
	Props.tube(things, 0.06, 0.05, 0.14, Vector3(0.56, 0.11, 0.05), Props.plain(Color(0.98, 0.95, 0.88), 0.3))
	Props.tube(things, 0.2, 0.16, 0.03, Vector3(0.05, 0.06, 0.3), Props.plain(Color(0.6, 0.8, 0.86), 0.3))
	Props.tube(things, 0.12, 0.16, 0.12, Vector3(0.05, 0.13, 0.3), Props.plain(Color(0.82, 0.55, 0.3)))
	Props.ball(things, 0.05, Vector3(0.05, 0.22, 0.3), Props.plain(Color(0.9, 0.2, 0.25), 0.3))
	var ants: Node3D = _node(Vector3.ZERO, place)
	var black: Material = Props.plain(Color(0.08, 0.05, 0.05))
	for i: int in 6:
		Props.ball(ants, 0.026, Vector3(0.12 * i, 0.03, 0.02 * (i % 2)), black, Vector3(1.6, 0.8, 0.8))
	Props.ball(ants, 0.05, Vector3(0.66, 0.08, 0), Props.plain(Color(1.0, 0.45, 0.65), 0.3))
	_always.append(func(time: float) -> void:
		var way: float = fmod(time * 0.05, 1.0)
		ants.position = Vector3(lerpf(-1.5, 1.0, way), 0.03 + 0.006 * absf(sin(time * 9.0)), 0.62))


func _pinwheel(at: Vector3) -> void:
	var stick: Node3D = _node(at)
	Props.rod(stick, Vector3.ZERO, Vector3(0, 1.35, 0), 0.025, Props.plain(Color(0.95, 0.92, 0.85)))
	var wheel: Node3D = _node(Vector3(0, 1.35, 0.06), stick)
	for i: int in 6:
		var arm: Node3D = _node(Vector3.ZERO, wheel)
		arm.rotation.z = TAU * i / 6.0
		var sail: MeshInstance3D = Props.ball(arm, 0.17, Vector3(0.05, 0.19, 0), Props.plain([Color(0.95, 0.4, 0.4), Color(1.0, 0.85, 0.35), Color(0.4, 0.7, 0.95)][i % 3], 0.5), Vector3(0.5, 1.0, 0.12))
		sail.rotation.z = -0.35
	Props.ball(wheel, 0.05, Vector3(0, 0, 0.03), Props.plain(Color(0.95, 0.92, 0.85)))
	_always.append(func(time: float) -> void:
		wheel.rotation.z = -time * 1.6 - 1.2 * sin(time * 0.6))


# --- Zone 2 : le garage ------------------------------------------------------------

func _garage() -> void:
	_drip(Vector3(-5.35, 3.4, -1.7))
	_tool_cart(Vector3(5.5, FLOOR_Y, -1.35))
	_toy_robot(Vector3(-5.0, FLOOR_Y, -3.0))
	for i: int in 2:
		_butterfly(Vector3(0.5 + 1.6 * i, 2.2, -4.2), Color(0.62, 0.56, 0.48), false, 0.7)
	# Une souris file au pied du mur, s'arrête, repart.
	var mouse: Node3D = _animal(Color(0.5, 0.48, 0.5), 0.2, false)
	_visit(mouse, 5.5, 11.0, func(at: float) -> void:
		var way: float = at + 0.055 * sin(at * TAU * 2.0)
		_walk_across(way, mouse, Vector3(8.2, FLOOR_Y + 0.02, -3.5), Vector3(-8.2, FLOOR_Y + 0.02, -3.7), 22.0))
	# Deux yeux s'allument sous l'étagère. Ils clignent. Puis plus rien.
	var eyes: Node3D = _node(Vector3(-5.6, FLOOR_Y + 0.42, -4.0))
	for x: float in [-0.1, 0.1]:
		Props.ball(eyes, 0.055, Vector3(x, 0, 0), Props.glowing(Color(1.0, 0.88, 0.45), 1.6), Vector3(1.0, 1.25, 0.4))
		Props.ball(eyes, 0.022, Vector3(x, 0, 0.022), Props.plain(Color.BLACK, 0.3), Vector3(0.7, 1.3, 0.5))
	_visit(eyes, 6.0, 9.0, func(at: float) -> void:
		var closed: bool = at < 0.03 or at > 0.97 or absf(at - 0.4) < 0.02 or absf(at - 0.48) < 0.02
		eyes.scale = Vector3(1, 0.08 if closed else 1.0, 1)
		eyes.position.x = -5.6 + (0.04 if at > 0.6 else 0.0))


## Une goutte tombe du plafond dans un seau.
func _drip(from: Vector3) -> void:
	var ground := Vector3(from.x, FLOOR_Y, from.z)
	var bucket: Node3D = _node(ground)
	Props.tube(bucket, 0.34, 0.25, 0.5, Vector3(0, 0.25, 0), Props.plain(Color(0.5, 0.56, 0.6), 0.35, 0.6))
	Props.ring(bucket, 0.32, 0.37, Vector3(0, 0.5, 0), Props.plain(Color(0.62, 0.68, 0.72), 0.3, 0.6))
	Props.tube(bucket, 0.31, 0.31, 0.01, Vector3(0, 0.47, 0), Props.plain(Color(0.16, 0.26, 0.34), 0.05, 0.3))
	var drop: MeshInstance3D = Props.ball(self, 0.035, from, Props.glowing(Color(0.55, 0.8, 1.0), 0.6), Vector3(0.8, 1.5, 0.8))
	var ripple_look: StandardMaterial3D = Props.glowing(Color(0.6, 0.8, 0.95), 0.6)
	ripple_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ripple: MeshInstance3D = Props.ring(bucket, 0.88, 1.0, Vector3(0, 0.485, 0), ripple_look)
	_always.append(func(time: float) -> void:
		var at: float = fmod(time, 2.4)
		var fall: float = clampf((at - 0.8) / 0.9, 0.0, 1.0)
		drop.visible = at < 1.7
		drop.position.y = from.y - (from.y - FLOOR_Y - 0.48) * fall * fall
		drop.scale = Vector3(0.8, 1.5, 0.8) * minf(at / 0.8, 1.0)
		var spread: float = clampf((at - 1.7) / 0.6, 0.0, 1.0)
		ripple.visible = at > 1.7
		ripple.scale = Vector3(1, 0.2, 1) * (0.05 + 0.24 * spread)
		ripple_look.albedo_color.a = 1.0 - spread)


## Une servante d'atelier rouge, et un ventilateur qui balaie la pièce.
func _tool_cart(at: Vector3) -> void:
	var cart: Node3D = _node(at)
	cart.rotation.y = -0.5
	var red: Material = Props.plain(Color(0.72, 0.17, 0.14), 0.35, 0.3)
	var steel: Material = Props.plain(Color(0.66, 0.69, 0.72), 0.3, 0.7)
	Props.box(cart, Vector3(1.0, 1.1, 0.65), Vector3(0, 0.7, 0), red)
	for i: int in 4:
		Props.box(cart, Vector3(0.9, 0.2, 0.03), Vector3(0, 0.3 + 0.26 * i, 0.33 + (0.12 if i == 2 else 0.0)), Props.plain(Color(0.8, 0.22, 0.17), 0.35, 0.3))
		Props.box(cart, Vector3(0.5, 0.03, 0.04), Vector3(0, 0.34 + 0.26 * i, 0.36 + (0.12 if i == 2 else 0.0)), steel)
	for x: float in [-0.4, 0.4]:
		Props.tube(cart, 0.09, 0.09, 0.07, Vector3(x, 0.08, 0.25), Props.plain(Color(0.1, 0.1, 0.11))).rotation.x = PI / 2.0
	Props.tube(cart, 0.2, 0.23, 0.05, Vector3(0, 1.28, 0), steel)
	Props.rod(cart, Vector3(0, 1.28, 0), Vector3(0, 1.7, 0), 0.03, steel)
	var head: Node3D = _node(Vector3(0, 1.8, 0.05), cart)
	for size: float in [0.34, 0.22]:
		Props.ring(head, size - 0.012, size + 0.012, Vector3(0, 0, 0.09), steel).rotation.x = PI / 2.0
	for i: int in 6:
		var way := Vector3(cos(i * PI / 6.0), sin(i * PI / 6.0), 0) * 0.34
		Props.rod(head, Vector3(0, 0, 0.09) - way, Vector3(0, 0, 0.09) + way, 0.006, steel)
	var blades: Node3D = _node(Vector3.ZERO, head)
	for i: int in 4:
		var blade: MeshInstance3D = Props.ball(blades, 0.14, Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * 0.16, Props.plain(Color(0.35, 0.6, 0.68), 0.4), Vector3(1.0, 0.75, 0.12))
		blade.rotation = Vector3(0.5, 0, i * PI / 2.0)
	Props.ball(head, 0.07, Vector3(0, 0, 0.02), steel)
	_always.append(func(time: float) -> void:
		blades.rotation.z = time * 9.0
		head.rotation.y = 0.6 * sin(time * 0.5))


## Un vieux robot à remonter, qui marche contre le mur sans se décourager.
func _toy_robot(at: Vector3) -> void:
	var robot: Node3D = _node(at)
	robot.rotation.y = 0.7
	var tin: Material = Props.plain(Color(0.42, 0.62, 0.64), 0.35, 0.4)
	var red: Material = Props.plain(Color(0.8, 0.3, 0.22), 0.4)
	var legs: Array[Node3D] = []
	for x: float in [-0.1, 0.1]:
		var leg: Node3D = _node(Vector3(x, 0.24, 0), robot)
		Props.box(leg, Vector3(0.12, 0.24, 0.14), Vector3(0, -0.12, 0), red)
		legs.append(leg)
	Props.box(robot, Vector3(0.4, 0.38, 0.26), Vector3(0, 0.43, 0), tin)
	Props.box(robot, Vector3(0.28, 0.24, 0.24), Vector3(0, 0.76, 0), tin)
	Props.rod(robot, Vector3(0, 0.88, 0), Vector3(0, 1.0, 0), 0.012, red)
	Props.ball(robot, 0.03, Vector3(0, 1.0, 0), red)
	var lights: StandardMaterial3D = Props.glowing(Color(1.0, 0.8, 0.3), 1.5)
	for x: float in [-0.07, 0.07]:
		Props.ball(robot, 0.035, Vector3(x, 0.79, 0.12), lights)
	Props.box(robot, Vector3(0.16, 0.03, 0.02), Vector3(0, 0.69, 0.125), Props.plain(Color(0.1, 0.1, 0.1)))
	var key: Node3D = _node(Vector3(0, 0.46, -0.16), robot)
	for x: float in [-0.06, 0.06]:
		Props.ring(key, 0.03, 0.055, Vector3(x, 0, 0), Props.plain(Color(0.85, 0.65, 0.25), 0.3, 0.6)).rotation.x = PI / 2.0
	_always.append(func(time: float) -> void:
		var step: float = sin(time * 4.0)
		legs[0].rotation.x = 0.45 * step
		legs[1].rotation.x = -0.45 * step
		robot.rotation.z = 0.06 * step
		key.rotation.z = time * 2.0
		lights.emission_energy_multiplier = 1.5 if fmod(time, 3.1) > 0.15 else 0.1)


# --- Zone 3 : la serre -------------------------------------------------------------

func _greenhouse() -> void:
	_floating(Color(0.85, 1.0, 0.45), 34)
	_pond(Vector3(-5.35, FLOOR_Y, -1.5))
	_snapper(Vector3(5.3, FLOOR_Y, -1.55))
	_falling(Color(0.35, 0.6, 0.3), Color(0.55, 0.7, 0.3), 8, Vector3(6.0, 0.3, 2.0), Vector3(0, 3.5, -3.4), 0.055)
	for i: int in 3:
		_butterfly(Vector3(-4.2 + 4.2 * i, 0.9 + 0.3 * i, -3.9), [Color(0.4, 0.75, 1.0), Color(0.8, 0.5, 1.0), Color(0.5, 1.0, 0.8)][i], false, 1.0, 0.7)
	_snail()
	_watching_eyes()
	# Un perroquet traverse la jungle. Il sort des feuilles d'un côté et y rentre de l'autre.
	var parrot: Node3D = _node(Vector3.ZERO)
	var red: Material = Props.plain(Color(0.82, 0.2, 0.16))
	Props.ball(parrot, 0.13, Vector3.ZERO, red, Vector3(1.7, 0.9, 0.9))
	Props.ball(parrot, 0.1, Vector3(0.23, 0.07, 0), red)
	Props.ball(parrot, 0.045, Vector3(0.33, 0.05, 0), Props.plain(Color(0.92, 0.8, 0.5)), Vector3(1.1, 0.9, 0.7))
	Props.ball(parrot, 0.02, Vector3(0.27, 0.11, 0.085), Props.plain(Color.BLACK, 0.2))
	Props.box(parrot, Vector3(0.42, 0.02, 0.09), Vector3(-0.38, -0.03, 0), Props.plain(Color(0.2, 0.4, 0.75)))
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = _node(Vector3(0, 0.05, side * 0.06), parrot)
		Props.box(wing, Vector3(0.22, 0.02, 0.34), Vector3(0, 0, side * 0.17), Props.plain(Color(0.95, 0.7, 0.2)))
		Props.box(wing, Vector3(0.18, 0.02, 0.2), Vector3(-0.04, 0, side * 0.4), Props.plain(Color(0.2, 0.4, 0.75)))
		wings.append(wing)
	_visit(parrot, 6.5, 13.0, func(at: float) -> void:
		parrot.position = Vector3(lerpf(-12.5, 12.5, at), 2.1 + 0.5 * sin(at * 7.0), Room.WALL_Z - 0.75)
		for i: int in 2:
			wings[i].rotation.x = (1.0 if i == 0 else -1.0) * 0.75 * sin(_time * 15.0))


## Des yeux dans les feuilles, qui s'ouvrent de temps en temps, et suivent la partie.
func _watching_eyes() -> void:
	var spots: Array[Vector3] = [Vector3(-5.2, 0.55, 0), Vector3(-1.9, 1.35, 0), Vector3(2.1, 0.7, 0), Vector3(5.9, 1.0, 0)]
	for i: int in spots.size():
		var pair: Node3D = _node(spots[i] + Vector3(0, 0, Room.WALL_Z - 0.55))
		for x: float in [-0.09, 0.09]:
			Props.ball(pair, 0.055, Vector3(x, 0, 0), Props.glowing(Color(0.95, 0.85, 0.35), 0.7), Vector3(1.0, 1.0, 0.4))
			Props.ball(pair, 0.026, Vector3(x, 0, 0.02), Props.plain(Color.BLACK, 0.2), Vector3(0.6, 1.4, 0.4))
		_always.append(func(time: float) -> void:
			var at: float = fmod(time + i * 5.3, 17.0)
			var open: float = clampf(minf(at, 6.0 - at) * 4.0, 0.0, 1.0)
			if at > 2.6 and at < 2.75:
				open = 0.1  # un clin d'œil
			pair.visible = open > 0.02
			pair.scale.y = maxf(open, 0.02))


## Une bassine d'eau, un nénuphar, et une grenouille qui saute de temps en temps.
func _pond(at: Vector3) -> void:
	var pond: Node3D = _node(at)
	Props.tube(pond, 0.82, 0.72, 0.42, Vector3(0, 0.21, 0), Props.wood(Color(0.4, 0.29, 0.2), 0.2, false, true), 28)
	for y: float in [0.1, 0.33]:
		Props.ring(pond, 0.77, 0.83, Vector3(0, y, 0), Props.plain(Color(0.45, 0.48, 0.45), 0.4, 0.5))
	Props.tube(pond, 0.77, 0.77, 0.01, Vector3(0, 0.4, 0), Props.plain(Color(0.09, 0.27, 0.24), 0.05, 0.3), 28)
	for spot: Vector3 in [Vector3(-0.3, 0.42, 0.1), Vector3(0.35, 0.42, -0.2), Vector3(0.1, 0.42, 0.42)]:
		Props.tube(pond, 0.2, 0.2, 0.012, spot, Props.plain(Color(0.35, 0.62, 0.3)), 18)
	Props.ball(pond, 0.07, Vector3(0.38, 0.47, -0.2), Props.plain(Color(1.0, 0.7, 0.85)), Vector3(1.3, 0.8, 1.3))
	var frog: Node3D = _node(Vector3(-0.3, 0.43, 0.1), pond)
	var green: Material = Props.plain(Color(0.42, 0.75, 0.3), 0.35)
	Props.ball(frog, 0.14, Vector3(0, 0.09, 0), green, Vector3(1.1, 0.75, 1.0))
	for x: float in [-0.07, 0.07]:
		Props.ball(frog, 0.045, Vector3(x, 0.2, 0.05), green)
		Props.ball(frog, 0.03, Vector3(x, 0.215, 0.075), Props.plain(Color(1.0, 0.95, 0.7), 0.2))
		Props.ball(frog, 0.014, Vector3(x, 0.217, 0.1), Props.plain(Color.BLACK, 0.2))
		Props.ball(frog, 0.06, Vector3(x * 1.9, 0.04, -0.03), green, Vector3(0.8, 0.6, 1.4))
	var throat: MeshInstance3D = Props.ball(frog, 0.07, Vector3(0, 0.08, 0.11), Props.plain(Color(0.9, 0.92, 0.6), 0.4))
	_always.append(func(time: float) -> void:
		var puff: float = maxf(sin(time * 5.0), 0.0) * (1.0 if fmod(time, 5.0) < 2.5 else 0.1)
		throat.scale = Vector3.ONE * (0.9 + 0.7 * puff)
		var beat: float = fmod(time, 14.0)  # deux nénuphars : elle saute de l'un à l'autre
		var there: bool = beat > 7.0
		var hop: float = clampf((fmod(beat, 7.0)) / 0.55, 0.0, 1.0)
		var a := Vector3(-0.3, 0.43, 0.1)
		var b := Vector3(0.1, 0.43, 0.42)
		frog.position = (a.lerp(b, hop) if there else b.lerp(a, hop)) + Vector3(0, 0.45 * sin(PI * hop), 0)
		frog.rotation.y = 0.9 if there else 0.2)


## Une plante carnivore de compagnie : elle se balance, bâille et claque des mâchoires.
func _snapper(at: Vector3) -> void:
	var plant: Node3D = _node(at)
	Props.tube(plant, 0.42, 0.3, 0.55, Vector3(0, 0.28, 0), Props.plain(Color(0.7, 0.36, 0.24)))
	Props.ring(plant, 0.36, 0.46, Vector3(0, 0.55, 0), Props.plain(Color(0.78, 0.42, 0.28)))
	Props.tube(plant, 0.37, 0.37, 0.02, Vector3(0, 0.56, 0), Props.plain(Color(0.2, 0.13, 0.09)))
	var stem: Node3D = _node(Vector3(0, 0.56, 0), plant)
	var green: Material = Props.plain(Color(0.34, 0.6, 0.28))
	Props.rod(stem, Vector3.ZERO, Vector3(-0.12, 0.45, 0.05), 0.05, green)
	Props.rod(stem, Vector3(-0.12, 0.45, 0.05), Vector3(-0.02, 0.95, 0.12), 0.045, green)
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = Props.ball(stem, 0.26, Vector3(side * 0.3, 0.2, 0.1), green, Vector3(1.2, 0.3, 0.6))
		leaf.rotation.z = side * 0.5
	var head: Node3D = _node(Vector3(-0.02, 1.05, 0.12), stem)
	head.rotation = Vector3(0.25, -0.5, 0)
	var jaws: Array[Node3D] = []
	for up: float in [1.0, -1.0]:
		var jaw: Node3D = _node(Vector3(0, 0, -0.12), head)
		Props.ball(jaw, 0.3, Vector3(0, up * 0.07, 0.2), Props.plain(Color(0.8, 0.22, 0.32), 0.4), Vector3(1.05, 0.42, 1.0))
		for i: int in 7:
			var angle: float = lerpf(-1.1, 1.1, i / 6.0)
			var fang: MeshInstance3D = Props.tube(jaw, 0.0, 0.028, 0.12, Vector3(sin(angle) * 0.29, -up * 0.015, 0.2 + cos(angle) * 0.27), Props.plain(Color(0.98, 0.95, 0.85), 0.3), 6)
			if up > 0.0:
				fang.rotation.x = PI
		if up > 0.0:
			for i: int in 5:
				Props.ball(jaw, 0.04, Vector3(-0.16 + 0.08 * i, 0.17 - 0.015 * absi(i - 2), 0.2 + 0.07 * (i % 2)), Props.plain(Color(1.0, 0.85, 0.6)), Vector3(1, 0.5, 1))
		jaws.append(jaw)
	_always.append(func(time: float) -> void:
		stem.rotation = Vector3(0.06 * sin(time * 0.9), 0.25 * sin(time * 0.43), 0.09 * sin(time * 0.7))
		var beat: float = fmod(time, 6.5)
		var open: float = 0.12 + 0.05 * sin(time * 1.3)
		if beat < 1.2:
			open += 0.5 * sin(PI * beat / 2.4)
		elif beat < 1.5:
			open = 0.0 if fmod(beat, 0.2) < 0.1 else 0.2
		jaws[0].rotation.x = -open
		jaws[1].rotation.x = open * 0.7)


## Un escargot fait le tour du bord gauche de la table. Il n'est pas pressé.
func _snail() -> void:
	var snail: Node3D = _node(Vector3.ZERO)
	var skin: Material = Props.plain(Color(0.86, 0.74, 0.5), 0.4)
	Props.ball(snail, 0.07, Vector3(0, 0.03, 0), skin, Vector3(0.7, 0.45, 2.0))
	Props.ball(snail, 0.045, Vector3(0, 0.07, 0.11), skin, Vector3(0.9, 1.2, 0.9))
	for i: int in 3:
		Props.ring(snail, 0.028 + 0.02 * i, 0.045 + 0.022 * i, Vector3(0, 0.12, -0.03), Props.plain([Color(0.95, 0.8, 0.55), Color(0.72, 0.4, 0.3), Color(0.55, 0.27, 0.24)][i], 0.35)).rotation.z = PI / 2.0
	var horns: Array[Node3D] = []
	for x: float in [-0.022, 0.022]:
		var horn: Node3D = _node(Vector3(x, 0.1, 0.13), snail)
		Props.rod(horn, Vector3.ZERO, Vector3(0, 0.06, 0.01), 0.006, skin)
		Props.ball(horn, 0.013, Vector3(0, 0.065, 0.01), Props.plain(Color.BLACK, 0.3))
		horns.append(horn)
	_always.append(func(time: float) -> void:
		var way: float = pingpong(time * 0.022, 4.4)
		snail.position = Vector3(-4.17, 0.03, 2.3 - way)
		snail.rotation.y = PI if fmod(time * 0.022, 8.8) < 4.4 else 0.0
		snail.scale.z = 1.0 + 0.1 * sin(time * 1.6)
		horns[0].rotation = Vector3(0.3 * sin(time * 1.1), 0, 0.25 * sin(time * 0.8))
		horns[1].rotation = Vector3(0.3 * sin(time * 0.9 + 1.0), 0, 0.25 * sin(time * 1.2)))


# --- Chambre froide ------------------------------------------------------------------

func _cold_room() -> void:
	_falling(Color(0.95, 0.98, 1.0), Color(0.8, 0.92, 1.0), 70, Vector3(7.0, 0.3, 2.6), Vector3(0, 3.8, -2.8), 0.026)
	_big_fan(Vector3(2.6, 2.55, Room.WALL_Z + 0.42))
	_open_freezer(Vector3(5.45, FLOOR_Y, -1.5))
	_radio(Vector3(-5.3, FLOOR_Y, -1.6))
	# Un manchot traverse, très droit, avec un carton. Puis il glisse un peu. Il sort de
	# derrière une congère et disparaît derrière l'autre (voir ColdRoom._side_piles).
	var penguin: Node3D = _penguin()
	_visit(penguin, 14.0, 12.0, func(at: float) -> void:
		var step: float = sin(_time * 9.0)
		var slip: float = clampf(1.0 - absf(at - 0.55) * 14.0, 0.0, 1.0)
		penguin.position = Vector3(lerpf(8.4, -8.4, at), FLOOR_Y + 0.02 + 0.03 * absf(step) + 0.1 * slip, -3.45)
		penguin.rotation = Vector3(0.0, -PI / 2.0, 0.0)
		penguin.rotate_object_local(Vector3.FORWARD, 0.14 * step * (1.0 - slip))
		penguin.rotate_object_local(Vector3.RIGHT, -0.7 * slip))
	# Un petit pois roule sous la table, tout seul.
	var pea: Node3D = _node(Vector3.ZERO)
	Props.ball(pea, 0.09, Vector3.ZERO, Props.plain(Color(0.45, 0.72, 0.3), 0.4))
	Props.ball(pea, 0.02, Vector3(0.05, 0.06, 0.04), Props.plain(Color(0.9, 1.0, 0.7)))
	_visit(pea, 6.0, 9.0, func(at: float) -> void:
		pea.position = Vector3(lerpf(-8.3, 8.3, at), FLOOR_Y + 0.09 + 0.12 * absf(sin(at * 22.0)) * (1.0 - at), -3.95 + 0.2 * sin(at * 6.0))
		pea.rotation.z = -at * 60.0)
	# Quelqu'un souffle derrière la table : une buée, et il n'y a personne.
	var breath: Node3D = _node(Vector3(3.9, 0.35, -3.2))
	var mist: StandardMaterial3D = Props.plain(Color(0.9, 0.97, 1.0, 0.25))
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i: int in 5:
		Props.ball(breath, 0.13 + 0.035 * i, Vector3(-0.17 * i, 0.03 * i, 0.05 * (i % 2)), mist).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visit(breath, 3.2, 8.0, func(at: float) -> void:
		breath.position.x = 3.9 - 0.7 * at
		breath.scale = Vector3.ONE * (0.4 + 0.9 * at)
		mist.albedo_color.a = 0.28 * sin(at * PI))


## Le gros ventilateur du moteur, avec des rubans qui flottent.
func _big_fan(at: Vector3) -> void:
	var fan: Node3D = _node(at)
	var steel: Material = Props.plain(Color(0.6, 0.68, 0.74), 0.35, 0.5)
	Props.box(fan, Vector3(1.9, 1.35, 0.4), Vector3.ZERO, Props.plain(Color(0.72, 0.8, 0.85), 0.4, 0.3))
	Props.tube(fan, 0.56, 0.56, 0.04, Vector3(0, 0, 0.2), Props.plain(Color(0.08, 0.12, 0.17)), 28).rotation.x = PI / 2.0
	Props.ring(fan, 0.54, 0.62, Vector3(0, 0, 0.22), steel).rotation.x = PI / 2.0
	var blades: Node3D = _node(Vector3(0, 0, 0.25), fan)
	for i: int in 5:
		var angle: float = TAU * i / 5.0
		var blade: MeshInstance3D = Props.ball(blades, 0.27, Vector3(cos(angle), sin(angle), 0) * 0.27, steel, Vector3(1.0, 0.5, 0.08))
		blade.rotation.z = angle
	for i: int in 5:
		var y: float = -0.4 + 0.2 * i
		Props.rod(fan, Vector3(-sqrt(0.36 - y * y), y, 0.33), Vector3(sqrt(0.36 - y * y), y, 0.33), 0.01, steel)
	Props.ball(fan, 0.05, Vector3(0.8, 0.5, 0.21), Props.glowing(Color(1.0, 0.25, 0.2), 1.8))
	var ribbons: Array[Node3D] = []
	for i: int in 4:
		var before: Node3D = _node(Vector3(-0.42 + 0.28 * i, -0.3, 0.36), fan)
		for k: int in 5:
			var bit: Node3D = before if k == 0 else _node(Vector3(0, -0.13, 0), before)
			Props.box(bit, Vector3(0.05, 0.13, 0.008), Vector3(0, -0.065, 0), Props.plain([Color(0.9, 0.3, 0.3), Color(0.98, 0.85, 0.4)][i % 2]))
			ribbons.append(bit)
			before = bit
	_always.append(func(time: float) -> void:
		blades.rotation.z = -time * 7.0
		for i: int in ribbons.size():
			ribbons[i].rotation.x = (-0.55 if i % 5 == 0 else 0.0) + 0.22 * sin(time * 7.0 - (i % 5) * 0.9 + i * 0.3))


## Un congélateur coffre dont le couvercle se soulève. Quelque chose regarde dehors.
func _open_freezer(at: Vector3) -> void:
	var chest: Node3D = _node(at)
	chest.rotation.y = -0.6
	Props.box(chest, Vector3(1.5, 0.95, 0.85), Vector3(0, 0.5, 0), Props.plain(Color(0.9, 0.94, 0.96), 0.3))
	Props.box(chest, Vector3(1.52, 0.1, 0.87), Vector3(0, 0.28, 0), Props.plain(Color(0.35, 0.65, 0.85), 0.3))
	Props.box(chest, Vector3(1.38, 0.02, 0.72), Vector3(0, 0.98, 0), Props.glowing(Color(0.5, 0.85, 1.0), 0.9))
	Props.ball(chest, 0.35, Vector3(0.3, 0.02, 0.45), Props.plain(ColdRoom.SNOW), Vector3(1.6, 0.35, 0.7))
	var lid: Node3D = _node(Vector3(0, 1.0, -0.42), chest)
	Props.box(lid, Vector3(1.54, 0.12, 0.9), Vector3(0, 0.06, 0.44), Props.plain(Color(0.95, 0.97, 0.98), 0.3))
	Props.box(lid, Vector3(0.4, 0.05, 0.05), Vector3(0, 0.06, 0.91), Props.plain(Color(0.4, 0.46, 0.52), 0.3, 0.5))
	var eyes: Node3D = _node(Vector3(-0.1, 1.0, 0.2), chest)
	for x: float in [-0.13, 0.13]:
		Props.ball(eyes, 0.085, Vector3(x, 0.05, 0), Props.glowing(Color(1.0, 0.95, 0.8), 0.6))
		Props.ball(eyes, 0.036, Vector3(x, 0.05, 0.065), Props.plain(Color.BLACK))
	_always.append(func(time: float) -> void:
		var turn: float = fmod(time, 13.0)
		var gap: float = clampf(minf(turn - 6.0, 11.0 - turn) * 1.4, 0.0, 1.0)
		lid.rotation.x = -0.36 * gap - 0.015 * absf(sin(time * 11.0)) * float(gap > 0.0 and gap < 1.0)
		eyes.visible = gap > 0.6
		eyes.position.x = -0.1 + 0.2 * sin(turn * 1.3)
		eyes.scale.y = 0.1 if fmod(turn, 1.9) < 0.1 else 1.0)


## Un petit poste de radio pris dans la neige : son aiguille cherche une station.
func _radio(at: Vector3) -> void:
	var node: Node3D = _node(at)
	node.rotation.y = 0.65
	Props.ball(node, 0.7, Vector3.ZERO, Props.plain(ColdRoom.SNOW), Vector3(1.25, 0.6, 1.0))
	Props.box(node, Vector3(0.85, 0.5, 0.3), Vector3(0, 0.6, 0), Props.plain(Color(0.42, 0.66, 0.68), 0.35)).rotation.z = 0.08
	Props.box(node, Vector3(0.7, 0.13, 0.02), Vector3(0, 0.73, 0.16), Props.glowing(Color(1.0, 0.9, 0.6), 0.8)).rotation.z = 0.08
	for x: float in [-0.22, 0.22]:
		Props.tube(node, 0.13, 0.13, 0.03, Vector3(x, 0.52 + 0.08 * x, 0.16), Props.plain(Color(0.16, 0.2, 0.24)), 18).rotation.x = PI / 2.0
	Props.rod(node, Vector3(0.34, 0.86, 0), Vector3(0.62, 1.4, 0), 0.012, Props.plain(Color(0.75, 0.78, 0.8), 0.3, 0.6))
	Props.ball(node, 0.3, Vector3(-0.1, 0.86, 0), Props.plain(ColdRoom.SNOW), Vector3(1.3, 0.25, 0.6))
	var hand: Node3D = _node(Vector3(0, 0.73, 0.175), node)
	Props.box(hand, Vector3(0.018, 0.12, 0.01), Vector3.ZERO, Props.plain(Color(0.85, 0.15, 0.12)))
	_always.append(func(time: float) -> void:
		hand.position.x = 0.29 * sin(time * 0.6) + 0.02 * sin(time * 8.0))


## Le manchot de la boutique : tablier, bonnet, un carton dans les ailes.
func _penguin() -> Node3D:
	var bird: Node3D = _node(Vector3.ZERO)
	var black: Material = Props.plain(Color(0.14, 0.17, 0.24))
	var white: Material = Props.plain(Color(0.96, 0.96, 0.92))
	var orange: Material = Props.plain(Color(0.96, 0.6, 0.2))
	Props.ball(bird, 0.3, Vector3(0, 0.42, 0), black, Vector3(0.95, 1.35, 0.9))
	Props.ball(bird, 0.25, Vector3(0, 0.4, 0.08), white, Vector3(0.9, 1.3, 0.85))
	Props.ball(bird, 0.22, Vector3(0, 0.92, 0), black)
	for x: float in [-0.08, 0.08]:
		Props.ball(bird, 0.055, Vector3(x, 0.95, 0.17), white)
		Props.ball(bird, 0.024, Vector3(x, 0.95, 0.22), Props.plain(Color.BLACK))
		Props.ball(bird, 0.11, Vector3(x * 1.3, 0.03, 0.07), orange, Vector3(0.9, 0.3, 1.4))
		var wing: MeshInstance3D = Props.ball(bird, 0.2, Vector3(x * 3.5, 0.5, 0.1), black, Vector3(0.3, 1.2, 0.7))
		wing.rotation = Vector3(-0.7, 0, x * 4.0)
	Props.tube(bird, 0.0, 0.055, 0.16, Vector3(0, 0.88, 0.28), orange, 8).rotation.x = PI / 2.0
	Props.box(bird, Vector3(0.34, 0.36, 0.03), Vector3(0, 0.3, 0.31), Props.plain(Color(0.36, 0.6, 0.74)))
	Props.box(bird, Vector3(0.42, 0.26, 0.28), Vector3(0, 0.58, 0.4), Props.plain(Color(0.76, 0.56, 0.36)))
	Props.box(bird, Vector3(0.08, 0.27, 0.29), Vector3(0, 0.58, 0.4), Props.plain(Color(0.92, 0.82, 0.6)))
	Props.ball(bird, 0.21, Vector3(0, 1.04, -0.01), Props.plain(Color(0.8, 0.25, 0.25)), Vector3(1.05, 0.75, 1.05))
	Props.ball(bird, 0.065, Vector3(0, 1.22, -0.01), white)
	return bird


# --- Grenier -------------------------------------------------------------------------

func _attic() -> void:
	_floating(Color(1.0, 0.86, 0.62), 70)
	_breathing_sheet(Vector3(5.75, FLOOR_Y, -1.9))
	_music_box_dancer(Vector3(-5.5, FLOOR_Y, -1.7))
	# L'araignée de la boutique descend au bout de son fil, tricote un peu, et remonte.
	var spider: Node3D = _knitting_spider()
	var thread: Node3D = _node(Vector3.ZERO, spider)
	Props.rod(thread, Vector3.ZERO, Vector3(0, 6.0, 0), 0.008, Props.plain(Color(0.9, 0.9, 0.95)))
	spider.scale = Vector3.ONE * 0.8
	var needles: Array[Node3D] = [spider.get_child(0), spider.get_child(1)]
	_visit(spider, 14.0, 9.0, func(at: float) -> void:
		var low: float = clampf(minf(at, 1.0 - at) * 5.0, 0.0, 1.0)
		spider.position = Vector3(-1.9, lerpf(5.6, 1.55, smoothstep(0.0, 1.0, low)), -3.6)  # une colonne libre
		spider.rotation.z = 0.06 * sin(_time * 1.7)
		for i: int in 2:
			needles[i].rotation.z = (0.5 + 0.22 * sin(_time * 9.0 + i * PI)) * (1.0 if i == 0 else -1.0))
	# Une pelote rouge traverse le plancher. Elle n'est pas poussée, elle fuit.
	var wool: Node3D = _node(Vector3.ZERO)
	Props.ball(wool, 0.2, Vector3.ZERO, Props.plain(Color(0.78, 0.22, 0.26)))
	for i: int in 5:
		Props.ring(wool, 0.185, 0.21, Vector3.ZERO, Props.plain(Color(0.9, 0.36, 0.38))).rotation = Vector3(i * 0.7, 0, i * 1.1)
	_visit(wool, 7.0, 10.0, func(at: float) -> void:
		wool.position = Vector3(lerpf(-8.3, 8.3, at), FLOOR_Y + 0.2 + 0.1 * absf(sin(at * 25.0)), -3.7 + 0.25 * sin(at * 5.0))
		wool.rotation.z = -at * 40.0)
	# Un bonhomme de neige monte à la lucarne, et regarde. Il est peint dans la vitre.
	_always.append(func(time: float) -> void:
		var glass := get_parent().get_node_or_null("Skylight/Glass") as MeshInstance3D if get_parent() != null else null
		if glass == null:
			return
		var at: float = fmod(time + 9.0, 24.0) / 9.0
		var night := glass.get_active_material(0) as ShaderMaterial
		night.set_shader_parameter("peek", smoothstep(0.0, 0.25, at) * smoothstep(1.0, 0.75, at))
		night.set_shader_parameter("look", sin(time * 0.9)))
	_toy_train()


## Le petit train de l'étagère : il sort d'un tunnel et rentre dans l'autre.
func _toy_train() -> void:
	var train: Node3D = _node(Vector3.ZERO)
	var brass: Material = Props.plain(Color(0.82, 0.62, 0.26), 0.35, 0.5)
	var dark: Material = Props.plain(Color(0.08, 0.07, 0.08), 0.5)
	var cars: Array[Node3D] = []
	for i: int in 4:
		var car: Node3D = _node(Vector3.ZERO, train)
		cars.append(car)
		var paint: Material = Props.plain([Color(0.66, 0.16, 0.14), Color(0.2, 0.34, 0.45), Color(0.72, 0.56, 0.24), Color(0.28, 0.42, 0.28)][i], 0.4)
		Props.box(car, Vector3(0.24, 0.07 if i == 0 else 0.11, 0.13), Vector3(0, 0.06 if i == 0 else 0.08, 0), paint)
		for x: float in [-0.075, 0.075]:
			for z: float in [-0.07, 0.07]:
				Props.tube(car, 0.032, 0.032, 0.018, Vector3(x, 0.032, z), dark, 12).rotation.x = PI / 2.0
		if i == 0:  # la locomotive
			Props.tube(car, 0.05, 0.05, 0.15, Vector3(0.045, 0.13, 0), paint, 14).rotation.z = PI / 2.0
			Props.box(car, Vector3(0.08, 0.15, 0.13), Vector3(-0.08, 0.15, 0), paint)
			Props.box(car, Vector3(0.11, 0.018, 0.16), Vector3(-0.08, 0.235, 0), dark)
			Props.tube(car, 0.026, 0.017, 0.07, Vector3(0.085, 0.2, 0), brass, 10)
			Props.ball(car, 0.02, Vector3(0.127, 0.13, 0), Props.glowing(Color(1.0, 0.85, 0.5), 2.0))
	_visit(train, 11.0, 9.0, func(at: float) -> void:
		for i: int in cars.size():
			var x: float = lerpf(-Attic.TUNNEL_X - 0.2, Attic.TUNNEL_X + 1.2, at) - 0.29 * i
			cars[i].visible = absf(x) < Attic.TUNNEL_X + 0.12  # le reste est dans le tunnel
			cars[i].position = Attic.SHELF + Vector3(x, 0.05 + 0.004 * absf(sin(_time * 22.0 + i)), 0))


## Un drap qui respire, avec deux trous. On ne sait pas s'il y a un meuble dessous.
func _breathing_sheet(at: Vector3) -> void:
	var node: Node3D = _node(at)
	node.rotation.y = -0.7
	Attic.drape(node, Vector3.ZERO, [Vector2(0.0, 1.55), Vector2(0.3, 1.5), Vector2(0.45, 1.28), Vector2(0.48, 0.95), Vector2(0.6, 0.45), Vector2(0.78, 0.02)], 0.9, 5)
	for x: float in [-0.17, 0.17]:
		Props.ball(node, 0.08, Vector3(x, 1.1, 0.42), Props.plain(Color(0.05, 0.03, 0.05)), Vector3(0.9, 1.3, 0.4))
	_always.append(func(time: float) -> void:
		var breath: float = sin(time * 1.3)
		node.scale = Vector3(1.0 + 0.025 * breath, 1.0 + 0.045 * breath, 1.0 + 0.025 * breath))


## Une boîte à musique ouverte : la danseuse tourne, et s'arrête parfois pour écouter.
func _music_box_dancer(at: Vector3) -> void:
	var node: Node3D = _node(at)
	node.rotation.y = 0.6
	Props.box(node, Vector3(1.0, 0.75, 0.7), Vector3(0, 0.38, 0), Props.wood(Color(0.42, 0.28, 0.2), 0.3))  # une caisse
	Props.box(node, Vector3(0.72, 0.28, 0.5), Vector3(0, 0.9, 0), Props.plain(Color(0.45, 0.62, 0.68), 0.35))
	var lid: Node3D = _node(Vector3(0, 1.04, -0.25), node)
	lid.rotation.x = -1.9
	Props.box(lid, Vector3(0.72, 0.05, 0.5), Vector3(0, 0, 0.25), Props.plain(Color(0.45, 0.62, 0.68), 0.35))
	Props.box(lid, Vector3(0.6, 0.02, 0.4), Vector3(0, -0.03, 0.25), Props.plain(Color(0.8, 0.86, 0.95), 0.05, 0.4))
	var dancer: Node3D = _node(Vector3(0, 1.05, 0.02), node)
	var pink: Material = Props.plain(Color(0.95, 0.68, 0.75))
	var skin: Material = Props.plain(Color(0.98, 0.86, 0.76))
	Props.rod(dancer, Vector3.ZERO, Vector3(0, 0.2, 0), 0.014, skin)
	Props.tube(dancer, 0.03, 0.17, 0.07, Vector3(0, 0.23, 0), pink, 14)
	Props.tube(dancer, 0.045, 0.03, 0.14, Vector3(0, 0.32, 0), pink, 10)
	Props.ball(dancer, 0.055, Vector3(0, 0.45, 0), skin)
	Props.ball(dancer, 0.035, Vector3(0, 0.51, -0.02), Props.plain(Color(0.3, 0.18, 0.14)))
	for side: float in [-1.0, 1.0]:
		Props.rod(dancer, Vector3(side * 0.04, 0.37, 0), Vector3(side * 0.1, 0.5, 0), 0.01, skin)
		Props.rod(dancer, Vector3(side * 0.1, 0.5, 0), Vector3(side * 0.02, 0.58, 0), 0.01, skin)
	_always.append(func(time: float) -> void:
		var turn: float = fmod(time, 11.0)
		if turn < 8.5:
			dancer.rotation.y = turn * 2.4
		dancer.position.y = 1.05 + 0.012 * absf(sin(time * 5.0)) * float(turn < 8.5))


## L'araignée : huit pattes, des lunettes, deux aiguilles et une chaussette en cours.
func _knitting_spider() -> Node3D:
	var spider: Node3D = _node(Vector3.ZERO)
	var fur: Material = Props.plain(Color(0.33, 0.24, 0.4))
	var steel: Material = Props.plain(Color(0.85, 0.87, 0.92), 0.25, 0.6)
	for side: float in [-1.0, 1.0]:  # les aiguilles d'abord : le passage les fait bouger
		var needle: Node3D = _node(Vector3(-side * 0.16, -0.16, 0.36), spider)
		Props.rod(needle, Vector3(0, -0.24, 0), Vector3(0, 0.26, 0), 0.014, steel)
		Props.ball(needle, 0.03, Vector3(0, 0.27, 0), Props.plain(Color(0.85, 0.25, 0.25)))
	Props.ball(spider, 0.34, Vector3(0, 0.2, -0.18), fur, Vector3(1.0, 1.05, 1.0))
	Props.ball(spider, 0.21, Vector3(0, -0.02, 0.14), fur)
	for i: int in 3:
		Props.box(spider, Vector3(0.05, 0.05, 0.02), Vector3(0, 0.38 - 0.13 * i, 0.14 - 0.02 * i), Props.plain(Color(0.9, 0.75, 0.4))).rotation.z = PI / 4.0
	for x: float in [-0.085, 0.085]:
		Props.ball(spider, 0.07, Vector3(x, 0.03, 0.31), Props.plain(Color(0.98, 0.96, 0.9)))
		Props.ball(spider, 0.03, Vector3(x * 0.85, 0.01, 0.37), Props.plain(Color.BLACK))
		Props.ring(spider, 0.066, 0.086, Vector3(x, 0.03, 0.36), Props.plain(Color(0.85, 0.65, 0.3), 0.3, 0.5)).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var knee := Vector3(side * (0.5 + 0.05 * i), 0.36 - 0.17 * i, 0.06 - 0.09 * i)
			Props.rod(spider, Vector3(side * 0.15, 0.02, 0.08 - 0.06 * i), knee, 0.024, fur)
			Props.rod(spider, knee, Vector3(side * 0.2, -0.16, 0.34) if i == 0 else knee + Vector3(side * 0.12, -0.42, 0.03), 0.017, fur)
	Props.box(spider, Vector3(0.22, 0.3, 0.05), Vector3(0, -0.42, 0.36), Props.plain(Color(0.82, 0.3, 0.32)))
	Props.box(spider, Vector3(0.22, 0.06, 0.055), Vector3(0, -0.36, 0.36), Props.plain(Color(0.95, 0.88, 0.7)))
	Props.ball(spider, 0.12, Vector3(0.05, -0.6, 0.38), Props.plain(Color(0.82, 0.3, 0.32)), Vector3(1.3, 0.8, 0.5))
	return spider


# --- Salle des souvenirs -------------------------------------------------------------

func _memories() -> void:
	_floating(Color(1.0, 0.9, 0.7), 90)
	# Les bobines du projecteur tournent, tout le temps.
	for spot: Array in [[Vector3(-0.32, 0.6, 0.1), 0.34], [Vector3(-0.98, 0.66, 0.1), 0.42]]:
		var reel: Node3D = MemoryRoom.reel(self, MemoryRoom.LENS + spot[0], spot[1])
		_always.append(func(time: float) -> void: reel.rotation.z = -time * 1.6)
	# Les spectateurs regardent le film… et se retournent tous ensemble.
	var heads: Array[Node3D] = [_spectator(Vector3(-5.0, FLOOR_Y, -1.75), 0), _spectator(Vector3(5.0, FLOOR_Y, -1.75), 1), _spectator(Vector3(-5.25, FLOOR_Y, -3.5), 2), _spectator(Vector3(6.12, FLOOR_Y, -1.75), 3)]
	_always.append(func(time: float) -> void:
		var at: float = fmod(time + 6.0, 15.0)
		var turned: float = smoothstep(0.0, 1.2, at) * (1.0 - smoothstep(5.0, 5.6, at))
		for i: int in heads.size():
			var toward: float = PI + (0.55 if heads[i].global_position.x < 0.0 else -0.55)
			heads[i].rotation.y = lerpf(0.0, toward, turned)
			heads[i].rotation.z = 0.05 * sin(time * 1.1 + i))
	# Le pop-corn saute dans sa machine.
	for i: int in 4:
		var corn: Node3D = _node(Vector3(-2.75, FLOOR_Y + 2.05, -5.25))
		Props.ball(corn, 0.075, Vector3.ZERO, Props.glowing(Color(1.0, 0.92, 0.7), 0.22))
		_always.append(func(time: float) -> void:
			var at: float = fmod(time * 1.3 + i * 0.27, 1.0)
			corn.position = Vector3(-2.75 - 0.28 + 0.19 * i + 0.1 * at, FLOOR_Y + 2.0 + 1.5 * at * (1.0 - at), -5.2))
	# Un avion en papier traverse la salle, dans le faisceau.
	var plane: Node3D = _node(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = Props.box(plane, Vector3(0.52, 0.012, 0.2), Vector3(0, 0.02, side * 0.1), Props.plain(Color(0.97, 0.94, 0.86)))
		wing.rotation.x = side * 0.3
	Props.box(plane, Vector3(0.5, 0.12, 0.014), Vector3(0, -0.04, 0), Props.plain(Color(0.9, 0.86, 0.76)))
	_visit(plane, 7.0, 9.0, func(at: float) -> void:
		plane.position = Vector3(lerpf(-9.0, 9.0, at), 2.5 + 0.45 * sin(at * 9.0), -4.7)
		plane.rotation.z = 0.35 * cos(at * 9.0))
	# Un lapin en ombre chinoise passe devant l'écran. Personne ne lève les mains.
	_always.append(func(time: float) -> void:
		for part: Node in (get_parent().get_children() if get_parent() != null else []):
			if part is MovieScreen:
				(part as MovieScreen).shade(clampf(fmod(time + 8.0, 22.0) / 8.0, 0.0, 1.0)))


## Un jouet assis dans un fauteuil. Rend sa tête (qui regarde l'écran).
func _spectator(at: Vector3, kind: int) -> Node3D:
	var node: Node3D = _node(at)
	var color: Color = [Color(0.72, 0.5, 0.31), Color(0.93, 0.8, 0.36), Color(0.75, 0.72, 0.82), Color(0.5, 0.62, 0.5)][kind]
	var fur: Material = Props.speckle(color, color.darkened(0.12), 1.6, 26.0)
	Props.ball(node, 0.4, Vector3(0, 1.05, -0.12), fur, Vector3(0.95, 1.1, 0.8))
	var head: Node3D = _node(Vector3(0, 1.72, -0.08), node)
	Props.ball(head, 0.34, Vector3.ZERO, fur)
	for side: float in [-1.0, 1.0]:
		match kind:
			0, 3: Props.ball(head, 0.13, Vector3(side * 0.26, 0.26, 0), fur, Vector3(1, 1, 0.6))
			2: Props.ball(head, 0.12, Vector3(side * 0.14, 0.52, 0), fur, Vector3(0.8, 2.6, 0.5))
		# Le visage est tourné vers l'écran (-z) : deux boutons brillants.
		Props.ball(head, 0.06, Vector3(side * 0.13, 0.05, -0.3), Props.plain(Color(0.04, 0.02, 0.03), 0.1))
		Props.ball(head, 0.018, Vector3(side * 0.13 + 0.02, 0.08, -0.355), Props.glowing(Color.WHITE, 0.8)).set_meta(&"no_ink", true)
	if kind == 1:  # le canard de la pêche aux canards
		Props.ball(head, 0.14, Vector3(0, -0.08, -0.36), Props.plain(Color(0.95, 0.5, 0.18)), Vector3(1.2, 0.4, 1.0))
	else:
		Props.ball(head, 0.13, Vector3(0, -0.1, -0.27), Props.plain(color.lightened(0.35)), Vector3(1.1, 0.8, 0.8))
		Props.ball(head, 0.045, Vector3(0, -0.04, -0.37), Props.plain(Color(0.15, 0.08, 0.08)))
	return head


# --- Vide blanc ------------------------------------------------------------------------

func _void() -> void:
	_floating(Color(0.62, 0.66, 0.74), 60)
	# Les pièces se dessinent en arrivant, puis s'effacent et reviennent, chacune son tour.
	_always.append(func(time: float) -> void:
		var index: int = 0
		for part: Node in (get_parent().get_children() if get_parent() != null else []):
			if not part.is_in_group(&"sketches"):
				continue
			var look := (part as MeshInstance3D).material_override as ShaderMaterial
			var steady: float = 1.0 - 0.62 * smoothstep(0.35, 1.0, sin(time * 0.16 + index * 0.9 - 1.6))
			look.set_shader_parameter("drawn", minf(clampf((time - 0.25 * index) / 5.0, 0.0, 1.0), steady))
			index += 1)
	# Des cartes vierges tombent, sans se presser, et ne touchent jamais le sol.
	for i: int in 9:
		var card: Node3D = _node(Vector3.ZERO)
		Props.box(card, Vector3(0.34, 0.5, 0.012), Vector3.ZERO, Props.plain(Color(0.9, 0.89, 0.87)))
		var x: float = _dice.randf_range(2.2, 7.5) * (1.0 if i % 2 == 0 else -1.0)
		var z: float = _dice.randf_range(-9.0, -4.8)
		var speed: float = _dice.randf_range(0.03, 0.05)
		var start: float = i / 9.0
		_always.append(func(time: float) -> void:
			var at: float = fmod(start + time * speed, 1.0)
			card.position = Vector3(x + 0.5 * sin(time * 0.6 + i), lerpf(6.0, FLOOR_Y + 0.4, at), z)
			card.rotation = Vector3(0.7 * sin(time * 0.7 + i * 1.3), time * 0.35 + i, 0.5 * sin(time * 0.9 + i))
			card.scale = Vector3.ONE * clampf(minf(at, 1.0 - at) * 9.0, 0.01, 1.0))
	# Un ballon rouge passe, très loin. Quelqu'un l'a lâché.
	var balloon: Node3D = _node(Vector3.ZERO)
	Props.ball(balloon, 0.34, Vector3.ZERO, Props.plain(Color(0.86, 0.2, 0.2), 0.25), Vector3(1.0, 1.18, 1.0))
	Props.tube(balloon, 0.0, 0.06, 0.09, Vector3(0, -0.43, 0), Props.plain(Color(0.7, 0.14, 0.15)), 8)
	for k: int in 6:
		Props.rod(balloon, Vector3(0.03 * sin(k * 1.4), -0.46 - 0.17 * k, 0), Vector3(0.03 * sin((k + 1) * 1.4), -0.63 - 0.17 * k, 0), 0.007, Props.plain(Color(0.4, 0.4, 0.46)))
	_visit(balloon, 40.0, 16.0, func(at: float) -> void:
		balloon.position = Vector3(lerpf(-15.0, 13.0, at), lerpf(-0.6, 5.6, at) + 0.2 * sin(at * 20.0), -7.6)
		balloon.rotation.z = 0.12 * sin(at * 26.0))
	# Le chat du stand traverse. Il est chez lui partout.
	var cat: Node3D = _animal(Color(0.16, 0.15, 0.19), 0.62, true)
	_visit(cat, 28.0, 20.0, func(at: float) -> void:
		cat.position = Vector3(lerpf(17.0, -17.0, at), FLOOR_Y, -8.4)
		cat.rotation.y = PI
		for i: int in 4:
			(cat.get_node("Leg%d" % i) as Node3D).rotation.z = 0.45 * sin(at * 190.0 + (0.0 if i in [0, 3] else PI)))


# --- Bêtes et particules -----------------------------------------------------------

## Un chat (`tall` = hauteur au garrot, queue levée) ou une souris.
func _animal(color: Color, tall: float, is_cat: bool) -> Node3D:
	var animal: Node3D = _node(Vector3.ZERO)
	var fur: Material = Props.plain(color)
	var dark: Material = Props.plain(color.darkened(0.3))
	Props.ball(animal, tall * 0.42, Vector3(0, tall * 0.75, 0), fur, Vector3(1.75 if is_cat else 1.5, 0.85, 0.8))
	var head := Vector3(tall * 0.85, tall * (1.1 if is_cat else 0.8), 0)
	Props.ball(animal, tall * 0.33, head, fur, Vector3(1, 0.95, 1.05) if is_cat else Vector3(1.3, 0.85, 0.85))
	for z: float in [-1.0, 1.0]:
		if is_cat:
			Props.tube(animal, 0.0, tall * 0.13, tall * 0.26, head + Vector3(-0.02, tall * 0.36, z * tall * 0.19), dark, 4)
		else:
			Props.ball(animal, tall * 0.22, head + Vector3(-tall * 0.2, tall * 0.3, z * tall * 0.24), Props.plain(Color(0.86, 0.6, 0.6)), Vector3(0.4, 1, 1))
		Props.ball(animal, tall * 0.05, head + Vector3(tall * 0.27, tall * 0.06, z * tall * 0.14), Props.plain(Color.BLACK, 0.2))
	Props.ball(animal, tall * 0.06, head + Vector3(tall * (0.33 if is_cat else 0.43), -tall * 0.04, 0), Props.plain(Color(0.95, 0.55, 0.55)))
	if is_cat:
		for i: int in 3:  # des rayures
			Props.ring(animal, tall * 0.3, tall * 0.36, Vector3(-tall * 0.35 + tall * 0.3 * i, tall * 0.76, 0), dark).rotation.z = PI / 2.0
	var tail: Node3D = _node(Vector3(-tall * 0.65, tall * 0.85, 0), animal)
	tail.name = "Tail"
	var before := Vector3.ZERO
	for i: int in 4:
		var next := Vector3(-tall * (0.16 * (i + 1) if not is_cat else 0.12 * (i + 1) - 0.03 * i * i), tall * (0.24 * (i + 1) if is_cat else -0.1 * (i + 1)), 0)
		Props.rod(tail, before, next, tall * (0.075 if is_cat else 0.04), dark if i == 3 else fur)
		before = next
	for i: int in 4:
		var leg: Node3D = _node(Vector3(tall * (0.45 if i < 2 else -0.42), tall * 0.55, tall * (0.18 if i % 2 == 0 else -0.18)), animal)
		leg.name = "Leg%d" % i
		Props.rod(leg, Vector3.ZERO, Vector3(0, -tall * 0.52, 0), tall * 0.085, fur)
	return animal


## Fait marcher `animal` de `from` à `to` (`at` de 0 à 1), avec `steps` pas par seconde environ.
func _walk_across(at: float, animal: Node3D, from: Vector3, to: Vector3, steps: float) -> void:
	animal.position = from.lerp(to, at)
	animal.rotation.y = 0.0 if to.x > from.x else PI
	var beat: float = _time * steps
	animal.position.y += 0.012 * absf(sin(beat))
	for i: int in 4:
		(animal.get_node("Leg%d" % i) as Node3D).rotation.z = 0.5 * sin(beat + (0.0 if i in [0, 3] else PI))
	(animal.get_node("Tail") as Node3D).rotation = Vector3(0.25 * sin(_time * 2.0), 0, 0.12 * sin(_time * 1.3))


func _bird(flock: Node3D, at: Vector3) -> void:
	var bird: Node3D = _node(at, flock)
	var dark: Material = Props.plain(Color(0.2, 0.2, 0.28))
	Props.ball(bird, 0.13, Vector3.ZERO, dark, Vector3(1.8, 0.7, 0.7))
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = _node(Vector3.ZERO, bird)
		Props.ball(wing, 0.25, Vector3(-0.03, 0, side * 0.27), dark, Vector3(0.45, 0.08, 1.2))
		wings.append(wing)
	var shift: float = at.z
	_always.append(func(time: float) -> void:
		var flap: float = 0.6 * sin(time * 9.0 + shift * 5.0)
		wings[0].rotation.x = flap
		wings[1].rotation.x = -flap)


## Un papillon (ou une mite) qui volette autour de `home`. `sleeps` : il disparaît la nuit.
func _butterfly(home: Vector3, color: Color, sleeps: bool, size: float = 1.0, glow: float = 0.0) -> void:
	var fly: Node3D = _node(home)
	fly.scale = Vector3.ONE * size
	Props.ball(fly, 0.022, Vector3.ZERO, Props.plain(Color(0.12, 0.09, 0.1)), Vector3(0.7, 0.7, 3.0))
	var look: Material = Props.glowing(color, glow) if glow > 0.0 else Props.plain(color, 0.6)
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = _node(Vector3.ZERO, fly)
		Props.ball(wing, 0.085, Vector3(side * 0.08, 0, -0.04), look, Vector3(1.0, 0.08, 1.0))
		Props.ball(wing, 0.06, Vector3(side * 0.065, 0, 0.055), look, Vector3(1.0, 0.08, 1.0))
		wings.append(wing)
	var shift: float = home.x * 1.7 + home.z
	_always.append(func(time: float) -> void:
		fly.visible = not sleeps or day > 0.4
		var t: float = time * 0.55 + shift
		var spot := Vector3(sin(t) * 0.7 + 0.3 * sin(t * 2.7), 0.32 * sin(t * 1.9) + 0.07 * sin(t * 9.0), cos(t * 0.8) * 0.45)
		var way: Vector3 = home + spot - fly.position
		fly.position = home + spot
		if way.length() > 0.0005:
			fly.rotation.y = lerp_angle(fly.rotation.y, atan2(way.x, way.z), 0.1)
		var flap: float = 0.35 + 0.8 * absf(sin(time * 7.0 + shift))
		wings[0].rotation.z = -flap
		wings[1].rotation.z = flap)


## Des feuilles qui tombent en tournoyant.
func _falling(color: Color, other: Color, amount: int, area: Vector3, from: Vector3, size: float) -> void:
	var leaf := SphereMesh.new()
	leaf.radius = size
	leaf.height = size * 0.3
	leaf.radial_segments = 6
	leaf.rings = 2
	var bits: CPUParticles3D = _particles(leaf, color, other, amount, 9.0, area, from)
	bits.gravity = Vector3(0.05, -0.12, 0.02)
	bits.initial_velocity_min = 0.15
	bits.initial_velocity_max = 0.45
	bits.direction = Vector3(0.5, -1, 0.15)
	bits.spread = 35.0
	bits.angular_velocity_min = -120.0
	bits.angular_velocity_max = 120.0


## Du pollen qui flotte et qui luit.
func _floating(color: Color, amount: int) -> void:
	var grain := SphereMesh.new()
	grain.radius = 0.014
	grain.height = 0.028
	grain.radial_segments = 6
	grain.rings = 3
	var bits: CPUParticles3D = _particles(grain, color, color.lightened(0.4), amount, 8.0, Vector3(6.0, 1.6, 2.4), Vector3(0, 0.4, -2.6))
	bits.gravity = Vector3(0, 0.02, 0)
	bits.initial_velocity_min = 0.03
	bits.initial_velocity_max = 0.14
	bits.spread = 180.0
	(grain.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _particles(mesh: SphereMesh, color: Color, other: Color, amount: int, life: float, area: Vector3, from: Vector3) -> CPUParticles3D:
	var look: StandardMaterial3D = Props.plain(Color.WHITE)
	look.vertex_color_use_as_albedo = true
	mesh.material = look
	var bits := CPUParticles3D.new()
	bits.mesh = mesh
	bits.amount = amount
	bits.lifetime = life
	bits.preprocess = life
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = area
	bits.position = from
	bits.particle_flag_rotate_y = true
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([color, other])
	bits.color_initial_ramp = ramp
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	return bits
