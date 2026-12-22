class_name ScaleLook
extends RefCounted
## L'habillage de la balance, différent dans chaque zone : laiton de fête foraine au stand,
## pièces de voiture au garage, bois et lianes dans la serre, glace et boîtes de conserve
## dans la chambre froide, livres et soucoupes au grenier, bobines de film dans la
## salle des souvenirs, porcelaine blanche dans le vide. La table garde la mécanique
## (fléau, plateaux, aiguille, collisions) ; ici il n'y a que ce qu'on voit.

## Le plateau du joueur est bleu-vert, celui de l'adversaire est rouge, partout.
const PLAYER_COLOR := Color(0.2, 0.55, 0.56)
const ENEMY_COLOR := Color(0.68, 0.18, 0.2)
## Rayon des plateaux, et distance du plateau sous son crochet.
const PAN_RADIUS: float = 0.26
const PAN_DEPTH: float = 0.45
## L'aiguille tourne à cette hauteur au-dessus du fléau, devant un cadran de ce rayon.
const DIAL_HEIGHT: float = 0.34
const DIAL_RADIUS: float = 0.42
const TICK_RADIUS: float = 0.34


## Habille la balance. `pans` = [ennemi, joueur] ; `half` = demi-longueur du fléau.
static func dress(place: StringName, base: Node3D, beam: Node3D, pans: Array[Node3D], dial: Node3D, needle: Node3D, height: float, half: float) -> void:
	var parts: Array[Node3D] = []
	for holder: Node3D in [base, beam, pans[0], pans[1], dial, needle]:
		var old: Node = holder.get_node_or_null("Look")
		if old != null:
			holder.remove_child(old)
			old.queue_free()
		var look := Node3D.new()
		look.name = "Look"
		holder.add_child(look)
		parts.append(look)
	match place:
		&"stand": _fair(parts, height, half)
		&"greenhouse": _garden(parts, height, half)
		&"cold_room": _frozen(parts, height, half)
		&"attic": _heirloom(parts, height, half)
		&"memories": _cinema(parts, height, half)
		&"void": _porcelain(parts, height, half)
		_: _garage(parts, height, half)
	for part: Node3D in parts:
		Props.ink(part, 0.007)


# --- Stand : le laiton d'une fête foraine --------------------------------------------

