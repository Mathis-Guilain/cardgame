class_name FallingObject
extends Node3D
## Un vrai objet qui tombe du ciel sur la table, puis s'aplatit pour devenir une carte.
## Base commune : chaque objet a sa scène (ex. scenes/props/toolbox.tscn), indiquée dans
## `falling_model` de sa carte. Affichage seulement.

const FALL_TIME: float = 0.45
const FLATTEN_TIME: float = 0.22

## Tout l'objet, posé sur la table (y = 0 : le dessous).
var _body: Node3D


func _init() -> void:
	_body = Node3D.new()
	add_child(_body)
	_build()


## À redéfinir : construit l'objet dans `_body`.
func _build() -> void:
	pass


## À redéfinir : ce qui bouge quand l'objet touche la table (couvercle, pièces…).
func _on_landed() -> void:
	pass


## L'objet tombe en tournant et s'écrase à sa place ; `on_impact` est appelé au choc.
func fall(height: float, on_impact: Callable) -> void:
	_body.position.y = height
	_body.rotation = Vector3(0.9, 2.8, -0.7)
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_body, "position:y", 0.0, Tempo.of(FALL_TIME))
	tween.tween_property(_body, "rotation", Vector3(0, 0.12, 0), Tempo.of(FALL_TIME))
	tween.chain().tween_callback(func() -> void:
		on_impact.call()
		_puff_dust()
		_on_landed())
	# Le choc : il s'écrase un peu, puis reprend sa forme.
	tween.chain().tween_property(_body, "scale", Vector3(1.2, 0.65, 1.2), Tempo.of(0.06))
	tween.chain().tween_property(_body, "scale", Vector3.ONE, Tempo.of(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Il s'aplatit jusqu'à devenir une carte (`on_flat`), puis disparaît.
func flatten(on_flat: Callable) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_body, "scale", Vector3(0.9, 1.25, 0.9), Tempo.of(0.1)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_body, "scale", Vector3(1.0, 0.05, 1.5), Tempo.of(FLATTEN_TIME)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		on_flat.call()
		queue_free())


## Petits nuages de poussière autour de l'objet.
func _puff_dust() -> void:
	for i: int in 9:
		var angle: float = TAU * i / 9.0
		var ball := SphereMesh.new()
		ball.radius = 0.07 + 0.02 * (i % 3)
		ball.height = ball.radius * 2.0
		var material: StandardMaterial3D = _material(Color(0.72, 0.62, 0.5, 0.7))
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ball.material = material
		var puff := MeshInstance3D.new()
		puff.mesh = ball
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		puff.position = Vector3(cos(angle) * 0.3, 0.05, sin(angle) * 0.3)
		var tween: Tween = puff.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "position", Vector3(cos(angle) * 0.75, 0.16, sin(angle) * 0.75), Tempo.of(0.45))
		tween.tween_property(puff, "scale", Vector3.ONE * 1.8, Tempo.of(0.45))
		tween.tween_property(material, "albedo_color:a", 0.0, Tempo.of(0.45))
		tween.chain().tween_callback(puff.queue_free)


func _add_box(parent: Node3D, size: Vector3, at: Vector3, color: Color, metallic: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color, metallic)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _add_rod(parent: Node3D, radius: float, length: float, at: Vector3, color: Color, metallic: float = 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.material = _material(color, metallic)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.45 if metallic > 0.0 else 0.75
	return material
