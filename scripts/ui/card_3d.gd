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

## Cadres dessinés par tools/make_art.py : la face et le dos de chaque sorte de carte.
const FACES: Dictionary = {
	&"player": preload("res://art/frames/player.jpg"),
	&"enemy": preload("res://art/frames/enemy.jpg"),
	&"trash": preload("res://art/frames/trash.jpg"),
	&"weak": preload("res://art/frames/weak.jpg"),
	&"strange": preload("res://art/frames/strange.jpg"),
	&"created": preload("res://art/frames/created.jpg"),
}
const BACKS: Dictionary = {
	&"player": preload("res://art/frames/back.jpg"),
	&"enemy": preload("res://art/frames/back_enemy.jpg"),
	&"trash": preload("res://art/frames/back_trash.jpg"),
	# Les piles : même dos, mais la porte est vide pour laisser la place au nombre de cartes.
	&"pile": preload("res://art/frames/pile.jpg"),
	&"pile_discard": preload("res://art/frames/pile_discard.jpg"),
	&"pile_trash": preload("res://art/frames/pile_trash.jpg"),
}
## Tranche du carton, de la couleur du bord de chaque cadre.
const EDGES: Dictionary = {
	&"player": Color("27413f"), &"enemy": Color("54191d"), &"trash": Color("4a5140"),
	&"weak": Color("43485a"), &"strange": Color("0d0812"), &"created": Color("573a5c"),
}
const CORNER: float = 0.045
## Au-delà de ce nombre d'améliorations, le dessin ne change plus.
const MAX_FOIL: int = 4
## Cadre violet autour des cartes étranges.
const COLOR_STRANGE_FRAME := Color(0.55, 0.2, 0.7)
const TEXT_DARK := Color(0.12, 0.1, 0.08)
const TEXT_LIGHT := Color(0.9, 0.85, 0.95)
## Stat augmentée en vert, sigil greffé à l'encre rouge (versions claires pour les cartes
## étranges, qui sont sombres).
const TEXT_UPGRADED := Color(0.1, 0.55, 0.15)
const TEXT_UPGRADED_ON_DARK := Color(0.5, 1.0, 0.5)
const TEXT_GRAFTED := Color(0.47, 0.13, 0.1)
const TEXT_GRAFTED_ON_DARK := Color(0.96, 0.6, 0.52)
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
## Place des sigils, entre le dessin et le filet : chacun a sa ligne, le texte ne passe jamais
## à la ligne et rétrécit pour tenir. À partir de quatre, deux colonnes.
const SIGIL_Z: float = 0.178
const SIGIL_AREA := Vector2(0.53, 0.132)
const SIGIL_FONT: int = 33
const TEXT_PIXEL: float = 0.0021
const SIGIL_COLUMNS_FROM: int = 4
## Papier et encre de l'encadrement des cartes améliorées : normales, étranges.
const FRAME_INKS: Array[Array] = [[Color("d8c08c"), Color("40271a")], [Color("2b1f38"), Color("b9a2cf")]]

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
## Un texte par sigil, et la couture sous ceux qui sont greffés.
var _sigils: Node3D
var _attack_label: Label3D
var _health_label: Label3D
## Encadrement gravé du dessin, plus ouvragé à chaque amélioration, avec leur compte en bas.
var _foil: MeshInstance3D
var _foil_material: ShaderMaterial
## États en cours, montrés par des objets posés sur la carte : le carton de Planqué (avec
## deux yeux qui guettent) et la glace de Gelé.
var _box: Node3D
var _box_eyes: Array[MeshInstance3D] = []
var _ice: Node3D
var _hiding: bool = false
var _frozen: bool = false
var _blink: float = 0.0
var _skulls: Node3D
var _art: MeshInstance3D
var _art_material: StandardMaterial3D
## Le dessin d'une carte étrange luit un peu : on le voit même dans le noir.
const STRANGE_GLOW: float = 0.9
var _glowing_art: bool = false
## Parties surélevées : { Part : pastille }.
var _lifted: Dictionary = {}
var _lift_tween: Tween
## Face de la carte : le cadre dessiné. Sa couleur sert aux éclairs et à l'assombrir.
var _body_material: StandardMaterial3D
var _edge_material: StandardMaterial3D
var _back_material: StandardMaterial3D
## Languette qui sort sous la carte soulevée, avec l'explication des sigils.
var _slip: MeshInstance3D
var _slip_height: float = 0.0
var _frame_material: StandardMaterial3D
## Couleur normale du corps de la carte (pour revenir après set_dimmed).
var _base_color: Color = Color.WHITE


