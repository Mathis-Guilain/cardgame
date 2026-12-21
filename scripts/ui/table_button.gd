class_name TableButton
extends Node3D
## Bouton posé sur la table : une plaque colorée avec un texte, qui s'enfonce au clic.
## Invisible ou éteint, il ne réagit pas et ne bloque pas les clics sur ce qu'il y a derrière.

signal pressed()

const HEIGHT: float = 0.07

var enabled: bool = true
var instant: bool = false

var _cap: MeshInstance3D
var _label: Label3D
var _material: StandardMaterial3D
var _area: Area3D
var _color: Color
var _hovered: bool = false
var _tween: Tween


func _init(text: String, size: Vector2, color: Color) -> void:
	_color = color
	var base := MeshInstance3D.new()
	base.mesh = _box_mesh(Vector3(size.x + 0.07, 0.03, size.y + 0.07), Color(0.14, 0.1, 0.08))
	base.position.y = 0.015
	add_child(base)
	_cap = MeshInstance3D.new()
	_cap.mesh = _box_mesh(Vector3(size.x, HEIGHT, size.y), color)
	_material = _cap.mesh.surface_get_material(0)
	_cap.position.y = 0.03 + HEIGHT / 2.0
	add_child(_cap)
	_label = Label3D.new()
	_label.text = text
	_label.font_size = 64
	_label.font = Style.title_font()
	# Le texte rétrécit s'il est plus large que le bouton.
	var width: float = Style.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x + 24.0
	_label.pixel_size = minf(0.0024, size.x * 0.94 / width)
	_label.outline_size = 12
	_label.outline_modulate = Color(0.12, 0.08, 0.05)
	_label.rotation_degrees = Vector3(-90, 0, 0)
	_label.position.y = HEIGHT / 2.0 + 0.004
	_cap.add_child(_label)

	_area = Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.07, HEIGHT + 0.05, size.y + 0.07)
	shape.shape = box
	_area.position.y = box.size.y / 2.0
	_area.add_child(shape)
	add_child(_area)
	_area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			press())
	_area.mouse_entered.connect(func() -> void:
		_hovered = true
		_refresh())
	_area.mouse_exited.connect(func() -> void:
		_hovered = false
		_refresh())
	_refresh()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE) and _area != null:
		_area.input_ray_pickable = is_visible_in_tree()


func press() -> void:
	if not enabled or not is_visible_in_tree():
		return
	if not instant:
		Sounds.play(&"button")
		if _tween != null:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(_cap, "position:y", 0.03 + HEIGHT / 2.0 - 0.045, 0.06)
		_tween.tween_property(_cap, "position:y", 0.03 + HEIGHT / 2.0, 0.12)
	pressed.emit()


func set_enabled(value: bool) -> void:
	enabled = value
	_refresh()


## Change la couleur (ex. doré quand le choix est retenu).
func set_color(color: Color) -> void:
	_color = color
	_refresh()


func _refresh() -> void:
	var color: Color = _color if enabled else _color.darkened(0.6).lerp(Color(0.2, 0.19, 0.18), 0.6)
	_material.albedo_color = color.lightened(0.25) if enabled and _hovered else color
	_label.modulate = Color.WHITE if enabled else Color(0.6, 0.57, 0.53)


func _box_mesh(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh
