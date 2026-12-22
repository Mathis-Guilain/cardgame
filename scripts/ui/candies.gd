class_name Candies
extends Node3D
## Les bonbons de la balance : un par point marqué, avec une vraie physique. Ils
## tombent dans les plateaux, s'entassent, et ceux qui débordent roulent sur la table.
## Affichage seulement : un bonbon tombé à côté ne change pas le score (moteur : Balance).

## Couche de collision réservée aux bonbons : ils ignorent les cartes et la souris.
const LAYER: int = 2
const RADIUS: float = 0.042
const DUSTY: Array[Color] = [Color(0.78, 0.46, 0.18), Color(0.9, 0.7, 0.26), Color(0.42, 0.2, 0.14), Color(0.72, 0.24, 0.18), Color(0.35, 0.52, 0.5)]
const COLORS: Array[Color] = [Color(1.0, 0.45, 0.65), Color(0.45, 0.8, 1.0), Color(1.0, 0.85, 0.3), Color(0.55, 0.95, 0.5), Color(0.85, 0.55, 1.0)]
## Au-delà, on n'ajoute plus de bonbons (pour ne pas ralentir le jeu).
const MAX_SHOWN: int = 90
## Temps entre deux bonbons qui tombent.
const DROP_STEP: float = 0.09
## Hauteur du fond des plateaux sous leur point d'accroche.
const PAN_DEPTH: float = 0.45

## Plateaux de la balance : [ennemi, joueur].
var pans: Array[Node3D] = []
## Zones 3 et 4 : la monnaie est faite de dents (GAME_DESIGN.md, « Monnaie »).
var teeth: bool = false
## Zone 5 : elle est faite de doigts (en caoutchouc, on l'espère).
var fingers: bool = false
## Zone 6 : elle est faite d'yeux. Ils regardent la balance pencher.
var eyes: bool = false
## Décor de la zone : les bonbons du garage ont traîné (caramels, réglisse, papier doré).
var place: StringName = &"stand"
## Points déjà montrés en bonbons : [ennemi, joueur].
var shown_points: Array[int] = [0, 0]

var _bodies: Array = [[], []]


func count(side_index: int) -> int:
	return (_bodies[side_index] as Array).size()


## Ajoute les bonbons des nouveaux points (`points` = totaux [ennemi, joueur]).
## Rend le temps (sans Tempo) avant que le dernier soit tombé.
func add(points: Array[int], delay: float, animate: bool = true) -> float:
	var step: int = 0
	for side_index: int in 2:
		for n: int in maxi(points[side_index] - shown_points[side_index], 0):
			if count(0) + count(1) >= MAX_SHOWN:
				break
			var candy: RigidBody3D = _make_candy(shown_points[side_index] + n)
			_bodies[side_index].append(candy)
			add_child(candy)
			if animate:
				candy.freeze = true
				candy.visible = false
				var timer: Tween = create_tween()
				timer.tween_interval(Tempo.of(delay + step * DROP_STEP))
				timer.tween_callback(_release.bind(candy, side_index, 0.3))
				timer.tween_interval(0.2)  # le temps de tomber
				timer.tween_callback(func() -> void: Sounds.play(&"candy", 0.0, 0.15))
				step += 1
			else:
				_release(candy, side_index, 0.06 + 0.02 * n)
	shown_points = points.duplicate()
	return step * DROP_STEP + 0.5 if step > 0 else 0.0


## Lâche un bonbon au-dessus de son plateau, là où le plateau se trouve maintenant.
func _release(candy: RigidBody3D, side_index: int, height: float) -> void:
	var angle: float = randf() * TAU
	var spread: float = randf_range(0.07, 0.13)
	var offset := Vector3(cos(angle) * spread, height - PAN_DEPTH, sin(angle) * spread)
	candy.position = to_local(pans[side_index].to_global(offset))
	candy.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
	candy.visible = true
	candy.freeze = false
	candy.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))


