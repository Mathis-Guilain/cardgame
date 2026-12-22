class_name OpponentFigure
extends Node3D
## L'adversaire assis en face du joueur : une marionnette au trait noir, comme les dessins
## des cartes. Chaque `look` (EnemyPlan) donne un personnage. Il respire, cligne des yeux
## et ouvre la bouche quand il parle. Affichage seulement.

## Là où regarde la caméra quand il parle, au-dessus de ses mains.
const FACE := Vector3(0, 1.3, 0)
const LAMP_GLOW: float = 0.7

## Épaisseur du trait noir.
const INK: float = 0.013

const CREAM := Color(0.99, 0.95, 0.86)
const DARK := Color(0.07, 0.05, 0.06)
const STEEL := Color(0.68, 0.72, 0.75)

## Personnages humains : taille, couleurs, regard (`lid` : paupière, de 0 à 1) et humeur.
const PEOPLE: Dictionary = {
	&"child": { "size": 0.82, "skin": Color(0.98, 0.78, 0.62), "shirt": Color(0.95, 0.78, 0.3), "stripe": Color(0.86, 0.33, 0.27), "hair": Color(0.62, 0.32, 0.14), "iris": Color(0.3, 0.55, 0.35), "eye": 0.115, "lid": 0.0, "mood": 1.0 },
	&"mother": { "size": 1.0, "skin": Color(0.93, 0.72, 0.57), "shirt": Color(0.72, 0.27, 0.42), "stripe": null, "hair": Color(0.28, 0.14, 0.1), "iris": Color(0.42, 0.28, 0.16), "eye": 0.092, "lid": 0.32, "mood": 0.4 },
	&"collector": { "size": 1.0, "skin": Color(0.95, 0.8, 0.69), "shirt": Color(0.42, 0.5, 0.33), "stripe": null, "hair": Color(0.66, 0.5, 0.32), "iris": Color(0.3, 0.45, 0.6), "eye": 0.105, "lid": 0.12, "mood": 1.0 },
	&"old_man": { "size": 1.12, "skin": Color(0.83, 0.74, 0.65), "shirt": Color(0.17, 0.15, 0.22), "stripe": null, "hair": Color(0.9, 0.89, 0.86), "iris": Color(0.75, 0.62, 0.25), "eye": 0.085, "lid": 0.5, "mood": -1.0 },
	&"neighbor": { "size": 1.02, "skin": Color(0.97, 0.74, 0.6), "shirt": Color(0.42, 0.56, 0.72), "stripe": Color(0.35, 0.47, 0.64), "hair": Color(0.42, 0.29, 0.2), "iris": Color(0.3, 0.4, 0.5), "eye": 0.09, "lid": 0.4, "mood": 0.2 },
	&"mechanic": { "size": 1.05, "skin": Color(0.87, 0.66, 0.5), "shirt": Color(0.92, 0.88, 0.78), "stripe": null, "hair": Color(0.15, 0.11, 0.1), "iris": Color(0.35, 0.24, 0.16), "eye": 0.088, "lid": 0.36, "mood": -0.3 },
	&"furious_mechanic": { "size": 1.12, "skin": Color(0.93, 0.38, 0.28), "shirt": Color(0.92, 0.88, 0.78), "stripe": null, "hair": Color(0.15, 0.11, 0.1), "iris": Color(0.6, 0.1, 0.06), "eye": 0.11, "lid": 0.0, "mood": -1.0 },
	&"tin_soldier": { "size": 1.0, "skin": Color(0.95, 0.78, 0.64), "shirt": Color(0.76, 0.2, 0.17), "stripe": null, "hair": Color(0.2, 0.13, 0.1), "iris": Color(0.25, 0.4, 0.55), "eye": 0.1, "lid": 0.0, "mood": -0.4 },
	&"gnome": { "size": 0.8, "skin": Color(0.96, 0.78, 0.63), "shirt": Color(0.26, 0.43, 0.63), "stripe": null, "hair": Color(0.9, 0.6, 0.22), "iris": Color(0.35, 0.5, 0.3), "eye": 0.115, "lid": 0.0, "mood": 1.0 },
	&"lost_child": { "size": 0.74, "skin": Color(0.98, 0.83, 0.72), "shirt": Color(0.97, 0.97, 0.98), "stripe": Color(0.78, 0.83, 0.91), "hair": Color(0.48, 0.29, 0.19), "iris": Color(0.3, 0.45, 0.6), "eye": 0.115, "lid": 0.0, "mood": 1.0 },
}

var instant: bool = false
var look: StringName = &""

var _body: Node3D
var _tween: Tween
## Paupières (cachées sauf pendant un clin d'œil) et mâchoire (s'ouvre quand il parle).
var _lids: Array[MeshInstance3D] = []
var _jaw: Node3D
## Les phares de la voiture : elle fait des appels de phares quand elle « parle ».
var _headlamps: Array[StandardMaterial3D] = []
## Le disque de la platine géante (zone 6), qui tourne sans arrêt.
var _record: Node3D
## Vrai pendant que la projection brûle.
var _burning: bool = false
var _time: float = 0.0
var _talk_left: float = 0.0


