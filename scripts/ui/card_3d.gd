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

## Une tête de mort par carte à sacrifier.
const SKULL: Texture2D = preload("res://art/icons/skull.svg")
## Place du dessin, entre le nom et les sigils.
const ART_SIZE := Vector2(0.54, 0.36)
const ART_Z: float = -0.08
## Position des chiffres (attaque à gauche, PV à droite) et du nom des sigils.
const STAT_X: float = 0.22
const STAT_Z: float = 0.35
const SIGIL_Z: float = 0.16

## Partie de la carte qu'on peut mettre en évidence (établi, création de carte).
enum Part { ATTACK, HEALTH, SIGILS }

## La carte du moteur que ce nœud représente.
var card: CardInstance
## Camp de la carte (Board.Side).
var side: int = Board.Side.PLAYER
## Vrai : pas d'animation (tests, démonstration), les changements sont immédiats.
var instant: bool = false

## Tout ce qu'on voit de la carte. Au survol, il se soulève vers la caméra pendant
## que la zone sensible à la souris reste sur la table (sinon la carte tremblerait).
var _visual: Node3D
## Carte soulevée : ses sigils avec leur explication (à la place des noms seuls).
var _details: Node3D
var _raised: bool = false
## 0 = posée sur la table, 1 = soulevée.
var _raise_amount: float = 0.0
var _raise_target: Transform3D
var _raise_tween: Tween
## Carte qui discute : passage d'une place à l'autre, et lumière (1 = elle parle).
var _talk_tween: Tween
var _raise_glow: float = 1.0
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
var _skulls: Node3D
var _art: MeshInstance3D
var _art_material: StandardMaterial3D
## Parties surélevées : { Part : pastille }.
var _lifted: Dictionary = {}
var _lift_tween: Tween
var _body_material: StandardMaterial3D
var _frame_material: StandardMaterial3D
## Couleur normale du corps de la carte (pour revenir après set_dimmed).
var _base_color: Color = COLOR_PLAYER


func _init() -> void:
	_build()


## Remplit les textes de la carte. `attack` est l'attaque effective à afficher ;
## `health` permet d'afficher les PV d'un instant précis (-1 = PV actuels).
func show_card(card_instance: CardInstance, card_side: int, is_trash: bool, attack: int, health: int = -1) -> void:
	card = card_instance
	side = card_side
	_name_label.text = card.data.display_name
	_attack_label.text = str(attack)
	_health_label.text = str(card.health if health < 0 else health)
	_state_label.text = CardText.states(card)
	_show_cost(card.data)
	_show_art(card.data)
	_set_text_color(TEXT_LIGHT if card.data.is_strange else TEXT_DARK)
	_show_modifications(card.data, card.data.is_strange)
	_show_attack_change(attack - card.data.attack, card.data.is_strange)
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
	if _raised:
		_build_details()


## Carte en cours de création : « ? » à la place de ce qui n'est pas encore choisi.
func show_blanks(no_attack: bool, no_health: bool, shown_name: String) -> void:
	_name_label.text = shown_name
	if no_attack:
		_attack_label.text = "?"
	if no_health:
		_health_label.text = "?"


func _show_cost(data: CardData) -> void:
	for skull: Node in _skulls.get_children():
		_skulls.remove_child(skull)
		skull.queue_free()
	for i: int in data.sacrifice_cost:
		var skull: Sprite3D = make_icon(SKULL, 0.1)
		skull.position.x = (i - (data.sacrifice_cost - 1) / 2.0) * 0.105
		if data.is_strange:
			skull.modulate = Color(3.0, 2.2, 3.4)  # carte sombre : tête de mort claire
		_skulls.add_child(skull)


func _show_art(data: CardData) -> void:
	_art_material.albedo_texture = data.art
	# Sans dessin : un cadre à peine plus sombre montre où il ira.
	_art_material.albedo_color = Color.WHITE if data.art != null else Color(0, 0, 0, 0.09)


## Un logo posé à plat, de largeur `size`.
static func make_icon(texture: Texture2D, size: float) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.pixel_size = size / maxf(texture.get_width(), 1.0)
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	icon.rotation_degrees.x = -90.0
	return icon


# --- Mise en évidence ------------------------------------------------------------

