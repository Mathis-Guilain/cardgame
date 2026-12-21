class_name PathChoice
extends Node3D
## Choix entre les deux événements : un chemin qui se sépare, avec l'objet de chaque
## événement au bout (stand, coffre, autel, établi). Aucun texte.
## Affichage seulement : ZoneRun décide ce qui est proposé, combat_table.gd bouge la caméra.

signal chosen(event_type: int)

## Point de vue de la caméra (dans le repère de cette scène).
const EYE := Vector3(0, 2.3, 3.4)
const LOOK_AT := Vector3(0, 0.35, -3.2)
## Là où le chemin se sépare, et le bout du chemin de droite (x opposé à gauche).
const FORK := Vector3(0, 0, 0.6)
const PATH_END := Vector3(2.5, 0, -3.6)

const SKY_OUTDOOR := Color(0.24, 0.16, 0.25)
const SKY_INDOOR := Color(0.03, 0.03, 0.035)

## Ne réagit à la souris que quand la caméra est arrivée.
var active: bool = false:
	set(value):
		active = value
		_refresh_lit()

## Chemin sous la souris (-1 = aucun).
var hovered: int = -1

var _decor: Node3D
var _choices: Array[int] = []
var _path_materials: Array[StandardMaterial3D] = []
var _spots: Array[SpotLight3D] = []
var _path_color: Color


## `props` : pour chaque type d'événement, l'objet à montrer (cette scène le garde).
func open(choices: Array[int], props: Dictionary, outdoor: bool) -> void:
	close()
	_choices = choices.duplicate()
	_decor = Node3D.new()
	add_child(_decor)
	_path_color = Color(0.62, 0.5, 0.33) if outdoor else Color(0.33, 0.33, 0.35)
	_add_box(Vector3(40, 0.1, 40), Vector3(0, -0.06, -6), Color(0.2, 0.33, 0.16) if outdoor else Color(0.13, 0.13, 0.14))
	_add_box(Vector3(1.0, 0.02, 6.0), FORK + Vector3(0, 0.0, 2.9), _path_color)
	if outdoor:
		_build_garden()
	else:
		_build_corridor()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.85
	disc.bottom_radius = 0.85
	disc.height = 0.03
	disc.material = _material(_path_color)
	var plaza := MeshInstance3D.new()
	plaza.mesh = disc
	plaza.position = FORK + Vector3(0, 0.006, 0)
	_decor.add_child(plaza)
	_build_signpost()
	for i: int in _choices.size():
		_build_path(i, props[_choices[i]])
	visible = true


func close() -> void:
	visible = false
	_choices.clear()
	_path_materials.clear()
	_spots.clear()
	hovered = -1
	active = false
	if _decor != null:
		_decor.queue_free()
		_decor = null


func side_of(index: int) -> float:
	return -1.0 if index == 0 else 1.0


func event_at(index: int) -> int:
	return _choices[index]


## Bout du chemin n° `index`, dans le repère du monde.
func path_end(index: int) -> Vector3:
	return to_global(Vector3(side_of(index) * PATH_END.x, 0, PATH_END.z))


func pick(index: int) -> void:
	if not active or index >= _choices.size():
		return
	active = false
	chosen.emit(_choices[index])


func hover(index: int) -> void:
	hovered = index
	_refresh_lit()


func _refresh_lit() -> void:
	for i: int in _spots.size():
		var lit: bool = active and i == hovered
		_path_materials[i].albedo_color = _path_color.lightened(0.35) if lit else _path_color
		_path_materials[i].emission_energy_multiplier = 0.35 if lit else 0.0
		_spots[i].light_energy = 9.0 if lit else 2.5


func _build_path(index: int, prop: Node3D) -> void:
	var end := Vector3(side_of(index) * PATH_END.x, 0, PATH_END.z)
	var along: Vector3 = end - FORK
	var strip: MeshInstance3D = _add_box(Vector3(0.95, 0.02, along.length() - 0.5), (FORK + end) / 2.0 + along.normalized() * 0.25 + Vector3(0, 0.002, 0), _path_color)
	strip.rotation.y = atan2(along.x, along.z)
	var material := strip.mesh.surface_get_material(0) as StandardMaterial3D
	material.emission_enabled = true
	material.emission = Color(1.0, 0.8, 0.45)
	_path_materials.append(material)

	prop.position = end
	prop.rotation.y = -side_of(index) * 0.3
	_decor.add_child(prop)

	var spot := SpotLight3D.new()
	spot.position = end + Vector3(0, 3.6, 1.6)
	spot.light_color = Color(1.0, 0.85, 0.6)
	spot.spot_range = 7.0
	spot.spot_angle = 34.0
	spot.shadow_enabled = true
	_decor.add_child(spot)
	spot.basis = Basis.looking_at(end - spot.position)
	_spots.append(spot)
	_refresh_lit()

	# Toute la moitié de l'écran est cliquable.
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 2.6, 7.0)
	shape.shape = box
	area.position = Vector3(side_of(index) * 2.55, 1.2, -2.4)
	area.add_child(shape)
	area.mouse_entered.connect(hover.bind(index))
	area.mouse_exited.connect(func() -> void:
		if hovered == index:
			hover(-1))
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			pick(index))
	_decor.add_child(area)


## Poteau à deux flèches, sans rien d'écrit.
func _build_signpost() -> void:
	var wood := Color(0.42, 0.28, 0.16)
	_add_box(Vector3(0.09, 1.0, 0.09), Vector3(0, 0.5, -0.5), wood)
	for side: float in [-1.0, 1.0]:
		var plank: MeshInstance3D = _add_box(Vector3(0.55, 0.16, 0.04), Vector3(side * 0.25, 0.86 if side < 0 else 0.66, -0.44), wood.lightened(0.25))
		plank.rotation = Vector3(0, side * 0.35, -side * 0.08)
		var tip: MeshInstance3D = _add_box(Vector3(0.115, 0.115, 0.04), Vector3(side * 0.275, 0, 0), wood.lightened(0.25), plank)
		tip.rotation.z = PI / 4.0


## Zone 1 : dehors, à la tombée du soir. Des sapins et une petite barrière.
func _build_garden() -> void:
	var trees: Array[Vector3] = [
		Vector3(-5.2, 1.3, -4.6), Vector3(-6.4, 1.7, -7.2), Vector3(-3.6, 1.1, -7.6), Vector3(-1.2, 1.5, -6.4),
		Vector3(0.6, 1.8, -8.4), Vector3(1.4, 1.0, -6.2), Vector3(3.9, 1.6, -7.8), Vector3(5.4, 1.2, -5.0),
		Vector3(6.8, 1.8, -7.4), Vector3(-4.6, 1.0, -0.8), Vector3(4.8, 1.1, -1.2), Vector3(0.0, 0.8, -3.6),
	]
	for tree: Vector3 in trees:
		var tall: float = tree.y  # y sert de taille
		_add_box(Vector3(0.14, 0.4, 0.14), Vector3(tree.x, 0.2, tree.z), Color(0.3, 0.2, 0.12))
		for level: int in 3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = tall * (0.5 - 0.11 * level)
			cone.height = tall * 0.65
			cone.material = _material(Color(0.13, 0.28, 0.17).lightened(0.05 * level))
			var leaves := MeshInstance3D.new()
			leaves.mesh = cone
			leaves.position = Vector3(tree.x, 0.35 + tall * (0.32 + 0.36 * level), tree.z)
			_decor.add_child(leaves)
	for side: float in [-1.0, 1.0]:
		for i: int in 6:
			_add_box(Vector3(0.09, 0.5, 0.05), Vector3(side * (0.95 + 0.42 * i), 0.25, 1.3 - 0.05 * i), Color(0.85, 0.8, 0.7))
		_add_box(Vector3(2.4, 0.07, 0.04), Vector3(side * 2.0, 0.34, 1.18), Color(0.85, 0.8, 0.7))


## À partir de la zone 2 : un couloir sombre du garage, des étagères et des cartons.
func _build_corridor() -> void:
	var wall := Color(0.21, 0.2, 0.2)
	_add_box(Vector3(12, 5, 0.2), Vector3(0, 2.5, -6.4), wall)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.2, 5, 14), Vector3(side * 5.4, 2.5, 0), wall)
		for level: int in 3:
			_add_box(Vector3(0.7, 0.05, 3.6), Vector3(side * 4.95, 0.5 + 0.75 * level, -2.4), Color(0.36, 0.3, 0.24))
			for i: int in 4:
				var size: float = 0.26 + 0.07 * ((i * 3 + level * 2) % 4)
				_add_box(Vector3(size, size, size), Vector3(side * 4.85, 0.53 + 0.75 * level + size / 2.0, -3.7 + 0.85 * i),
					[Color(0.55, 0.4, 0.24), Color(0.4, 0.14, 0.12), Color(0.2, 0.3, 0.36)][(i + level) % 3])
	# Le mur du milieu, qui sépare les deux couloirs.
	_add_box(Vector3(0.9, 3.2, 3.4), Vector3(0, 1.6, -4.6), wall.lightened(0.05))


func _add_box(size: Vector3, at: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	(parent if parent != null else _decor).add_child(node)
	return node


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