func _init() -> void:
	_build()
	set_process(false)  # seulement quand elle est planquée


## Remplit les textes de la carte. `attack` est l'attaque effective à afficher ;
## `health` permet d'afficher les PV d'un instant précis (-1 = PV actuels).
func show_card(card_instance: CardInstance, card_side: int, is_trash: bool, attack: int, health: int = -1) -> void:
	card = card_instance
	side = card_side
	_name_label.text = card.data.display_name
	_attack_label.text = str(attack)
	_health_label.text = str(card.health if health < 0 else health)
	_show_cost(card.data)
	_show_art(card.data)
	_set_text_color(TEXT_LIGHT if card.data.is_strange else TEXT_DARK)
	_show_modifications(card.data, card.data.is_strange)
	_show_attack_change(attack - card.data.attack, card.data.is_strange)
	_wear(_look_of(is_trash))
	_body_material.albedo_color = Color.WHITE
	_base_color = Color.WHITE
	if _raised:
		_build_details()


func _look_of(is_trash: bool) -> StringName:
	if is_trash or card.data.id == &"golden_trash":
		return &"trash"
	if card.data.is_strange:
		return &"strange"
	if card.is_weak_copy:
		return &"weak"
	if card.data.is_created:
		return &"created"
	return &"enemy" if side == Board.Side.ENEMY else &"player"


## Met le cadre et le dos `look` à la carte.
func _wear(look: StringName) -> void:
	_body_material.albedo_texture = FACES[look]
	_body_material.emission_texture = FACES[look]
	_edge_material.albedo_color = EDGES[look]
	_back_material.albedo_texture = BACKS.get(look, BACKS[&"enemy" if side == Board.Side.ENEMY else &"player"])


## Change seulement l'attaque affichée (bonus d'une voisine qui arrive ou qui part).
## Rend vrai si le chiffre a changé.
func refresh_attack(attack: int) -> bool:
	if _attack_label.text == str(attack):
		return false
	_attack_label.text = str(attack)
	var color: Color = TEXT_LIGHT if card.data.is_strange else TEXT_DARK
	_attack_label.modulate = color
	_attack_label.outline_modulate = color
	_show_attack_change(attack - card.data.attack, card.data.is_strange)
	pop_attack()
	return true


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
	_art_material.emission_texture = data.art
	_glowing_art = data.is_strange and data.art != null
	_art_material.emission_enabled = (_raised or _glowing_art) and data.art != null
	_art_material.emission_energy_multiplier = STRANGE_GLOW if _glowing_art and not _raised else 1.0
	# Sans dessin : un cadre à peine plus sombre montre où il ira.
	_art_material.albedo_color = Color.WHITE if data.art != null else Color(1, 1, 1, 0.12)


## Un logo posé à plat, de largeur `size`.
static func make_icon(texture: Texture2D, size: float) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.pixel_size = size / maxf(texture.get_width(), 1.0)
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	icon.rotation_degrees.x = -90.0
	return icon


# --- États : planquée, gelée ------------------------------------------------------

func is_hiding() -> bool:
	return _hiding


func is_frozen() -> bool:
	return _frozen


