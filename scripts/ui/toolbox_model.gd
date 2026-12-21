extends FallingObject
## La Boîte à outils : bac rouge, couvercle qui s'ouvre au choc, poignée, et des outils
## qui sautent hors du bac. Forme provisoire, en attendant un vrai modèle.

const RED := Color(0.78, 0.13, 0.1)
const STEEL := Color(0.72, 0.74, 0.78)
const BLACK := Color(0.12, 0.12, 0.13)
const SIZE := Vector3(0.6, 0.24, 0.36)

var _lid: Node3D
var _tools: Array[Node3D] = []


func _build() -> void:
	_add_box(_body, SIZE, Vector3(0, SIZE.y / 2.0, 0), RED)
	_add_box(_body, Vector3(SIZE.x - 0.05, 0.01, SIZE.z - 0.05), Vector3(0, SIZE.y, 0), BLACK)
	_add_box(_body, Vector3(SIZE.x + 0.02, 0.03, SIZE.z + 0.02), Vector3(0, 0.015, 0), BLACK)
	for side: float in [-1.0, 1.0]:
		_add_box(_body, Vector3(0.06, 0.08, 0.02), Vector3(side * 0.17, SIZE.y - 0.03, SIZE.z / 2.0 + 0.01), STEEL, 0.6)

	# Le couvercle tourne autour de son bord arrière.
	_lid = Node3D.new()
	_lid.position = Vector3(0, SIZE.y, -SIZE.z / 2.0)
	_body.add_child(_lid)
	_add_box(_lid, Vector3(SIZE.x + 0.02, 0.07, SIZE.z + 0.02), Vector3(0, 0.035, SIZE.z / 2.0), RED.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		_add_box(_lid, Vector3(0.03, 0.08, 0.03), Vector3(side * 0.13, 0.11, SIZE.z / 2.0), STEEL, 0.6)
	_add_box(_lid, Vector3(0.32, 0.04, 0.05), Vector3(0, 0.16, SIZE.z / 2.0), BLACK)

	# Un tournevis et une clé, cachés dans le bac.
	var screwdriver := Node3D.new()
	_add_rod(screwdriver, 0.03, 0.13, Vector3.ZERO, Color(1.0, 0.75, 0.15))
	_add_rod(screwdriver, 0.011, 0.15, Vector3(0, 0.14, 0), STEEL, 0.6)
	var wrench := Node3D.new()
	_add_box(wrench, Vector3(0.035, 0.22, 0.02), Vector3.ZERO, STEEL, 0.6)
	for side: float in [-1.0, 1.0]:
		_add_box(wrench, Vector3(0.025, 0.06, 0.02), Vector3(side * 0.03, 0.13, 0), STEEL, 0.6)
	for tool_node: Node3D in [screwdriver, wrench]:
		tool_node.visible = false
		add_child(tool_node)
		_tools.append(tool_node)


func _on_landed() -> void:
	var lid_move: Tween = create_tween()
	lid_move.tween_property(_lid, "rotation:x", -1.5, Tempo.of(0.12)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lid_move.tween_interval(Tempo.of(0.12))
	lid_move.tween_property(_lid, "rotation:x", 0.0, Tempo.of(0.25)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	# Les outils sautent, tournent et retombent dans le bac.
	for i: int in _tools.size():
		var tool_node: Node3D = _tools[i]
		var x: float = -0.14 if i == 0 else 0.14
		tool_node.position = Vector3(x, 0.1, 0)
		tool_node.visible = true
		var jump: Tween = tool_node.create_tween()
		jump.tween_property(tool_node, "position:y", 0.75 + 0.15 * i, Tempo.of(0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump.parallel().tween_property(tool_node, "rotation:z", TAU * (0.5 if i == 0 else -0.5), Tempo.of(0.36))
		jump.tween_property(tool_node, "position:y", 0.1, Tempo.of(0.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		jump.tween_callback(tool_node.hide)
