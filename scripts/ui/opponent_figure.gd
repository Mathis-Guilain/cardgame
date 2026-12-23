class_name OpponentFigure
extends Node3D
## L'adversaire assis en face du joueur, à moitié dans la pénombre. Chaque `look` (EnemyPlan) donne un personnage. Il respire, cligne des yeux
## et ouvre la bouche quand il parle. Affichage seulement.
##
## Il est dessiné : contour à l'encre et trois tons en aplat (art/shaders/drawn.gdshader). Le
## même shader le fait bouger sans arrêt (voir IDLES). Chacun a sa façon d'entrer et de partir
## (voir WAYS) ; l'arrivée des boss est dans BossEntrance.

## Là où regarde la caméra quand il parle, au-dessus de ses mains.
const FACE := Vector3(0, 1.3, 0)
const LAMP_GLOW: float = 0.7
const DRAWN: Shader = preload("res://art/shaders/drawn.gdshader")
const INK: Shader = preload("res://art/shaders/drawn_ink.gdshader")
const GLASS: Shader = preload("res://art/shaders/drawn_glass.gdshader")
## La clarté moyenne des photos de matières, pour garder les mêmes couleurs sans elles.
const PHOTO_LIGHT: float = 0.477

const CREAM := Color(0.82, 0.76, 0.62)
const DARK := Color(0.07, 0.05, 0.06)
const STEEL := Color(0.68, 0.72, 0.75)

## De quoi est faite une partie sculptée (NONE : une forme ordinaire, jamais fondue).
enum Stuff { NONE, SKIN, CLOTH, HAIR, FELT, FUR, FEATHER, LEAF, SNOW, WOOD, METAL, SHELL, EARTH, LEATHER }
## Pour chaque matière : photo, répétitions par mètre, relief, rugosité, métal.
const STUFFS: Array = [[], [&"pores", 5.0, 0.23, 0.52, 0.0], [&"linen", 3.0, 0.45, 0.95, 0.0], [&"velvet", 7.0, 0.41, 0.5, 0.0],
	[&"velvet", 3.0, 0.54, 0.98, 0.0], [&"fleece", 2.6, 0.45, 0.85, 0.0], [&"velvet", 5.0, 0.45, 0.7, 0.0], [&"leather", 2.5, 0.36, 0.5, 0.0],
	[&"snow", 1.2, 0.54, 0.8, 0.0], [&"wood", 1.6, 0.45, 0.55, 0.0], [&"wear", 2.0, 0.32, 0.4, 0.75], [&"wear", 2.5, 0.23, 0.32, 0.0],
	[&"soil", 2.2, 0.72, 0.98, 0.0], [&"leather", 3.0, 0.45, 0.55, 0.0]]

## Personnages humains : taille, couleurs, regard (`lid` : paupière, de 0 à 1), humeur,
## âge du visage (0 à 1) et largeur de la tête.
const PEOPLE: Dictionary = {
	&"child": { "size": 0.82, "skin": Color(0.85, 0.63, 0.5), "shirt": Color(0.62, 0.48, 0.22), "stripe": Color(0.48, 0.18, 0.15), "hair": Color(0.36, 0.19, 0.1), "iris": Color(0.3, 0.5, 0.35), "eye": 0.065, "lid": 0.0, "mood": 1.0, "age": 0.08, "wide": 1.09 },
	&"mother": { "size": 1.0, "skin": Color(0.8, 0.59, 0.47), "shirt": Color(0.42, 0.16, 0.24), "stripe": null, "hair": Color(0.15, 0.085, 0.07), "iris": Color(0.42, 0.28, 0.16), "eye": 0.051, "lid": 0.45, "mood": 0.1, "age": 0.42, "wide": 0.93 },
	&"collector": { "size": 1.0, "skin": Color(0.8, 0.64, 0.53), "shirt": Color(0.4, 0.37, 0.29), "stripe": null, "hair": Color(0.4, 0.3, 0.2), "iris": Color(0.3, 0.45, 0.6), "eye": 0.054, "lid": 0.15, "mood": 0.9, "age": 0.62, "wide": 0.93 },
	&"old_man": { "size": 1.12, "skin": Color(0.7, 0.6, 0.52), "shirt": Color(0.11, 0.095, 0.12), "stripe": null, "hair": Color(0.66, 0.64, 0.6), "iris": Color(0.85, 0.66, 0.2), "eye": 0.05, "lid": 0.5, "mood": -0.9, "age": 1.0, "wide": 0.92 },
	&"neighbor": { "size": 1.02, "skin": Color(0.83, 0.61, 0.49), "shirt": Color(0.26, 0.33, 0.42), "stripe": Color(0.2, 0.25, 0.33), "hair": Color(0.24, 0.17, 0.12), "iris": Color(0.3, 0.4, 0.5), "eye": 0.05, "lid": 0.5, "mood": -0.1, "age": 0.55, "wide": 1.06 },
	&"mechanic": { "size": 1.05, "skin": Color(0.72, 0.52, 0.39), "shirt": Color(0.56, 0.52, 0.44), "stripe": null, "hair": Color(0.09, 0.07, 0.065), "iris": Color(0.35, 0.24, 0.16), "eye": 0.05, "lid": 0.4, "mood": -0.4, "age": 0.5, "wide": 1.05 },
	&"furious_mechanic": { "size": 1.12, "skin": Color(0.74, 0.32, 0.24), "shirt": Color(0.56, 0.52, 0.44), "stripe": null, "hair": Color(0.09, 0.07, 0.065), "iris": Color(0.75, 0.14, 0.06), "eye": 0.056, "lid": 0.0, "mood": -1.0, "age": 0.7, "wide": 1.06 },
	&"tin_soldier": { "size": 1.0, "skin": Color(0.77, 0.61, 0.49), "shirt": Color(0.43, 0.12, 0.1), "stripe": null, "hair": Color(0.12, 0.085, 0.07), "iris": Color(0.25, 0.4, 0.55), "eye": 0.054, "lid": 0.0, "mood": -0.4, "age": 0.3, "wide": 0.97 },
	&"gnome": { "size": 0.8, "skin": Color(0.8, 0.63, 0.51), "shirt": Color(0.17, 0.26, 0.36), "stripe": null, "hair": Color(0.5, 0.33, 0.14), "iris": Color(0.35, 0.5, 0.3), "eye": 0.057, "lid": 0.0, "mood": 1.5, "age": 0.36, "wide": 1.04 },
	&"lost_child": { "size": 0.74, "skin": Color(0.88, 0.73, 0.63), "shirt": Color(0.9, 0.9, 0.9), "stripe": Color(0.66, 0.7, 0.76), "hair": Color(0.3, 0.19, 0.13), "iris": Color(0.3, 0.45, 0.6), "eye": 0.067, "lid": 0.0, "mood": 0.7, "age": 0.04, "wide": 1.09 },
}

## Pour l'outil de sculpture : appelée avec (nom, figure, racine) au lieu de poser la sculpture.
static var recorder: Callable = Callable()

var instant: bool = false
var look: StringName = &""

var _body: Node3D
var _tween: Tween
## Paupières (cachées sauf pendant un clin d'œil) et mâchoire (s'ouvre quand il parle).
var _lids: Array[MeshInstance3D] = []
var _jaw: Node3D
## Les visages sculptés dont la bouche s'ouvre.
var _faces: Array[MeshInstance3D] = []
## La matière des formes qu'on est en train de poser, et les creux et teintes à y faire.
var _stuff: Stuff = Stuff.NONE
var _hollows: Array = []
## Hauteur de la bouche (0 : pas de visage humain).
var _jaw_line: float = 0.0
## Les phares de la voiture : elle fait des appels de phares quand elle « parle ».
var _headlamps: Array[ShaderMaterial] = []
## Lumière en plus dans les phares (arrivée de la voiture).
var lamp_boost: float = 0.0
## Le disque de la platine géante (zone 6), qui tourne sans arrêt.
var _record: Node3D
var record_speed: float = 1.6
## Toutes les matières dessinées du personnage.
var _drawn: Array[ShaderMaterial] = []
## Les jambes de ceux qui entrent en marchant : elles se balancent à chaque pas.
var _legs: Array[Node3D] = []
var _stride: float = 0.0
## Vrai pendant que la projection brûle.
var _burning: bool = false
## Où est la main qui tient l'objet : x vers l'extérieur, y le long de l'objet, z vers le joueur.
var _grip: Transform3D
var _time: float = 0.0
var _talk_left: float = 0.0
## Les yeux fermés : il vient de perdre.
var _eyes_shut: bool = false


## Le mouvement de chacun : [hauteur du cou, tour de tête, balancement, respiration]. Les gens
## ont le cou à 1,13 fois leur taille.
const IDLES: Dictionary = {
	&"cat": [1.0, 0.24, 0.04, 0.014], &"hedgehog": [0.9, 0.16, 0.03, 0.02], &"bird": [1.05, 0.34, 0.035, 0.016], &"mole": [1.05, 0.2, 0.04, 0.016],
	&"giant_plant": [0.95, 0.2, 0.12, 0.012], &"frozen_chicken": [1.15, 0.2, 0.05, 0.01], &"lobster": [0.9, 0.12, 0.06, 0.012], &"egg": [1.0, 0.0, 0.07, 0.006],
	&"snowman": [1.35, 0.16, 0.03, 0.014], &"spinning_top": [1.0, 0.0, 0.05, 0.0], &"framed_portrait": [1.0, 0.03, 0.025, 0.004], &"mirror": [1.3, 0.0, 0.05, 0.006],
	&"rocking_horse": [1.05, 0.15, 0.05, 0.008], &"picture_book": [1.0, 0.03, 0.05, 0.016], &"magic_lantern": [1.0, 0.1, 0.03, 0.006], &"turntable": [1.45, 0.1, 0.0, 0.006],
	&"forgotten": [1.35, 0.2, 0.07, 0.02], &"thrown_away": [1.0, 0.05, 0.04, 0.03], &"car": [2.6, 0.0, 0.0, 0.0],
}

## Comment chacun entre et repart. `from` : d'où il vient, `to` : où il s'en va ; `time` : en
## combien de secondes ; `hops`, `high`, `lean` : ses pas, leur hauteur et combien il se penche à
## chacun ; `spin` : les tours qu'il fait sur lui-même ; `face` : il regarde où il va.
const WALK_LEFT: Dictionary = { "from": Vector3(-8.4, 0, -0.9), "to": Vector3(8.4, 0, -0.9), "time": 1.9, "hops": 9.0, "high": 0.05, "lean": 0.035, "face": 1.15 }
const WALK_RIGHT: Dictionary = { "from": Vector3(8.4, 0, -0.9), "to": Vector3(-8.4, 0, -0.9), "time": 1.9, "hops": 9.0, "high": 0.05, "lean": 0.035, "face": 1.15 }
const RISE: Dictionary = { "from": Vector3(0, -2.7, 0), "to": Vector3(0, -2.7, 0), "time": 0.9, "hops": 3.0, "high": 0.12, "lean": 0.08 }
const DROP: Dictionary = { "from": Vector3(0, 5.6, 0), "to": Vector3(0, 5.6, 0), "time": 0.8, "swing": 0.16 }
const WAYS: Dictionary = {
	&"child": { "from": Vector3(-8.4, 0, -0.9), "to": Vector3(8.4, 0, -0.9), "time": 1.7, "hops": 6.0, "high": 0.24, "lean": 0.07, "face": 1.15 },
	&"mother": WALK_RIGHT, &"collector": WALK_LEFT, &"neighbor": WALK_LEFT, &"neighbor_and_cat": WALK_LEFT, &"mechanic": WALK_RIGHT,
	&"furious_mechanic": { "from": Vector3(8.4, 0, -0.9), "to": Vector3(-8.4, 0, -0.9), "time": 1.6, "hops": 6.0, "high": 0.13, "lean": 0.09, "face": 1.15 },
	&"old_man": { "from": Vector3(-8.4, 0, -1.3), "to": Vector3(-8.4, 0, -1.3), "time": 2.6, "hops": 6.0, "high": 0.03, "lean": 0.05, "face": 1.15 },
	&"tin_soldier": { "from": Vector3(-8.4, 0, -0.9), "to": Vector3(8.4, 0, -0.9), "time": 2.0, "hops": 8.0, "high": 0.09, "lean": 0.0, "face": 1.4 },
	&"toy_box": { "from": Vector3(-8.4, 0, -0.9), "to": Vector3(8.4, 0, -0.9), "time": 2.0, "hops": 8.0, "high": 0.09, "lean": 0.0, "face": 1.4 },
	&"gnome": { "from": Vector3(8.4, 0, -0.9), "to": Vector3(8.4, 0, -0.9), "time": 1.8, "hops": 11.0, "high": 0.12, "lean": 0.1, "face": 1.15 },
	&"lost_child": { "from": Vector3(0, 0, -1.2), "to": Vector3(-2.6, 0, -11.0), "time": 2.6, "hops": 9.0, "high": 0.07, "lean": 0.04, "face": 2.9, "face_in": 0.0 },
	&"cat": { "from": Vector3(-1.6, -2.7, 0), "to": Vector3(1.6, -2.7, 0), "time": 0.75, "hops": 1.0, "high": 1.3, "lean": 0.25 },
	&"hedgehog": RISE, &"hedgehog_and_bird": RISE,
	&"bird": { "from": Vector3(5.5, 4.2, -1.5), "to": Vector3(-5.5, 4.2, -1.5), "time": 1.3, "hops": 6.0, "high": 0.3, "lean": 0.12, "face": 0.8 },
	&"mole": { "from": Vector3(0, -2.7, 0), "to": Vector3(0, -2.7, 0), "time": 1.1, "hops": 7.0, "high": 0.07, "lean": 0.12 },
	&"giant_plant": { "from": Vector3(0, -3.4, 0), "to": Vector3(0, -3.4, 0), "time": 1.3, "swing": 0.1 },
	&"frozen_chicken": { "from": Vector3(1.2, -2.7, 0), "to": Vector3(-1.2, -2.7, 0), "time": 1.2, "hops": 5.0, "high": 0.1, "lean": 0.2 },
	&"chicken_and_egg": { "from": Vector3(1.2, -2.7, 0), "to": Vector3(-1.2, -2.7, 0), "time": 1.2, "hops": 5.0, "high": 0.1, "lean": 0.2 },
	&"lobster": { "from": Vector3(3.2, -2.6, 0), "to": Vector3(-3.2, -2.6, 0), "time": 1.1, "hops": 8.0, "high": 0.06, "lean": 0.06 },
	&"egg": { "from": Vector3(-2.4, -2.7, 0), "to": Vector3(2.4, -2.7, 0), "time": 1.1, "roll": 1.0 },
	&"snowman": { "from": Vector3(0, -3.4, 0), "to": Vector3(0, -3.4, 0), "time": 1.6, "swing": 0.05 },
	&"spinning_top": { "from": Vector3(2.2, -2.7, 0), "to": Vector3(-2.2, -2.7, 0), "time": 1.4, "spin": 5.0, "swing": 0.12 },
	&"framed_portrait": DROP, &"picture_book": DROP, &"mirror": DROP,
	&"magic_lantern": { "from": Vector3(-1.4, 5.4, 0), "to": Vector3(1.4, 5.4, 0), "time": 1.3, "hops": 2.0, "high": 0.2, "lean": 0.1 },
	&"rocking_horse": { "from": Vector3(0, -2.7, -1.2), "to": Vector3(0, -2.7, -1.2), "time": 1.2, "hops": 3.0, "high": 0.2, "rock": 0.3 },
	&"horse_and_book": { "from": Vector3(0, -2.7, -1.2), "to": Vector3(0, -2.7, -1.2), "time": 1.2, "hops": 3.0, "high": 0.2, "rock": 0.3 },
	&"turntable": { "from": Vector3(0, -3.4, 0), "to": Vector3(0, -3.4, 0), "time": 1.4, "spin": 0.5 },
	&"forgotten": { "from": Vector3(0, -3.0, 0), "to": Vector3(0, -3.0, 0), "time": 1.5, "spin": 1.0 },
	&"thrown_away": { "from": Vector3(0, 5.6, 0), "to": Vector3(0, -2.9, 0), "time": 0.6 },
	&"car": { "from": Vector3(0, 0, -2.4), "to": Vector3(0, 0, -7.0), "time": 0.9 },
}


## Fait apparaître le personnage (`look` vide ou inconnu : personne). `waiting` : il reste caché,
## c'est BossEntrance qui le fera entrer.
## Ce que chacun tient : [main (-1 à gauche, 1 à droite), place, direction de l'objet, demi-épaisseurs
## (vers le côté, vers le joueur), jusqu'où les doigts font le tour (en radians)].
const HOLDS: Dictionary = {
	&"child": [1.0, Vector3(0.6, 0.25, 0.84), Vector3(0.16, 1.0, -0.1), Vector2(0.012, 0.012), 3.7],
	&"mother": [-1.0, Vector3(-0.56, 0.27, 0.84), Vector3(0.1, 1.0, -0.28), Vector2(0.072, 0.013), 2.75],
	&"collector": [1.0, Vector3(0.6, 0.23, 0.84), Vector3(0.2, 1.0, -0.05), Vector2(0.02, 0.02), 3.6],
	&"old_man": [-1.0, Vector3(-0.58, 0.24, 0.86), Vector3(0.0, 1.0, -0.25), Vector2(0.07, 0.03), 2.7],
	&"neighbor": [1.0, Vector3(0.56, 0.2, 0.86), Vector3(0.0, 1.0, 0.0), Vector2(0.078, 0.078), 2.5],
	&"furious_mechanic": [-1.0, Vector3(-0.62, 0.27, 0.84), Vector3(-0.3, 1.0, 0.05), Vector2(0.03, 0.022), 3.5],
	&"tin_soldier": [1.0, Vector3(0.72, 0.34, 0.7), Vector3(0.05, 1.0, -0.2), Vector2(0.045, 0.045), 3.2],
	&"gnome": [1.0, Vector3(0.56, 0.22, 0.84), Vector3(0.12, 1.0, 0.05), Vector2(0.034, 0.02), 3.3],
}


