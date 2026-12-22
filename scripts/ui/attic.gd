class_name Attic
extends RefCounted
## Le décor de la zone 5 : un grenier où l'on a rangé tout ce que quelqu'un a aimé.
## Construit par Room dans `decor` ; ce qui se balance va dans `swaying`.

const FLOOR_Y: float = Room.FLOOR_Y
const WALL_Z: float = Room.WALL_Z
const INK: float = 0.012

const SHEET := Color(0.86, 0.83, 0.78)
const GOLD := Color(0.82, 0.62, 0.26)


static func set_air(environment: Environment) -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.035, 0.06)
	environment.ambient_light_color = Color(0.5, 0.42, 0.52)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.24, 0.17, 0.2)
	environment.fog_density = 0.03


static func build(decor: Node3D, swaying: Array[Node3D]) -> void:
	Props.box(decor, Vector3(20, 0.2, 18), Vector3(0, FLOOR_Y - 0.1, -1), Props.wood(Color(0.36, 0.25, 0.2), 0.42, true))
	_roof(decor)
	_skylight(decor, Vector3(3.75, 2.2, WALL_Z + 0.16))
	_photo(decor, Vector3(-3.15, 1.62, WALL_Z + 0.2))
	_frames(decor)
	_ghosts(decor)
	_trunks(decor, Vector3(-3.3, FLOOR_Y, -5.1))
	_dress_form(decor, Vector3(2.75, FLOOR_Y, -4.9))
	_floor_lamp(decor, Vector3(-5.0, FLOOR_Y, -3.7))
	_books(decor, Vector3(4.9, FLOOR_Y, -4.4))
	_webs(decor)
	# Une ampoule nue, au bout de son fil.
	var bulb := Node3D.new()
	bulb.position = Vector3(2.0, 4.6, -4.4)
	decor.add_child(bulb)
	swaying.append(bulb)
	Props.rod(bulb, Vector3.ZERO, Vector3(0, -1.25, 0), 0.014, Props.plain(Color(0.1, 0.08, 0.08)))
	Props.tube(bulb, 0.045, 0.055, 0.1, Vector3(0, -1.28, 0), Props.plain(GOLD, 0.4, 0.5), 10)
	Props.ball(bulb, 0.095, Vector3(0, -1.4, 0), Props.glowing(Color(1.0, 0.82, 0.5), 2.2))
	Props.light(bulb, Vector3(0, -1.45, 0), Color(1.0, 0.76, 0.46), 1.5, 5.5)
	Props.light(decor, Vector3(0, 2.0, WALL_Z + 1.9), Color(1.0, 0.76, 0.6), 1.5, 6.5)
	Props.light(decor, Vector3(3.9, 1.5, WALL_Z + 1.3), Color(0.55, 0.65, 1.0), 1.5, 5.0)


## Le mur du fond en planches, le toit en pente et ses poutres.
static func _roof(decor: Node3D) -> void:
	var beam: Material = Props.wood(Color(0.33, 0.21, 0.15), 0.3)
	Props.box(decor, Vector3(16, 8, 0.3), Vector3(0, FLOOR_Y + 4.0, WALL_Z), Props.wood(Color(0.47, 0.34, 0.31), 0.46, false, true))
	for side: float in [-1.0, 1.0]:
		var slope := Node3D.new()  # le toit descend jusqu'au plancher ou presque
		slope.position = Vector3(side * 5.6, 2.35, -1.0)
		slope.rotation.z = -side * 0.86
		decor.add_child(slope)
		Props.box(slope, Vector3(8.4, 0.2, 13), Vector3.ZERO, Props.wood(Color(0.4, 0.29, 0.28), 0.5, true))
		for i: int in 5:
			Props.box(slope, Vector3(8.4, 0.26, 0.24), Vector3(0, -0.2, -4.9 + 2.0 * i), beam)
		Props.ink(slope, INK)
	var posts := Node3D.new()
	decor.add_child(posts)
	Props.box(posts, Vector3(9.4, 0.26, 0.26), Vector3(0, 3.62, WALL_Z + 0.5), beam)
	for side: float in [-1.0, 1.0]:
		Props.box(posts, Vector3(0.24, 5.6, 0.24), Vector3(side * 2.35, FLOOR_Y + 2.8, WALL_Z + 0.3), beam)
	Props.ink(posts, INK)


