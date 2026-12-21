class_name Room
extends Node3D
## Le décor autour de la table : le stand devant le garage (zone 1, dehors, au
## crépuscule) ou l'intérieur du garage (zone 2). Affichage seulement.
##
## Il gère aussi toute la lumière : `set_focus` assombrit la pièce pour ne garder que
## le chemin, `set_mood` donne l'ambiance (normale, étrange, victoire, défaite).

enum Mood { NORMAL, STRANGE, WON, LOST }

const FLOOR_Y: float = -1.9
const WALL_Z: float = -6.4

## [énergie de la lampe, sa couleur, lumière ambiante]
const MOODS: Dictionary = {
	Mood.NORMAL: [5.2, Color(1.0, 0.9, 0.74), 0.8],
	Mood.STRANGE: [2.2, Color(0.72, 0.66, 1.0), 0.35],
	Mood.WON: [7.5, Color(1.0, 0.88, 0.5), 1.0],
	Mood.LOST: [1.9, Color(1.0, 0.36, 0.26), 0.2],
}

var instant: bool = false
var lamp: OmniLight3D
var environment: Environment
var mood: int = Mood.NORMAL
var focus: float = 0.0

var _decor: Node3D
var _shade: Node3D
var _outdoor: bool = true
var _built: bool = false
## Lumières du décor et leur énergie normale : { lumière : énergie }.
var _lights: Dictionary = {}
var _flicker: OmniLight3D
var _energy: float = 5.2
var _ambient: float = 0.8
var _tween: Tween
var _time: float = 0.0


func _init() -> void:
	environment = Environment.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 4.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.1
	environment.ssao_enabled = true
	environment.ssao_radius = 0.5
	environment.ssao_intensity = 1.6
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	# La lampe au-dessus de la table : c'est elle qui éclaire le jeu.
	lamp = Props.light(self, Vector3(0, 3.5, 0.9), Color.WHITE, 3.4, 9.0)
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.6
	lamp.light_size = 0.12
	_build_shade()


## Construit le décor de la zone (rien si c'est déjà le bon).
func build(outdoor: bool) -> void:
	if _built and outdoor == _outdoor:
		return
	_built = true
	_outdoor = outdoor
	_lights.clear()
	_flicker = null
	if _decor != null:
		_decor.queue_free()
	_decor = Node3D.new()
	add_child(_decor)
	if outdoor:
		_build_stand()
	else:
		_build_garage()
	for node: Node in _decor.find_children("*", "Light3D", true, false):
		_lights[node] = (node as Light3D).light_energy
	_apply()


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
		lamp.light_color = wanted[1]
		_apply()
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "_energy", energy, duration)
	_tween.tween_property(self, "_ambient", ambient, duration)
	_tween.tween_property(lamp, "light_color", wanted[1], duration)
	_tween.tween_method(func(_v: float) -> void: _apply(), 0.0, 1.0, duration)


func _apply() -> void:
	lamp.light_energy = _energy
	environment.ambient_light_energy = _ambient
	var level: float = clampf(_ambient / 0.8, 0.0, 1.3)
	for light: Light3D in _lights:
		light.light_energy = float(_lights[light]) * level
	environment.background_energy_multiplier = clampf(level, 0.25, 1.0)


func _process(delta: float) -> void:
	_time += delta
	# La lampe se balance à peine ; dans le garage, le néon clignote de temps en temps.
	_shade.rotation.z = 0.025 * sin(_time * 0.9)
	if _flicker != null and _lights.has(_flicker):
		var blink: float = 1.0 if fmod(_time, 7.0) > 0.35 else (0.35 if fmod(_time * 13.0, 1.0) < 0.5 else 0.9)
		_flicker.light_energy = float(_lights[_flicker]) * clampf(_ambient / 0.8, 0.0, 1.3) * blink


## L'abat-jour, au-dessus du champ de la caméra : on ne voit que son fil et son bord.
func _build_shade() -> void:
	_shade = Node3D.new()
	_shade.position = Vector3(0, 8.0, 0.9)
	add_child(_shade)


# --- Zone 1 : le stand devant le garage ------------------------------------------

func _build_stand() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.13, 0.1, 0.24)
	environment.ambient_light_color = Color(0.5, 0.44, 0.62)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.32, 0.2, 0.34)
	environment.fog_density = 0.016
	var grass: Material = Props.speckle(Color(0.13, 0.25, 0.14), Color(0.2, 0.32, 0.15), 1.2, 22.0)
	Props.box(_decor, Vector3(40, 0.2, 24), Vector3(0, FLOOR_Y - 0.1, -4), grass)
	# L'allée en dalles qui mène à la porte.
	var slab: Material = Props.speckle(Color(0.42, 0.39, 0.4), Color(0.33, 0.3, 0.33), 1.5, 18.0)
	for row: int in 5:
		for column: int in 3:
			Props.box(_decor, Vector3(1.5, 0.06, 1.1), Vector3((column - 1) * 1.58, FLOOR_Y + 0.03, WALL_Z + 1.0 + row * 1.18), slab)
	_build_facade()
	for spot: Vector3 in [Vector3(-6.4, 3.6, -5.4), Vector3(-8.2, 4.6, -7.0), Vector3(6.6, 4.0, -5.6), Vector3(8.6, 4.8, -6.8), Vector3(-5.3, 2.2, -3.6), Vector3(5.6, 2.0, -3.4)]:
		_tree(Vector3(spot.x, FLOOR_Y, spot.z), spot.y)
	_fence(-4.2, -9.0)
	_fence(4.2, 9.0)
	_fairy_lights()
	_gnome(Vector3(3.5, FLOOR_Y, -4.6))
	_mailbox(Vector3(-3.6, FLOOR_Y, -4.4))
	_fireflies()
	Props.light(_decor, Vector3(0, 2.0, -4.6), Color(0.55, 0.5, 1.0), 1.6, 8.0)


