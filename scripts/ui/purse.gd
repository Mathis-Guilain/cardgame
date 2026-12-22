class_name Purse
extends Node3D
## La bourse posée sur la table : elle montre l'argent du joueur. Affichage seulement.

const VELVET := Color(0.42, 0.1, 0.2)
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
	var velvet: Material = Props.speckle(VELVET, VELVET.darkened(0.28), 7.0, 80.0)
	var gold: Material = Props.plain(Color(0.93, 0.7, 0.28), 0.35, 0.35)
	# Le sac : un ventre rond un peu affaissé, froncé vers le col, qui se rouvre en corolle.
	# [hauteur, rayon, profondeur des plis]
	var rings: Array[PackedVector3Array] = []
	for part: Array in [[0.0, 0.2, 0.0], [0.02, 0.27, 0.0], [0.1, 0.325, 0.004], [0.19, 0.33, 0.008], [0.28, 0.285, 0.018],
			[0.35, 0.2, 0.022], [0.395, 0.125, 0.018], [0.42, 0.112, 0.016], [0.46, 0.15, 0.022], [0.52, 0.215, 0.034], [0.535, 0.21, 0.034],
			[0.5, 0.14, 0.016], [0.45, 0.07, 0.0]]:
		var ring := PackedVector3Array()
		for k: int in 72:
			var angle: float = TAU * k / 72.0
			var reach: float = part[1] + part[2] * cos(angle * 9.0)
			ring.append(Vector3(cos(angle) * reach * 1.04, part[0] + part[2] * 0.6 * cos(angle * 9.0) * float(part[0] > 0.45), sin(angle) * reach * 0.94))
		rings.append(ring)
	Props.loft(_bag, rings, velvet)
	# Le cordon doré, son nœud et deux pompons qui pendent.
	Props.ring(_bag, 0.1, 0.15, Vector3(0, 0.405, 0), gold)
	Props.ball(_bag, 0.035, Vector3(0, 0.405, 0.135), gold)
	for side: float in [-1.0, 1.0]:
		Props.rod(_bag, Vector3(0, 0.405, 0.14), Vector3(side * 0.09, 0.32, 0.25), 0.011, gold)
		Props.rod(_bag, Vector3(side * 0.09, 0.32, 0.25), Vector3(side * 0.12, 0.2, 0.315), 0.011, gold)
		Props.ball(_bag, 0.026, Vector3(side * 0.12, 0.195, 0.32), gold)
		Props.tube(_bag, 0.014, 0.036, 0.075, Vector3(side * 0.122, 0.145, 0.33), gold, 12)
	Props.ink(_bag, 0.008)
	# L'étiquette devant : le logo de la monnaie et le nombre.
	# Une petite plaque de bois à bouts ronds, cerclée d'or.
	var tag := Node3D.new()
	tag.position = Vector3(0, 0.0, 0.47)
	tag.rotation_degrees.y = -4.0
	add_child(tag)
	for rim: int in 2:
		var paint: Material = gold if rim == 0 else Props.plain(Color(0.97, 0.9, 0.74))
		var reach: float = 0.15 if rim == 0 else 0.128
		var high: float = 0.02 if rim == 0 else 0.026
		Props.box(tag, Vector3(0.36, high, reach * 2.0), Vector3(0, high / 2.0, 0), paint)
		for side: float in [-1.0, 1.0]:
			Props.tube(tag, reach, reach, high, Vector3(side * 0.18, high / 2.0, 0), paint, 28)
	_tag_icon = Sprite3D.new()
	_tag_icon.rotation_degrees.x = -90.0
	_tag_icon.position = Vector3(-0.17, 0.03, 0)
	tag.add_child(_tag_icon)
	label = Label3D.new()
	label.font = Style.title_font()
	label.font_size = 64
	label.pixel_size = 0.0034
	label.outline_size = 0
	label.modulate = Color(0.22, 0.13, 0.08)
	label.rotation_degrees.x = -90.0
	label.position = Vector3(0.12, 0.03, 0)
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
