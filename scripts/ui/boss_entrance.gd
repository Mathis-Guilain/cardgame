class_name BossEntrance
extends RefCounted
## L'arrivée des boss : environ quatre secondes, une par boss. Le personnage est déjà là, caché
## (OpponentFigure.arrive avec `waiting`), et chaque fonction le fait entrer. Affichage seulement.
##
## Tout est dans un seul Tween : un clic l'avance jusqu'au bout, et chacun finit à sa place.

var _figure: OpponentFigure
var _body: Node3D
var _room: Room
var _stage: Node3D
var _tween: Tween
## Joue un son, sauf quand on passe la scène.
var _sfx: Callable
var _shake: Callable
var _things: Array[Node] = []


func _init(figure: OpponentFigure, room: Room, stage: Node3D, sfx: Callable, shake: Callable) -> void:
	_figure = figure
	_body = figure.body()
	_room = room
	_stage = stage
	_sfx = sfx
	_shake = shake


## Vrai si ce boss a son entrée à lui.
static func has(look: StringName) -> bool:
	return look in [&"old_man", &"car", &"giant_plant", &"snowman", &"mirror", &"turntable"]


## Ajoute l'entrée à `tween`. `name_shown` est appelé quand on doit lire son nom.
func play(tween: Tween, look: StringName, in_the_white: bool, name_shown: Callable) -> void:
	_tween = tween
	match look:
		&"old_man" when in_the_white: _out_of_the_white(name_shown)
		&"old_man": _between_two_lights(name_shown)
		&"car": _headlights(name_shown)
		&"giant_plant": _from_the_ground(name_shown)
		&"snowman": _snowball(name_shown)
		&"mirror": _from_above(name_shown)
		&"turntable": _on_stage(name_shown)
	_tween.tween_callback(_finish)


## Quoi qu'il arrive, il est assis en face et la lumière est normale.
func _finish() -> void:
	_body.visible = true
	_body.transform = Transform3D.IDENTITY
	_figure.set_stride(0.0)
	_figure.lamp_boost = 0.0
	_figure.record_speed = 1.6
	_room.set_focus(0.0, 0.4)
	for thing: Node in _things:
		if is_instance_valid(thing):
			thing.queue_free()
	_things.clear()


func _then(action: Callable) -> void:
	_tween.tween_callback(action)


func _sound(sound: StringName) -> void:
	_then(_sfx.bind(sound))


func _darken(time: float = 0.45) -> void:
	_then(func() -> void: _room.set_focus(1.0, time))
	_sound(&"light_off")


func _show_at(at: Vector3) -> void:
	_body.visible = true
	_body.transform = Transform3D(Basis(), at)


func _slide(to: Vector3, time: float, how: Tween.TransitionType = Tween.TRANS_SINE, ease_of: Tween.EaseType = Tween.EASE_IN_OUT) -> PropertyTweener:
	return _tween.tween_property(_body, "position", to, time).set_trans(how).set_ease(ease_of)


# --- Le vieux monsieur (zone 1) ------------------------------------------------------

## La lumière saute. À chaque fois qu'elle revient, il est plus près.
func _between_two_lights(name_shown: Callable) -> void:
	_darken(0.3)
	_tween.tween_interval(0.75)
	for spot: Vector3 in [Vector3(0.9, 0, -2.5), Vector3(-0.7, 0, -1.3), Vector3(0.0, 0, 0.0)]:
		_then(func() -> void:
			_show_at(spot)
			_room.set_focus(0.35))
		_sound(&"light_on")
		_tween.tween_interval(0.28)
		if spot != Vector3.ZERO:
			_then(func() -> void: _room.set_focus(1.0))
			_tween.tween_interval(0.5)
	_sound(&"reveal")
	_then(name_shown)
	_then(func() -> void: _room.set_focus(0.0, 1.2))
	_tween.tween_interval(1.5)


# --- La voiture (zone 2) --------------------------------------------------------------