## La façade du garage : bardage, porte fermée, et de la lumière qui passe dessous.
func _build_facade() -> void:
	var siding: Material = Props.wood(Color(0.42, 0.3, 0.36), 0.34, false, true)
	var trim: Material = Props.wood(Color(0.72, 0.62, 0.5), 2.0)
	var wall := Node3D.new()
	wall.position = Vector3(0, FLOOR_Y, WALL_Z)
	_decor.add_child(wall)
	Props.box(wall, Vector3(8.4, 4.6, 0.3), Vector3(0, 2.3, 0), siding)
	var door: Material = Props.wood(Color(0.62, 0.3, 0.22), 0.62, false, true)
	Props.box(wall, Vector3(4.6, 3.1, 0.12), Vector3(0, 1.62, 0.17), door)
	for x: float in [-2.42, 2.42]:
		Props.box(wall, Vector3(0.24, 3.4, 0.24), Vector3(x, 1.7, 0.18), trim)
	Props.box(wall, Vector3(5.1, 0.26, 0.26), Vector3(0, 3.35, 0.18), trim)
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		Props.box(wall, Vector3(0.72, 0.34, 0.04), Vector3(x, 2.75, 0.24), Props.glowing(Color(1.0, 0.62, 0.22), 1.3))
	Props.box(wall, Vector3(4.5, 0.07, 0.05), Vector3(0, 0.05, 0.24), Props.glowing(Color(1.0, 0.7, 0.3), 3.0))
	Props.rod(wall, Vector3(-0.35, 0.75, 0.28), Vector3(0.35, 0.75, 0.28), 0.035, Props.plain(Color(0.7, 0.68, 0.62), 0.35, 0.8))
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
	for level: int in 4:
		var leaves: Material = Props.speckle(Color(0.09, 0.2, 0.17).lightened(0.035 * level), Color(0.13, 0.28, 0.2), 3.0, 14.0)
		Props.tube(node, 0.02, tall * (0.3 - 0.055 * level), tall * 0.34, Vector3(0, tall * (0.34 + 0.19 * level), 0), leaves, 9).rotation.y = level


func _fence(from_x: float, to_x: float) -> void:
	var white: Material = Props.wood(Color(0.66, 0.6, 0.6), 0.6)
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


func _mailbox(at: Vector3) -> void:
	var red: Material = Props.plain(Color(0.62, 0.16, 0.14), 0.45)
	Props.rod(_decor, at, at + Vector3(0, 1.1, 0), 0.06, Props.wood(Color(0.4, 0.28, 0.2), 0.2))
	Props.box(_decor, Vector3(0.42, 0.32, 0.62), at + Vector3(0, 1.26, 0), red)
	var top: MeshInstance3D = Props.tube(_decor, 0.21, 0.21, 0.62, at + Vector3(0, 1.42, 0), red)
	top.rotation.x = PI / 2.0
	Props.box(_decor, Vector3(0.03, 0.3, 0.06), at + Vector3(0.24, 1.55, 0.1), Props.plain(Color(0.95, 0.75, 0.25)))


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


# --- Zone 2 : dans le garage -------------------------------------------------------

func _build_garage() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.03, 0.045)
	environment.ambient_light_color = Color(0.44, 0.46, 0.52)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.09, 0.08, 0.1)
	environment.fog_density = 0.03
	Props.box(_decor, Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.speckle(Color(0.3, 0.3, 0.32), Color(0.2, 0.2, 0.22), 0.9, 16.0))
	var bricks: Material = Props.speckle(Color(0.34, 0.27, 0.25), Color(0.25, 0.2, 0.2), 1.4, 12.0)
	Props.box(_decor, Vector3(16, 7, 0.3), Vector3(0, FLOOR_Y + 3.5, WALL_Z), bricks)
	for side: float in [-1.0, 1.0]:
		Props.box(_decor, Vector3(0.3, 7, 16), Vector3(side * 7.6, FLOOR_Y + 3.5, 0), bricks)
	_tool_wall()
	_shelf(Vector3(-5.0, FLOOR_Y, WALL_Z + 0.9))
	_shelf(Vector3(5.1, FLOOR_Y, WALL_Z + 0.9))
	_tires(Vector3(4.4, FLOOR_Y, -4.2))
	_boxes(Vector3(-4.4, FLOOR_Y, -4.3))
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