static func _fair(parts: Array[Node3D], height: float, half: float) -> void:
	var brass: Material = Props.plain(Color(0.88, 0.65, 0.28), 0.3, 0.5)
	var pale: Material = Props.plain(Color(0.97, 0.8, 0.45), 0.3, 0.4)
	var red: Material = Props.plain(Color(0.62, 0.15, 0.15), 0.35)
	var base: Node3D = parts[0]
	Props.tube(base, 0.27, 0.31, 0.06, Vector3(0, 0.03, 0), red, 28)
	Props.ring(base, 0.24, 0.29, Vector3(0, 0.065, 0), brass)
	Props.tube(base, 0.08, 0.2, 0.1, Vector3(0, 0.11, 0), brass, 24)
	Props.tube(base, 0.03, 0.042, height - 0.12, Vector3(0, height / 2.0 + 0.06, 0), brass, 16)
	for spot: Array in [[0.2, 0.06], [0.46, 0.05], [0.78, 0.055]]:
		Props.ball(base, spot[1], Vector3(0, height * spot[0], 0), pale, Vector3(1, 0.75, 1))
	for i: int in 3:  # un ruban rouge autour de la colonne
		Props.ring(base, 0.03, 0.05, Vector3(0, height * (0.56 + 0.05 * i), 0), red).rotation.x = 0.35
	Props.ball(base, 0.062, Vector3(0, height, 0), pale)
	Props.rod(base, Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.02, brass)
	var beam: Node3D = parts[1]
	for side: float in [-1.0, 1.0]:
		var end := Vector3(0, 0, side * half)
		Props.rod(beam, Vector3.ZERO, end * 0.55 + Vector3(0, 0.045, 0), 0.024, brass)
		Props.rod(beam, end * 0.55 + Vector3(0, 0.045, 0), end, 0.018, brass)
		Props.ball(beam, 0.034, end * 0.55 + Vector3(0, 0.045, 0), pale)
		Props.ring(beam, 0.028, 0.044, end + Vector3(0, 0.035, side * 0.03), brass).rotation.z = PI / 2.0
	for i: int in 2:
		_hanging(parts[2 + i], pale, 0.006)
		var enamel: Material = Props.plain(ENEMY_COLOR if i == 0 else PLAYER_COLOR, 0.25)
		Props.tube(parts[2 + i], PAN_RADIUS, 0.17, 0.05, Vector3(0, -PAN_DEPTH - 0.012, 0), brass, 30)
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), enamel, 30)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.022, PAN_RADIUS + 0.012, Vector3(0, -PAN_DEPTH + 0.02, 0), pale)
		Props.ball(parts[2 + i], 0.04, Vector3(0, -PAN_DEPTH - 0.055, 0), brass)
	_dial(parts[4], Props.plain(Color(0.98, 0.92, 0.77), 0.6), brass, Color(0.3, 0.2, 0.14))
	for i: int in 9:  # des petites ampoules autour du cadran
		var angle: float = lerpf(-1.9, 1.9, i / 8.0)
		Props.ball(parts[4], 0.026, _dial_center() + Vector3(sin(angle), cos(angle), 0) * (DIAL_RADIUS + 0.02) + Vector3(0, 0, 0.02), Props.glowing([Color(1.0, 0.8, 0.4), Color(1.0, 0.5, 0.42)][i % 2], 0.7))
	_needle(parts[5], Props.plain(Color(0.16, 0.1, 0.1), 0.4), pale)


# --- Garage : des pièces de voiture --------------------------------------------------

static func _garage(parts: Array[Node3D], height: float, half: float) -> void:
	var steel: Material = Props.plain(Color(0.66, 0.7, 0.74), 0.3, 0.65)
	var dark: Material = Props.plain(Color(0.2, 0.21, 0.24), 0.45, 0.4)
	var rubber: Material = Props.plain(Color(0.09, 0.09, 0.1), 0.9)
	var paint: Material = Props.plain(Color(0.85, 0.42, 0.13), 0.4, 0.2)
	var base: Node3D = parts[0]
	Props.ring(base, 0.17, 0.33, Vector3(0, 0.07, 0), rubber)  # un petit pneu à plat
	Props.tube(base, 0.18, 0.18, 0.08, Vector3(0, 0.06, 0), steel, 24)
	for i: int in 5:
		Props.tube(base, 0.018, 0.018, 0.03, Vector3(cos(i * TAU / 5.0) * 0.11, 0.11, sin(i * TAU / 5.0) * 0.11), dark, 6)
	Props.tube(base, 0.05, 0.05, height * 0.5, Vector3(0, height * 0.32, 0), paint, 14)  # le cric
	Props.tube(base, 0.032, 0.032, height * 0.5, Vector3(0, height * 0.75, 0), steel, 14)
	Props.ring(base, 0.035, 0.065, Vector3(0, height * 0.57, 0), dark)
	Props.rod(base, Vector3(0, height * 0.2, 0), Vector3(0.2, height * 0.32, 0.04), 0.014, steel)
	Props.tube(base, 0.085, 0.085, 0.07, Vector3(0, height, 0), dark, 6).rotation.z = PI / 2.0  # un gros écrou
	Props.rod(base, Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.022, steel)
	var beam: Node3D = parts[1]
	Props.rod(beam, Vector3(0, 0, -half - 0.04), Vector3(0, 0, half + 0.04), 0.026, steel)  # un tuyau
	for side: float in [-1.0, 1.0]:
		Props.tube(beam, 0.043, 0.043, 0.08, Vector3(0, 0, side * half * 0.5), paint, 6).rotation.x = PI / 2.0
		Props.tube(beam, 0.042, 0.042, 0.05, Vector3(0, 0, side * half), dark, 6).rotation.x = PI / 2.0
	for i: int in 2:
		_hanging(parts[2 + i], dark, 0.009)
		# Deux enjoliveurs retournés.
		Props.tube(parts[2 + i], PAN_RADIUS, 0.19, 0.05, Vector3(0, -PAN_DEPTH - 0.012, 0), steel, 30)
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), dark, 30)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.024, PAN_RADIUS + 0.014, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain(ENEMY_COLOR if i == 0 else PLAYER_COLOR, 0.35, 0.3))
	_dial(parts[4], Props.plain(Color(0.07, 0.08, 0.1), 0.4), steel, Color(0.92, 0.94, 0.9))  # un compteur de vitesse
	Props.box(parts[4], Vector3(0.2, 0.07, 0.01), Vector3(0, -0.13, -0.004), Props.plain(Color(0.86, 0.85, 0.76)))
	for i: int in 4:
		Props.box(parts[4], Vector3(0.036, 0.048, 0.006), Vector3(-0.066 + 0.044 * i, -0.13, 0.003), Props.plain(Color(0.12, 0.12, 0.13)))
	_needle(parts[5], Props.glowing(Color(1.0, 0.42, 0.12), 0.8), dark)