## Le noir. Deux phares s'allument au fond du garage, le moteur monte, et elle charge.
func _headlights(name_shown: Callable) -> void:
	const FAR := Vector3(0, 0, -2.3)
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.86, 0.56)
	beam.light_energy = 0.0
	beam.spot_range = 11.0
	beam.spot_angle = 38.0
	beam.position = Vector3(0, 0.4, 0.5)
	beam.rotation = Vector3(-0.12, PI, 0)
	_body.add_child(beam)
	_things.append(beam)
	_darken()
	_then(func() -> void: _show_at(FAR))
	_tween.tween_interval(0.7)
	for energy: float in [2.5, 0.0, 3.5]:  # le contact, au deuxième essai
		_sound(&"light_on" if energy > 0.0 else &"light_off")
		_tween.tween_property(_figure, "lamp_boost", energy, 0.06)
		_tween.parallel().tween_property(beam, "light_energy", energy * 3.0, 0.06)
		_tween.tween_interval(0.2)
	_then(func() -> void: Sounds.talk(&"car", 0.9))
	for i: int in 9:  # elle tremble sur place
		_slide(FAR + Vector3(0.025 * (1 if i % 2 else -1), 0.012 * (i % 3), -0.02 * i), 0.07)
	_slide(Vector3(0, 0, 0.32), 0.42, Tween.TRANS_QUAD, Tween.EASE_IN)
	_sound(&"big_hit")
	_then(_shake)
	_then(name_shown)
	_then(func() -> void: _room.set_focus(0.0, 0.7))
	_tween.tween_property(_body, "rotation:x", 0.07, 0.12)
	_slide(Vector3.ZERO, 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
	_tween.parallel().tween_property(_body, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(beam, "light_energy", 0.0, 0.6)
	_tween.parallel().tween_property(_figure, "lamp_boost", 0.0, 0.6)
	_tween.tween_interval(0.7)


# --- La plante géante (zone 3) -----------------------------------------------------------

## La terre se soulève une fois, deux fois, et elle jaillit.
func _from_the_ground(name_shown: Callable) -> void:
	_then(func() -> void: _show_at(Vector3(0, -3.6, 0)))
	_tween.tween_interval(0.5)
	for height: float in [-2.6, -1.9]:
		_sound(&"stone")
		_then(_shake)
		_then(func() -> void: Effects.earth(_stage, _figure.position + Vector3(0, -0.5, 0.1), 0.6))
		_slide(Vector3(0.12 * signf(height + 2.2), height, 0), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
		_tween.tween_interval(0.4)
	_sound(&"grow")
	_sound(&"big_hit")
	_then(_shake)
	_then(func() -> void:
		Effects.earth(_stage, _figure.position + Vector3(0, -0.3, 0.2), 1.4)
		_body.scale = Vector3(0.35, 0.9, 0.35))
	_slide(Vector3(0, 0.35, 0), 0.38, Tween.TRANS_QUAD, Tween.EASE_OUT)
	_then(name_shown)
	_slide(Vector3.ZERO, 0.5)
	# Les pétales s'ouvrent.
	_tween.parallel().tween_property(_body, "scale", Vector3.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(1.0)


# --- Le bonhomme de neige (zone 4) ----------------------------------------------------

## Une petite boule de neige roule jusqu'à la table, en grossissant. Puis elle a un chapeau.
func _snowball(name_shown: Callable) -> void:
	var ball: MeshInstance3D = Props.ball(_stage, 1.0, Vector3.ZERO, Props.surface(&"snow", Color(0.9, 0.95, 1.0), Color(0.78, 0.86, 0.95), 2.0, 0.7))
	ball.visible = false
	_things.append(ball)
	var home: Vector3 = _figure.position
	_tween.tween_interval(0.4)
	_sound(&"disc")
	_then(ball.show)
	_tween.tween_method(func(way: float) -> void:
		var big: float = lerpf(0.25, 1.0, way)
		ball.scale = Vector3.ONE * big
		ball.position = Vector3(lerpf(-8.0, home.x, way), lerpf(Room.FLOOR_Y + big, 0.1, smoothstep(0.55, 1.0, way)), home.z - 0.4)
		ball.rotation.z = -lerpf(-8.0, 0.0, way) / big, 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(ball, "scale", Vector3(1.25, 0.8, 1.25), 0.22)
	_tween.tween_property(ball, "scale", Vector3(0.9, 1.25, 0.9), 0.16)
	_sound(&"crash")
	_then(_shake)
	_then(func() -> void:
		ball.visible = false
		Effects.snow(_stage, home + Vector3(0, 0.8, 0.2))
		_show_at(Vector3(0, -0.2, 0))
		_body.scale = Vector3(1.3, 0.3, 1.3))
	_tween.tween_property(_body, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_body, "position", Vector3.ZERO, 0.4)
	_then(name_shown)
	_tween.tween_interval(1.2)


# --- Le grand miroir (zone 5) ----------------------------------------------------------

## Il descend du plafond en tournant sur lui-même, et s'arrête face à toi. Un reflet passe.
func _from_above(name_shown: Callable) -> void:
	var flash: OmniLight3D = Props.light(_stage, _figure.position + Vector3(0, 1.4, 1.3), Color(0.75, 0.86, 1.0), 0.0, 6.0)
	_things.append(flash)
	_darken()
	_tween.tween_interval(0.4)
	_then(func() -> void: _show_at(Vector3(0, 5.6, 0)))
	_sound(&"ghost")
	_then(func() -> void: _room.set_focus(0.45, 1.2))
	_slide(Vector3.ZERO, 2.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_tween.parallel().tween_property(_body, "rotation:y", TAU, 2.1).from(-PI).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sound(&"reveal")
	_then(name_shown)
	_tween.tween_property(flash, "light_energy", 9.0, 0.08)
	_tween.tween_property(flash, "light_energy", 0.0, 0.7)
	_then(func() -> void: _room.set_focus(0.0, 0.7))
	_tween.tween_interval(0.8)


# --- La platine géante (zone 6) ----------------------------------------------------------

## Un projecteur s'allume sur la scène vide ; elle monte par la trappe, le disque s'emballe.
func _on_stage(name_shown: Callable) -> void:
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.8, 0.5)
	spot.light_energy = 0.0
	spot.spot_range = 9.0
	spot.spot_angle = 24.0
	_stage.add_child(spot)
	spot.position = _figure.position + Vector3(0, 5.0, 1.8)
	spot.look_at_from_position(spot.position, _figure.position + Vector3(0, 0.9, 0), Vector3.FORWARD)
	_things.append(spot)
	_darken()
	_then(func() -> void: _show_at(Vector3(0, -3.6, 0)))
	_tween.tween_interval(0.6)
	_sound(&"light_on")
	_tween.tween_property(spot, "light_energy", 14.0, 0.1)
	_tween.tween_interval(0.4)
	_sound(&"disc")
	_tween.tween_property(_figure, "record_speed", 20.0, 1.5)
	_tween.parallel().tween_property(_body, "position", Vector3.ZERO, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_body, "rotation:y", 0.0, 1.7).from(-0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sound(&"win")
	_then(name_shown)
	_then(func() -> void: _room.set_focus(0.0, 0.9))
	_tween.tween_property(_figure, "record_speed", 1.6, 1.2)
	_tween.parallel().tween_property(spot, "light_energy", 0.0, 1.2)


# --- Le vieux monsieur, à la fin (zone 7) --------------------------------------------------

## Un point dans le blanc. Il marche vers toi, sans se presser.
func _out_of_the_white(name_shown: Callable) -> void:
	const STEPS: float = 7.0
	_then(func() -> void: _show_at(Vector3(0, 0, -26.0)))
	var last := [0]
	_tween.tween_method(func(way: float) -> void:
		var step: float = PI * STEPS * way
		_body.position = Vector3(0.25 * sin(way * PI), 0.05 * absf(sin(step)), lerpf(-26.0, 0.0, way))
		_body.rotation.z = 0.045 * sin(step)
		_figure.set_stride(sin(step))
		if int(step / PI) != last[0]:
			last[0] = int(step / PI)
			_sfx.call(&"stone"), 0.0, 1.0, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_then(func() -> void: _figure.set_stride(0.0))
	_then(name_shown)
	_tween.tween_interval(1.1)