## La lucarne ronde : la seule sortie, et la lune derrière.
static func _skylight(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	var wood: Material = Props.wood(Color(0.62, 0.45, 0.32), 0.2)
	Props.tube(node, 0.62, 0.62, 0.04, Vector3.ZERO, Props.glowing(Color(0.3, 0.42, 0.72), 0.8), 32).rotation.x = PI / 2.0
	Props.tube(node, 0.2, 0.2, 0.02, Vector3(0.16, 0.2, 0.03), Props.glowing(Color(1.0, 0.96, 0.8), 1.6), 24).rotation.x = PI / 2.0
	Props.ring(node, 0.58, 0.76, Vector3(0, 0, 0.03), wood).rotation.x = PI / 2.0
	Props.box(node, Vector3(0.05, 1.2, 0.05), Vector3(0, 0, 0.05), wood)
	Props.box(node, Vector3(1.2, 0.05, 0.05), Vector3(0, 0, 0.05), wood)
	Props.box(node, Vector3(1.2, 0.07, 0.26), Vector3(0, -0.74, 0.12), wood)
	Props.ink(node, INK)


## Une photo encadrée : un garage, quelqu'un avec un chapeau, quelqu'un de plus petit.
static func _photo(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.z = 0.06
	decor.add_child(node)
	Props.box(node, Vector3(1.5, 1.14, 0.08), Vector3.ZERO, Props.plain(GOLD, 0.4, 0.4))
	Props.box(node, Vector3(1.26, 0.9, 0.03), Vector3(0, 0, 0.04), Props.plain(Color(0.86, 0.78, 0.62)))
	Props.ink(node, INK)
	var sepia: Array[Color] = [Color(0.72, 0.62, 0.47), Color(0.46, 0.34, 0.27), Color(0.6, 0.42, 0.33), Color(0.24, 0.17, 0.15), Color(0.93, 0.87, 0.74)]
	var picture := Node3D.new()
	picture.position.z = 0.06
	node.add_child(picture)
	Props.box(picture, Vector3(1.26, 0.26, 0.004), Vector3(0, -0.32, 0), Props.plain(sepia[0]))
	Props.box(picture, Vector3(0.84, 0.5, 0.006), Vector3(0.06, 0.02, 0), Props.plain(sepia[1]))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.0, 0.2, 0.006)
	Props.add(picture, roof, Vector3(0.06, 0.35, 0.001), Props.plain(sepia[3]))
	Props.box(picture, Vector3(0.52, 0.36, 0.006), Vector3(0.06, -0.05, 0.003), Props.plain(sepia[2]))
	for i: int in 3:
		Props.box(picture, Vector3(0.52, 0.01, 0.006), Vector3(0.06, 0.04 - 0.09 * i, 0.005), Props.plain(sepia[1]))
	Props.box(picture, Vector3(0.13, 0.32, 0.006), Vector3(-0.24, -0.2, 0.008), Props.plain(sepia[3]))  # le grand
	Props.ball(picture, 0.05, Vector3(-0.24, 0.0, 0.008), Props.plain(sepia[4]), Vector3(1, 1.1, 0.1))
	Props.box(picture, Vector3(0.17, 0.014, 0.006), Vector3(-0.24, 0.045, 0.012), Props.plain(sepia[3]))
	Props.box(picture, Vector3(0.09, 0.08, 0.006), Vector3(-0.24, 0.085, 0.012), Props.plain(sepia[3]))
	Props.box(picture, Vector3(0.09, 0.15, 0.006), Vector3(-0.05, -0.27, 0.008), Props.plain(sepia[4]))  # le petit
	Props.ball(picture, 0.042, Vector3(-0.05, -0.155, 0.008), Props.plain(sepia[4]), Vector3(1, 1.05, 0.1))
	Props.box(picture, Vector3(0.1, 0.018, 0.006), Vector3(-0.145, -0.23, 0.01), Props.plain(sepia[3])).rotation.z = -0.25


## Des cadres vides, tournés vers le mur, ou de travers.
static func _frames(decor: Node3D) -> void:
	var node := Node3D.new()
	decor.add_child(node)
	for spot: Array in [[Vector3(-1.72, 1.35, 0.2), Vector2(0.5, 0.66), -0.05], [Vector3(1.72, 1.3, 0.2), Vector2(0.6, 0.5), 0.09], [Vector3(1.66, 0.4, 0.2), Vector2(0.42, 0.56), -0.12], [Vector3(-1.6, 0.35, 0.2), Vector2(0.6, 0.46), 0.05]]:
		var frame := Node3D.new()
		frame.position = spot[0] + Vector3(0, 0, WALL_Z)
		frame.rotation.z = spot[2]
		node.add_child(frame)
		var size: Vector2 = spot[1]
		Props.box(frame, Vector3(size.x + 0.14, size.y + 0.14, 0.06), Vector3.ZERO, Props.plain(GOLD.darkened(0.2), 0.45, 0.3))
		Props.box(frame, Vector3(size.x, size.y, 0.03), Vector3(0, 0, 0.03), Props.plain(Color(0.2, 0.16, 0.2)))
	Props.ink(node, INK)


## Des meubles sous des draps. Il y en a un qui a l'air assis.
static func _ghosts(decor: Node3D) -> void:
	var cloth: Material = Props.speckle(SHEET, SHEET.darkened(0.12), 1.4, 12.0)
	for spot: Array in [[Vector3(4.55, FLOOR_Y, -5.5), 1.0, 0.95], [Vector3(-5.3, FLOOR_Y, -5.3), 1.25, 0.8]]:
		var node := Node3D.new()
		node.position = spot[0]
		decor.add_child(node)
		var tall: float = spot[1]
		var wide: float = spot[2]
		Props.ball(node, 0.62, Vector3(0, tall * 1.15, 0), cloth, Vector3(wide, 0.7, 0.75))
		Props.box(node, Vector3(1.12 * wide, tall * 1.1, 0.8), Vector3(0, tall * 0.56, 0.05), cloth)
		for i: int in 9:  # les plis qui tombent
			var angle: float = PI * i / 8.0
			Props.tube(node, 0.09, 0.17, tall * 1.15, Vector3(cos(angle) * 0.62 * wide, tall * 0.55, 0.12 + sin(angle) * 0.42), cloth, 9)
		Props.ink(node, INK)


## Une malle ouverte, deux valises, et tout ce qui dépasse.
static func _trunks(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = 0.22
	decor.add_child(node)
	var leather: Material = Props.plain(Color(0.46, 0.27, 0.18), 0.6)
	var brass: Material = Props.plain(GOLD, 0.35, 0.5)
	Props.box(node, Vector3(1.7, 0.8, 0.85), Vector3(0, 0.4, 0), leather)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.8, -0.42)
	lid.rotation.x = -1.15
	node.add_child(lid)
	Props.box(lid, Vector3(1.7, 0.22, 0.85), Vector3(0, 0.11, 0.42), leather)
	for x: float in [-0.6, 0.6]:
		Props.box(node, Vector3(0.1, 0.82, 0.88), Vector3(x, 0.4, 0), brass)
		Props.box(lid, Vector3(0.1, 0.24, 0.87), Vector3(x, 0.11, 0.42), brass)
	for i: int in 5:  # des tissus et des lettres
		Props.ball(node, 0.24, Vector3(-0.62 + 0.31 * i, 0.82, 0.08 * sin(i * 2.0)), Props.plain([Color(0.75, 0.35, 0.4), Color(0.9, 0.85, 0.7), Color(0.35, 0.5, 0.65), Color(0.85, 0.65, 0.35), Color(0.55, 0.45, 0.62)][i]), Vector3(1.0, 0.55, 0.9))
	for i: int in 2:  # les valises
		var case := Node3D.new()
		case.position = Vector3(1.42, 0.2 + 0.36 * i, 0.12)
		case.rotation.y = -0.25 + 0.4 * i
		node.add_child(case)
		Props.box(case, Vector3(0.95 - 0.15 * i, 0.34, 0.6), Vector3.ZERO, Props.plain([Color(0.32, 0.42, 0.4), Color(0.62, 0.4, 0.26)][i]))
		Props.box(case, Vector3(0.28, 0.06, 0.05), Vector3(0, 0.02, 0.32), brass)
	Props.ink(node, INK)


## Un mannequin de couture, une robe commencée.
static func _dress_form(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = -0.4
	decor.add_child(node)
	var cloth: Material = Props.speckle(Color(0.76, 0.66, 0.52), Color(0.68, 0.57, 0.44), 2.0, 26.0)
	Props.tube(node, 0.04, 0.05, 1.3, Vector3(0, 0.65, 0), Props.wood(Color(0.42, 0.27, 0.18), 0.1), 10)
	for i: int in 3:
		var angle: float = TAU * i / 3.0
		Props.rod(node, Vector3(0, 0.25, 0), Vector3(cos(angle) * 0.4, 0.02, sin(angle) * 0.4), 0.03, Props.plain(Color(0.35, 0.22, 0.15)))
	Props.ball(node, 0.32, Vector3(0, 1.35, 0), cloth, Vector3(1.0, 0.95, 0.75))
	Props.ball(node, 0.3, Vector3(0, 1.82, 0.02), cloth, Vector3(1.12, 1.0, 0.78))
	Props.tube(node, 0.08, 0.13, 0.22, Vector3(0, 2.15, 0), cloth, 14)
	Props.ball(node, 0.06, Vector3(0, 2.3, 0), Props.wood(Color(0.42, 0.27, 0.18), 0.1))
	Props.tube(node, 0.3, 0.62, 0.75, Vector3(0, 1.02, 0), Props.plain(Color(0.6, 0.3, 0.38)), 14)
	for i: int in 6:  # un mètre ruban, des épingles
		Props.box(node, Vector3(0.05, 0.14, 0.012), Vector3(0.13 - 0.012 * i, 1.98 - 0.13 * i, 0.27), Props.plain(Color(0.95, 0.82, 0.3)))
	Props.ink(node, INK)


## Un lampadaire à franges qui marche encore. Personne ne l'a allumé.
static func _floor_lamp(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	var brass: Material = Props.plain(GOLD.darkened(0.15), 0.35, 0.5)
	Props.tube(node, 0.24, 0.3, 0.08, Vector3(0, 0.04, 0), brass)
	Props.tube(node, 0.03, 0.04, 2.4, Vector3(0, 1.25, 0), brass, 12)
	Props.tube(node, 0.26, 0.52, 0.5, Vector3(0, 2.6, 0), Props.glowing(Color(0.95, 0.56, 0.36), 0.75), 20)
	for i: int in 16:
		var angle: float = TAU * i / 16.0
		Props.box(node, Vector3(0.02, 0.13, 0.02), Vector3(cos(angle) * 0.5, 2.29, sin(angle) * 0.5), Props.plain(Color(0.92, 0.78, 0.5)))
	Props.ink(node, INK)
	Props.light(node, Vector3(0, 2.2, 0.3), Color(1.0, 0.6, 0.38), 1.6, 4.5)


## Des livres en piles de travers, une horloge arrêtée dessus.
static func _books(decor: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	decor.add_child(node)
	var covers: Array[Color] = [Color(0.6, 0.24, 0.24), Color(0.26, 0.4, 0.5), Color(0.74, 0.56, 0.28), Color(0.34, 0.45, 0.32), Color(0.5, 0.34, 0.5)]
	for pile: int in 2:
		for i: int in 6 + 3 * pile:
			var book := Node3D.new()
			book.position = Vector3(0.75 * pile, 0.08 + 0.15 * i, -0.2 * pile)
			book.rotation.y = 0.35 * sin(i * 2.3 + pile)
			node.add_child(book)
			Props.box(book, Vector3(0.6, 0.14, 0.45), Vector3.ZERO, Props.plain(covers[(i * 2 + pile) % 5]))
			Props.box(book, Vector3(0.56, 0.1, 0.46), Vector3(0.03, 0, 0.005), Props.plain(Color(0.92, 0.86, 0.72)))
	var clock := Node3D.new()
	clock.position = Vector3(0, 1.22, 0)
	node.add_child(clock)
	Props.box(clock, Vector3(0.5, 0.5, 0.22), Vector3.ZERO, Props.wood(Color(0.42, 0.26, 0.17), 0.12))
	Props.tube(clock, 0.19, 0.19, 0.03, Vector3(0, 0.02, 0.11), Props.plain(Color(0.96, 0.92, 0.8)), 24).rotation.x = PI / 2.0
	Props.rod(clock, Vector3(0, 0.02, 0.14), Vector3(0, 0.15, 0.14), 0.01, Props.plain(Color.BLACK))
	Props.rod(clock, Vector3(0, 0.02, 0.14), Vector3(-0.08, -0.03, 0.14), 0.012, Props.plain(Color.BLACK))
	Props.ink(node, INK)


## Des toiles d'araignée dans les coins.
static func _webs(decor: Node3D) -> void:
	var silk: Material = Props.plain(Color(0.8, 0.8, 0.85))
	for side: float in [-1.0, 1.0]:
		var node := Node3D.new()
		node.position = Vector3(side * 2.2, 3.46, WALL_Z + 0.55)
		decor.add_child(node)
		for i: int in 5:
			var angle: float = (PI if side > 0.0 else 0.0) + side * -(PI / 2.0) * i / 4.0 * -1.0
			var end := Vector3(-side * absf(cos(angle)), -absf(sin(angle)), 0) * 0.85
			Props.rod(node, Vector3.ZERO, end, 0.006, silk)
			for k: int in 3:
				if i == 0:
					continue
				var last: float = angle - side * (PI / 2.0) / 4.0
				var reach: float = 0.27 + 0.24 * k
				Props.rod(node, Vector3(-side * absf(cos(last)), -absf(sin(last)), 0) * reach, Vector3(-side * absf(cos(angle)), -absf(sin(angle)), 0) * reach, 0.005, silk)
