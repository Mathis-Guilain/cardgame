class_name Claw
extends Node3D
## La pince de fête foraine du sigil Attrapeur : elle descend au bout de son câble, attrape
## une carte, la porte dans l'autre camp et remonte. Affichage seulement.

const HIGH: float = 3.6
const STEEL := Color(0.74, 0.79, 0.84)

var _fingers: Array[Node3D] = []


## Joue toute la scène sur `card` ; `landed` est appelé quand elle est reposée.
## Rend la durée (sans Tempo).
static func grab(parent: Node3D, card: Card3D, to: Vector3, landed: Callable) -> float:
	var claw := Claw.new()
	parent.add_child(claw)
	var from: Vector3 = card.position
	claw.position = from + Vector3(0, HIGH, 0)
	var move: Tween = claw.create_tween().set_speed_scale(1.0 / Tempo.FACTOR)
	move.tween_interval(0.15)
	move.tween_property(claw, "position", from + Vector3(0, 0.34, 0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.tween_method(claw._close, 0.0, 1.0, 0.16)
	var carry: Callable = func(at: float) -> void:
		var spot: Vector3 = from.lerp(to, at) + Vector3(0, 0.75 * sin(PI * at), 0)
		claw.position = spot + Vector3(0, 0.34, 0)
		claw.rotation.x = 0.16 * sin(PI * at * 2.0)
		if is_instance_valid(card):
			card.position = spot
			card.rotation.z = 0.1 * sin(PI * at * 3.0)
	move.tween_method(carry, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_callback(func() -> void:
		if is_instance_valid(card):
			card.rotation.z = 0.0
			card.pop_in()
			landed.call())
	move.tween_method(claw._close, 1.0, 0.0, 0.14)
	move.tween_property(claw, "position", to + Vector3(0, HIGH, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move.tween_callback(claw.queue_free)
	return 1.7


func _init() -> void:
	var steel: Material = Props.plain(STEEL, 0.3, 0.6)
	var red: Material = Props.plain(Color(0.85, 0.24, 0.2), 0.45)
	Props.rod(self, Vector3(0, 0.25, 0), Vector3(0, 6.0, 0), 0.025, Props.plain(Color(0.2, 0.18, 0.2)))
	Props.tube(self, 0.13, 0.18, 0.2, Vector3(0, 0.2, 0), red, 20)
	Props.ring(self, 0.13, 0.2, Vector3(0, 0.11, 0), steel)
	for i: int in 4:
		var hinge := Node3D.new()
		hinge.rotation.y = PI / 4.0 + i * PI / 2.0
		add_child(hinge)
		var finger := Node3D.new()
		finger.position = Vector3(0.13, 0.12, 0)
		hinge.add_child(finger)
		Props.rod(finger, Vector3.ZERO, Vector3(0.24, -0.1, 0), 0.026, steel)
		Props.rod(finger, Vector3(0.24, -0.1, 0), Vector3(0.2, -0.36, 0), 0.024, steel)
		Props.ball(finger, 0.034, Vector3(0.24, -0.1, 0), steel)
		_fingers.append(finger)
	Props.ink(self, 0.009)
	_close(0.0)


## 0 = ouverte, 1 = refermée.
func _close(amount: float) -> void:
	for finger: Node3D in _fingers:
		finger.rotation.z = lerpf(0.55, 0.0, amount)