## Fait apparaître le personnage (`look` vide ou inconnu : personne).
func arrive(new_look: StringName) -> void:
	_stop()
	if _body != null:
		_body.queue_free()
	_lids.clear()
	_jaw = null
	_headlamps.clear()
	_record = null
	_burning = false
	look = new_look
	_body = Node3D.new()
	add_child(_body)
	if PEOPLE.has(look):
		_build_person(look)
	elif look == &"neighbor_and_cat":
		_build_person(&"neighbor")
		var cat := Node3D.new()
		cat.scale = Vector3.ONE * 0.42
		cat.position = Vector3(0.7, 0.98, 0.0)
		_body.add_child(cat)
		_build_cat(cat)
	elif look == &"cat":
		_build_cat(_body)
	elif look == &"car":
		_build_car()
		for part: Node3D in _body.get_children():
			part.position.y -= 0.4
	elif look == &"hedgehog":
		_build_hedgehog(_body)
	elif look == &"bird":
		_build_bird(_body)
	elif look == &"hedgehog_and_bird":
		_build_hedgehog(_body)
		var bird := Node3D.new()
		bird.scale = Vector3.ONE * 0.45
		bird.position = Vector3(0.95, 0.75, 0.1)
		_body.add_child(bird)
		_build_bird(bird)
	elif look == &"mole":
		_build_mole()
	elif look == &"giant_plant":
		_build_plant()
	elif look == &"frozen_chicken":
		_build_chicken(_body)
	elif look == &"lobster":
		_build_lobster()
	elif look == &"egg":
		_build_egg(_body)
	elif look == &"chicken_and_egg":
		_build_chicken(_body)
		var egg := Node3D.new()
		egg.scale = Vector3.ONE * 0.4
		egg.position = Vector3(0.98, 0.1, 0.45)
		_body.add_child(egg)
		var jaw: Node3D = _jaw
		_build_egg(egg)
		_jaw = jaw
	elif look == &"snowman":
		_build_snowman()
	elif look == &"spinning_top":
		_build_top(_body)
	elif look == &"framed_portrait":
		_build_portrait()
	elif look == &"toy_box":
		_build_person(&"tin_soldier")
		var top := Node3D.new()
		top.scale = Vector3.ONE * 0.5
		top.position = Vector3(1.02, 0.02, 0.4)
		_body.add_child(top)
		var chin: Node3D = _jaw
		_build_top(top)
		_jaw = chin
	elif look == &"mirror":
		_build_mirror()
	elif look == &"rocking_horse":
		_build_horse(_body)
	elif look == &"picture_book":
		_build_book(_body)
	elif look == &"magic_lantern":
		_build_lantern()
	elif look == &"horse_and_book":
		_build_horse(_body)
		var book := Node3D.new()
		book.scale = Vector3.ONE * 0.48
		book.position = Vector3(1.12, 0.02, 0.35)
		_body.add_child(book)
		var muzzle: Node3D = _jaw
		_build_book(book)
		_jaw = muzzle
	elif look == &"turntable":
		_build_turntable()
	elif look == &"forgotten":
		_build_forgotten()
	elif look == &"thrown_away":
		_build_thrown_away()
	elif look == &"projection":
		_build_person(&"old_man")
		_project()
	Props.ink(_body, INK)
	visible = _body.get_child_count() > 0
	if instant or not visible:
		return
	_body.position = Vector3(0, 0, -2.0)
	_tween = create_tween()
	_tween.tween_property(_body, "position", Vector3.ZERO, Tempo.of(0.5)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Il quitte la table.
func leave() -> void:
	_stop()
	if instant or not visible:
		visible = false
		return
	_tween = create_tween()
	_tween.tween_property(_body, "position", Vector3(0, -0.4, -4.0), Tempo.of(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


## La projection brûle : elle s'étire en un trait de lumière, et il n'y a plus personne.
func burn(duration: float) -> void:
	_stop()
	if instant or not visible:
		visible = false
		return
	_burning = true
	_tween = create_tween().set_parallel(true)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var paint := (node as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if paint != null:
			_tween.tween_property(paint, "emission", Color(1.0, 0.85, 0.55), duration * 0.5)
			_tween.tween_property(paint, "emission_energy_multiplier", 4.0, duration * 0.5)
	_tween.tween_property(_body, "scale", Vector3(0.01, 1.5, 0.01), duration * 0.4).set_delay(duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void: visible = false)


## Petits hochements pendant qu'il parle.
func talk(duration: float) -> void:
	if instant or not visible:
		return
	_stop()
	_talk_left = duration
	_body.position = Vector3.ZERO
	_tween = create_tween()
	for i: int in maxi(int(duration / 0.36), 1):
		_tween.tween_property(_body, "position:y", 0.05, 0.18).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func _stop() -> void:
	_talk_left = 0.0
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
		_record.rotation.y -= delta * (5.0 if _talk_left > 0.0 else 1.6)
	if _burning:
		return
	if look == &"projection":  # une image qui saute
		_body.position.x = 0.025 * sin(_time * 40.0) if fmod(_time, 2.3) < 0.16 else 0.0
	_body.scale.y = 1.0 + 0.007 * sin(_time * 1.9)
	_body.rotation.z = 0.07 * sin(_time * 2.7) if look == &"spinning_top" else 0.0  # elle ne sait pas rester droite
	var blink: bool = fmod(_time, 3.7) < 0.13
	for lid: MeshInstance3D in _lids:
		lid.visible = blink
	for lamp: StandardMaterial3D in _headlamps:
		lamp.emission_energy_multiplier = LAMP_GLOW + (2.4 * maxf(sin(_time * 11.0), 0.0) if _talk_left > 0.0 else 0.0)
	if _jaw != null:
		_jaw.position.y = -0.075 * absf(sin(_time * 13.0)) if _talk_left > 0.0 else 0.0


# --- Les gens --------------------------------------------------------------------

func _build_person(who: StringName) -> void:
	var spec: Dictionary = PEOPLE[who]
	var size: float = spec["size"]
	var skin: Color = spec["skin"]
	var shirt: Color = spec["shirt"]
	var hair: Color = spec["hair"]
	var head := Vector3(0, 1.62 * size, 0.05)
	_torso(size, shirt, spec["stripe"])
	_limb(_body, Vector3(0, 1.1 * size, 0), head, 0.125, skin.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		_arm(side, size, skin, shirt, who == &"child" or who == &"mechanic" or who == &"furious_mechanic")
	# La tête : un crâne, des joues plus larges et un menton.
	_ball(_body, head + Vector3(0, 0.05, 0), Vector3(0.39, 0.42, 0.37), skin)
	_ball(_body, head + Vector3(0, -0.12, 0.02), Vector3(0.41, 0.31, 0.37), skin)
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.41, 0.0, 0.0), Vector3(0.07, 0.11, 0.08), skin.darkened(0.05))
		_flat(_ball(_body, head + Vector3(side * 0.25, -0.1, 0.315), Vector3(0.075, 0.05, 0.025), skin.lerp(Color(0.95, 0.3, 0.28), 0.4)))
	_ball(_body, head + Vector3(0, -0.02, 0.39), Vector3(0.085, 0.08, 0.09), skin.lerp(Color(0.95, 0.4, 0.32), 0.28))
	_eyes(_body, head + Vector3(0, 0.12, 0.3), 0.155, spec["eye"], spec["iris"], skin, spec["lid"])
	_mouth(head, skin, spec["mood"], who == &"furious_mechanic")
	match who:
		&"child": _dress_child(head, size, spec)
		&"lost_child": _dress_lost_child(head, hair)
		&"mother": _dress_mother(head, size, hair, shirt)
		&"collector": _dress_collector(head, size, hair)
		&"old_man": _dress_old_man(head, size, hair)
		&"neighbor": _dress_neighbor(head, size, hair)
		&"mechanic", &"furious_mechanic": _dress_mechanic(head, size, hair, who == &"furious_mechanic")
		&"tin_soldier": _dress_soldier(head, size, hair)
		&"gnome": _dress_gnome(head, size, hair)


## Le buste, tourné comme un vase, avec des rayures si `stripe` est une couleur.
func _torso(size: float, shirt: Color, stripe: Variant) -> void:
	var profile: Array[Vector2] = [Vector2(0.44, -0.4), Vector2(0.48, 0.05), Vector2(0.52, 0.3), Vector2(0.53, 0.5), Vector2(0.52, 0.7), Vector2(0.49, 0.88), Vector2(0.41, 1.02), Vector2(0.27, 1.13), Vector2(0.16, 1.18)]
	for i: int in profile.size() - 1:
		var band: Array[Vector2] = [profile[i] * size, profile[i + 1] * size]
		var color: Color = stripe if stripe is Color and i % 2 == 1 else shirt
		_lathe(_body, Vector3(0, 0, -0.04), band, 0.68, color)
	_ring(_body, Vector3(0, 1.17 * size, -0.01), 0.13 * size, 0.2 * size, shirt.lightened(0.25))


## Épaule, manche, poignet et une main à quatre doigts posée sur la table.
func _arm(side: float, size: float, skin: Color, shirt: Color, short_sleeve: bool) -> void:
	var shoulder := Vector3(side * 0.47, 0.96, -0.02) * size
	var elbow := Vector3(side * 0.84, 0.36, 0.26)
	var wrist := Vector3(side * 0.6, 0.13, 0.68)
	var forearm: Color = skin if short_sleeve else shirt
	_ball(_body, shoulder, Vector3.ONE * 0.165 * size, shirt)
	_limb(_body, shoulder, elbow, 0.13, shirt)
	_ball(_body, elbow, Vector3.ONE * 0.132, shirt)
	_limb(_body, elbow, wrist, 0.1 if short_sleeve else 0.115, forearm)
	_ball(_body, wrist, Vector3.ONE * (0.1 if short_sleeve else 0.128), forearm if short_sleeve else shirt.lightened(0.22))
	var hand := Vector3(side * 0.56, 0.085, 0.8)
	_ball(_body, hand, Vector3(0.125, 0.075, 0.125), skin)
	for i: int in 4:
		var x: float = hand.x + (i - 1.5) * 0.062
		_limb(_body, Vector3(x, 0.075, 0.85), Vector3(x + side * -0.01, 0.045, 0.98 - 0.025 * absf(i - 1.5)), 0.032, skin)
		_ball(_body, Vector3(x + side * -0.01, 0.045, 0.98 - 0.025 * absf(i - 1.5)), Vector3.ONE * 0.034, skin)
	_limb(_body, hand, hand + Vector3(-side * 0.15, -0.02, 0.06), 0.035, skin)


func _eyes(parent: Node3D, center: Vector3, gap: float, size: float, iris: Color, skin: Color, droop: float) -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = center + Vector3(side * gap, 0, 0)
		_ball(parent, at, Vector3(size, size * 1.12, size * 0.85), CREAM)
		_flat(_ball(parent, at + Vector3(-side * size * 0.12, -size * 0.12, size * 0.62), Vector3(0.56, 0.56, 0.3) * size, iris))
		_flat(_ball(parent, at + Vector3(-side * size * 0.12, -size * 0.12, size * 0.8), Vector3(0.32, 0.32, 0.16) * size, DARK))
		_flat(_ball(parent, at + Vector3(size * 0.1, size * 0.14, size * 0.9), Vector3.ONE * size * 0.12, Color.WHITE))
		if droop > 0.0:  # paupière lourde
			var heavy: MeshInstance3D = _ball(parent, at + Vector3(0, size * (1.15 - droop), 0.012), Vector3(size * 1.12, size * 0.75, size * 0.98), skin.darkened(0.14))
			heavy.rotation.x = 0.25
		var lid: MeshInstance3D = _ball(parent, at + Vector3(0, 0, 0.02), Vector3(size * 1.08, size * 1.2, size), skin.darkened(0.1))
		lid.visible = false
		_lids.append(lid)


## Une bouche en arc. `mood` : 1 = grand sourire, -1 = moue. `shouting` : grande ouverte.
func _mouth(head: Vector3, skin: Color, mood: float, shouting: bool) -> void:
	var line: Color = skin.darkened(0.68)
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	if shouting:
		_flat(_ball(_body, head + Vector3(0, -0.25, 0.32), Vector3(0.18, 0.1, 0.05), Color(0.2, 0.03, 0.04)))
		for i: int in 5:
			_flat(_box(_body, head + Vector3((i - 2) * 0.058, -0.19, 0.362), Vector3(0.05, 0.055, 0.02), CREAM))
			_flat(_box(_jaw, head + Vector3((i - 2) * 0.054, -0.3, 0.355), Vector3(0.046, 0.045, 0.02), CREAM))
		return
	for i: int in 7:
		var t: float = (i - 3) / 3.0
		var curve: float = 0.045 * mood * t * t
		var bead: MeshInstance3D = _ball(_jaw, head + Vector3(t * 0.13, -0.26 + curve, 0.345 - 0.03 * t * t), Vector3(0.028, 0.013, 0.015), line)
		bead.rotation.z = t * mood * 0.5
		_flat(bead)


func _brows(head: Vector3, color: Color, tilt: float, thick: float, height: float = 0.27) -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var x: float = 0.085 + i * 0.06
			_ball(_body, head + Vector3(side * x, height + tilt * (i - 1) * 0.05, 0.345 - 0.022 * i), Vector3(0.05, thick, 0.035), color)


func _dress_child(head: Vector3, size: float, spec: Dictionary) -> void:
	var hair: Color = spec["hair"]
	var cap: Color = spec["stripe"]
	for i: int in 7:  # la tignasse qui sort de la casquette
		var angle: float = -0.35 + i * (PI + 0.7) / 6.0
		_ball(_body, head + Vector3(cos(angle) * 0.38, 0.15, -sin(angle) * 0.3 + 0.03), Vector3(0.12, 0.14, 0.11), hair)
	for x: float in [-0.12, 0.02, 0.14]:
		_ball(_body, head + Vector3(x, 0.27, 0.32), Vector3(0.08, 0.055, 0.06), hair)
	_ball(_body, head + Vector3(0, 0.28, -0.02), Vector3(0.42, 0.29, 0.41), cap)
	_ball(_body, head + Vector3(0.0, 0.3, 0.38), Vector3(0.3, 0.035, 0.24), cap.darkened(0.2))
	_limb(_body, head + Vector3(0, 0.55, 0), head + Vector3(0, 0.68, 0), 0.02, STEEL)
	for side: float in [-1.0, 1.0]:  # l'hélice
		_ball(_body, head + Vector3(side * 0.12, 0.68, 0), Vector3(0.13, 0.018, 0.05), Color(0.35, 0.68, 0.85) if side > 0 else Color(0.98, 0.85, 0.4))
		for i: int in 3:
			_flat(_ball(_body, head + Vector3(side * (0.2 + 0.05 * i), -0.04 - 0.035 * (i % 2), 0.345 - 0.02 * i), Vector3.ONE * 0.012, Color(0.72, 0.42, 0.28)))
	# Une dent en moins, un pansement et une sucette.
	_flat(_box(_body, head + Vector3(0.03, -0.285, 0.34), Vector3(0.045, 0.045, 0.02), CREAM))
	_box(_body, head + Vector3(-0.27, 0.0, 0.29), Vector3(0.13, 0.05, 0.02), Color(0.95, 0.85, 0.68)).rotation = Vector3(0, -0.6, 0.5)
	_limb(_body, Vector3(0.62, 0.12, 0.86), Vector3(0.74, 0.52, 0.8), 0.014, CREAM)
	var candy := Vector3(0.76, 0.6, 0.8)
	_ball(_body, candy, Vector3(0.14, 0.14, 0.05), Color(0.95, 0.42, 0.6))
	_flat(_ring(_body, candy + Vector3(0, 0, 0.035), 0.055, 0.085, CREAM)).rotation.x = PI / 2.0
	_brows(head, hair, 0.25, 0.022, 0.3)


## Celui que le vieux monsieur a perdu : une tignasse, un épi, des joues roses.
func _dress_lost_child(head: Vector3, hair: Color) -> void:
	_ball(_body, head + Vector3(0, 0.24, -0.08), Vector3(0.43, 0.31, 0.4), hair)
	for i: int in 7:
		var angle: float = -0.3 + i * (PI + 0.6) / 6.0
		_ball(_body, head + Vector3(cos(angle) * 0.38, 0.12 + 0.03 * (i % 2), -sin(angle) * 0.28), Vector3(0.12, 0.17, 0.12), hair.lightened(0.04 * (i % 2)))
	for i: int in 5:
		_ball(_body, head + Vector3(-0.24 + 0.12 * i, 0.33 - 0.02 * (i % 2), 0.27), Vector3(0.1, 0.09, 0.08), hair.lightened(0.03 * i)).rotation.z = 0.4
	_limb(_body, head + Vector3(0.02, 0.5, -0.05), head + Vector3(0.12, 0.68, -0.03), 0.028, hair)
	_brows(head, hair, 0.35, 0.02, 0.29)


func _dress_mother(head: Vector3, size: float, hair: Color, shirt: Color) -> void:
	_ball(_body, head + Vector3(0, 0.2, -0.09), Vector3(0.45, 0.38, 0.4), hair)
	for i: int in 5:  # une frange balayée
		_ball(_body, head + Vector3(-0.27 + i * 0.13, 0.33 - 0.03 * absf(i - 1.2), 0.25), Vector3(0.13, 0.09, 0.12), hair.lightened(0.05 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.4, 0.05, -0.05), Vector3(0.11, 0.26, 0.15), hair)
		_ball(_body, head + Vector3(side * 0.44, -0.17, 0.05), Vector3.ONE * 0.05, Color(0.95, 0.78, 0.3))
		_limb(_body, head + Vector3(side * 0.24, 0.17, 0.33), head + Vector3(side * 0.31, 0.22, 0.32), 0.012, DARK)
	_ball(_body, head + Vector3(0, 0.62, -0.12), Vector3(0.24, 0.2, 0.22), hair)
	_ring(_body, head + Vector3(0, 0.5, -0.1), 0.13, 0.19, shirt.lightened(0.25))
	_limb(_body, head + Vector3(-0.3, 0.72, -0.05), head + Vector3(0.3, 0.55, -0.1), 0.014, Color(0.95, 0.8, 0.4))  # un crayon oublié
	_flat(_ball(_jaw, head + Vector3(0, -0.262, 0.352), Vector3(0.075, 0.032, 0.02), Color(0.8, 0.16, 0.2)))
	_brows(head, hair, 0.35, 0.018)
	for i: int in 9:  # collier de perles
		var angle: float = PI * (0.12 + 0.76 * i / 8.0)
		_ball(_body, Vector3(cos(angle) * 0.25, 1.13 - 0.12 * sin(angle), 0.1 + 0.22 * sin(angle)) * size, Vector3.ONE * 0.035, CREAM)
	# Le téléphone qu'elle ne lâche pas.
	_box(_body, Vector3(-0.56, 0.2, 0.9), Vector3(0.18, 0.32, 0.03), DARK.lightened(0.1)).rotation.x = -0.5
	_flat(_box(_body, Vector3(-0.56, 0.207, 0.918), Vector3(0.14, 0.24, 0.02), Color(0.55, 0.8, 0.95))).rotation.x = -0.5


func _dress_collector(head: Vector3, size: float, hair: Color) -> void:
	_ball(_body, head + Vector3(0, 0.17, -0.12), Vector3(0.42, 0.3, 0.36), hair)
	for i: int in 6:  # trois cheveux bien peignés, et le reste en bataille
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_ball(_body, head + Vector3(side * (0.36 + 0.03 * i), 0.1 + 0.06 * i, -0.04), Vector3(0.13, 0.11, 0.13), hair.lightened(0.04 * i))
	for i: int in 4:
		_limb(_body, head + Vector3(-0.24 + 0.05 * i, 0.38 + 0.02 * i, 0.2), head + Vector3(0.16 + 0.05 * i, 0.44, 0.1 - 0.05 * i), 0.018, hair)
	for side: float in [-1.0, 1.0]:
		var glass := head + Vector3(side * 0.16, 0.12, 0.42)
		_ring(_body, glass, 0.125, 0.16, Color(0.32, 0.18, 0.12)).rotation.x = PI / 2.0
		_limb(_body, glass + Vector3(side * 0.14, 0, 0), head + Vector3(side * 0.42, 0.06, 0.02), 0.014, Color(0.32, 0.18, 0.12))
	_limb(_body, head + Vector3(-0.04, 0.13, 0.43), head + Vector3(0.04, 0.13, 0.43), 0.016, Color(0.32, 0.18, 0.12))
	_brows(head, hair, 0.5, 0.025, 0.33)
	# Nœud papillon, gilet et loupe.
	for side: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = _cone(_body, Vector3(side * 0.1, 1.1 * size, 0.27), 0.085, 0.2, Color(0.8, 0.26, 0.2))
		wing.rotation.z = side * PI / 2.0
		_box(_body, Vector3(side * 0.24, 0.5 * size, 0.29), Vector3(0.16, 0.13, 0.05), Color(0.33, 0.4, 0.26))
		_box(_body, Vector3(side * 0.24, 0.58 * size, 0.31), Vector3(0.1, 0.13, 0.03), [Color(0.98, 0.82, 0.4), Color(0.5, 0.75, 0.85)][int(side > 0)])
	_ball(_body, Vector3(0, 1.1 * size, 0.3), Vector3.ONE * 0.05, Color(0.65, 0.18, 0.15))
	_buttons(size, Color(0.85, 0.7, 0.4))
	_limb(_body, Vector3(0.6, 0.1, 0.92), Vector3(0.76, 0.42, 0.86), 0.026, Color(0.32, 0.18, 0.12))
	_ring(_body, Vector3(0.82, 0.57, 0.84), 0.13, 0.17, Color(0.85, 0.68, 0.35)).rotation.x = PI / 2.0
	_flat(_ball(_body, Vector3(0.82, 0.57, 0.84), Vector3(0.13, 0.13, 0.015), Color(0.75, 0.9, 0.95)))


func _dress_old_man(head: Vector3, size: float, hair: Color) -> void:
	var felt := Color(0.12, 0.1, 0.15)
	_ball(_body, head + Vector3(0, 0.27, 0), Vector3(0.72, 0.045, 0.66), felt)
	_cylinder(_body, head + Vector3(0, 0.52, -0.02), 0.36, 0.48, felt.lightened(0.04))
	_ball(_body, head + Vector3(0, 0.76, -0.02), Vector3(0.37, 0.07, 0.37), felt.lightened(0.04))
	_cylinder(_body, head + Vector3(0, 0.34, -0.02), 0.375, 0.1, Color(0.48, 0.13, 0.15))
	_box(_body, head + Vector3(0.18, 0.42, 0.34), Vector3(0.14, 0.2, 0.015), CREAM).rotation.z = -0.2  # une carte dans le ruban
	for i: int in 9:  # la barbe
		var row: int = i / 3
		_ball(_body, head + Vector3((i % 3 - 1) * (0.2 - 0.055 * row), -0.36 - 0.17 * row, 0.2 + 0.03 * (1 - absi(i % 3 - 1))), Vector3(0.17 - 0.02 * row, 0.19, 0.13), hair.darkened(0.04 * row))
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.37, -0.12, 0.08), Vector3(0.1, 0.24, 0.13), hair)
		var lip: MeshInstance3D = _ball(_body, head + Vector3(side * 0.12, -0.17, 0.38), Vector3(0.16, 0.05, 0.06), hair)
		lip.rotation.z = -side * 0.3
		for i: int in 2:  # rides et cernes
			_flat(_limb(_body, head + Vector3(side * 0.1, 0.0 - 0.035 * i, 0.375), head + Vector3(side * 0.23, -0.01 - 0.035 * i, 0.345), 0.007, Color(0.5, 0.38, 0.36)))
		# Le grand manteau et son col relevé.
		var lapel: MeshInstance3D = _box(_body, Vector3(side * 0.2, 0.86 * size, 0.33), Vector3(0.17, 0.62, 0.04), Color(0.25, 0.21, 0.32))
		lapel.rotation = Vector3(-0.22, 0, side * 0.32)
		_ball(_body, Vector3(side * 0.22, 1.18 * size, -0.06), Vector3(0.14, 0.24, 0.2), Color(0.25, 0.21, 0.32))
	_brows(head, hair, -0.55, 0.045, 0.23)
	_buttons(size, Color(0.78, 0.6, 0.28), 0.36)
	# Son paquet de cartes, qui ne le quitte jamais.
	for i: int in 5:
		var card: MeshInstance3D = _box(_body, Vector3(-0.72 + 0.075 * i, 0.27 - 0.01 * absi(i - 2), 0.95 - 0.012 * i), Vector3(0.19, 0.3, 0.012), Color(0.49, 0.14, 0.19) if i % 2 == 0 else Color(0.43, 0.11, 0.16))
		card.rotation = Vector3(-0.35, 0, 0.36 - 0.18 * i)


func _dress_neighbor(head: Vector3, size: float, hair: Color) -> void:
	var trim := Color(0.95, 0.9, 0.78)
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.37, 0.08, -0.04), Vector3(0.1, 0.2, 0.22), hair)
		for i: int in 3:  # la moustache, sa fierté
			var part: MeshInstance3D = _ball(_body, head + Vector3(side * (0.06 + 0.085 * i), -0.15 + 0.02 * i * i, 0.39 - 0.035 * i), Vector3(0.09, 0.062 - 0.012 * i, 0.055), hair)
			part.rotation.z = side * 0.25 * i
		var lapel: MeshInstance3D = _box(_body, Vector3(side * 0.16, 0.84 * size, 0.335), Vector3(0.12, 0.7, 0.04), trim)
		lapel.rotation = Vector3(-0.2, 0, side * 0.34)
	for i: int in 3:  # la mèche rabattue
		_limb(_body, head + Vector3(-0.32, 0.27 + 0.05 * i, 0.08 - 0.06 * i), head + Vector3(0.3, 0.33 + 0.03 * i, 0.06 - 0.08 * i), 0.022, hair)
	_ball(_body, Vector3(0, 0.94 * size, 0.24), Vector3(0.13, 0.2, 0.09), Color(0.97, 0.74, 0.6))
	_brows(head, hair, 0.1, 0.03, 0.26)
	_ring(_body, Vector3(0, 0.38 * size, -0.04), 0.4, 0.56, trim).scale = Vector3(1, 0.6, 0.7)
	# Son café.
	_cylinder(_body, Vector3(0.62, 0.2, 0.93), 0.11, 0.26, Color(0.85, 0.35, 0.27))
	_flat(_cylinder(_body, Vector3(0.62, 0.332, 0.93), 0.09, 0.01, Color(0.25, 0.13, 0.08)))
	_ring(_body, Vector3(0.76, 0.2, 0.93), 0.045, 0.08, Color(0.85, 0.35, 0.27)).rotation.x = PI / 2.0


