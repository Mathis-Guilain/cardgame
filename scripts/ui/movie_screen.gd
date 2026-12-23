class_name MovieScreen
extends Node3D
## L'écran de la salle des souvenirs (zone 6) : il montre un souvenir à la fois, tremble
## comme un vieux film, et peut brûler. Affichage seulement.

const SIZE := Vector2(3.15, 2.07)

var instant: bool = false
var picture: Texture2D
## Vrai une fois que le film a brûlé : l'écran ne montre plus rien.
var burnt: bool = false

var _look: ShaderMaterial
var _glow: OmniLight3D
var _shown: Texture2D
var _tween: Tween
var _time: float = 0.0
## 1 = image normale, 0 = noir, 2 = blanc aveuglant.
var _shine: float = 1.0


func _init() -> void:
	var gold: Material = Props.plain(Color(0.8, 0.6, 0.27), 0.4, 0.4)
	Props.box(self, Vector3(SIZE.x + 0.22, SIZE.y + 0.22, 0.06), Vector3(0, 0, -0.05), Props.plain(Color(0.09, 0.05, 0.06)))
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(SIZE.x + 0.36, 0.09, 0.12), Vector3(0, side * (SIZE.y / 2.0 + 0.12), 0), gold)
		Props.box(self, Vector3(0.09, SIZE.y + 0.32, 0.12), Vector3(side * (SIZE.x / 2.0 + 0.12), 0, 0), gold)
		for up: float in [-1.0, 1.0]:
			Props.ball(self, 0.11, Vector3(side * (SIZE.x / 2.0 + 0.12), up * (SIZE.y / 2.0 + 0.12), 0.03), gold)
	_look = ShaderMaterial.new()
	_look.shader = preload("res://art/shaders/movie.gdshader")
	_look.set_shader_parameter("tint", Vector3.ZERO)
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	Props.add(self, sheet, Vector3(0, 0, 0.0), _look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = Props.light(self, Vector3(0, -0.2, 1.1), Color(1.0, 0.86, 0.62), 1.6, 5.0)


## Change d'image : l'écran devient noir, puis la nouvelle image tremblote et s'installe.
func show_picture(texture: Texture2D) -> void:
	if texture == picture or burnt:
		return
	var first: bool = picture == null
	picture = texture
	if _tween != null:
		_tween.kill()
	if instant or first or not is_inside_tree():
		_put(texture)
		_shine = 1.0
		return
	_tween = create_tween()
	_tween.tween_property(self, "_shine", 0.0, 0.18)
	_tween.tween_callback(func() -> void: _put(texture))
	for level: float in [1.5, 0.3, 1.2, 0.7, 1.0]:
		_tween.tween_property(self, "_shine", level, 0.09)


## Ce que la pellicule montre maintenant (null : rien, de la lumière blanche).
func _put(texture: Texture2D) -> void:
	_shown = texture
	_look.set_shader_parameter("picture", texture)
	_look.set_shader_parameter("has_picture", 0.0 if texture == null else 1.0)


## L'ombre d'un lapin sur l'écran : `at` de 0 à 1, de gauche à droite. Il monte du bas du
## cadre et y redescend ; ce qui dépasse n'existe pas.
func shade(at: float) -> void:
	var up: float = smoothstep(0.0, 1.0, clampf(minf(at, 1.0 - at) * 5.0, 0.0, 1.0))
	_look.set_shader_parameter("rabbit", Vector2(lerpf(-0.95, 0.95, at), lerpf(-1.75, -0.42, up)))
	_look.set_shader_parameter("ears", Vector2(0.22 + 0.2 * sin(_time * 5.0), -0.22 + 0.2 * sin(_time * 5.0 + 1.8)))


## Le film brûle : tout devient blanc, puis orange, puis noir.
func burn() -> void:
	burnt = true
	var beam: Node = get_parent().get_node_or_null("Beam") if get_parent() != null else null
	if beam != null:
		(beam as Node3D).visible = false  # le projecteur s'éteint aussi
	if _tween != null:
		_tween.kill()
	if instant or not is_inside_tree():
		_shine = 0.0
		return
	_tween = create_tween()
	_tween.tween_property(self, "_shine", 2.6, 0.15)
	_tween.tween_callback(func() -> void: _put(null))
	_tween.tween_property(self, "_shine", 1.2, 0.8)
	_tween.tween_property(self, "_shine", 0.0, 1.6)


func _process(delta: float) -> void:
	_time += delta
	var flicker: float = 1.0 + 0.035 * sin(_time * 31.0) + 0.03 * sin(_time * 17.3)
	var level: float = _shine * flicker
	var tint: Color = Color(1.0, 0.5, 0.2) if burnt and _shown == null else Color(0.95, 0.92, 0.86)
	_look.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) * level)
	_glow.light_energy = 1.6 * level
	_look.set_shader_parameter("jump", 0.004 * sin(_time * 23.0))  # la pellicule saute un peu
