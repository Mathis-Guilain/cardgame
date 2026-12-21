class_name Purse
extends Node3D
## La bourse posée sur la table : elle montre l'argent du joueur. Affichage seulement.

const LEATHER := Color(0.5, 0.27, 0.15)
## Au-delà, on ne fait pas voler plus de pièces (le compte, lui, est toujours juste).
const MAX_FLYING: int = 14

var instant: bool = false
## Le nombre écrit sur la bourse.
var label: Label3D

var _bag: Node3D
var _tag_icon: Sprite3D
var _icon: Texture2D
var _shown: int = -1
## Vrai pendant que l'argent vole : le compte monte pièce par pièce.
var _receiving: bool = false


func _init() -> void:
	_bag = Node3D.new()
	add_child(_bag)
	var leather: Material = Props.speckle(LEATHER, LEATHER.darkened(0.3), 9.0, 60.0)
	Props.ball(_bag, 0.27, Vector3(0, 0.19, 0), leather, Vector3(1.05, 0.78, 0.98))
	Props.tube(_bag, 0.15, 0.1, 0.12, Vector3(0, 0.44, 0), leather, 14)
	Props.ring(_bag, 0.085, 0.13, Vector3(0, 0.385, 0), Props.plain(Color(0.92, 0.7, 0.28), 0.4, 0.3))
	for side: float in [-1.0, 1.0]:
		Props.rod(_bag, Vector3(side * 0.09, 0.38, 0.07), Vector3(side * 0.17, 0.2, 0.26), 0.012, Props.plain(Color(0.92, 0.7, 0.28), 0.4, 0.3))
		Props.ball(_bag, 0.028, Vector3(side * 0.17, 0.19, 0.265), Props.plain(Color(0.92, 0.7, 0.28), 0.4, 0.3))
	# L'étiquette devant : le logo de la monnaie et le nombre.
	var tag: MeshInstance3D = Props.box(self, Vector3(0.62, 0.015, 0.28), Vector3(0, 0.02, 0.42), Props.plain(Color(0.98, 0.92, 0.76)))
	tag.rotation_degrees.y = -4.0
	_tag_icon = Sprite3D.new()
	_tag_icon.rotation_degrees.x = -90.0
	_tag_icon.position = Vector3(-0.17, 0.012, 0)
	tag.add_child(_tag_icon)
	label = Label3D.new()
	label.font = Style.title_font()
	label.font_size = 64
	label.pixel_size = 0.0034
	label.outline_size = 0
	label.modulate = Color(0.22, 0.13, 0.08)
	label.rotation_degrees.x = -90.0
	label.position = Vector3(0.12, 0.012, 0)
	tag.add_child(label)


func set_money(amount: int, icon: Texture2D) -> void:
	if icon != _icon:
		_icon = icon
		_tag_icon.texture = icon
		_tag_icon.pixel_size = 0.22 / maxf(icon.get_width(), 1.0)
	if _receiving:
		return
	if amount != _shown and _shown != -1:
		_pop()
	_shown = amount
	label.text = str(amount)


## `gain` pièces volent de `from` (position dans le parent) jusque dans la bourse.
## Rend la durée (sans Tempo).
func receive(gain: int, total: int, from: Vector3) -> float:
	if gain <= 0:
		return 0.0
	if instant or not is_inside_tree():
		_shown = total
		label.text = str(total)
		return 0.0
	_receiving = true
	var flying: int = mini(gain, MAX_FLYING)
	for i: int in flying:
		var coin: Sprite3D = Card3D.make_icon(_icon, 0.2)
		coin.position = from - position + Vector3(0.1 * sin(i * 2.1), 0.1, 0.1 * cos(i * 1.7))
		coin.visible = false
		add_child(coin)
		var shown: int = total - flying + i + 1
		var top: Vector3 = (coin.position + Vector3(0, 0.45, 0)) / 2.0 + Vector3(0, 0.8, 0)
		var fly: Tween = coin.create_tween()
		fly.tween_interval(Tempo.of(0.09 * i))
		fly.tween_callback(coin.show)
		fly.tween_property(coin, "position", top, Tempo.of(0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fly.tween_property(coin, "position", Vector3(0, 0.45, 0), Tempo.of(0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.tween_callback(func() -> void:
			label.text = str(shown)
			_pop()
			Sounds.play(&"coins", 0.0, 0.12)
			coin.queue_free()
			if shown == total:
				_shown = total
				_receiving = false)
	return 0.09 * flying + 0.45


func _pop() -> void:
	if instant or not is_inside_tree():
		return
	_bag.scale = Vector3(1.12, 0.88, 1.12)
	_bag.create_tween().tween_property(_bag, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