func _dress_mechanic(head: Vector3, size: float, hair: Color, furious: bool) -> void:
	var denim := Color(0.2, 0.34, 0.55)
	var cap: Color = Color(0.68, 0.16, 0.13) if furious else denim.darkened(0.1)
	_lathe(_body, Vector3(0, 0, -0.035), [Vector2(0.47, -0.4) * size, Vector2(0.505, 0.05) * size, Vector2(0.545, 0.3) * size, Vector2(0.55, 0.42) * size], 0.7, denim)
	_box(_body, Vector3(0, 0.62 * size, 0.34 * size), Vector3(0.5, 0.42, 0.06), denim)
	_box(_body, Vector3(0, 0.6 * size, 0.39 * size), Vector3(0.24, 0.18, 0.03), denim.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		_limb(_body, Vector3(side * 0.2, 0.8, 0.35) * size, Vector3(side * 0.25, 1.09, 0.08) * size, 0.045, denim)
		_ball(_body, Vector3(side * 0.2, 0.79, 0.385) * size, Vector3(0.05, 0.05, 0.025), Color(0.95, 0.78, 0.3))
		_ball(_body, head + Vector3(side * 0.37, 0.05, -0.03), Vector3(0.09, 0.2, 0.2), hair)
	_limb(_body, Vector3(0.05, 0.62, 0.42) * size, Vector3(0.12, 0.86, 0.43) * size, 0.024, STEEL)  # une clé dans la poche
	_ring(_body, Vector3(0.13, 0.9, 0.43) * size, 0.03, 0.065, STEEL).rotation.x = PI / 2.0
	_ball(_body, head + Vector3(0, 0.25, -0.03), Vector3(0.42, 0.28, 0.41), cap)
	_ball(_body, head + Vector3(0, 0.27, 0.38), Vector3(0.3, 0.035, 0.22), cap.darkened(0.2))
	_ball(_body, head + Vector3(0, 0.36, 0.34), Vector3(0.09, 0.08, 0.04), CREAM)
	for spot: Vector3 in [Vector3(0.24, -0.02, 0.33), Vector3(-0.2, -0.2, 0.34)]:  # du cambouis
		_flat(_ball(_body, head + spot, Vector3(0.06, 0.03, 0.012), Color(0.18, 0.14, 0.14))).rotation.z = 0.5
	if not furious:
		_brows(head, hair, -0.15, 0.03, 0.24)
		for i: int in 7:  # barbe de trois jours
			_flat(_ball(_body, head + Vector3((i - 3) * 0.075, -0.34 + 0.012 * absi(i - 3), 0.29 - 0.015 * absi(i - 3)), Vector3(0.022, 0.014, 0.01), hair.lightened(0.15)))
		return
	_brows(head, hair, -1.6, 0.045, 0.27)
	for side: float in [-1.0, 1.0]:
		for i: int in 3:  # la vapeur qui sort des oreilles
			_ball(_body, head + Vector3(side * (0.53 + 0.13 * i), 0.1 + 0.13 * i, 0), Vector3.ONE * (0.075 + 0.03 * i), Color(0.94, 0.93, 0.92))
	_flat(_limb(_body, head + Vector3(0.24, 0.33, 0.31), head + Vector3(0.3, 0.25, 0.29), 0.012, Color(0.6, 0.08, 0.06)))
	_limb(_body, Vector3(-0.6, 0.1, 0.92), Vector3(-0.95, 0.5, 0.86), 0.04, STEEL)
	_ring(_body, Vector3(-1.02, 0.58, 0.85), 0.05, 0.12, STEEL).rotation.x = PI / 2.0


func _buttons(size: float, color: Color, z: float = 0.345) -> void:
	for i: int in 3:
		_ball(_body, Vector3(0, (0.86 - 0.2 * i) * size, (z - 0.01 + 0.014 * i) * size), Vector3(0.034, 0.034, 0.02), color)


# --- Le chat -----------------------------------------------------------------------

func _build_cat(parent: Node3D) -> void:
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
	_ball(parent, head + Vector3(0, -0.07, 0.47), Vector3(0.06, 0.04, 0.035), Color(0.9, 0.42, 0.48))
	for x: float in [-0.11, 0.0, 0.11]:
		_flat(_limb(parent, head + Vector3(x, 0.4, 0.17), head + Vector3(x * 0.7, 0.25, 0.345), 0.026, dark))
	_ring(parent, Vector3(0, 0.83, 0.02), 0.31, 0.41, Color(0.78, 0.18, 0.2))
	_ball(parent, Vector3(0, 0.75, 0.42), Vector3.ONE * 0.085, Color(0.96, 0.78, 0.3))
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
		_headlamps.append(glow)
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
	_ball(parent, head + Vector3(0, -0.06, 0.64), Vector3(0.085, 0.075, 0.07), DARK)
	_eyes(parent, head + Vector3(0, 0.1, 0.34), 0.17, 0.105, Color(0.45, 0.28, 0.14), skin, 0.5)
	_animal_brows(parent, head + Vector3(0, 0.26, 0.4), 0.17, Color(0.33, 0.21, 0.14), 0.4)
	_beak_mouth(parent, head + Vector3(0, -0.27, 0.4), 0.1, -1.0, Color(0.4, 0.22, 0.16))
	_ball(parent, head + Vector3(-0.34, 0.62, -0.05), Vector3(0.17, 0.155, 0.17), Color(0.84, 0.24, 0.2))
	_limb(parent, head + Vector3(-0.34, 0.75, -0.05), head + Vector3(-0.3, 0.88, -0.05), 0.014, Color(0.35, 0.22, 0.14))
	_ball(parent, head + Vector3(-0.23, 0.84, -0.05), Vector3(0.09, 0.035, 0.05), Color(0.42, 0.66, 0.28))


## Rond, blasé, un nœud papillon et le regard de côté.
func _build_bird(parent: Node3D) -> void:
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
		var bow: MeshInstance3D = _cone(parent, Vector3(side * 0.12, 0.96, 0.42), 0.1, 0.22, Color(0.8, 0.22, 0.25))
		bow.rotation.z = side * PI / 2.0
	_ball(parent, Vector3(0, 0.96, 0.44), Vector3.ONE * 0.06, Color(0.65, 0.15, 0.18))
	for i: int in 3:  # la houppette
		var plume: MeshInstance3D = _ball(parent, head + Vector3((i - 1) * 0.1, 0.52 - 0.04 * absi(i - 1), -0.02), Vector3(0.05, 0.2, 0.05), dark)
		plume.rotation.z = (1 - i) * 0.5
	_eyes(parent, head + Vector3(0, 0.08, 0.31), 0.19, 0.14, Color(0.85, 0.6, 0.2), dark, 0.62)
	var top: MeshInstance3D = _cone(parent, head + Vector3(0, -0.08, 0.55), 0.13, 0.36, beak)
	top.rotation.x = PI / 2.0
	var jaw := Node3D.new()
	parent.add_child(jaw)
	_jaw = jaw
	var low: MeshInstance3D = _cone(jaw, head + Vector3(0, -0.15, 0.5), 0.1, 0.24, beak.darkened(0.2))
	low.rotation.x = PI / 2.0


## Elle sort de la table, casque de mineur sur la tête et lunettes en cul de bouteille.
func _build_mole() -> void:
	var fur := Color(0.31, 0.27, 0.33)
	var pink := Color(0.92, 0.65, 0.62)
	var earth := Color(0.36, 0.23, 0.15)
	var head := Vector3(0, 1.2, 0.12)
	_lathe(_body, Vector3(0, 0, -0.04), [Vector2(0.62, -0.5), Vector2(0.64, 0.2), Vector2(0.6, 0.7), Vector2(0.52, 1.1), Vector2(0.36, 1.45), Vector2(0.12, 1.6)], 0.82, fur)
	for i: int in 11:  # la motte de terre qu'elle a soulevée
		var angle: float = PI * i / 10.0
		_ball(_body, Vector3(cos(angle) * 0.8, 0.04, 0.35 + sin(angle) * 0.42), Vector3(0.17 + 0.04 * (i % 3), 0.12 + 0.05 * (i % 2), 0.16), earth.lightened(0.05 * (i % 3)))
	_ball(_body, head + Vector3(0, -0.12, 0.34), Vector3(0.29, 0.2, 0.24), pink)
	_ball(_body, head + Vector3(0, -0.03, 0.58), Vector3(0.12, 0.09, 0.08), Color(0.85, 0.36, 0.36))
	_eyes(_body, head + Vector3(0, 0.14, 0.33), 0.2, 0.075, Color(0.2, 0.15, 0.18), fur, 0.2)
	for side: float in [-1.0, 1.0]:
		var glass := head + Vector3(side * 0.2, 0.14, 0.45)
		_ring(_body, glass, 0.13, 0.18, Color(0.75, 0.58, 0.28)).rotation.x = PI / 2.0
		_limb(_body, glass + Vector3(side * 0.16, 0, 0), head + Vector3(side * 0.5, 0.1, 0.0), 0.02, Color(0.75, 0.58, 0.28))
		for i: int in 3:
			_limb(_body, head + Vector3(side * 0.2, -0.12, 0.5), head + Vector3(side * 0.62, -0.2 + 0.09 * i, 0.44), 0.006, CREAM)
		_limb(_body, Vector3(side * 0.56, 0.72, 0.1), Vector3(side * 0.66, 0.2, 0.62), 0.13, fur)
		var paw := Vector3(side * 0.62, 0.12, 0.76)
		_ball(_body, paw, Vector3(0.2, 0.09, 0.17), pink)
		for i: int in 4:  # de grosses griffes
			var claw: MeshInstance3D = _cone(_body, paw + Vector3((i - 1.5) * 0.095, -0.01, 0.23), 0.036, 0.2, CREAM)
			claw.rotation.x = PI / 2.0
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
	var stem := Color(0.27, 0.47, 0.24)
	var petal := Color(0.76, 0.2, 0.34)
	var flesh := Color(0.42, 0.07, 0.15)
	var head := Vector3(0, 1.45, 0.05)
	_cylinder(_body, Vector3(0, -0.15, -0.35), 0.85, 0.5, Color(0.66, 0.33, 0.21))
	_ring(_body, Vector3(0, 0.1, -0.35), 0.78, 0.98, Color(0.74, 0.4, 0.26))
	var before := Vector3(0, 0.05, -0.35)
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

## Plumé, givré, l'étiquette de la promotion encore sur l'aile.
func _build_chicken(parent: Node3D) -> void:
	var skin := Color(0.95, 0.8, 0.67)
	var dark: Color = skin.darkened(0.14)
	var snow := Color(0.94, 0.98, 1.0)
	var head := Vector3(0, 1.36, 0.14)
	_lathe(parent, Vector3(0, 0, -0.05), [Vector2(0.5, -0.5), Vector2(0.68, 0.05), Vector2(0.7, 0.35), Vector2(0.52, 0.7), Vector2(0.27, 0.95), Vector2(0.2, 1.2)], 0.85, skin)
	_ball(parent, head, Vector3(0.33, 0.35, 0.32), skin)
	for i: int in 14:  # la chair de poule
		var angle: float = i * 2.4
		_ball(parent, Vector3(0.42 * sin(angle), 0.18 + 0.045 * i, 0.4 + 0.1 * cos(angle) - 0.012 * i), Vector3.ONE * 0.022, dark)
	for i: int in 3:  # la crête, molle
		_ball(parent, head + Vector3(0.05 * i, 0.38 - 0.05 * i, 0.1 - 0.12 * i), Vector3(0.05, 0.12, 0.09), Color(0.78, 0.25, 0.24))
	_eyes(parent, head + Vector3(0, 0.08, 0.24), 0.14, 0.105, Color(0.55, 0.4, 0.2), skin, 0.75)
	var beak := Color(0.95, 0.65, 0.23)
	_cone(parent, head + Vector3(0, -0.07, 0.42), 0.1, 0.26, beak).rotation.x = PI / 2.0
	var jaw := Node3D.new()
	parent.add_child(jaw)
	_jaw = jaw
	_cone(jaw, head + Vector3(0, -0.14, 0.38), 0.07, 0.18, beak.darkened(0.2)).rotation.x = PI / 2.0
	for x: float in [-0.04, 0.04]:
		_ball(jaw, head + Vector3(x, -0.25, 0.32), Vector3(0.04, 0.09, 0.04), Color(0.78, 0.25, 0.24))
	for side: float in [-1.0, 1.0]:  # les ailes, coudes sur la table
		_limb(parent, Vector3(side * 0.6, 0.55, 0.1), Vector3(side * 0.82, 0.16, 0.4), 0.12, skin)
		_ball(parent, Vector3(side * 0.82, 0.16, 0.4), Vector3.ONE * 0.13, skin)
		_limb(parent, Vector3(side * 0.82, 0.16, 0.4), Vector3(side * 0.4, 0.12, 0.72), 0.085, skin)
		_ball(parent, Vector3(side * 0.36, 0.11, 0.74), Vector3(0.14, 0.08, 0.1), dark)
	_ball(parent, head + Vector3(0, 0.27, -0.03), Vector3(0.26, 0.12, 0.24), snow)
	for i: int in 5:  # des stalactites sous le menton et les coudes
		_cone(parent, Vector3(-0.68 + 0.34 * i, 0.5 - 0.08 * (i % 2), 0.42 - 0.1 * absi(i - 2)), 0.028, 0.17, Color(0.7, 0.9, 1.0)).rotation.x = PI
	var tag: MeshInstance3D = _box(parent, Vector3(-0.66, 0.68, 0.36), Vector3(0.36, 0.24, 0.02), Color(1.0, 0.87, 0.3))
	tag.rotation = Vector3(-0.1, 0.15, 0.25)
	for i: int in 2:
		var line: MeshInstance3D = _flat(_box(parent, Vector3(-0.65, 0.71 - 0.07 * i, 0.375), Vector3(0.24 - 0.07 * i, 0.03, 0.01), Color(0.8, 0.2, 0.17)))
		line.rotation = tag.rotation


## Digne, les pinces attachées par des élastiques, une serviette autour du cou.
func _build_lobster() -> void:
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
	var napkin := Color(0.97, 0.97, 0.94)
	_ring(_body, Vector3(0, 0.98, -0.03), 0.38, 0.52, napkin).scale = Vector3(1, 1, 0.88)
	for i: int in 3:
		_ball(_body, Vector3((i - 1) * 0.14, 0.76 - 0.06 * (1 - absi(i - 1)), 0.42), Vector3(0.13, 0.22, 0.04), napkin)
	_flat(_ball(_body, Vector3(0.09, 0.72, 0.465), Vector3(0.035, 0.03, 0.01), Color(0.95, 0.75, 0.3)))


## Un œuf dans son coquetier, un petit bonnet de laine, une fêlure qui s'agrandit.
func _build_egg(parent: Node3D) -> void:
	var shell := Color(0.98, 0.92, 0.82)
	var wool := Color(0.45, 0.62, 0.86)
	var head := Vector3(0, 0.98, 0.1)
	_lathe(parent, Vector3(0, -0.02, 0.05), [Vector2(0.42, 0.0), Vector2(0.18, 0.1), Vector2(0.2, 0.18), Vector2(0.56, 0.42), Vector2(0.62, 0.58)], 1.0, Color(0.55, 0.5, 0.64))
	_ring(parent, Vector3(0, 0.56, 0.05), 0.56, 0.66, Color(0.68, 0.63, 0.77))
	_lathe(parent, Vector3(0, 0, 0.05), [Vector2(0.3, 0.3), Vector2(0.56, 0.55), Vector2(0.62, 0.85), Vector2(0.56, 1.2), Vector2(0.4, 1.5), Vector2(0.2, 1.66), Vector2(0.02, 1.7)], 0.95, shell)
	for spot: Vector3 in [Vector3(0.36, 0.78, 0.5), Vector3(-0.42, 0.95, 0.44), Vector3(0.3, 1.25, 0.46), Vector3(-0.2, 0.68, 0.6)]:
		_flat(_ball(parent, spot, Vector3(0.05, 0.04, 0.02), Color(0.86, 0.72, 0.55)))
	_eyes(parent, head + Vector3(0, 0.12, 0.47), 0.2, 0.14, Color(0.5, 0.4, 0.65), shell, 0.0)
	_animal_brows(parent, head + Vector3(0, 0.34, 0.47), 0.2, Color(0.6, 0.47, 0.34), -0.3)
	_beak_mouth(parent, head + Vector3(0, -0.14, 0.58), 0.07, -1.0, Color(0.5, 0.2, 0.2))
	var crack: Array[Vector3] = [Vector3(0.52, 1.2, 0.27), Vector3(0.44, 1.08, 0.42), Vector3(0.52, 0.98, 0.36), Vector3(0.44, 0.86, 0.48), Vector3(0.5, 0.74, 0.4)]
	for i: int in 4:
		_flat(_limb(parent, crack[i], crack[i + 1], 0.011, DARK))
	_ball(parent, Vector3(0, 1.55, 0.05), Vector3(0.43, 0.3, 0.42), wool)
	_ring(parent, Vector3(0, 1.45, 0.05), 0.34, 0.5, wool.lightened(0.25))
	_ball(parent, Vector3(0.05, 1.9, 0.05), Vector3.ONE * 0.12, CREAM)


## Le bonhomme de neige : immense, le chapeau trop petit, il lui manque un bouton.
func _build_snowman() -> void:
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
	# Des yeux de charbon, avec quelque chose qui brille tout au fond.
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.21, 0.12, 0.44), Vector3(0.125, 0.14, 0.09), coal)
		var spark: MeshInstance3D = _flat(_ball(_body, head + Vector3(side * 0.2, 0.12, 0.53), Vector3(0.035, 0.035, 0.015), Color(0.55, 0.9, 1.0)))
		var glow := spark.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(0.45, 0.85, 1.0)
		glow.emission_energy_multiplier = 2.2
		_limb(_body, head + Vector3(side * 0.08, 0.27, 0.47), head + Vector3(side * 0.38, 0.38, 0.36), 0.03, bark)
		var lid: MeshInstance3D = _ball(_body, head + Vector3(side * 0.21, 0.12, 0.47), Vector3(0.14, 0.155, 0.1), snow)
		lid.visible = false
		_lids.append(lid)
	var nose: MeshInstance3D = _cone(_body, head + Vector3(0.03, -0.03, 0.75), 0.095, 0.55, Color(0.93, 0.5, 0.17))
	nose.rotation = Vector3(PI / 2.0 + 0.08, 0, 0)
	for i: int in 3:
		_ring(_body, head + Vector3(0.03, -0.03, 0.58 + 0.09 * i), 0.075 - 0.015 * i, 0.09 - 0.015 * i, Color(0.78, 0.38, 0.12)).rotation.x = PI / 2.0
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	for i: int in 9:  # un sourire de cailloux, trop large
		var t: float = (i - 4) / 4.0
		_ball(_jaw, head + Vector3(t * 0.4, -0.27 + 0.2 * t * t, 0.475 - 0.16 * t * t), Vector3(0.042, 0.046, 0.035), coal)
	var scarf := Color(0.72, 0.17, 0.2)
	_ring(_body, Vector3(0, 1.33, -0.08), 0.4, 0.66, scarf).scale = Vector3(1, 1.1, 0.95)
	for i: int in 4:
		var stripe: MeshInstance3D = _box(_body, Vector3(-0.38 - 0.02 * i, 1.12 - 0.17 * i, 0.5 + 0.02 * i), Vector3(0.24, 0.17, 0.06), scarf if i % 2 == 0 else CREAM)
		stripe.rotation = Vector3(-0.12, -0.2, -0.1)
	for y: float in [1.02, 0.52]:  # le bouton du milieu est tombé
		_ball(_body, Vector3(0, y, 0.5 if y > 0.9 else 0.47), Vector3(0.075, 0.075, 0.05), coal)
	_flat(_ball(_body, Vector3(0, 0.77, 0.535), Vector3(0.05, 0.05, 0.02), shade))
	_ball(_body, Vector3(0.3, 0.05, 0.86), Vector3(0.08, 0.035, 0.08), coal)  # il est là, sur la table
	for side: float in [-1.0, 1.0]:  # des branches, avec de vrais doigts
		var elbow := Vector3(side * 1.25, 0.72, 0.05)
		var hand := Vector3(side * 0.92, 0.14, 0.72)
		_limb(_body, Vector3(side * 0.72, 1.0, -0.1), elbow, 0.055, bark)
		_ball(_body, elbow, Vector3.ONE * 0.06, bark)
		_limb(_body, elbow, hand, 0.045, bark)
		_limb(_body, elbow, elbow + Vector3(side * 0.2, 0.2, 0.02), 0.025, bark)
		for i: int in 4:
			_limb(_body, hand, hand + Vector3(side * (0.09 - 0.11 * i), -0.05, 0.2 - 0.02 * absi(i - 1)), 0.024, bark)
	_cylinder(_body, head + Vector3(0.1, 0.47, -0.02), 0.44, 0.045, coal).rotation.z = -0.16
	_cylinder(_body, head + Vector3(0.15, 0.7, -0.02), 0.28, 0.44, coal).rotation.z = -0.16
	_cylinder(_body, head + Vector3(0.115, 0.55, -0.02), 0.29, 0.1, scarf).rotation.z = -0.16
	_ball(_body, head + Vector3(0.19, 0.93, -0.02), Vector3(0.24, 0.06, 0.24), snow)