func arrive(new_look: StringName, waiting: bool = false) -> void:
	_stop()
	if _body != null:
		_body.queue_free()
	_lids.clear()
	_jaw = null
	_faces.clear()
	_hollows.clear()
	_stuff = Stuff.NONE
	_jaw_line = 0.0
	_headlamps.clear()
	lamp_boost = 0.0
	_record = null
	record_speed = 1.6
	_drawn.clear()
	_legs.clear()
	_stride = 0.0
	_burning = false
	look = new_look
	_body = Node3D.new()
	add_child(_body)
	if PEOPLE.has(look):
		_build_person(look)
		_finish(look, _body)
	elif look == &"neighbor_and_cat":
		_build_person(&"neighbor")
		_finish(&"neighbor", _body)
		var cat := Node3D.new()
		cat.scale = Vector3.ONE * 0.5  # perché sur son épaule
		cat.position = Vector3(0.55, 1.13, -0.02)
		cat.rotation = Vector3(0, -0.25, -0.06)
		_body.add_child(cat)
		_build_cat(cat)
		_finish(&"cat", cat)
	elif look == &"cat":
		_build_cat(_body)
		_finish(&"cat", _body)
	elif look == &"car":
		_build_car()
		for part: Node3D in _body.get_children():
			part.position.y -= 0.4
		_draw(&"car", _body)
	elif look == &"hedgehog":
		_build_hedgehog(_body)
		_finish(&"hedgehog", _body)
	elif look == &"bird":
		_build_bird(_body)
		_finish(&"bird", _body)
	elif look == &"hedgehog_and_bird":
		_build_hedgehog(_body)
		_finish(&"hedgehog", _body)
		var bird := Node3D.new()
		bird.scale = Vector3.ONE * 0.52  # posé sur la table, contre lui
		bird.position = Vector3(0.92, 0.02, 0.42)
		bird.rotation = Vector3(0, -0.3, 0.05)
		_body.add_child(bird)
		_build_bird(bird)
		_finish(&"bird", bird)
	elif look == &"mole":
		_build_mole()
		_finish(&"mole", _body)
	elif look == &"giant_plant":
		_build_plant()
		_finish(&"giant_plant", _body)
	elif look == &"frozen_chicken":
		_build_chicken(_body)
		_finish(&"frozen_chicken", _body)
	elif look == &"lobster":
		_build_lobster()
		_finish(&"lobster", _body)
	elif look == &"egg":
		_build_egg(_body)
		_finish(&"egg", _body)
	elif look == &"chicken_and_egg":
		_build_chicken(_body)
		_finish(&"frozen_chicken", _body)
		var egg := Node3D.new()
		egg.scale = Vector3.ONE * 0.36  # il le couve
		egg.position = Vector3(0, 0.04, 0.86)
		_body.add_child(egg)
		var jaw: Node3D = _jaw
		_build_egg(egg)
		_finish(&"egg", egg)
		_jaw = jaw
	elif look == &"snowman":
		_build_snowman()
		_finish(&"snowman", _body)
	elif look == &"spinning_top":
		_build_top(_body)
		_finish(&"spinning_top", _body)
	elif look == &"framed_portrait":
		_build_portrait()
		_finish(&"framed_portrait", _body)
	elif look == &"toy_box":
		_build_person(&"tin_soldier")
		_finish(&"tin_soldier", _body)
		var top := Node3D.new()
		top.scale = Vector3.ONE * 0.62  # sous sa main libre
		top.position = Vector3(-1.08, 0.02, 0.5)
		_body.add_child(top)
		var chin: Node3D = _jaw
		_build_top(top)
		_finish(&"spinning_top", top)
		_jaw = chin
	elif look == &"mirror":
		_build_mirror()
		_finish(&"mirror", _body)
	elif look == &"rocking_horse":
		_build_horse(_body)
		_finish(&"rocking_horse", _body)
	elif look == &"picture_book":
		_build_book(_body)
		_finish(&"picture_book", _body)
	elif look == &"magic_lantern":
		_build_lantern()
		_finish(&"magic_lantern", _body)
	elif look == &"horse_and_book":
		var horse := Node3D.new()
		horse.scale = Vector3.ONE * 0.9
		horse.position = Vector3(-0.5, 0.0, -0.1)
		horse.rotation.y = 0.16
		_body.add_child(horse)
		_build_horse(horse)
		_finish(&"rocking_horse", horse)
		var book := Node3D.new()
		book.scale = Vector3.ONE * 0.62
		book.position = Vector3(0.82, 0.0, 0.22)
		book.rotation.y = -0.2
		_body.add_child(book)
		var muzzle: Node3D = _jaw
		_build_book(book)
		_finish(&"picture_book", book)
		_jaw = muzzle
	elif look == &"turntable":
		_build_turntable()
		_finish(&"turntable", _body)
	elif look == &"forgotten":
		_build_forgotten()
		_finish(&"forgotten", _body)
	elif look == &"thrown_away":
		_build_thrown_away()
		_finish(&"thrown_away", _body)
	elif look == &"projection":
		_build_person(&"old_man")
		_finish(&"old_man", _body)
		_project()
	visible = _body.get_child_count() > 0
	if instant or not visible or waiting:
		_body.visible = not waiting
		return
	if look == &"projection":  # il est déjà là, dans l'image : elle se déplie
		_body.scale = Vector3(0.02, 1.0, 0.02)
		_tween = create_tween()
		_tween.tween_property(_body, "scale", Vector3.ONE, Tempo.of(0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var way: Dictionary = WAYS.get(look, RISE)
	_move_along(way, 1.0)
	_tween = create_tween()
	_tween.tween_method(func(away: float) -> void: _move_along(way, away), 1.0, 0.0, float(way["time"])).set_trans(Tween.TRANS_BOUNCE if way["from"].y > 3.0 and not way.has("hops") else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Le corps, pour BossEntrance qui l'anime lui-même.
func body() -> Node3D:
	return _body


func set_stride(amount: float) -> void:
	_stride = amount


## Combien de secondes dure son entrée (0 s'il est déjà là).
func entrance_time() -> float:
	return 0.0 if instant or not visible or look == &"projection" else float(WAYS.get(look, RISE)["time"])


## Il quitte la table, à sa façon.
func leave() -> void:
	_stop()
	if instant or not visible:
		visible = false
		return
	var way: Dictionary = WAYS.get(look, RISE)
	var start: Transform3D = _body.transform
	_tween = create_tween()
	if not start.is_equal_approx(Transform3D.IDENTITY):  # il se redresse d'abord
		_tween.tween_property(_body, "transform", Transform3D.IDENTITY, 0.35).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(away: float) -> void: _move_along(way, away, true), 0.0, 1.0, float(way["time"]) * 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


## Où il en est de son entrée ou de sa sortie : 0 = assis en face, 1 = parti.
func _move_along(way: Dictionary, away: float, leaving: bool = false) -> void:
	var goal: Vector3 = way["to" if leaving else "from"]
	var moving: float = clampf(away * 8.0, 0.0, 1.0)  # tout se calme en arrivant
	var step: float = PI * float(way.get("hops", 0.0)) * away
	_body.position = Vector3.ZERO.lerp(goal, away) + Vector3(0, float(way.get("high", 0.0)) * absf(sin(step)) * moving, 0)
	_body.rotation.z = float(way.get("lean", 0.0)) * sin(step) * moving + float(way.get("swing", 0.0)) * sin(away * 14.0) * moving
	_body.rotation.z += TAU * float(way.get("roll", 0.0)) * away * signf(goal.x if goal.x != 0.0 else 1.0) * (-1.0 if leaving else 1.0)
	_body.rotation.x = float(way.get("rock", 0.0)) * sin(step) * moving
	var facing: float = float(way.get("face" if leaving else "face_in", way.get("face", 0.0))) * signf(goal.x if goal.x != 0.0 else -1.0) * (1.0 if leaving else -1.0)
	_body.rotation.y = facing * smoothstep(0.0, 0.16, away) + TAU * float(way.get("spin", 0.0)) * away
	_stride = sin(step) * moving


## Il a perdu : au bout de `delay` secondes, il ferme les yeux et baisse la tête. Il se
## redresse pour parler (voir `talk`).
func bow(delay: float) -> void:
	if instant or not visible:
		return
	_stop()
	_body.transform = Transform3D.IDENTITY
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.tween_callback(func() -> void: _eyes_shut = true)
	_tween.tween_property(_body, "rotation:x", 0.13, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_body, "position:y", -0.16, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## La projection brûle : elle s'étire en un trait de lumière, et il n'y a plus personne.
func burn(duration: float) -> void:
	_stop()
	if instant or not visible:
		visible = false
		return
	_burning = true
	_tween = create_tween().set_parallel(true)
	for paint: ShaderMaterial in _drawn:
		_tween.tween_property(paint, "shader_parameter/emission", Vector3(1.0, 0.7, 0.27), duration * 0.5)
		_tween.tween_property(paint, "shader_parameter/glow", 4.0, duration * 0.5)
	_tween.tween_property(_body, "scale", Vector3(0.01, 1.5, 0.01), duration * 0.4).set_delay(duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void: visible = false)


## Petits hochements pendant qu'il parle.
func talk(duration: float) -> void:
	if instant or not visible:
		return
	_stop()
	_talk_left = duration
	_tween = create_tween()
	if _body.transform.is_equal_approx(Transform3D.IDENTITY):
		_body.transform = Transform3D.IDENTITY
	else:  # il se redresse, ou finit d'arriver
		_tween.tween_property(_body, "transform", Transform3D.IDENTITY, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i: int in maxi(int(duration / 0.36), 1):
		_tween.tween_property(_body, "position:y", 0.03, 0.18).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func _stop() -> void:
	_talk_left = 0.0
	_eyes_shut = false
	_stride = 0.0
	if _tween != null:
		_tween.kill()
		_tween = null


## Il est vivant : il respire, cligne des yeux, et sa mâchoire suit sa voix.
func _process(delta: float) -> void:
	if _body == null or not visible:
		return
	_time += delta
	_talk_left = maxf(_talk_left - delta, 0.0)
	if _record != null:
		_record.rotation.y -= delta * (5.0 if _talk_left > 0.0 else record_speed)
	if _burning:
		return
	if look == &"projection":  # une image qui saute
		_body.position.x = 0.025 * sin(_time * 40.0) if fmod(_time, 2.3) < 0.16 else 0.0
	for i: int in _legs.size():
		_legs[i].rotation.x = 0.55 * _stride * (1.0 if i == 0 else -1.0)
	if look == &"car":  # le moteur tourne
		_body.scale.y = 1.0 + 0.0035 * sin(_time * 47.0)
	elif look == &"spinning_top" and (_tween == null or not _tween.is_running()):  # elle ne sait pas rester droite
		_body.rotation.z = 0.07 * sin(_time * 2.7)
	var blink: bool = _eyes_shut or fmod(_time, 3.7) < 0.13 or fmod(_time, 8.9) < 0.11
	for lid: MeshInstance3D in _lids:
		lid.visible = blink
	for lamp: ShaderMaterial in _headlamps:
		lamp.set_shader_parameter("glow", LAMP_GLOW + lamp_boost + (2.4 * maxf(sin(_time * 11.0), 0.0) if _talk_left > 0.0 else 0.0))
	if _jaw != null:
		_jaw.position.y = -0.075 * absf(sin(_time * 13.0)) if _talk_left > 0.0 else 0.0
	for face: MeshInstance3D in _faces:
		face.set_blend_shape_value(0, absf(sin(_time * 11.0)) * (0.7 + 0.3 * sin(_time * 4.3)) if _talk_left > 0.0 else 0.0)


# --- Les gens --------------------------------------------------------------------

func _build_person(who: StringName) -> void:
	var spec: Dictionary = PEOPLE[who]
	var size: float = spec["size"]
	var skin: Color = spec["skin"]
	var shirt: Color = spec["shirt"]
	var hair: Color = spec["hair"]
	var age: float = spec["age"]
	var head := Vector3(0, 1.54 * size, 0.06)
	_stuff = Stuff.CLOTH
	_torso(size, shirt, spec["stripe"])
	_stuff = Stuff.SKIN
	_limb(_body, Vector3(0, 0.98 * size, -0.04), head + Vector3(0, -0.12, -0.05), 0.115 if age < 0.2 else 0.135, skin)
	if age > 0.3:  # les tendons du cou
		for side: float in [-1.0, 1.0]:
			_limb(_body, Vector3(side * 0.05, 1.08 * size, 0.06), head + Vector3(side * 0.13, -0.22, -0.03), 0.03, skin)
	for side: float in [-1.0, 1.0]:
		var hold: Array = HOLDS.get(who, [])
		_arm(side, size, skin, shirt, who == &"child" or who == &"mechanic" or who == &"furious_mechanic", age, hold if not hold.is_empty() and hold[0] == side else [])
	if not recorder.is_valid():
		_build_legs(size, Color(0.16, 0.17, 0.22) if who in [&"mechanic", &"tin_soldier", &"neighbor"] else shirt.darkened(0.45))
	_head(head, skin, age, spec["wide"], spec["eye"], spec["iris"], spec["lid"], spec["mood"], who == &"furious_mechanic")
	match who:
		&"child": _dress_child(head, spec)
		&"lost_child": _dress_lost_child(head, hair)
		&"mother": _dress_mother(head, size, hair, shirt)
		&"collector": _dress_collector(head, size, hair)
		&"old_man": _dress_old_man(head, size, hair)
		&"neighbor": _dress_neighbor(head, size, hair)
		&"mechanic", &"furious_mechanic": _dress_mechanic(head, size, hair, who == &"furious_mechanic")
		&"tin_soldier": _dress_soldier(head, size, hair)
		&"gnome": _dress_gnome(head, size, hair)


## Un visage sculpté. `age` : 0 = enfant (joues rondes), 1 = vieillard (os, creux et rides).
func _head(h: Vector3, skin: Color, age: float, wide: float, eye: float, iris: Color, droop: float, mood: float, shouting: bool) -> void:
	# Un peu dessin animé : de grands yeux, des traits lisses, juste les rides qu'il faut.
	age *= 0.55
	eye *= 1.27
	droop *= 0.75
	var young: float = clampf(1.0 - age * 2.5, 0.0, 1.0)
	var old: float = clampf(age * 1.6 - 0.6, 0.0, 1.0)
	var lips: Color = skin.lerp(Color(0.5, 0.2, 0.18), 0.42 - 0.15 * old)
	_ball(_body, h + Vector3(0, 0.11, -0.05), Vector3(0.265 * wide, 0.265, 0.305), skin)
	_ball(_body, h + Vector3(0, 0.1, 0.09), Vector3(0.215 * wide, 0.17, 0.185), skin)
	_ball(_body, h + Vector3(0, -0.07, 0.05), Vector3(0.222 * wide, 0.25, 0.222), skin)
	_ball(_body, h + Vector3(0, -0.23 + 0.035 * young, 0.055), Vector3((0.165 + 0.045 * young) * wide, 0.12, 0.175), skin)
	_ball(_body, h + Vector3(0, -0.325 + 0.06 * young, 0.16), Vector3(0.072, 0.05, 0.062), skin)
	# Le nez : l'arête, le bout, les ailes.
	_taper(_body, h + Vector3(0, 0.075, 0.235), h + Vector3(0, -0.085, 0.296 + 0.03 * age), 0.02 + 0.006 * age, 0.024 + 0.01 * age, skin)
	_ball(_body, h + Vector3(0, -0.1, 0.302 + 0.035 * age), Vector3(0.034 + 0.02 * age, 0.037 + 0.008 * age, 0.05), skin.lerp(Color(0.75, 0.28, 0.22), 0.16 + 0.12 * age))
	for side: float in [-1.0, 1.0]:
		_ball(_body, h + Vector3(side * (0.145 - 0.02 * young) * wide, -0.1, 0.16), Vector3(0.08 + 0.015 * young, 0.075 + 0.02 * young, 0.085), skin)
		_ball(_body, h + Vector3(side * 0.15 * wide, -0.045, 0.145), Vector3(0.062, 0.046, 0.07), skin)
		_ball(_body, h + Vector3(side * 0.088, 0.1, 0.205), Vector3(0.088, 0.034 + 0.014 * age, 0.05), skin)
		_ball(_body, h + Vector3(side * (0.032 + 0.01 * age), -0.112, 0.28), Vector3(0.022 + 0.008 * age, 0.022 + 0.005 * age, 0.036), skin)
		_dent(h + Vector3(side * 0.021, -0.143, 0.312), Vector3(0.012, 0.014, 0.017))
		_tint(h + Vector3(side * 0.021, -0.143, 0.312), Vector3(0.012, 0.012, 0.02), skin.darkened(0.8))
		_ball(_body, h + Vector3(side * 0.262 * wide, -0.01, -0.03), Vector3(0.028, 0.072, 0.046), skin)
		_dent(h + Vector3(side * 0.287 * wide, 0.002, -0.014), Vector3(0.014, 0.043, 0.024))
		_tint(h + Vector3(side * 0.15 * wide, -0.09, 0.22), Vector3(0.05, 0.04, 0.05), skin.lerp(Color(0.72, 0.26, 0.2), 0.28))
		_dent(h + Vector3(side * 0.106, 0.022, 0.315), Vector3(0.076, 0.052, 0.07))
		_tint(h + Vector3(side * 0.1, 0.01, 0.23), Vector3(0.075, 0.05, 0.06), skin.lerp(Color(0.22, 0.1, 0.12), 0.22 + 0.2 * age))
		_eye(_body, h + Vector3(side * 0.106, 0.022, 0.19), side, eye, iris, skin, droop)
		if age > 0.35:  # les sillons du nez à la bouche
			_groove(h + Vector3(side * 0.058, -0.115, 0.3), h + Vector3(side * 0.108, -0.225, 0.215), 0.004 + 0.007 * old)
		if old > 0.0:
			_ball(_body, h + Vector3(side * 0.1, -0.05, 0.226), Vector3(0.05, 0.012, 0.018), skin)  # les poches
			_groove(h + Vector3(side * 0.055, -0.066, 0.262), h + Vector3(side * 0.15, -0.055, 0.215), 0.005)
			_dent(h + Vector3(side * 0.2 * wide, -0.165, 0.16), Vector3(0.045, 0.075, 0.06))  # joues creuses
			_dent(h + Vector3(side * 0.285 * wide, 0.1, 0.09), Vector3(0.05, 0.075, 0.08))
			for i: int in 3:  # la patte d'oie
				_groove(h + Vector3(side * 0.165, 0.022, 0.2), h + Vector3(side * 0.215, 0.055 - 0.035 * i, 0.15), 0.003)
	if age > 0.32:
		for i: int in 2:  # le front
			for part: int in 4:
				var a: float = -0.12 + 0.06 * part
				_groove(h + Vector3(a, 0.135 + 0.035 * i - a * a * 0.8, 0.272 - 0.02 * i - a * a * 0.9), h + Vector3(a + 0.06, 0.135 + 0.035 * i - (a + 0.06) * (a + 0.06) * 0.8, 0.272 - 0.02 * i - (a + 0.06) * (a + 0.06) * 0.9), 0.0025 + 0.003 * old)
		for side: float in [-1.0, 1.0]:  # entre les sourcils
			_groove(h + Vector3(side * 0.016, 0.075, 0.272), h + Vector3(side * 0.02, 0.12, 0.272), 0.004)
	# La bouche.
	_jaw_line = h.y - 0.207
	if shouting:
		_dent(h + Vector3(0, -0.212, 0.27), Vector3(0.085, 0.05, 0.09))
		_tint(h + Vector3(0, -0.212, 0.24), Vector3(0.082, 0.05, 0.08), Color(0.09, 0.015, 0.015))
		for i: int in 6:
			_flat(_box(_body, h + Vector3((i - 2.5) * 0.023, -0.18, 0.243 - 0.004 * absf(i - 2.5)), Vector3(0.021, 0.024, 0.012), Color(0.8, 0.72, 0.52)))
		return
	for i: int in 5:
		var t: float = (i - 2) / 2.0
		var bend: float = 0.022 * mood * t * t
		var back: float = -0.035 * t * t
		_ball(_body, h + Vector3(t * 0.058, -0.191 + bend, 0.252 + back), Vector3(0.032, 0.014 * (1.15 - 0.45 * absf(t)), 0.028), lips)
		_ball(_body, h + Vector3(t * 0.05, -0.225 + bend, 0.25 + back), Vector3(0.03, 0.018 * (1.15 - 0.45 * absf(t)), 0.03), lips)
		_dent(h + Vector3(t * 0.066, -0.2075 + bend * 1.15, 0.285 + back), Vector3(0.024, 0.0045, 0.04))
		_tint(h + Vector3(t * 0.066, -0.2075 + bend * 1.15, 0.262 + back), Vector3(0.024, 0.006, 0.034), skin.darkened(0.86))


## Un œil dans son orbite : la paupière est sculptée, fendue en amande, et le globe luit au fond.
func _eye(parent: Node3D, at: Vector3, side: float, size: float, iris: Color, skin: Color, droop: float) -> void:
	if _stuff != Stuff.NONE:
		_ball(parent, at + Vector3(0, 0, -0.004), Vector3.ONE * size * 1.16, skin)
	var open: float = size * lerpf(0.52, 0.22, droop)
	_dent(at + Vector3(0, -size * 0.12 * droop, size * 1.15), Vector3(size * 0.98, open, size * 0.95), parent)
	_wet(_ball(parent, at, Vector3.ONE * size, Color(0.72, 0.67, 0.56)))
	var look_at := Vector3(-side * size * 0.06, -size * 0.1, 0)
	var color: MeshInstance3D = _wet(_ball(parent, at + look_at + Vector3(0, 0, size * 0.7), Vector3(0.6, 0.6, 0.36) * size, iris.darkened(0.25)))
	var glow := color.mesh.surface_get_material(0) as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = iris
	glow.emission_energy_multiplier = 0.32
	_wet(_ball(parent, at + look_at + Vector3(0, 0, size * 0.84), Vector3(0.3, 0.3, 0.25) * size, Color(0.01, 0.01, 0.01)))
	var spark: MeshInstance3D = _wet(_ball(parent, at + look_at + Vector3(size * 0.16, size * 0.2, size * 0.98), Vector3.ONE * size * 0.075, Color.WHITE))
	var shine := spark.mesh.surface_get_material(0) as StandardMaterial3D
	shine.emission_enabled = true
	shine.emission = Color(1.0, 0.9, 0.75)
	shine.emission_energy_multiplier = 0.9
	var lid: MeshInstance3D = _keep(_ball(parent, at + Vector3(0, 0, 0.002), Vector3.ONE * size * 1.12, skin.darkened(0.12)))
	lid.visible = false
	_lids.append(lid)


## Les deux yeux d'une bête ou d'un objet, enfoncés dans `skin`.
func _eyes(parent: Node3D, center: Vector3, gap: float, size: float, iris: Color, skin: Color, droop: float) -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = center + Vector3(side * gap, 0, size * 0.2)
		if _stuff == Stuff.NONE:  # un objet : des orbites noires et de lourdes paupières
			_flat(_ball(parent, at + Vector3(0, 0, -size * 0.35), Vector3(size * 1.05, size * 1.0, size * 0.45), DARK))
			_ball(parent, at + Vector3(0, size * (1.0 - droop * 0.5), -size * 0.1), Vector3(size * 1.08, size * 0.62, size * 0.8), skin.darkened(0.25)).rotation.x = 0.25
			_ball(parent, at + Vector3(0, -size * 0.95, -size * 0.15), Vector3(size * 1.0, size * 0.42, size * 0.7), skin.darkened(0.3))
		_eye(parent, at, side, size * 0.74, iris, skin, droop)


## Le buste : une chemise tombante sur des épaules et une cage thoracique.
func _torso(size: float, shirt: Color, stripe: Variant) -> void:
	var profile: Array[Vector2] = [Vector2(0.42, -0.4), Vector2(0.44, 0.05), Vector2(0.46, 0.3), Vector2(0.48, 0.5), Vector2(0.49, 0.7), Vector2(0.46, 0.86), Vector2(0.35, 0.99), Vector2(0.2, 1.09), Vector2(0.14, 1.13)]
	for i: int in profile.size():
		profile[i] *= size
	_lathe(_body, Vector3(0, 0, -0.06), profile, 0.62, shirt)
	for side: float in [-1.0, 1.0]:  # les épaules et la poitrine
		_ball(_body, Vector3(side * 0.36, 0.93, -0.05) * size, Vector3(0.21, 0.14, 0.18) * size, shirt)
		_ball(_body, Vector3(side * 0.2, 0.7, 0.13) * size, Vector3(0.2, 0.2, 0.12) * size, shirt)
		_groove(Vector3(side * 0.42, 0.78, 0.12) * size, Vector3(side * 0.2, 0.52, 0.27) * size, 0.012)
	if stripe is Color:
		for i: int in 5:
			_tint(Vector3(0, 0.1 + 0.2 * i, 0) * size, Vector3(0.75, 0.045, 0.6) * size, stripe)
	_ring(_body, Vector3(0, 1.1 * size, -0.03), 0.115 * size, 0.185 * size, shirt.darkened(0.12))


## Les jambes, sous la table : on ne les voit que quand il marche. Elles pivotent aux hanches.
func _build_legs(size: float, cloth: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.2 * size, -0.3 * size, -0.06)
		_body.add_child(hip)
		_legs.append(hip)
		var foot: float = Room.FLOOR_Y - hip.position.y
		_keep(_taper(hip, Vector3.ZERO, Vector3(0, foot + 0.1, 0), 0.19 * size, 0.12 * size, cloth))
		_keep(_ball(hip, Vector3(0, foot + 0.07, 0.09), Vector3(0.12, 0.08, 0.22) * size, DARK))


## Le bras, le poignet, et une main posée sur la table, ou refermée sur un objet (`hold`, voir HOLDS).
func _arm(side: float, size: float, skin: Color, shirt: Color, short_sleeve: bool, age: float, hold: Array = []) -> void:
	var shoulder := Vector3(side * 0.45, 0.9, -0.04) * size
	var elbow := Vector3(side * 0.8, 0.36, 0.22)
	var wrist := Vector3(side * 0.6, 0.12, 0.66)
	if not hold.is_empty():
		var up: Vector3 = (hold[2] as Vector3).normalized()
		var out: Vector3 = Vector3(side, 0.0, -0.3).slide(up).normalized()
		var front: Vector3 = up.cross(out) * -side
		_grip = Transform3D(Basis(out, up, front), hold[1])
		wrist = _grip * Vector3((hold[3] as Vector2).x + 0.07, -0.045, -0.14)
	_stuff = Stuff.CLOTH
	_ball(_body, shoulder, Vector3.ONE * 0.15 * size, shirt)
	_taper(_body, shoulder, elbow, 0.135, 0.115, shirt)
	_ball(_body, elbow, Vector3.ONE * 0.118, shirt)
	if short_sleeve:
		_ring(_body, elbow.lerp(wrist, 0.12), 0.07, 0.125, shirt.darkened(0.15)).quaternion = Quaternion(Vector3.UP, (wrist - elbow).normalized())
		_stuff = Stuff.SKIN
		_taper(_body, elbow, wrist, 0.092, 0.06, skin)
		_ball(_body, elbow.lerp(wrist, 0.35), Vector3(0.09, 0.08, 0.1), skin)
	else:
		_taper(_body, elbow, wrist, 0.112, 0.09, shirt)
		_ring(_body, wrist, 0.05, 0.1, shirt.darkened(0.15)).quaternion = Quaternion(Vector3.UP, (wrist - elbow).normalized())
		_stuff = Stuff.SKIN
	if not hold.is_empty():
		_fist(wrist, hold[3], hold[4], skin, 0.024 + 0.002 * age)
		return
	var hand := Vector3(side * 0.575, 0.085, 0.79)
	_taper(_body, wrist, hand, 0.055, 0.06, skin)
	_ball(_body, hand, Vector3(0.095, 0.045, 0.1), skin)
	_ball(_body, hand + Vector3(-side * 0.055, -0.005, -0.02), Vector3(0.05, 0.04, 0.07), skin)
	var bone: float = 0.022 + 0.003 * age
	for i: int in 4:
		var spread: float = (i - 1.5) * 0.047
		var base := hand + Vector3(spread, 0.012, 0.075 - 0.008 * absf(i - 1.5))
		var middle := base + Vector3(spread * 0.35, 0.018, 0.075)
		var tip := middle + Vector3(spread * 0.2, -0.052, 0.07 - 0.02 * absf(i - 1.3))
		_ball(_body, base, Vector3.ONE * (bone + 0.004), skin)
		_taper(_body, base, middle, bone, bone * 0.92, skin)
		_ball(_body, middle, Vector3.ONE * bone * 1.06, skin.lerp(Color(0.7, 0.3, 0.25), 0.12))
		_taper(_body, middle, tip, bone * 0.92, bone * 0.72, skin)
		_ball(_body, tip, Vector3.ONE * bone * 0.74, skin)
		_tint(tip + Vector3(0, 0.014, 0.004), Vector3(0.012, 0.008, 0.014), skin.lerp(Color(0.85, 0.72, 0.6), 0.6))
	var thumb := hand + Vector3(-side * 0.13, 0.0, 0.04)
	_taper(_body, hand + Vector3(-side * 0.05, 0, -0.03), thumb, 0.036, 0.027, skin)
	_taper(_body, thumb, thumb + Vector3(-side * 0.012, -0.022, 0.065), 0.026, 0.019, skin)


## Une main refermée autour de ce qui passe par `_grip` : la paume d'un côté, les doigts qui
## font le tour par devant, le pouce par derrière.
func _fist(wrist: Vector3, half: Vector2, wrap: float, skin: Color, bone: float) -> void:
	var palm: Vector3 = Vector3(half.x + 0.034, 0.0, -0.005)
	_taper(_body, wrist, _grip * (palm + Vector3(0.012, -0.015, -0.05)), 0.056, 0.06, skin)
	for spot: Vector3 in [Vector3(0, 0.03, 0.0), Vector3(0, -0.035, -0.012)]:
		_ball(_body, Vector3.ZERO, Vector3.ONE, skin).transform = _grip * Transform3D(Basis.from_scale(Vector3(0.036, 0.062, 0.066)), palm + spot)
	for i: int in 4:
		var high: float = (1.5 - i) * bone * 1.95
		var thick: float = bone * [0.98, 1.04, 1.0, 0.86][i]
		var last: Vector3 = _around(0.35, high, half, thick)
		for k: int in range(1, 6):
			var next: Vector3 = _around(lerpf(0.35, wrap - 0.12 * absf(i - 1.2), k / 5.0), high - 0.004 * k, half, thick)
			_taper(_body, last, next, thick * (1.04 - 0.05 * k), thick * (0.99 - 0.05 * k), skin)
			last = next
	var root: Vector3 = _around(-0.5, 0.03, half, bone * 1.2)
	for k: int in range(1, 4):
		var next: Vector3 = _around(-0.5 - 0.62 * k, 0.03 + 0.028 * k, half, bone * 1.1)
		_taper(_body, root, next, bone * (1.35 - 0.1 * k), bone * (1.25 - 0.1 * k), skin)
		root = next


## Un point du tour de l'objet tenu : `angle` 0 = côté paume, PI / 2 = devant.
func _around(angle: float, high: float, half: Vector2, thick: float) -> Vector3:
	return _grip * Vector3(cos(angle) * (half.x + thick * 0.9), high, sin(angle) * (half.y + thick * 0.9))


## Une pièce de l'objet tenu, placée par rapport à la main.
func _held(node: MeshInstance3D, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	node.transform = _grip * Transform3D(Basis.from_euler(turn).scaled_local(node.scale), node.position)
	return _keep(node)


## Deux sourcils d'un seul trait épais. `tilt` < 0 : en colère.
func _brows(head: Vector3, color: Color, tilt: float, thick: float) -> void:
	for side: float in [-1.0, 1.0]:
		var points: Array[Vector3] = []
		for i: int in 5:
			var rise: float = tilt * (0.5 - i / 4.0) * 0.07 + 0.016 * sin(PI * i / 4.0)
			points.append(head + Vector3(side * (0.036 + i * 0.033), 0.128 + rise, 0.287 - 0.012 * i - 0.0045 * i * i))
		_lock(points, 0.015 + thick * 0.8, 0.007 + thick * 0.4, color)


## Une mèche : de grosses à fines, le long de `points`.
func _lock(points: Array, from_radius: float, to_radius: float, color: Color) -> void:
	_stuff = Stuff.HAIR
	for i: int in points.size() - 1:
		var a: float = i / float(points.size() - 1)
		var b: float = (i + 1) / float(points.size() - 1)
		_taper(_body, points[i], points[i + 1], lerpf(from_radius, to_radius, a), lerpf(from_radius, to_radius, b), color)


## Un revers, un col, une bretelle : une bande de tissu épaisse, le long de `points`.
func _fold(points: Array, radius: float, color: Color) -> void:
	_stuff = Stuff.CLOTH
	for i: int in points.size() - 1:
		for part: int in 5:
			var out: float = signf(points[1].x) * (part - 2) * radius * 0.36
			_limb(_body, points[i] + Vector3(out, 0, -absf(out) * 0.25), points[i + 1] + Vector3(out, 0, -absf(out) * 0.25), radius * 0.4, color)


## La calotte de cheveux : elle suit le crâne et s'arrête au front.
func _scalp(head: Vector3, hair: Color, wide: float, front: float = 0.0) -> void:
	_stuff = Stuff.HAIR
	_ball(_body, head + Vector3(0, 0.15, -0.085), Vector3(0.285 * wide, 0.262, 0.3), hair)
	_ball(_body, head + Vector3(0, -0.02, -0.15), Vector3(0.265 * wide, 0.24, 0.205), hair)
	if front > 0.0:
		_ball(_body, head + Vector3(0, 0.27, 0.07), Vector3(0.2 * wide, 0.09 * front, 0.17), hair)


func _dress_child(head: Vector3, spec: Dictionary) -> void:
	var hair: Color = spec["hair"]
	var cap: Color = spec["stripe"]
	_scalp(head, hair, 1.0)
	for i: int in 16:  # la tignasse qui sort de la casquette
		var a: float = -0.5 + i * (PI + 1.0) / 15.0
		var root := head + Vector3(cos(a) * 0.255, 0.1, -sin(a) * 0.27 - 0.03)
		_lock([root, root + Vector3(cos(a) * 0.045, -0.09, -sin(a) * 0.04), root + Vector3(cos(a) * (0.07 + 0.02 * (i % 3)), -0.17 - 0.03 * (i % 2), -sin(a) * 0.05)], 0.045, 0.008, hair.lightened(0.05 * (i % 3)))
	for i: int in 6:
		var x: float = -0.15 + 0.06 * i
		_lock([head + Vector3(x, 0.24, 0.2), head + Vector3(x + 0.015, 0.19, 0.27), head + Vector3(x + 0.03 * (1 if i % 2 else -1), 0.13, 0.285)], 0.03, 0.005, hair.lightened(0.05 * (i % 2)))
	_stuff = Stuff.CLOTH
	_ball(_body, head + Vector3(0, 0.2, -0.04), Vector3(0.295, 0.215, 0.315), cap)
	_ball(_body, head + Vector3(0, 0.205, 0.29), Vector3(0.21, 0.018, 0.17), cap.darkened(0.3))
	_ball(_body, head + Vector3(0, 0.415, -0.04), Vector3.ONE * 0.022, cap.darkened(0.3))
	for i: int in 6:
		var a: float = i * PI / 3.0
		_groove(head + Vector3(0, 0.415, -0.04), head + Vector3(cos(a) * 0.29, 0.22, -0.04 + sin(a) * 0.31), 0.004)
	_brows(head, hair, 0.25, 0.004)
	for side: float in [-1.0, 1.0]:  # des taches de rousseur
		for i: int in 7:
			_tint(head + Vector3(side * (0.07 + 0.02 * i), -0.055 - 0.022 * (i % 3), 0.25 - 0.008 * i), Vector3.ONE * 0.0065, Color(0.42, 0.22, 0.14))
	_box(_body, head + Vector3(-0.175, -0.035, 0.225), Vector3(0.085, 0.03, 0.008), Color(0.66, 0.54, 0.4)).rotation = Vector3(0, -0.75, 0.4)
	# Une sucette qu'il ne finit jamais.
	_held(_cylinder(_body, Vector3(0, 0.08, 0), 0.011, 0.42, Color(0.8, 0.74, 0.62)))
	_held(_ball(_body, Vector3(0, 0.36, 0), Vector3(0.098, 0.098, 0.05), Color(0.55, 0.12, 0.16)))
	for i: int in 3:  # la spirale du bonbon
		_held(_ring(_body, Vector3(0, 0.36, 0.044 - 0.007 * i), 0.012 + 0.026 * i, 0.022 + 0.026 * i, CREAM), Vector3(PI / 2.0, 0, 0))


## Celui que le vieux monsieur a perdu : des cheveux en bataille, un épi.
func _dress_lost_child(head: Vector3, hair: Color) -> void:
	_scalp(head, hair, 1.0, 1.0)
	for i: int in 26:
		var a: float = i * 2.4
		var r: float = sqrt((i + 0.5) / 26.0)
		var root := head + Vector3(cos(a) * r * 0.22, 0.37 - r * r * 0.17, sin(a) * r * 0.24 - 0.04)
		var out := Vector3(cos(a) * 0.09, 0.03 - 0.12 * r, sin(a) * 0.09)
		_lock([root, root + out * 0.7 + Vector3(0, 0.02, 0), root + out * 1.5 + Vector3(0, -0.05 * r, 0)], 0.05, 0.007, hair.lightened(0.04 * (i % 3)))
	_lock([head + Vector3(0.02, 0.38, -0.05), head + Vector3(0.05, 0.47, -0.05), head + Vector3(0.12, 0.5, -0.03)], 0.03, 0.004, hair)
	_brows(head, hair, 0.35, 0.003)


func _dress_mother(head: Vector3, size: float, hair: Color, shirt: Color) -> void:
	_scalp(head, hair, 1.03, 0.9)
	for i: int in 13:  # des cheveux tirés en arrière, des mèches qui s'échappent
		var a: float = PI * i / 12.0
		var root := head + Vector3(cos(a) * 0.23, 0.17 + 0.13 * sin(a), 0.16)
		_lock([root, head + Vector3(cos(a) * 0.27, 0.2 + 0.2 * sin(a), -0.03), head + Vector3(cos(a) * 0.12, 0.33, -0.25)], 0.032, 0.026, hair.lightened(0.05 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		_lock([head + Vector3(side * 0.24, 0.13, 0.11), head + Vector3(side * 0.275, 0.0, 0.13), head + Vector3(side * 0.25, -0.13, 0.15), head + Vector3(side * 0.27, -0.24, 0.12)], 0.016, 0.004, hair)
		_keep(_ball(_body, head + Vector3(side * 0.27, -0.11, 0.0), Vector3.ONE * 0.022, Color(0.8, 0.62, 0.28)))
		_groove(head + Vector3(side * 0.15, 0.05, 0.245), head + Vector3(side * 0.165, 0.055, 0.23), 0.002)
	_ball(_body, head + Vector3(0, 0.36, -0.3), Vector3(0.14, 0.13, 0.13), hair)
	for i: int in 5:
		_ring(_body, head + Vector3(0, 0.36, -0.3), 0.07 + 0.014 * i, 0.1 + 0.016 * i, hair.lightened(0.04 * (i % 2))).rotation = Vector3(0.6 * i, 0.3 * i, 0.9 * i)
	_brows(head, hair, 0.3, 0.003)
	_stuff = Stuff.CLOTH
	for i: int in 22:  # un gros collier de perles ternies
		var a: float = PI * (0.03 + 0.94 * i / 21.0)
		_keep(_ball(_body, Vector3(cos(a) * 0.19, 1.05 - 0.15 * sin(a), 0.06 + 0.2 * sin(a)) * size, Vector3.ONE * 0.019, Color(0.74, 0.69, 0.58)))
	for side: float in [-1.0, 1.0]:  # le châle
		_fold([Vector3(side * 0.12, 1.05, 0.05) * size, Vector3(side * 0.36, 0.93, 0.13) * size, Vector3(side * 0.42, 0.6, 0.24) * size, Vector3(side * 0.24, 0.3, 0.33) * size], 0.085, shirt.darkened(0.35))
	# Le téléphone qu'elle ne lâche pas.
	_held(_box(_body, Vector3(0, 0.08, 0), Vector3(0.144, 0.29, 0.022), Color(0.07, 0.07, 0.08)))
	_held(_flat(_cylinder(_body, Vector3(0.035, 0.19, 0.012), 0.016, 0.006, STEEL)), Vector3(PI / 2.0, 0, 0))
	# L'écran est tourné vers elle : il n'éclaire que son visage.
	var screen: MeshInstance3D = _held(_flat(_box(_body, Vector3(0, 0.085, -0.012), Vector3(0.126, 0.25, 0.004), Color(0.3, 0.45, 0.55))))
	_shine(screen, Color(0.4, 0.6, 0.75), 0.7)


func _dress_collector(head: Vector3, size: float, hair: Color) -> void:
	var horn := Color(0.2, 0.12, 0.08)
	_stuff = Stuff.HAIR
	_ball(_body, head + Vector3(0, 0.0, -0.13), Vector3(0.28, 0.2, 0.22), hair)
	for i: int in 22:  # le tour en bataille, le dessus dégarni
		var a: float = -0.35 + i * (PI + 0.7) / 21.0
		var root := head + Vector3(cos(a) * 0.25, 0.03 + 0.05 * (i % 3), -sin(a) * 0.27 - 0.03)
		_lock([root, root + Vector3(cos(a) * 0.07, 0.02, -sin(a) * 0.06), root + Vector3(cos(a) * 0.13, -0.05 + 0.05 * (i % 3), -sin(a) * 0.1)], 0.042, 0.006, hair.lightened(0.05 * (i % 2)))
	for i: int in 6:  # quelques cheveux peignés par-dessus
		_lock([head + Vector3(-0.22, 0.24, 0.02 - 0.035 * i), head + Vector3(-0.05, 0.375, 0.05 - 0.045 * i), head + Vector3(0.17, 0.3, 0.05 - 0.04 * i)], 0.014, 0.007, hair)
	for side: float in [-1.0, 1.0]:
		_stuff = Stuff.METAL
		var glass := head + Vector3(side * 0.1, 0.012, 0.315)
		_ring(_body, glass, 0.066, 0.079, horn).rotation.x = PI / 2.0
		var lens: MeshInstance3D = _flat(_ball(_body, glass, Vector3(0.068, 0.068, 0.006), Color(0.75, 0.82, 0.85, 0.16)))
		_keep(lens)
		(lens.mesh.surface_get_material(0) as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(lens.mesh.surface_get_material(0) as StandardMaterial3D).roughness = 0.05
		_limb(_body, glass + Vector3(side * 0.075, 0.01, 0), head + Vector3(side * 0.27, 0.02, -0.02), 0.007, horn)
	_limb(_body, head + Vector3(-0.024, 0.02, 0.322), head + Vector3(0.024, 0.02, 0.322), 0.007, horn)
	_brows(head, hair, 0.5, 0.006)
	_stuff = Stuff.CLOTH
	for side: float in [-1.0, 1.0]:  # nœud papillon, gilet élimé, cartes qui dépassent
		_ball(_body, Vector3(side * 0.07, 1.04 * size, 0.2), Vector3(0.07, 0.045, 0.03), Color(0.42, 0.12, 0.11))
		_fold([Vector3(side * 0.13, 1.03, 0.1) * size, Vector3(side * 0.22, 0.8, 0.26) * size, Vector3(side * 0.06, 0.4, 0.32) * size], 0.05, Color(0.25, 0.3, 0.2))
		_box(_body, Vector3(side * 0.24, 0.55 * size, 0.3), Vector3(0.09, 0.14, 0.008), [Color(0.7, 0.56, 0.3), Color(0.35, 0.48, 0.5)][int(side > 0)]).rotation = Vector3(-0.1, side * 0.4, side * 0.15)
	_ball(_body, Vector3(0, 1.04 * size, 0.215), Vector3(0.025, 0.03, 0.025), Color(0.33, 0.09, 0.08))
	_buttons(size, Color(0.6, 0.46, 0.24))
	_held(_cylinder(_body, Vector3(0, 0.02, 0), 0.02, 0.26, horn))
	_held(_cylinder(_body, Vector3(0, 0.165, 0), 0.014, 0.05, Color(0.62, 0.47, 0.24)))
	_held(_ring(_body, Vector3(0, 0.3, 0), 0.1, 0.124, Color(0.62, 0.47, 0.24)), Vector3(PI / 2.0, 0, 0))
	var loupe: MeshInstance3D = _held(_flat(_ball(_body, Vector3(0, 0.3, 0), Vector3(0.102, 0.102, 0.012), Color(0.75, 0.85, 0.85, 0.2))))
	(loupe.mesh.surface_get_material(0) as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _dress_old_man(head: Vector3, size: float, hair: Color) -> void:
	var felt := Color(0.1, 0.085, 0.1)
	var coat := Color(0.16, 0.13, 0.15)
	_stuff = Stuff.FELT
	_ball(_body, head + Vector3(0, 0.2, 0.0), Vector3(0.52, 0.022, 0.5), felt)
	_ring(_body, head + Vector3(0, 0.205, 0.0), 0.44, 0.5, felt).scale = Vector3(1.0, 0.5, 0.96)
	_lathe(_body, head + Vector3(0, 0.2, -0.03), [Vector2(0.295, 0.0), Vector2(0.285, 0.1), Vector2(0.27, 0.22), Vector2(0.265, 0.3), Vector2(0.2, 0.34), Vector2(0.05, 0.31)], 1.05, felt)
	_groove(head + Vector3(0, 0.54, -0.25), head + Vector3(0, 0.54, 0.2), 0.05)
	_tint(head + Vector3(0, 0.245, -0.03), Vector3(0.4, 0.04, 0.4), Color(0.26, 0.07, 0.08))
	_box(_body, head + Vector3(0.14, 0.33, 0.262), Vector3(0.085, 0.13, 0.006), Color(0.66, 0.58, 0.42)).rotation = Vector3(0.1, 0.45, -0.2)  # une carte dans le ruban
	for i: int in 14:  # les cheveux longs, sous le chapeau
		var a: float = -0.25 + i * (PI + 0.5) / 13.0
		var root := head + Vector3(cos(a) * 0.255, 0.14, -sin(a) * 0.26 - 0.03)
		_lock([root, root + Vector3(cos(a) * 0.05, -0.16, -sin(a) * 0.03), root + Vector3(cos(a) * 0.075, -0.33, -sin(a) * 0.03), root + Vector3(cos(a) * (0.05 + 0.02 * (i % 3)), -0.47 - 0.04 * (i % 2), 0.0)], 0.042, 0.007, hair.darkened(0.08 * (i % 3)))
	for i: int in 21:  # la barbe : des mèches qui partent des joues et du menton
		var t: float = (i - 10) / 10.0
		var root := head + Vector3(t * 0.185, -0.245 + 0.17 * t * t, 0.205 - 0.12 * t * t)
		var long: float = 0.42 * (1.0 - 0.55 * t * t) * (0.86 + 0.14 * sin(i * 2.7))
		_lock([root, root + Vector3(t * 0.045, -long * 0.33, 0.045), root + Vector3(t * 0.02 + 0.012 * sin(i * 1.9), -long * 0.7, 0.05), root + Vector3(-t * 0.05 + 0.025 * sin(i * 2.3), -long, 0.03)], 0.042, 0.005, hair.darkened(0.06 * (i % 4)))
	for side: float in [-1.0, 1.0]:  # la moustache
		for i: int in 3:
			_lock([head + Vector3(side * 0.012, -0.158 - 0.008 * i, 0.292), head + Vector3(side * (0.07 + 0.01 * i), -0.175 - 0.014 * i, 0.275), head + Vector3(side * 0.135, -0.235 - 0.02 * i, 0.215)], 0.016, 0.004, hair.darkened(0.05 * i))
		# Le grand manteau et son col relevé.
		_stuff = Stuff.CLOTH
		_fold([Vector3(side * 0.13, 1.13, -0.06) * size, Vector3(side * 0.24, 1.0, 0.1) * size, Vector3(side * 0.2, 0.72, 0.27) * size, Vector3(side * 0.05, 0.38, 0.33) * size], 0.06, coat)
		_ball(_body, Vector3(side * 0.2, 1.12 * size, -0.09), Vector3(0.055, 0.17, 0.17), coat).rotation.z = -side * 0.3
	_brows(head, hair, -0.6, 0.012)
	_buttons(size, Color(0.5, 0.38, 0.2))
	# Son paquet de cartes, qui ne le quitte jamais.
	for i: int in 5:  # en éventail, le dos vers toi
		var turn: float = 0.44 - 0.22 * i
		var tone: Color = Color(0.34, 0.09, 0.12) if i % 2 == 0 else Color(0.28, 0.07, 0.1)
		var middle := Vector3(-sin(turn) * 0.13, -0.03 + cos(turn) * 0.13, -0.02 + 0.01 * i)
		_held(_box(_body, middle, Vector3(0.185, 0.275, 0.007), CREAM), Vector3(0, 0, turn))
		_held(_box(_body, middle + Vector3(0, 0, 0.0035), Vector3(0.16, 0.25, 0.004), tone), Vector3(0, 0, turn))


func _dress_neighbor(head: Vector3, size: float, hair: Color) -> void:
	var trim := Color(0.6, 0.54, 0.42)
	_stuff = Stuff.HAIR
	_ball(_body, head + Vector3(0, 0.0, -0.13), Vector3(0.275, 0.2, 0.215), hair)
	for i: int in 16:
		var a: float = -0.3 + i * (PI + 0.6) / 15.0
		var root := head + Vector3(cos(a) * 0.262, 0.1, -sin(a) * 0.265 - 0.03)
		_lock([root, root + Vector3(cos(a) * 0.02, -0.08, -sin(a) * 0.015), root + Vector3(cos(a) * 0.012, -0.17, 0)], 0.035, 0.01, hair.lightened(0.04 * (i % 2)))
	for i: int in 9:  # la mèche rabattue sur le crâne
		_lock([head + Vector3(-0.255, 0.17, 0.1 - 0.035 * i), head + Vector3(-0.09, 0.355, 0.13 - 0.045 * i), head + Vector3(0.12, 0.345, 0.12 - 0.045 * i), head + Vector3(0.24, 0.22, 0.08 - 0.03 * i)], 0.013, 0.005, hair)
	for side: float in [-1.0, 1.0]:  # la moustache, sa fierté
		for i: int in 5:
			_lock([head + Vector3(side * 0.008, -0.15 - 0.006 * i, 0.29), head + Vector3(side * 0.06, -0.165 - 0.009 * i, 0.285), head + Vector3(side * (0.115 + 0.006 * i), -0.19 - 0.012 * i, 0.225)], 0.017, 0.004, hair.lightened(0.04 * (i % 2)))
		_stuff = Stuff.CLOTH
		_fold([Vector3(side * 0.12, 1.1, -0.04) * size, Vector3(side * 0.2, 0.95, 0.15) * size, Vector3(side * 0.13, 0.68, 0.3) * size, Vector3(side * -0.03, 0.42, 0.33) * size], 0.06, trim)  # la robe de chambre
	_stuff = Stuff.SKIN
	_ball(_body, Vector3(0, 0.95 * size, 0.13), Vector3(0.12, 0.17, 0.1), Color(0.88, 0.67, 0.54))
	for i: int in 9:
		_tint(Vector3(0.05 * sin(i * 2.4), 0.95 * size + 0.05 * cos(i * 1.7), 0.23), Vector3(0.004, 0.018, 0.02), hair)
	_brows(head, hair, 0.05, 0.007)
	_stuff = Stuff.CLOTH
	_ring(_body, Vector3(0, 0.36 * size, -0.05), 0.4, 0.5, trim).scale = Vector3(1, 0.8, 0.7)
	# Son café.
	var mug := Color(0.52, 0.24, 0.18)
	_held(_cylinder(_body, Vector3(0, 0.005, 0), 0.078, 0.2, mug))
	_held(_ring(_body, Vector3(0, 0.105, 0), 0.066, 0.084, mug))
	_held(_flat(_cylinder(_body, Vector3(0, 0.107, 0), 0.068, 0.006, Color(0.09, 0.05, 0.03))))


func _dress_mechanic(head: Vector3, size: float, hair: Color, furious: bool) -> void:
	var denim := Color(0.16, 0.22, 0.32)
	var cap: Color = Color(0.42, 0.12, 0.1) if furious else denim.darkened(0.15)
	_stuff = Stuff.CLOTH
	_lathe(_body, Vector3(0, 0, -0.055), [Vector2(0.45, -0.4) * size, Vector2(0.475, 0.05) * size, Vector2(0.495, 0.3) * size, Vector2(0.505, 0.42) * size], 0.66, denim)
	_ball(_body, Vector3(0, 0.6, 0.2) * size, Vector3(0.25, 0.22, 0.12) * size, denim)
	_ball(_body, Vector3(0, 0.55, 0.3) * size, Vector3(0.12, 0.09, 0.03) * size, denim.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		_fold([Vector3(side * 0.18, 0.76, 0.28) * size, Vector3(side * 0.22, 0.98, 0.15) * size, Vector3(side * 0.2, 1.05, -0.05) * size], 0.038, denim)
		_keep(_ball(_body, Vector3(side * 0.18, 0.755, 0.315) * size, Vector3(0.028, 0.028, 0.014), Color(0.6, 0.48, 0.24)))
	_stuff = Stuff.HAIR
	_ball(_body, head + Vector3(0, 0.02, -0.13), Vector3(0.275, 0.19, 0.215), hair)
	for i: int in 14:
		var a: float = -0.35 + i * (PI + 0.7) / 13.0
		var root := head + Vector3(cos(a) * 0.255, 0.09, -sin(a) * 0.265 - 0.02)
		_lock([root, root + Vector3(cos(a) * 0.022, -0.08, 0), root + Vector3(cos(a) * 0.02, -0.17 - 0.02 * (i % 2), 0.01)], 0.032, 0.007, hair)
	_limb(_body, Vector3(0.05, 0.58, 0.36) * size, Vector3(0.1, 0.8, 0.36) * size, 0.014, STEEL)  # une clé dans la poche
	_ring(_body, Vector3(0.108, 0.83, 0.36) * size, 0.018, 0.04, STEEL).rotation.x = PI / 2.0
	_stuff = Stuff.CLOTH
	_ball(_body, head + Vector3(0, 0.2, -0.045), Vector3(0.292, 0.19, 0.315), cap)
	_ball(_body, head + Vector3(0, 0.185, 0.285), Vector3(0.205, 0.016, 0.15), cap.darkened(0.3))
	_ball(_body, head + Vector3(0, 0.27, 0.225), Vector3(0.06, 0.05, 0.02), Color(0.62, 0.55, 0.4))
	for spot: Vector3 in [Vector3(0.16, -0.06, 0.22), Vector3(-0.12, -0.17, 0.23), Vector3(-0.05, 0.15, 0.27), Vector3(0.09, -0.28, 0.2)]:  # du cambouis
		_tint(head + spot, Vector3(0.05, 0.02, 0.05), Color(0.13, 0.1, 0.09))
	# Une barbe de trois jours.
	_tint(head + Vector3(0, -0.27, 0.14), Vector3(0.2, 0.09, 0.17), hair.lerp(Color(0.62, 0.36, 0.28), 0.62))
	_tint(head + Vector3(0, -0.165, 0.27), Vector3(0.09, 0.022, 0.05), hair.lerp(Color(0.62, 0.36, 0.28), 0.6))
	if not furious:
		_brows(head, hair, -0.15, 0.007)
		return
	_brows(head, hair, -1.5, 0.011)
	for side: float in [-1.0, 1.0]:  # les veines qui gonflent
		_stuff = Stuff.SKIN
		_lock_skin([head + Vector3(side * 0.13, 0.17, 0.245), head + Vector3(side * 0.17, 0.12, 0.225), head + Vector3(side * 0.16, 0.07, 0.235), head + Vector3(side * 0.21, 0.03, 0.18)], 0.0075, Color(0.6, 0.2, 0.17))
		_groove(head + Vector3(side * 0.035, 0.02, 0.27), head + Vector3(side * 0.055, -0.06, 0.28), 0.006)
	# Une grosse clé plate, serrée dans le poing.
	_stuff = Stuff.NONE
	_held(_box(_body, Vector3(0, 0.08, 0), Vector3(0.056, 0.52, 0.036), STEEL))
	_held(_cylinder(_body, Vector3(0, -0.18, 0), 0.05, 0.042, STEEL), Vector3(PI / 2.0, 0, 0))
	_held(_cylinder(_body, Vector3(0, 0.36, 0), 0.075, 0.05, STEEL), Vector3(PI / 2.0, 0, 0))
	for way: float in [-1.0, 1.0]:  # la mâchoire
		_held(_box(_body, Vector3(way * 0.05, 0.435, 0), Vector3(0.042, 0.11, 0.05), STEEL), Vector3(0, 0, way * -0.12))


func _lock_skin(points: Array, radius: float, color: Color) -> void:
	for i: int in points.size() - 1:
		_limb(_body, points[i], points[i + 1], radius, color)


func _buttons(size: float, color: Color, z: float = 0.29) -> void:
	for i: int in 3:
		_keep(_ball(_body, Vector3(0, (0.82 - 0.19 * i) * size, (z + 0.006 * i) * size), Vector3(0.022, 0.022, 0.012), color))


# --- Le chat -----------------------------------------------------------------------

func _build_cat(parent: Node3D) -> void:
	_stuff = Stuff.FUR
	var fur := Color(0.95, 0.57, 0.22)
	var dark: Color = Color(0.72, 0.34, 0.12)
	var head := Vector3(0, 1.15, 0.2)
	_lathe(parent, Vector3(0, 0, -0.1), [Vector2(0.58, -0.5), Vector2(0.62, 0.05), Vector2(0.56, 0.4), Vector2(0.42, 0.75), Vector2(0.3, 0.98)], 0.85, fur)
	_ball(parent, Vector3(0, 0.38, 0.28), Vector3(0.3, 0.46, 0.17), CREAM)
	_ball(parent, head, Vector3(0.54, 0.44, 0.42), fur)
	for side: float in [-1.0, 1.0]:
		_ball(parent, head + Vector3(side * 0.12, -0.16, 0.36), Vector3(0.15, 0.115, 0.1), CREAM)
		_ball(parent, head + Vector3(side * 0.36, -0.12, 0.1), Vector3(0.2, 0.2, 0.22), fur)
		var ear: MeshInstance3D = _cone(parent, head + Vector3(side * 0.33, 0.45, 0), 0.19, 0.38, fur)
		ear.rotation.z = -side * 0.3
		var inside: MeshInstance3D = _flat(_cone(parent, head + Vector3(side * 0.325, 0.42, 0.075), 0.11, 0.24, Color(0.95, 0.62, 0.62)))
		inside.rotation.z = -side * 0.3
		for i: int in 3:
			_limb(parent, head + Vector3(side * 0.18, -0.14, 0.42), head + Vector3(side * 0.68, -0.2 + 0.1 * i, 0.38), 0.006, CREAM)
			_flat(_limb(parent, head + Vector3(side * 0.43, 0.04 - 0.1 * i, 0.3), head + Vector3(side * 0.53, 0.06 - 0.11 * i, 0.12), 0.024, dark))
			_flat(_limb(parent, Vector3(side * 0.45, 0.2 + 0.2 * i, 0.22 - 0.03 * i), Vector3(side * (0.6 - 0.07 * i), 0.24 + 0.2 * i, -0.05), 0.03, dark))
		_limb(parent, Vector3(side * 0.3, 0.5, 0.2), Vector3(side * 0.34, 0.12, 0.72), 0.125, fur)
		var paw := Vector3(side * 0.34, 0.1, 0.8)
		_ball(parent, paw, Vector3(0.16, 0.1, 0.17), CREAM)
		for i: int in 2:
			_flat(_limb(parent, paw + Vector3(-0.045 + 0.09 * i, 0.03, 0.15), paw + Vector3(-0.045 + 0.09 * i, -0.04, 0.165), 0.01, dark.darkened(0.3)))
	_eyes(parent, head + Vector3(0, 0.08, 0.33), 0.2, 0.125, Color(0.55, 0.78, 0.25), fur, 0.42)
	_stuff = Stuff.SKIN
	_ball(parent, head + Vector3(0, -0.07, 0.47), Vector3(0.06, 0.04, 0.035), Color(0.9, 0.42, 0.48))
	_stuff = Stuff.FUR
	for x: float in [-0.11, 0.0, 0.11]:
		_flat(_limb(parent, head + Vector3(x, 0.4, 0.17), head + Vector3(x * 0.7, 0.25, 0.345), 0.026, dark))
	_stuff = Stuff.LEATHER
	_ring(parent, Vector3(0, 0.83, 0.02), 0.31, 0.41, Color(0.78, 0.18, 0.2))
	_stuff = Stuff.METAL
	_ball(parent, Vector3(0, 0.75, 0.42), Vector3.ONE * 0.085, Color(0.96, 0.78, 0.3))
	_stuff = Stuff.FUR
	# La queue, qui se balance en point d'interrogation.
	var before := Vector3(0.45, 0.2, -0.3)
	for i: int in range(1, 9):
		var t: float = i / 8.0
		var at := Vector3(0.45 + 0.62 * sin(t * 2.4), 0.2 + 1.25 * t, -0.3)
		_limb(parent, before, at, 0.095, dark if i % 3 == 0 else fur)
		_ball(parent, at, Vector3.ONE * 0.097, dark if i >= 8 else fur)
		before = at


# --- La voiture --------------------------------------------------------------------

## Ses phares font les yeux, sa calandre la bouche.
## Une vieille citadine toute ronde, un peu cabossée. Rien d'un monstre : elle « parle » en
## faisant des appels de phares.
func _build_car() -> void:
	var paint := Color(0.7, 0.17, 0.13)
	var chrome := Color(0.8, 0.8, 0.78)
	var black := Color(0.09, 0.09, 0.1)
	var shell: StandardMaterial3D = _paint(paint)
	shell.roughness = 0.35
	# La caisse, de l'arrière vers l'avant : [profondeur, demi-largeur, bas, haut].
	var body: Array[PackedVector3Array] = []
	for part: Array in [[-2.5, 0.95, 0.45, 0.95], [-2.4, 1.14, 0.38, 1.1], [-1.9, 1.22, 0.34, 1.2], [-1.0, 1.24, 0.34, 1.22],
			[-0.55, 1.22, 0.34, 1.2], [-0.2, 1.15, 0.36, 1.13], [0.05, 1.04, 0.4, 1.0], [0.16, 0.9, 0.48, 0.88]]:
		body.append(Props.loop(Vector3(0, (part[2] + part[3]) / 2.0, part[0]), Vector2(part[1], (part[3] - part[2]) / 2.0), 3.6))
	Props.loft(_body, body, shell)
	# L'habitacle vitré, puis le toit et les montants.
	var glass: StandardMaterial3D = _paint(Color(0.17, 0.25, 0.31))
	glass.roughness = 0.12
	var cabin: Array[PackedVector3Array] = []
	for part: Array in [[1.1, 1.06, -2.15, -0.5], [1.45, 0.97, -2.05, -0.68], [1.82, 0.84, -1.9, -0.92]]:
		cabin.append(Props.loop(Vector3(0, part[0], (part[2] + part[3]) / 2.0), Vector2(part[1], (part[3] - part[2]) / 2.0), 5.0, true))
	Props.loft(_body, cabin, glass)
	var roof: Array[PackedVector3Array] = []
	for part: Array in [[1.79, 0.88, 0.54], [1.86, 0.86, 0.52], [1.95, 0.7, 0.4], [1.985, 0.4, 0.22]]:
		roof.append(Props.loop(Vector3(0, part[0], -1.41), Vector2(part[1], part[2]), 4.0, true))
	Props.loft(_body, roof, shell)
	for side: float in [-1.0, 1.0]:
		_limb(_body, Vector3(side * 0.95, 1.12, -0.6), Vector3(side * 0.77, 1.84, -0.96), 0.045, paint)
		_limb(_body, Vector3(side * 1.05, 1.12, -1.35), Vector3(side * 0.85, 1.84, -1.35), 0.04, paint)
	# Derrière le pare-brise : le volant, le rétroviseur et ses dés en mousse.
	_flat(_limb(_body, Vector3(-0.8, 1.2, -0.545), Vector3(0.8, 1.2, -0.545), 0.02, black))
	var wheel: MeshInstance3D = _flat(Props.ring(_body, 0.15, 0.185, Vector3(0.42, 1.3, -0.6), _paint(black)))
	wheel.rotation.x = PI / 2.0 - 0.45
	_flat(_box(_body, Vector3(0, 1.72, -0.82), Vector3(0.3, 0.075, 0.03), black))
	for i: int in 2:
		var die: MeshInstance3D = _flat(_box(_body, Vector3(-0.05 + 0.11 * i, 1.57 - 0.05 * i, -0.72), Vector3(0.085, 0.085, 0.05), CREAM))
		die.rotation.z = 0.3 - 0.7 * i
	for x: float in [-0.52, 0.12]:  # les essuie-glaces
		_flat(_limb(_body, Vector3(x, 1.17, -0.49), Vector3(x + 0.44, 1.36, -0.585), 0.013, black))
	# Le capot : deux nervures et la jointure.
	for side: float in [-1.0, 1.0]:
		_flat(_limb(_body, Vector3(side * 0.5, 1.205, -0.48), Vector3(side * 0.42, 1.0, 0.08), 0.011, paint.darkened(0.35)))
		# Les ailes, les roues et leurs enjoliveurs.
		_ball(_body, Vector3(side * 1.13, 0.68, -0.32), Vector3(0.24, 0.42, 0.52), paint)
		_cylinder(_body, Vector3(side * 1.16, 0.32, -0.32), 0.33, 0.24, black).rotation.z = PI / 2.0
		_flat(_cylinder(_body, Vector3(side * 1.285, 0.32, -0.32), 0.17, 0.02, chrome)).rotation.z = PI / 2.0
		# Les rétroviseurs extérieurs.
		_limb(_body, Vector3(side * 1.02, 1.2, -0.62), Vector3(side * 1.27, 1.3, -0.6), 0.02, chrome)
		_ball(_body, Vector3(side * 1.33, 1.34, -0.6), Vector3(0.12, 0.095, 0.06), paint)
		# Les phares : un cercle de chrome, une vitre striée, une ampoule.
		var lamp := Vector3(side * 0.76, 0.79, 0.12)
		var bezel: MeshInstance3D = _cylinder(_body, lamp, 0.225, 0.12, chrome)
		bezel.rotation.x = PI / 2.0
		var lens: MeshInstance3D = _flat(_ball(_body, lamp + Vector3(0, 0, 0.05), Vector3(0.19, 0.19, 0.06), Color(1.0, 0.93, 0.7)))
		var glow := lens.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.84, 0.48)
		glow.emission_energy_multiplier = LAMP_GLOW
		lens.set_meta(&"headlamp", true)
		for k: int in 3:
			var x: float = (k - 1) * 0.08
			_flat(_box(_body, lamp + Vector3(x, 0, 0.108 - 0.09 * absf(x)), Vector3(0.008, 0.28 - 0.5 * absf(x), 0.006), Color(0.8, 0.68, 0.42)))
		_ball(_body, Vector3(side * 0.98, 0.56, 0.1), Vector3(0.08, 0.05, 0.05), Color(0.95, 0.5, 0.12))  # le clignotant
		# Les butoirs du pare-chocs.
		_box(_body, Vector3(side * 0.52, 0.42, 0.33), Vector3(0.08, 0.2, 0.07), chrome)
	# La calandre : des barrettes bien droites, et l'écusson de la marque.
	_flat(_box(_body, Vector3(0, 0.7, 0.155), Vector3(0.86, 0.26, 0.04), black))
	for i: int in 4:
		_flat(_box(_body, Vector3(0, 0.605 + i * 0.063, 0.18), Vector3(0.84, 0.022, 0.02), chrome))
	for side: float in [-1.0, 1.0]:
		_flat(_box(_body, Vector3(side * 0.43, 0.7, 0.18), Vector3(0.025, 0.28, 0.03), chrome))
	_flat(_ball(_body, Vector3(0, 0.93, 0.13), Vector3(0.07, 0.07, 0.03), chrome))
	# Le pare-chocs, un peu de travers, et la plaque.
	var bumper: MeshInstance3D = _limb(_body, Vector3(-1.16, 0.4, 0.25), Vector3(1.16, 0.43, 0.25), 0.075, chrome)
	bumper.mesh.surface_get_material(0).set("roughness", 0.3)
	_box(_body, Vector3(0, 0.4, 0.335), Vector3(0.62, 0.16, 0.02), CREAM)
	var plate := Label3D.new()
	plate.text = "TUT 38"
	plate.font = Style.title_font()
	plate.font_size = 40
	plate.pixel_size = 0.0031
	plate.modulate = DARK
	plate.outline_size = 0
	plate.position = Vector3(0, 0.4, 0.35)
	_body.add_child(plate)
	_limb(_body, Vector3(-0.7, 1.9, -1.1), Vector3(-0.95, 2.5, -1.35), 0.01, black)  # l'antenne
	for spot: Vector3 in [Vector3(-0.98, 0.92, -0.02), Vector3(1.3, 0.92, -0.3)]:  # un peu de rouille
		_flat(_ball(_body, spot, Vector3(0.09, 0.05, 0.04), Color(0.45, 0.23, 0.12)))


# --- Les bêtes de la serre -----------------------------------------------------------

## Vexé, des piquants plein le dos, une pomme plantée dessus.
func _build_hedgehog(parent: Node3D) -> void:
	_stuff = Stuff.FUR
	var fur := Color(0.5, 0.34, 0.23)
	var skin := Color(0.94, 0.8, 0.62)
	var head := Vector3(0, 1.2, 0.18)
	_lathe(parent, Vector3(0, 0, -0.05), [Vector2(0.56, -0.5), Vector2(0.64, 0.1), Vector2(0.58, 0.5), Vector2(0.42, 0.85), Vector2(0.28, 1.05)], 0.8, fur)
	_ball(parent, Vector3(0, 0.42, 0.3), Vector3(0.36, 0.5, 0.22), skin)
	for ring: int in 4:  # les piquants, en éventail derrière la tête
		for i: int in 13:
			var angle: float = -0.35 + (PI + 0.7) * i / 12.0 + 0.1 * (ring % 2)
			var way := Vector3(cos(angle), sin(angle), -0.5 * ring + 0.35).normalized()
			var foot: Vector3 = head + Vector3(0, 0.02, -0.12) + way * Vector3(0.46, 0.42, 0.4)
			var spike: MeshInstance3D = _cone(parent, foot + way * 0.14, 0.06, 0.4, Color(0.33, 0.21, 0.14) if ring % 2 else Color(0.68, 0.53, 0.37))
			spike.quaternion = Quaternion(Vector3.UP, way)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var out := Vector3(side, 0.25, -0.2).normalized()
			var spike: MeshInstance3D = _cone(parent, Vector3(side * 0.66, 0.2 + 0.2 * i, -0.1), 0.06, 0.34, Color(0.33, 0.21, 0.14))
			spike.quaternion = Quaternion(Vector3.UP, out)
		_ball(parent, head + Vector3(side * 0.38, 0.24, 0.02), Vector3(0.12, 0.13, 0.06), fur)
		_limb(parent, Vector3(side * 0.4, 0.6, 0.22), Vector3(side * 0.36, 0.14, 0.72), 0.1, fur)
		_ball(parent, Vector3(side * 0.36, 0.1, 0.8), Vector3(0.14, 0.09, 0.14), skin)
	_ball(parent, head, Vector3(0.46, 0.4, 0.38), fur)
	_ball(parent, head + Vector3(0, -0.06, 0.12), Vector3(0.4, 0.32, 0.32), skin)
	_ball(parent, head + Vector3(0, -0.1, 0.42), Vector3(0.17, 0.14, 0.22), skin)
	_stuff = Stuff.SKIN
	_ball(parent, head + Vector3(0, -0.06, 0.64), Vector3(0.085, 0.075, 0.07), DARK)
	_stuff = Stuff.FUR
	_eyes(parent, head + Vector3(0, 0.1, 0.34), 0.17, 0.105, Color(0.45, 0.28, 0.14), skin, 0.5)
	_animal_brows(parent, head + Vector3(0, 0.26, 0.4), 0.17, Color(0.33, 0.21, 0.14), 0.4)
	_beak_mouth(parent, head + Vector3(0, -0.27, 0.4), 0.1, -1.0, Color(0.4, 0.22, 0.16))
	_stuff = Stuff.SHELL
	_ball(parent, head + Vector3(-0.34, 0.62, -0.05), Vector3(0.17, 0.155, 0.17), Color(0.84, 0.24, 0.2))
	_limb(parent, head + Vector3(-0.34, 0.75, -0.05), head + Vector3(-0.3, 0.88, -0.05), 0.014, Color(0.35, 0.22, 0.14))
	_stuff = Stuff.LEAF
	_ball(parent, head + Vector3(-0.23, 0.84, -0.05), Vector3(0.09, 0.035, 0.05), Color(0.42, 0.66, 0.28))


## Rond, blasé, un nœud papillon et le regard de côté.
func _build_bird(parent: Node3D) -> void:
	_stuff = Stuff.FEATHER
	var blue := Color(0.3, 0.52, 0.72)
	var dark: Color = blue.darkened(0.3)
	var beak := Color(0.95, 0.65, 0.23)
	var head := Vector3(0, 1.3, 0.12)
	_lathe(parent, Vector3(0, 0, -0.05), [Vector2(0.4, -0.5), Vector2(0.6, 0.1), Vector2(0.64, 0.4), Vector2(0.54, 0.75), Vector2(0.42, 1.0), Vector2(0.36, 1.12)], 0.86, blue)
	_ball(parent, Vector3(0, 0.5, 0.3), Vector3(0.42, 0.52, 0.27), Color(0.95, 0.89, 0.72))
	for row: int in 3:
		for i: int in 3 - row % 2:
			_flat(_limb(parent, Vector3(-0.16 + 0.16 * i + 0.08 * (row % 2), 0.66 - 0.17 * row, 0.555), Vector3(-0.12 + 0.16 * i + 0.08 * (row % 2), 0.6 - 0.17 * row, 0.56), 0.012, Color(0.75, 0.62, 0.42)))
	_ball(parent, head, Vector3(0.47, 0.44, 0.42), blue)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:  # les ailes, posées sur la table comme des coudes
			var feather: MeshInstance3D = _ball(parent, Vector3(side * (0.62 + 0.05 * i), 0.62 - 0.13 * i, 0.08 + 0.16 * i), Vector3(0.12, 0.32 - 0.03 * i, 0.2), dark if i % 2 else blue)
			feather.rotation = Vector3(0.5, 0, side * 0.35)
		_ball(parent, head + Vector3(side * 0.27, -0.1, 0.3), Vector3(0.09, 0.06, 0.05), Color(0.95, 0.6, 0.55))
		_stuff = Stuff.CLOTH
		var bow: MeshInstance3D = _cone(parent, Vector3(side * 0.12, 0.96, 0.42), 0.1, 0.22, Color(0.8, 0.22, 0.25))
		_stuff = Stuff.FEATHER
		bow.rotation.z = side * PI / 2.0
	_stuff = Stuff.CLOTH
	_ball(parent, Vector3(0, 0.96, 0.44), Vector3.ONE * 0.06, Color(0.65, 0.15, 0.18))
	_stuff = Stuff.FEATHER
	for i: int in 3:  # la houppette
		var plume: MeshInstance3D = _ball(parent, head + Vector3((i - 1) * 0.1, 0.52 - 0.04 * absi(i - 1), -0.02), Vector3(0.05, 0.2, 0.05), dark)
		plume.rotation.z = (1 - i) * 0.5
	_eyes(parent, head + Vector3(0, 0.08, 0.31), 0.19, 0.14, Color(0.85, 0.6, 0.2), dark, 0.62)
	_stuff = Stuff.SHELL
	var top: MeshInstance3D = _cone(parent, head + Vector3(0, -0.08, 0.55), 0.13, 0.36, beak)
	top.rotation.x = PI / 2.0
	var jaw := Node3D.new()
	parent.add_child(jaw)
	_jaw = jaw
	var low: MeshInstance3D = _cone(jaw, head + Vector3(0, -0.15, 0.5), 0.1, 0.24, beak.darkened(0.2))
	low.rotation.x = PI / 2.0


## Elle sort de la table, casque de mineur sur la tête et lunettes en cul de bouteille.
func _build_mole() -> void:
	_stuff = Stuff.FUR
	var fur := Color(0.31, 0.27, 0.33)
	var pink := Color(0.92, 0.65, 0.62)
	var earth := Color(0.36, 0.23, 0.15)
	var head := Vector3(0, 1.2, 0.12)
	_lathe(_body, Vector3(0, 0, -0.04), [Vector2(0.62, -0.5), Vector2(0.64, 0.2), Vector2(0.6, 0.7), Vector2(0.52, 1.1), Vector2(0.36, 1.45), Vector2(0.12, 1.6)], 0.82, fur)
	_stuff = Stuff.EARTH
	for i: int in 11:  # la motte de terre qu'elle a soulevée
		var angle: float = PI * i / 10.0
		_ball(_body, Vector3(cos(angle) * 0.8, 0.04, 0.35 + sin(angle) * 0.42), Vector3(0.17 + 0.04 * (i % 3), 0.12 + 0.05 * (i % 2), 0.16), earth.lightened(0.05 * (i % 3)))
	_stuff = Stuff.FUR
	_stuff = Stuff.SKIN
	_ball(_body, head + Vector3(0, -0.12, 0.34), Vector3(0.29, 0.2, 0.24), pink)
	_ball(_body, head + Vector3(0, -0.03, 0.58), Vector3(0.12, 0.09, 0.08), Color(0.85, 0.36, 0.36))
	_stuff = Stuff.FUR
	_eyes(_body, head + Vector3(0, 0.14, 0.33), 0.2, 0.075, Color(0.2, 0.15, 0.18), fur, 0.2)
	for side: float in [-1.0, 1.0]:
		var glass := head + Vector3(side * 0.2, 0.14, 0.45)
		_stuff = Stuff.METAL
		_ring(_body, glass, 0.13, 0.18, Color(0.75, 0.58, 0.28)).rotation.x = PI / 2.0
		_stuff = Stuff.FUR
		_limb(_body, glass + Vector3(side * 0.16, 0, 0), head + Vector3(side * 0.5, 0.1, 0.0), 0.02, Color(0.75, 0.58, 0.28))
		for i: int in 3:
			_limb(_body, head + Vector3(side * 0.2, -0.12, 0.5), head + Vector3(side * 0.62, -0.2 + 0.09 * i, 0.44), 0.006, CREAM)
		_limb(_body, Vector3(side * 0.56, 0.72, 0.1), Vector3(side * 0.66, 0.2, 0.62), 0.13, fur)
		var paw := Vector3(side * 0.62, 0.12, 0.76)
		_stuff = Stuff.SKIN
		_ball(_body, paw, Vector3(0.2, 0.09, 0.17), pink)
		_stuff = Stuff.SHELL
		for i: int in 4:  # de grosses griffes
			var claw: MeshInstance3D = _cone(_body, paw + Vector3((i - 1.5) * 0.095, -0.01, 0.23), 0.036, 0.2, CREAM)
			claw.rotation.x = PI / 2.0
		_stuff = Stuff.FUR
	_stuff = Stuff.METAL
	_limb(_body, head + Vector3(-0.07, 0.14, 0.46), head + Vector3(0.07, 0.14, 0.46), 0.022, Color(0.75, 0.58, 0.28))
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	_flat(_ball(_jaw, head + Vector3(0, -0.29, 0.42), Vector3(0.13, 0.035, 0.05), Color(0.35, 0.12, 0.14)))
	for x: float in [-0.035, 0.035]:
		_flat(_box(_body, head + Vector3(x, -0.275, 0.51), Vector3(0.06, 0.09, 0.02), CREAM))
	var helmet := Color(0.95, 0.74, 0.22)
	_ball(_body, head + Vector3(0, 0.36, -0.02), Vector3(0.47, 0.32, 0.44), helmet)
	_ball(_body, head + Vector3(0, 0.33, 0.06), Vector3(0.56, 0.05, 0.54), helmet.darkened(0.12))
	_cylinder(_body, head + Vector3(0, 0.5, 0.38), 0.12, 0.12, STEEL).rotation.x = PI / 2.0
	var lamp: MeshInstance3D = _flat(_ball(_body, head + Vector3(0, 0.5, 0.44), Vector3(0.095, 0.095, 0.04), Color(1.0, 0.95, 0.7)))
	var glow := lamp.mesh.surface_get_material(0) as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.9, 0.55)
	glow.emission_energy_multiplier = 1.6


## La plante géante : une gueule en fleur, des lianes, des boutons qui regardent.
func _build_plant() -> void:
	_stuff = Stuff.LEAF
	var stem := Color(0.27, 0.47, 0.24)
	var petal := Color(0.76, 0.2, 0.34)
	var flesh := Color(0.42, 0.07, 0.15)
	var head := Vector3(0, 1.45, 0.05)
	_stuff = Stuff.EARTH
	_cylinder(_body, Vector3(0, -0.15, -0.35), 0.85, 0.5, Color(0.66, 0.33, 0.21))
	_ring(_body, Vector3(0, 0.1, -0.35), 0.78, 0.98, Color(0.74, 0.4, 0.26))
	var before := Vector3(0, 0.05, -0.35)
	_stuff = Stuff.LEAF
	for i: int in range(1, 7):  # le tronc tordu
		var t: float = i / 6.0
		var at := Vector3(0.16 * sin(t * 5.0), 0.05 + 1.2 * t, -0.35 + 0.18 * t)
		_limb(_body, before, at, 0.22 - 0.06 * t, stem)
		_ball(_body, at, Vector3.ONE * (0.225 - 0.06 * t), stem)
		before = at
	for i: int in 11:  # les pétales, en couronne
		var angle: float = TAU * i / 11.0 + 0.2
		var way := Vector3(cos(angle), sin(angle), 0)
		var leaf: MeshInstance3D = _ball(_body, head + way * 0.68 + Vector3(0, 0, -0.1 - 0.06 * (i % 2)), Vector3(0.2, 0.4, 0.07), petal if i % 2 else petal.lightened(0.14))
		leaf.rotation.z = angle - PI / 2.0
		_flat(_ball(_body, head + way * 0.72 + Vector3(0, 0, -0.02), Vector3(0.045, 0.045, 0.02), Color(0.98, 0.78, 0.6)))
	_ball(_body, head + Vector3(0, 0, -0.08), Vector3(0.56, 0.54, 0.3), petal.darkened(0.25))
	_flat(_ball(_body, head + Vector3(0, -0.1, 0.13), Vector3(0.4, 0.28, 0.13), flesh))
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	for i: int in 9:
		var t: float = (i - 4) / 4.0
		var up: MeshInstance3D = _cone(_body, head + Vector3(t * 0.36, 0.09 - 0.15 * t * t, 0.25 - 0.06 * t * t), 0.045, 0.17, CREAM)
		up.rotation.z = PI
		_cone(_jaw, head + Vector3(t * 0.31, -0.32 + 0.14 * t * t, 0.24 - 0.06 * t * t), 0.042, 0.15, CREAM)
	_ball(_jaw, head + Vector3(0.05, -0.24, 0.25), Vector3(0.14, 0.05, 0.13), Color(0.93, 0.48, 0.55))
	_eyes(_body, head + Vector3(0, 0.3, 0.2), 0.21, 0.12, Color(0.72, 0.8, 0.2), petal, 0.4)
	_animal_brows(_body, head + Vector3(0, 0.46, 0.27), 0.21, stem.darkened(0.3), 0.5)
	for side: float in [-1.0, 1.0]:
		# De grosses lianes rampent jusque sur la table ; à leur bout, un bouton-œil.
		var last := Vector3(side * 0.2, 0.25, -0.3)
		for i: int in range(1, 11):
			var t: float = i / 10.0
			var at := Vector3(side * (0.2 + 1.25 * sin(t * 1.9)), 0.25 + 0.85 * sin(t * PI) * (1.0 - 0.35 * t) - 0.12 * t, -0.3 + 1.05 * t)
			_limb(_body, last, at, 0.085 - 0.035 * t, stem.lightened(0.06 * (i % 2)))
			_ball(_body, at, Vector3.ONE * (0.09 - 0.035 * t), stem)
			if i % 3 == 1:
				var leaf: MeshInstance3D = _ball(_body, at + Vector3(side * 0.12, 0.1, 0), Vector3(0.15, 0.03, 0.08), Color(0.42, 0.66, 0.3))
				leaf.rotation.z = side * 0.6
			last = at
		_ball(_body, last + Vector3(0, 0.05, 0.05), Vector3.ONE * 0.12, Color(0.5, 0.66, 0.3))
		_flat(_ball(_body, last + Vector3(0, 0.08, 0.13), Vector3(0.075, 0.075, 0.05), CREAM))
		_flat(_ball(_body, last + Vector3(0, 0.08, 0.17), Vector3(0.03, 0.05, 0.02), DARK))


# --- Les oubliés de la chambre froide -------------------------------------------------

## Un poulet de rayon surgelés : ficelé, des manchettes en papier, une écharpe. Il a très froid.
func _build_chicken(parent: Node3D) -> void:
	_stuff = Stuff.SKIN
	var skin := Color(0.9, 0.73, 0.62)
	var cold := Color(0.62, 0.62, 0.72)
	var snow := Color(0.94, 0.98, 1.0)
	var ice := Color(0.7, 0.9, 1.0)
	var red := Color(0.72, 0.2, 0.19)
	var paper := Color(0.95, 0.92, 0.84)
	var head := Vector3(0, 1.42, 0.12)
	_lathe(parent, Vector3(0, 0, -0.08), [Vector2(0.44, -0.4), Vector2(0.7, 0.05), Vector2(0.74, 0.32), Vector2(0.66, 0.6), Vector2(0.48, 0.84), Vector2(0.29, 1.02), Vector2(0.2, 1.3)], 0.88, skin)
	_ball(parent, head, Vector3(0.35, 0.36, 0.32), skin)
	_ball(parent, head + Vector3(0, -0.1, 0.08), Vector3(0.31, 0.21, 0.25), skin)
	for side: float in [-1.0, 1.0]:
		_tint(head + Vector3(side * 0.19, -0.04, 0.2), Vector3(0.09, 0.07, 0.1), Color(0.78, 0.45, 0.45))
		_tint(Vector3(side * 0.42, 0.24, 0.45), Vector3(0.2, 0.2, 0.2), skin.lerp(cold, 0.6))
		# Les ailes, plaquées contre lui, la pointe bleue de froid.
		_taper(parent, Vector3(side * 0.52, 0.74, 0.02), Vector3(side * 0.86, 0.46, 0.14), 0.13, 0.12, skin)
		_taper(parent, Vector3(side * 0.86, 0.46, 0.14), Vector3(side * 0.6, 0.4, 0.5), 0.12, 0.08, skin)
		for i: int in 3:
			_taper(parent, Vector3(side * 0.62, 0.4, 0.48), Vector3(side * (0.36 + 0.05 * i), 0.47 - 0.09 * i, 0.58), 0.06, 0.028, skin.lerp(cold, 0.4))
		# Les pilons, posés devant lui.
		var knee := Vector3(side * 0.5, 0.17, 0.38)
		var bone := Vector3(side * 0.66, 0.13, 0.92)
		_ball(parent, knee, Vector3(0.25, 0.2, 0.28), skin)
		_taper(parent, knee, bone, 0.21, 0.07, skin)
		_stuff = Stuff.SHELL
		_taper(parent, bone, bone + Vector3(side * 0.03, 0, 0.12), 0.05, 0.045, paper)
		for x: float in [-0.035, 0.035]:
			_ball(parent, bone + Vector3(side * 0.035 + x, 0.01, 0.14), Vector3.ONE * 0.05, paper)
		_stuff = Stuff.NONE
		for i: int in 11:  # la manchette en papier
			var angle: float = TAU * i / 11.0
			var out := Vector3(cos(angle), sin(angle), 0)
			_taper(parent, bone + out * 0.065 + Vector3(0, 0, -0.03), bone + out * 0.15 + Vector3(0, 0, 0.07), 0.03, 0.022, paper if i % 2 == 0 else paper.darkened(0.12))
		_stuff = Stuff.SKIN
	for i: int in 5:  # la crête, toute molle
		_ball(parent, head + Vector3(0.012 * i * i, 0.39 - 0.012 * i * i, 0.17 - 0.09 * i), Vector3(0.04, 0.1 + 0.03 * (i % 2), 0.055), red)
	_eyes(parent, head + Vector3(0, 0.07, 0.23), 0.155, 0.15, Color(0.3, 0.5, 0.66), skin, 0.3)
	var beak := Color(0.93, 0.6, 0.2)
	_stuff = Stuff.SHELL
	_taper(parent, head + Vector3(0, -0.07, 0.25), head + Vector3(0, -0.13, 0.54), 0.12, 0.022, beak)
	var jaw := Node3D.new()
	parent.add_child(jaw)
	_jaw = jaw
	_taper(jaw, head + Vector3(0, -0.16, 0.22), head + Vector3(0, -0.2, 0.44), 0.09, 0.02, beak.darkened(0.22))
	_stuff = Stuff.SKIN
	for x: float in [-0.045, 0.045]:
		_ball(jaw, head + Vector3(x, -0.26, 0.27), Vector3(0.042, 0.085, 0.04), red)
	# L'écharpe : trois tours, et un pan qui pend.
	_stuff = Stuff.CLOTH
	var wool := Color(0.2, 0.36, 0.42)
	for i: int in 3:
		var coil: MeshInstance3D = _ring(parent, Vector3(0, 0.98 + 0.07 * i, -0.04), 0.2 - 0.02 * i, 0.4 - 0.03 * i, wool if i % 2 == 0 else Color(0.78, 0.7, 0.52))
		coil.rotation = Vector3(0.12, 0, 0.07 * (i - 1))
	for i: int in 5:
		_ball(parent, Vector3(-0.2 - 0.012 * i, 0.97 - 0.085 * i, 0.36 + 0.045 * i), Vector3(0.085, 0.055, 0.04), wool if i % 2 == 0 else Color(0.78, 0.7, 0.52))
	_stuff = Stuff.NONE
	for i: int in 3:  # la ficelle du boucher
		var twine: MeshInstance3D = _ring(parent, Vector3(0, 0.12 + 0.17 * i, -0.08), 0.715 + [0.0, 0.03, 0.0][i], 0.739 + [0.0, 0.03, 0.0][i], Color(0.86, 0.78, 0.6))
		twine.scale.z = 0.885
	# La neige du congélateur, et des stalactites.
	_stuff = Stuff.SNOW
	_ball(parent, head + Vector3(-0.08, 0.32, -0.06), Vector3(0.24, 0.1, 0.22), snow)
	for side: float in [-1.0, 1.0]:
		_ball(parent, Vector3(side * 0.47, 0.86, -0.06), Vector3(0.2, 0.075, 0.22), snow)
	_stuff = Stuff.NONE
	for spot: Vector3 in [Vector3(-0.9, 0.31, 0.16), Vector3(-0.8, 0.29, 0.26), Vector3(0.9, 0.31, 0.16), Vector3(0.0, 1.21, 0.64)]:
		_taper(parent, spot + Vector3(0, 0.06, 0), spot - Vector3(0, 0.1, 0), 0.026, 0.003, ice)
	# L'étiquette du rayon, pendue à l'aile.
	_limb(parent, Vector3(0.84, 0.46, 0.27), Vector3(0.9, 0.36, 0.4), 0.008, Color(0.86, 0.78, 0.6))
	var tag := Node3D.new()
	tag.position = Vector3(0.93, 0.24, 0.42)
	tag.rotation = Vector3(-0.15, 0.3, -0.3)
	parent.add_child(tag)
	_box(tag, Vector3.ZERO, Vector3(0.24, 0.3, 0.015), Color(0.98, 0.82, 0.3))
	_flat(_box(tag, Vector3(0, 0.05, 0.01), Vector3(0.17, 0.09, 0.008), red))
	for i: int in 2:
		_flat(_box(tag, Vector3(-0.02 * i, -0.04 - 0.05 * i, 0.01), Vector3(0.16 - 0.04 * i, 0.016, 0.008), DARK))


## Digne, les pinces attachées par des élastiques, une serviette autour du cou.
func _build_lobster() -> void:
	_stuff = Stuff.SHELL
	var red := Color(0.84, 0.27, 0.22)
	var dark: Color = red.darkened(0.28)
	var head := Vector3(0, 1.28, 0.1)
	_lathe(_body, Vector3(0, 0, -0.05), [Vector2(0.42, -0.5), Vector2(0.5, 0.1), Vector2(0.52, 0.5), Vector2(0.47, 0.9), Vector2(0.42, 1.25), Vector2(0.3, 1.55), Vector2(0.08, 1.7)], 0.85, red)
	for i: int in 4:  # les anneaux du ventre
		_ring(_body, Vector3(0, 0.06 + 0.2 * i, -0.05), 0.42, 0.56, dark if i % 2 == 0 else red).scale = Vector3(1, 1, 0.88)
	for side: float in [-1.0, 1.0]:
		_limb(_body, head + Vector3(side * 0.15, 0.2, 0.22), head + Vector3(side * 0.24, 0.44, 0.32), 0.045, red)
		var before: Vector3 = head + Vector3(side * 0.1, 0.32, 0.2)
		for i: int in 7:  # les antennes
			var t: float = (i + 1) / 7.0
			var at: Vector3 = head + Vector3(side * (0.1 + 0.95 * t), 0.32 + 0.75 * sin(t * 2.3), 0.2 + 0.1 * t)
			_limb(_body, before, at, 0.018 - 0.0015 * i, dark)
			before = at
		for i: int in 3:  # les petites pattes
			_limb(_body, Vector3(side * 0.45, 0.62 - 0.17 * i, 0.12), Vector3(side * (0.72 - 0.05 * i), 0.4 - 0.13 * i, 0.38), 0.03, dark)
		_limb(_body, Vector3(side * 0.44, 0.85, 0.08), Vector3(side * 0.92, 0.6, 0.2), 0.095, red)
		_ball(_body, Vector3(side * 0.92, 0.6, 0.2), Vector3.ONE * 0.11, dark)
		_limb(_body, Vector3(side * 0.92, 0.6, 0.2), Vector3(side * 0.82, 0.22, 0.55), 0.1, red)
		# Une grosse pince posée sur la table, fermée par un élastique bleu.
		var claw := Vector3(side * 0.72, 0.17, 0.76)
		var top: MeshInstance3D = _ball(_body, claw + Vector3(side * 0.08, 0.02, 0.05), Vector3(0.19, 0.15, 0.32), red)
		top.rotation.y = side * -0.25
		var thumb: MeshInstance3D = _ball(_body, claw + Vector3(-side * 0.16, -0.02, 0.08), Vector3(0.1, 0.1, 0.24), red.lightened(0.08))
		thumb.rotation.y = side * 0.22
		for i: int in 3:
			_ball(_body, claw + Vector3(-side * 0.07, 0.04, 0.08 + 0.09 * i), Vector3.ONE * 0.026, CREAM)
		_ring(_body, claw + Vector3(-side * 0.02, 0.0, 0.1), 0.2, 0.25, Color(0.35, 0.62, 0.85)).rotation.x = PI / 2.0
	_eyes(_body, head + Vector3(0, 0.48, 0.32), 0.24, 0.13, Color(0.2, 0.35, 0.5), red, 0.45)
	_animal_brows(_body, head + Vector3(0, 0.66, 0.38), 0.24, dark.darkened(0.3), 0.25)
	for side: float in [-1.0, 1.0]:  # une moustache très soignée
		var whisker: MeshInstance3D = _ball(_body, head + Vector3(side * 0.13, 0.12, 0.4), Vector3(0.15, 0.04, 0.05), dark.darkened(0.35))
		whisker.rotation.z = side * 0.3
	_beak_mouth(_body, head + Vector3(0, 0.0, 0.42), 0.12, -1.0, dark.darkened(0.55))
	_stuff = Stuff.CLOTH
	var napkin := Color(0.97, 0.97, 0.94)
	_ring(_body, Vector3(0, 0.98, -0.03), 0.38, 0.52, napkin).scale = Vector3(1, 1, 0.88)
	for i: int in 3:
		_ball(_body, Vector3((i - 1) * 0.14, 0.76 - 0.06 * (1 - absi(i - 1)), 0.42), Vector3(0.13, 0.22, 0.04), napkin)
	_flat(_ball(_body, Vector3(0.09, 0.72, 0.465), Vector3(0.035, 0.03, 0.01), Color(0.95, 0.75, 0.3)))


## Un œuf dans son coquetier, un petit bonnet de laine, une fêlure qui s'agrandit.
func _build_egg(parent: Node3D) -> void:
	_stuff = Stuff.METAL
	var shell := Color(0.98, 0.92, 0.82)
	var wool := Color(0.45, 0.62, 0.86)
	var head := Vector3(0, 0.98, 0.1)
	_lathe(parent, Vector3(0, -0.02, 0.05), [Vector2(0.42, 0.0), Vector2(0.18, 0.1), Vector2(0.2, 0.18), Vector2(0.56, 0.42), Vector2(0.62, 0.58)], 1.0, Color(0.55, 0.5, 0.64))
	_ring(parent, Vector3(0, 0.56, 0.05), 0.56, 0.66, Color(0.68, 0.63, 0.77))
	_stuff = Stuff.SHELL
	_lathe(parent, Vector3(0, 0, 0.05), [Vector2(0.3, 0.3), Vector2(0.56, 0.55), Vector2(0.62, 0.85), Vector2(0.56, 1.2), Vector2(0.4, 1.5), Vector2(0.2, 1.66), Vector2(0.02, 1.7)], 0.95, shell)
	for spot: Vector3 in [Vector3(0.36, 0.78, 0.5), Vector3(-0.42, 0.95, 0.44), Vector3(0.3, 1.25, 0.46), Vector3(-0.2, 0.68, 0.6)]:
		_flat(_ball(parent, spot, Vector3(0.05, 0.04, 0.02), Color(0.86, 0.72, 0.55)))
	_eyes(parent, head + Vector3(0, 0.12, 0.47), 0.2, 0.14, Color(0.5, 0.4, 0.65), shell, 0.0)
	_animal_brows(parent, head + Vector3(0, 0.34, 0.47), 0.2, Color(0.6, 0.47, 0.34), -0.3)
	_beak_mouth(parent, head + Vector3(0, -0.14, 0.58), 0.07, -1.0, Color(0.5, 0.2, 0.2))
	var crack: Array[Vector3] = [Vector3(0.52, 1.2, 0.27), Vector3(0.44, 1.08, 0.42), Vector3(0.52, 0.98, 0.36), Vector3(0.44, 0.86, 0.48), Vector3(0.5, 0.74, 0.4)]
	for i: int in 4:
		_flat(_limb(parent, crack[i], crack[i + 1], 0.011, DARK))
	_stuff = Stuff.FUR
	_ball(parent, Vector3(0, 1.55, 0.05), Vector3(0.43, 0.3, 0.42), wool)
	_ring(parent, Vector3(0, 1.45, 0.05), 0.34, 0.5, wool.lightened(0.25))
	_ball(parent, Vector3(0.05, 1.9, 0.05), Vector3.ONE * 0.12, CREAM)


## Le bonhomme de neige : immense, le chapeau trop petit, il lui manque un bouton.
func _build_snowman() -> void:
	_stuff = Stuff.SNOW
	var snow := Color(0.93, 0.96, 1.0)
	var shade := Color(0.78, 0.86, 0.95)
	var coal := Color(0.09, 0.09, 0.12)
	var bark := Color(0.35, 0.24, 0.17)
	var head := Vector3(0, 1.78, 0.02)
	_ball(_body, Vector3(0, -0.15, -0.3), Vector3(1.25, 0.95, 1.0), shade)
	_ball(_body, Vector3(0, 0.82, -0.2), Vector3(0.88, 0.75, 0.74), snow)
	_ball(_body, head, Vector3(0.58, 0.55, 0.52), snow)
	for i: int in 9:  # la neige mal tassée
		var angle: float = i * 2.1
		_ball(_body, Vector3(0.75 * cos(angle), 0.75 + 0.45 * sin(angle), 0.18 + 0.05 * (i % 3)), Vector3(0.16, 0.1, 0.12), snow.darkened(0.04 * (i % 2)))
	_stuff = Stuff.EARTH
	# Des yeux de charbon, avec quelque chose qui brille tout au fond.
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.21, 0.12, 0.44), Vector3(0.125, 0.14, 0.09), coal)
		var spark: MeshInstance3D = _flat(_ball(_body, head + Vector3(side * 0.2, 0.12, 0.53), Vector3(0.035, 0.035, 0.015), Color(0.55, 0.9, 1.0)))
		var glow := spark.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(0.45, 0.85, 1.0)
		glow.emission_energy_multiplier = 2.2
		_stuff = Stuff.WOOD
		_limb(_body, head + Vector3(side * 0.08, 0.27, 0.47), head + Vector3(side * 0.38, 0.38, 0.36), 0.03, bark)
		_stuff = Stuff.EARTH
		var lid: MeshInstance3D = _ball(_body, head + Vector3(side * 0.21, 0.12, 0.47), Vector3(0.14, 0.155, 0.1), snow)
		lid.visible = false
		_lids.append(lid)
	_stuff = Stuff.SKIN
	var nose: MeshInstance3D = _cone(_body, head + Vector3(0.03, -0.03, 0.75), 0.095, 0.55, Color(0.93, 0.5, 0.17))
	nose.rotation = Vector3(PI / 2.0 + 0.08, 0, 0)
	for i: int in 3:
		_ring(_body, head + Vector3(0.03, -0.03, 0.58 + 0.09 * i), 0.075 - 0.015 * i, 0.09 - 0.015 * i, Color(0.78, 0.38, 0.12)).rotation.x = PI / 2.0
	_stuff = Stuff.EARTH
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	for i: int in 9:  # un sourire de cailloux, trop large
		var t: float = (i - 4) / 4.0
		_ball(_jaw, head + Vector3(t * 0.4, -0.27 + 0.2 * t * t, 0.475 - 0.16 * t * t), Vector3(0.042, 0.046, 0.035), coal)
	_stuff = Stuff.FUR
	var scarf := Color(0.72, 0.17, 0.2)
	_ring(_body, Vector3(0, 1.33, -0.08), 0.4, 0.66, scarf).scale = Vector3(1, 1.1, 0.95)
	for i: int in 4:
		var stripe: MeshInstance3D = _box(_body, Vector3(-0.38 - 0.02 * i, 1.12 - 0.17 * i, 0.5 + 0.02 * i), Vector3(0.24, 0.17, 0.06), scarf if i % 2 == 0 else CREAM)
		stripe.rotation = Vector3(-0.12, -0.2, -0.1)
	_stuff = Stuff.EARTH
	for y: float in [1.02, 0.52]:  # le bouton du milieu est tombé
		_ball(_body, Vector3(0, y, 0.5 if y > 0.9 else 0.47), Vector3(0.075, 0.075, 0.05), coal)
	_flat(_ball(_body, Vector3(0, 0.77, 0.535), Vector3(0.05, 0.05, 0.02), shade))
	_ball(_body, Vector3(0.3, 0.05, 0.86), Vector3(0.08, 0.035, 0.08), coal)  # il est là, sur la table
	_stuff = Stuff.WOOD
	for side: float in [-1.0, 1.0]:  # des branches, avec de vrais doigts
		var elbow := Vector3(side * 1.25, 0.72, 0.05)
		var hand := Vector3(side * 0.92, 0.14, 0.72)
		_limb(_body, Vector3(side * 0.72, 1.0, -0.1), elbow, 0.055, bark)
		_ball(_body, elbow, Vector3.ONE * 0.06, bark)
		_limb(_body, elbow, hand, 0.045, bark)
		_limb(_body, elbow, elbow + Vector3(side * 0.2, 0.2, 0.02), 0.025, bark)
		for i: int in 4:
			_limb(_body, hand, hand + Vector3(side * (0.09 - 0.11 * i), -0.05, 0.2 - 0.02 * absi(i - 1)), 0.024, bark)
	_stuff = Stuff.FELT
	_cylinder(_body, head + Vector3(0.1, 0.47, -0.02), 0.44, 0.045, coal).rotation.z = -0.16
	_cylinder(_body, head + Vector3(0.15, 0.7, -0.02), 0.28, 0.44, coal).rotation.z = -0.16
	_cylinder(_body, head + Vector3(0.115, 0.55, -0.02), 0.29, 0.1, scarf).rotation.z = -0.16
	_stuff = Stuff.SNOW
	_ball(_body, head + Vector3(0.19, 0.93, -0.02), Vector3(0.24, 0.06, 0.24), snow)


# --- Les objets du grenier -----------------------------------------------------------

## Un soldat de plomb grandeur nature : shako, baudriers, peinture écaillée jusqu'au métal.
func _dress_soldier(head: Vector3, size: float, hair: Color) -> void:
	var gold := Color(0.62, 0.47, 0.2)
	var black := Color(0.075, 0.07, 0.085)
	_stuff = Stuff.HAIR
	_ball(_body, head + Vector3(0, 0.03, -0.12), Vector3(0.275, 0.2, 0.22), hair)
	for side: float in [-1.0, 1.0]:  # des favoris et une moustache cirée
		_lock([head + Vector3(side * 0.24, 0.12, 0.08), head + Vector3(side * 0.24, -0.06, 0.12), head + Vector3(side * 0.19, -0.18, 0.16)], 0.035, 0.012, hair)
		for i: int in 3:
			_lock([head + Vector3(side * 0.01, -0.155 - 0.006 * i, 0.292), head + Vector3(side * 0.08, -0.175 - 0.006 * i, 0.285), head + Vector3(side * 0.15, -0.16 + 0.004 * i, 0.235), head + Vector3(side * 0.19, -0.12, 0.215)], 0.015, 0.003, hair)
	_brows(head, hair, 0.35, 0.006)
	_stuff = Stuff.METAL
	_lathe(_body, head + Vector3(0, 0.18, -0.03), [Vector2(0.29, 0.0), Vector2(0.275, 0.16), Vector2(0.29, 0.4), Vector2(0.325, 0.56), Vector2(0.28, 0.6), Vector2(0.02, 0.61)], 1.05, black)
	_ring(_body, head + Vector3(0, 0.21, -0.03), 0.275, 0.31, gold).scale.z = 1.05
	_ring(_body, head + Vector3(0, 0.74, -0.03), 0.3, 0.34, gold).scale.z = 1.05
	_ball(_body, head + Vector3(0, 0.185, 0.27), Vector3(0.21, 0.016, 0.14), black)
	_ball(_body, head + Vector3(0, 0.46, 0.268), Vector3(0.085, 0.105, 0.025), gold)
	for i: int in 8:
		var a: float = i * PI / 4.0
		_ball(_body, head + Vector3(cos(a) * 0.075, 0.46 + sin(a) * 0.09, 0.275), Vector3.ONE * 0.022, gold)
	_stuff = Stuff.FEATHER
	for i: int in 9:  # le plumet
		var a: float = i * 2.4
		_lock_plume([head + Vector3(0, 0.76, 0.17), head + Vector3(cos(a) * 0.04, 0.92, 0.17 + sin(a) * 0.03), head + Vector3(cos(a) * 0.07, 1.06 - 0.01 * i, 0.19 + sin(a) * 0.05)], Color(0.45, 0.1, 0.09))
	_stuff = Stuff.METAL
	for side: float in [-1.0, 1.0]:
		_ball(_body, Vector3(side * 0.43, 1.0, -0.05) * size, Vector3(0.17, 0.035, 0.15), gold)
		for i: int in 11:
			var a: float = -0.4 + (PI + 0.8) * i / 10.0
			_limb(_body, Vector3(side * 0.43 + side * 0.16 * sin(a), 0.995, -0.05 + 0.145 * cos(a)) * size, Vector3(side * 0.43 + side * 0.185 * sin(a), 0.9, -0.05 + 0.165 * cos(a)) * size, 0.013, gold)
		_lock_strap([Vector3(side * 0.33, 0.98, 0.09) * size, Vector3(side * 0.18, 0.76, 0.27) * size, Vector3(-side * 0.02, 0.52, 0.31) * size, Vector3(-side * 0.28, 0.28, 0.27) * size], Color(0.68, 0.62, 0.5))
	_ball(_body, Vector3(0, 0.54, 0.33) * size, Vector3(0.07, 0.07, 0.022), gold)
	for i: int in 26:  # le plomb dessous
		var a: float = i * 2.4
		_tint(Vector3(0.38 * sin(a), 0.15 + 0.032 * i, 0.27), Vector3(0.02 + 0.014 * (i % 3), 0.014 + 0.01 * (i % 2), 0.1), Color(0.36, 0.38, 0.4))
	for spot: Vector3 in [Vector3(0.15, 0.13, 0.24), Vector3(-0.17, -0.08, 0.2), Vector3(0.09, -0.29, 0.2)]:
		for i: int in 3:
			_tint(head + spot + Vector3(0.014 * i, 0.012 * (i % 2), 0), Vector3(0.018, 0.012, 0.04), Color(0.4, 0.42, 0.44))
	# Le fusil, serré contre son épaule, la crosse sur la table.
	_stuff = Stuff.NONE
	var walnut := Color(0.33, 0.2, 0.12)
	_held(_box(_body, Vector3(0, -0.21, -0.01), Vector3(0.075, 0.2, 0.13), walnut), Vector3(0.12, 0, 0))
	var stock: MeshInstance3D = _held(_cylinder(_body, Vector3(0, 0.2, 0), 0.047, 0.68, walnut))
	(stock.mesh as CylinderMesh).top_radius = 0.034
	_held(_cylinder(_body, Vector3(0, 0.86, 0.008), 0.019, 0.7, STEEL.darkened(0.45)))
	for high: float in [0.42, 0.56, 0.86]:
		_held(_cylinder(_body, Vector3(0, high, 0.004), 0.041 if high < 0.8 else 0.026, 0.035, gold))


func _lock_plume(points: Array, color: Color) -> void:
	_taper(_body, points[0], points[1], 0.028, 0.045, color)
	_taper(_body, points[1], points[2], 0.045, 0.006, color)


func _lock_strap(points: Array, color: Color) -> void:
	for i: int in points.size() - 1:
		_limb(_body, points[i], points[i + 1], 0.034, color)


## Une naine de jardin en plâtre peint : son sourire ne bouge pas. Et le sécateur.
func _dress_gnome(head: Vector3, size: float, hair: Color) -> void:
	var red := Color(0.5, 0.14, 0.11)
	_scalp(head, hair, 1.0, 0.8)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			_lock([head + Vector3(side * 0.01, 0.27 - 0.01 * i, 0.215), head + Vector3(side * (0.12 + 0.01 * i), 0.22 - 0.03 * i, 0.235), head + Vector3(side * 0.24, 0.05 - 0.03 * i, 0.1)], 0.026, 0.02, hair.lightened(0.05 * (i % 2)))
		for i: int in 14:  # les nattes : deux brins qui se croisent
			var t: float = i / 13.0
			var way: float = 1.0 if i % 2 else -1.0
			_ball(_body, head + Vector3(side * (0.27 + 0.03 * sin(t * 3.0)) + way * 0.02, -0.06 - 0.44 * t, 0.06 + 0.12 * t), Vector3(0.045, 0.036, 0.042) * (1.0 - 0.35 * t), hair.lightened(0.05 * (i % 2))).rotation.z = way * 0.6
		_lock([head + Vector3(side * 0.27, -0.51, 0.18), head + Vector3(side * 0.275, -0.6, 0.2)], 0.032, 0.006, hair)
	_brows(head, hair, 0.3, 0.004)
	_stuff = Stuff.FELT
	var tip: Array = [head + Vector3(0, 0.2, -0.05), head + Vector3(0.0, 0.46, -0.07), head + Vector3(0.03, 0.72, -0.1), head + Vector3(0.1, 0.94, -0.13), head + Vector3(0.21, 1.06, -0.13)]
	for i: int in 4:  # un bonnet qui a pris la pluie
		_taper(_body, tip[i], tip[i + 1], [0.285, 0.23, 0.15, 0.075][i], [0.23, 0.15, 0.075, 0.03][i], red)
	_ring(_body, head + Vector3(0, 0.2, -0.04), 0.255, 0.33, red.darkened(0.25))
	for i: int in 3:
		_groove(head + Vector3(-0.2 + 0.05 * i, 0.4 + 0.14 * i, 0.1 - 0.05 * i), head + Vector3(0.18 - 0.03 * i, 0.44 + 0.14 * i, 0.06 - 0.05 * i), 0.014)
	var cracks: Array[Vector3] = [Vector3(-0.2, 0.19, 0.16), Vector3(-0.165, 0.09, 0.235), Vector3(-0.2, 0.02, 0.2), Vector3(-0.15, -0.08, 0.235), Vector3(-0.175, -0.17, 0.2), Vector3(-0.12, -0.26, 0.2)]
	for i: int in 5:  # une fêlure lui traverse le visage
		_groove(head + cracks[i], head + cracks[i + 1], 0.005)
		_tint(head + cracks[i].lerp(cracks[i + 1], 0.5), Vector3(0.012, 0.055, 0.05), Color(0.2, 0.17, 0.16))
	for i: int in 18:  # la mousse qui gagne
		var a: float = i * 2.4
		_tint(Vector3(0.4 * sin(a), 0.08 + 0.028 * i, 0.24), Vector3(0.05, 0.035, 0.12), Color(0.2, 0.25, 0.12))
	_stuff = Stuff.LEATHER
	_ring(_body, Vector3(0, 0.36 * size, -0.05), 0.35, 0.41, Color(0.2, 0.12, 0.08)).scale = Vector3(1.0, 1.6, 0.72)
	_stuff = Stuff.METAL
	_ball(_body, Vector3(0, 0.36 * size, 0.245), Vector3(0.06, 0.05, 0.014), Color(0.55, 0.42, 0.2))
	# Le sécateur, ouvert, dans la main droite ; la fleur en plastique est couchée à côté.
	_stuff = Stuff.NONE
	for side: float in [-1.0, 1.0]:
		_held(_cylinder(_body, Vector3(side * 0.022, -0.04, 0), 0.018, 0.26, Color(0.4, 0.12, 0.1)), Vector3(0, 0, side * 0.1))
		_held(_ball(_body, Vector3(side * 0.045, 0.24, 0), Vector3(0.034, 0.15, 0.012), STEEL.darkened(0.2)), Vector3(0, 0, -side * 0.28))
	_held(_cylinder(_body, Vector3(0, 0.115, 0), 0.032, 0.05, STEEL.darkened(0.4)), Vector3(PI / 2.0, 0, 0))
	_stuff = Stuff.LEAF
	_limb(_body, Vector3(-0.15, 0.03, 0.95), Vector3(-0.62, 0.04, 1.05), 0.012, Color(0.2, 0.32, 0.16))
	for i: int in 7:
		var angle: float = TAU * i / 7.0
		_ball(_body, Vector3(-0.7 + 0.07 * cos(angle), 0.045, 1.07 + 0.07 * sin(angle)), Vector3(0.045, 0.012, 0.03), Color(0.72, 0.68, 0.58)).rotation.y = -angle
	_ball(_body, Vector3(-0.7, 0.055, 1.07), Vector3(0.035, 0.02, 0.035), Color(0.6, 0.45, 0.15))


## La toupie : en équilibre sur sa pointe, l'œil qui tourne un peu.
func _build_top(parent: Node3D) -> void:
	var red := Color(0.85, 0.28, 0.24)
	var yellow := Color(0.97, 0.78, 0.27)
	var blue := Color(0.29, 0.52, 0.77)
	var at := Vector3(0, 0.02, 0.05)
	var bands: Array = [[[Vector2(0.03, 0.0), Vector2(0.16, 0.26)], STEEL], [[Vector2(0.16, 0.26), Vector2(0.44, 0.58)], red], [[Vector2(0.44, 0.58), Vector2(0.64, 0.84)], blue],
		[[Vector2(0.64, 0.84), Vector2(0.75, 1.1), Vector2(0.74, 1.3)], yellow], [[Vector2(0.74, 1.3), Vector2(0.62, 1.5), Vector2(0.4, 1.64)], red], [[Vector2(0.4, 1.64), Vector2(0.16, 1.72), Vector2(0.07, 1.74)], blue]]
	for band: Array in bands:
		var profile: Array[Vector2] = []
		profile.assign(band[0])
		_lathe(parent, at, profile, 1.0, band[1])
	for spot: Vector2 in [Vector2(0.65, 0.84), Vector2(0.75, 1.3)]:
		_ring(parent, at + Vector3(0, spot.y, 0), spot.x - 0.035, spot.x + 0.02, CREAM)
	_limb(parent, at + Vector3(0, 1.72, 0), at + Vector3(0, 2.02, 0), 0.055, yellow)
	_ball(parent, at + Vector3(0, 2.06, 0), Vector3.ONE * 0.1, red)
	var face := Vector3(0, 1.15, 0.7)
	_eyes(parent, face, 0.23, 0.155, Color(0.35, 0.6, 0.4), yellow, 0.0)
	_animal_brows(parent, face + Vector3(0, 0.26, -0.03), 0.22, DARK, -0.35)
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	_flat(_ball(_jaw, face + Vector3(0, -0.24, 0.02), Vector3(0.12, 0.07, 0.03), Color(0.45, 0.12, 0.14)))
	_flat(_ball(_jaw, face + Vector3(0, -0.28, 0.035), Vector3(0.07, 0.03, 0.02), Color(0.95, 0.5, 0.5)))
	for i: int in 3:  # le mouvement, dessiné autour de la pointe
		_flat(_ring(parent, at + Vector3(0, 0.03 + 0.09 * i, 0), 0.3 + 0.11 * i, 0.315 + 0.11 * i, Color(1.0, 0.97, 0.88)))


## Un ancêtre dans son cadre doré. Ses mains dépassent de la toile.
func _build_portrait() -> void:
	var gold := Color(0.85, 0.65, 0.26)
	var skin := Color(0.93, 0.78, 0.65)
	var silver := Color(0.86, 0.84, 0.8)
	var suit := Color(0.17, 0.17, 0.24)
	var middle := Vector3(0, 0.98, -0.12)
	_box(_body, middle + Vector3(0, 0, -0.06), Vector3(1.5, 1.96, 0.06), Color(0.3, 0.42, 0.35))
	_stuff = Stuff.METAL
	for side: float in [-1.0, 1.0]:
		_box(_body, middle + Vector3(side * 0.8, 0, 0), Vector3(0.2, 2.2, 0.18), gold)
		_box(_body, middle + Vector3(0, side * 1.02, 0), Vector3(1.8, 0.2, 0.18), gold)
		_box(_body, middle + Vector3(side * 0.7, 0, 0.06), Vector3(0.05, 1.9, 0.1), gold.darkened(0.3))
		_box(_body, middle + Vector3(0, side * 0.92, 0.06), Vector3(1.44, 0.05, 0.1), gold.darkened(0.3))
		for up: float in [-1.0, 1.0]:  # les moulures des coins
			var corner := middle + Vector3(side * 0.82, up * 1.04, 0.1)
			_ball(_body, corner, Vector3(0.17, 0.17, 0.08), gold.lightened(0.12))
			_ball(_body, corner + Vector3(-side * 0.2, 0, 0), Vector3(0.1, 0.09, 0.06), gold)
			_ball(_body, corner + Vector3(0, -up * 0.2, 0), Vector3(0.09, 0.1, 0.06), gold)
	_ball(_body, middle + Vector3(0, 1.17, 0.05), Vector3(0.24, 0.13, 0.08), gold.lightened(0.12))
	_stuff = Stuff.CLOTH
	_ball(_body, middle + Vector3(0, -0.62, 0.02), Vector3(0.6, 0.38, 0.1), suit)
	var collar: MeshInstance3D = _cone(_body, middle + Vector3(0, -0.42, 0.1), 0.2, 0.34, CREAM)
	collar.rotation.x = PI
	collar.scale.z = 0.25
	for side: float in [-1.0, 1.0]:
		_ball(_body, middle + Vector3(side * 0.09, -0.36, 0.15), Vector3(0.09, 0.06, 0.04), Color(0.55, 0.16, 0.22))
	var head := middle + Vector3(0, 0.2, 0.02)
	var bust := Node3D.new()
	bust.position = middle + Vector3(0, 0.2, -0.02)
	bust.scale = Vector3(1.3, 1.3, 0.75)
	bust.set_meta(&"bust", true)
	_body.add_child(bust)
	var canvas: Node3D = _body
	_body = bust
	_stuff = Stuff.SKIN
	_head(Vector3.ZERO, skin, 0.85, 0.94, 0.05, Color(0.35, 0.45, 0.4), 0.45, -0.7, false)
	_scalp(Vector3.ZERO, silver, 1.0, 0.8)
	for side: float in [-1.0, 1.0]:
		for i: int in 6:  # des favoris et une moustache
			_lock([Vector3(side * 0.25, 0.1 - 0.03 * i, 0.09), Vector3(side * (0.28 + 0.008 * i), -0.08 - 0.03 * i, 0.13), Vector3(side * 0.22, -0.24 - 0.02 * i, 0.13)], 0.03, 0.006, silver.darkened(0.06 * (i % 3)))
		for i: int in 3:
			_lock([Vector3(side * 0.01, -0.155 - 0.007 * i, 0.292), Vector3(side * 0.08, -0.18 - 0.01 * i, 0.275), Vector3(side * 0.16, -0.2 - 0.014 * i, 0.2)], 0.017, 0.004, silver)
	_brows(Vector3.ZERO, silver, 0.1, 0.009)
	_body = canvas
	_jaw_line = 0.0
	_stuff = Stuff.METAL
	_ring(_body, head + Vector3(0.13, 0.02, 0.27), 0.085, 0.1, gold).rotation.x = PI / 2.0  # le monocle
	_stuff = Stuff.CLOTH
	for side: float in [-1.0, 1.0]:  # il a passé les bras par-dessus le cadre
		_limb(_body, middle + Vector3(side * 0.5, -0.6, 0.1), Vector3(side * 0.62, 0.3, 0.5), 0.12, suit)
		_limb(_body, Vector3(side * 0.62, 0.3, 0.5), Vector3(side * 0.48, 0.1, 0.8), 0.1, suit)
		_ball(_body, Vector3(side * 0.47, 0.1, 0.8), Vector3(0.12, 0.08, 0.06), CREAM)
		_stuff = Stuff.SKIN
		_ball(_body, Vector3(side * 0.45, 0.08, 0.89), Vector3(0.1, 0.065, 0.1), skin)
		for i: int in 4:
			_limb(_body, Vector3(side * 0.45 + (i - 1.5) * 0.05, 0.07, 0.94), Vector3(side * 0.45 + (i - 1.5) * 0.058, 0.04, 1.07 - 0.02 * absf(i - 1.5)), 0.026, skin)
	_box(_body, Vector3(0, 0.0, 0.02), Vector3(0.5, 0.12, 0.04), gold.lightened(0.2))


## Le grand miroir : trop haut pour la pièce. Il regarde, et ce qu'on voit dedans n'est pas
## tout à fait ce qu'il y a devant.
func _build_mirror() -> void:
	var gold := Color(0.72, 0.54, 0.24)
	var glass := Color(0.5, 0.6, 0.72)
	var middle := Vector3(0, 1.28, -0.35)
	_keep(_ball(_body, middle, Vector3(1.02, 1.36, 0.07), glass))
	for i: int in 3:  # la profondeur : plus on regarde, plus c'est sombre
		_flat(_ball(_body, middle + Vector3(0, -0.04 * i, 0.03 + 0.012 * i), Vector3(0.88 - 0.2 * i, 1.2 - 0.24 * i, 0.055), glass.darkened(0.25 + 0.2 * i)))
	_stuff = Stuff.METAL
	for size: Array in [[0.98, 0.17, gold, 0.0], [0.9, 0.05, gold.darkened(0.35), 0.06]]:
		var rim: MeshInstance3D = _ring(_body, middle + Vector3(0, 0, size[3]), size[0], size[0] + size[1], size[2])
		rim.rotation.x = PI / 2.0
		rim.scale = Vector3(1.0, 1.0, 1.32)
	for i: int in 18:  # des volutes de bois doré tout autour
		var angle: float = TAU * i / 18.0
		var at := middle + Vector3(cos(angle) * 1.12, sin(angle) * 1.49, 0.02)
		_ball(_body, at, Vector3.ONE * (0.1 + 0.035 * (i % 2)), gold.lightened(0.08 * (i % 3)))
	for side: float in [-1.0, 1.0]:  # un fronton comme deux cornes
		var before := middle + Vector3(side * 0.12, 1.5, 0)
		for i: int in 5:
			var at := middle + Vector3(side * (0.22 + 0.13 * i), 1.6 + 0.2 * sin(i * 0.75), 0)
			_limb(_body, before, at, 0.075 - 0.01 * i, gold)
			before = at
	_ball(_body, middle + Vector3(0, 1.62, 0.05), Vector3(0.14, 0.18, 0.09), Color(0.5, 0.12, 0.16))
	_stuff = Stuff.NONE
	# Le reflet : une table, et quelqu'un de tout petit assis à ta place.
	var back: float = 0.12
	var shade := Color(0.07, 0.08, 0.13)
	_flat(_box(_body, middle + Vector3(0, -0.66, back), Vector3(1.0, 0.06, 0.01), shade.lightened(0.12)))
	_flat(_ball(_body, middle + Vector3(0, -0.5, back - 0.01), Vector3(0.15, 0.2, 0.01), shade))
	_flat(_ball(_body, middle + Vector3(0, -0.24, back), Vector3(0.115, 0.12, 0.01), shade))
	for side: float in [-1.0, 1.0]:
		_flat(_limb(_body, middle + Vector3(side * 0.12, -0.45, back), middle + Vector3(side * 0.22, -0.63, back), 0.022, shade))
	# Son visage à lui : deux yeux qui brillent dans le verre, une fêlure en guise de bouche.
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = _flat(_ball(_body, middle + Vector3(side * 0.34, 0.36, 0.1), Vector3(0.15, 0.07, 0.03), Color(0.93, 0.96, 1.0)))
		var glow := eye.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(0.75, 0.88, 1.0)
		glow.emission_energy_multiplier = 0.7
		_flat(_ball(_body, middle + Vector3(side * 0.32, 0.355, 0.13), Vector3(0.03, 0.06, 0.015), DARK))
		var lid: MeshInstance3D = _flat(_ball(_body, middle + Vector3(side * 0.34, 0.36, 0.115), Vector3(0.18, 0.09, 0.035), glass.darkened(0.3)))
		lid.visible = false
		_lids.append(lid)
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	var last := middle + Vector3(-0.44, 0.02, 0.12)
	for i: int in 8:
		var next := middle + Vector3(-0.33 + 0.11 * i, 0.02 - 0.09 * sin(PI * (i + 1) / 9.0) + (0.05 if i % 2 == 0 else -0.04), 0.12)
		_flat(_limb(_jaw, last, next, 0.016, Color(0.95, 0.98, 1.0)))
		last = next
	for crack: Array in [[Vector3(0.44, 0.02, 0.12), Vector3(0.62, 0.3, 0.09)], [Vector3(0.62, 0.3, 0.09), Vector3(0.6, 0.62, 0.08)], [Vector3(0.62, 0.3, 0.09), Vector3(0.82, 0.36, 0.06)], [Vector3(-0.44, 0.02, 0.12), Vector3(-0.7, -0.2, 0.08)]]:
		_flat(_limb(_body, middle + crack[0], middle + crack[1], 0.009, Color(0.95, 0.98, 1.0)))
	_stuff = Stuff.METAL
	for side: float in [-1.0, 1.0]:  # deux pattes de lion sur la table
		_limb(_body, Vector3(side * 0.95, 0.75, -0.3), Vector3(side * 1.05, 0.25, 0.3), 0.1, gold)
		_limb(_body, Vector3(side * 1.05, 0.25, 0.3), Vector3(side * 0.85, 0.12, 0.7), 0.09, gold)
		_ball(_body, Vector3(side * 0.83, 0.1, 0.76), Vector3(0.17, 0.1, 0.15), gold.lightened(0.08))
		for i: int in 3:
			_ball(_body, Vector3(side * 0.83 + (i - 1) * 0.1, 0.07, 0.88), Vector3(0.05, 0.06, 0.08), gold.lightened(0.08))
			_cone(_body, Vector3(side * 0.83 + (i - 1) * 0.1, 0.05, 0.98), 0.025, 0.08, DARK).rotation.x = PI / 2.0


# --- Les objets de la salle des souvenirs ----------------------------------------------

## Un cheval à bascule, vu de face : une longue tête, une crinière et des arceaux rouges.
func _build_horse(parent: Node3D) -> void:
	_stuff = Stuff.WOOD
	var coat := Color(0.94, 0.85, 0.72)
	var mane := Color(0.45, 0.26, 0.18)
	var red := Color(0.76, 0.2, 0.17)
	var gold := Color(0.86, 0.66, 0.3)
	_ball(parent, Vector3(0, 0.72, -0.5), Vector3(0.52, 0.5, 0.75), coat)
	_ball(parent, Vector3(0, 0.98, -0.45), Vector3(0.4, 0.28, 0.4), Color(0.2, 0.46, 0.5))
	_limb(parent, Vector3(0, 0.85, -0.1), Vector3(0, 1.5, 0.1), 0.27, coat)
	for side: float in [-1.0, 1.0]:
		_limb(parent, Vector3(side * 0.3, 0.6, -0.1), Vector3(side * 0.52, 0.12, 0.45), 0.1, coat)
		_ball(parent, Vector3(side * 0.53, 0.1, 0.5), Vector3(0.13, 0.1, 0.16), mane)
		var before := Vector3(side * 0.56, 0.32, 0.95)
		for i: int in 6:  # l'arceau
			var next := Vector3(side * 0.56, 0.02 + 0.045 * (i - 1.5) * (i - 1.5) * 0.5, 0.95 - 0.3 * (i + 1))
			_limb(parent, before, next, 0.055, red)
			before = next
	_limb(parent, Vector3(-0.56, 0.12, 0.72), Vector3(0.56, 0.12, 0.72), 0.04, red)
	var head := Vector3(0, 1.72, 0.12)
	_ball(parent, head, Vector3(0.37, 0.42, 0.36), coat)
	_ball(parent, head + Vector3(0, -0.36, 0.2), Vector3(0.27, 0.36, 0.28), coat)
	_ball(parent, head + Vector3(0, -0.56, 0.27), Vector3(0.28, 0.2, 0.24), coat.lerp(Color(0.95, 0.6, 0.5), 0.35))
	for side: float in [-1.0, 1.0]:
		_flat(_ball(parent, head + Vector3(side * 0.11, -0.52, 0.5), Vector3(0.04, 0.055, 0.02), DARK))
		_cone(parent, head + Vector3(side * 0.24, 0.48, 0), 0.11, 0.34, coat).rotation.z = -side * 0.25
		_limb(parent, head + Vector3(side * 0.28, -0.44, 0.3), head + Vector3(side * 0.42, 0.02, 0.0), 0.022, red)
		_ball(parent, head + Vector3(side * 0.29, -0.44, 0.3), Vector3.ONE * 0.055, gold)
	_limb(parent, head + Vector3(-0.29, -0.4, 0.33), head + Vector3(0.29, -0.4, 0.33), 0.022, red)
	_stuff = Stuff.HAIR
	for i: int in 9:  # la crinière
		_ball(parent, head + Vector3(0.12 * sin(i * 2.2), 0.46 - 0.1 * i, 0.2 - 0.09 * i), Vector3(0.17, 0.16, 0.15), mane.lightened(0.05 * (i % 2)))
	_stuff = Stuff.WOOD
	_eyes(parent, head + Vector3(0, 0.08, 0.27), 0.17, 0.125, Color(0.35, 0.5, 0.3), coat, 0.0)
	_animal_brows(parent, head + Vector3(0, 0.27, 0.3), 0.17, mane, 0.25)
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	_flat(_ball(_jaw, head + Vector3(0, -0.68, 0.42), Vector3(0.15, 0.045, 0.06), Color(0.4, 0.12, 0.12)))
	for i: int in 4:  # toutes ses dents
		_flat(_box(_jaw, head + Vector3(-0.09 + 0.06 * i, -0.665, 0.475), Vector3(0.052, 0.06, 0.02), CREAM))


## Un livre animé, ouvert : une forêt en papier se dresse au bas des pages, et il a un visage
## imprimé qui ne l'était pas la dernière fois.
func _build_book(parent: Node3D) -> void:
	_stuff = Stuff.NONE
	var cover := Color(0.4, 0.13, 0.12)
	var gold := Color(0.82, 0.62, 0.26)
	var paper := Color(0.95, 0.87, 0.7)
	var ink := Color(0.2, 0.13, 0.12)
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 1.12, -0.06)
		leaf.rotation = Vector3(-0.1, -side * 0.26, 0)
		parent.add_child(leaf)
		_box(leaf, Vector3(side * 0.62, 0, -0.09), Vector3(1.26, 1.76, 0.07), cover)
		for up: float in [-1.0, 1.0]:  # les coins dorés
			_box(leaf, Vector3(side * 1.17, up * 0.8, -0.085), Vector3(0.2, 0.2, 0.1), gold)
		# Les pages, bombées près de la reliure.
		for layer: int in 3:
			var rings: Array[PackedVector3Array] = []
			for i: int in 15:
				var t: float = i / 14.0
				var x: float = side * (0.015 + (1.15 - 0.03 * layer) * t)
				var bulge: float = 0.13 * sin(PI * pow(t, 0.55)) * (1.0 - 0.45 * t) + 0.035 * layer - 0.02
				rings.append(Props.loop(Vector3.ZERO, Vector2(0.8 - 0.015 * layer, 0.016), 7.0))
				for k: int in rings[i].size():
					var flat_point: Vector3 = rings[i][k]
					rings[i][k] = Vector3(x, flat_point.x, bulge + flat_point.y)
			Props.loft(leaf, rings, _paint(paper.darkened(0.12 * (2 - layer))))
		for k: int in 5:  # des lignes de texte, trop serrées pour être lues
			_flat(_box(leaf, Vector3(side * (0.66 - 0.03 * (k % 2)), 0.68 - 0.055 * k, 0.125 - 0.012 * k), Vector3(0.72 - 0.12 * (k % 3), 0.014, 0.02), ink.lightened(0.25)))
		# Ses mains : des lanières de cuir qui agrippent la table.
		_taper(parent, Vector3(side * 0.98, 0.42, 0.18), Vector3(side * 0.94, 0.13, 0.62), 0.07, 0.055, cover)
		_ball(parent, Vector3(side * 0.94, 0.12, 0.64), Vector3(0.11, 0.06, 0.09), cover.lightened(0.05))
		for k: int in 4:
			var knuckle := Vector3(side * (0.86 + 0.055 * k), 0.13, 0.7)
			_taper(parent, knuckle, knuckle + Vector3(side * 0.008 * (k - 1), -0.07, 0.11 + 0.02 * float(k in [1, 2])), 0.03, 0.018, cover.lightened(0.05))
	_limb(parent, Vector3(0, 0.24, -0.16), Vector3(0, 2.0, -0.3), 0.085, cover.darkened(0.2))
	# La forêt en papier découpé, sur trois rangs de plus en plus clairs.
	for row: int in 3:
		var green: Color = [Color(0.12, 0.2, 0.2), Color(0.2, 0.32, 0.25), Color(0.36, 0.46, 0.28)][row]
		for i: int in 7 - row:
			var x: float = -0.9 + 0.3 * i + 0.15 * row
			if absf(x) < [0.2, 0.2, 0.35][row]:
				continue  # la clairière
			var tall: float = 0.62 - 0.13 * row + 0.08 * sin(i * 2.3 + row)
			var z: float = 0.2 + 0.11 * row
			for k: int in 2:
				_cone(parent, Vector3(x, 0.33 + tall * (0.42 + 0.3 * k), z), 0.19 - 0.05 * k, tall * 0.62, green.lightened(0.05 * k)).scale.z = 0.05
	for i: int in 2:  # deux silhouettes dans la clairière : une grande avec un chapeau, une petite
		var tall: float = 0.3 - 0.13 * i
		var x: float = -0.07 + 0.17 * i
		_flat(_box(parent, Vector3(x, 0.36 + tall * 0.4, 0.44), Vector3(0.09 - 0.03 * i, tall * 0.8, 0.012), ink))
		_flat(_ball(parent, Vector3(x, 0.36 + tall * 0.95, 0.44), Vector3(0.042, 0.046, 0.01) * (1.0 - 0.2 * i), ink))
	_flat(_box(parent, Vector3(-0.07, 0.36 + 0.33, 0.44), Vector3(0.15, 0.014, 0.012), ink))
	_flat(_box(parent, Vector3(-0.07, 0.36 + 0.37, 0.44), Vector3(0.085, 0.08, 0.012), ink))
	_box(parent, Vector3(0, 0.34, 0.36), Vector3(1.9, 0.05, 0.34), Color(0.3, 0.34, 0.2))
	# Le visage : des yeux ronds dans deux trous de la page.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.33, 1.42, 0.17)
		_flat(_ball(parent, at + Vector3(0, 0, -0.035), Vector3(0.175, 0.185, 0.045), ink))
		_eye(parent, at, side, 0.135, Color(0.62, 0.3, 0.14), paper.darkened(0.15), 0.15)
		var brow: MeshInstance3D = _box(parent, at + Vector3(side * 0.02, 0.25, 0.05), Vector3(0.3, 0.05, 0.025), ink)
		brow.rotation = Vector3(0, -side * 0.2, -side * 0.24)
	_cone(parent, Vector3(0, 1.28, 0.14), 0.075, 0.2, paper.darkened(0.2)).scale.z = 0.7  # un nez plié
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	_flat(_ball(_jaw, Vector3(0, 1.08, 0.13), Vector3(0.24, 0.085, 0.07), ink))
	for i: int in 6:  # des dents de papier
		_flat(_box(_jaw, Vector3(-0.15 + 0.06 * i, 1.12 - 0.012 * absf(i - 2.5), 0.2), Vector3(0.045, 0.045, 0.008), paper))
	var ribbon: MeshInstance3D = _box(_jaw, Vector3(0.06, 0.95, 0.24), Vector3(0.075, 0.28, 0.012), Color(0.78, 0.2, 0.2))
	ribbon.rotation = Vector3(-0.2, 0, 0.08)


## Une lanterne magique : une boîte en laiton, une cheminée, et une lentille en guise de nez.
func _build_lantern() -> void:
	var brass := Color(0.78, 0.54, 0.24)
	var iron := Color(0.33, 0.38, 0.45)
	_box(_body, Vector3(0, 1.12, -0.12), Vector3(1.3, 1.25, 0.8), brass)
	_box(_body, Vector3(0, 1.12, 0.27), Vector3(1.12, 1.07, 0.04), brass.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		_box(_body, Vector3(0, 1.12 + side * 0.64, -0.12), Vector3(1.42, 0.1, 0.92), iron)
		for up: float in [-1.0, 1.0]:
			_ball(_body, Vector3(side * 0.58, 1.12 + up * 0.52, 0.29), Vector3.ONE * 0.045, Color(0.95, 0.78, 0.42))
		_limb(_body, Vector3(side * 0.68, 0.85, 0.0), Vector3(side * 0.92, 0.4, 0.4), 0.07, iron)
		_limb(_body, Vector3(side * 0.92, 0.4, 0.4), Vector3(side * 0.66, 0.1, 0.78), 0.06, iron)
		for k: int in 3:
			_ball(_body, Vector3(side * 0.66 + 0.08 * (k - 1), 0.06, 0.88), Vector3(0.045, 0.045, 0.1), iron.lightened(0.1))
	var roof: MeshInstance3D = _cylinder(_body, Vector3(0, 1.98, -0.12), 0.62, 0.34, iron)
	(roof.mesh as CylinderMesh).top_radius = 0.26
	_cylinder(_body, Vector3(0, 2.28, -0.12), 0.2, 0.4, iron.darkened(0.15))
	_ring(_body, Vector3(0, 2.46, -0.12), 0.17, 0.25, brass)
	for i: int in 3:  # la fumée
		_flat(_ball(_body, Vector3(0.08 * sin(i * 2.0), 2.62 + 0.17 * i, -0.12), Vector3.ONE * (0.09 + 0.035 * i), Color(0.72, 0.68, 0.74)))
	# La lentille : elle éclaire tout droit devant elle.
	_cylinder(_body, Vector3(0, 1.14, 0.44), 0.2, 0.36, iron).rotation.x = PI / 2.0
	_ring(_body, Vector3(0, 1.14, 0.62), 0.16, 0.24, Color(0.92, 0.72, 0.36)).rotation.x = PI / 2.0
	var lens: MeshInstance3D = _flat(_ball(_body, Vector3(0, 1.14, 0.62), Vector3(0.17, 0.17, 0.06), Color(1.0, 0.94, 0.75)))
	var shine := lens.mesh.surface_get_material(0) as StandardMaterial3D
	shine.emission_enabled = true
	shine.emission = Color(1.0, 0.88, 0.6)
	shine.emission_energy_multiplier = 1.8
	Props.light(_body, Vector3(0, 1.14, 0.95), Color(1.0, 0.86, 0.6), 0.7, 2.4)
	_eyes(_body, Vector3(0, 1.47, 0.31), 0.32, 0.17, Color(0.3, 0.45, 0.65), brass, 0.22)
	_animal_brows(_body, Vector3(0, 1.7, 0.33), 0.32, Color(0.2, 0.13, 0.1), -0.2)
	_beak_mouth(_body, Vector3(0, 0.66, 0.31), 0.36, 1.6, Color(0.25, 0.1, 0.08))


## La platine géante : un disque qui tourne, un bras qui se lève tout seul, et un pavillon
## au fond duquel quelque chose regarde.
func _build_turntable() -> void:
	var walnut := Color(0.43, 0.25, 0.17)
	var gold := Color(0.85, 0.64, 0.28)
	var vinyl := Color(0.08, 0.06, 0.09)
	_box(_body, Vector3(0, 0.36, -0.1), Vector3(2.5, 0.62, 1.3), walnut)
	_box(_body, Vector3(0, 0.36, 0.56), Vector3(2.2, 0.38, 0.04), walnut.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		_box(_body, Vector3(0, 0.36 + side * 0.31, -0.1), Vector3(2.62, 0.07, 1.42), gold)
		_ball(_body, Vector3(side * 0.95, 0.36, 0.6), Vector3(0.1, 0.1, 0.07), gold)
		_box(_body, Vector3(side * 1.15, 0.04, 0.5), Vector3(0.24, 0.12, 0.24), walnut.darkened(0.3))
	for i: int in 5:  # la grille du haut-parleur
		_flat(_box(_body, Vector3(-0.4 + 0.2 * i, 0.36, 0.59), Vector3(0.07, 0.24, 0.02), gold.darkened(0.35)))
	_record = Node3D.new()
	_record.position = Vector3(0, 0.98, -0.12)
	var tilt := Node3D.new()  # penché vers le joueur
	tilt.rotation.x = 0.2
	_body.add_child(tilt)
	tilt.add_child(_record)
	_cylinder(_record, Vector3.ZERO, 0.86, 0.06, vinyl)
	for i: int in 4:
		_flat(_ring(_record, Vector3(0, 0.03, 0), 0.44 + 0.11 * i, 0.455 + 0.11 * i, Color(0.27, 0.24, 0.3)))
	_cylinder(_record, Vector3(0, 0.02, 0), 0.36, 0.05, Color(0.8, 0.24, 0.2))
	_flat(_box(_record, Vector3(0.2, 0.05, 0), Vector3(0.2, 0.01, 0.05), CREAM))
	_ball(_record, Vector3(0, 0.05, 0), Vector3.ONE * 0.05, gold)
	_stuff = Stuff.METAL
	# Le pavillon, au-dessus, ouvert vers le joueur.
	_limb(_body, Vector3(0.95, 0.65, -0.55), Vector3(0.8, 1.25, -0.85), 0.09, gold)
	_limb(_body, Vector3(0.8, 1.25, -0.85), Vector3(0.1, 1.75, -0.75), 0.13, gold)
	var middle := Vector3(0, 1.82, -0.3)
	var horn: MeshInstance3D = _cylinder(_body, middle + Vector3(0, 0, -0.1), 0.16, 0.75, gold)
	(horn.mesh as CylinderMesh).top_radius = 0.92
	horn.rotation.x = PI / 2.0
	for i: int in 12:  # le bord en pétales
		var angle: float = TAU * i / 12.0
		_ball(_body, middle + Vector3(cos(angle) * 0.93, sin(angle) * 0.93, 0.28), Vector3(0.26, 0.26, 0.09), gold.lightened(0.1 * (i % 2)))
	for i: int in 3:  # au fond, c'est noir
		_flat(_ball(_body, middle + Vector3(0, 0, 0.28 + 0.03 * i), Vector3(0.86 - 0.17 * i, 0.86 - 0.17 * i, 0.09), Color(0.45, 0.28, 0.14).darkened(0.35 + 0.28 * i)))
	_stuff = Stuff.NONE
	_eyes(_body, middle + Vector3(0, 0.2, 0.45), 0.27, 0.16, Color(0.75, 0.15, 0.12), Color(0.3, 0.18, 0.1), 0.28)
	_animal_brows(_body, middle + Vector3(0, 0.44, 0.47), 0.27, gold, 0.35)
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	_flat(_ball(_jaw, middle + Vector3(0, -0.3, 0.45), Vector3(0.36, 0.13, 0.03), Color(0.04, 0.02, 0.03)))
	for i: int in 6:  # des dents : les touches d'un piano
		_flat(_box(_jaw, middle + Vector3(-0.225 + 0.09 * i, -0.245, 0.48), Vector3(0.075, 0.1, 0.02), CREAM))
	# Le bras, posé sur le disque comme une main.
	_ball(_body, Vector3(-1.02, 0.84, -0.4), Vector3(0.14, 0.14, 0.14), gold)
	_limb(_body, Vector3(-1.02, 0.94, -0.4), Vector3(-0.9, 1.15, 0.3), 0.045, gold)
	_limb(_body, Vector3(-0.9, 1.15, 0.3), Vector3(-0.55, 0.96, 0.42), 0.04, gold)
	_box(_body, Vector3(-0.53, 0.93, 0.44), Vector3(0.12, 0.09, 0.2), Color(0.85, 0.83, 0.86))


## Une carte du jeu, avec son cadre et une tache d'encre à la place du dessin.
func _loose_card(at: Vector3, turn: Vector3, kind: int, big: float = 1.0) -> Node3D:
	var card := Node3D.new()
	card.position = at
	card.rotation = turn
	card.scale = Vector3.ONE * big
	_body.add_child(card)
	var back: bool = kind % 4 == 1
	var paper: Color = [Color(0.88, 0.8, 0.63), Color(0.4, 0.1, 0.13), Color(0.76, 0.7, 0.57), Color(0.82, 0.73, 0.54)][kind % 4]
	_box(card, Vector3.ZERO, Vector3(0.36, 0.52, 0.016), paper)
	if back:
		_flat(_box(card, Vector3(0, 0, 0.009), Vector3(0.28, 0.44, 0.004), Color(0.55, 0.2, 0.2)))
		_flat(_box(card, Vector3(0, 0, 0.012), Vector3(0.13, 0.13, 0.004), Color(0.85, 0.7, 0.4))).rotation.z = PI / 4.0
	else:
		_flat(_box(card, Vector3(0, 0.07, 0.009), Vector3(0.28, 0.24, 0.004), paper.darkened(0.3)))
		_flat(_ball(card, Vector3(0.02 * (kind % 3 - 1), 0.06, 0.011), Vector3(0.07 + 0.015 * (kind % 3), 0.085, 0.003), DARK))
		for i: int in 2:
			_flat(_box(card, Vector3(0, -0.12 - 0.06 * i, 0.009), Vector3(0.24 - 0.08 * i, 0.016, 0.004), paper.darkened(0.45)))
	return card


## Ceux que tu as laissés (zone 7) : une grande robe de cartes, une collerette de cartes, et une
## carte vierge en guise de visage. D'autres yeux regardent entre les rangs.
func _build_forgotten() -> void:
	var shade := Color(0.13, 0.12, 0.17)
	_stuff = Stuff.CLOTH
	_lathe(_body, Vector3(0, 0, -0.08), [Vector2(0.74, -0.3), Vector2(0.7, 0.1), Vector2(0.58, 0.6), Vector2(0.44, 1.0), Vector2(0.2, 1.2), Vector2(0.14, 1.36)], 0.8, shade)
	_ball(_body, Vector3(0, 1.5, -0.02), Vector3(0.3, 0.36, 0.29), shade)
	_ball(_body, Vector3(0, 1.66, -0.12), Vector3(0.31, 0.27, 0.28), shade)  # la capuche
	_taper(_body, Vector3(0, 1.84, -0.18), Vector3(0.06, 1.98, -0.34), 0.13, 0.03, shade)
	for side: float in [-1.0, 1.0]:  # de longs bras de tissu
		_taper(_body, Vector3(side * 0.42, 0.98, 0.0), Vector3(side * 0.82, 0.44, 0.28), 0.14, 0.1, shade)
		_taper(_body, Vector3(side * 0.82, 0.44, 0.28), Vector3(side * 0.62, 0.13, 0.76), 0.1, 0.055, shade)
		_ball(_body, Vector3(side * 0.61, 0.12, 0.79), Vector3(0.08, 0.05, 0.09), shade)
		for i: int in 4:
			var root := Vector3(side * (0.55 + 0.045 * i), 0.12, 0.84)
			_taper(_body, root, root + Vector3(side * 0.02 * (i - 1.5), -0.06, 0.15), 0.024, 0.012, shade)
	_stuff = Stuff.NONE
	var kind: int = 0
	for row: int in 6:  # les cartes se recouvrent comme les tuiles d'un toit
		var t: float = row / 5.0
		var amount: int = 11 - row
		for i: int in amount:
			var angle: float = lerpf(-0.35, PI + 0.35, (i + 0.5 * (row % 2)) / (amount - 0.5))
			var wide: float = lerpf(0.8, 0.52, t)
			var card: Node3D = _loose_card(Vector3(cos(angle) * wide, 0.12 + 0.185 * row, sin(angle) * wide * 0.8 - 0.06), Vector3.ZERO, kind * 3 + row, 0.86)
			card.rotation = Vector3(-0.3 + 0.05 * sin(kind * 1.9), PI / 2.0 - angle, 0.06 * sin(kind * 2.7))
			kind += 1
	for i: int in 11:  # la collerette, en éventail derrière la tête
		var angle: float = lerpf(-0.45, PI + 0.45, i / 10.0)
		_loose_card(Vector3(cos(angle) * 0.56, 1.42 + sin(angle) * 0.52, -0.2 - 0.012 * (i % 2)), Vector3(-0.1, 0, angle - PI / 2.0), i + 1, 1.05)
	# Son visage : une carte vierge, fendue, trop petite pour lui.
	var face := Node3D.new()
	face.position = Vector3(0, 1.5, 0.3)
	face.rotation = Vector3(-0.04, 0, 0.05)
	_body.add_child(face)
	_box(face, Vector3.ZERO, Vector3(0.48, 0.66, 0.03), Color(0.93, 0.89, 0.79))
	for edge: Array in [[Vector3(0, 0.3, 0.017), Vector3(0.42, 0.012, 0.004)], [Vector3(0, -0.3, 0.017), Vector3(0.42, 0.012, 0.004)], [Vector3(-0.21, 0, 0.017), Vector3(0.012, 0.6, 0.004)], [Vector3(0.21, 0, 0.017), Vector3(0.012, 0.6, 0.004)]]:
		_flat(_box(face, edge[0], edge[1], Color(0.35, 0.28, 0.24)))
	for i: int in 4:  # la fente
		_flat(_box(face, Vector3(0.1 + 0.016 * (i % 2), 0.3 - 0.055 * i, 0.018), Vector3(0.008, 0.065, 0.004), DARK)).rotation.z = 0.5 if i % 2 == 0 else -0.4
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.115, 0.06, 0.012)
		_flat(_ball(face, at, Vector3(0.085, 0.1, 0.012), DARK))
		_eye(face, at + Vector3(0, 0, -0.03), side, 0.066, Color(0.35, 0.5, 0.66), Color(0.8, 0.76, 0.66), 0.2)
		for i: int in 3:  # l'encre a coulé
			_flat(_box(face, at + Vector3(side * 0.02 * (i - 1), -0.12 - 0.02 * (i % 2), 0.008), Vector3(0.01, 0.09 - 0.02 * i, 0.004), DARK))
	_jaw = Node3D.new()
	face.add_child(_jaw)
	for i: int in 7:  # une bouche dessinée à la main, qui descend
		var k: float = (i - 3) / 3.0
		_flat(_ball(_jaw, Vector3(0.1 * k, -0.17 - 0.03 * k * k, 0.02), Vector3(0.021, 0.013, 0.006), DARK))
	# Entre les rangs, d'autres regards.
	for spot: Array in [[Vector3(-0.3, 0.92, 0.5), Color(0.55, 0.62, 0.3)], [Vector3(0.34, 0.6, 0.62), Color(0.7, 0.4, 0.2)], [Vector3(-0.12, 0.4, 0.74), Color(0.45, 0.4, 0.66)]]:
		_ball(_body, spot[0] + Vector3(0, 0, -0.05), Vector3(0.17, 0.085, 0.06), DARK)
		for side: float in [-1.0, 1.0]:
			_eye(_body, spot[0] + Vector3(side * 0.068, 0, -0.01), side, 0.045, spot[1], DARK, 0.3)


## Ceux que tu as jetés (zone 7) : un gros sac poubelle déchiré, avec des cartes pour dents, et un
## petit sac qui se cache contre lui.
func _build_thrown_away() -> void:
	_stuff = Stuff.LEATHER
	var bag := Color(0.17, 0.2, 0.26)
	var tie := Color(0.8, 0.2, 0.17)
	for sack: Array in [[Vector3(-0.15, 0, -0.05), 1.0], [Vector3(0.94, 0, 0.32), 0.5]]:
		var at: Vector3 = sack[0]
		var k: float = sack[1]
		_lathe(_body, at, [Vector2(0.6 * k, -0.3 * k), Vector2(0.84 * k, 0.12 * k), Vector2(0.86 * k, 0.45 * k), Vector2(0.7 * k, 0.86 * k), Vector2(0.42 * k, 1.18 * k), Vector2(0.15 * k, 1.36 * k), Vector2(0.12 * k, 1.42 * k)], 0.78, bag)
		for i: int in 9:  # les plis, du nœud vers le bas
			var angle: float = TAU * i / 9.0 + 0.2
			var out := Vector3(cos(angle), 0, sin(angle) * 0.78)
			_taper(_body, at + (out * 0.14 + Vector3(0, 1.36, 0)) * k, at + (out * (0.68 + 0.05 * (i % 2)) + Vector3(0, 0.86, 0)) * k, 0.035 * k, 0.075 * k, bag.lightened(0.04))
			_ball(_body, at + (out * 0.74 + Vector3(0, 0.2 + 0.16 * (i % 3), 0)) * k, Vector3(0.2, 0.19, 0.18) * k, bag.lightened(0.02 * (i % 3)))
		for side: float in [-1.0, 1.0]:  # le nœud fait deux oreilles
			_taper(_body, at + Vector3(side * 0.05, 1.42, 0) * k, at + Vector3(side * 0.3, 1.72, -0.04) * k, 0.07 * k, 0.12 * k, bag.lightened(0.06))
			_ball(_body, at + Vector3(side * 0.33, 1.76, -0.04) * k, Vector3(0.13, 0.12, 0.06) * k, bag.lightened(0.06))
	_stuff = Stuff.NONE
	for sack: Array in [[Vector3(-0.15, 0, -0.05), 1.0], [Vector3(0.94, 0, 0.32), 0.5]]:
		var at: Vector3 = sack[0]
		var k: float = sack[1]
		_ring(_body, at + Vector3(0, 1.4, 0) * k, 0.1 * k, 0.18 * k, tie)
		for side: float in [-1.0, 1.0]:  # les bouts du lien
			_taper(_body, at + Vector3(side * 0.05, 1.38, 0.15) * k, at + Vector3(side * 0.17, 1.17, 0.36) * k, 0.028 * k, 0.018 * k, tie)
	# Le gros : deux yeux dépareillés, et la déchirure qui lui sert de bouche.
	for spot: Array in [[Vector3(-0.38, 0.98, 0.42), 0.155, -1.0], [Vector3(0.1, 1.0, 0.43), 0.125, 1.0]]:
		_ball(_body, spot[0] + Vector3(0, 0, -0.05), Vector3(1.22, 1.22, 0.6) * float(spot[1]), DARK)
		_eye(_body, spot[0], spot[2], spot[1], Color(0.78, 0.68, 0.2), bag.lightened(0.1), 0.25)
		_taper(_body, spot[0] + Vector3(-0.2, 0.17 + 0.03 * spot[2], 0.03), spot[0] + Vector3(0.2, 0.17 - 0.03 * spot[2], 0.03), 0.045, 0.045, bag.lightened(0.09))
	_flat(_ball(_body, Vector3(-0.15, 0.52, 0.58), Vector3(0.44, 0.17, 0.09), DARK))
	_flat(_ball(_body, Vector3(-0.15, 0.52, 0.55), Vector3(0.48, 0.2, 0.09), bag.lightened(0.16)))
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	for i: int in 6:  # des coins de cartes en guise de dents
		var x: float = -0.45 + 0.12 * i
		var tooth: Color = [Color(0.9, 0.82, 0.66), Color(0.82, 0.73, 0.55), Color(0.55, 0.16, 0.17)][i % 3]
		var bend: float = 0.05 * absf(i - 2.5) / 2.5
		_box(_body, Vector3(x, 0.66 - bend, 0.655 - bend), Vector3(0.1, 0.13, 0.014), tooth).rotation = Vector3(0.1, 0, 0.16 * sin(i * 2.1))
		_box(_jaw, Vector3(x + 0.05, 0.4 + bend, 0.67 - bend), Vector3(0.1, 0.12, 0.014), tooth.darkened(0.08)).rotation = Vector3(-0.1, 0, 0.18 * sin(i * 1.7))
	# Un sparadrap, une arête de poisson, une boîte de conserve : ses affaires.
	for turn: float in [0.7, -0.7]:
		_flat(_box(_body, Vector3(0.42, 0.74, 0.47), Vector3(0.26, 0.075, 0.02), Color(0.85, 0.66, 0.5))).rotation = Vector3(-0.2, 0.55, turn)
	var fish := Node3D.new()
	fish.position = Vector3(-0.78, 0.96, 0.12)
	fish.rotation = Vector3(0, 0.2, 0.75)
	_body.add_child(fish)
	var bone := Color(0.88, 0.85, 0.74)
	_limb(fish, Vector3(-0.2, 0, 0), Vector3(0.25, 0, 0), 0.014, bone)
	for i: int in 4:
		_limb(fish, Vector3(-0.1 + 0.08 * i, 0.09 - 0.012 * i, 0), Vector3(-0.1 + 0.08 * i, -0.09 + 0.012 * i, 0), 0.011, bone)
	_ball(fish, Vector3(-0.25, 0, 0), Vector3(0.085, 0.07, 0.03), bone)
	_flat(_ball(fish, Vector3(-0.265, 0.018, 0.03), Vector3.ONE * 0.016, DARK))
	var can: MeshInstance3D = _cylinder(_body, Vector3(-0.98, 0.12, 0.6), 0.12, 0.24, STEEL)
	can.rotation = Vector3(0.0, 0.4, 0.0)
	_cylinder(_body, Vector3(-0.98, 0.12, 0.6), 0.124, 0.15, Color(0.62, 0.22, 0.18))
	_cylinder(_body, Vector3(-0.98, 0.27, 0.5), 0.115, 0.012, STEEL).rotation.x = 1.1
	# Le petit : tout en yeux.
	_ball(_body, Vector3(0.94, 0.46, 0.5), Vector3(0.25, 0.15, 0.06), DARK)
	_eyes_small(Vector3(0.94, 0.46, 0.56))
	for spot: Array in [[Vector3(-0.72, 1.28, -0.1), 0.6, 1], [Vector3(-0.46, 1.42, -0.2), 0.25, 0], [Vector3(0.36, 1.36, -0.12), -0.45, 2], [Vector3(-0.42, 0.03, 0.88), 0.5, 3], [Vector3(0.42, 0.03, 0.84), -0.4, 1]]:
		var lies: bool = spot[0].y < 0.5
		_loose_card(spot[0], Vector3(-1.5 if lies else -0.15, 0.0, spot[1]), spot[2])


func _eyes_small(center: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		_eye(_body, center + Vector3(side * 0.1, 0, 0), side, 0.082, Color(0.45, 0.62, 0.7), Color(0.27, 0.3, 0.36), 0.0)


func _project() -> void:
	for paint: ShaderMaterial in _drawn:
		var sculpted: bool = paint.get_shader_parameter("painted_vertices")
		var color: Vector3 = paint.get_shader_parameter("paint")
		var light: float = 0.45 if sculpted else clampf(pow(color.dot(Vector3(0.21, 0.72, 0.07)), 0.45) * 1.25 + 0.05, 0.0, 1.0)
		var tone: Color = Color(0.16, 0.08, 0.05).lerp(Color(1.0, 0.86, 0.6), light)
		var dark: Color = tone.darkened(0.45).srgb_to_linear()
		paint.set_shader_parameter("paint", Vector3(2.4, 1.3, 0.45) if sculpted else Vector3(dark.r, dark.g, dark.b))
		_make_glow(paint, tone, 0.1 if sculpted else 0.4)
	Props.light(_body, Vector3(0, 1.5, 0.9), Color(1.0, 0.82, 0.55), 1.3, 3.2)


func _make_glow(paint: ShaderMaterial, color: Color, energy: float) -> void:
	var light: Color = color.srgb_to_linear()
	paint.set_shader_parameter("emission", Vector3(light.r, light.g, light.b))
	paint.set_shader_parameter("glow", energy)


# --- Le dessin -----------------------------------------------------------------------

## Remplace toutes les matières de `root` par leur version dessinée, et pose le trait d'encre.
func _draw(who: StringName, root: Node3D) -> void:
	var idle: Array = IDLES.get(who, [1.0, 0.1, 0.03, 0.01])
	if PEOPLE.has(who):
		idle = [1.13 * float(PEOPLE[who]["size"]), 0.2, 0.035, 0.014]
	var phase: float = randf() * 40.0
	var hold: Array = HOLDS.get(who, [])
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.has_meta(&"drawn"):
			continue
		piece.set_meta(&"drawn", true)
		var place: Transform3D = _within(piece, root)
		var still: bool = _record != null and _record.is_ancestor_of(piece)  # il tourne déjà
		var move: Dictionary = { "to_body": place, "from_body": place.affine_inverse(), "neck": idle[0], "turn": 0.0 if still else idle[1],
			"sway": 0.0 if still else idle[2], "breath": 0.0 if still else idle[3], "phase": phase }
		if not hold.is_empty():
			move["hand"] = Vector4(hold[1].x, hold[1].y, hold[1].z, 0.022)
		for i: int in piece.mesh.get_surface_count():
			var before := piece.get_active_material(i) as StandardMaterial3D
			if before == null:
				continue
			var paint := ShaderMaterial.new()
			var clear: bool = before.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			paint.shader = GLASS if clear else DRAWN
			var color: Color = before.albedo_color.srgb_to_linear() * (PHOTO_LIGHT if before.albedo_texture != null else 1.0)
			paint.set_shader_parameter("paint", Vector3(color.r, color.g, color.b))
			for key: String in move:
				paint.set_shader_parameter(key, move[key])
			piece.set_surface_override_material(i, paint)
			if clear:
				paint.set_shader_parameter("clear", before.albedo_color.a)
				continue
			var wet: bool = before.roughness <= 0.2
			paint.set_shader_parameter("painted_vertices", before.vertex_color_use_as_albedo)
			paint.set_shader_parameter("pen", 0.8 if before.vertex_color_use_as_albedo and not piece.has_meta(&"fused") else 0.0)
			paint.set_shader_parameter("gloss", 1.0 if wet else (0.7 if before.metallic > 0.3 or before.roughness <= 0.45 else 0.0))
			_make_glow(paint, Color.BLACK, 0.0)
			if before.emission_enabled:
				_make_glow(paint, before.emission, before.emission_energy_multiplier)
			if piece.has_meta(&"headlamp"):
				_headlamps.append(paint)
			_drawn.append(paint)
			var size: Vector3 = place.basis.get_scale() * piece.mesh.get_aabb().size
			if wet or before.emission_enabled or piece.has_meta(&"flat") or maxf(size.x, maxf(size.y, size.z)) < 0.05:
				continue
			var line := ShaderMaterial.new()
			line.shader = INK
			for key: String in move:
				line.set_shader_parameter(key, move[key])
			paint.next_pass = line


static func _within(node: Node3D, top: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	while node != top and node != null:
		place = node.transform * place
		node = node.get_parent() as Node3D
	return place


func _animal_brows(parent: Node3D, center: Vector3, gap: float, color: Color, tilt: float) -> void:
	for side: float in [-1.0, 1.0]:
		var brow: MeshInstance3D = _ball(parent, center + Vector3(side * gap, 0, 0), Vector3(0.13, 0.035, 0.05), color)
		brow.rotation.z = side * tilt


## Une petite bouche en arc, sur la mâchoire qui bouge.
func _beak_mouth(parent: Node3D, center: Vector3, width: float, mood: float, color: Color) -> void:
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	for i: int in 5:
		var t: float = (i - 2) / 2.0
		_flat(_ball(_jaw, center + Vector3(t * width, 0.03 * mood * t * t, -0.02 * t * t), Vector3(0.032, 0.014, 0.016), color))


# --- Sculpture ---------------------------------------------------------------------
#
# Les personnages sont décrits par des formes simples (boules, mèches, creux…). L'outil
# tools/sculpt (hors du jeu) les fond en une seule peau lisse, rangée dans art/figures.
# Ici on construit les formes, puis on les remplace par la sculpture si elle existe.

## Remplace les formes fondues de `root` par la sculpture `figure`.
func _finish(figure: StringName, root: Node3D) -> void:
	if recorder.is_valid():
		recorder.call(figure, self, root)
		return
	for part: Array in [["", root], ["_jaw", _jaw]]:
		# « _face » : ce qui suit la bouche. Parfois tout le corps est dedans.
		var paths: Array[String] = []
		for piece: String in [part[0], str(part[0], "_face")]:
			var path: String = "res://art/figures/%s%s.res" % [figure, piece]
			if ResourceLoader.exists(path):
				paths.append(path)
		if part[1] == null or paths.is_empty():
			continue
		for node: MeshInstance3D in melting(part[1]):
			node.free()
		for path: String in paths:
			_place_sculpture(load(path) as ArrayMesh, part[1])
	_hollows.clear()
	_stuff = Stuff.NONE
	if figure in [&"picture_book", &"forgotten", &"thrown_away"]:
		_fuse(root)
	_draw(figure, root)


## Tous les petits morceaux mats de `root` en deux maillages (avec et sans contour) : des
## dizaines de cartes ne coûtent pas plus cher qu'une. Les yeux et la mâchoire restent à part.
func _fuse(root: Node3D) -> void:
	for group: Node3D in [root, _jaw]:
		var piles: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
		var used: Array[MeshInstance3D] = []
		for pile: SurfaceTool in piles:
			pile.begin(Mesh.PRIMITIVE_TRIANGLES)
		for node: Node in group.find_children("*", "MeshInstance3D", true, false):
			var piece := node as MeshInstance3D
			if piece in _lids or piece in _faces or (group == root and _jaw.is_ancestor_of(piece)) or piece.mesh.get_surface_count() != 1:
				continue
			var paint := piece.get_active_material(0) as StandardMaterial3D
			if paint == null or paint.vertex_color_use_as_albedo or paint.emission_enabled or paint.roughness <= 0.2 or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var tone: Color = paint.albedo_color.srgb_to_linear() * (PHOTO_LIGHT if paint.albedo_texture != null else 1.0)
			tone.a = 1.0
			var arrays: Array = piece.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var place: Transform3D = _within(piece, group)
			var turn: Basis = place.basis.inverse().transposed()
			var pile: SurfaceTool = piles[1 if piece.has_meta(&"flat") else 0]
			for i: int in (points.size() if order.is_empty() else order.size()):
				var k: int = i if order.is_empty() else order[i]
				pile.set_color(tone.linear_to_srgb())
				pile.set_normal((turn * normals[k]).normalized())
				pile.add_vertex(place * points[k])
			used.append(piece)
		for i: int in 2:
			var mesh: ArrayMesh = piles[i].commit()
			if mesh.get_surface_count() == 0:
				continue
			var look_of := StandardMaterial3D.new()
			look_of.vertex_color_use_as_albedo = true
			mesh.surface_set_material(0, look_of)
			var all := MeshInstance3D.new()
			all.mesh = mesh
			all.set_meta(&"fused", true)
			if i == 1:
				_flat(all)
			group.add_child(all)
		for piece: MeshInstance3D in used:
			piece.free()


func _place_sculpture(mesh: ArrayMesh, parent: Node3D) -> void:
	var sculpture := MeshInstance3D.new()
	sculpture.mesh = mesh
	for i: int in mesh.get_surface_count():
		sculpture.set_surface_override_material(i, _stuff_material(int(mesh.surface_get_name(i))))
	parent.add_child(sculpture)
	if mesh.get_blend_shape_count() > 0:
		_faces.append(sculpture)


## Les formes de `root` à fondre : tout sauf ce qui brille, bouge, est transparent ou en papier.
func melting(root: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node: Node in root.get_children():
		if node.has_meta(&"bust"):
			found.append_array(melting(node as Node3D))
		elif node is MeshInstance3D and node.has_meta(&"stuff") and not node.has_meta(&"keep"):
			var paint := (node as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
			if (node as MeshInstance3D).visible and not paint.emission_enabled and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				found.append(node as MeshInstance3D)
	return found


## La matière d'une partie sculptée ; la couleur vient de la sculpture.
static func _stuff_material(stuff: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = Color(1.38, 1.38, 1.38)
	var look_of: Array = STUFFS[stuff]
	Props.wear(material, look_of[0], look_of[1], look_of[2])
	material.roughness = look_of[3]
	material.metallic = look_of[4]
	if stuff == Stuff.SKIN:
		material.subsurf_scatter_enabled = true
		material.subsurf_scatter_strength = 0.22
		material.subsurf_scatter_skin_mode = true
	if stuff in [Stuff.FUR, Stuff.FELT, Stuff.CLOTH, Stuff.FEATHER, Stuff.HAIR]:
		material.rim_enabled = true
		material.rim = 0.35
		material.rim_tint = 0.75
	return material


## Reste une forme à part (un œil, un bijou, un verre).
func _keep(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta(&"keep", true)
	return node


## Une surface humide et lisse, qui reste à part : un œil.
func _wet(node: MeshInstance3D) -> MeshInstance3D:
	var paint := node.mesh.surface_get_material(0) as StandardMaterial3D
	paint.albedo_texture = null
	paint.normal_enabled = false
	paint.uv1_triplanar = false
	paint.roughness = 0.12
	return _keep(node)


## Creuse la sculpture d'un ovale.
func _dent(at: Vector3, size: Vector3, parent: Node3D = null) -> void:
	_hollows.append(["dent", parent if parent != null else _body, at, size, Color.BLACK])


## Trace un sillon (une ride, un pli).
func _groove(from: Vector3, to: Vector3, radius: float) -> void:
	_hollows.append(["groove", _body, from, to, Color(radius, 0, 0)])


## Teinte la surface dans un ovale.
func _tint(at: Vector3, size: Vector3, color: Color) -> void:
	_hollows.append(["tint", _body, at, size, color])


func _shine(node: MeshInstance3D, color: Color, energy: float) -> void:
	var glow := node.mesh.surface_get_material(0) as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = energy


# --- Formes ------------------------------------------------------------------------

## Détail peint : pas d'ombre ; fondu, il devient une simple teinte de la surface.
func _flat(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta(&"flat", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 28
	mesh.rings = 14
	var node: MeshInstance3D = _add(parent, mesh, at, color)
	node.scale = size
	return node


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return _keep(Props.box(parent, size, at, _paint(color)))


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 28
	return _add(parent, mesh, at, color)


func _cone(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = _cylinder(parent, at, radius, height, color)
	(node.mesh as CylinderMesh).top_radius = 0.0
	return node


func _ring(parent: Node3D, at: Vector3, inner: float, outer: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 32
	mesh.ring_segments = 12
	var node: MeshInstance3D = _add(parent, mesh, at, color)
	return _keep(node) if outer - inner < 0.03 else node


## Un bras, une patte, une moustache : un cylindre de `from` à `to`.
func _limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	return _taper(parent, from, to, radius, radius, color)


## Pareil, d'un rayon à un autre.
func _taper(parent: Node3D, from: Vector3, to: Vector3, from_radius: float, to_radius: float, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = _cylinder(parent, (from + to) / 2.0, from_radius, from.distance_to(to), color)
	(node.mesh as CylinderMesh).top_radius = to_radius
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	node.set_meta(&"round", true)
	if maxf(from_radius, to_radius) < (0.0075 if _stuff == Stuff.SKIN else 0.0165) and _stuff != Stuff.HAIR and _stuff != Stuff.SHELL:
		_keep(node)  # trop fin pour être sculpté
	return node


## Une forme tournée comme un vase : `profile` = (rayon, hauteur) de bas en haut,
## aplatie de `depth` d'avant en arrière.
func _lathe(parent: Node3D, at: Vector3, profile: Array[Vector2], depth: float, color: Color) -> MeshInstance3D:
	const SIDES: int = 32
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i: int in profile.size():
		var slope: Vector2 = profile[mini(i + 1, profile.size() - 1)] - profile[maxi(i - 1, 0)]
		for k: int in SIDES + 1:
			var angle: float = TAU * k / SIDES
			points.append(Vector3(cos(angle) * profile[i].x, profile[i].y, sin(angle) * profile[i].x * depth))
			normals.append(Vector3(cos(angle) * slope.y * depth, -slope.x * depth, sin(angle) * slope.y).normalized())
			if i > 0 and k > 0:
				var a: int = (i - 1) * (SIDES + 1) + k - 1
				var up: int = SIDES + 1
				indices.append_array([a, a + 1, a + up, a + 1, a + up + 1, a + up])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _paint(color))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	node.set_meta(&"profile", profile)
	node.set_meta(&"depth", depth)
	if _stuff != Stuff.NONE:
		node.set_meta(&"stuff", _stuff)
	return node


## Une peinture mate et usée.
func _paint(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = Props.plain(color, 0.72)
	if recorder.is_valid():
		material.set_meta(&"raw", color)
	return material


func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	mesh.material = _paint(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	if _stuff != Stuff.NONE:
		node.set_meta(&"stuff", _stuff)
	return node