## Surélève une partie de la carte sur une pastille de couleur, qui flotte doucement.
func lift_part(part: int, color: Color) -> void:
	if _lifted.has(part):
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.35
	var box := BoxMesh.new()
	box.size = Vector3(0.52, 0.03, 0.14) if part == Part.SIGILS else Vector3(0.2, 0.03, 0.18)
	box.material = material
	var chip := MeshInstance3D.new()
	chip.mesh = box
	_visual.add_child(chip)
	_lifted[part] = chip
	_set_lift(0.1)
	if instant or _lift_tween != null:
		return
	_lift_tween = create_tween().set_loops()
	_lift_tween.tween_method(_set_lift, 0.08, 0.13, 0.6).set_trans(Tween.TRANS_SINE)
	_lift_tween.tween_method(_set_lift, 0.13, 0.08, 0.6).set_trans(Tween.TRANS_SINE)


## Repose toutes les parties surélevées.
func clear_lift() -> void:
	if _lift_tween != null:
		_lift_tween.kill()
		_lift_tween = null
	_set_lift(0.0)
	for chip: MeshInstance3D in _lifted.values():
		chip.queue_free()
	_lifted.clear()


func is_lifted(part: int) -> bool:
	return _lifted.has(part)


## Montre en vert ce que deviendrait une stat améliorée (0 = attaque, 1 = PV, -1 = rien).
func preview_stat(stat: int) -> void:
	if stat == -1:
		return
	var label: Label3D = _attack_label if stat == Part.ATTACK else _health_label
	label.text = str((card.data.attack if stat == Part.ATTACK else card.data.health) + 1)
	label.modulate = TEXT_UPGRADED
	label.outline_modulate = TEXT_UPGRADED


func _set_lift(height: float) -> void:
	for part: int in _lifted:
		var labels: Array = [[_attack_label], [_health_label], [_sigil_label, _graft_label]][part]
		for label: Label3D in labels:
			label.position.y = THICKNESS + 0.002 + height
		var at := Vector3(0, THICKNESS + height - 0.016, STAT_Z)
		if part == Part.SIGILS:
			at.z = SIGIL_Z + 0.02
		else:
			at.x = -STAT_X if part == Part.ATTACK else STAT_X
		(_lifted[part] as MeshInstance3D).position = at


## Assombrit la carte : elle ne peut pas être choisie pour le moment.
func set_dimmed(dimmed: bool) -> void:
	_body_material.albedo_color = _base_color.darkened(0.55) if dimmed else _base_color


## Cadre coloré autour de la carte ; Color.TRANSPARENT pour l'enlever.
func set_highlight(color: Color) -> void:
	_frame.visible = color.a > 0.0
	_frame_material.albedo_color = color
	_frame_material.emission = color


# --- Survol --------------------------------------------------------------------

## Distance entre la caméra et la carte soulevée (plus petit = plus grande à l'écran).
const RAISE_DISTANCE: float = 2.8
const RAISE_TIME: float = 0.16
## Marge entre la carte soulevée et le bord de l'écran.
const RAISE_MARGIN: float = 0.06

## Place du texte des sigils : entre le nom et les stats.
const DETAILS_TOP: float = -0.25
const DETAILS_BOTTOM: float = 0.25
## Tailles de texte essayées, de la plus lisible à la plus petite.
const DETAILS_SIZES: Array[int] = [22, 20, 18, 16, 14, 12]


func is_raised() -> bool:
	return _raised


## La carte se soulève de la table, face à la caméra, pour qu'on puisse la lire.
func raise(camera: Camera3D) -> void:
	if _raised or card == null:
		return
	_raised = true
	_raise_glow = 1.0
	_raise_target = _facing(camera)
	_build_details()
	_animate_raise(1.0)


