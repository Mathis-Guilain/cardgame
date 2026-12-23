class_name Room
extends Node3D
## Le décor autour de la table : le stand devant le garage (zone 1, dehors, de jour puis
## de nuit), l'intérieur du garage (zone 2), la serre (zone 3), la chambre froide
## (zone 4, voir ColdRoom), le grenier (zone 5, voir Attic), la salle des souvenirs
## (zone 6, voir MemoryRoom) ou le vide blanc (zone 7, voir VoidRoom). Affichage seulement.
##
## Il gère aussi toute la lumière : `set_focus` assombrit la pièce pour ne garder que
## le chemin, `set_mood` donne l'ambiance (normale, étrange, victoire, défaite).

enum Mood { NORMAL, STRANGE, WON, LOST }

const FLOOR_Y: float = -1.9
const WALL_Z: float = -6.4
## Dans le garage : place de la porte de sortie, au mur de droite.
const EXIT_Z: float = -2.6
## Dans la chambre froide, on sort par le plafond : place de la trappe.
const HATCH := Vector3(2.6, 3.9, -2.5)
## Dans la serre, on sort par le sol, derrière la table : place et côté de la trappe.
const FLOOR_HATCH := Vector3(1.8, FLOOR_Y, -3.15)
const HATCH_SIZE: float = 1.2
## Où est le soleil derrière les vitres de la serre.
const GREENHOUSE_SUN := Vector3(0.30, 0.17, -1.0)
const CANDLE: float = 0.75
const RIM: float = 1.5
## Part de la lumière ambiante gardée : le reste de la pièce est presque noir.
const AMBIENT: float = 0.3
## Les lieux trop sombres, un peu éclaircis : [lampe, lumière ambiante, lumières du décor, visages].
## &"night" : le stand une fois la nuit tombée (dont le combat du premier mini-boss).
const LIFTS: Dictionary = {
	&"night": [1.35, 2.2, 1.7, 2.0],
	&"garage": [1.18, 1.7, 1.35, 1.4],
	&"greenhouse": [1.0, 1.5, 1.0, 1.3],
}

## [énergie de la lampe, sa couleur, lumière ambiante]
const MOODS: Dictionary = {
	Mood.NORMAL: [6.6, Color(1.0, 0.84, 0.62), 0.8],
	Mood.STRANGE: [3.2, Color(0.7, 0.68, 0.95), 0.4],
	Mood.WON: [8.6, Color(1.0, 0.84, 0.5), 1.0],
	Mood.LOST: [2.8, Color(1.0, 0.36, 0.24), 0.24],
}

var instant: bool = false
var lamp: SpotLight3D
var environment: Environment
var mood: int = Mood.NORMAL
var focus: float = 0.0
## 1 = plein jour, 0 = la nuit tombe (zone 1). Suivi au prochain changement de lumière.
var day: float = 1.0

var _decor: Node3D
var _shade: Node3D
var _outdoor: bool = true
## La serre : il y fait toujours grand jour, le soleil traverse les vitres.
var _sunlit: bool = false
## Le stand en plein soleil (voir `show_sun`).
var _bright: bool = false
var _place: StringName = &""
## Ce qui bouge doucement (feuilles, lampes suspendues).
var _swaying: Array[Node3D] = []
## Lumières du décor et leur énergie normale : { lumière : énergie }.
var _lights: Dictionary = {}
var _flicker: OmniLight3D
## La porte vers la zone suivante (null : pas encore de suite) et ce qui la cache.
var _exit_door: Node3D
var _exit_cover: Node3D
## Zone 4 : le plafond, plus bas que la caméra quand on se penche sur la table.
var _ceiling: Node3D
var _day: float = 1.0
var _sun: DirectionalLight3D
## Ce qui éclaire l'adversaire : une lueur par en dessous, un liseré par derrière.
var _candle: OmniLight3D
var _rim: OmniLight3D
var _sky: ShaderMaterial
var _flies: CPUParticles3D
## Le sol du vide blanc : il change de lumière avec le ciel (null dans les autres zones).
var _blank_ground: StandardMaterial3D
## L'écran de la salle des souvenirs (null dans les autres zones).
var screen: MovieScreen
## Ce qui bouge autour de la table (chat, canard, goutte d'eau…).
var life: RoomLife
var _energy: float = 5.2
var _ambient: float = 0.8
## Coup de pouce donné aux lumières du décor (voir LIFTS).
var _lift: float = 1.0
var _tween: Tween
var _time: float = 0.0


func _init() -> void:
	environment = Environment.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 5.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_strength = 1.05
	environment.glow_bloom = 0.05
	environment.glow_hdr_threshold = 1.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Le noir s'accumule dans les coins et sous les objets.
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.8
	environment.ssao_power = 1.7
	environment.ssao_light_affect = 0.25
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.1
	environment.adjustment_saturation = 0.94
	# L'air est chargé de poussière : on voit le faisceau de la lampe.
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.012
	environment.volumetric_fog_albedo = Color(0.85, 0.8, 0.72)
	environment.volumetric_fog_anisotropy = 0.35
	environment.volumetric_fog_length = 22.0
	environment.volumetric_fog_ambient_inject = 0.0
	environment.volumetric_fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	# La lampe au-dessus de la table : c'est elle qui éclaire le jeu.
	# Son cône s'arrête aux mains de l'adversaire : son visage reste dans la pénombre.
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0, 4.3, 0.75)
	lamp.rotation_degrees = Vector3(-90, 0, 0)
	lamp.spot_range = 10.0
	lamp.spot_attenuation = 0.8
	lamp.spot_angle = 52.0
	lamp.spot_angle_attenuation = 3.2
	lamp.light_volumetric_fog_energy = 0.7
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.8
	lamp.light_size = 0.16
	add_child(lamp)
	# Une lueur basse, comme une bougie posée au bord de la table : elle sculpte les visages.
	_candle = Props.light(self, Vector3(0.55, 0.75, -1.75), Color(1.0, 0.62, 0.34), CANDLE, 3.0)
	_candle.light_volumetric_fog_energy = 0.0
	# Et un liseré froid derrière l'adversaire, pour détacher sa silhouette.
	_rim = Props.light(self, Vector3(-1.5, 2.9, -4.7), Color(0.5, 0.62, 0.85), RIM, 4.2)
	_rim.light_volumetric_fog_energy = 0.4
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, 34, 0)
	_sun.light_color = Color(0.94, 0.9, 0.8)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 24.0
	_sun.visible = false
	add_child(_sun)
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://art/shaders/sky.gdshader")
	environment.sky = Sky.new()
	environment.sky.sky_material = _sky
	environment.fog_sky_affect = 0.0
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED  # sinon le ciel blanchit tout
	_build_shade()


## Construit le décor de la zone (rien si c'est déjà le bon).
## `place` : &"stand" (zone 1), &"garage" (zone 2), &"greenhouse" (zone 3),
## &"cold_room" (zone 4), &"attic" (zone 5), &"memories" (zone 6) ou &"void" (zone 7).
func build(place: StringName) -> void:
	if place == _place:
		return
	_place = place
	_outdoor = place == &"stand"
	_sunlit = place == &"greenhouse"
	_bright = false
	_sky.set_shader_parameter("sun_way", GREENHOUSE_SUN)
	_sun.rotation_degrees = Vector3(-34, 163, 0) if _sunlit else Vector3(-52, 34, 0)
	_sun.light_color = Color(1.0, 0.88, 0.64) if _sunlit else Color(0.94, 0.9, 0.8)
	_sky.set_shader_parameter("sun", 1.0 if _sunlit else 0.0)
	_sky.set_shader_parameter("day_low", Color(0.98, 0.86, 0.6) if _sunlit else Color(0.5, 0.5, 0.45))
	_sky.set_shader_parameter("day_high", Color(0.26, 0.52, 0.76) if _sunlit else Color(0.2, 0.24, 0.28))
	if _sunlit:
		_sky.set_shader_parameter("day", 1.0)
	_swaying.clear()
	_lights.clear()
	_flicker = null
	_flies = null
	_exit_door = null
	_exit_cover = null
	_ceiling = null
	screen = null
	_blank_ground = null
	environment.fog_light_energy = 1.0
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if _decor != null:
		_decor.queue_free()
	_decor = Node3D.new()
	add_child(_decor)
	match place:
		&"stand": _build_stand()
		&"greenhouse": _build_greenhouse()
		&"cold_room":
			ColdRoom.set_air(environment)
			ColdRoom.build(_decor, _swaying)
			_ceiling_hatch()
		&"attic":
			Attic.set_air(environment)
			Attic.build(_decor, _swaying)
			_mirror_door()
		&"memories":
			MemoryRoom.set_air(environment)
			screen = MemoryRoom.build(_decor, _swaying)
			screen.instant = instant
			_white_door()
		&"void":
			VoidRoom.set_air(environment)
			_blank_ground = VoidRoom.build(_decor, _swaying)
		_: _build_garage()
	RoomDetails.add(place, _decor, _swaying)
	life = RoomLife.new(place)
	_decor.add_child(life)
	for node: Node in _decor.find_children("*", "Light3D", true, false):
		_lights[node] = (node as Light3D).light_energy
	_apply()


# --- Porte vers la zone suivante -------------------------------------------------

## Où passe la caméra pour sortir : [devant la porte, de l'autre côté].
func exit_views() -> Array[Transform3D]:
	if _outdoor:
		return [_view(Vector3(0, 1.3, 1.6), Vector3(0, -0.2, WALL_Z)), _view(Vector3(0, -0.45, WALL_Z + 0.5), Vector3(0, -0.5, WALL_Z - 3.0))]
	if _place == &"cold_room":
		return [_view(Vector3(1.4, 1.0, 1.0), HATCH + Vector3(0, -0.5, 0)), _view(HATCH + Vector3(0, -0.7, 0.35), HATCH + Vector3(0, 3.0, -0.6))]
	if _place == &"greenhouse":
		return [_view(FLOOR_HATCH + Vector3(0, 3.1, 0.65), FLOOR_HATCH + Vector3(0, 0, -0.15)), _view(FLOOR_HATCH + Vector3(0, 0.35, 0.12), FLOOR_HATCH + Vector3(0, -3.0, -0.2))]
	if _place in [&"attic", &"memories"]:
		return [_view(Vector3(0, 1.55, 0.6), Vector3(0, -0.1, WALL_Z)), _view(Vector3(0, 0.15, WALL_Z + 0.75), Vector3(0, 0.0, WALL_Z - 3.0))]
	return [_view(Vector3(2.4, 1.7, 0.6), Vector3(7.4, -0.5, EXIT_Z)), _view(Vector3(6.9, -0.35, EXIT_Z), Vector3(9.0, -0.4, EXIT_Z))]


func _view(eye: Vector3, goal: Vector3) -> Transform3D:
	return Transform3D(Basis(), eye).looking_at(goal, Vector3.UP)


