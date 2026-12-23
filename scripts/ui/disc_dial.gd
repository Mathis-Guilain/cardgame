class_name DiscDial
extends Node3D
## Le disque tournant (zone 6) : un petit tourne-disque posé sur la table. Son étiquette
## compte les tours avant la prochaine rotation. Entre les deux rangées de cartes, un ruban de
## film est incrusté dans le tapis : ses flèches disent de quel côté ça tourne. Elles s'allument
## au dernier tour et défilent quand le disque tourne. Affichage seulement.

const RADIUS: float = 0.42
## Vitesse du ruban quand le disque tourne (mètres par seconde) : celle des cartes.
const LANES_PER_SPIN: float = 0.6
const BAND: Shader = preload("res://art/shaders/film_band.gdshader")
const BAND_SIZE := Vector2(3.6, 0.2)

var warning: bool = false
var turns: int = 0

var _record: Node3D
var _arm: Node3D
var _label: Label3D
var _band: MeshInstance3D
var _band_look: ShaderMaterial
var _shift: float = 0.0
var _lit: float = 0.0
var _spin_left: float = 0.0
var _time: float = 0.0


## `middle` : le milieu du plateau, par rapport à ce nœud.
func _init(middle: Vector3) -> void:
	var walnut: Material = Props.wood(Color(0.42, 0.24, 0.17), 0.1)
	var brass: Material = Props.plain(Color(0.84, 0.63, 0.28), 0.35, 0.5)
	Props.box(self, Vector3(1.08, 0.1, 0.92), Vector3(0.04, 0.05, 0), walnut)
	_record = Node3D.new()
	_record.position = Vector3(-0.04, 0.115, 0)
	add_child(_record)
	Props.tube(_record, RADIUS, RADIUS, 0.02, Vector3.ZERO, Props.plain(Color(0.07, 0.06, 0.08), 0.25), 40)
	for i: int in 3:
		Props.ring(_record, 0.24 + 0.055 * i, 0.246 + 0.055 * i, Vector3(0, 0.01, 0), Props.plain(Color(0.25, 0.23, 0.27), 0.3)).set_meta(&"no_ink", true)
	Props.tube(_record, 0.185, 0.185, 0.024, Vector3(0, 0.002, 0), Props.plain(Color(0.86, 0.3, 0.24)), 28)
	Props.box(_record, Vector3(0.05, 0.004, 0.012), Vector3(0.155, 0.016, 0), Props.plain(Color(1.0, 0.92, 0.75))).set_meta(&"no_ink", true)  # on voit qu'il tourne
	_label = Label3D.new()
	_label.font_size = 96
	_label.pixel_size = 0.0021
	_label.outline_size = 18
	_label.outline_modulate = Color(0.25, 0.05, 0.05)
	_label.modulate = Color(1.0, 0.95, 0.82)
	_label.rotation.x = -PI / 2.0
	_label.position = Vector3(-0.04, 0.135, 0)
	add_child(_label)
	_arm = Node3D.new()
	_arm.position = Vector3(0.48, 0.12, -0.34)
	add_child(_arm)
	Props.tube(_arm, 0.05, 0.06, 0.08, Vector3.ZERO, brass, 14)
	Props.rod(_arm, Vector3(0, 0.05, 0), Vector3(-0.1, 0.06, 0.42), 0.014, brass)
	Props.box(_arm, Vector3(0.06, 0.04, 0.09), Vector3(-0.11, 0.045, 0.45), brass)
	_band_look = ShaderMaterial.new()
	_band_look.shader = BAND
	_band_look.set_shader_parameter("size", BAND_SIZE)
	var ribbon := PlaneMesh.new()
	ribbon.size = BAND_SIZE
	_band = Props.add(self, ribbon, middle + Vector3(0, 0.0065, 0), _band_look)
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Faux : on ne garde que le ruban (boss final, où la roue des règles prend sa place).
func show_body(shown: bool) -> void:
	for part: Node in get_children():
		if part != _band:
			(part as Node3D).visible = shown


func show_turns(left: int) -> void:
	turns = left
	_label.text = str(left) if left > 0 else ""


## Les flèches s'allument : le disque tourne au prochain tour.
func warn(on: bool) -> void:
	warning = on


## Le disque tourne pendant `duration` secondes.
func spin(duration: float) -> void:
	_spin_left = duration


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_spin_left = maxf(_spin_left - delta, 0.0)
	_record.rotation.y -= delta * (9.0 if _spin_left > 0.0 else (1.6 if warning else 0.35))
	_arm.rotation.y = 0.03 * sin(_time * 2.0)
	# Le ruban : à l'arrêt, il avance un peu quand il s'allume ; en tournant, il file.
	_lit = move_toward(_lit, 1.0 if warning or _spin_left > 0.0 else 0.0, delta * 3.0)
	_shift += delta * (LANES_PER_SPIN if _spin_left > 0.0 else 0.1 * _lit)
	_band_look.set_shader_parameter("shift", _shift)
	_band_look.set_shader_parameter("lit", _lit * (0.75 + 0.25 * sin(_time * 4.5)))