# --- Les objets du grenier -----------------------------------------------------------

## Un grand shako, des épaulettes, une moustache de cire, et de la peinture qui s'écaille.
func _dress_soldier(head: Vector3, size: float, hair: Color) -> void:
	var gold := Color(0.93, 0.72, 0.28)
	var black := Color(0.13, 0.12, 0.16)
	_cylinder(_body, head + Vector3(0, 0.58, -0.02), 0.36, 0.62, black)
	_ball(_body, head + Vector3(0, 0.89, -0.02), Vector3(0.36, 0.08, 0.36), black)
	_cylinder(_body, head + Vector3(0, 0.3, -0.02), 0.385, 0.1, gold)
	_ball(_body, head + Vector3(0, 0.27, 0.3), Vector3(0.3, 0.03, 0.2), black)
	_ball(_body, head + Vector3(0, 0.6, 0.34), Vector3(0.11, 0.13, 0.03), gold)
	for i: int in 3:  # le plumet
		_ball(_body, head + Vector3(0.02 * i, 1.0 + 0.11 * i, 0.05), Vector3(0.09 - 0.015 * i, 0.12, 0.09 - 0.015 * i), Color(0.85, 0.24, 0.2) if i < 2 else CREAM)
	for side: float in [-1.0, 1.0]:
		var whisker: MeshInstance3D = _ball(_body, head + Vector3(side * 0.12, -0.13, 0.4), Vector3(0.14, 0.045, 0.05), hair)
		whisker.rotation.z = side * 0.28
		_ball(_body, head + Vector3(side * 0.25, -0.07, 0.36), Vector3.ONE * 0.04, hair)
		_cylinder(_body, Vector3(side * 0.47, 1.06, -0.02) * size, 0.17, 0.06, gold)
		for i: int in 5:
			var angle: float = PI * i / 4.0
			_limb(_body, Vector3(side * 0.47 + 0.15 * cos(angle), 1.04, 0.13 * sin(angle)) * size, Vector3(side * 0.47 + 0.17 * cos(angle), 0.92, 0.15 * sin(angle)) * size, 0.022, gold)
		_limb(_body, Vector3(side * 0.36, 1.0, 0.24) * size, Vector3(-side * 0.32, 0.36, 0.32) * size, 0.05, CREAM)  # les baudriers croisés
		_limb(_body, head + Vector3(side * 0.33, 0.26, 0.2), head + Vector3(side * 0.16, -0.36, 0.3), 0.014, gold)
	_ball(_body, Vector3(0, 0.68, 0.36) * size, Vector3(0.1, 0.1, 0.03), gold)
	_brows(head, hair, 0.55, 0.028)
	for spot: Vector3 in [Vector3(0.28, 0.5, 0.31), Vector3(-0.3, 0.85, 0.26), Vector3(0.2, 0.22, 0.33)]:  # le plomb dessous
		_flat(_ball(_body, spot * size, Vector3(0.05, 0.035, 0.015), Color(0.55, 0.6, 0.64)))
	# Le fusil, posé contre son épaule.
	_limb(_body, Vector3(0.74, 0.1, 0.62), Vector3(0.8, 1.05, 0.3), 0.045, Color(0.5, 0.31, 0.18))
	_limb(_body, Vector3(0.8, 1.05, 0.3), Vector3(0.84, 1.75, 0.08), 0.026, STEEL)


