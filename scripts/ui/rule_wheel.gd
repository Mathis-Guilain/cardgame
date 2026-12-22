class_name RuleWheel
extends Node3D
## La roue des règles (boss final, zone 7) : un dessin par zone. Celui de la règle en cours est
## éclairé et l'aiguille le montre ; le suivant clignote un tour avant. Au milieu, le nombre
## de tours qui restent. Affichage seulement.

const RADIUS: float = 0.58
## Dans l'ordre de Combat.ZoneRule.
const NAMES: Array[String] = ["Obstacles", "Terre fertile", "Givre", "Écho", "Disque"]
const ICONS: Array[Texture2D] = [
	preload("res://art/icons/rule_obstacles.svg"), preload("res://art/icons/rule_fertile.svg"), preload("res://art/icons/rule_frost.svg"),
	preload("res://art/icons/rule_echo.svg"), preload("res://art/icons/rule_disc.svg")]
const LIT := Color(1.0, 0.86, 0.5)
const DIM := Color(0.62, 0.59, 0.56)
const NEXT := Color(0.98, 0.62, 0.42)

var instant: bool = false
## Règle montrée, et celle qui clignote (-1 : aucune).
var rule: int = -1
var next_rule: int = -1
var turns: int = 0

var _needle: Node3D
var _count: Label3D
var _name: Label3D
var _papers: Array[StandardMaterial3D] = []
var _drawings: Array[StandardMaterial3D] = []
var _tween: Tween
var _time: float = 0.0


func _init() -> void:
	var walnut: Material = Props.wood(Color(0.36, 0.22, 0.17), 0.1)
	var brass: Material = Props.plain(Color(0.84, 0.63, 0.28), 0.35, 0.5)
	Props.tube(self, RADIUS, RADIUS + 0.03, 0.06, Vector3(0, 0.03, 0), walnut, 40)
	Props.ring(self, RADIUS - 0.03, RADIUS + 0.02, Vector3(0, 0.06, 0), brass)
	for i: int in ICONS.size():
		var at: Vector3 = _spot(i)
		var paper: StandardMaterial3D = Props.plain(DIM)
		_papers.append(paper)
		Props.tube(self, 0.19, 0.19, 0.014, at + Vector3(0, 0.066, 0), paper, 24)
	_needle = Node3D.new()
	_needle.position.y = 0.09
	add_child(_needle)
	Props.rod(_needle, Vector3(0, 0, -0.1), Vector3(0, 0, -0.2), 0.016, brass)
	Props.ball(_needle, 0.032, Vector3(0, 0, -0.205), brass)
	Props.tube(self, 0.13, 0.14, 0.03, Vector3(0, 0.075, 0), Props.plain(Color(0.98, 0.94, 0.84)), 24)
	Props.ink(self, 0.008)
	for i: int in ICONS.size():
		var drawing: MeshInstance3D = Props.decal(self, ICONS[i], Vector2(0.3, 0.3), _spot(i) + Vector3(0, 0.078, 0))
		_drawings.append((drawing.mesh as PlaneMesh).material as StandardMaterial3D)
	_count = _label(Vector3(0, 0.096, 0), 72, Color(0.22, 0.12, 0.1))
	_name = _label(Vector3(0, 0.05, RADIUS + 0.15), 54, Color(1.0, 0.94, 0.78))
	_name.outline_size = 14
	_name.outline_modulate = Color(0.1, 0.06, 0.06)


func _label(at: Vector3, size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = Style.title_font()
	label.font_size = size
	label.pixel_size = 0.0028
	label.outline_size = 0
	label.modulate = color
	label.rotation.x = -PI / 2.0
	label.position = at
	add_child(label)
	return label


static func _angle(index: int) -> float:
	return -TAU * index / ICONS.size()


static func _spot(index: int) -> Vector3:
	return Vector3(0, 0, -0.375).rotated(Vector3.UP, _angle(index))


## L'aiguille tourne vers la règle `new_rule`.
func show_rule(new_rule: int) -> void:
	if new_rule == rule:
		return
	rule = new_rule
	next_rule = -1
	_name.text = NAMES[rule] if rule >= 0 else ""
	_color()
	if rule < 0:
		return
	if _tween != null:
		_tween.kill()
	var goal: float = _needle.rotation.y + angle_difference(_needle.rotation.y, _angle(rule))
	if instant or not is_inside_tree():
		_needle.rotation.y = goal
		return
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:y", goal, Tempo.of(0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Un tour avant : la règle suivante clignote.
func announce(new_rule: int) -> void:
	next_rule = new_rule
	_color()


func show_turns(left: int) -> void:
	turns = left
	_count.text = str(left)


func _color() -> void:
	for i: int in _papers.size():
		var lit: bool = i == rule
		_papers[i].albedo_color = LIT if lit else (NEXT if i == next_rule else DIM)
		_papers[i].emission_enabled = lit
		_papers[i].emission = LIT
		_papers[i].emission_energy_multiplier = 0.35
		_drawings[i].albedo_color = Color(1, 1, 1, 1.0 if lit or i == next_rule else 0.45)


func _process(delta: float) -> void:
	if not visible or next_rule < 0:
		return
	_time += delta
	_papers[next_rule].albedo_color = DIM.lerp(NEXT, 0.5 + 0.5 * sin(_time * 5.0))