## La balance se vide : les plateaux basculent et les bonbons partent vers la gauche.
## Rend la durée (sans Tempo).
func dump() -> float:
	var leaving: Array[RigidBody3D] = []
	for side_index: int in 2:
		leaving.append_array(_bodies[side_index])
		(_bodies[side_index] as Array).clear()
	shown_points = [0, 0]
	if leaving.is_empty():
		return 0.0
	for pan: Node3D in pans:
		var swing: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		swing.tween_property(pan, "rotation:z", deg_to_rad(75.0), Tempo.of(0.25)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		swing.tween_interval(Tempo.of(0.3))
		swing.tween_property(pan, "rotation:z", 0.0, Tempo.of(0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for candy: RigidBody3D in leaving:
		candy.freeze = false
		candy.visible = true
		candy.sleeping = false
		candy.linear_damp = 0.0
		candy.apply_central_impulse(Vector3(randf_range(-1.6, -0.7), randf_range(0.4, 1.2), randf_range(-0.4, 0.6)) * candy.mass)
		var exit: Tween = create_tween()
		exit.tween_interval(Tempo.of(randf_range(0.7, 1.0)))
		# Un corps physique ne se redimensionne pas : ce sont ses formes qui rétrécissent.
		for part: Node in candy.get_children():
			if part is MeshInstance3D:
				exit.parallel().tween_property(part, "scale", Vector3.ONE * 0.01, Tempo.of(0.25)).set_delay(Tempo.of(0.8))
		exit.tween_callback(candy.queue_free)
	return 1.1


func clear() -> void:
	for side_index: int in 2:
		for candy: RigidBody3D in _bodies[side_index]:
			candy.queue_free()
		(_bodies[side_index] as Array).clear()
	shown_points = [0, 0]


## Rend `node` solide pour les bonbons : une boîte invisible de taille `size`.
static func add_box(body: CollisionObject3D, size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = yaw
	body.add_child(shape)


## Pareil, en forme de disque : trois boîtes tournées (les cylindres laissent passer les
## petits objets).
static func add_disc(body: CollisionObject3D, radius: float, height: float, at: Vector3) -> void:
	for i: int in 3:
		add_box(body, Vector3(radius * 1.45, height, radius * 1.45), at, i * PI / 6.0)


## Réglages communs à la table, à la balance et aux plateaux.
static func setup_solid(body: CollisionObject3D) -> void:
	body.collision_layer = LAYER
	body.collision_mask = LAYER
	body.input_ray_pickable = false


## Une dent : une couronne et deux racines. Même poids et même taille qu'un bonbon.
func _add_tooth(body: RigidBody3D, index: int) -> void:
	var ivory: Material = Props.plain([Color(0.97, 0.93, 0.82), Color(0.93, 0.86, 0.68), Color(0.98, 0.96, 0.9)][index % 3], 0.3)
	Props.ball(body, RADIUS, Vector3(0.018, 0, 0), ivory, Vector3(0.75, 0.95, 0.95))
	for side: float in [-1.0, 1.0]:
		Props.ball(body, RADIUS * 0.5, Vector3(0.035, side * 0.018, 0), ivory, Vector3(0.9, 0.8, 1.4))
		var root: MeshInstance3D = Props.tube(body, 0.006, RADIUS * 0.45, 0.065, Vector3(-0.035, side * 0.018, 0), ivory, 10)
		root.rotation.z = PI / 2.0 + side * 0.16


## Un doigt de farces et attrapes : un ongle, deux plis, un pansement ou un bout tout rouge.
func _add_finger(body: RigidBody3D, index: int) -> void:
	var skin: Color = [Color(0.95, 0.72, 0.56), Color(0.8, 0.6, 0.45), Color(0.72, 0.78, 0.6)][index % 3]
	var look: Material = Props.plain(skin, 0.5)
	Props.tube(body, RADIUS * 0.66, RADIUS * 0.74, 0.1, Vector3(-0.005, 0, 0), look, 14).rotation.z = -PI / 2.0
	Props.ball(body, RADIUS * 0.68, Vector3(0.046, 0, 0), look)
	Props.ball(body, RADIUS * 0.4, Vector3(0.058, RADIUS * 0.42, 0), Props.plain([Color(0.98, 0.88, 0.84), Color(0.75, 0.2, 0.3), Color(0.3, 0.25, 0.3)][index % 3], 0.2), Vector3(1.1, 0.45, 0.8))
	for x: float in [-0.012, 0.006]:
		Props.ring(body, RADIUS * 0.6, RADIUS * 0.75, Vector3(x, 0, 0), Props.plain(skin.darkened(0.25))).rotation.z = PI / 2.0
	Props.tube(body, RADIUS * 0.8, RADIUS * 0.8, 0.03, Vector3(-0.05, 0, 0), Props.plain(Color(0.75, 0.16, 0.16) if index % 2 == 0 else Color(0.96, 0.9, 0.78)), 14).rotation.z = PI / 2.0


## Un œil de verre : le blanc, l'iris, la pupille, un reflet et une petite veine.
func _add_eye(body: RigidBody3D, index: int) -> void:
	Props.ball(body, RADIUS * 1.12, Vector3.ZERO, Props.plain(Color(0.98, 0.95, 0.88), 0.12))
	var iris: Color = [Color(0.3, 0.52, 0.66), Color(0.42, 0.56, 0.3), Color(0.55, 0.34, 0.18), Color(0.45, 0.36, 0.6)][index % 4]
	var gaze := Vector3(0.35, 1.0, 0.45 * sin(index * 2.1)).normalized() * RADIUS
	Props.ball(body, RADIUS * 0.62, gaze * 0.62, Props.plain(iris, 0.1))
	Props.ball(body, RADIUS * 0.36, gaze * 0.93, Props.plain(Color(0.04, 0.02, 0.04), 0.1))
	Props.ball(body, RADIUS * 0.12, gaze * 1.22 + Vector3(0.006, 0, 0.006), Props.plain(Color.WHITE, 0.1)).set_meta(&"no_ink", true)
	for side: float in [-1.0, 1.0]:
		Props.rod(body, Vector3(-0.03, -0.018 * side, 0.03 * side), Vector3(-0.012, 0.012, 0.045 * side), 0.0022, Props.plain(Color(0.8, 0.25, 0.25))).set_meta(&"no_ink", true)


## Un bonbon emballé : une boule colorée et deux papillotes.
func _make_candy(index: int) -> RigidBody3D:
	var candy := RigidBody3D.new()
	setup_solid(candy)
	candy.mass = 0.05
	candy.continuous_cd = true
	candy.linear_damp = 0.4
	candy.angular_damp = 2.5
	var surface := PhysicsMaterial.new()
	surface.bounce = 0.25
	surface.friction = 0.7
	candy.physics_material_override = surface
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = 0.13
	shape.shape = capsule
	shape.rotation_degrees.z = 90.0
	candy.add_child(shape)
	if eyes:
		_add_eye(candy, index)
		return candy
	if fingers:
		_add_finger(candy, index)
		return candy
	if teeth:
		_add_tooth(candy, index)
		return candy
	_add_sweet(candy, index)
	return candy


## Trois sortes de bonbons, tous de la même taille : papillote rayée, spirale, berlingot.
func _add_sweet(body: RigidBody3D, index: int) -> void:
	var palette: Array[Color] = DUSTY if place == &"garage" else COLORS
	var color: Color = palette[index % palette.size()]
	var shiny: Material = Props.plain(color, 0.22, 0.25 if place == &"garage" else 0.0)
	var cream: Material = Props.plain(Color(1.0, 0.96, 0.88), 0.3)
	match index % 3:
		0:
			Props.ball(body, RADIUS, Vector3.ZERO, shiny)
			Props.ring(body, RADIUS * 0.78, RADIUS * 1.06, Vector3.ZERO, cream).rotation.z = PI / 2.0
			for side: float in [-1.0, 1.0]:
				var fan: MeshInstance3D = Props.tube(body, 0.036, 0.006, 0.04, Vector3(0.056 * side, 0, 0), shiny, 7)
				fan.rotation.z = -PI / 2.0 * side
		1:
			Props.tube(body, RADIUS * 1.12, RADIUS * 1.12, 0.032, Vector3.ZERO, shiny, 20)
			for i: int in 3:  # la spirale, sur les deux faces
				Props.ring(body, 0.008 + 0.013 * i, 0.014 + 0.013 * i, Vector3(0.003 * (i % 2), 0, 0), cream).scale = Vector3(1, 6.0, 1)
		2:
			Props.ball(body, RADIUS, Vector3.ZERO, shiny, Vector3(1.35, 0.95, 0.95))
			for i: int in 3:
				Props.ring(body, RADIUS * 0.72, RADIUS * 1.02, Vector3(-0.03 + 0.03 * i, 0, 0), cream).rotation = Vector3(0, 0, PI / 2.0 + 0.25)