# --- Serre : du bois, des lianes et une fleur ------------------------------------------

static func _garden(parts: Array[Node3D], height: float, half: float) -> void:
	var bark: Material = Props.speckle(Color(0.4, 0.28, 0.18), Color(0.3, 0.2, 0.13), 5.0, 40.0)
	var vine: Material = Props.plain(Color(0.34, 0.58, 0.26))
	var leaf: Material = Props.plain(Color(0.42, 0.7, 0.32))
	var clay: Material = Props.plain(Color(0.74, 0.4, 0.27))
	var base: Node3D = parts[0]
	Props.tube(base, 0.21, 0.3, 0.1, Vector3(0, 0.05, 0), bark, 11)  # une souche
	Props.tube(base, 0.2, 0.2, 0.012, Vector3(0, 0.102, 0), Props.plain(Color(0.75, 0.58, 0.38)), 11)
	Props.ball(base, 0.14, Vector3(0.18, 0.05, 0.12), Props.speckle(Color(0.33, 0.5, 0.22), Color(0.24, 0.38, 0.17), 8.0, 60.0), Vector3(1, 0.5, 1))
	var trunk: Array[Vector3] = [Vector3(0, 0.08, 0), Vector3(0.05, height * 0.33, 0.01), Vector3(-0.035, height * 0.66, 0), Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0)]
	for i: int in 4:
		Props.rod(base, trunk[i], trunk[i + 1], 0.055 - 0.009 * i, bark)
		Props.ball(base, 0.056 - 0.008 * i, trunk[i + 1], bark)
	var before := Vector3(0.07, 0.1, 0)
	for i: int in 16:  # une liane s'enroule autour
		var turn: float = i * 0.85
		var next := Vector3(cos(turn) * 0.075, 0.1 + (height - 0.14) * (i + 1) / 16.0, sin(turn) * 0.075)
		Props.rod(base, before, next, 0.011, vine)
		if i % 3 == 1:
			Props.ball(base, 0.045, next + Vector3(cos(turn), 0.2, sin(turn)) * 0.04, leaf, Vector3(1.2, 0.35, 0.8)).rotation = Vector3(0.4, -turn, 0.4)
		before = next
	var beam: Node3D = parts[1]
	for side: float in [-1.0, 1.0]:
		var bend := Vector3(0.02 * side, 0.05, side * half * 0.5)
		var end := Vector3(0, 0, side * half)
		Props.rod(beam, Vector3.ZERO, bend, 0.032, bark)
		Props.rod(beam, bend, end + Vector3(0, 0, side * 0.03), 0.024, bark)
		Props.ball(beam, 0.03, bend, bark)
		Props.rod(beam, bend, bend + Vector3(0.05, 0.12, side * 0.05), 0.011, bark)
		for i: int in 2:
			Props.ball(beam, 0.05, bend + Vector3(0.05 + 0.03 * i, 0.13 + 0.02 * i, side * (0.04 + 0.07 * i)), leaf, Vector3(0.5, 0.3, 1.2)).rotation.x = 0.5 * side
	for i: int in 2:
		_hanging(parts[2 + i], vine, 0.009, leaf)
		Props.tube(parts[2 + i], PAN_RADIUS, 0.19, 0.05, Vector3(0, -PAN_DEPTH - 0.012, 0), clay, 26)  # des soucoupes de pot
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), Props.plain(Color(0.6, 0.31, 0.21)), 26)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.024, PAN_RADIUS + 0.014, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain((ENEMY_COLOR if i == 0 else PLAYER_COLOR).lightened(0.1), 0.6))
	for i: int in 12:  # le cadran est le cœur d'une fleur
		var angle: float = TAU * i / 12.0
		var petal: MeshInstance3D = Props.ball(parts[4], 0.14, _dial_center() + Vector3(sin(angle), cos(angle), 0) * (DIAL_RADIUS + 0.03) + Vector3(0, 0, -0.04), Props.plain(Color(0.93, 0.5, 0.62) if i % 2 == 0 else Color(0.85, 0.38, 0.55)), Vector3(0.75, 1.15, 0.2))
		petal.rotation.z = -angle
	_dial(parts[4], Props.plain(Color(0.97, 0.88, 0.62), 0.8), Props.plain(Color(0.86, 0.66, 0.26), 0.7), Color(0.32, 0.22, 0.12))
	_needle(parts[5], Props.plain(Color(0.28, 0.42, 0.17), 0.6), Props.plain(Color(0.5, 0.3, 0.16)))


