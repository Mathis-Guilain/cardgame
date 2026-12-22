class_name Candies
extends Node3D
## Les bonbons de la balance : un par point marqué, avec une vraie physique. Ils
## tombent dans les plateaux, s'entassent, et ceux qui débordent roulent sur la table.
## Affichage seulement : un bonbon tombé à côté ne change pas le score (moteur : Balance).

## Couche de collision réservée aux bonbons : ils ignorent les cartes et la souris.
const LAYER: int = 2
const RADIUS: float = 0.042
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
static func add_box(body: CollisionObject3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)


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


## Un bonbon emballé : une boule colorée et deux papillotes.
func _make_candy(index: int) -> RigidBody3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[index % COLORS.size()]
	material.roughness = 0.35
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
	if teeth:
		_add_tooth(candy, index)
		return candy
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.material = material
	ball.mesh = sphere
	candy.add_child(ball)
	for side_sign: float in [-1.0, 1.0]:
		var wrap := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.03
		cone.height = 0.05
		cone.material = material
		wrap.mesh = cone
		wrap.rotation_degrees.z = -90.0 * side_sign
		wrap.position = Vector3(0.055 * side_sign, 0, 0)
		candy.add_child(wrap)
	return candy
