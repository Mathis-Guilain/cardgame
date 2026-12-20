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
## Carte améliorée : stat améliorée en vert, sigil greffé et étoile en doré
## (versions claires pour les cartes étranges, qui sont sombres).
const TEXT_UPGRADED := Color(0.1, 0.55, 0.15)
const TEXT_UPGRADED_ON_DARK := Color(0.5, 1.0, 0.5)
const TEXT_GRAFTED := Color(0.78, 0.5, 0.02)
const TEXT_GRAFTED_ON_DARK := Color(1.0, 0.82, 0.3)
## Attaque baissée par une carte adverse.
const TEXT_LOWERED := Color(0.75, 0.1, 0.08)
const TEXT_LOWERED_ON_DARK := Color(1.0, 0.45, 0.4)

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
var _attack_label: Label3D
var _health_label: Label3D
var _graft_label: Label3D
## Petit losange doré dans le coin : la carte a été améliorée ou greffée.
var _badge: MeshInstance3D
var _badge_material: StandardMaterial3D
var _state_label: Label3D
var _body_material: StandardMaterial3D
var _frame_material: StandardMaterial3D
## Couleur normale du corps de la carte (pour revenir après set_dimmed).
var _base_color: Color = COLOR_PLAYER
## Attaque affichée (effective) : sert au grand aperçu.
var shown_attack: int = 0


func _init() -> void:
	_build()


## Remplit les textes de la carte. `attack` est l'attaque effective à afficher ;
## `health` permet d'afficher les PV d'un instant précis (-1 = PV actuels).
func show_card(card_instance: CardInstance, card_side: int, is_trash: bool, attack: int, health: int = -1) -> void:
	card = card_instance
	side = card_side
	shown_attack = attack
	_name_label.text = card.data.display_name
	_attack_label.text = "ATK %d" % attack
	_health_label.text = "PV %d" % (card.health if health < 0 else health)
	var states: String = CardText.states(card)
	if card.data.sacrifice_cost > 0 and states == "":
		states = "Coût : %d" % card.data.sacrifice_cost
	_state_label.text = states
	_set_text_color(TEXT_LIGHT if card.data.is_strange else TEXT_DARK)
	_show_modifications(card.data, card.data.is_strange)
	_show_attack_change(attack - card.attack, card.data.is_strange)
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
	_base_color = _body_material.albedo_color


## Couleur du corps de la carte (sans l'assombrissement).
func body_color() -> Color:
	return _base_color


## Assombrit la carte : elle ne peut pas être choisie pour le moment.
func set_dimmed(dimmed: bool) -> void:
	_body_material.albedo_color = _base_color.darkened(0.55) if dimmed else _base_color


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
	_attack_label.text = "ATK %d" % original.attack
	_health_label.text = "PV %d" % original.health
	_state_label.text = ""
	_set_text_color(TEXT_DARK)
	_show_modifications(original, false)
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
	for label: Label3D in [_name_label, _sigil_label, _state_label, _attack_label, _health_label]:
		label.modulate = color
		label.outline_modulate = color


## Montre ce qui a été modifié sur la carte : stat améliorée en vert, sigils
## greffés en doré (sur leur propre ligne), étoile dorée dans le coin.
func _show_modifications(data: CardData, dark: bool) -> void:
	var normal: Array[String] = []
	var grafted: Array[String] = []
	for sigil_data: SigilData in data.sigils:
		if sigil_data == null:
			continue
		if data.grafted_sigils.has(sigil_data):
			grafted.append(sigil_data.display_name)
		else:
			normal.append(sigil_data.display_name)
	_sigil_label.text = ", ".join(normal)
	_graft_label.text = ", ".join(grafted)
	var gold: Color = TEXT_GRAFTED_ON_DARK if dark else TEXT_GRAFTED
	var green: Color = TEXT_UPGRADED_ON_DARK if dark else TEXT_UPGRADED
	_graft_label.modulate = gold
	_graft_label.outline_modulate = gold
	_badge.visible = data.is_modified()
	if data.attack_bonus > 0:
		_attack_label.modulate = green
		_attack_label.outline_modulate = green
	if data.health_bonus > 0:
		_health_label.modulate = green
		_health_label.outline_modulate = green


## Attaque changée par les cartes voisines (ex. Chef de bande) : en vert si elle
## monte, en rouge si elle baisse (ex. Berceuse en face).
func _show_attack_change(change: int, dark: bool) -> void:
	if change == 0:
		return
	var color: Color
	if change > 0:
		color = TEXT_UPGRADED_ON_DARK if dark else TEXT_UPGRADED
	else:
		color = TEXT_LOWERED_ON_DARK if dark else TEXT_LOWERED
	_attack_label.modulate = color
	_attack_label.outline_modulate = color


## Part vers `target` (ex. la défausse) puis disparaît.
func leave_to(target: Vector3) -> Tween:
	if instant:
		queue_free()
		return null
	var tween: Tween = move_to(target, 0.0, 0.3)
	tween.chain().tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.12)
	tween.chain().tween_callback(queue_free)
	return tween


## Défaite : la carte devient noire puis s'enfonce dans la table, et disparaît.
func sink_into_shadow(delay: float = 0.0) -> Tween:
	if instant:
		queue_free()
		return null
	var tween: Tween = _tween()
	tween.tween_interval(delay)
	tween.tween_property(_body_material, "albedo_color", Color(0.03, 0.02, 0.04), 0.6)
	tween.parallel().tween_method(_set_text_color, TEXT_DARK, Color(0.1, 0.05, 0.12), 0.6)
	tween.tween_interval(0.25)
	tween.tween_property(self, "position:y", position.y - 0.6, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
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
	_sigil_label = _make_label(Vector3(0, top, -0.03), 28, false)
	_graft_label = _make_label(Vector3(0, top, 0.07), 28, true)
	_state_label = _make_label(Vector3(0, top, 0.19), 24, false)
	_attack_label = _make_label(Vector3(-0.14, top, 0.34), 34, true)
	_attack_label.width = (WIDTH / 2.0 - 0.02) / _attack_label.pixel_size
	_health_label = _make_label(Vector3(0.14, top, 0.34), 34, true)
	_health_label.width = (WIDTH / 2.0 - 0.02) / _health_label.pixel_size
	_badge_material = StandardMaterial3D.new()
	_badge_material.albedo_color = Color(0.95, 0.72, 0.15)
	_badge_material.emission_enabled = true
	_badge_material.emission = Color(0.95, 0.72, 0.15)
	_badge_material.emission_energy_multiplier = 0.4
	_badge = MeshInstance3D.new()
	var diamond := BoxMesh.new()
	diamond.size = Vector3(0.085, 0.012, 0.085)
	diamond.material = _badge_material
	_badge.mesh = diamond
	_badge.position = Vector3(-WIDTH / 2.0 + 0.07, THICKNESS + 0.006, -LENGTH / 2.0 + 0.07)
	_badge.rotation_degrees.y = 45.0
	_badge.visible = false
	add_child(_badge)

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