# --- Chambre froide : de la glace et des boîtes de conserve ------------------------------

static func _frozen(parts: Array[Node3D], height: float, half: float) -> void:
	var ice: Material = Props.plain(Color(0.62, 0.86, 0.97), 0.08)
	var pale: Material = Props.plain(Color(0.82, 0.94, 1.0), 0.12)
	var snow: Material = Props.plain(Color(0.95, 0.98, 1.0))
	var tin: Material = Props.plain(Color(0.74, 0.79, 0.83), 0.28, 0.6)
	var base: Node3D = parts[0]
	Props.ball(base, 0.32, Vector3(0, 0.02, 0), snow, Vector3(1.05, 0.32, 1.0))  # un tas de neige
	for i: int in 3:  # la colonne : des blocs de glace empilés de travers
		var tall: float = (height - 0.08) / 3.0
		var block: MeshInstance3D = Props.tube(base, 0.062 - 0.012 * i, 0.078 - 0.012 * i, tall, Vector3(0.012 * sin(i * 2.0), 0.08 + tall * (i + 0.5), 0), ice if i % 2 == 0 else pale, 6)
		block.rotation.y = i * 0.6
		Props.ball(base, 0.075 - 0.01 * i, Vector3(0, 0.08 + tall * (i + 1), 0), snow, Vector3(1, 0.3, 1))
	for i: int in 5:
		var angle: float = i * 1.3
		var spike: MeshInstance3D = Props.tube(base, 0.0, 0.035, 0.16 + 0.05 * (i % 3), Vector3(cos(angle) * 0.19, 0.13, sin(angle) * 0.19), pale, 5)
		spike.rotation = Vector3(0.45 * sin(angle), 0, -0.45 * cos(angle))
	Props.ball(base, 0.06, Vector3(0, height, 0), tin)
	Props.rod(base, Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.022, tin)
	var beam: Node3D = parts[1]
	Props.rod(beam, Vector3(0, 0, -half - 0.03), Vector3(0, 0, half + 0.03), 0.024, tin)
	for i: int in 8:  # des stalactites sous le fléau
		var z: float = lerpf(-0.86, 0.86, i / 7.0) * half
		var long: float = 0.07 + 0.045 * ((i * 2) % 3)
		Props.tube(beam, 0.018, 0.0, long, Vector3(0, -0.02 - long / 2.0, z), pale, 6)
	Props.ball(beam, 0.05, Vector3(0, 0.022, half * 0.45), snow, Vector3(0.7, 0.4, 2.2))
	Props.ball(beam, 0.05, Vector3(0, 0.022, -half * 0.5), snow, Vector3(0.7, 0.4, 1.8))
	for i: int in 2:
		_hanging(parts[2 + i], tin, 0.007)
		Props.tube(parts[2 + i], PAN_RADIUS, PAN_RADIUS - 0.02, 0.05, Vector3(0, -PAN_DEPTH - 0.012, 0), tin, 30)  # des couvercles de conserve
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), Props.plain(Color(0.55, 0.62, 0.68), 0.3, 0.5), 30)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.024, PAN_RADIUS + 0.014, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain((ENEMY_COLOR if i == 0 else PLAYER_COLOR).lightened(0.08), 0.3))
		for k: int in 4:
			var angle: float = k * 1.6 + 0.4
			Props.tube(parts[2 + i], 0.016, 0.0, 0.09 + 0.03 * (k % 2), Vector3(cos(angle) * 0.24, -PAN_DEPTH - 0.08, sin(angle) * 0.24), pale, 6)
	_dial(parts[4], Props.plain(Color(0.9, 0.96, 1.0), 0.4), Props.plain(Color(0.42, 0.58, 0.72), 0.3, 0.4), Color(0.16, 0.26, 0.4))  # un thermomètre
	for i: int in 9:  # de la neige sur le dessus
		var angle: float = lerpf(-1.0, 1.0, i / 8.0)
		Props.ball(parts[4], 0.075, _dial_center() + Vector3(sin(angle), cos(angle), 0) * (DIAL_RADIUS + 0.035), snow, Vector3(1.3, 0.62 + 0.25 * cos(angle), 0.8)).rotation.z = -angle
	for i: int in 6:
		var angle: float = PI + lerpf(-1.1, 1.1, i / 5.0)
		var long: float = 0.08 + 0.04 * (i % 3)
		Props.tube(parts[4], 0.02, 0.0, long, _dial_center() + Vector3(sin(angle), cos(angle), 0) * (DIAL_RADIUS + 0.02) + Vector3(0, -long / 2.0, 0), pale, 6)
	_needle(parts[5], Props.plain(Color(0.75, 0.16, 0.16), 0.3), tin)