## La porte s'ouvre en `duration` secondes : celle du garage bascule ; dans le garage, la
## bâche tombe et la porte vitrée pivote.
func open_exit(duration: float) -> void:
	if _exit_door == null:
		return
	if _place == &"cold_room":  # la trappe tombe, puis l'échelle descend toute seule
		var drop: Tween = create_tween()
		drop.tween_property(_exit_door, "rotation:x", deg_to_rad(104.0), duration * 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		drop.tween_property(_exit_cover, "position:y", 0.0, duration * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	if _place == &"greenhouse":  # la trappe colle, puis se rabat vers le fond
		var lift: Tween = create_tween()
		for angle: float in [-7.0, -2.0]:
			lift.tween_property(_exit_door, "rotation:x", deg_to_rad(angle), duration * 0.14)
		lift.tween_property(_exit_door, "rotation:x", deg_to_rad(-112.0), duration * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	if _place == &"attic":  # le miroir glisse sur le côté, puis la porte s'ouvre
		var slide: Tween = create_tween().set_parallel(true)
		slide.tween_property(_exit_cover, "position:x", 2.15, duration * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		slide.tween_property(_exit_door, "rotation:y", deg_to_rad(-105.0), duration * 0.5).set_delay(duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	if _place == &"memories":  # le rideau s'écarte, et la porte blanche s'ouvre
		var part: Tween = create_tween().set_parallel(true)
		for side: float in [-1.0, 1.0]:
			var cloth := _decor.get_node("CurtainLeft" if side < 0.0 else "CurtainRight") as Node3D
			part.tween_property(cloth, "scale:x", 0.3, duration * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			part.tween_property(cloth, "position:x", side * 1.62 * 0.7, duration * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		part.tween_property(_exit_door, "rotation:y", deg_to_rad(-100.0), duration * 0.5).set_delay(duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	if _exit_cover == null:
		var tilt: Tween = create_tween()
		for angle: float in [-6.0, -4.0]:  # elle grince d'abord
			tilt.tween_property(_exit_door, "rotation:x", deg_to_rad(angle), duration * 0.12)
		tilt.tween_property(_exit_door, "rotation:x", deg_to_rad(-86.0), duration * 0.76).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	var fall: Tween = create_tween().set_parallel(true)
	fall.tween_property(_exit_cover, "position:y", FLOOR_Y - 1.45, duration * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_exit_cover, "rotation:x", 0.25, duration * 0.4)
	fall.tween_property(_exit_door, "rotation:y", deg_to_rad(-100.0), duration * 0.55).set_delay(duration * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## La porte du garage se referme (fin de l'enfant libéré).
func close_exit(duration: float) -> void:
	if _exit_door == null:
		return
	var tilt: Tween = create_tween()
	tilt.tween_property(_exit_door, "rotation:x", 0.0, duration).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Cache tout le décor (la fin dans le blanc : il ne reste que la couleur du fond).
func show_decor(on: bool) -> void:
	if _decor != null:
		_decor.visible = on


## Le soleil au-dessus du garage, le temps de la fin : au stand, le ciel est voilé d'habitude.
func show_sun(on: bool) -> void:
	if _place != &"stand":
		return
	_sky.set_shader_parameter("sun", 1.0 if on else 0.0)
	_sky.set_shader_parameter("sun_way", Vector3(0.55, 0.55, -1.0) if on else GREENHOUSE_SUN)
	_sky.set_shader_parameter("day_low", Color(0.95, 0.84, 0.6) if on else Color(0.5, 0.5, 0.45))
	_sky.set_shader_parameter("day_high", Color(0.26, 0.5, 0.72) if on else Color(0.2, 0.24, 0.28))
	_bright = on
	_apply()


## Dans le garage, au mur de droite : une porte vitrée d'où vient le jour, sous une bâche.
func _greenhouse_door() -> void:
	var frame := Node3D.new()
	frame.position = Vector3(7.42, FLOOR_Y, EXIT_Z)
	frame.rotation.y = -PI / 2.0  # face à la table
	_decor.add_child(frame)
	var iron: Material = Props.plain(Color(0.55, 0.62, 0.54), 0.6, 0.2)
	Props.box(frame, Vector3(1.9, 2.9, 0.02), Vector3(0, 1.45, 0.0), Props.glowing(Color(0.95, 0.82, 0.5), 1.1))
	for i: int in 5:  # des feuilles, de l'autre côté
		var leaf: MeshInstance3D = Props.ball(frame, 0.5, Vector3(-0.8 + 0.4 * i, 0.6 + 0.5 * (i % 2), 0.02), Props.plain(Color(0.2, 0.36, 0.15)), Vector3(0.35, 1.5, 0.03))
		leaf.rotation.z = 0.5 * sin(i * 2.0)
	for x: float in [-1.05, 1.05]:
		Props.box(frame, Vector3(0.16, 3.1, 0.2), Vector3(x, 1.55, 0.05), iron)
	Props.box(frame, Vector3(2.26, 0.16, 0.2), Vector3(0, 3.02, 0.05), iron)
	_exit_door = Node3D.new()
	_exit_door.position = Vector3(-0.96, 0, 0.1)
	frame.add_child(_exit_door)
	for x: float in [0.04, 0.96, 1.88]:
		Props.box(_exit_door, Vector3(0.08, 2.86, 0.07), Vector3(x, 1.45, 0), iron)
	for y: float in [0.06, 1.0, 1.95, 2.84]:
		Props.box(_exit_door, Vector3(1.9, 0.08, 0.07), Vector3(0.96, y, 0), iron)
	Props.ball(_exit_door, 0.07, Vector3(1.72, 1.3, 0.1), Props.plain(Color(0.8, 0.6, 0.25), 0.3, 0.6))
	_exit_cover = Node3D.new()
	_exit_cover.position = Vector3(0, 0, 0.3)
	frame.add_child(_exit_cover)
	var cloth: Material = Props.speckle(Color(0.3, 0.4, 0.5), Color(0.24, 0.32, 0.42), 2.0, 20.0)
	for i: int in 9:  # les plis de la bâche
		Props.tube(_exit_cover, 0.15, 0.19, 2.75 + 0.1 * (i % 3), Vector3(-1.12 + 0.28 * i, 1.6 - 0.05 * (i % 3), 0.02 * (i % 2)), cloth, 10)
	Props.light(_decor, Vector3(6.6, 0.2, EXIT_Z), Color(1.0, 0.85, 0.5), 0.9, 3.2)


## Dans la serre : une trappe de bois dans la terre, bordée de givre. Dessous, un puits glacé
## et une échelle qui descend dans la chambre froide.
func _floor_hatch() -> void:
	var frame := Node3D.new()
	frame.position = FLOOR_HATCH
	_decor.add_child(frame)
	var wood: Material = Props.wood(Color(0.42, 0.29, 0.19), 0.3)
	var iron: Material = Props.plain(Color(0.34, 0.36, 0.38), 0.5, 0.5)
	var ice: Material = Props.plain(Color(0.86, 0.95, 1.0), 0.15)
	var wall: Material = Props.speckle(Color(0.4, 0.52, 0.6), Color(0.62, 0.76, 0.84), 1.2, 12.0)
	var half: float = HATCH_SIZE / 2.0
	const DEEP: float = 4.2
	for side: float in [-1.0, 1.0]:  # le puits, puis le cadre
		Props.box(frame, Vector3(0.1, DEEP, HATCH_SIZE + 0.2), Vector3(side * (half + 0.05), -DEEP / 2.0, 0), wall)
		Props.box(frame, Vector3(HATCH_SIZE, DEEP, 0.1), Vector3(0, -DEEP / 2.0, side * (half + 0.05)), wall)
		Props.box(frame, Vector3(0.14, 0.12, HATCH_SIZE + 0.28), Vector3(side * (half + 0.07), 0.04, 0), wood)
		Props.box(frame, Vector3(HATCH_SIZE, 0.12, 0.14), Vector3(0, 0.04, side * (half + 0.07)), wood)
	Props.box(frame, Vector3(HATCH_SIZE, 0.04, HATCH_SIZE), Vector3(0, -DEEP, 0), Props.glowing(Color(0.45, 0.75, 0.95), 1.0))
	for x: float in [-0.3, 0.3]:  # l'échelle, contre le bord du fond
		Props.rod(frame, Vector3(x, -0.12, -half + 0.12), Vector3(x, -DEEP, -half + 0.12), 0.035, wood)
	for i: int in 11:
		Props.rod(frame, Vector3(-0.3, -0.3 - 0.36 * i, -half + 0.12), Vector3(0.3, -0.3 - 0.36 * i, -half + 0.12), 0.025, wood)
	for i: int in 28:  # le givre déborde sur la terre
		var turn: float = TAU * i / 28.0
		var out := Vector3(cos(turn), 0, sin(turn))
		var edge: Vector3 = out * (half + 0.16) / maxf(absf(out.x), absf(out.z))
		var spike: MeshInstance3D = Props.tube(frame, 0.0, 0.035, 0.12 + 0.05 * (i % 3), edge + Vector3(0, 0.05, 0), ice, 5)
		spike.rotation = Vector3(out.z * 0.5, 0, -out.x * 0.5)
	_exit_door = Node3D.new()  # les gonds sont au fond
	_exit_door.position = Vector3(0, 0.08, -half)
	frame.add_child(_exit_door)
	for i: int in 5:
		Props.box(_exit_door, Vector3(HATCH_SIZE / 5.0 - 0.012, 0.07, HATCH_SIZE), Vector3((i - 2) * HATCH_SIZE / 5.0, 0, half), wood)
	for z: float in [0.22, HATCH_SIZE - 0.22]:
		Props.box(_exit_door, Vector3(HATCH_SIZE - 0.06, 0.02, 0.09), Vector3(0, 0.042, z), iron)
	Props.ring(_exit_door, 0.07, 0.105, Vector3(0, 0.055, HATCH_SIZE - 0.4), Props.plain(Color(0.8, 0.6, 0.25), 0.3, 0.6))
	Props.light(frame, Vector3(0, -0.9, 0), Color(0.5, 0.85, 1.0), 1.6, 2.6)


## Un sol de `size`, en quatre morceaux autour du trou de la trappe. `at` : son centre.
func _floor_around_hatch(size: Vector3, at: Vector3, material: Material) -> void:
	var half: float = HATCH_SIZE / 2.0
	var left: float = at.x - size.x / 2.0
	var right: float = at.x + size.x / 2.0
	var back: float = at.z - size.z / 2.0
	var front: float = at.z + size.z / 2.0
	var hole := Rect2(FLOOR_HATCH.x - half, FLOOR_HATCH.z - half, HATCH_SIZE, HATCH_SIZE)
	var tool := SurfaceTool.new()  # un seul maillage : la terre se raccorde
	for part: Rect2 in [Rect2(left, back, hole.position.x - left, size.z), Rect2(hole.end.x, back, right - hole.end.x, size.z),
			Rect2(hole.position.x, back, HATCH_SIZE, hole.position.y - back), Rect2(hole.position.x, hole.end.y, HATCH_SIZE, front - hole.end.y)]:
		var middle: Vector2 = part.get_center()
		var slab := BoxMesh.new()
		slab.size = Vector3(part.size.x, size.y, part.size.y)
		tool.append_from(slab, 0, Transform3D(Basis(), Vector3(middle.x - at.x, 0, middle.y - at.z)))
	tool.set_material(material)
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	ground.position = at
	_decor.add_child(ground)


## Le plafond ne se voit que d'en dessous : sinon il passerait entre les yeux et la table.
func show_ceiling_from(eye: Vector3) -> void:
	if _ceiling != null:
		_ceiling.visible = eye.y < HATCH.y - 0.2


## Au plafond de la chambre froide : une trappe de bois, et l'échelle du grenier au-dessus.
func _ceiling_hatch() -> void:
	var frame := Node3D.new()
	frame.position = HATCH
	_decor.add_child(frame)
	_ceiling = frame
	var wood: Material = Props.wood(Color(0.5, 0.33, 0.22), 0.25)
	var panel: Material = Props.speckle(Color(0.6, 0.71, 0.78), Color(0.7, 0.81, 0.87), 0.7, 9.0)
	for side: float in [-1.0, 1.0]:
		for plate: MeshInstance3D in [Props.box(frame, Vector3(9.0, 0.12, 12.0), Vector3(side * 5.2, 0.06, 0), panel), Props.box(frame, Vector3(1.4, 0.12, 5.3), Vector3(0, 0.06, side * 3.35), panel)]:
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # la lampe de la table est au-dessus
		Props.box(frame, Vector3(0.12, 0.2, 1.42), Vector3(side * 0.71, 0.02, 0), wood)
		Props.box(frame, Vector3(1.54, 0.2, 0.12), Vector3(0, 0.02, side * 0.69), wood)
	Props.box(frame, Vector3(3.2, 0.05, 2.8), Vector3(0, 2.6, 0), Props.glowing(Color(1.0, 0.7, 0.42), 1.1))  # la lumière d'en haut
	_exit_door = Node3D.new()
	_exit_door.position = Vector3(0, -0.02, -0.62)
	frame.add_child(_exit_door)
	Props.box(_exit_door, Vector3(1.3, 0.08, 1.26), Vector3(0, 0, 0.63), wood)
	Props.ring(_exit_door, 0.07, 0.11, Vector3(0, -0.1, 1.1), Props.plain(Color(0.8, 0.6, 0.25), 0.3, 0.6)).rotation.z = PI / 2.0
	_exit_cover = Node3D.new()  # l'échelle, cachée au-dessus
	_exit_cover.position = Vector3(0, 5.9, 0)
	frame.add_child(_exit_cover)
	for x: float in [-0.36, 0.36]:
		Props.rod(_exit_cover, Vector3(x, 0.5, -0.4), Vector3(x, -5.75, 0.35), 0.05, wood)
	for i: int in 13:
		var t: float = (i + 0.5) / 13.0
		Props.rod(_exit_cover, Vector3(-0.36, lerpf(0.5, -5.75, t), lerpf(-0.4, 0.35, t)), Vector3(0.36, lerpf(0.5, -5.75, t), lerpf(-0.4, 0.35, t)), 0.035, wood)


## Au fond du grenier : un grand miroir sur pied, et derrière lui, une porte de cinéma.
func _mirror_door() -> void:
	var frame := Node3D.new()
	frame.position = Vector3(0, FLOOR_Y, WALL_Z + 0.18)
	_decor.add_child(frame)
	var gold: Material = Props.plain(Color(0.78, 0.58, 0.26), 0.4, 0.4)
	var red: Material = Props.plain(Color(0.5, 0.12, 0.16), 0.6)
	Props.box(frame, Vector3(1.6, 3.0, 0.02), Vector3(0, 1.5, 0), Props.glowing(Color(1.0, 0.62, 0.4), 1.0))
	for x: float in [-0.88, 0.88]:
		Props.box(frame, Vector3(0.16, 3.16, 0.14), Vector3(x, 1.58, 0.03), gold)
	Props.box(frame, Vector3(1.92, 0.16, 0.14), Vector3(0, 3.08, 0.03), gold)
	_exit_door = Node3D.new()
	_exit_door.position = Vector3(-0.8, 0, 0.08)
	frame.add_child(_exit_door)
	Props.box(_exit_door, Vector3(1.6, 3.0, 0.08), Vector3(0.8, 1.5, 0), red)
	for y: float in [0.85, 2.1]:  # capitonnée, avec des clous dorés
		for i: int in 8:
			Props.ball(_exit_door, 0.035, Vector3(0.2 + 0.4 * (i % 4), y + 0.45 * (i / 4) - 0.2, 0.05), gold)
	Props.tube(_exit_door, 0.15, 0.15, 0.03, Vector3(0.8, 2.55, 0.05), Props.glowing(Color(1.0, 0.8, 0.5), 0.7), 20).rotation.x = PI / 2.0
	Props.ball(_exit_door, 0.06, Vector3(1.42, 1.4, 0.1), gold)
	_exit_cover = Node3D.new()
	_exit_cover.position = Vector3(0, 0, 0.3)
	frame.add_child(_exit_cover)
	var glass: Material = Props.plain(Color(0.34, 0.4, 0.5), 0.12, 0.35)
	Props.box(_exit_cover, Vector3(1.7, 3.3, 0.06), Vector3(0, 1.7, 0), glass)
	for i: int in 3:  # des reflets
		var glint: MeshInstance3D = Props.box(_exit_cover, Vector3(0.05 + 0.05 * i, 1.5, 0.004), Vector3(-0.45 + 0.2 * i, 2.0, 0.034), Props.plain(Color(0.55, 0.62, 0.72), 0.2))
		glint.rotation.z = -0.35
		glint.set_meta(&"no_ink", true)
	for x: float in [-0.92, 0.92]:
		Props.box(_exit_cover, Vector3(0.16, 3.5, 0.12), Vector3(x, 1.72, 0.02), gold)
	for y: float in [0.05, 3.42]:
		Props.box(_exit_cover, Vector3(1.98, 0.16, 0.12), Vector3(0, y, 0.02), gold)
	Props.ball(_exit_cover, 0.24, Vector3(0, 3.6, 0.03), gold, Vector3(1.5, 0.7, 0.4))


## Au fond du cinéma, derrière le rideau : une porte blanche, et du blanc derrière.
func _white_door() -> void:
	var frame := Node3D.new()
	frame.position = Vector3(0, FLOOR_Y, WALL_Z + 0.25)
	_decor.add_child(frame)
	var white: Material = Props.plain(Color(0.92, 0.93, 0.95), 0.6)
	Props.box(frame, Vector3(1.5, 2.9, 0.01), Vector3(0, 1.45, 0), Props.glowing(Color(0.95, 0.97, 1.0), 1.5))
	for x: float in [-0.8, 0.8]:
		Props.box(frame, Vector3(0.12, 3.0, 0.08), Vector3(x, 1.5, 0.02), white)
	Props.box(frame, Vector3(1.72, 0.12, 0.08), Vector3(0, 3.0, 0.02), white)
	_exit_door = Node3D.new()
	_exit_door.position = Vector3(-0.74, 0, 0.05)
	frame.add_child(_exit_door)
	Props.box(_exit_door, Vector3(1.48, 2.9, 0.05), Vector3(0.74, 1.45, 0), white)
	Props.ball(_exit_door, 0.05, Vector3(1.32, 1.35, 0.06), Props.plain(Color(0.8, 0.6, 0.25), 0.3, 0.6))


# --- Lumière -------------------------------------------------------------------

func set_mood(new_mood: int, duration: float = 0.0) -> void:
	mood = new_mood
	_go_to(duration)


## 1 = toute la pièce est dans le noir (sauf ce qui a sa propre lumière), 0 = normal.
func set_focus(amount: float, duration: float = 0.0) -> void:
	focus = amount
	_go_to(duration)


func _go_to(duration: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	var wanted: Array = MOODS[mood]
	var energy: float = lerpf(wanted[0], 0.35, focus)
	var ambient: float = lerpf(wanted[2], 0.1, focus)
	if duration <= 0.0 or instant or not is_inside_tree():
		_energy = energy
		_ambient = ambient
		_day = day
		lamp.light_color = wanted[1]
		_apply()
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "_energy", energy, duration)
	_tween.tween_property(self, "_ambient", ambient, duration)
	_tween.tween_property(self, "_day", day, duration)
	_tween.tween_property(lamp, "light_color", wanted[1], duration)
	_tween.tween_method(func(_v: float) -> void: _apply(), 0.0, 1.0, duration)


func _apply() -> void:
	var sunny: float = _day if _outdoor else (1.0 if _sunlit else 0.0)
	if life != null:
		life.day = _day
	var lift: Array = LIFTS.get(&"night" if _outdoor else _place, [1.0, 1.0, 1.0, 1.0])
	if _outdoor:
		lift = lift.map(func(gain: float) -> float: return lerpf(gain, 1.0, sunny))
	_lift = lift[2]
	lamp.light_energy = _energy * lerpf(1.0, 0.72, sunny) * lift[0]
	environment.ambient_light_energy = _ambient * lerpf(AMBIENT, 1.0 if _bright else 0.62, sunny) * (2.6 if _place == &"void" else 1.0) * lift[1]
	var level: float = clampf(_ambient / 0.8, 0.0, 1.3)
	for light: Light3D in _lights:
		light.light_energy = float(_lights[light]) * level * lerpf(0.8, 0.3, sunny) * _lift
	_candle.light_energy = CANDLE * clampf(level, 0.35, 1.2) * lift[3]
	_rim.light_energy = RIM * clampf(level, 0.3, 1.1) * lift[3]
	environment.background_energy_multiplier = clampf(level, 0.25, 1.0)
	if _blank_ground != null:  # le ciel, le sol et le brouillard restent d'une seule couleur
		var white: float = clampf(level, 0.5, 1.0)
		environment.background_energy_multiplier = white
		environment.fog_light_energy = white
		_blank_ground.albedo_color = Color(VoidRoom.WHITE * white, 1.0)
	_sun.visible = sunny > 0.01
	_sun.light_energy = (1.25 if _sunlit or _bright else 0.5) * sunny * clampf((_energy - 0.35) / 4.85, 0.0, 1.3)
	if _outdoor:
		environment.ambient_light_color = Color(0.4, 0.38, 0.56).lerp(Color(0.6, 0.64, 0.66), sunny)
		environment.fog_light_color = Color(0.2, 0.16, 0.26).lerp(Color(0.5, 0.52, 0.5), sunny) * lerpf(0.25, 1.0, minf(level, 1.0))
		environment.fog_density = lerpf(0.034, 0.02, sunny)
		_sky.set_shader_parameter("day", sunny)
		if _flies != null:
			_flies.visible = sunny < 0.5


func _process(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d() if _ceiling != null else null
	if eye != null:
		show_ceiling_from(eye.global_position)
	_time += delta
	# La flamme vacille.
	_candle.position.y = 0.75 + 0.03 * sin(_time * 7.3) + 0.02 * sin(_time * 12.1)
	# La lampe se balance à peine ; dans le garage, le néon clignote de temps en temps.
	_shade.rotation.z = 0.025 * sin(_time * 0.9)
	for i: int in _swaying.size():
		_swaying[i].rotation.z = 0.045 * sin(_time * (0.7 + 0.13 * (i % 4)) + i * 1.7)
	if _flicker != null and _lights.has(_flicker):
		var blink: float = 1.0 if fmod(_time, 7.0) > 0.35 else (0.35 if fmod(_time * 13.0, 1.0) < 0.5 else 0.9)
		_flicker.light_energy = float(_lights[_flicker]) * clampf(_ambient / 0.8, 0.0, 1.3) * blink * _lift


## L'abat-jour, au-dessus du champ de la caméra : on ne voit que son fil et son bord.
func _build_shade() -> void:
	_shade = Node3D.new()
	_shade.position = Vector3(0, 8.0, 0.9)
	add_child(_shade)


# --- Zone 1 : le stand devant le garage ------------------------------------------

func _build_stand() -> void:
	environment.background_mode = Environment.BG_SKY
	environment.fog_enabled = true
	var grass: Material = Props.surface(&"grass", Color(0.26, 0.3, 0.15), Color(0.33, 0.27, 0.16), 0.7, 0.45, 1.4)
	Props.box(_decor, Vector3(60, 0.2, 40), Vector3(0, FLOOR_Y - 0.1, -12), grass)
	_hills()
	# L'allée en dalles qui mène à la porte.
	var slab: Material = Props.speckle(Color(0.42, 0.39, 0.4), Color(0.33, 0.3, 0.33), 1.5, 18.0)
	for row: int in 5:
		for column: int in 3:
			Props.box(_decor, Vector3(1.5, 0.06, 1.1), Vector3((column - 1) * 1.58, FLOOR_Y + 0.03, WALL_Z + 1.0 + row * 1.18), slab)
	_build_facade()
	for spot: Vector3 in [Vector3(-8.2, 5.0, -8.0), Vector3(8.8, 5.2, -7.8), Vector3(-5.9, 2.2, -3.4)]:
		_tree(Vector3(spot.x, FLOOR_Y, spot.z), spot.y)
	_round_tree(Vector3(-6.0, FLOOR_Y, -7.6), 4.4)
	_round_tree(Vector3(6.4, FLOOR_Y, -5.4), 3.6)
	_fence(-4.2, -9.0)
	_fence(4.2, 9.0)
	_side_hedges()
	for spot: Vector3 in [Vector3(-3.0, 0.55, -5.75), Vector3(-4.7, 0.7, -5.6), Vector3(3.05, 0.6, -5.75), Vector3(4.9, 0.75, -5.6)]:
		_bush(Vector3(spot.x, FLOOR_Y, spot.z), spot.y, spot.x > 0.0)
	_grass_tufts()
	_sale_sign(Vector3(2.55, FLOOR_Y, -4.75))
	_bicycle(Vector3(-2.75, FLOOR_Y, -5.45))
	_fairy_lights()
	_gnome(Vector3(3.5, FLOOR_Y, -4.6))
	_mailbox(Vector3(-3.6, FLOOR_Y, -4.4))
	_stand_details()
	_fireflies()
	Props.light(_decor, Vector3(0, 2.0, -4.6), Color(0.55, 0.5, 1.0), 1.6, 8.0)


## Des collines rondes et deux maisons au loin.
func _hills() -> void:
	for hill: Array in [[-15.0, -24.0, 9.0, 0.0], [2.0, -29.0, 13.0, 0.35], [17.0, -23.0, 10.0, 0.15], [-28.0, -20.0, 9.0, 0.3], [29.0, -20.0, 9.0, 0.1]]:
		var green: Color = Color(0.33, 0.5, 0.27).lerp(Color(0.45, 0.6, 0.4), hill[3])
		Props.ball(_decor, hill[2], Vector3(hill[0], FLOOR_Y - 1.5, hill[1]), Props.speckle(green, green.lightened(0.08), 0.25, 3.0), Vector3(1.25, 0.55, 0.6))
	for house: Array in [[-10.6, -13.5, Color(0.85, 0.62, 0.45), Color(0.55, 0.24, 0.2)], [11.4, -14.0, Color(0.62, 0.7, 0.76), Color(0.32, 0.36, 0.46)]]:
		var home := Node3D.new()
		home.position = Vector3(house[0], FLOOR_Y, house[1])
		home.rotation.y = -signf(house[0]) * 0.35
		_decor.add_child(home)
		Props.box(home, Vector3(4.2, 3.4, 3.4), Vector3(0, 1.7, 0), Props.wood(house[2], 0.4, false, true))
		var roof := PrismMesh.new()
		roof.size = Vector3(4.9, 1.9, 3.8)
		Props.add(home, roof, Vector3(0, 4.35, 0), Props.wood(house[3], 0.3, false, true))
		Props.box(home, Vector3(0.5, 1.3, 0.5), Vector3(1.2, 4.9, 0), Props.plain(Color(0.5, 0.32, 0.28)))
		for x: float in [-1.1, 1.1]:
			Props.box(home, Vector3(0.92, 1.12, 0.04), Vector3(x, 2.0, 1.71), Props.plain(Color(0.95, 0.92, 0.85)))
			Props.box(home, Vector3(0.74, 0.94, 0.04), Vector3(x, 2.0, 1.74), Props.glowing(Color(0.95, 0.75, 0.4), 0.45))


## Un arbre bien rond, en boules de feuilles, avec quelques pommes.
func _round_tree(at: Vector3, tall: float) -> void:
	var node := Node3D.new()
	node.position = at
	_decor.add_child(node)
	var bark: Material = Props.wood(Color(0.36, 0.23, 0.15), 0.1)
	Props.tube(node, tall * 0.045, tall * 0.075, tall * 0.55, Vector3(0, tall * 0.27, 0), bark, 9)
	Props.rod(node, Vector3(0, tall * 0.4, 0), Vector3(tall * 0.2, tall * 0.62, 0.1), tall * 0.025, bark)
	var clumps: Array = []
	for i: int in 11:
		var angle: float = i * 2.4
		clumps.append([Vector3(cos(angle) * 0.25, 0.72 + 0.13 * sin(i * 1.7), sin(angle) * 0.21) * tall, tall * 0.17])
	RoomDetails.foliage(node, clumps, 150, 0.24, Color(0.24, 0.29, 0.13), int(tall * 10.0), 0.6)


func _bush(at: Vector3, size: float, pink: bool) -> void:
	var node := Node3D.new()
	node.position = at
	_decor.add_child(node)
	var clumps: Array = []
	for i: int in 5:
		clumps.append([Vector3((i - 2) * size * 0.42, size * (0.42 + 0.1 * sin(i * 2.0)), 0.12 * sin(i * 2.0)), size * (0.45 - 0.03 * absf(i - 2))])
	RoomDetails.foliage(node, clumps, 130, 0.15, Color(0.17, 0.26, 0.14), int(size * 100.0), 0.55)
	var petals: Color = Color(0.55, 0.26, 0.32) if pink else Color(0.6, 0.45, 0.18)
	for i: int in 12:  # des fleurs fanées
		var spot := Vector3((i - 5.5) * size * 0.18, size * (0.45 + 0.32 * sin(i * 2.6)), size * 0.5)
		for k: int in 5:
			var way := Vector3(cos(k * TAU / 5.0), sin(k * TAU / 5.0), 0.3)
			Props.ball(node, 0.03, spot + way * 0.026, Props.plain(petals), Vector3(1, 1, 0.4))


## De chaque côté du jardin, une grosse haie et des herbes hautes. Le chat y entre et en sort :
## on ne le voit jamais apparaître.
func _side_hedges() -> void:
	for side: float in [-1.0, 1.0]:
		for row: int in 2:
			var node := Node3D.new()
			node.position = Vector3(side * 7.7, FLOOR_Y, [-3.35, -5.0][row])
			_decor.add_child(node)
			var clumps: Array = []
			for i: int in 22:
				var x: float = -2.35 + 0.43 * (i % 11) + 0.1 * sin(i * 2.3)
				clumps.append([Vector3(x, (0.42 if i < 11 else 1.0 + 0.3 * row) + 0.1 * sin(i * 1.9), 0.14 * sin(i * 2.9)), 0.42])
			RoomDetails.foliage(node, clumps, 62, 0.19, Color(0.18, 0.25, 0.12).lerp(Color(0.27, 0.27, 0.12), 0.4 * row), 60 + row + int(side), 0.6)
			for i: int in 9:  # le noir du dedans
				Props.ball(node, 0.42, Vector3(-2.1 + 0.52 * i, 0.55, 0), Props.plain(Color(0.07, 0.1, 0.05)), Vector3(1.0, 1.35 + 0.3 * row, 0.55))
		var tall: Array[Transform3D] = []
		for i: int in 130:
			var lean := Vector3(0.35 * sin(i * 1.7), 1.0, 0.25 * sin(i * 2.9)).normalized()
			tall.append(Transform3D(RoomDetails._basis_along(lean, i * 0.7).scaled_local(Vector3(0.12, 1.0, 0.3) * (0.4 + 0.3 * fposmod(i * 0.618, 1.0))), Vector3(side * (4.9 + 4.6 * fposmod(i * 0.377, 1.0)), FLOOR_Y, -2.75 - 0.4 * fposmod(i * 0.73, 1.0))))
		RoomDetails.many(_decor, RoomDetails.leaf_mesh(0.5), RoomDetails.leaf_paint(Color(0.3, 0.33, 0.14)), tall, 23, 0.4)


## Des touffes d'herbe et des pâquerettes (dessinées en une fois).
func _grass_tufts() -> void:
	var blade := PrismMesh.new()
	blade.size = Vector3(0.05, 0.26, 0.02)
	blade.material = Props.plain(Color(0.26, 0.33, 0.14))
	var daisy := SphereMesh.new()
	daisy.radius = 0.045
	daisy.height = 0.05
	daisy.radial_segments = 8
	daisy.rings = 4
	daisy.material = Props.plain(Color(0.98, 0.96, 0.9))
	for kind: Array in [[blade, 200, 0.12], [daisy, 34, 0.12]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = kind[0]
		many.instance_count = kind[1]
		var dice := RandomNumberGenerator.new()
		dice.seed = 7
		for i: int in many.instance_count:
			var x: float = dice.randf_range(2.6, 9.0) * (1.0 if dice.randf() < 0.5 else -1.0)
			var turn := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randf_range(-0.3, 0.3))
			many.set_instance_transform(i, Transform3D(turn, Vector3(x, FLOOR_Y + kind[2], dice.randf_range(-6.0, -3.2))))
		var field := MultiMeshInstance3D.new()
		field.multimesh = many
		field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_decor.add_child(field)


## Le panneau du stand, planté de travers.
func _sale_sign(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation = Vector3(0, -0.3, 0.06)
	_decor.add_child(node)
	Props.box(node, Vector3(0.1, 1.5, 0.08), Vector3(0, 0.75, 0), Props.wood(Color(0.45, 0.3, 0.18), 0.2))
	Props.box(node, Vector3(1.15, 0.62, 0.06), Vector3(0, 1.45, 0.06), Props.wood(Color(0.86, 0.72, 0.48), 0.21, false, true))
	var text := Label3D.new()
	text.text = "VIDE-\nGARAGE"
	text.font = Style.title_font()
	text.font_size = 64
	text.pixel_size = 0.0034
	text.line_spacing = -30.0
	text.modulate = Color(0.55, 0.14, 0.12)
	text.outline_size = 0
	text.position = Vector3(0, 1.46, 0.1)
	node.add_child(text)


func _bicycle(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation = Vector3(-0.14, 0.25, 0)
	_decor.add_child(node)
	var rubber: Material = Props.plain(Color(0.12, 0.12, 0.13))
	var paint: Material = Props.plain(Color(0.25, 0.6, 0.62), 0.4)
	var chrome: Material = Props.plain(Color(0.8, 0.8, 0.78), 0.3, 0.6)
	for x: float in [-0.5, 0.5]:
		Props.ring(node, 0.3, 0.36, Vector3(x, 0.36, 0), rubber).rotation.x = PI / 2.0
		for i: int in 4:
			var way := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0) * 0.31
			Props.rod(node, Vector3(x, 0.36, 0) - way, Vector3(x, 0.36, 0) + way, 0.006, chrome)
	for bar: Array in [[Vector3(-0.5, 0.36, 0), Vector3(-0.2, 0.8, 0)], [Vector3(-0.5, 0.36, 0), Vector3(0, 0.34, 0)], [Vector3(0, 0.34, 0), Vector3(-0.2, 0.8, 0)], [Vector3(0, 0.34, 0), Vector3(0.36, 0.82, 0)], [Vector3(-0.2, 0.8, 0), Vector3(0.36, 0.82, 0)], [Vector3(0.5, 0.36, 0), Vector3(0.33, 0.98, 0)]]:
		Props.rod(node, bar[0], bar[1], 0.028, paint)
	Props.rod(node, Vector3(0.33, 0.98, -0.2), Vector3(0.33, 0.98, 0.2), 0.022, chrome)
	Props.ball(node, 0.1, Vector3(-0.22, 0.86, 0), Props.plain(Color(0.4, 0.22, 0.14)), Vector3(1.3, 0.5, 0.9))
	Props.box(node, Vector3(0.24, 0.2, 0.3), Vector3(0.56, 0.86, 0), Props.wood(Color(0.7, 0.5, 0.28), 0.05))


## La façade du garage : bardage, porte fermée, et de la lumière qui passe dessous.
func _build_facade() -> void:
	var siding: Material = Props.wood(Color(0.42, 0.3, 0.36), 0.34, false, true)
	var trim: Material = Props.wood(Color(0.72, 0.62, 0.5), 2.0)
	var wall := Node3D.new()
	wall.position = Vector3(0, FLOOR_Y, WALL_Z)
	_decor.add_child(wall)
	Props.box(wall, Vector3(8.4, 4.6, 0.3), Vector3(0, 2.3, 0), siding)
	var door: Material = Props.wood(Color(0.62, 0.3, 0.22), 0.62, false, true)
	# Derrière la porte : le noir du garage, et une lueur au fond.
	Props.box(wall, Vector3(4.5, 3.1, 0.02), Vector3(0, 1.62, 0.16), Props.plain(Color(0.015, 0.012, 0.02)))
	Props.box(wall, Vector3(1.5, 2.0, 0.02), Vector3(0, 1.1, 0.165), Props.glowing(Color(0.16, 0.08, 0.03), 0.6))
	# La porte bascule autour de son bord du haut.
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 3.17, 0.24)
	wall.add_child(hinge)
	_exit_door = hinge
	Props.box(hinge, Vector3(4.6, 3.1, 0.1), Vector3(0, -1.55, 0), door)
	for x: float in [-2.42, 2.42]:
		Props.box(wall, Vector3(0.24, 3.4, 0.24), Vector3(x, 1.7, 0.18), trim)
	Props.box(wall, Vector3(5.1, 0.26, 0.26), Vector3(0, 3.35, 0.18), trim)
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		Props.box(hinge, Vector3(0.72, 0.34, 0.04), Vector3(x, -0.42, 0.05), Props.glowing(Color(1.0, 0.62, 0.22), 1.3))
	Props.box(wall, Vector3(4.5, 0.07, 0.05), Vector3(0, 0.05, 0.3), Props.glowing(Color(1.0, 0.7, 0.3), 3.0))
	Props.rod(hinge, Vector3(-0.35, -2.42, 0.09), Vector3(0.35, -2.42, 0.09), 0.035, Props.plain(Color(0.7, 0.68, 0.62), 0.35, 0.8))
	# Le toit pointu.
	var gable := PrismMesh.new()
	gable.size = Vector3(9.4, 2.2, 0.36)
	Props.add(wall, gable, Vector3(0, 5.6, 0), Props.wood(Color(0.32, 0.22, 0.3), 0.34, false, true))
	Props.light(_decor, Vector3(0, FLOOR_Y + 0.4, WALL_Z + 1.0), Color(1.0, 0.65, 0.3), 2.2, 4.5)
	for x: float in [-3.1, 3.1]:
		Props.box(wall, Vector3(0.24, 0.42, 0.24), Vector3(x, 2.7, 0.3), Props.glowing(Color(1.0, 0.8, 0.45), 2.2))
		Props.tube(wall, 0.02, 0.24, 0.16, Vector3(x, 2.98, 0.3), Props.plain(Color(0.14, 0.12, 0.14)), 4)
		Props.light(_decor, Vector3(x, FLOOR_Y + 2.6, WALL_Z + 0.9), Color(1.0, 0.72, 0.4), 1.4, 3.6)


func _tree(at: Vector3, tall: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = at.x
	_decor.add_child(node)
	Props.tube(node, 0.12, 0.18, tall * 0.3, Vector3(0, tall * 0.15, 0), Props.wood(Color(0.24, 0.16, 0.13), 0.1), 7)
	Props.tube(node, 0.02, 0.14, tall * 0.85, Vector3(0, tall * 0.55, 0), Props.wood(Color(0.2, 0.14, 0.11), 0.1), 7)
	# Des branches de sapin qui retombent, de plus en plus courtes.
	var spots: Array[Transform3D] = []
	for i: int in 420:
		var up: float = sqrt(i / 420.0)
		var turn: float = i * 2.4
		var out := Vector3(cos(turn), -0.35 - 0.25 * sin(i * 1.3), sin(turn)).normalized()
		var reach: float = tall * (0.3 * (1.0 - up) + 0.03)
		spots.append(Transform3D(RoomDetails._basis_along(out, i).scaled_local(Vector3(0.7, 1.0, 1.0) * reach * (0.75 + 0.3 * sin(i * 3.1))), Vector3(0, tall * (0.2 + 0.8 * up), 0)))
	RoomDetails.many(node, RoomDetails.leaf_mesh(0.3), RoomDetails.leaf_paint(Color(0.11, 0.18, 0.13)), spots, 4, 0.6, true)


func _fence(from_x: float, to_x: float) -> void:
	var white: Material = Props.wood(Color(0.46, 0.42, 0.39), 0.6, false, true)
	var count: int = 10
	for i: int in count:
		var x: float = lerpf(from_x, to_x, i / float(count - 1))
		Props.box(_decor, Vector3(0.24, 1.0, 0.06), Vector3(x, FLOOR_Y + 0.5, -6.2), white).rotation.z = 0.05 * sin(i * 2.3)
		Props.tube(_decor, 0.0, 0.17, 0.18, Vector3(x, FLOOR_Y + 1.08, -6.2), white, 4).rotation.y = PI / 4.0
	Props.box(_decor, Vector3(absf(to_x - from_x), 0.12, 0.05), Vector3((from_x + to_x) / 2.0, FLOOR_Y + 0.62, -6.15), white)


## Deux poteaux, une guirlande d'ampoules et des fanions au-dessus du stand.
func _fairy_lights() -> void:
	var post: Material = Props.wood(Color(0.4, 0.26, 0.16), 0.2)
	var cable: Material = Props.plain(Color(0.08, 0.07, 0.08))
	var colors: Array[Color] = [Color(1.0, 0.72, 0.3), Color(1.0, 0.42, 0.36), Color(0.45, 0.85, 1.0), Color(0.6, 1.0, 0.5)]
	var ends: Array[Vector3] = [Vector3(-4.6, 2.6, -3.5), Vector3(0, 2.05, -4.6), Vector3(4.6, 2.6, -3.5)]
	for x: float in [-4.6, 4.6]:
		Props.rod(_decor, Vector3(x, FLOOR_Y, -3.5), Vector3(x, 2.8, -3.5), 0.07, post)
	for part: int in 2:
		var from: Vector3 = ends[part]
		var to: Vector3 = ends[part + 1]
		var before: Vector3 = from
		for i: int in range(1, 11):
			var t: float = i / 10.0
			var at: Vector3 = from.lerp(to, t) + Vector3(0, -0.55 * sin(PI * t), 0)
			Props.rod(_decor, before, at, 0.012, cable)
			var color: Color = colors[(i + part) % colors.size()]
			if i % 2 == 0:
				Props.ball(_decor, 0.075, at + Vector3(0, -0.09, 0), Props.glowing(color, 1.1))
			else:
				var flag := PrismMesh.new()
				flag.size = Vector3(0.24, 0.28, 0.02)
				Props.add(_decor, flag, at + Vector3(0, -0.15, 0), Props.plain(color.darkened(0.25))).rotation.z = PI
			before = at


## Un nain de jardin qui regarde la table. (Personne n'en parle.)
func _gnome(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = -0.6
	_decor.add_child(node)
	Props.tube(node, 0.16, 0.26, 0.5, Vector3(0, 0.25, 0), Props.plain(Color(0.2, 0.36, 0.6)))
	Props.ball(node, 0.19, Vector3(0, 0.6, 0), Props.plain(Color(0.9, 0.7, 0.56)))
	Props.ball(node, 0.17, Vector3(0, 0.48, 0.1), Props.plain(Color(0.9, 0.88, 0.84)), Vector3(1, 1.2, 0.7))
	Props.tube(node, 0.0, 0.2, 0.5, Vector3(0, 0.94, 0), Props.plain(Color(0.75, 0.16, 0.14)))
	for x: float in [-0.07, 0.07]:
		Props.ball(node, 0.022, Vector3(x, 0.63, 0.18), Props.plain(Color.BLACK, 0.2))
	Props.ball(node, 0.05, Vector3(0, 0.6, 0.2), Props.plain(Color(0.92, 0.6, 0.5)))
	Props.ring(node, 0.2, 0.25, Vector3(0, 0.2, 0), Props.plain(Color(0.35, 0.2, 0.12)))


func _mailbox(at: Vector3) -> void:
	var red: Material = Props.plain(Color(0.62, 0.16, 0.14), 0.45)
	var node := Node3D.new()
	node.position = at
	node.rotation.y = 0.35
	_decor.add_child(node)
	Props.rod(node, Vector3.ZERO, Vector3(0, 1.1, 0), 0.06, Props.wood(Color(0.4, 0.28, 0.2), 0.2))
	Props.box(node, Vector3(0.42, 0.32, 0.62), Vector3(0, 1.26, 0), red)
	var top: MeshInstance3D = Props.tube(node, 0.21, 0.21, 0.62, Vector3(0, 1.42, 0), red)
	top.rotation.x = PI / 2.0
	Props.box(node, Vector3(0.03, 0.3, 0.06), Vector3(0.24, 1.55, 0.1), Props.plain(Color(0.95, 0.75, 0.25)))
	Props.box(node, Vector3(0.22, 0.015, 0.2), Vector3(0.03, 1.3, 0.38), Props.plain(Color(0.96, 0.94, 0.88)))


func _fireflies() -> void:
	var flies := CPUParticles3D.new()
	flies.amount = 26
	flies.lifetime = 7.0
	flies.preprocess = 7.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(6, 1.4, 1.6)
	flies.position = Vector3(0, 0.3, -4.6)
	flies.gravity = Vector3.ZERO
	flies.direction = Vector3(1, 0.4, 0)
	flies.spread = 180.0
	flies.initial_velocity_min = 0.08
	flies.initial_velocity_max = 0.3
	var glow := SphereMesh.new()
	glow.radius = 0.022
	glow.height = 0.044
	glow.radial_segments = 6
	glow.rings = 3
	glow.material = Props.glowing(Color(0.8, 1.0, 0.3), 1.0)
	flies.mesh = glow
	_decor.add_child(flies)
	_flies = flies


# --- Zone 2 : dans le garage -------------------------------------------------------

func _build_garage() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.03, 0.045)
	environment.ambient_light_color = Color(0.46, 0.46, 0.52)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.09, 0.08, 0.1)
	environment.fog_density = 0.03
	Props.box(_decor, Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.surface(&"wear", Color(0.32, 0.31, 0.3), Color(0.2, 0.2, 0.2), 0.8, 0.4, 1.3))
	var bricks: Material = Props.surface(&"brick", Color(0.36, 0.25, 0.2), Color(0.25, 0.2, 0.18), 0.6, 0.45, 1.8)
	Props.box(_decor, Vector3(16, 7, 0.3), Vector3(0, FLOOR_Y + 3.5, WALL_Z), bricks)
	for side: float in [-1.0, 1.0]:
		Props.box(_decor, Vector3(0.3, 7, 16), Vector3(side * 7.6, FLOOR_Y + 3.5, 0), bricks)
	_tool_wall()
	_shelf(Vector3(-5.0, FLOOR_Y, WALL_Z + 0.9))
	_shelf(Vector3(5.1, FLOOR_Y, WALL_Z + 0.9))
	_tires(Vector3(4.4, FLOOR_Y, -4.2))
	_boxes(Vector3(-4.4, FLOOR_Y, -4.3))
	_window(Vector3(-5.05, 1.9, WALL_Z + 0.2))
	_beams()
	_workbench_things()
	_garage_details()
	_greenhouse_door()
	_ladder(Vector3(3.55, FLOOR_Y, WALL_Z + 0.75))
	# Un tube de néon fatigué, et un peu de lune par la lucarne.
	Props.box(_decor, Vector3(2.4, 0.08, 0.14), Vector3(0, 2.75, WALL_Z + 0.9), Props.glowing(Color(0.75, 0.95, 1.0), 2.4))
	_flicker = Props.light(_decor, Vector3(0, 2.3, WALL_Z + 1.6), Color(0.7, 0.9, 1.0), 2.6, 7.0)
	Props.light(_decor, Vector3(-5.2, 1.0, -3.4), Color(0.9, 0.45, 0.2), 1.1, 5.0)
	Props.light(_decor, Vector3(5.4, 1.2, -3.2), Color(0.35, 0.5, 0.95), 1.3, 5.0)
	_dust()


## Le panneau perforé avec les outils accrochés. Il en manque un.
func _tool_wall() -> void:
	var board := Node3D.new()
	board.position = Vector3(0, 1.1, WALL_Z + 0.2)
	_decor.add_child(board)
	Props.box(board, Vector3(6.2, 2.5, 0.08), Vector3.ZERO, Props.wood(Color(0.46, 0.35, 0.22), 1.3, false, true))
	var steel: Material = Props.plain(Color(0.62, 0.66, 0.7), 0.35, 0.7)
	var grip: Material = Props.plain(Color(0.72, 0.2, 0.14), 0.6)
	var handle: Material = Props.wood(Color(0.62, 0.42, 0.22), 0.2)
	# Marteau, clés de plusieurs tailles, scie, tournevis.
	Props.rod(board, Vector3(-2.6, -0.8, 0.12), Vector3(-2.6, 0.5, 0.12), 0.05, handle)
	Props.box(board, Vector3(0.62, 0.22, 0.2), Vector3(-2.6, 0.6, 0.14), steel)
	for i: int in 4:
		var tall: float = 1.2 - i * 0.2
		var x: float = -1.75 + i * 0.38
		Props.rod(board, Vector3(x, 0.6 - tall, 0.1), Vector3(x, 0.5, 0.1), 0.04, steel)
		Props.ring(board, 0.055, 0.12, Vector3(x, 0.6, 0.1), steel).rotation.x = PI / 2.0
	var saw := PrismMesh.new()
	saw.size = Vector3(0.5, 1.5, 0.03)
	Props.add(board, saw, Vector3(0.75, 0.0, 0.1), steel).rotation.z = PI / 2.0
	Props.box(board, Vector3(0.36, 0.5, 0.1), Vector3(1.6, 0.0, 0.1), handle)
	for i: int in 3:
		var x: float = 2.15 + i * 0.32
		Props.rod(board, Vector3(x, -0.5, 0.1), Vector3(x, 0.1, 0.1), 0.025, steel)
		Props.rod(board, Vector3(x, 0.1, 0.1), Vector3(x, 0.55, 0.1), 0.06, grip)
	# L'établi dessous.
	var bench: Material = Props.wood(Color(0.44, 0.29, 0.17), 0.3)
	Props.box(_decor, Vector3(6.6, 0.16, 1.1), Vector3(0, -0.55, WALL_Z + 0.75), bench)
	for x: float in [-3.1, 3.1]:
		Props.box(_decor, Vector3(0.2, 1.3, 0.9), Vector3(x, -1.25, WALL_Z + 0.75), bench)
	for i: int in 5:
		Props.tube(_decor, 0.13, 0.13, 0.34 + 0.06 * (i % 3), Vector3(-2.4 + i * 1.15, -0.3, WALL_Z + 0.7), Props.plain([Color(0.6, 0.2, 0.16), Color(0.25, 0.42, 0.5), Color(0.75, 0.6, 0.2)][i % 3], 0.4, 0.3))


## Une lucarne sale, la lune derrière, et son rayon plein de poussière.
func _window(at: Vector3) -> void:
	var frame: Material = Props.wood(Color(0.36, 0.25, 0.18), 0.2)
	Props.box(_decor, Vector3(1.5, 1.2, 0.05), at, Props.glowing(Color(0.4, 0.55, 0.85), 0.75))
	Props.ball(_decor, 0.2, at + Vector3(0.3, 0.2, 0.0), Props.glowing(Color(0.95, 0.95, 0.85), 1.2), Vector3(1, 1, 0.3))
	for x: float in [-0.75, 0.0, 0.75]:
		Props.box(_decor, Vector3(0.09, 1.3, 0.12), at + Vector3(x, 0, 0.04), frame)
	for y: float in [-0.6, 0.0, 0.6]:
		Props.box(_decor, Vector3(1.6, 0.09, 0.12), at + Vector3(0, y, 0.04), frame)
	var beam := StandardMaterial3D.new()
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.albedo_color = Color(0.35, 0.5, 0.8, 0.022)
	for i: int in 3:
		var ray: MeshInstance3D = Props.box(_decor, Vector3(1.2 - 0.3 * i, 5.0, 0.01), at + Vector3(0.9, -1.4, 1.2 + 0.15 * i), beam)
		ray.rotation = Vector3(-0.75, 0.0, 0.42)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Des poutres, des toiles d'araignée et une ampoule nue.
func _beams() -> void:
	var beam: Material = Props.wood(Color(0.25, 0.17, 0.12), 0.25)
	for x: float in [-5.0, -1.7, 1.7, 5.0]:
		Props.box(_decor, Vector3(0.26, 0.32, 7.0), Vector3(x, 3.6, -3.2), beam)
	Props.box(_decor, Vector3(15.0, 0.3, 0.3), Vector3(0, 3.35, WALL_Z + 0.4), beam)
	var silk: Material = Props.plain(Color(0.75, 0.76, 0.8), 0.6)
	for side: float in [-1.0, 1.0]:
		var corner := Vector3(side * 3.2, 2.45, WALL_Z + 0.3)
		for i: int in 5:
			var way := Vector3(-side * cos(i * PI / 8.0), -sin(i * PI / 8.0), 0)
			Props.rod(_decor, corner, corner + way * 0.95, 0.005, silk)
			if i > 0:
				var last := Vector3(-side * cos((i - 1) * PI / 8.0), -sin((i - 1) * PI / 8.0), 0)
				for far: float in [0.35, 0.6, 0.85]:
					Props.rod(_decor, corner + last * far, corner + way * far, 0.004, silk)
	Props.rod(_decor, Vector3(3.0, 3.6, -4.3), Vector3(3.0, 1.95, -4.3), 0.012, Props.plain(Color(0.05, 0.05, 0.05)))
	Props.tube(_decor, 0.05, 0.05, 0.12, Vector3(3.0, 1.9, -4.3), Props.plain(Color(0.2, 0.18, 0.16)))
	Props.ball(_decor, 0.1, Vector3(3.0, 1.77, -4.3), Props.glowing(Color(1.0, 0.75, 0.4), 2.2))
	Props.light(_decor, Vector3(3.0, 1.6, -4.1), Color(1.0, 0.7, 0.38), 1.8, 4.5)


## Sur l'établi : une radio qui grésille, un étau, une lampe et une photo retournée.
func _workbench_things() -> void:
	var node := Node3D.new()
	node.position = Vector3(0, -0.47, WALL_Z + 1.0)
	_decor.add_child(node)
	Props.box(node, Vector3(0.78, 0.46, 0.28), Vector3(-1.75, 0.23, 0.05), Props.wood(Color(0.55, 0.3, 0.17), 0.5))
	Props.box(node, Vector3(0.3, 0.12, 0.02), Vector3(-1.6, 0.32, 0.2), Props.glowing(Color(1.0, 0.7, 0.3), 1.4))
	for i: int in 4:
		Props.box(node, Vector3(0.24, 0.02, 0.02), Vector3(-1.94, 0.12 + 0.07 * i, 0.2), Props.plain(Color(0.14, 0.09, 0.07)))
	for x: float in [-1.7, -1.52]:
		Props.ball(node, 0.04, Vector3(x, 0.14, 0.2), Props.plain(Color(0.9, 0.85, 0.7), 0.4))
	Props.rod(node, Vector3(-1.45, 0.46, 0), Vector3(-1.1, 1.0, 0), 0.01, Props.plain(Color(0.7, 0.7, 0.7), 0.3, 0.7))
	var iron: Material = Props.plain(Color(0.26, 0.4, 0.5), 0.45, 0.3)
	Props.box(node, Vector3(0.3, 0.2, 0.26), Vector3(1.55, 0.1, 0.1), iron)
	for x: float in [1.38, 1.74]:
		Props.box(node, Vector3(0.1, 0.24, 0.3), Vector3(x, 0.3, 0.1), iron)
	Props.rod(node, Vector3(1.74, 0.22, 0.1), Vector3(2.1, 0.22, 0.1), 0.03, Props.plain(Color(0.7, 0.72, 0.74), 0.3, 0.6))
	Props.rod(node, Vector3(2.06, 0.06, 0.1), Vector3(2.06, 0.38, 0.1), 0.018, Props.plain(Color(0.7, 0.72, 0.74), 0.3, 0.6))
	Props.box(node, Vector3(0.34, 0.42, 0.03), Vector3(2.65, 0.2, 0.05), Props.wood(Color(0.62, 0.45, 0.24), 0.1)).rotation.x = -0.25


func _ladder(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation = Vector3(-0.16, 0, 0)
	_decor.add_child(node)
	var wood: Material = Props.wood(Color(0.72, 0.52, 0.3), 0.15)
	for x: float in [-0.28, 0.28]:
		Props.box(node, Vector3(0.09, 4.4, 0.08), Vector3(x, 2.2, 0), wood)
	for i: int in 9:
		Props.box(node, Vector3(0.5, 0.06, 0.06), Vector3(0, 0.4 + 0.46 * i, 0), wood)


func _shelf(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	_decor.add_child(node)
	var metal: Material = Props.plain(Color(0.28, 0.32, 0.34), 0.5, 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.3]:
			Props.box(node, Vector3(0.07, 4.2, 0.07), Vector3(x, 2.1, z), metal)
	for level: int in 4:
		var y: float = 0.5 + level * 1.1
		Props.box(node, Vector3(2.1, 0.06, 0.75), Vector3(0, y, 0), metal)
		for i: int in 3:
			var kind: int = (level * 2 + i + int(absf(at.x))) % 4
			var spot := Vector3(-0.65 + i * 0.65, y + 0.03, 0)
			match kind:
				0: _carton(node, spot, 0.5)
				1: Props.tube(node, 0.17, 0.17, 0.42, spot + Vector3(0, 0.21, 0), Props.plain(Color(0.66, 0.24, 0.16), 0.4, 0.3))
				2: Props.box(node, Vector3(0.46, 0.3, 0.36), spot + Vector3(0, 0.15, 0), Props.plain(Color(0.2, 0.36, 0.42)))
				3: Props.ball(node, 0.2, spot + Vector3(0, 0.2, 0), Props.plain(Color(0.78, 0.7, 0.62)))


func _carton(parent: Node3D, at: Vector3, size: float) -> void:
	Props.box(parent, Vector3(size, size * 0.8, size), at + Vector3(0, size * 0.4, 0), Props.speckle(Color(0.55, 0.4, 0.25), Color(0.47, 0.33, 0.2), 4.0, 30.0))
	Props.box(parent, Vector3(size * 0.2, size * 0.81, size * 1.01), at + Vector3(0, size * 0.4, 0), Props.plain(Color(0.72, 0.6, 0.42), 0.4))


func _tires(at: Vector3) -> void:
	for i: int in 4:
		Props.ring(_decor, 0.34, 0.72, at + Vector3(0.05 * sin(i * 2.0), 0.18 + i * 0.33, 0.05 * cos(i * 3.0)), Props.speckle(Color(0.07, 0.07, 0.08), Color(0.11, 0.11, 0.12), 6.0, 30.0))


func _boxes(at: Vector3) -> void:
	_carton(_decor, at, 1.2)
	_carton(_decor, at + Vector3(0.95, 0, 0.35), 0.75)
	_carton(_decor, at + Vector3(-0.1, 0.96, 0), 0.8)
	# Deux yeux dans le carton entrouvert.
	for x: float in [-0.12, 0.12]:
		Props.ball(_decor, 0.035, at + Vector3(x + 0.95, 0.42, 0.74), Props.glowing(Color(1.0, 0.85, 0.35), 2.0))


func _dust() -> void:
	var dust := CPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.5, 1.4, 2.2)
	dust.position = Vector3(0, 1.6, -0.8)
	dust.gravity = Vector3(0, -0.01, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.09
	var speck := SphereMesh.new()
	speck.radius = 0.006
	speck.height = 0.012
	speck.radial_segments = 4
	speck.rings = 2
	speck.material = Props.plain(Color(0.9, 0.85, 0.7))
	dust.mesh = speck
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(dust)


# --- Détails en plus (Mathis, 5e partie) -------------------------------------------

## Autour du stand : un ballon oublié, des pots, un tuyau, un nichoir, une marelle, un chat
## qui n'est plus là (sa gamelle), et une pancarte « LIMONADE » barrée.
func _stand_details() -> void:
	var node := Node3D.new()
	_decor.add_child(node)
	var clay: Material = Props.plain(Color(0.74, 0.38, 0.25))
	for i: int in 3:
		var at := Vector3(-2.05 + 0.42 * i, FLOOR_Y, WALL_Z + 0.55 - 0.12 * (i % 2))
		Props.tube(node, 0.17, 0.12, 0.26, at + Vector3(0, 0.13, 0), clay)
		for k: int in 5:
			var stem: Vector3 = at + Vector3(0.09 * cos(k * 1.26), 0.42 + 0.06 * (k % 2), 0.09 * sin(k * 1.26))
			Props.rod(node, at + Vector3(0, 0.25, 0), stem, 0.012, Props.plain(Color(0.3, 0.55, 0.25)))
			Props.ball(node, 0.055, stem, Props.plain([Color(0.95, 0.45, 0.4), Color(0.98, 0.82, 0.35), Color(0.75, 0.55, 0.9)][i]))
	var ball := Vector3(1.75, FLOOR_Y + 0.24, -4.5)
	Props.ball(node, 0.24, ball, Props.plain(Color(0.92, 0.9, 0.82)))
	Props.ring(node, 0.2, 0.26, ball, Props.plain(Color(0.85, 0.3, 0.25))).rotation = Vector3(0.5, 0, 0.4)
	for i: int in 3:  # le tuyau d'arrosage enroulé
		Props.ring(node, 0.24 + 0.02 * i, 0.31 + 0.02 * i, Vector3(3.0, FLOOR_Y + 0.05 + 0.07 * i, WALL_Z + 0.75), Props.plain(Color(0.25, 0.6, 0.38), 0.5))
	Props.rod(node, Vector3(-3.05, FLOOR_Y, -5.6), Vector3(-3.05, FLOOR_Y + 2.5, -5.6), 0.045, Props.wood(Color(0.5, 0.36, 0.24), 0.1))
	Props.box(node, Vector3(0.42, 0.42, 0.36), Vector3(-3.05, FLOOR_Y + 2.65, -5.6), Props.wood(Color(0.85, 0.72, 0.45), 0.1, false, true))
	for side: float in [-1.0, 1.0]:
		var roof: MeshInstance3D = Props.box(node, Vector3(0.38, 0.05, 0.48), Vector3(-3.05 + side * 0.14, FLOOR_Y + 2.95, -5.6), Props.plain(Color(0.72, 0.28, 0.24)))
		roof.rotation.z = -side * 0.7
	var hole: MeshInstance3D = Props.tube(node, 0.08, 0.08, 0.02, Vector3(-3.05, FLOOR_Y + 2.68, -5.41), Props.plain(Color(0.05, 0.04, 0.05)))
	hole.rotation.x = PI / 2.0
	for x: float in [-0.03, 0.03]:  # quelqu'un habite là
		Props.ball(node, 0.012, Vector3(-3.05 + x, FLOOR_Y + 2.69, -5.395), Props.glowing(Color(1.0, 0.9, 0.5), 1.0))
	Props.tube(node, 0.16, 0.13, 0.08, Vector3(-1.5, FLOOR_Y + 0.1, -4.9), Props.plain(Color(0.35, 0.6, 0.8), 0.4))
	var chalk: Material = Props.plain(Color(0.95, 0.92, 0.85))  # une marelle sur l'allée
	for i: int in 5:
		for x: float in ([0.0] if i % 2 == 0 else [-0.2, 0.2]):
			for edge: Vector3 in [Vector3(0.19, 0, 0), Vector3(-0.19, 0, 0), Vector3(0, 0, 0.19), Vector3(0, 0, -0.19)]:
				Props.box(_decor, Vector3(0.025 if edge.x != 0.0 else 0.38, 0.006, 0.38 if edge.x != 0.0 else 0.025), Vector3(0.95 + x, FLOOR_Y + 0.066, -4.0 - 0.4 * i) + edge, chalk)


## Au garage : calendrier, horloge arrêtée, bidons, balai, tuyaux, affiche et flaque d'huile.
func _garage_details() -> void:
	var node := Node3D.new()
	_decor.add_child(node)
	var wall: float = WALL_Z + 0.2
	var paper: Material = Props.plain(Color(0.92, 0.87, 0.74))
	var iron: Material = Props.plain(Color(0.3, 0.31, 0.34), 0.45, 0.5)
	Props.box(node, Vector3(0.6, 0.8, 0.03), Vector3(3.75, 1.5, wall), paper)  # le calendrier
	Props.box(node, Vector3(0.6, 0.34, 0.035), Vector3(3.75, 1.73, wall + 0.005), Props.plain(Color(0.4, 0.62, 0.7)))
	for row: int in 3:
		for column: int in 5:
			Props.box(node, Vector3(0.07, 0.07, 0.01), Vector3(3.55 + 0.1 * column, 1.48 - 0.12 * row, wall + 0.02), Props.plain(Color(0.75, 0.2, 0.18) if row * 5 + column < 11 else Color(0.8, 0.74, 0.6)))
	var clock := Vector3(-3.62, 2.2, wall)
	Props.tube(node, 0.36, 0.36, 0.09, clock, Props.plain(Color(0.6, 0.2, 0.16), 0.5)).rotation.x = PI / 2.0
	Props.tube(node, 0.3, 0.3, 0.1, clock + Vector3(0, 0, 0.005), paper).rotation.x = PI / 2.0
	Props.rod(node, clock + Vector3(0, 0, 0.07), clock + Vector3(0.12, 0.1, 0.07), 0.014, iron)
	Props.rod(node, clock + Vector3(0, 0, 0.07), clock + Vector3(-0.03, 0.22, 0.07), 0.01, iron)
	for i: int in 12:
		Props.ball(node, 0.014, clock + Vector3(sin(TAU * i / 12.0) * 0.25, cos(TAU * i / 12.0) * 0.25, 0.06), iron)
	for i: int in 3:  # des bidons d'huile
		var at := Vector3(-2.9 + 0.55 * i, FLOOR_Y + 0.42, -4.75 + 0.3 * (i % 2))
		var paint: Material = Props.plain([Color(0.22, 0.42, 0.5), Color(0.72, 0.5, 0.18), Color(0.5, 0.2, 0.17)][i], 0.45, 0.35)
		Props.tube(node, 0.26, 0.26, 0.84, at, paint)
		for y: float in [-0.4, 0.0, 0.4]:
			Props.ring(node, 0.24, 0.285, at + Vector3(0, y, 0), paint)
	Props.rod(node, Vector3(2.7, FLOOR_Y + 0.35, -5.1), Vector3(2.95, 0.55, -6.0), 0.03, Props.wood(Color(0.7, 0.5, 0.3), 0.1))  # le balai
	Props.box(node, Vector3(0.5, 0.3, 0.12), Vector3(2.66, FLOOR_Y + 0.2, -5.0), Props.speckle(Color(0.78, 0.62, 0.32), Color(0.6, 0.45, 0.2), 8.0, 60.0))
	for y: float in [3.0, 3.16]:  # des tuyaux qui courent le long du mur
		Props.rod(node, Vector3(-7.3, y, wall + 0.05), Vector3(7.3, y, wall + 0.05), 0.05, iron)
	Props.rod(node, Vector3(6.6, 3.0, wall + 0.05), Vector3(6.6, FLOOR_Y, wall + 0.05), 0.05, iron)
	Props.ring(node, 0.09, 0.15, Vector3(6.6, 0.6, wall + 0.14), Props.plain(Color(0.75, 0.2, 0.15), 0.5)).rotation.x = PI / 2.0
	var oil: MeshInstance3D = Props.ball(_decor, 0.6, Vector3(1.5, FLOOR_Y + 0.01, -4.5), Props.plain(Color(0.05, 0.05, 0.08), 0.08, 0.4), Vector3(1.5, 0.015, 0.8))
	oil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Zone 3 : la serre --------------------------------------------------------------

func _build_greenhouse() -> void:
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_color = Color(0.86, 0.88, 0.72)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.86, 0.8, 0.58)
	environment.fog_density = 0.009
	_floor_around_hatch(Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.surface(&"soil", Color(0.27, 0.2, 0.14), Color(0.17, 0.17, 0.1), 0.9, 0.5, 1.8))
	for i: int in 7:  # un chemin de dalles moussues
		Props.box(_decor, Vector3(1.0, 0.05, 0.8), Vector3(0.12 * sin(i * 2.3), FLOOR_Y + 0.03, -5.6 + 0.9 * i), Props.speckle(Color(0.45, 0.47, 0.4), Color(0.3, 0.42, 0.24), 2.0, 14.0))
	_floor_around_hatch(Vector3(60, 0.2, 60), Vector3(0, FLOOR_Y - 0.14, -8.0), Props.surface(&"soil", Color(0.17, 0.19, 0.1), Color(0.1, 0.13, 0.07), 0.6, 0.4, 1.4))
	Jungle.build(_decor, _swaying)
	_glass_house()
	_planters()
	_giant_leaves()
	_hanging_pots()
	_garden_things()
	_floor_hatch()
	Props.light(_decor, Vector3(-3.4, 2.4, -4.4), Color(1.0, 0.92, 0.6), 2.2, 7.0)
	Props.light(_decor, Vector3(3.6, 2.2, -4.2), Color(1.0, 0.84, 0.55), 2.6, 6.5)
	_dust()


## Une vitre : presque rien, et un reflet. Elle laisse passer le soleil.
func _pane(size: Vector3, at: Vector3) -> void:
	var glass: StandardMaterial3D = Props.plain(Color(0.86, 0.95, 0.88, 0.1), 0.08)
	glass.albedo_texture = null
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Props.box(_decor, size, at, glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Les vitres, leur armature de fer peinte en blanc, et le muret.
func _glass_house() -> void:
	var iron: Material = Props.plain(Color(0.8, 0.84, 0.76), 0.6, 0.2)
	_pane(Vector3(16, 6.6, 0.04), Vector3(0, FLOOR_Y + 3.3, WALL_Z - 0.1))
	Props.box(_decor, Vector3(16, 1.0, 0.24), Vector3(0, FLOOR_Y + 0.5, WALL_Z), Props.surface(&"brick", Color(0.38, 0.28, 0.22), Color(0.25, 0.3, 0.17), 1.2, 0.5, 1.8))
	var frame := Node3D.new()
	_decor.add_child(frame)
	for i: int in 11:
		Props.box(frame, Vector3(0.09, 5.8, 0.1), Vector3(-7.5 + 1.5 * i, FLOOR_Y + 3.8, WALL_Z), iron)
	for y: float in [1.05, 2.5, 3.95]:
		Props.box(frame, Vector3(16, 0.09, 0.1), Vector3(0, FLOOR_Y + y, WALL_Z), iron)
	for side: float in [-1.0, 1.0]:
		_pane(Vector3(0.04, 6.6, 14), Vector3(side * 7.6, FLOOR_Y + 3.3, 0))
		for i: int in 8:
			Props.box(frame, Vector3(0.1, 6.0, 0.09), Vector3(side * 7.5, FLOOR_Y + 3.0, WALL_Z + 1.4 * i), iron)
		for i: int in 5:  # le toit en pente
			var bar: MeshInstance3D = Props.box(frame, Vector3(8.4, 0.12, 0.12), Vector3(side * 3.8, 3.7, WALL_Z + 0.2 + 1.5 * i), iron)
			bar.rotation.z = -side * 0.3
	Props.box(frame, Vector3(0.16, 0.16, 8), Vector3(0, 4.9, -3.0), iron)


## Deux longues tables de semis pleines de pots.
func _planters() -> void:
	var node := Node3D.new()
	_decor.add_child(node)
	var wood: Material = Props.wood(Color(0.47, 0.36, 0.25), 0.25)
	var clay: Array[Material] = [Props.plain(Color(0.72, 0.36, 0.23)), Props.plain(Color(0.62, 0.3, 0.2)), Props.plain(Color(0.36, 0.5, 0.52))]
	var bloom: Array[Color] = [Color(0.92, 0.36, 0.42), Color(0.98, 0.8, 0.36), Color(0.72, 0.5, 0.92), Color(0.95, 0.93, 0.86)]
	for side: float in [-1.0, 1.0]:
		var center := Vector3(side * 4.4, FLOOR_Y, WALL_Z + 1.0)
		Props.box(node, Vector3(4.0, 0.12, 1.1), center + Vector3(0, 1.15, 0), wood)
		for x: float in [-1.85, 1.85]:
			Props.box(node, Vector3(0.12, 1.15, 0.9), center + Vector3(x, 0.57, 0), wood)
		for i: int in 6:
			var at: Vector3 = center + Vector3(-1.6 + 0.64 * i, 1.2, 0.18 * (1 if i % 2 == 0 else -1))
			var tall: float = 0.24 + 0.06 * (i % 3)
			Props.tube(node, 0.2, 0.14, tall, at + Vector3(0, tall / 2.0, 0), clay[i % 3])
			Props.ring(node, 0.15, 0.22, at + Vector3(0, tall, 0), clay[i % 3])
			_potted(node, at + Vector3(0, tall, 0), (i + int(side > 0) * 2) % 4, bloom[(i * 3) % 4])


## Une plante en pot : cactus, fleur, touffe d'herbe ou champignons.
func _potted(node: Node3D, at: Vector3, kind: int, color: Color) -> void:
	var green: Material = Props.plain(Color(0.33, 0.56, 0.27))
	match kind:
		0:
			Props.ball(node, 0.15, at + Vector3(0, 0.2, 0), green, Vector3(0.9, 1.7, 0.9))
			Props.ball(node, 0.08, at + Vector3(0.17, 0.26, 0), green, Vector3(0.8, 1.4, 0.8))
			Props.ball(node, 0.05, at + Vector3(0, 0.47, 0), Props.plain(color))
		1:
			Props.rod(node, at, at + Vector3(0.05, 0.5, 0), 0.018, green)
			for i: int in 6:
				Props.ball(node, 0.07, at + Vector3(0.05 + 0.1 * cos(i * 1.05), 0.52 + 0.1 * sin(i * 1.05), 0.02), Props.plain(color))
			Props.ball(node, 0.06, at + Vector3(0.05, 0.52, 0.06), Props.plain(Color(0.4, 0.25, 0.12)))
		2:
			for i: int in 7:
				Props.rod(node, at, at + Vector3(0.24 * sin(i * 0.95), 0.42 + 0.05 * (i % 3), 0.16 * cos(i * 0.95)), 0.022, green)
		3:
			for i: int in 3:
				var foot: Vector3 = at + Vector3(-0.1 + 0.1 * i, 0, 0.05 * (i % 2))
				Props.tube(node, 0.025, 0.035, 0.2 + 0.06 * i, foot + Vector3(0, 0.1 + 0.03 * i, 0), Props.plain(Color(0.92, 0.88, 0.76)))
				Props.ball(node, 0.09, foot + Vector3(0, 0.2 + 0.06 * i, 0), Props.plain(Color(0.78, 0.25, 0.2)), Vector3(1.1, 0.65, 1.1))


## De chaque côté, des feuilles trop grandes qui bougent sans vent.
func _giant_leaves() -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * (3.9 + 0.55 * i), FLOOR_Y, -3.6 - 0.35 * (i % 3))
			_decor.add_child(pivot)
			_swaying.append(pivot)
			var tall: float = 2.3 + 0.45 * ((i * 2) % 3)
			var lean := Vector3(-side * (0.5 - 0.12 * i), tall, 0.25)
			var green := Color(0.17, 0.42, 0.22).lightened(0.07 * (i % 3))
			Props.rod(pivot, Vector3.ZERO, lean, 0.045, Props.plain(green.darkened(0.25)))
			# Une feuille de bananier : une nervure, et des lanières déchirées de chaque côté.
			var blades: Array[Transform3D] = []
			var last: Vector3 = lean
			for k: int in range(1, 15):
				var t: float = k / 14.0
				var next: Vector3 = lean + Vector3(-side * 0.62 * t, 0.62 * t - 0.75 * t * t, 0.42 * t)
				Props.rod(pivot, last, next, 0.022 * (1.1 - t), Props.plain(green.lightened(0.1)))
				for way: float in [-1.0, 1.0]:
					var out := Vector3(-side * 0.5, -0.3 - 0.2 * sin(k * 1.7 + i), way * 1.0).normalized()
					blades.append(Transform3D(RoomDetails._basis_along(out, way * 0.3).scaled_local(Vector3(0.5, 1.0, 0.8) * (0.62 * sin(PI * (0.12 + 0.8 * t)) + 0.05 * sin(k * 2.3))), next))
				last = next
			RoomDetails.many(pivot, RoomDetails.leaf_mesh(0.42), RoomDetails.leaf_paint(green), blades, i + 7, 0.4, true)


func _hanging_pots() -> void:
	for i: int in 5:
		var pivot := Node3D.new()
		pivot.position = Vector3(-4.6 + 2.3 * i, 3.9, -4.7 + 0.5 * (i % 2))
		_decor.add_child(pivot)
		_swaying.append(pivot)
		var low: float = -1.05 - 0.25 * (i % 3)
		for side: float in [-1.0, 1.0]:
			Props.rod(pivot, Vector3.ZERO, Vector3(side * 0.24, low, 0), 0.008, Props.plain(Color(0.6, 0.5, 0.35)))
		Props.ball(pivot, 0.27, Vector3(0, low, 0), Props.plain(Color(0.55, 0.4, 0.26)), Vector3(1, 0.62, 1))
		for k: int in 7:  # des lianes qui pendent
			var angle: float = k * 0.9
			var top := Vector3(cos(angle) * 0.24, low + 0.08, sin(angle) * 0.24)
			var before: Vector3 = top
			for n: int in 4:
				var next: Vector3 = top + Vector3(cos(angle) * 0.05 * n, -0.17 * (n + 1) * (0.7 + 0.12 * (k % 4)), 0.03 * sin(n * 2.0 + k))
				Props.rod(pivot, before, next, 0.012, Props.plain(Color(0.3, 0.55, 0.28)))
				Props.ball(pivot, 0.05, next, Props.plain(Color(0.4, 0.68, 0.32)), Vector3(1, 0.7, 0.5))
				before = next


## Un arrosoir, des sacs de terreau, une brouette, et une plaque illisible au pied du mur.
func _garden_things() -> void:
	var node := Node3D.new()
	_decor.add_child(node)
	var zinc: Material = Props.plain(Color(0.55, 0.68, 0.64), 0.45, 0.4)
	var can := Vector3(-2.1, FLOOR_Y, -4.3)
	Props.tube(node, 0.2, 0.25, 0.44, can + Vector3(0, 0.22, 0), zinc)
	Props.rod(node, can + Vector3(0.2, 0.12, 0), can + Vector3(0.58, 0.5, 0), 0.04, zinc)
	Props.tube(node, 0.1, 0.05, 0.08, can + Vector3(0.61, 0.53, 0), zinc).rotation.z = -0.8
	Props.ring(node, 0.16, 0.2, can + Vector3(-0.12, 0.42, 0), zinc).rotation.x = PI / 2.0
	for i: int in 3:
		var bag: MeshInstance3D = Props.ball(node, 0.42, Vector3(2.75 + 0.35 * (i % 2), FLOOR_Y + 0.2 + 0.3 * (i / 2), -4.5 + 0.3 * i), Props.speckle(Color(0.6, 0.52, 0.36), Color(0.5, 0.42, 0.28), 4.0, 40.0), Vector3(1.0, 0.5, 0.7))
		bag.rotation.y = 0.5 * i
	Props.rod(node, Vector3(3.15, FLOOR_Y, -4.3), Vector3(3.3, FLOOR_Y + 1.6, -4.5), 0.03, Props.wood(Color(0.66, 0.46, 0.27), 0.1))
	Props.box(node, Vector3(0.24, 0.32, 0.04), Vector3(3.13, FLOOR_Y + 0.12, -4.28), Props.plain(Color(0.5, 0.52, 0.54), 0.4, 0.5))
	var sign_at := Vector3(-0.95, FLOOR_Y + 0.34, -4.35)
	Props.box(node, Vector3(0.42, 0.26, 0.03), sign_at, Props.wood(Color(0.78, 0.64, 0.42), 0.3))
	Props.box(node, Vector3(0.05, 0.4, 0.03), sign_at - Vector3(0, 0.22, 0.01), Props.wood(Color(0.6, 0.46, 0.3), 0.3))
	for i: int in 6:  # quelqu'un a gratté le nom
		var scratch: MeshInstance3D = Props.box(_decor, Vector3(0.07, 0.014, 0.004), sign_at + Vector3(-0.14 + 0.055 * i, 0.01 * (i % 3), 0.018), Props.plain(Color(0.2, 0.13, 0.1)))
		scratch.rotation.z = 0.7 * (1 if i % 2 == 0 else -1)
