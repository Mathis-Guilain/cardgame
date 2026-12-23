class_name CardFlock
extends Node3D
## Des cartes qui battent des ailes, pliées en deux comme des oiseaux de papier. À la fin,
## quand l'enfant est libre, elles suivent la caméra de salle en salle, puis sortent du
## garage et s'envolent. Affichage seulement.

const SIZE := Vector2(0.36, 0.5)

var _birds: Array[Node3D] = []
var _time: float = 0.0
## Vrai : elles sont dehors et montent vers le ciel ; `_door` : d'où elles sortent.
var _released: bool = false
var _door: Vector3


## Une carte de plus dans le vol, avec son dessin.
func add_bird(texture: Texture2D) -> void:
	var bird := Node3D.new()
	add_child(bird)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.78, 0.62)
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var picture: StandardMaterial3D = paper.duplicate()
	picture.albedo_color = Color.WHITE
	picture.albedo_texture = texture
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		bird.add_child(wing)
		_panel(wing, side, SIZE, 0.0, paper)
		if texture != null:
			_panel(wing, side, Vector2(SIZE.x * 0.86, SIZE.y * 0.5), 0.004, picture)
	bird.scale = Vector3.ONE * 0.01
	bird.set_meta(&"born", _time)
	_birds.append(bird)


## Une moitié de rectangle, du pli vers le bord.
func _panel(wing: Node3D, side: float, size: Vector2, height: float, look: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge: float = side * size.x / 2.0
	var corners: Array[Vector2] = [Vector2(0, -1), Vector2(edge, -1), Vector2(edge, 1), Vector2(0, 1)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(Vector2(0.5 + corners[k].x / size.x, 0.5 + corners[k].y * 0.5))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(corners[k].x, height, corners[k].y * size.y / 2.0))
	tool.set_material(look)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(node)


func amount() -> int:
	return _birds.size()


## Elles sortent par la porte `door` (dans le repère de la table), l'une après l'autre.
func release(door: Vector3) -> void:
	_released = true
	_door = door
	_time = 0.0
	for bird: Node3D in _birds:
		bird.visible = false


func _process(delta: float) -> void:
	_time += delta
	for i: int in _birds.size():
		var bird: Node3D = _birds[i]
		var flap: float = 0.25 + 0.75 * sin(_time * (10.0 + i % 4) + i * 1.7)
		for k: int in 2:
			(bird.get_child(k) as Node3D).rotation.z = flap * (-1.0 if k == 0 else 1.0)
		if _released:
			_fly_out(bird, i)
		else:  # autour de l'image, jamais au milieu
			var born: float = smoothstep(0.0, 0.7, _time - float(bird.get_meta(&"born")))
			var angle: float = i * 2.4 + 0.35 * sin(_time * 0.9 + i)
			bird.position = Vector3(cos(angle) * 1.25, sin(angle) * 0.62 + 0.05 * sin(_time * 3.0 + i), -1.75 - 0.12 * (i % 4))
			bird.scale = Vector3.ONE * maxf(0.42 * born, 0.01)
			bird.rotation = Vector3(0.9, 0.35 * sin(_time * 1.3 + i), 0.3 * cos(angle))


func _fly_out(bird: Node3D, i: int) -> void:
	var at: float = (_time - 0.9 - 0.13 * i) / 6.0
	bird.visible = at > 0.0 and at < 1.0
	if not bird.visible:
		return
	var side: float = sin(i * 2.4)
	var over := Vector3(side * 2.6, 1.4 + 0.25 * (i % 4), -2.6)
	var sky := Vector3(4.5 + side * 5.0, 13.0 + (i % 5), -24.0)
	var here: Vector3 = _door.lerp(over, at).lerp(over.lerp(sky, at), at)
	var next: Vector3 = _door.lerp(over, at + 0.02).lerp(over.lerp(sky, at + 0.02), at + 0.02)
	bird.position = here + Vector3(0.25 * sin(_time * 2.0 + i), 0.18 * sin(_time * 3.1 + i), 0)
	bird.scale = Vector3.ONE * lerpf(0.8, 1.2, at)
	if not here.is_equal_approx(next):
		bird.transform.basis = Basis.looking_at(next - here, Vector3.UP).scaled(bird.scale)