## Planqué : un carton tombe sur le dessin, deux yeux regardent par la fente. Quand la
## carte se montre, le carton saute en l'air et disparaît. Les chiffres restent visibles.
func set_hiding(hiding: bool) -> void:
	if _hiding == hiding:
		return
	_hiding = hiding
	set_process(hiding)
	if _box == null:
		_box = _build_box()
	var home := Vector3(0, THICKNESS, ART_Z + 0.02)
	_box.visible = hiding and not _raised
	if instant or not is_inside_tree():
		_box.position = home
		return
	_box.visible = not _raised
	var move: Tween = _tween().set_parallel(true)
	if hiding:
		_box.position = home + Vector3(0, 0.9, 0)
		_box.scale = Vector3.ONE
		_box.rotation = Vector3(0, 0.5, 0)
		move.tween_property(_box, "position", home, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		move.tween_property(_box, "rotation", Vector3.ZERO, 0.3)
		return
	move.tween_property(_box, "position", home + Vector3(0.25, 0.85, -0.2), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move.tween_property(_box, "rotation", Vector3(-1.4, 1.2, 0.6), 0.4)
	move.tween_property(_box, "scale", Vector3.ONE * 0.05, 0.16).set_delay(0.26)
	move.chain().tween_callback(func() -> void:
		_box.visible = _hiding and not _raised
		_box.position = home
		_box.rotation = Vector3.ZERO
		_box.scale = Vector3.ONE)


## Un petit carton posé à l'envers, avec une fente et deux yeux.
func _build_box() -> Node3D:
	var box := Node3D.new()
	_visual.add_child(box)
	var paper: Material = Props.speckle(Color(0.78, 0.58, 0.36), Color(0.7, 0.5, 0.3), 6.0, 60.0)
	Props.box(box, Vector3(0.44, 0.2, 0.28), Vector3(0, 0.1, 0), paper)
	Props.box(box, Vector3(0.47, 0.02, 0.31), Vector3(0, 0.012, 0), paper)
	Props.box(box, Vector3(0.09, 0.008, 0.285), Vector3(0, 0.2, 0), Props.plain(Color(0.88, 0.74, 0.5), 0.4))  # le scotch
	Props.box(box, Vector3(0.09, 0.07, 0.006), Vector3(0, 0.17, 0.14), Props.plain(Color(0.88, 0.74, 0.5), 0.4))
	Props.box(box, Vector3(0.3, 0.085, 0.006), Vector3(0, 0.1, 0.141), Props.plain(Color(0.05, 0.03, 0.04)))  # la fente
	for x: float in [-0.065, 0.065]:
		_box_eyes.append(Props.ball(box, 0.034, Vector3(x, 0.1, 0.146), Props.glowing(Color(1.0, 0.98, 0.9), 0.35), Vector3(1.15, 1.0, 0.3)))
		var pupil: MeshInstance3D = Props.ball(_box_eyes[-1], 0.015, Vector3(0, 0, 0.03), Props.plain(Color.BLACK, 0.3), Vector3(1, 1.2, 1.5))
		pupil.name = "Pupil"
	return box


## Les yeux dans le carton regardent à gauche, à droite, et clignent.
func _process(delta: float) -> void:
	_blink += delta
	for eye: MeshInstance3D in _box_eyes:
		eye.scale.y = 0.08 if fmod(_blink, 2.7) < 0.12 else 1.0
		(eye.get_node("Pupil") as Node3D).position.x = 0.013 * signf(sin(_blink * 1.4)) * minf(absf(sin(_blink * 1.4)) * 4.0, 1.0)


## Gelé : un bloc de glace et des cristaux sur le dessin.
func set_frozen(frozen: bool) -> void:
	if _frozen == frozen:
		return
	_frozen = frozen
	if _ice == null:
		_ice = Node3D.new()
		_visual.add_child(_ice)
		_ice.set_meta(&"no_ink", true)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.62, 0.86, 1.0, 0.5)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.08
		Props.box(_ice, Vector3(WIDTH + 0.05, 0.075, LENGTH + 0.05), Vector3(0, THICKNESS + 0.03, 0), glass)  # toute la carte est prise
		var frost: Material = Props.plain(Color(0.88, 0.96, 1.0), 0.2)
		for spot: Array in [[-0.33, -0.36, 0.24, 0.4], [-0.25, -0.44, 0.15, -0.3], [0.33, 0.12, 0.22, -0.4], [0.31, 0.24, 0.13, 0.3], [-0.33, 0.1, 0.16, 0.5], [0.33, -0.38, 0.2, -0.3], [-0.32, 0.4, 0.2, 0.4], [0.24, 0.45, 0.14, -0.2], [0.05, -0.46, 0.12, 0.2]]:
			var spike: MeshInstance3D = Props.tube(_ice, 0.0, 0.035, spot[2], Vector3(spot[0], THICKNESS + spot[2] / 2.0, spot[1]), frost, 5)
			spike.rotation.z = spot[3]
	_ice.visible = frozen
	if frozen and not instant and is_inside_tree():  # la glace pousse autour d'elle
		_ice.scale = Vector3(1.0, 0.05, 1.0)
		_ice.create_tween().tween_property(_ice, "scale", Vector3.ONE, Tempo.of(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Gelée quand vient son tour : elle tire de toutes ses forces, la glace tient. Elle n'attaque pas.
func strain() -> void:
	if instant:
		return
	var home: Vector3 = position
	var way: float = -1.0 if side == Board.Side.PLAYER else 1.0
	var pull: Tween = _tween()
	for i: int in 3:
		pull.tween_property(self, "position", home + Vector3(0.025 * (1 - i), 0.02, way * (0.04 + 0.03 * i)), 0.09).set_trans(Tween.TRANS_SINE)
		pull.tween_property(self, "position", home, 0.07)


## La glace casse : la carte est libre.
func thaw() -> void:
	set_frozen(false)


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
		var texts: Node3D = [_attack_label, _health_label, _sigils][part]
		texts.position.y = THICKNESS + 0.002 + height
		var at := Vector3(0, THICKNESS + height - 0.016, STAT_Z)
		if part == Part.SIGILS:
			at.z = SIGIL_Z
		else:
			at.x = -STAT_X if part == Part.ATTACK else STAT_X
		(_lifted[part] as MeshInstance3D).position = at


## Assombrit la carte : elle ne peut pas être choisie pour le moment.
func set_dimmed(dimmed: bool) -> void:
	_body_material.albedo_color = _base_color.darkened(0.55) if dimmed else _base_color
	_foil_material.set_shader_parameter("dim", 0.4 if dimmed else 1.0)
	if _art_material.albedo_texture != null:
		_art_material.albedo_color = Color(0.4, 0.4, 0.4) if dimmed else Color.WHITE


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

## Languette des explications : marge autour du texte, et tailles de texte essayées.
const SLIP_MARGIN: float = 0.03
const SLIP_MAX: float = 0.62
const DETAILS_SIZES: Array[int] = [27, 24, 21, 18, 16]


func is_raised() -> bool:
	return _raised


## La carte se soulève de la table, face à la caméra, pour qu'on puisse la lire.
func raise(camera: Camera3D) -> void:
	if _raised or card == null:
		return
	_raised = true
	_raise_glow = 1.0
	_build_details()
	_raise_target = _facing(camera)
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
		_prepare_for_camera(true)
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
	# La languette dépasse sous la carte : on lui garde de la place.
	at.y = clampf(at.y, -limit.y + _slip_height, limit.y)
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
	if _box != null:
		_box.visible = _hiding and amount <= 0.0  # de près, on veut lire la carte
	# Près de la caméra, la carte n'est plus sous la lampe : elle s'éclaire un peu seule.
	_prepare_for_camera(amount > 0.0)
	for material: StandardMaterial3D in [_body_material, _art_material]:
		material.emission_energy_multiplier = lerpf(0.12, 0.5, _raise_glow) * amount
	if _glowing_art:
		_art_material.emission_energy_multiplier = maxf(_art_material.emission_energy_multiplier, STRANGE_GLOW * (1.0 - amount))
	if amount <= 0.0:
		_visual.transform = Transform3D.IDENTITY
	else:
		_visual.global_transform = global_transform.interpolate_with(_raise_target, amount)


## Tout près de la lampe, une carte soulevée jetterait une ombre énorme sur la table (et
## en recevrait) : elle n'a plus d'ombre du tout tant qu'elle est en l'air.
func _prepare_for_camera(near: bool) -> void:
	var shadow: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if near else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body.cast_shadow = shadow
	for material: StandardMaterial3D in [_body_material, _art_material, _edge_material]:
		material.disable_receive_shadows = near
	_body_material.emission_enabled = near
	_art_material.emission_enabled = (near or _glowing_art) and _art_material.albedo_texture != null


## Écrit chaque sigil avec son explication sur la languette ; le texte rétrécit s'il y
## en a beaucoup.
func _build_details() -> void:
	_clear_details()
	var dark: bool = card.data.is_strange
	var soft: Color = Color(0.8, 0.75, 0.86) if dark else Color(0.27, 0.21, 0.16)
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
	if lines.is_empty():
		return
	for font_size: int in DETAILS_SIZES:
		if _details_height(lines, font_size) <= SLIP_MAX or font_size == DETAILS_SIZES[-1]:
			_slip_height = _details_height(lines, font_size) + 2.0 * SLIP_MARGIN
			_show_slip(dark)
			_write_details(lines, font_size)
			return


func _show_slip(dark: bool) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(WIDTH - 0.05, 0.006, _slip_height + 0.05)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("2a1c36") if dark else Color("f6e6bf")
	paper.emission_enabled = true
	paper.emission = paper.albedo_color
	paper.emission_energy_multiplier = 0.4
	paper.disable_receive_shadows = true
	box.material = paper
	_slip = MeshInstance3D.new()
	_slip.mesh = box
	_slip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slip.position = Vector3(0, 0.004, LENGTH / 2.0 + _slip_height / 2.0 - 0.025)
	_visual.add_child(_slip)


func _write_details(lines: Array[Array], font_size: int) -> void:
	var z: float = LENGTH / 2.0 + SLIP_MARGIN
	for line: Array in lines:
		var height: float = _line_height(line, font_size)
		var label: Label3D = _make_label(Vector3(0, 0.0085, z + height / 2.0), _line_size(line, font_size), line[2])
		label.reparent(_details, false)
		label.width = _details_width()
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
	var width: float = _details_width()
	var font: Font = Style.title_font() if line[2] else Style.body_font()
	var size: Vector2 = font.get_multiline_string_size(line[0], HORIZONTAL_ALIGNMENT_CENTER, width, _line_size(line, font_size))
	return (size.y + 4.0) * TEXT_PIXEL


func _details_width() -> float:
	return (WIDTH - 0.11) / TEXT_PIXEL


func _clear_details() -> void:
	if _slip != null:
		_slip.queue_free()
		_slip = null
	_slip_height = 0.0
	for label: Node in _details.get_children():
		_details.remove_child(label)
		label.queue_free()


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


## La carte passe au-dessus des autres jusqu'à `target` (la dernière du disque tournant).
func fly_over(target: Vector3, height: float, duration: float) -> void:
	if instant:
		position = target
		return
	var top: Vector3 = (position + target) / 2.0 + Vector3(0, height, 0)
	var tween: Tween = _tween()
	tween.tween_property(self, "position", top, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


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


## Bond de `reach` vers la cible (puis retour), pour une attaque. De travers, la carte
## se tourne vers celle qu'elle vise et passe au-dessus des autres.
func lunge(reach: Vector3) -> Tween:
	if instant:
		return null
	var start: Vector3 = position
	var sideways: bool = absf(reach.x) > 0.05
	var go: float = 0.2 if sideways else 0.12
	var yaw: float = -atan2(reach.x, absf(reach.z)) * signf(-reach.z) * 0.6 if sideways else 0.0
	var tween: Tween = _tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position", start + reach + Vector3(0, 0.3 if sideways else 0.15, 0), go).set_ease(Tween.EASE_OUT)
	if sideways:
		tween.parallel().tween_property(self, "rotation:y", yaw, go)
	tween.tween_property(self, "position", start, go * 1.5).set_ease(Tween.EASE_IN)
	if sideways:
		tween.parallel().tween_property(self, "rotation:y", 0.0, go * 1.5)
	return tween


## Fantôme : un double pâle sort de la carte, traverse tout ce qu'il y a jusqu'à `way`, puis
## s'efface ; d'autres plus faibles le suivent. La carte, elle, devient presque transparente.
func haunt(way: Vector3) -> void:
	if instant:
		return
	var fade: Tween = _tween()
	var pale := Color(0.62, 0.8, 0.95)
	fade.tween_property(_body_material, "albedo_color", pale, 0.12)
	fade.tween_interval(0.35)
	fade.tween_property(_body_material, "albedo_color", _base_color, 0.25)
	for i: int in 4:
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(WIDTH, LENGTH)
		var mist := StandardMaterial3D.new()
		mist.albedo_texture = _art_material.albedo_texture if i == 0 and _art_material.albedo_texture != null else _body_material.albedo_texture
		if i == 0:
			sheet.size = ART_SIZE * 1.35
		mist.albedo_color = Color(0.7, 0.93, 1.0, 0.0)
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.cull_mode = BaseMaterial3D.CULL_DISABLED
		mist.no_depth_test = true  # il passe à travers les cartes
		mist.render_priority = 8 - i
		sheet.material = mist
		var ghost := MeshInstance3D.new()
		ghost.mesh = sheet
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(ghost)
		ghost.position = position + Vector3(0, 0.05, 0)
		var strength: float = 0.85 - 0.2 * i
		var fly: Tween = ghost.create_tween().set_speed_scale(1.0 / Tempo.FACTOR)
		fly.tween_interval(0.05 * i)
		fly.tween_property(mist, "albedo_color:a", strength, 0.1)
		fly.parallel().tween_property(ghost, "position", position + Vector3(0, 0.3, 0), 0.14).set_ease(Tween.EASE_OUT)
		fly.tween_property(ghost, "position", position + way + Vector3(0, 0.25, 0), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		fly.parallel().tween_property(ghost, "rotation:z", 0.25 * (1.0 if i % 2 == 0 else -1.0), 0.42)
		fly.parallel().tween_property(ghost, "scale", Vector3.ONE * 1.25, 0.42)
		fly.tween_property(mist, "albedo_color:a", 0.0, 0.16)
		fly.tween_callback(ghost.queue_free)


## Rancunier : la carte se cabre et vire au rouge avant de rendre le coup.
func bristle() -> void:
	if instant:
		return
	shake(Color(1.0, 0.1, 0.35))
	var swell: Tween = create_tween().set_trans(Tween.TRANS_BACK)
	swell.tween_property(self, "scale", Vector3.ONE * 1.18, Tempo.of(0.14)).set_ease(Tween.EASE_OUT)
	swell.tween_property(self, "scale", Vector3.ONE, Tempo.of(0.24)).set_ease(Tween.EASE_IN_OUT)


## Petit bond sur place : la carte soigne sa voisine.
func hop() -> void:
	if instant:
		return
	var home: Vector3 = position
	var jump: Tween = _tween()
	jump.tween_property(self, "position", home + Vector3(0, 0.22, 0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(self, "position", home, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## La carte sort toute petite d'une autre, saute, et file vers `target` en grandissant.
## `vanish` : elle disparaît en arrivant.
func come_out(target: Vector3, vanish: bool = false) -> void:
	if instant:
		position = target
		return
	scale = Vector3.ONE * 0.15
	var from: Vector3 = position
	var move: Tween = _tween()
	move.tween_property(self, "scale", Vector3.ONE * 0.8, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.parallel().tween_property(self, "position", from + Vector3(0, 0.45, 0.1), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move.tween_property(self, "position", target, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.parallel().tween_property(self, "scale", Vector3.ONE, 0.3)
	if vanish:
		move.tween_callback(queue_free)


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
	_show_cost(original)
	_show_art(original)
	_set_text_color(TEXT_DARK)
	_show_modifications(original, false)
	_wear(&"enemy" if side == Board.Side.ENEMY else &"player")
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
	for label: Label3D in [_name_label, _attack_label, _health_label]:
		label.modulate = color
		label.outline_modulate = color


## Écrit les sigils (à l'encre rouge et recousus s'ils sont greffés) et l'encadrement d'une
## carte modifiée. Les stats améliorées à l'établi restent normales : le vert est réservé aux
## bonus reçus pendant un combat.
func _show_modifications(data: CardData, dark: bool) -> void:
	_write_sigils(data, dark)
	_foil.visible = data.is_modified()
	var upgrades: int = data.attack_bonus + data.health_bonus
	_foil_material.set_shader_parameter("tier", float(clampi(upgrades, 1, MAX_FOIL)))
	_foil_material.set_shader_parameter("marks", float(mini(upgrades, MAX_FOIL)))
	_foil_material.set_shader_parameter("paper", FRAME_INKS[int(dark)][0])
	_foil_material.set_shader_parameter("ink", FRAME_INKS[int(dark)][1])
	_foil_material.set_shader_parameter("dim", 1.0)


## Les noms des sigils écrits sur la carte, dans l'ordre.
func written_sigils() -> Array[String]:
	var names: Array[String] = []
	for label: Label3D in _sigils.get_children():
		names.append(label.text)
	return names


func _write_sigils(data: CardData, dark: bool) -> void:
	for old: Node in _sigils.get_children():
		_sigils.remove_child(old)
		old.queue_free()
	var shown: Array[SigilData] = data.sigils.filter(func(sigil: SigilData) -> bool: return sigil != null)
	if shown.is_empty():
		return
	var columns: int = 2 if shown.size() >= SIGIL_COLUMNS_FROM else 1
	var rows: int = ceili(shown.size() / float(columns))
	var cell := Vector2(SIGIL_AREA.x / columns, SIGIL_AREA.y / rows)
	# La même taille pour tous : celle du nom le plus long.
	var font: Font = Style.body_font()
	var font_size: int = SIGIL_FONT
	var widest: float = 0.0
	for sigil: SigilData in shown:
		widest = maxf(widest, font.get_string_size(sigil.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, SIGIL_FONT).x * TEXT_PIXEL)
	font_size = floori(font_size * minf(1.0, minf((cell.x - 0.025) / widest, cell.y / (font.get_height(SIGIL_FONT) * TEXT_PIXEL))))
	for i: int in shown.size():
		@warning_ignore("integer_division")
		var row: int = i / columns
		var alone: bool = columns == 2 and i == shown.size() - 1 and i % 2 == 0  # seul sur sa ligne : au milieu
		var x: float = 0.0 if columns == 1 or alone else (i % 2 - 0.5) * cell.x
		var grafted: bool = data.grafted_sigils.has(shown[i])
		var label: Label3D = _make_label(Vector3(x, 0.0, (row - (rows - 1) / 2.0) * cell.y), font_size, false)
		label.reparent(_sigils, false)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.text = shown[i].display_name
		label.modulate = (TEXT_GRAFTED_ON_DARK if dark else TEXT_GRAFTED) if grafted else (TEXT_LIGHT if dark else TEXT_DARK)
		label.outline_size = 2
		label.outline_modulate = label.modulate
		if grafted:
			var width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * TEXT_PIXEL
			label.add_child(_stitches(width, font_size * TEXT_PIXEL, label.modulate))


## Une couture sous un sigil greffé : un fil, et des points en travers.
func _stitches(width: float, height: float, color: Color) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y: float = -height * 0.52
	var thread: float = height * 0.045
	var count: int = maxi(roundi(width / (height * 0.42)), 3)
	var strokes: Array[Array] = [[Vector2(-width / 2.0, y), Vector2(width / 2.0, y)]]
	for i: int in count:
		var x: float = lerpf(-width / 2.0, width / 2.0, (i + 0.5) / count)
		strokes.append([Vector2(x - height * 0.06, y - height * 0.11), Vector2(x + height * 0.06, y + height * 0.11)])
	for stroke: Array in strokes:
		var from: Vector2 = stroke[0]
		var to: Vector2 = stroke[1]
		var side_way: Vector2 = (to - from).orthogonal().normalized() * thread
		for point: Vector2 in [from - side_way, to - side_way, to + side_way, from - side_way, to + side_way, from + side_way]:
			tool.add_vertex(Vector3(point.x, point.y, 0.0))
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = color
	tool.set_material(look)
	var seam := MeshInstance3D.new()
	seam.mesh = tool.commit()
	seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return seam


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
	tween.tween_callback(func() -> void:
		_foil.visible = false)
	tween.tween_property(_body_material, "albedo_color", Color(0.03, 0.02, 0.04), 0.6)
	tween.parallel().tween_property(_art_material, "albedo_color", Color(0.03, 0.02, 0.04), 0.6)
	tween.parallel().tween_property(_edge_material, "albedo_color", Color(0.03, 0.02, 0.04), 0.6)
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
	_body_material = _paper()
	_edge_material = _paper()
	_back_material = _paper()
	_body = MeshInstance3D.new()
	_body.mesh = _card_mesh()
	_body.set_surface_override_material(0, _body_material)
	_body.set_surface_override_material(1, _edge_material)
	_body.set_surface_override_material(2, _back_material)
	_visual.add_child(_body)

	_frame_material = StandardMaterial3D.new()
	_frame_material.emission_enabled = true
	_frame_material.emission_energy_multiplier = 0.22
	_frame = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDTH + 0.055, LENGTH + 0.055)
	plane.material = _frame_material
	_frame.mesh = plane
	_frame.position.y = 0.002
	_frame.visible = false
	_visual.add_child(_frame)

	var top: float = THICKNESS + 0.002
	_art_material = StandardMaterial3D.new()
	_art_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_art_material.roughness = 0.75
	_art_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_art_material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_art_material.emission = Color.WHITE
	_art = MeshInstance3D.new()
	var art_plane := PlaneMesh.new()
	art_plane.size = ART_SIZE
	art_plane.material = _art_material
	_art.mesh = art_plane
	_art.position = Vector3(0, THICKNESS + 0.001, ART_Z)
	_visual.add_child(_art)
	_foil_material = ShaderMaterial.new()
	_foil_material.shader = preload("res://art/shaders/foil.gdshader")
	var foil_plane := PlaneMesh.new()
	foil_plane.size = ART_SIZE + Vector2(0.03, 0.03)
	foil_plane.material = _foil_material
	_foil = MeshInstance3D.new()
	_foil.mesh = foil_plane
	_foil.position = Vector3(0, THICKNESS + 0.0025, ART_Z)
	_foil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foil.visible = false
	_visual.add_child(_foil)
	_skulls = Node3D.new()
	_skulls.position = Vector3(0, top, STAT_Z)
	_visual.add_child(_skulls)
	_name_label = _make_label(Vector3(0, top, -0.346), 29, true)
	_name_label.line_spacing = -14.0
	_name_label.width = 0.5 / _name_label.pixel_size
	_sigils = Node3D.new()
	_sigils.position = Vector3(0, top, SIGIL_Z)
	_visual.add_child(_sigils)
	_attack_label = _make_label(Vector3(-STAT_X, top, STAT_Z), 58, true)
	_attack_label.width = (WIDTH / 2.0 - 0.02) / _attack_label.pixel_size
	_health_label = _make_label(Vector3(STAT_X, top, STAT_Z), 58, true)
	# Cette police descend bas : on remonte un peu les chiffres dans leur pastille.
	for label: Label3D in [_attack_label, _health_label]:
		label.offset = Vector2(0, 7)
	_health_label.width = (WIDTH / 2.0 - 0.02) / _health_label.pixel_size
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


func _paper() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 0.75
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	return material


## Le carton aux coins arrondis, le même pour toutes les cartes et les piles.
## Surfaces : 0 = face, 1 = tranche, 2 = dos.
static func _card_mesh(thickness: float = THICKNESS) -> ArrayMesh:
	if _meshes.has(thickness):
		return _meshes[thickness]
	var outline := PackedVector2Array()
	for corner: int in 4:
		var center: Vector2 = Vector2(WIDTH / 2.0 - CORNER, LENGTH / 2.0 - CORNER) * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][corner]
		for step: int in 6:
			outline.append(center + Vector2.from_angle((corner + step / 5.0) * PI / 2.0) * CORNER)
	var mesh := ArrayMesh.new()
	for part: int in 3:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in outline.size():
			var a: Vector2 = outline[i]
			var b: Vector2 = outline[(i + 1) % outline.size()]
			if part == 1:
				tool.set_normal(Vector3(a.x + b.x, 0, a.y + b.y).normalized())
				for point: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, thickness, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, thickness, b.y), Vector3(a.x, thickness, a.y)]:
					tool.add_vertex(point)
				continue
			var top: bool = part == 0
			tool.set_normal(Vector3.UP if top else Vector3.DOWN)
			for point: Vector2 in ([Vector2.ZERO, a, b] if top else [Vector2.ZERO, b, a]):
				var u: float = point.x / WIDTH + 0.5
				tool.set_uv(Vector2(u if top else 1.0 - u, point.y / LENGTH + 0.5))
				tool.add_vertex(Vector3(point.x, thickness if top else 0.0, point.y))
		tool.commit(mesh)
	_meshes[thickness] = mesh
	return mesh


static var _meshes: Dictionary = {}


## Une pile de cartes face cachée (deck, Ordures, défausse), épaisse de `thickness`.
static func make_pile(look: StringName, thickness: float) -> MeshInstance3D:
	var pile := MeshInstance3D.new()
	pile.mesh = _card_mesh(thickness)
	var top := StandardMaterial3D.new()
	top.albedo_texture = BACKS[look]
	top.roughness = 0.75
	top.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color("e2cfa2")
	pile.set_surface_override_material(0, top)
	pile.set_surface_override_material(1, edge)
	pile.set_surface_override_material(2, edge)
	return pile


## La carte arrive face cachée et se retourne pendant son trajet.
func flip_in(duration: float = 0.35) -> void:
	if instant:
		return
	rotation.z = PI
	_tween().tween_property(self, "rotation:z", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Texte posé à plat sur la carte, lisible depuis le côté du joueur.
func _make_label(at: Vector3, font_size: int, bold: bool) -> Label3D:
	var label := Label3D.new()
	label.position = at
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.pixel_size = TEXT_PIXEL
	label.font_size = font_size
	label.font = Style.title_font() if bold else Style.body_font()
	label.outline_size = 0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.modulate = Color(0.12, 0.1, 0.08)
	label.width = (WIDTH - 0.06) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.double_sided = false
	if bold:
		label.outline_size = 1
		label.outline_modulate = Color(0.12, 0.1, 0.08)
	_visual.add_child(label)
	return label


func _on_area_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
