class_name TurnArrow
extends Node3D
## La grande flèche en bois sur la table : elle montre à qui c'est de jouer. Dorée et
## tournée vers le joueur, ou rouge et tournée vers l'adversaire. Affichage seulement.

const COLORS: Array[Color] = [Color(1.0, 0.74, 0.25), Color(0.9, 0.2, 0.14)]

var instant: bool = false
## Board.Side de celui qui joue.
var side: int = Board.Side.PLAYER

var _hand: Node3D
var _paint: StandardMaterial3D
var _tween: Tween


func _init() -> void:
	Props.tube(self, 0.31, 0.34, 0.05, Vector3(0, 0.025, 0), Props.wood(Color(0.3, 0.18, 0.11), 0.12), 28)
	Props.ring(self, 0.285, 0.325, Vector3(0, 0.05, 0), Props.plain(Color(0.78, 0.58, 0.26), 0.35, 0.6))
	_hand = Node3D.new()
	_hand.position.y = 0.075
	add_child(_hand)
	_paint = Props.glowing(COLORS[0], 0.55)
	Props.box(_hand, Vector3(0.12, 0.045, 0.3), Vector3(0, 0, -0.07), _paint)
	var head := PrismMesh.new()
	head.size = Vector3(0.34, 0.24, 0.045)
	Props.add(_hand, head, Vector3(0, 0, 0.17), _paint).rotation.x = PI / 2.0
	Props.tube(_hand, 0.04, 0.04, 0.07, Vector3(0, 0.01, 0), Props.plain(Color(0.25, 0.15, 0.1), 0.4))


## Tourne la flèche vers `new_side`. Rend la durée (0 si elle y est déjà).
func point_to(new_side: int) -> float:
	var angle: float = 0.0 if new_side == Board.Side.PLAYER else PI
	var color: Color = COLORS[0] if new_side == Board.Side.PLAYER else COLORS[1]
	var turning: bool = new_side != side
	side = new_side
	if _tween != null:
		_tween.kill()
	if instant or not turning or not is_inside_tree():
		_hand.rotation.y = angle
		_paint.albedo_color = color
		_paint.emission = color
		return 0.0
	Sounds.play(&"turn")
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_hand, "rotation:y", angle, Tempo.of(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_paint, "albedo_color", color, Tempo.of(0.3))
	_tween.tween_property(_paint, "emission", color, Tempo.of(0.3))
	_tween.tween_property(_hand, "scale", Vector3.ONE * 1.35, Tempo.of(0.2))
	_tween.chain().tween_property(_hand, "scale", Vector3.ONE, Tempo.of(0.25))
	return 0.6
