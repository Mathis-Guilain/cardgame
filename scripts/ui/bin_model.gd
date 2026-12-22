class_name BinModel
extends Node3D
## La poubelle de la boutique : une vieille poubelle en tôle cabossée, trop pleine, avec
## quelqu'un dedans. Le couvercle se lève au survol. Affichage seulement.

const TIN := Color(0.5, 0.6, 0.58)

var _lid: Node3D
var _eyes: Node3D
var _tween: Tween


func _init() -> void:
	var tin: Material = Props.plain(TIN, 0.42, 0.35)
	var dark: Material = Props.plain(TIN.darkened(0.35), 0.5, 0.35)
	var rust: Material = Props.speckle(Color(0.5, 0.27, 0.14), Color(0.62, 0.36, 0.18), 9.0, 50.0)
	Props.tube(self, 0.33, 0.26, 0.6, Vector3(0, 0.32, 0), tin, 28)
	for i: int in 14:  # la tôle est nervurée
		var angle: float = TAU * i / 14.0
		Props.rod(self, Vector3(cos(angle) * 0.268, 0.06, sin(angle) * 0.268), Vector3(cos(angle) * 0.332, 0.56, sin(angle) * 0.332), 0.016, dark)
	Props.ring(self, 0.315, 0.36, Vector3(0, 0.61, 0), dark)
	Props.ring(self, 0.25, 0.29, Vector3(0, 0.04, 0), rust)
	for side: float in [-1.0, 1.0]:
		Props.ring(self, 0.05, 0.085, Vector3(side * 0.345, 0.42, 0), dark).rotation = Vector3(0, 0, PI / 2.0)
	# Le noir du fond, et deux yeux qui attendent.
	Props.tube(self, 0.312, 0.312, 0.01, Vector3(0, 0.6, 0), Props.plain(Color(0.02, 0.02, 0.03)), 24)
	_eyes = Node3D.new()
	_eyes.position = Vector3(0, 0.62, 0.12)
	add_child(_eyes)
	for side: float in [-1.0, 1.0]:
		Props.ball(_eyes, 0.062, Vector3(side * 0.08, 0.02, 0), Props.glowing(Color(1.0, 0.95, 0.75), 0.35))
		Props.ball(_eyes, 0.028, Vector3(side * 0.08, 0.05, 0.045), Props.plain(Color(0.05, 0.04, 0.05), 0.2))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.64, -0.3)
	add_child(_lid)
	Props.tube(_lid, 0.1, 0.37, 0.09, Vector3(0, 0.05, 0.3), tin, 28)
	Props.ring(_lid, 0.335, 0.375, Vector3(0, 0.01, 0.3), dark)
	Props.ring(_lid, 0.05, 0.08, Vector3(0, 0.12, 0.3), dark).rotation = Vector3(0, 0, PI / 2.0)
	_lid.rotation.x = -0.42
	# Ce qui dépasse : une peau de banane, une carte froissée.
	var peel: Material = Props.plain(Color(0.95, 0.8, 0.25))
	for i: int in 3:
		Props.rod(self, Vector3(-0.24, 0.63, 0.14), Vector3(-0.3 - 0.06 * i, 0.5 - 0.04 * i, 0.3 - 0.13 * i), 0.026, peel)
	var paper: MeshInstance3D = Props.box(self, Vector3(0.2, 0.012, 0.28), Vector3(0.24, 0.66, 0.14), Props.plain(Color(0.95, 0.88, 0.7)))
	paper.rotation = Vector3(0.5, 0.4, -0.7)
	Props.ink(self, 0.011)
	# Sa propre lampe : on la voit même dans le coin de la table.
	Props.light(self, Vector3(0.1, 1.5, 0.7), Color(1.0, 0.9, 0.7), 1.5, 2.2)


## Le couvercle se lève (ou retombe).
func open(wide: bool) -> void:
	_swing(-1.25 if wide else -0.42, 0.18)
	_eyes.position.y = 0.7 if wide else 0.62


## Une carte vient de tomber dedans : le couvercle claque.
func swallow() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation:x", -1.35, Tempo.of(0.12))
	_tween.tween_interval(Tempo.of(0.3))
	_tween.tween_property(_lid, "rotation:x", 0.0, Tempo.of(0.08)).set_ease(Tween.EASE_IN)
	_tween.tween_interval(Tempo.of(0.25))
	_tween.tween_property(_lid, "rotation:x", -0.42, Tempo.of(0.2))


func _swing(angle: float, duration: float) -> void:
	if not is_inside_tree():
		_lid.rotation.x = angle
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation:x", angle, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
