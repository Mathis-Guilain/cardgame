class_name OpponentFigure
extends Node3D
## L'adversaire assis en face du joueur. Silhouettes PROVISOIRES faites de formes
## simples, en attendant les vrais dessins de Mathis : chaque `look` (EnemyPlan)
## donne un personnage. Affichage seulement.

## Là où regarde la caméra quand il parle, au-dessus de ses mains.
const FACE := Vector3(0, 1.3, 0)

## Personnages humains : couleurs, taille et accessoires.
const PEOPLE: Dictionary = {
	&"child": { "size": 0.82, "skin": Color(0.95, 0.76, 0.62), "shirt": Color(0.3, 0.62, 0.85), "hair": Color(0.5, 0.28, 0.12), "extra": "cap" },
	&"mother": { "size": 1.0, "skin": Color(0.9, 0.7, 0.56), "shirt": Color(0.75, 0.3, 0.45), "hair": Color(0.25, 0.13, 0.09), "extra": "bun" },
	&"collector": { "size": 1.0, "skin": Color(0.93, 0.78, 0.68), "shirt": Color(0.45, 0.5, 0.35), "hair": Color(0.55, 0.45, 0.35), "extra": "glasses" },
	&"old_man": { "size": 1.12, "skin": Color(0.8, 0.72, 0.64), "shirt": Color(0.16, 0.15, 0.2), "hair": Color(0.85, 0.85, 0.85), "extra": "hat" },
	&"neighbor": { "size": 1.02, "skin": Color(0.95, 0.72, 0.6), "shirt": Color(0.8, 0.75, 0.6), "hair": Color(0.4, 0.3, 0.22), "extra": "moustache" },
	&"mechanic": { "size": 1.05, "skin": Color(0.85, 0.65, 0.5), "shirt": Color(0.2, 0.32, 0.5), "hair": Color(0.12, 0.1, 0.1), "extra": "cap" },
	&"furious_mechanic": { "size": 1.12, "skin": Color(0.9, 0.36, 0.28), "shirt": Color(0.2, 0.32, 0.5), "hair": Color(0.12, 0.1, 0.1), "extra": "angry" },
}

var instant: bool = false
var look: StringName = &""

var _body: Node3D
var _tween: Tween


