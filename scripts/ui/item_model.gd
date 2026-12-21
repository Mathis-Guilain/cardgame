class_name ItemModel
extends Node3D
## Un objet en 3D (ciseaux, sac poubelle, gros bonbon). Au survol, il se soulève et une
## étiquette dit ce qu'il fait. Affichage seulement : l'effet est dans scripts/items/.
## Un objet sans modèle ici est montré comme un petit paquet cadeau.

signal clicked(model: ItemModel)

var item: ItemData
var instant: bool = false
## Cadre de couleur sous l'objet (choisi, utilisable…).
var _halo: MeshInstance3D
var _body: Node3D
var _tag: Node3D
var _tween: Tween


func _init(data: ItemData) -> void:
	item = data
	_body = Node3D.new()
	add_child(_body)
	match item.id:
		&"scissors": _build_scissors()
		&"trash_bag": _build_bag()
		&"big_candy": _build_candy()
		_: _build_gift()
	_halo = Props.tube(self, 0.29, 0.29, 0.004, Vector3(0, 0.004, 0), Props.glowing(Color(1.0, 0.8, 0.3), 1.2), 28)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.visible = false
	_build_tag()
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.52, 0.3, 0.52)
	shape.shape = box
	area.position.y = 0.15
	area.add_child(shape)
	area.mouse_entered.connect(_hover.bind(true))
	area.mouse_exited.connect(_hover.bind(false))
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_visible_in_tree():
			clicked.emit(self))
	add_child(area)


func set_halo(shown: bool) -> void:
	_halo.visible = shown


## Refus : l'objet se secoue.
func refuse() -> void:
	if instant:
		return
	var tween: Tween = create_tween()
	for angle: float in [0.3, -0.25, 0.15, 0.0]:
		tween.tween_property(_body, "rotation:z", angle, 0.06)


## L'objet vole vers `target`, grossit et disparaît.
func fly_to(target: Vector3, on_arrival: Callable = Callable()) -> void:
	_tag.visible = false
	set_halo(false)
	if instant:
		if on_arrival.is_valid():
			on_arrival.call()
		queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", (position + target) / 2.0 + Vector3(0, 0.9, 0), Tempo.of(0.22)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "scale", Vector3.ONE * 1.6, Tempo.of(0.22))
	tween.tween_property(self, "position", target + Vector3(0, 0.12, 0), Tempo.of(0.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if on_arrival.is_valid():
		tween.tween_callback(on_arrival)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, Tempo.of(0.16))
	tween.tween_callback(queue_free)


func _hover(is_over: bool) -> void:
	_tag.visible = is_over and is_visible_in_tree()
	if instant or not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_body, "position:y", 0.12 if is_over else 0.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_body, "scale", Vector3.ONE * (1.15 if is_over else 1.0), 0.15)


## L'étiquette de l'objet, toujours tournée vers la caméra et devant tout le reste.
func _build_tag() -> void:
	_tag = Node3D.new()
	_tag.visible = false
	add_child(_tag)
	for line: Array in [[item.display_name, 40, 0.0, Color(1.0, 0.86, 0.4), true], [item.description, 27, -26.0, Color.WHITE, false]]:
		var text := Label3D.new()
		text.text = line[0]
		text.font = Style.title_font() if line[4] else Style.body_font()
		text.font_size = line[1]
		text.pixel_size = 0.0036
		text.outline_size = 14
		text.outline_modulate = Color(0.08, 0.04, 0.04)
		text.modulate = line[3]
		text.width = 330.0
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if line[4] else VERTICAL_ALIGNMENT_TOP
		text.offset = Vector2(0, line[2])
		text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		text.no_depth_test = true
		text.render_priority = 20
		text.outline_render_priority = 19
		text.position = Vector3(0, 0.62, -0.35)
		_tag.add_child(text)


func _build_scissors() -> void:
	var steel: Material = Props.plain(Color(0.78, 0.82, 0.86), 0.25, 0.75)
	var grip: Material = Props.plain(Color(0.85, 0.2, 0.18), 0.5)
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position.y = 0.04 + 0.012 * side
		half.rotation.y = side * 0.24
		_body.add_child(half)
		var blade := PrismMesh.new()
		blade.size = Vector3(0.075, 0.34, 0.018)
		Props.add(half, blade, Vector3(0, 0, -0.16), steel).rotation.x = -PI / 2.0
		Props.rod(half, Vector3.ZERO, Vector3(0, 0, 0.09), 0.02, grip)
		Props.ring(half, 0.045, 0.08, Vector3(side * 0.025, 0, 0.16), grip)
	Props.tube(_body, 0.022, 0.022, 0.05, Vector3(0, 0.045, 0), Props.plain(Color(0.9, 0.7, 0.3), 0.3, 0.6))


func _build_bag() -> void:
	var plastic: Material = Props.plain(Color(0.3, 0.37, 0.33), 0.3)
	Props.ball(_body, 0.22, Vector3(0, 0.16, 0), plastic, Vector3(1.0, 0.8, 0.95))
	for i: int in 5:
		Props.ball(_body, 0.09, Vector3(0.15 * cos(i * 1.26), 0.12, 0.15 * sin(i * 1.26)), plastic)
	Props.tube(_body, 0.11, 0.035, 0.12, Vector3(0, 0.39, 0), plastic, 9)
	Props.ring(_body, 0.03, 0.062, Vector3(0, 0.335, 0), Props.plain(Color(0.9, 0.25, 0.2), 0.5))


func _build_candy() -> void:
	var pink: Material = Props.plain(Color(1.0, 0.4, 0.62), 0.2)
	var cream: Material = Props.plain(Color(1.0, 0.93, 0.86), 0.25)
	Props.ball(_body, 0.17, Vector3(0, 0.17, 0), pink)
	for x: float in [-0.08, 0.0, 0.08]:
		var stripe: MeshInstance3D = Props.ring(_body, sqrt(0.0289 - x * x) - 0.012, sqrt(0.0289 - x * x) + 0.006, Vector3(x, 0.17, 0), cream)
		stripe.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var wrap: MeshInstance3D = Props.tube(_body, 0.0, 0.11, 0.15, Vector3(side * 0.21, 0.17, 0), pink, 8)
		wrap.rotation.z = side * PI / 2.0


func _build_gift() -> void:
	Props.box(_body, Vector3(0.32, 0.26, 0.32), Vector3(0, 0.13, 0), Props.plain(Color(0.35, 0.5, 0.8)))
	Props.box(_body, Vector3(0.07, 0.27, 0.33), Vector3(0, 0.13, 0), Props.plain(Color(0.95, 0.8, 0.35)))
