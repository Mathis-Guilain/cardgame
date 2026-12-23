class_name Sketch
extends RefCounted
## Un dessin au crayon posé dans l'espace : des traits qui dépassent un peu, repassés deux
## fois, et des touches de couleur. Tout tient dans un seul maillage (voir pencil.gdshader).
## Les traits se dessinent dans l'ordre où on les ajoute.

const PENCIL := Color(0.27, 0.29, 0.36)

var _tool := SurfaceTool.new()
var _dice := RandomNumberGenerator.new()
var _eye: Vector3
var _strokes: Array[Dictionary] = []


## `eye` : d'où on regarde, dans le repère du dessin (les traits lui font face).
func _init(eye: Vector3, seed_of: int) -> void:
	_eye = eye
	_dice.seed = seed_of


## Un trait de `a` à `b`, repassé. `thick` = 1 : trait normal.
func line(a: Vector3, b: Vector3, thick: float = 1.0, color: Color = PENCIL) -> void:
	var over: Vector3 = (b - a).normalized() * minf(0.09, a.distance_to(b) * 0.08)
	for i: int in 2:
		var off := Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), 0) * 0.028 * float(i)
		_stroke([a - over * _dice.randf() + off, a.lerp(b, 0.35) + _shake(a, b), a.lerp(b, 0.7) - _shake(a, b), b + over * _dice.randf() - off] as Array[Vector3], thick * (1.0 if i == 0 else 0.55), color)


## Un trait à main levée, d'un point au suivant.
func path(points: Array[Vector3], thick: float = 1.0, color: Color = PENCIL) -> void:
	_stroke(points, thick, color)


func loop(center: Vector3, across: Vector3, up: Vector3, thick: float = 1.0, color: Color = PENCIL) -> void:
	for turn: int in 2:
		var points: Array[Vector3] = []
		var start: float = _dice.randf() * TAU
		for i: int in 26:
			var angle: float = start + TAU * 1.06 * i / 25.0
			points.append(center + across * cos(angle) * (1.0 + 0.02 * turn) + up * sin(angle) * (1.0 - 0.02 * turn))
		_stroke(points, thick * (1.0 if turn == 0 else 0.5), color)


func rect(center: Vector3, size: Vector2, thick: float = 1.0, color: Color = PENCIL) -> void:
	var half := Vector3(size.x, size.y, 0) / 2.0
	var corners: Array[Vector3] = [center + Vector3(-half.x, -half.y, 0), center + Vector3(-half.x, half.y, 0), center + Vector3(half.x, half.y, 0), center + Vector3(half.x, -half.y, 0)]
	for i: int in 4:
		line(corners[i], corners[(i + 1) % 4], thick, color)


## Les douze arêtes d'une boîte ; celles du fond sont plus légères.
func box(center: Vector3, size: Vector3, thick: float = 1.0) -> void:
	rect(center - Vector3(0, 0, size.z / 2.0), Vector2(size.x, size.y), thick * 0.5)
	rect(center + Vector3(0, 0, size.z / 2.0), Vector2(size.x, size.y), thick)
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			line(center + Vector3(x * size.x, y * size.y, -size.z / 2.0), center + Vector3(x * size.x, y * size.y, size.z / 2.0), thick * 0.75)


## Des hachures, d'un seul mouvement du poignet.
func hatch(center: Vector3, size: Vector2, gap: float = 0.16, thick: float = 0.5, color: Color = PENCIL) -> void:
	var points: Array[Vector3] = []
	var amount: int = int(size.x / gap)
	for i: int in amount + 1:
		var x: float = -size.x / 2.0 + i * gap
		points.append(center + Vector3(x, -size.y / 2.0 * _dice.randf_range(0.8, 1.0), 0))
		points.append(center + Vector3(x + gap * 1.6, size.y / 2.0 * _dice.randf_range(0.8, 1.0), 0))
	_stroke(points, thick, color)


## Une touche de couleur, posée un peu à côté des traits.
func wash(center: Vector3, size: Vector2, color: Color) -> void:
	var half := Vector3(size.x, size.y, 0) / 2.0
	var at: Vector3 = center + Vector3(0.1, -0.06, -0.02)
	_strokes.append({"wash": [at + Vector3(-half.x, -half.y, 0), at + Vector3(half.x, -half.y, 0), at + Vector3(half.x, half.y, 0), at + Vector3(-half.x, half.y, 0)], "color": color})


## Le dessin fini, posé dans `parent`.
func finish(parent: Node3D, title: String) -> MeshInstance3D:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in _strokes.size():
		var color: Color = _strokes[i]["color"]
		color.a = float(i) / _strokes.size()
		_tool.set_color(color)
		if _strokes[i].has("wash"):
			_tool.set_uv2(Vector2(1, 0))
			var corners: Array = _strokes[i]["wash"]
			for k: int in [0, 1, 2, 0, 2, 3]:
				_tool.set_uv(Vector2(1.0 if k in [1, 2] else 0.0, 1.0 if k >= 2 else 0.0))
				_tool.add_vertex(corners[k])
		else:
			_tool.set_uv2(Vector2.ZERO)
			_ribbon(_strokes[i]["points"], _strokes[i]["thick"])
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/shaders/pencil.gdshader")
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = _tool.commit()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(&"sketches")
	parent.add_child(node)
	return node


func _shake(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), 0) * minf(0.035, a.distance_to(b) * 0.012)


func _stroke(points: Array[Vector3], thick: float, color: Color) -> void:
	_strokes.append({"points": points, "thick": thick, "color": color})


func _ribbon(points: Array[Vector3], thick: float) -> void:
	var last: int = points.size() - 1
	var sides: Array[Vector3] = []
	for i: int in points.size():
		var along: Vector3 = points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		var side: Vector3 = along.cross(_eye - points[i]).normalized()
		sides.append(side * 0.024 * thick * (0.55 if i in [0, last] else 1.0))
	for i: int in last:
		for corner: Array in [[i, 1.0], [i, -1.0], [i + 1, -1.0], [i, 1.0], [i + 1, -1.0], [i + 1, 1.0]]:
			_tool.set_uv(Vector2(float(corner[0]) / last, corner[1] * 0.5 + 0.5))
			_tool.add_vertex(points[corner[0]] + sides[corner[0]] * float(corner[1]))