## La carte discute, au premier plan : `at` est sa place devant la caméra.
## Appelée à nouveau, elle glisse vers sa nouvelle place. `speaking` : c'est elle qui parle.
func talk_at(camera: Camera3D, at: Vector3, speaking: bool) -> void:
	if card == null:
		return
	var goal: Transform3D = camera.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)
	var glow: float = 1.0 if speaking else 0.0
	if _talk_tween != null:
		_talk_tween.kill()
	if not _raised:
		_raised = true
		_raise_target = goal
		_raise_glow = glow
		_build_details()
		_animate_raise(1.0)
		return
	var from: Transform3D = _raise_target
	var from_glow: float = _raise_glow
	var slide: Callable = func(amount: float) -> void:
		_raise_target = from.interpolate_with(goal, amount)
		_raise_glow = lerpf(from_glow, glow, amount)
		_set_raise(_raise_amount)
	if instant:
		slide.call(1.0)
		return
	_talk_tween = create_tween()
	_talk_tween.tween_method(slide, 0.0, 1.0, Tempo.of(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## La carte se repose sur la table.
func lower() -> void:
	if not _raised:
		return
	_raised = false
	if _talk_tween != null:
		_talk_tween.kill()
	_clear_details()
	_animate_raise(0.0)


## Position face à la caméra, au-dessus de la carte, sans sortir de l'écran.
func _facing(camera: Camera3D) -> Transform3D:
	var eye: Transform3D = camera.global_transform
	var local: Vector3 = eye.affine_inverse() * global_position
	var at: Vector3 = local * (RAISE_DISTANCE / maxf(-local.z, 0.1))
	var half_height: float = RAISE_DISTANCE * tan(deg_to_rad(camera.fov) / 2.0)
	var screen: Vector2 = camera.get_viewport().get_visible_rect().size
	var half_width: float = half_height * screen.x / maxf(screen.y, 1.0)
	var limit := Vector2(half_width - WIDTH / 2.0 - RAISE_MARGIN, half_height - LENGTH / 2.0 - RAISE_MARGIN)
	at.x = clampf(at.x, -limit.x, limit.x)
	at.y = clampf(at.y, -limit.y, limit.y)
	# Le dessus de la carte (+Y) regarde la caméra, le bas du texte (+Z) est vers le bas.
	return eye * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)


func _animate_raise(goal: float) -> void:
	if _raise_tween != null and _raise_tween.is_valid():
		_raise_tween.kill()
	if instant:
		_set_raise(goal)
		return
	_raise_tween = create_tween()
	_raise_tween.tween_method(_set_raise, _raise_amount, goal, RAISE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_raise(amount: float) -> void:
	_raise_amount = amount
	# Près de la caméra, la carte n'est plus sous la lampe : elle s'éclaire un peu seule.
	_body_material.emission_enabled = amount > 0.0
	_body_material.emission = _body_material.albedo_color * Color(1.0, 0.92, 0.78)
	_body_material.emission_energy_multiplier = lerpf(0.08, 0.35, _raise_glow) * amount
	if amount <= 0.0:
		_visual.transform = Transform3D.IDENTITY
	else:
		_visual.global_transform = global_transform.interpolate_with(_raise_target, amount)


## Écrit chaque sigil avec son explication ; le texte rétrécit s'il y en a beaucoup.
func _build_details() -> void:
	_clear_details()
	for label: Label3D in [_sigil_label, _graft_label, _state_label]:
		label.visible = false
	var dark: bool = card.data.is_strange
	var soft: Color = Color(0.75, 0.7, 0.8) if dark else Color(0.27, 0.21, 0.16)
	var strong: Color = TEXT_LIGHT if dark else TEXT_DARK
	var gold: Color = TEXT_GRAFTED_ON_DARK if dark else TEXT_GRAFTED
	# Chaque ligne : [texte, couleur, titre ?]
	var lines: Array[Array] = []
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null:
			lines.append([sigil_data.display_name, gold if card.data.grafted_sigils.has(sigil_data) else strong, true])
			lines.append([sigil_data.description, soft, false])
	for note: String in CardText.notes(card):
		lines.append([note, soft, false])
	_art.visible = lines.is_empty()  # le texte prend la place du dessin
	var room: float = DETAILS_BOTTOM - DETAILS_TOP
	for font_size: int in DETAILS_SIZES:
		if _details_height(lines, font_size) <= room or font_size == DETAILS_SIZES[-1]:
			_write_details(lines, font_size)
			return


func _write_details(lines: Array[Array], font_size: int) -> void:
	var z: float = DETAILS_TOP
	for line: Array in lines:
		var height: float = _line_height(line, font_size)
		var label: Label3D = _make_label(Vector3(0, THICKNESS + 0.002, z + height / 2.0), _line_size(line, font_size), line[2])
		label.reparent(_details, false)
		label.text = line[0]
		label.modulate = line[1]
		label.outline_modulate = line[1]
		z += height


func _details_height(lines: Array[Array], font_size: int) -> float:
	var total: float = 0.0
	for line: Array in lines:
		total += _line_height(line, font_size)
	return total


## Les titres (noms des sigils) sont un peu plus gros que les explications.
func _line_size(line: Array, font_size: int) -> int:
	return font_size + 6 if line[2] else font_size


func _line_height(line: Array, font_size: int) -> float:
	var width: float = _sigil_label.width
	var size: Vector2 = ThemeDB.fallback_font.get_multiline_string_size(line[0], HORIZONTAL_ALIGNMENT_CENTER, width, _line_size(line, font_size))
	return (size.y + 4.0) * _sigil_label.pixel_size


func _clear_details() -> void:
	for label: Node in _details.get_children():
		_details.remove_child(label)
		label.queue_free()
	_art.visible = true
	for label: Label3D in [_sigil_label, _graft_label, _state_label]:
		label.visible = true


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


## La carte tombe du ciel sur sa place actuelle, en tournoyant ; `on_impact` est
## appelé quand elle touche la table.
func drop_from(height: float, on_impact: Callable) -> void:
	if instant:
		return
	var target: Vector3 = position
	position = target + Vector3(0, height, 0)
	rotation = Vector3(0.7, 2.6, -0.5)
	var tween: Tween = _tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position", target, Tempo.of(0.4))
	tween.tween_property(self, "rotation", Vector3.ZERO, Tempo.of(0.4))
	tween.chain().tween_callback(on_impact)


## La carte apparaît sur place, d'un coup, avec un éclair clair.
func pop_in() -> void:
	if instant:
		return
	scale = Vector3(0.8, 1.0, 0.8)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, Tempo.of(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shake(Color(1.0, 0.95, 0.75))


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


## Le chiffre de l'attaque grossit puis revient (elle vient d'augmenter).
func pop_attack() -> void:
	if instant:
		return
	var tween: Tween = _attack_label.create_tween()
	tween.tween_property(_attack_label, "scale", Vector3.ONE * 1.8, Tempo.of(0.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_attack_label, "scale", Vector3.ONE, Tempo.of(0.2))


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
	_attack_label.text = str(original.attack)
	_health_label.text = str(original.health)
	_state_label.text = ""
	_show_cost(original)
	_show_art(original)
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


## Montre ce qui a été modifié sur la carte (les stats améliorées à l'établi restent
## normales : le vert est réservé aux bonus reçus pendant un combat) : sigils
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
	_graft_label.modulate = gold
	_graft_label.outline_modulate = gold
	_badge.visible = data.is_modified()


## Attaque changée pendant le combat (ex. Chef de bande, Bagarreur) : en vert si elle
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
	_visual = Node3D.new()
	add_child(_visual)
	_details = Node3D.new()
	_visual.add_child(_details)
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = COLOR_PLAYER
	_body_material.roughness = 0.85
	_body = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(WIDTH, THICKNESS, LENGTH)
	box.material = _body_material
	_body.mesh = box
	_body.position.y = THICKNESS / 2.0
	_visual.add_child(_body)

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
	_visual.add_child(_frame)

	var top: float = THICKNESS + 0.002
	_art_material = StandardMaterial3D.new()
	_art_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_art_material.roughness = 0.85
	_art = MeshInstance3D.new()
	var art_plane := PlaneMesh.new()
	art_plane.size = ART_SIZE
	art_plane.material = _art_material
	_art.mesh = art_plane
	_art.position = Vector3(0, THICKNESS + 0.001, ART_Z)
	_visual.add_child(_art)
	_skulls = Node3D.new()
	_skulls.position = Vector3(0, top, STAT_Z)
	_visual.add_child(_skulls)
	_name_label = _make_label(Vector3(0, top, -0.35), 32, true)
	_name_label.line_spacing = -8.0
	_sigil_label = _make_label(Vector3(0, top, SIGIL_Z), 29, false)
	_graft_label = _make_label(Vector3(0, top, SIGIL_Z + 0.07), 29, true)
	_state_label = _make_label(Vector3(0, top, ART_Z), 28, true)
	_attack_label = _make_label(Vector3(-STAT_X, top, STAT_Z), 58, true)
	_attack_label.width = (WIDTH / 2.0 - 0.02) / _attack_label.pixel_size
	_health_label = _make_label(Vector3(STAT_X, top, STAT_Z), 58, true)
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
	_visual.add_child(_badge)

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
	_visual.add_child(label)
	return label


func _on_area_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
