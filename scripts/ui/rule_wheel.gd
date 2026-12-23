class_name RuleWheel
extends Node3D
## La roue des règles (boss final, zone 7) : un vieux cadran gravé, une part par zone. Elle
## tourne pour amener la règle en cours devant le joueur, sous l'aiguille, et son nom se lit sur
## la plaque. La part suivante rougeoie un tour avant. Au milieu, le nombre de tours qui
## restent. Affichage seulement.

const RADIUS: float = 0.62
## Dans l'ordre de Combat.ZoneRule.
const NAMES: Array[String] = ["Obstacles", "Terre fertile", "Givre", "Écho", "Disque"]
const ICONS: Array[Texture2D] = [
	preload("res://art/icons/rule_obstacles.svg"), preload("res://art/icons/rule_fertile.svg"), preload("res://art/icons/rule_frost.svg"),
	preload("res://art/icons/rule_echo.svg"), preload("res://art/icons/rule_disc.svg")]
const DIAL: Shader = preload("res://art/shaders/rule_wheel.gdshader")

var instant: bool = false
## Règle montrée, et celle qui rougeoie (-1 : aucune).
var rule: int = -1
var next_rule: int = -1
var turns: int = 0

var _plate: Node3D
var _look: ShaderMaterial
var _count: Label3D
var _name: Label3D
var _drawings: Array[StandardMaterial3D] = []
var _tween: Tween
var _time: float = 0.0


func _init() -> void:
	var walnut: Material = Props.wood(Color(0.33, 0.2, 0.15), 0.1)
	var brass: Material = Props.plain(Color(0.78, 0.58, 0.26), 0.35, 0.5)
	# Le socle : un pied tourné, et un jonc de laiton.
	Props.tube(self, RADIUS + 0.03, RADIUS + 0.07, 0.05, Vector3(0, 0.025, 0), walnut, 48)
	Props.ring(self, RADIUS - 0.005, RADIUS + 0.035, Vector3(0, 0.055, 0), brass)
	_plate = Node3D.new()
	_plate.position.y = 0.062
	add_child(_plate)
	_look = ShaderMaterial.new()
	_look.shader = DIAL
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * RADIUS * 2.0
	Props.add(_plate, disc, Vector3.ZERO, _look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in ICONS.size():
		var drawing: MeshInstance3D = Props.decal(_plate, ICONS[i], Vector2(0.27, 0.27), Vector3(0, 0.003, RADIUS * 0.61).rotated(Vector3.UP, _angle(i)))
		drawing.rotation.y = _angle(i)
		_drawings.append((drawing.mesh as PlaneMesh).material as StandardMaterial3D)
	# Le moyeu, avec le compte des tours : lui ne tourne pas.
	Props.tube(self, 0.165, 0.185, 0.035, Vector3(0, 0.078, 0), brass, 32)
	Props.tube(self, 0.14, 0.14, 0.006, Vector3(0, 0.097, 0), Props.plain(Color(0.86, 0.78, 0.62)), 32)
	# L'aiguille et la plaque, devant.
	var needle: MeshInstance3D = Props.tube(self, 0.0, 0.05, 0.13, Vector3(0, 0.085, RADIUS - 0.02), brass, 3)
	needle.rotation.x = -PI / 2.0
	needle.scale.z = 0.4
	Props.box(self, Vector3(0.86, 0.045, 0.2), Vector3(0, 0.0225, RADIUS + 0.17), walnut)
	Props.box(self, Vector3(0.8, 0.012, 0.15), Vector3(0, 0.049, RADIUS + 0.17), brass)
	for x: float in [-0.37, 0.37]:
		Props.ball(self, 0.012, Vector3(x, 0.056, RADIUS + 0.17), Props.plain(Color(0.4, 0.28, 0.12), 0.4, 0.5), Vector3(1, 0.5, 1))
	_count = _label(Vector3(0, 0.102, 0), 74)
	_name = _label(Vector3(0, 0.0565, RADIUS + 0.17), 44)


func _label(at: Vector3, size: int) -> Label3D:
	var label := Label3D.new()
	label.font = Style.print_font()
	label.font_size = size
	label.pixel_size = 0.0024
	label.outline_size = 0
	label.modulate = Style.INK
	label.rotation.x = -PI / 2.0
	label.position = at
	add_child(label)
	return label


## Place d'une part sur le cadran, comptée depuis le côté du joueur.
static func _angle(index: int) -> float:
	return TAU * index / ICONS.size()


## La roue tourne jusqu'à la règle `new_rule`.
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
	var goal: float = _plate.rotation.y + angle_difference(_plate.rotation.y, -_angle(rule))
	if instant or not is_inside_tree():
		_plate.rotation.y = goal
		return
	_tween = create_tween()
	_tween.tween_property(_plate, "rotation:y", goal - TAU, Tempo.of(0.8)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Un tour avant : la part de la règle suivante rougeoie.
func announce(new_rule: int) -> void:
	next_rule = new_rule
	_color()


func show_turns(left: int) -> void:
	turns = left
	_count.text = str(left)


func _color() -> void:
	_look.set_shader_parameter("lit", rule)
	_look.set_shader_parameter("next", next_rule)
	for i: int in _drawings.size():
		_drawings[i].albedo_color.a = 1.0 if i == rule or i == next_rule else 0.55


func _process(delta: float) -> void:
	if not visible or next_rule < 0:
		return
	_time += delta
	_look.set_shader_parameter("beat", 0.5 + 0.5 * sin(_time * 4.0))
