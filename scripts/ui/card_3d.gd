class_name Card3D
extends Node3D
## Une carte physique posée sur la table 3D (affichage seulement, aucune règle).
##
## Construite entièrement en code : un carton fin, des textes posés à plat
## dessus, un cadre de couleur pour la sélection et une zone cliquable.
## Les animations renvoient un Tween (ou null en mode instantané) pour que la
## table puisse attendre la fin d'une animation avant de jouer la suivante.

signal clicked(card_node: Card3D)
signal hovered(card_node: Card3D, is_over: bool)

const WIDTH: float = 0.64
const LENGTH: float = 0.9
const THICKNESS: float = 0.02

const COLOR_PLAYER := Color(0.93, 0.88, 0.76)
const COLOR_ENEMY := Color(0.86, 0.74, 0.70)
const COLOR_TRASH := Color(0.62, 0.58, 0.52)
const COLOR_WEAK := Color(0.72, 0.72, 0.78)
const COLOR_STRANGE := Color(0.2, 0.15, 0.22)
## Cadre violet autour des cartes étranges.
const COLOR_STRANGE_FRAME := Color(0.55, 0.2, 0.7)
const TEXT_DARK := Color(0.12, 0.1, 0.08)
const TEXT_LIGHT := Color(0.9, 0.85, 0.95)

## La carte du moteur que ce nœud représente.
var card: CardInstance
## Camp de la carte (Board.Side).
var side: int = Board.Side.PLAYER
## Vrai : pas d'animation (tests, démonstration), les changements sont immédiats.
var instant: bool = false

var _body: MeshInstance3D
var _frame: MeshInstance3D
var _name_label: Label3D
var _sigil_label: Label3D
var _stats_label: Label3D
var _state_label: Label3D
var _body_material: StandardMaterial3D
var _frame_material: StandardMaterial3D


func _init() -> void:
	_build()


## Remplit les textes de la carte. `attack` est l'attaque effective à afficher ;
## `health` permet d'afficher les PV d'un instant précis (-1 = PV actuels).
func show_card(card_instance: CardInstance, card_side: int, is_trash: bool, attack: int, health: int = -1) -> void:
	card = card_instance
	side = card_side
	_name_label.text = card.data.display_name
	var sigils: String = CardText.sigil_names(card.data)
	_sigil_label.text = sigils
	_stats_label.text = "ATK %d   PV %d" % [attack, card.health if health < 0 else health]
	var states: String = CardText.states(card)
	if card.data.sacrifice_cost > 0 and states == "":
		states = "Coût : %d" % card.data.sacrifice_cost
	_state_label.text = states
	_set_text_color(TEXT_LIGHT if card.data.is_strange else TEXT_DARK)
	if is_trash:
		_body_material.albedo_color = COLOR_TRASH
	elif card.data.is_strange:
		_body_material.albedo_color = COLOR_STRANGE
	elif card.is_weak_copy:
		_body_material.albedo_color = COLOR_WEAK
	elif side == Board.Side.ENEMY:
		_body_material.albedo_color = COLOR_ENEMY
	else:
		_body_material.albedo_color = COLOR_PLAYER


## Cadre coloré autour de la carte ; Color.TRANSPARENT pour l'enlever.
func set_highlight(color: Color) -> void:
	_frame.visible = color.a > 0.0
	_frame_material.albedo_color = color
	_frame_material.emission = color


# --- Animations ----------------------------------------------------------------

## Déplace la carte vers une position (et une rotation autour de l'axe vertical).
func move_to(target: Vector3, yaw: float = 0.0, duration: float = 0.35) -> Tween:
	if instant:
		position = target
		rotation.y = yaw
		return null
	var tween: Tween = _tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Petit arc : la carte se soulève pendant le trajet.
	var lift: Vector3 = (position + target) / 2.0 + Vector3(0, 0.35, 0)
	tween.tween_property(self, "position", lift, duration * 0.5)
	tween.chain().tween_property(self, "position", target, duration * 0.5)
	tween.parallel().tween_property(self, "rotation:y", yaw, duration)
	return tween


## Coup en avant vers `direction` (puis retour), pour une attaque.
func lunge(direction: Vector3) -> Tween:
	if instant:
		return null
	var start: Vector3 = position
	var tween: Tween = _tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position", start + direction * 0.45 + Vector3(0, 0.15, 0), 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", start, 0.18).set_ease(Tween.EASE_IN)
	return tween


## Tremblement quand la carte est touchée, avec un éclair de couleur.
func shake(flash_color: Color = Color(1, 0.3, 0.3)) -> Tween:
	if instant:
		return null
	var start: Vector3 = position
	var base_color: Color = _body_material.albedo_color
	var tween: Tween = _tween()
	_body_material.albedo_color = flash_color
	for offset: float in [0.05, -0.05, 0.03, 0.0]:
		tween.tween_property(self, "position", start + Vector3(offset, 0, 0), 0.04)
	tween.tween_property(_body_material, "albedo_color", base_color, 0.12)
	return tween


