class_name DrawingSheet
extends Node3D
## Une feuille sur la table pour dessiner l'image d'une carte créée : on dessine à la
## souris, avec des pots de couleur, trois tailles de pinceau et une gomme.
## Affichage seulement ; `texture` est mise à jour en direct.

const PIXELS := Vector2i(300, 200)
const SIZE := Vector2(1.5, 1.0)
const PAPER := Color(0.98, 0.95, 0.87)
const COLORS: Array[Color] = [
	Color("2b1b1e"), Color("e2483f"), Color("f28a35"), Color("f7d154"), Color("7fbf4d"),
	Color("3f8fc4"), Color("8a4fa0"), Color("f7a8c4"), Color("9a5f38"), Color("fffdf6"),
]
const BRUSHES: Array[int] = [2, 5, 11]

var image: Image
var texture: ImageTexture
## Vrai si le joueur a dessiné quelque chose.
var touched: bool = false
var color: Color = COLORS[0]
var brush: int = BRUSHES[1]

var _last := Vector2(-1, -1)
var _pots: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _dirty: bool = false


func _init() -> void:
	visible = false
	image = Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGBA8)
	image.fill(PAPER)
	texture = ImageTexture.create_from_image(image)
	Props.box(self, Vector3(SIZE.x + 0.12, 0.03, SIZE.y + 0.12), Vector3(0, 0.015, 0), Props.wood(Color(0.46, 0.3, 0.18), 0.3))
	var sheet: MeshInstance3D = Props.decal(self, texture, SIZE, Vector3(0, 0.034, 0))
	(sheet.mesh.surface_get_material(0) as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	var area: Area3D = _click_area(self, Vector3(0, 0.02, 0), Vector3(SIZE.x, 0.03, SIZE.y))
	area.input_event.connect(_on_sheet_input)
	area.mouse_exited.connect(func() -> void: _last = Vector2(-1, -1))
	for i: int in COLORS.size():
		_build_pot(i)
	for i: int in BRUSHES.size():
		_build_brush(i)
	var clear_button := TableButton.new("Effacer", Vector2(0.44, 0.2), Color(0.5, 0.44, 0.4))
	clear_button.position = Vector3(1.12, 0, 0.42)
	clear_button.pressed.connect(clear)
	add_child(clear_button)
	_refresh()


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		texture.update(image)


func clear() -> void:
	image.fill(PAPER)
	touched = false
	_last = Vector2(-1, -1)
	_dirty = true


## Le dessin terminé, ou null si le joueur n'a rien dessiné.
func result() -> Texture2D:
	return Drawing.from_image(image) if touched else null


## Trace un trait entre deux points de l'image (en pixels).
func stroke(from: Vector2, to: Vector2) -> void:
	touched = true
	_dirty = true
	var steps: int = maxi(int(from.distance_to(to) / maxf(brush * 0.5, 1.0)), 1)
	for i: int in steps + 1:
		var at: Vector2 = from.lerp(to, i / float(steps))
		for y: int in range(-brush, brush + 1):
			var half: int = int(sqrt(brush * brush - y * y))
			var row := Rect2i(int(at.x) - half, int(at.y) + y, half * 2 + 1, 1).intersection(Rect2i(Vector2i.ZERO, PIXELS))
			if row.has_area():
				image.fill_rect(row, color)


func _on_sheet_input(_cam: Node, event: InputEvent, at: Vector3, _n: Vector3, _i: int) -> void:
	if not is_visible_in_tree():
		return
	var local: Vector3 = to_local(at)
	var pixel := Vector2(local.x / SIZE.x + 0.5, local.z / SIZE.y + 0.5) * Vector2(PIXELS)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			Sounds.play(&"pencil", 0.0, 0.15)
			stroke(pixel, pixel)
			_last = pixel
		else:
			_last = Vector2(-1, -1)
		return
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		_last = Vector2(-1, -1)
		return
	stroke(_last if _last.x >= 0.0 else pixel, pixel)
	_last = pixel


func _build_pot(index: int) -> void:
	var at := Vector3(-1.2 + 0.24 * (index % 2), 0, -0.44 + 0.22 * (index / 2))
	Props.tube(self, 0.095, 0.085, 0.08, at + Vector3(0, 0.04, 0), Props.plain(Color(0.86, 0.83, 0.78), 0.4))
	var paint: MeshInstance3D = Props.tube(self, 0.08, 0.08, 0.01, at + Vector3(0, 0.08, 0), Props.plain(COLORS[index], 0.35))
	_pots.append(paint)
	_on_click(_click_area(self, at + Vector3(0, 0.06, 0), Vector3(0.21, 0.12, 0.21)), func() -> void: color = COLORS[index])


func _build_brush(index: int) -> void:
	var at := Vector3(0.98 + 0.2 * index, 0, -0.36)
	Props.tube(self, 0.09, 0.09, 0.02, at + Vector3(0, 0.01, 0), Props.plain(Color(0.9, 0.85, 0.75)))
	var size: float = [0.018, 0.036, 0.062][index]
	_dots.append(Props.tube(self, size, size, 0.012, at + Vector3(0, 0.025, 0), Props.plain(COLORS[0])))
	_on_click(_click_area(self, at + Vector3(0, 0.03, 0), Vector3(0.19, 0.08, 0.19)), func() -> void: brush = BRUSHES[index])


func _on_click(area: Area3D, action: Callable) -> void:
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_visible_in_tree():
			action.call()
			Sounds.play(&"button")
			_refresh())


## Le pot choisi se soulève ; les pastilles de taille prennent sa couleur.
func _refresh() -> void:
	for i: int in _pots.size():
		var chosen: bool = COLORS[i] == color
		_pots[i].position.y = 0.13 if chosen else 0.08
		_pots[i].scale = Vector3.ONE * (1.2 if chosen else 1.0)
	for i: int in _dots.size():
		(_dots[i].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = color
		_dots[i].position.y = 0.06 if BRUSHES[i] == brush else 0.025


func _click_area(parent: Node3D, at: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.position = at
	area.add_child(shape)
	parent.add_child(area)
	return area


## Rangée, la feuille ne doit pas prendre les clics de ce qu'il y a dessous.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		for area: Node in find_children("*", "Area3D", false, false):
			(area as Area3D).input_ray_pickable = is_visible_in_tree()