## Un bonnet pointu, des couettes, un sourire peint qui ne bouge pas. Et le sécateur.
func _dress_gnome(head: Vector3, size: float, hair: Color) -> void:
	var red := Color(0.78, 0.22, 0.18)
	var hat: MeshInstance3D = _cone(_body, head + Vector3(0.06, 0.72, -0.05), 0.43, 1.0, red)
	hat.rotation.z = -0.12
	_ring(_body, head + Vector3(0, 0.25, -0.02), 0.33, 0.46, red.darkened(0.22))
	for side: float in [-1.0, 1.0]:
		for i: int in 4:  # les nattes
			_ball(_body, head + Vector3(side * (0.4 + 0.02 * i), -0.08 - 0.14 * i, 0.04 + 0.03 * i), Vector3.ONE * (0.11 - 0.012 * i), hair.darkened(0.08 * (i % 2)))
		_ball(_body, head + Vector3(side * 0.47, -0.6, 0.14), Vector3.ONE * 0.05, Color(0.95, 0.85, 0.4))
		_ball(_body, head + Vector3(side * 0.18, 0.25, 0.3), Vector3(0.2, 0.09, 0.1), hair)
		_flat(_ball(_body, head + Vector3(side * 0.27, -0.11, 0.33), Vector3(0.085, 0.07, 0.02), Color(0.93, 0.45, 0.42)))
	_flat(_ball(_body, head + Vector3(0, -0.24, 0.35), Vector3(0.19, 0.065, 0.03), CREAM))
	for i: int in 5:
		_flat(_box(_body, head + Vector3(-0.12 + 0.06 * i, -0.24, 0.38), Vector3(0.008, 0.09, 0.008), DARK))
	var cracks: Array[Vector3] = [Vector3(-0.3, 0.12, 0.27), Vector3(-0.24, 0.02, 0.34), Vector3(-0.29, -0.05, 0.31), Vector3(-0.22, -0.16, 0.35)]
	for i: int in 3:  # une fêlure dans la peinture
		_flat(_limb(_body, head + cracks[i], head + cracks[i + 1], 0.009, DARK))
	_brows(head, hair, -0.35, 0.02)
	_box(_body, Vector3(0, 0.4 * size, 0.33), Vector3(0.62, 0.09, 0.06), Color(0.3, 0.18, 0.12))
	_box(_body, Vector3(0, 0.4 * size, 0.365), Vector3(0.15, 0.13, 0.03), Color(0.93, 0.76, 0.3))
	# Le sécateur, ouvert, dans la main droite ; la fleur en plastique est couchée à côté.
	for side: float in [-1.0, 1.0]:
		_limb(_body, Vector3(0.56, 0.12, 0.86), Vector3(0.56 + side * 0.09, 0.02, 1.08), 0.026, Color(0.8, 0.25, 0.2))
		var blade: MeshInstance3D = _ball(_body, Vector3(0.56 - side * 0.09, 0.36, 0.78), Vector3(0.045, 0.24, 0.02), STEEL)
		blade.rotation.z = side * 0.35
	_limb(_body, Vector3(-0.15, 0.04, 0.95), Vector3(-0.62, 0.05, 1.05), 0.015, Color(0.3, 0.55, 0.25))
	for i: int in 5:
		var angle: float = TAU * i / 5.0
		_ball(_body, Vector3(-0.7 + 0.075 * cos(angle), 0.06, 1.07 + 0.075 * sin(angle)), Vector3(0.05, 0.02, 0.05), CREAM)
	_ball(_body, Vector3(-0.7, 0.08, 1.07), Vector3(0.045, 0.025, 0.045), Color(0.95, 0.78, 0.3))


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
	_ball(_body, middle + Vector3(0, -0.72, 0.02), Vector3(0.62, 0.52, 0.1), suit)
	var collar: MeshInstance3D = _cone(_body, middle + Vector3(0, -0.42, 0.1), 0.2, 0.34, CREAM)
	collar.rotation.x = PI
	collar.scale.z = 0.25
	for side: float in [-1.0, 1.0]:
		_ball(_body, middle + Vector3(side * 0.09, -0.36, 0.15), Vector3(0.09, 0.06, 0.04), Color(0.55, 0.16, 0.22))
	var head := middle + Vector3(0, 0.2, 0.02)
	_ball(_body, head + Vector3(0, 0.12, -0.02), Vector3(0.42, 0.46, 0.09), silver)
	_ball(_body, head, Vector3(0.35, 0.44, 0.13), skin)
	for side: float in [-1.0, 1.0]:
		_ball(_body, head + Vector3(side * 0.34, -0.12, 0.03), Vector3(0.1, 0.22, 0.09), silver)  # des favoris
	_eyes(_body, head + Vector3(0, 0.07, 0.1), 0.145, 0.095, Color(0.35, 0.45, 0.4), skin, 0.4)
	_animal_brows(_body, head + Vector3(0, 0.24, 0.13), 0.15, silver, 0.3)
	_ball(_body, head + Vector3(0, -0.05, 0.15), Vector3(0.055, 0.1, 0.07), skin.darkened(0.06))
	for side: float in [-1.0, 1.0]:
		var whisker: MeshInstance3D = _ball(_body, head + Vector3(side * 0.1, -0.17, 0.15), Vector3(0.12, 0.045, 0.04), silver)
		whisker.rotation.z = -side * 0.3
	_beak_mouth(_body, head + Vector3(0, -0.27, 0.13), 0.07, -1.0, Color(0.45, 0.16, 0.16))
	_ring(_body, head + Vector3(0.145, 0.07, 0.2), 0.1, 0.125, gold).rotation.x = PI / 2.0  # le monocle
	for side: float in [-1.0, 1.0]:  # il a passé les bras par-dessus le cadre
		_limb(_body, middle + Vector3(side * 0.5, -0.6, 0.1), Vector3(side * 0.62, 0.3, 0.5), 0.12, suit)
		_limb(_body, Vector3(side * 0.62, 0.3, 0.5), Vector3(side * 0.48, 0.1, 0.8), 0.1, suit)
		_ball(_body, Vector3(side * 0.47, 0.1, 0.8), Vector3(0.12, 0.08, 0.06), CREAM)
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
	_ball(_body, middle, Vector3(1.02, 1.36, 0.07), glass)
	for i: int in 3:  # la profondeur : plus on regarde, plus c'est sombre
		_flat(_ball(_body, middle + Vector3(0, -0.04 * i, 0.03 + 0.012 * i), Vector3(0.88 - 0.2 * i, 1.2 - 0.24 * i, 0.055), glass.darkened(0.25 + 0.2 * i)))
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
		var eye: MeshInstance3D = _flat(_ball(_body, middle + Vector3(side * 0.34, 0.36, 0.1), Vector3(0.16, 0.2, 0.03), Color(0.93, 0.96, 1.0)))
		var glow := eye.mesh.surface_get_material(0) as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission = Color(0.75, 0.88, 1.0)
		glow.emission_energy_multiplier = 0.7
		_flat(_ball(_body, middle + Vector3(side * 0.31, 0.32, 0.13), Vector3(0.06, 0.085, 0.015), DARK))
		var lid: MeshInstance3D = _flat(_ball(_body, middle + Vector3(side * 0.34, 0.36, 0.115), Vector3(0.18, 0.22, 0.035), glass.darkened(0.3)))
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
	for i: int in 9:  # la crinière
		_ball(parent, head + Vector3(0.12 * sin(i * 2.2), 0.46 - 0.1 * i, 0.2 - 0.09 * i), Vector3(0.17, 0.16, 0.15), mane.lightened(0.05 * (i % 2)))
	_eyes(parent, head + Vector3(0, 0.08, 0.27), 0.17, 0.125, Color(0.35, 0.5, 0.3), coat, 0.0)
	_animal_brows(parent, head + Vector3(0, 0.27, 0.3), 0.17, mane, 0.25)
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	_flat(_ball(_jaw, head + Vector3(0, -0.68, 0.42), Vector3(0.15, 0.045, 0.06), Color(0.4, 0.12, 0.12)))
	for i: int in 4:  # toutes ses dents
		_flat(_box(_jaw, head + Vector3(-0.09 + 0.06 * i, -0.665, 0.475), Vector3(0.052, 0.06, 0.02), CREAM))