## Fait apparaître le personnage (`look` vide ou inconnu : personne).
func arrive(new_look: StringName) -> void:
	_stop()
	if _body != null:
		_body.queue_free()
	look = new_look
	_body = Node3D.new()
	add_child(_body)
	if PEOPLE.has(look):
		_build_person(PEOPLE[look])
	elif look == &"neighbor_and_cat":
		_build_person(PEOPLE[&"neighbor"])
		var cat := Node3D.new()
		cat.scale = Vector3.ONE * 0.42
		cat.position = Vector3(0.66, 0.98, 0.0)
		_body.add_child(cat)
		_build_cat(cat)
	elif look == &"cat":
		_build_cat(_body)
	elif look == &"car":
		_build_car()
		for part: Node3D in _body.get_children():
			part.position.y -= 0.4
	visible = _body.get_child_count() > 0
	if instant or not visible:
		return
	_body.position = Vector3(0, 0, -2.0)
	_tween = create_tween()
	_tween.tween_property(_body, "position", Vector3.ZERO, Tempo.of(0.5)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Il quitte la table.
func leave() -> void:
	_stop()
	if instant or not visible:
		visible = false
		return
	_tween = create_tween()
	_tween.tween_property(_body, "position", Vector3(0, -0.4, -4.0), Tempo.of(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


## Petits hochements pendant qu'il parle.
func talk(duration: float) -> void:
	if instant or not visible:
		return
	_stop()
	_body.position = Vector3.ZERO
	_tween = create_tween()
	for i: int in maxi(int(duration / 0.36), 1):
		_tween.tween_property(_body, "position:y", 0.05, 0.18).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _build_person(spec: Dictionary) -> void:
	var size: float = spec["size"]
	var skin: Color = spec["skin"]
	var shirt: Color = spec["shirt"]
	var hair: Color = spec["hair"]
	var extra: String = spec["extra"]
	var head := Vector3(0, 1.62 * size, 0.05)
	_ball(_body, Vector3(0, 0.4 * size, -0.05), Vector3(0.62, 0.95, 0.42) * size, shirt)
	_limb(_body, Vector3(0, 1.1 * size, 0), head, 0.13, skin)
	for side: float in [-1.0, 1.0]:
		var hand := Vector3(side * 0.62, 0.09, 0.78)
		_limb(_body, Vector3(side * 0.52, 1.0, 0) * size, Vector3(side * 0.82, 0.35, 0.3), 0.13, shirt)
		_limb(_body, Vector3(side * 0.82, 0.35, 0.3), hand, 0.11, shirt)
		_ball(_body, hand, Vector3(0.14, 0.09, 0.16), skin)
	_ball(_body, head, Vector3(0.4, 0.45, 0.38), skin)
	_ball(_body, head + Vector3(0, -0.02, 0.4), Vector3(0.07, 0.09, 0.08), skin.darkened(0.1))
	_eyes(_body, head + Vector3(0, 0.1, 0.33), 0.15, 0.085, look == &"old_man")
	# Bouche en trois morceaux : un sourire, ou une moue pour les fâchés.
	var smile: float = -1.0 if look in [&"old_man", &"furious_mechanic"] else 1.0
	_ball(_body, head + Vector3(0, -0.21, 0.335), Vector3(0.075, 0.017, 0.02), skin.darkened(0.6))
	for side: float in [-1.0, 1.0]:
		var corner: MeshInstance3D = _ball(_body, head + Vector3(side * 0.09, -0.21 + 0.016 * smile, 0.32), Vector3(0.045, 0.016, 0.02), skin.darkened(0.6))
		corner.rotation.z = side * smile * 0.6
		_ball(_body, head + Vector3(side * 0.4, 0.02, 0.0), Vector3(0.06, 0.1, 0.07), skin.darkened(0.06))
		_ball(_body, head + Vector3(side * 0.22, -0.07, 0.3), Vector3(0.07, 0.045, 0.03), skin.lerp(Color(0.95, 0.35, 0.3), 0.35))
		_ball(_body, Vector3(side * 0.5, 0.98, 0) * size, Vector3(0.17, 0.17, 0.17) * size, shirt)
		if extra != "angry":
			var brow: MeshInstance3D = _box(_body, head + Vector3(side * 0.16, 0.235, 0.345), Vector3(0.15, 0.028, 0.04), hair)
			brow.rotation.z = -side * 0.12
	# Col et boutons.
	_cylinder(_body, Vector3(0, 1.22 * size, 0), 0.2 * size, 0.09, shirt.lightened(0.3))
	for i: int in 3:
		_ball(_body, Vector3(0, (1.0 - 0.2 * i) * size, (0.3 + 0.045 * i) * size), Vector3.ONE * 0.028, shirt.lightened(0.5))
	if extra != "cap" and extra != "hat":
		_ball(_body, head + Vector3(0, 0.16, -0.08), Vector3(0.43, 0.4, 0.38), hair)
	match extra:
		"cap":
			_ball(_body, head + Vector3(0, 0.26, -0.03), Vector3(0.43, 0.29, 0.42), shirt.darkened(0.25))
			_box(_body, head + Vector3(0, 0.33, 0.44), Vector3(0.5, 0.045, 0.28), shirt.darkened(0.35))
		"bun":
			_ball(_body, head + Vector3(0, 0.62, -0.1), Vector3(0.2, 0.18, 0.2), hair)
		"glasses":
			for side: float in [-1.0, 1.0]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.105
				rim.outer_radius = 0.135
				var node: MeshInstance3D = _add(_body, rim, head + Vector3(side * 0.15, 0.1, 0.42), Color(0.1, 0.1, 0.1))
				node.rotation_degrees.x = 90.0
			_box(_body, head + Vector3(0, 0.1, 0.42), Vector3(0.07, 0.025, 0.02), Color(0.1, 0.1, 0.1))
		"hat":
			_cylinder(_body, head + Vector3(0, 0.27, 0), 0.66, 0.05, Color(0.1, 0.09, 0.12))
			_cylinder(_body, head + Vector3(0, 0.48, 0), 0.38, 0.42, Color(0.12, 0.11, 0.15))
			_ball(_body, head + Vector3(0, -0.36, 0.2), Vector3(0.26, 0.3, 0.18), hair)
			_ball(_body, head + Vector3(0, -0.13, 0.37), Vector3(0.2, 0.05, 0.06), hair)
		"moustache":
			for side: float in [-1.0, 1.0]:
				_ball(_body, head + Vector3(side * 0.1, -0.13, 0.38), Vector3(0.12, 0.05, 0.05), hair)
		"angry":
			for side: float in [-1.0, 1.0]:
				var brow: MeshInstance3D = _box(_body, head + Vector3(side * 0.16, 0.24, 0.4), Vector3(0.22, 0.05, 0.05), hair)
				brow.rotation.z = side * 0.5
				_ball(_body, head + Vector3(side * 0.42, 0.42, 0), Vector3(0.11, 0.11, 0.11), Color(0.9, 0.9, 0.92))


func _build_cat(parent: Node3D) -> void:
	var fur := Color(0.9, 0.52, 0.2)
	var head := Vector3(0, 1.15, 0.2)
	_ball(parent, Vector3(0, 0.25, -0.1), Vector3(0.55, 0.8, 0.5), fur)
	_ball(parent, head, Vector3(0.52, 0.44, 0.42), fur)
	_ball(parent, head + Vector3(0, -0.14, 0.34), Vector3(0.2, 0.13, 0.14), Color(1.0, 0.92, 0.82))
	_ball(parent, head + Vector3(0, -0.06, 0.47), Vector3(0.05, 0.035, 0.03), Color(0.85, 0.4, 0.45))
	_eyes(parent, head + Vector3(0, 0.08, 0.35), 0.2, 0.1, false)
	for side: float in [-1.0, 1.0]:
		var ear := CylinderMesh.new()
		ear.top_radius = 0.0
		ear.bottom_radius = 0.17
		ear.height = 0.34
		_add(parent, ear, head + Vector3(side * 0.32, 0.45, 0), fur.darkened(0.1)).rotation.z = -side * 0.3
		_limb(parent, Vector3(side * 0.3, 0.45, 0.2), Vector3(side * 0.34, 0.1, 0.75), 0.12, fur)
		_ball(parent, Vector3(side * 0.34, 0.09, 0.8), Vector3(0.15, 0.09, 0.17), Color(1.0, 0.92, 0.82))
		for i: int in 3:
			_limb(parent, head + Vector3(side * 0.16, -0.12, 0.42), head + Vector3(side * 0.62, -0.18 + 0.09 * i, 0.4), 0.008, Color.WHITE)
	_limb(parent, Vector3(0.45, 0.3, -0.3), Vector3(0.95, 1.2, -0.3), 0.09, fur.darkened(0.1))


## La voiture : ses phares font les yeux, sa calandre la bouche.
func _build_car() -> void:
	var paint := Color(0.55, 0.14, 0.12)
	_box(_body, Vector3(0, 0.75, -0.6), Vector3(2.9, 0.8, 1.6), paint)
	_box(_body, Vector3(0, 1.45, -0.9), Vector3(2.2, 0.7, 1.0), paint.darkened(0.15))
	_box(_body, Vector3(0, 1.45, -0.39), Vector3(1.95, 0.5, 0.03), Color(0.1, 0.13, 0.17))
	_box(_body, Vector3(0, 0.38, 0.26), Vector3(3.0, 0.16, 0.16), Color(0.6, 0.6, 0.62))
	for i: int in 7:
		_box(_body, Vector3((i - 3) * 0.16, 0.7, 0.21), Vector3(0.09, 0.3, 0.04), Color(0.08, 0.08, 0.09))
	_box(_body, Vector3(0, 0.4, 0.36), Vector3(0.6, 0.18, 0.02), Color(0.92, 0.9, 0.8))
	for side: float in [-1.0, 1.0]:
		var lamp: MeshInstance3D = _ball(_body, Vector3(side * 1.02, 0.8, 0.2), Vector3(0.24, 0.24, 0.1), Color(1.0, 0.9, 0.55))
		var glow := lamp.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.85, 0.45)
		glow.emission_energy_multiplier = 1.8
		_box(_body, Vector3(side * 1.02, 1.06, 0.24), Vector3(0.6, 0.07, 0.06), paint.darkened(0.4)).rotation.z = side * 0.25


func _eyes(parent: Node3D, center: Vector3, gap: float, size: float, closed: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = center + Vector3(side * gap, 0, 0)
		if closed:
			_box(parent, at + Vector3(0, 0, 0.03), Vector3(size * 1.7, 0.022, 0.03), Color(0.2, 0.15, 0.13))
			continue
		_ball(parent, at, Vector3.ONE * size, Color.WHITE)
		_ball(parent, at + Vector3(0, -size * 0.15, size * 0.72), Vector3.ONE * size * 0.45, Color(0.06, 0.05, 0.05))


func _ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node: MeshInstance3D = _add(parent, mesh, at, color)
	node.scale = size
	return node


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, at, color)


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _add(parent, mesh, at, color)


## Un bras, une patte, une moustache : un cylindre de `from` à `to`.
func _limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var node: MeshInstance3D = _cylinder(parent, (from + to) / 2.0, radius, from.distance_to(to), color)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node
