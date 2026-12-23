class_name Props
extends RefCounted
## Briques pour construire le décor et les objets en code : formes simples et matières.

const WOOD: Shader = preload("res://art/shaders/wood.gdshader")
const SURFACE: Shader = preload("res://art/shaders/surface.gdshader")

## Les photos de matières (voir tools/make_textures.gd) : [détail, relief].
const PHOTOS: Dictionary = {
	&"wood": [preload("res://art/textures/wood.jpg"), preload("res://art/textures/wood_n.jpg")],
	&"table": [preload("res://art/textures/table.jpg"), preload("res://art/textures/table_n.jpg")],
	&"planks": [preload("res://art/textures/planks.jpg"), preload("res://art/textures/planks_n.jpg")],
	&"boards": [preload("res://art/textures/boards.jpg"), preload("res://art/textures/boards_n.jpg")],
	&"brick": [preload("res://art/textures/brick.jpg"), preload("res://art/textures/brick_n.jpg")],
	&"wallpaper": [preload("res://art/textures/wallpaper.jpg"), preload("res://art/textures/wallpaper_n.jpg")],
	&"iron": [preload("res://art/textures/iron.jpg"), preload("res://art/textures/iron_n.jpg")],
	&"plaster": [preload("res://art/textures/plaster.jpg"), preload("res://art/textures/plaster_n.jpg")],
	&"concrete": [preload("res://art/textures/concrete.jpg"), preload("res://art/textures/concrete_n.jpg")],
	&"wear": [preload("res://art/textures/wear.jpg"), preload("res://art/textures/wear_n.jpg")],
	&"linen": [preload("res://art/textures/linen.jpg"), preload("res://art/textures/linen_n.jpg")],
	&"hessian": [preload("res://art/textures/hessian.jpg"), preload("res://art/textures/hessian_n.jpg")],
	&"velvet": [preload("res://art/textures/velvet.jpg"), preload("res://art/textures/velvet_n.jpg")],
	&"leather": [preload("res://art/textures/leather.jpg"), preload("res://art/textures/leather_n.jpg")],
	&"pores": [preload("res://art/textures/pores.jpg"), preload("res://art/textures/pores_n.jpg")],
	&"fleece": [preload("res://art/textures/fleece.jpg"), preload("res://art/textures/fleece_n.jpg")],
	&"snow": [preload("res://art/textures/snow.jpg"), preload("res://art/textures/snow_n.jpg")],
	&"grass": [preload("res://art/textures/grass.jpg"), preload("res://art/textures/grass_n.jpg")],
	&"soil": [preload("res://art/textures/soil.jpg"), preload("res://art/textures/soil_n.jpg")],
	&"rust": [preload("res://art/textures/rust.jpg"), preload("res://art/textures/rust_n.jpg")],
}

## Les arêtes des boîtes sont adoucies de tant de mètres (moins pour les petites).
const BEVEL: float = 0.018

## Boîtes aux arêtes adoucies déjà calculées : { taille : tableaux du maillage }.
static var _boxes: Dictionary = {}


# --- Matières ------------------------------------------------------------------

## Toutes les couleurs du décor passent ici : plus éteintes, plus sombres, un peu jaunies,
## comme sous une vieille ampoule. Le blanc presque pur reste clair (le vide de la fin).
static func grade(color: Color) -> Color:
	var grey: float = color.get_luminance()
	if minf(color.r, minf(color.g, color.b)) > 0.86:
		return Color(color.r * 0.93, color.g * 0.93, color.b * 0.92, color.a)
	var faded: Color = color.lerp(Color(grey, grey, grey, color.a), 0.34)
	return Color(faded.r * 0.86, faded.g * 0.81, faded.b * 0.74, color.a)