## Un livre d'images ouvert, debout : un œil par page, et un marque-page en guise de langue.
func _build_book(parent: Node3D) -> void:
	var cover := Color(0.2, 0.42, 0.56)
	var paper := Color(0.98, 0.93, 0.8)
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 1.14, 0)
		leaf.rotation = Vector3(-0.12, -side * 0.34, 0)
		parent.add_child(leaf)
		_box(leaf, Vector3(side * 0.6, 0, -0.08), Vector3(1.24, 1.72, 0.08), cover)
		for i: int in 3:  # les pages
			_box(leaf, Vector3(side * (0.56 - 0.015 * i), 0, -0.02 + 0.03 * i), Vector3(1.12 - 0.03 * i, 1.6 - 0.03 * i, 0.03), paper.darkened(0.06 * (2 - i)))
		var top: float = 0.072
		if side < 0.0:  # une montagne et un soleil
			for k: int in 3:
				var hill: MeshInstance3D = _flat(_cone(leaf, Vector3(-0.85 + 0.27 * k, -0.42 + 0.05 * (k % 2), top), 0.2, 0.34 + 0.1 * (k % 2), Color(0.5, 0.72, 0.45).darkened(0.1 * k)))
				hill.scale.z = 0.05
			_flat(_ball(leaf, Vector3(-0.92, 0.6, top), Vector3(0.1, 0.1, 0.01), Color(0.97, 0.75, 0.3)))
		else:  # une petite maison
			_flat(_box(leaf, Vector3(0.62, -0.46, top), Vector3(0.34, 0.26, 0.012), Color(0.9, 0.56, 0.44)))
			var gable: MeshInstance3D = _flat(_cone(leaf, Vector3(0.62, -0.24, top), 0.25, 0.2, Color(0.6, 0.24, 0.24)))
			gable.scale.z = 0.05
			_flat(_box(leaf, Vector3(0.62, -0.51, top + 0.008), Vector3(0.08, 0.16, 0.01), Color(0.4, 0.2, 0.18)))
		for k: int in 2:
			_flat(_box(leaf, Vector3(side * 0.56, -0.68 - 0.07 * k, top), Vector3(0.8 - 0.2 * k, 0.022, 0.008), Color(0.6, 0.5, 0.4)))
		for k: int in 4:  # ses doigts tiennent la table
			_ball(parent, Vector3(side * (0.62 + 0.11 * k), 0.08, 0.72), Vector3(0.05, 0.06, 0.12), cover.lightened(0.1))
		_limb(parent, Vector3(side * 0.95, 0.5, 0.1), Vector3(side * 0.8, 0.1, 0.62), 0.06, cover)
	_limb(parent, Vector3(0, 0.3, -0.1), Vector3(0, 2.0, -0.18), 0.09, cover.darkened(0.2))
	_eyes(parent, Vector3(0, 1.45, 0.16), 0.36, 0.19, Color(0.6, 0.35, 0.2), paper, 0.1)
	_animal_brows(parent, Vector3(0, 1.78, 0.2), 0.38, Color(0.25, 0.15, 0.12), 0.3)
	_jaw = Node3D.new()
	parent.add_child(_jaw)
	for i: int in 9:
		var t: float = (i - 4) / 4.0
		_flat(_ball(_jaw, Vector3(t * 0.4, 0.98 + 0.12 * t * t, 0.12 + 0.13 * absf(t)), Vector3(0.06, 0.035, 0.03), Color(0.45, 0.12, 0.14)))
	_box(_jaw, Vector3(0.04, 0.74, 0.16), Vector3(0.17, 0.46, 0.02), Color(0.82, 0.22, 0.24)).rotation.z = 0.08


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