## Mort : la carte s'enfonce, rétrécit, puis disparaît.
func die() -> Tween:
	if instant:
		queue_free()
		return null
	var tween: Tween = _tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position:y", position.y - 0.1, 0.35)
	tween.chain().tween_callback(queue_free)
	return tween


## Montre la carte sous l'apparence de sa version normale (avant la mutation).
func show_disguised(original: CardData, card_side: int) -> void:
	side = card_side
	_name_label.text = original.display_name
	_sigil_label.text = CardText.sigil_names(original)
	_stats_label.text = "ATK %d   PV %d" % [original.attack, original.health]
	_state_label.text = ""
	_set_text_color(TEXT_DARK)
	_body_material.albedo_color = COLOR_ENEMY if side == Board.Side.ENEMY else COLOR_PLAYER
	set_highlight(Color.TRANSPARENT)


## Mutation : la carte tremble, se retourne et révèle sa version étrange.
## `strong` (première carte étrange) : plus long, et elle « respire » deux fois ensuite.
func mutate(card_instance: CardInstance, card_side: int, attack: int, health: int, strong: bool) -> Tween:
	if instant:
		show_card(card_instance, card_side, false, attack, health)
		set_highlight(COLOR_STRANGE_FRAME)
		return null
	var start: Vector3 = position
	var tween: Tween = _tween()
	var shakes: int = 8 if strong else 4
	for i: int in shakes:
		var offset: float = 0.04 if i % 2 == 0 else -0.04
		tween.tween_property(self, "position", start + Vector3(offset, 0.02, 0), 0.05)
	tween.tween_property(self, "position", start + Vector3(0, 0.3, 0), 0.15)
	tween.tween_property(self, "rotation:z", PI / 2.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		show_card(card_instance, card_side, false, attack, health)
		set_highlight(COLOR_STRANGE_FRAME)
		rotation.z = -PI / 2.0)
	tween.tween_property(self, "rotation:z", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", start, 0.15)
	if strong:
		for i: int in 2:
			tween.tween_property(self, "scale", Vector3(1.2, 1.2, 1.2), 0.22).set_trans(Tween.TRANS_SINE)
			tween.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_SINE)
	return tween


## Tween au rythme du jeu (voir Tempo).
func _tween() -> Tween:
	return create_tween().set_speed_scale(1.0 / Tempo.FACTOR)


func _set_text_color(color: Color) -> void:
	for label: Label3D in [_name_label, _sigil_label, _state_label, _stats_label]:
		label.modulate = color
		label.outline_modulate = color


## Part vers `target` (ex. la défausse) puis disparaît.
func leave_to(target: Vector3) -> Tween:
	if instant:
		queue_free()
		return null
	var tween: Tween = move_to(target, 0.0, 0.3)
	tween.chain().tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.12)
	tween.chain().tween_callback(queue_free)
	return tween


# --- Construction --------------------------------------------------------------

func _build() -> void:
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = COLOR_PLAYER
	_body_material.roughness = 0.85
	_body = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(WIDTH, THICKNESS, LENGTH)
	box.material = _body_material
	_body.mesh = box
	_body.position.y = THICKNESS / 2.0
	add_child(_body)

	_frame_material = StandardMaterial3D.new()
	_frame_material.emission_enabled = true
	_frame_material.emission_energy_multiplier = 0.6
	_frame = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDTH + 0.1, LENGTH + 0.1)
	plane.material = _frame_material
	_frame.mesh = plane
	_frame.position.y = 0.002
	_frame.visible = false
	add_child(_frame)

	var top: float = THICKNESS + 0.002
	_name_label = _make_label(Vector3(0, top, -0.3), 34, true)
	_sigil_label = _make_label(Vector3(0, top, 0.0), 28, false)
	_state_label = _make_label(Vector3(0, top, 0.19), 24, false)
	_stats_label = _make_label(Vector3(0, top, 0.34), 34, true)

	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(WIDTH, 0.08, LENGTH)
	shape.shape = box_shape
	shape.position.y = 0.04
	area.add_child(shape)
	area.input_ray_pickable = true
	area.input_event.connect(_on_area_input_event)
	area.mouse_entered.connect(func() -> void: hovered.emit(self, true))
	area.mouse_exited.connect(func() -> void: hovered.emit(self, false))
	add_child(area)


## Texte posé à plat sur la carte, lisible depuis le côté du joueur.
func _make_label(at: Vector3, font_size: int, bold: bool) -> Label3D:
	var label := Label3D.new()
	label.position = at
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.pixel_size = 0.0021
	label.font_size = font_size
	label.outline_size = 0
	label.modulate = Color(0.12, 0.1, 0.08)
	label.width = (WIDTH - 0.06) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.double_sided = false
	if bold:
		label.outline_size = 2
		label.outline_modulate = Color(0.12, 0.1, 0.08)
	add_child(label)
	return label


func _on_area_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
