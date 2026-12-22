class_name Props
extends RefCounted
## Briques pour construire le décor et les objets en code : formes simples et matières.

const WOOD: Shader = preload("res://art/shaders/wood.gdshader")
const SPECKLE: Shader = preload("res://art/shaders/speckle.gdshader")
const INK: Shader = preload("res://art/shaders/ink.gdshader")

## Contours déjà créés (un par forme et épaisseur).
static var _inks: Dictionary = {}


# --- Matières ------------------------------------------------------------------

static func plain(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func glowing(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = plain(color)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## `along_z` : les planches vont vers le fond. `upright` : planches posées sur un mur.
static func wood(color: Color, plank: float = 0.4, along_z: bool = false, upright: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD
	material.set_shader_parameter("base", color)
	material.set_shader_parameter("plank", plank)
	material.set_shader_parameter("along_z", along_z)
	material.set_shader_parameter("upright", upright)
	return material


static func speckle(color: Color, other: Color, size: float = 3.0, fine: float = 40.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SPECKLE
	material.set_shader_parameter("base", color)
	material.set_shader_parameter("other", other)
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("fine", fine)
	return material


## Entoure d'un trait noir toutes les formes de `root` (sauf les images à plat).
static func ink(root: Node, width: float = 0.012) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var shape: int = 0
		if part.mesh is PlaneMesh or part.has_meta(&"no_ink"):
			continue
		if part.mesh is BoxMesh:
			shape = 1
		elif part.mesh is CylinderMesh:
			shape = 2
		var key: String = "%d_%.4f" % [shape, width]
		if not _inks.has(key):
			var material := ShaderMaterial.new()
			material.shader = INK
			material.set_shader_parameter("width", width)
			material.set_shader_parameter("shape", shape)
			_inks[key] = material
		part.material_overlay = _inks[key]


# --- Formes --------------------------------------------------------------------

static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, at, material)


static func ball(parent: Node3D, radius: float, at: Vector3, material: Material, stretch: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node: MeshInstance3D = add(parent, mesh, at, material)
	node.scale = stretch
	return node


## Cylindre, ou cône si `top` est différent de `bottom`.
static func tube(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, material: Material, segments: int = 20) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	return add(parent, mesh, at, material)


static func ring(parent: Node3D, inner: float, outer: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 28
	mesh.ring_segments = 12
	return add(parent, mesh, at, material)


## Une tige de `from` à `to`.
static func rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node: MeshInstance3D = tube(parent, radius, radius, from.distance_to(to), (from + to) / 2.0, material, 10)
	var direction: Vector3 = (to - from).normalized()
	if absf(direction.dot(Vector3.UP)) < 0.999:
		node.quaternion = Quaternion(Vector3.UP, direction)
	return node


static func add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, material: Material) -> MeshInstance3D:
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


## Une image posée à plat sur la table.
static func decal(parent: Node3D, texture: Texture2D, size: Vector2, at: Vector3, color: Color = Color.WHITE) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = 0.9
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node: MeshInstance3D = add(parent, mesh, at, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	parent.add_child(lamp)
	return lamp


## Une forme lisse tendue entre des anneaux de points (tous le même nombre), fermée aux deux
## bouts : carrosserie, sac…
static func loft(parent: Node3D, rings: Array[PackedVector3Array], material: Material) -> MeshInstance3D:
	var count: int = rings[0].size()
	var faces := PackedVector3Array()
	for i: int in rings.size() - 1:
		for k: int in count:
			var next: int = (k + 1) % count
			faces.append_array([rings[i][k], rings[i + 1][k], rings[i + 1][next], rings[i][k], rings[i + 1][next], rings[i][next]])
	for side: int in 2:
		var ring: PackedVector3Array = rings[0] if side == 0 else rings[-1]
		var middle := Vector3.ZERO
		for point: Vector3 in ring:
			middle += point / count
		for k: int in count:
			faces.append_array([middle, ring[k], ring[(k + 1) % count]] if side == 0 else [middle, ring[(k + 1) % count], ring[k]])
	# Godot veut les faces dans le sens des aiguilles d'une montre : volume négatif.
	var volume: float = 0.0
	for i: int in range(0, faces.size(), 3):
		volume += faces[i].dot(faces[i + 1].cross(faces[i + 2]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i: int in range(0, faces.size(), 3):
		for k: int in ([0, 1, 2] if volume < 0.0 else [0, 2, 1]):
			tool.add_vertex(faces[i + k])
	tool.generate_normals()
	tool.set_material(material)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	parent.add_child(node)
	return node


## Un anneau pour `loft` : un rectangle aux coins ronds (`square` : 2 = ovale, 6 = presque
## carré), posé debout face à nous (`flat` faux) ou à plat (`flat` vrai).
static func loop(center: Vector3, half: Vector2, square: float = 3.0, flat: bool = false, count: int = 40) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for k: int in count:
		var angle: float = TAU * k / count
		var a: float = signf(cos(angle)) * pow(absf(cos(angle)), 2.0 / square) * half.x
		var b: float = signf(sin(angle)) * pow(absf(sin(angle)), 2.0 / square) * half.y
		ring.append(center + (Vector3(a, 0, b) if flat else Vector3(a, b, 0)))
	return ring