# --- Grenier : des livres, une règle d'écolier et des soucoupes -----------------------------

static func _heirloom(parts: Array[Node3D], height: float, half: float) -> void:
	var walnut: Material = Props.wood(Color(0.45, 0.28, 0.18), 0.08)
	var gold: Material = Props.plain(Color(0.84, 0.63, 0.28), 0.35, 0.5)
	var china: Material = Props.plain(Color(0.96, 0.94, 0.88), 0.2)
	var base: Node3D = parts[0]
	for i: int in 3:  # une pile de livres
		var book: MeshInstance3D = Props.box(base, Vector3(0.62 - 0.07 * i, 0.075, 0.46 - 0.05 * i), Vector3(0, 0.04 + 0.078 * i, 0), Props.plain([Color(0.55, 0.22, 0.24), Color(0.26, 0.4, 0.46), Color(0.72, 0.53, 0.28)][i]))
		book.rotation.y = 0.3 * sin(i * 2.0 + 0.4)
		var pages: MeshInstance3D = Props.box(base, Vector3(0.58 - 0.07 * i, 0.05, 0.47 - 0.05 * i), Vector3(0.012, 0.04 + 0.078 * i, 0.004), Props.plain(Color(0.94, 0.88, 0.74)))
		pages.rotation.y = book.rotation.y
	for i: int in 4:  # la colonne : des bobines de fil empilées
		var tall: float = (height - 0.25) / 4.0
		var y: float = 0.25 + tall * (i + 0.5)
		Props.tube(base, 0.05, 0.05, tall * 0.74, Vector3(0, y, 0), Props.plain([Color(0.78, 0.24, 0.28), Color(0.3, 0.5, 0.62), Color(0.9, 0.7, 0.34), Color(0.5, 0.38, 0.6)][i]), 16)
		for side: float in [-1.0, 1.0]:
			Props.tube(base, 0.068, 0.068, tall * 0.12, Vector3(0, y + side * tall * 0.43, 0), walnut, 16)
	Props.ball(base, 0.055, Vector3(0, height, 0), gold)
	Props.rod(base, Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.02, gold)
	var beam: Node3D = parts[1]
	Props.box(beam, Vector3(0.07, 0.03, half * 2.0 + 0.1), Vector3.ZERO, Props.plain(Color(0.88, 0.68, 0.38), 0.5))  # une règle
	for i: int in 13:
		Props.box(beam, Vector3(0.03 if i % 3 else 0.05, 0.004, 0.007), Vector3(0.012, 0.017, lerpf(-0.94, 0.94, i / 12.0) * half), Props.plain(Color(0.25, 0.15, 0.1))).set_meta(&"no_ink", true)
	for i: int in 2:
		_hanging(parts[2 + i], Props.plain(Color(0.92, 0.86, 0.74)), 0.008)
		Props.tube(parts[2 + i], PAN_RADIUS, 0.15, 0.055, Vector3(0, -PAN_DEPTH - 0.014, 0), china, 30)  # une soucoupe
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), china, 30)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.024, PAN_RADIUS + 0.012, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain((ENEMY_COLOR if i == 0 else PLAYER_COLOR).lightened(0.05), 0.25))
		for k: int in 6:  # des petites fleurs peintes
			var angle: float = TAU * k / 6.0
			Props.ball(parts[2 + i], 0.022, Vector3(cos(angle) * 0.18, -PAN_DEPTH + 0.018, sin(angle) * 0.18), Props.plain((ENEMY_COLOR if i == 0 else PLAYER_COLOR).lightened(0.25)), Vector3(1, 0.15, 1)).set_meta(&"no_ink", true)
	_dial(parts[4], Props.plain(Color(0.95, 0.9, 0.77), 0.6), walnut, Color(0.24, 0.16, 0.12))  # une horloge
	Props.ring(parts[4], DIAL_RADIUS + 0.015, DIAL_RADIUS + 0.075, _dial_center() + Vector3(0, 0, -0.02), walnut).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:  # deux clochettes de réveil
		Props.ball(parts[4], 0.1, _dial_center() + Vector3(side * 0.25, DIAL_RADIUS + 0.03, -0.02), gold, Vector3(1, 0.75, 0.8)).rotation.z = -side * 0.5
	Props.rod(parts[4], _dial_center() + Vector3(0, DIAL_RADIUS, 0), _dial_center() + Vector3(0, DIAL_RADIUS + 0.12, 0), 0.014, gold)
	_needle(parts[5], Props.plain(Color(0.18, 0.12, 0.12), 0.4), gold)


