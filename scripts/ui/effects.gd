class_name Effects
extends RefCounted
## Effets visuels courts, posés sur la table puis supprimés : gros coup, confettis, magie.


## Onde de choc et éclats, pour un gros coup.
static func impact(parent: Node3D, at: Vector3, strength: float = 1.0) -> void:
	var material: StandardMaterial3D = Props.glowing(Color(1.0, 0.62, 0.2), 2.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wave: MeshInstance3D = Props.ring(parent, 0.8, 1.0, at + Vector3(0, 0.12, 0), material)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.scale = Vector3(0.15, 0.3, 0.15)
	var grow: Tween = wave.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	grow.tween_property(wave, "scale", Vector3(1.3, 0.3, 1.3) * strength, 0.55)
	grow.tween_property(material, "albedo_color:a", 0.0, 0.55)
	grow.chain().tween_callback(wave.queue_free)
	var flash: OmniLight3D = Props.light(parent, at + Vector3(0, 0.9, 0), Color(1.0, 0.75, 0.4), 4.5 * strength, 4.0)
	var fade: Tween = flash.create_tween()
	fade.tween_property(flash, "light_energy", 0.0, 0.35)
	fade.tween_callback(flash.queue_free)
	_burst(parent, at + Vector3(0, 0.15, 0), 26, 3.2 * strength, 0.035, 0.7, -7.0, [Color(1.0, 0.8, 0.3), Color(1.0, 0.45, 0.2)], true)


## Piquants rouges (Rancunier) : ils sortent autour de `from`, puis filent vers `to`.
static func spikes(parent: Node3D, from: Vector3, to: Vector3, wait: float, flight: float) -> void:
	var material: StandardMaterial3D = Props.glowing(Color(1.0, 0.16, 0.38), 1.8)
	for i: int in 9:
		var angle: float = TAU * i / 9.0
		var start: Vector3 = from + Vector3(cos(angle) * 0.42, 0.2, sin(angle) * 0.55)
		var goal: Vector3 = to + Vector3(cos(angle) * 0.14, 0.12, sin(angle) * 0.18)
		var spike: MeshInstance3D = Props.tube(parent, 0.0, 0.045, 0.3, start, material, 6)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spike.quaternion = Quaternion(Vector3.UP, (goal - start).normalized())
		spike.scale = Vector3.ONE * 0.01
		var fly: Tween = spike.create_tween()
		fly.tween_property(spike, "scale", Vector3.ONE, wait * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.tween_interval(wait * 0.4 + 0.012 * i)
		fly.tween_property(spike, "position", goal, flight).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.tween_callback(spike.queue_free)


## Pluie de confettis après une victoire.
static func confetti(parent: Node3D) -> void:
	for x: float in [-2.2, 0.0, 2.2]:
		_burst(parent, Vector3(x, 0.4, -0.4), 45, 4.6, 0.05, 2.6, -4.0,
			[Color(1.0, 0.45, 0.6), Color(0.4, 0.8, 1.0), Color(1.0, 0.85, 0.3), Color(0.5, 0.95, 0.5)], false)


## Petites étincelles, pour une carte invoquée ou une création.
static func sparkle(parent: Node3D, at: Vector3, color: Color) -> void:
	_burst(parent, at + Vector3(0, 0.1, 0), 18, 1.5, 0.022, 0.7, -1.5, [color, color.lightened(0.4)], true)


static func _burst(parent: Node3D, at: Vector3, amount: int, speed: float, size: float, life: float, gravity: float, colors: Array, glow: bool) -> void:
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.explosiveness = 0.95
	bits.amount = amount
	bits.lifetime = life
	bits.position = at
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.gravity = Vector3(0, gravity, 0)
	bits.initial_velocity_min = speed * 0.4
	bits.initial_velocity_max = speed
	bits.angular_velocity_min = -400.0
	bits.angular_velocity_max = 400.0
	bits.particle_flag_rotate_y = true
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return i / float(colors.size())))
	ramp.colors = PackedColorArray(colors)
	bits.color_initial_ramp = ramp
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(0.7, 1))
	shrink.add_point(Vector2(1, 0))
	bits.scale_amount_curve = shrink
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, size * (0.2 if not glow else 1.0), size)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.7
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	bits.mesh = mesh
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bits)
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