## Peinture, métal ou plastique, avec les rayures et l'usure d'une photo.
static func plain(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = grade(color) * Color(1.3, 1.3, 1.3, 1.0)
	material.roughness = clampf(roughness, 0.18, 1.0)
	material.metallic = minf(metallic * 1.3, 0.9)
	wear(material, &"rust" if metallic >= 0.5 else &"wear", 1.4)
	return material


## Pose une photo sur les trois axes d'une matière ordinaire.
static func wear(material: StandardMaterial3D, photo: StringName, tile: float, relief: float = 0.4) -> void:
	material.albedo_texture = PHOTOS[photo][0]
	material.normal_enabled = true
	material.normal_texture = PHOTOS[photo][1]
	material.normal_scale = relief
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * tile
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func glowing(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## `along_z` : les planches vont vers le fond. `upright` : planches posées sur un mur.
static func wood(color: Color, plank: float = 0.4, along_z: bool = false, upright: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD
	material.set_shader_parameter("base", grade(color))
	material.set_shader_parameter("plank", plank)
	material.set_shader_parameter("along_z", along_z)
	material.set_shader_parameter("upright", upright)
	material.set_shader_parameter("detail", PHOTOS[&"wood"][0])
	material.set_shader_parameter("bumps", PHOTOS[&"wood"][1])
	return material


## Une matière tachée. La photo se choisit toute seule d'après la couleur, ou avec `photo`.
static func speckle(color: Color, other: Color, size: float = 3.0, fine: float = 40.0, photo: StringName = &"") -> ShaderMaterial:
	if photo == &"":
		photo = _guess(color, fine)
	return surface(photo, color, other, size, { &"grass": 0.8, &"soil": 1.1, &"snow": 0.7, &"concrete": 0.45, &"plaster": 0.6, &"velvet": 2.2, &"linen": 2.6 }.get(photo, 1.2))


static func _guess(color: Color, fine: float) -> StringName:
	if fine >= 70.0:
		return &"velvet"
	if color.get_luminance() > 0.72 and color.s < 0.3:
		return &"snow"
	if color.s > 0.22 and color.h > 0.17 and color.h < 0.45:
		return &"grass"
	if color.s > 0.35 and color.h < 0.12:
		return &"soil"
	return &"concrete" if color.s < 0.2 else &"plaster"


## Une grande surface d'après photo (mur, sol, tapis). `tile` : répétitions par mètre.
static func surface(photo: StringName, color: Color, other: Color, size: float = 1.0, tile: float = 0.5, relief: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("base", grade(color))
	material.set_shader_parameter("other", grade(other))
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("tile", tile)
	material.set_shader_parameter("relief", relief)
	material.set_shader_parameter("detail", PHOTOS[photo][0])
	material.set_shader_parameter("bumps", PHOTOS[photo][1])
	return material


# --- Formes --------------------------------------------------------------------

static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = box_mesh(size, material)
	node.position = at
	parent.add_child(node)
	return node


## Une boîte aux arêtes adoucies : elles accrochent la lumière, comme un vrai objet.
static func box_mesh(size: Vector3, material: Material) -> Mesh:
	var small: float = minf(size.x, minf(size.y, size.z))
	if small < 0.035:
		var plate := BoxMesh.new()
		plate.size = size
		plate.material = material
		return plate
	if not _boxes.has(size):
		_boxes[size] = _soft_box(size / 2.0, minf(BEVEL, small * 0.16))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _boxes[size])
	mesh.surface_set_material(0, material)
	return mesh


static func _soft_box(half: Vector3, bevel: float) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var core: Vector3 = half - Vector3.ONE * bevel
	for axis: int in 3:
		for way: float in [-1.0, 1.0]:
			var u: int = (axis + 1) % 3
			var v: int = (axis + 2) % 3
			var first: int = points.size()
			for i: int in 4:
				for k: int in 4:
					var raw := Vector3.ZERO
					raw[axis] = way * half[axis]
					raw[u] = [-half[u], -core[u], core[u], half[u]][i]
					raw[v] = [-half[v], -core[v], core[v], half[v]][k]
					var inner: Vector3 = raw.clamp(-core, core)
					var out: Vector3 = (raw - inner).normalized()
					points.append(inner + out * bevel)
					normals.append(out)
			for i: int in 3:
				for k: int in 3:
					var a: int = first + i * 4 + k
					if way > 0.0:
						indices.append_array([a, a + 1, a + 4, a + 1, a + 5, a + 4])
					else:
						indices.append_array([a, a + 4, a + 1, a + 1, a + 4, a + 5])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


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