# --- Salle des souvenirs : des bobines, une pellicule, un pied de caméra ----------------

static func _cinema(parts: Array[Node3D], height: float, half: float) -> void:
	var tin: Material = Props.plain(Color(0.72, 0.74, 0.78), 0.3, 0.55)
	var brass: Material = Props.plain(Color(0.84, 0.63, 0.28), 0.35, 0.5)
	var film: Material = Props.plain(Color(0.13, 0.09, 0.1), 0.35)
	var cream: Material = Props.plain(Color(0.97, 0.9, 0.72))
	var base: Node3D = parts[0]
	for i: int in 3:  # une pile de boîtes de film
		Props.tube(base, 0.32 - 0.03 * i, 0.32 - 0.03 * i, 0.075, Vector3(0.012 * sin(i * 2.0), 0.04 + 0.08 * i, 0.012 * cos(i * 2.0)), tin, 28)
		Props.ring(base, 0.3 - 0.03 * i, 0.33 - 0.03 * i, Vector3(0.012 * sin(i * 2.0), 0.075 + 0.08 * i, 0.012 * cos(i * 2.0)), tin)
	Props.box(base, Vector3(0.24, 0.045, 0.02), Vector3(0, 0.04, 0.32), cream)
	for i: int in 3:  # le pied d'une vieille caméra
		var angle: float = TAU * i / 3.0 + 0.5
		Props.rod(base, Vector3(cos(angle) * 0.17, 0.24, sin(angle) * 0.17), Vector3(0, height * 0.62, 0), 0.022, Props.wood(Color(0.5, 0.31, 0.2), 0.08))
	Props.rod(base, Vector3(0, height * 0.55, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.028, brass)
	Props.ball(base, 0.06, Vector3(0, height * 0.62, 0), brass)
	Props.ball(base, 0.05, Vector3(0, height, 0), brass)
	var beam: Node3D = parts[1]
	Props.box(beam, Vector3(0.1, 0.024, half * 2.0 + 0.1), Vector3.ZERO, film)  # une pellicule
	for i: int in 9:
		var z: float = lerpf(-0.9, 0.9, i / 8.0) * half
		Props.box(beam, Vector3(0.05, 0.006, half * 0.16), Vector3(0, 0.012, z), Props.plain(Color(0.88, 0.7, 0.44))).set_meta(&"no_ink", true)
		for x: float in [-0.038, 0.038]:
			Props.box(beam, Vector3(0.012, 0.006, 0.022), Vector3(x, 0.012, z), cream).set_meta(&"no_ink", true)
	for i: int in 2:
		var color: Color = (ENEMY_COLOR if i == 0 else PLAYER_COLOR).lightened(0.05)
		_hanging(parts[2 + i], film, 0.008)
		Props.tube(parts[2 + i], PAN_RADIUS, PAN_RADIUS - 0.03, 0.05, Vector3(0, -PAN_DEPTH - 0.012, 0), tin, 30)  # un couvercle de bobine
		Props.ring(parts[2 + i], PAN_RADIUS - 0.022, PAN_RADIUS + 0.014, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain(color, 0.25))
		Props.tube(parts[2 + i], PAN_RADIUS - 0.03, PAN_RADIUS - 0.03, 0.006, Vector3(0, -PAN_DEPTH + 0.014, 0), Props.plain(color.darkened(0.25), 0.4), 30)
	_dial(parts[4], cream, brass, Color(0.2, 0.12, 0.1))
	for k: int in 12:  # des perforations tout autour
		var turn: float = TAU * k / 12.0
		Props.box(parts[4], Vector3(0.07, 0.045, 0.03), _dial_center() + Vector3(cos(turn), sin(turn), 0) * (DIAL_RADIUS + 0.045) + Vector3(0, 0, -0.02), film).rotation.z = turn
	Props.ring(parts[4], DIAL_RADIUS + 0.07, DIAL_RADIUS + 0.1, _dial_center() + Vector3(0, 0, -0.02), tin).rotation.x = PI / 2.0
	_needle(parts[5], Props.plain(Color(0.72, 0.14, 0.14), 0.4), brass)


# --- Vide blanc : de la porcelaine, sans un dessin ------------------------------------------

static func _porcelain(parts: Array[Node3D], height: float, half: float) -> void:
	var white: Material = Props.plain(Color(0.93, 0.94, 0.96), 0.2)
	var grey: Material = Props.plain(Color(0.7, 0.73, 0.79), 0.35)
	var base: Node3D = parts[0]
	Props.tube(base, 0.2, 0.32, 0.12, Vector3(0, 0.06, 0), white, 32)
	Props.tube(base, 0.035, 0.09, height - 0.1, Vector3(0, height / 2.0 + 0.05, 0), white, 20)
	Props.ball(base, 0.07, Vector3(0, height, 0), white)
	Props.rod(base, Vector3(0, height, 0), Vector3(0, height + DIAL_HEIGHT - 0.32, 0), 0.02, white)
	Props.rod(parts[1], Vector3(0, 0, -half), Vector3(0, 0, half), 0.022, white)
	for i: int in 2:
		var color: Color = (ENEMY_COLOR if i == 0 else PLAYER_COLOR).lerp(Color.WHITE, 0.25)
		_hanging(parts[2 + i], grey, 0.006)
		Props.tube(parts[2 + i], PAN_RADIUS, 0.15, 0.06, Vector3(0, -PAN_DEPTH - 0.012, 0), white, 32)
		Props.ring(parts[2 + i], PAN_RADIUS - 0.022, PAN_RADIUS + 0.01, Vector3(0, -PAN_DEPTH + 0.02, 0), Props.plain(color, 0.25))
	_dial(parts[4], white, grey, Color(0.3, 0.32, 0.4))
	_needle(parts[5], Props.plain(Color(0.25, 0.26, 0.33), 0.4), grey)


# --- Morceaux communs --------------------------------------------------------------------

## Trois chaînes (ou lianes) du crochet au bord du plateau.
static func _hanging(pan: Node3D, look: Material, thickness: float, leaf: Material = null) -> void:
	Props.ball(pan, 0.02, Vector3.ZERO, look)
	for i: int in 3:
		var angle: float = TAU * i / 3.0 + 0.5
		var end := Vector3(cos(angle) * PAN_RADIUS, -PAN_DEPTH + 0.02, sin(angle) * PAN_RADIUS)
		Props.rod(pan, Vector3.ZERO, end, thickness, look)
		if leaf != null:
			for k: int in 2:
				Props.ball(pan, 0.03, end * (0.4 + 0.3 * k), leaf, Vector3(1.2, 0.5, 0.8))


static func _dial_center() -> Vector3:
	return Vector3(0, 0.08, -0.03)


## Le cadran rond : une graduation par point d'écart, rouge aux deux bouts.
static func _dial(dial: Node3D, face: Material, border: Material, ink: Color) -> void:
	Props.tube(dial, DIAL_RADIUS, DIAL_RADIUS, 0.03, _dial_center(), face, 40).rotation.x = PI / 2.0
	Props.ring(dial, DIAL_RADIUS - 0.02, DIAL_RADIUS + 0.03, _dial_center(), border).rotation.x = PI / 2.0
	for k: int in range(-Balance.WIN_GAP, Balance.WIN_GAP + 1):
		var angle: float = deg_to_rad(float(k) / Balance.WIN_GAP * NEEDLE_MAX_ANGLE)
		var red: bool = absi(k) >= Balance.WIN_GAP - 1
		var tick: MeshInstance3D = Props.box(dial, Vector3(0.045 if red else 0.017, 0.075 if k == 0 or red else 0.05, 0.01), Vector3(-sin(angle) * TICK_RADIUS, cos(angle) * TICK_RADIUS, 0), Props.plain(Color(0.88, 0.14, 0.12) if red else ink))
		tick.rotation.z = angle
		tick.set_meta(&"no_ink", true)
	# De quel côté est qui : une perle de la couleur de chaque plateau.
	for side: float in [-1.0, 1.0]:
		Props.ball(dial, 0.035, Vector3(side * 0.24, -0.1, 0), Props.plain(PLAYER_COLOR if side < 0.0 else ENEMY_COLOR, 0.25), Vector3(1, 1, 0.4))


## Angle de l'aiguille à ±7 points.
const NEEDLE_MAX_ANGLE: float = 70.0


static func _needle(needle: Node3D, look: Material, hub: Material) -> void:
	Props.tube(needle, 0.004, 0.018, 0.3, Vector3(0, 0.15, 0), look, 8)
	Props.ball(needle, 0.036, Vector3.ZERO, hub, Vector3(1, 1, 0.6))