## Passe tout le personnage dans la lumière d'un vieux film.
## Une carte de papier, posée n'importe comment. `kind` choisit sa couleur.
func _loose_card(at: Vector3, turn: Vector3, kind: int) -> MeshInstance3D:
	var paper: Color = [Color(0.93, 0.88, 0.76), Color(0.47, 0.13, 0.18), Color(0.8, 0.77, 0.7), Color(0.86, 0.79, 0.64)][kind % 4]
	var card: MeshInstance3D = _box(_body, at, Vector3(0.36, 0.52, 0.018), paper)
	card.rotation = turn
	return card


## Ceux que tu as laissés (zone 7) : un tas de cartes qui se tient debout, avec des yeux entre.
func _build_forgotten() -> void:
	_ball(_body, Vector3(0, 0.6, -0.05), Vector3(0.5, 0.75, 0.38), DARK)
	_ball(_body, Vector3(0, 1.45, -0.05), Vector3(0.32, 0.4, 0.3), DARK)
	for i: int in 46:
		var t: float = i / 45.0
		var angle: float = i * 2.4
		var wide: float = lerpf(0.72, 0.36, t) + 0.06 * sin(i * 1.7)
		if cos(angle - PI / 2.0) > 0.6 and i % 3 == 0:
			continue  # un trou pour voir les yeux
		_loose_card(Vector3(cos(angle) * wide, 0.16 + 1.62 * t, sin(angle) * wide * 0.72), Vector3(-0.25 + 0.3 * sin(i * 1.3), PI / 2.0 - angle, 0.55 * sin(i * 2.1)), i)
	var gaze: Array = [[Vector3(0, 1.62, 0.4), 0.13, 0.1, Color(0.3, 0.45, 0.6)], [Vector3(-0.3, 1.02, 0.55), 0.085, 0.06, Color(0.4, 0.55, 0.3)], [Vector3(0.34, 0.7, 0.62), 0.09, 0.065, Color(0.62, 0.4, 0.2)]]
	for eyes: Array in gaze:
		_ball(_body, eyes[0] + Vector3(0, 0, -0.06), Vector3(eyes[1] * 2.3, eyes[2] * 1.7, 0.07), DARK)
		_eyes(_body, eyes[0], eyes[1], eyes[2], eyes[3], Color(0.2, 0.16, 0.18), 0.25)
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	var lip: MeshInstance3D = _box(_jaw, Vector3(0, 1.36, 0.45), Vector3(0.34, 0.12, 0.02), Color(0.93, 0.88, 0.76))
	lip.rotation.x = 0.3


## Ceux que tu as jetés (zone 7) : deux sacs poubelle qui n'ont pas oublié.
func _build_thrown_away() -> void:
	var bag := Color(0.17, 0.2, 0.24)
	for sack: Array in [[Vector3(-0.12, 0, 0), 1.0], [Vector3(0.98, 0, 0.3), 0.52]]:
		var at: Vector3 = sack[0]
		var k: float = sack[1]
		_ball(_body, at + Vector3(0, 0.52, 0) * k, Vector3(0.82, 0.62, 0.6) * k, bag)
		_ball(_body, at + Vector3(0.05, 0.92, 0) * k, Vector3(0.6, 0.46, 0.48) * k, bag.lightened(0.04))
		for i: int in 7:  # les plis
			var angle: float = PI * (0.08 + 0.84 * i / 6.0)
			_ball(_body, at + Vector3(cos(angle) * 0.62, 0.3 + 0.07 * (i % 2), sin(angle) * 0.42) * k, Vector3(0.22, 0.24, 0.2) * k, bag.lightened(0.03 * (i % 3)))
		_cone(_body, at + Vector3(0.05, 1.45, 0) * k, 0.2 * k, 0.34 * k, bag.lightened(0.08))
		_ring(_body, at + Vector3(0.05, 1.36, 0) * k, 0.09 * k, 0.17 * k, Color(0.85, 0.32, 0.26))
		_eyes(_body, at + Vector3(0.03, 0.95, 0.42) * k, 0.18 * k, 0.12 * k, Color(0.55, 0.62, 0.3), bag.lightened(0.1), 0.38)
	for spot: Array in [[Vector3(-0.62, 1.12, 0.1), 0.6, 1], [Vector3(-0.42, 1.3, -0.05), 0.2, 0], [Vector3(0.52, 1.2, 0.08), -0.5, 2], [Vector3(-0.85, 0.12, 0.62), 1.2, 3], [Vector3(0.45, 0.1, 0.78), -1.0, 1]]:
		_loose_card(spot[0], Vector3(-0.3 if spot[0].y > 0.5 else -1.45, 0.2, spot[1]), spot[2])
	# Il parle avec une carte à moitié avalée.
	_flat(_ball(_body, Vector3(-0.1, 0.62, 0.6), Vector3(0.2, 0.07, 0.04), DARK))
	_jaw = Node3D.new()
	_body.add_child(_jaw)
	var tongue: MeshInstance3D = _box(_jaw, Vector3(-0.1, 0.5, 0.66), Vector3(0.24, 0.3, 0.016), Color(0.93, 0.88, 0.76))
	tongue.rotation = Vector3(-0.35, 0, 0.1)


func _project() -> void:
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var paint := (node as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if paint == null:
			continue
		var tone: Color = Color(0.16, 0.08, 0.05).lerp(Color(1.0, 0.86, 0.6), clampf(paint.albedo_color.get_luminance() * 1.25 + 0.05, 0.0, 1.0))
		paint.albedo_color = tone.darkened(0.45)
		paint.emission_enabled = true
		paint.emission = tone
		paint.emission_energy_multiplier = 0.55
	Props.light(_body, Vector3(0, 1.5, 0.9), Color(1.0, 0.82, 0.55), 1.3, 3.2)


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


# --- Formes ------------------------------------------------------------------------

## Détail peint : ni trait noir, ni ombre.
func _flat(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta(&"no_ink", true)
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
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, at, color)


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
	return _add(parent, mesh, at, color)


## Un bras, une patte, une moustache : un cylindre de `from` à `to`.
func _limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = _cylinder(parent, (from + to) / 2.0, radius, from.distance_to(to), color)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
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
	return node


## Une peinture mate, avec un léger reflet sur les bords.
func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	material.rim_enabled = true
	material.rim = 0.35
	material.rim_tint = 0.6
	return material


func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	mesh.material = _paint(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node
