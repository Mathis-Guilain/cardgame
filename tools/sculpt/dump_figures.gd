extends SceneTree
## 1re étape de la sculpture : écrit les formes de chaque personnage dans des fichiers texte.
##   godot --headless --path . --script res://tools/sculpt/dump_figures.gd -- <dossier>
## Puis Sculptor.exe (Sculptor.cs) les fond en maillages, et pack_figures.gd les range dans le jeu.

const LOOKS: Array[StringName] = [&"child", &"mother", &"collector", &"old_man", &"neighbor", &"mechanic", &"furious_mechanic", &"tin_soldier", &"gnome", &"lost_child",
	&"cat", &"hedgehog", &"bird", &"mole", &"giant_plant", &"frozen_chicken", &"lobster", &"egg", &"snowman", &"spinning_top", &"framed_portrait", &"mirror", &"rocking_horse",
	&"picture_book", &"magic_lantern", &"turntable", &"forgotten", &"thrown_away"]

var _folder: String


func _init() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	OpponentFigure.recorder = _record
	var figure := OpponentFigure.new()
	figure.instant = true
	root.add_child(figure)
	for look: StringName in LOOKS:
		figure.arrive(look)
	quit()


func _record(who: StringName, figure: OpponentFigure, top: Node3D) -> void:
	for part: Array in [["", top], ["_jaw", figure._jaw]]:
		if part[1] == null:
			continue
		var from: Node3D = part[1]
		var melted: Array[MeshInstance3D] = figure.melting(from)
		if melted.is_empty():
			continue
		var file := FileAccess.open("%s/%s%s.txt" % [_folder, who, part[0]], FileAccess.WRITE)
		if OpponentFigure.PEOPLE.has(who) and part[0] == "":
			var size: float = OpponentFigure.PEOPLE[who]["size"]
			var head := Vector3(0, 1.54 * size, 0.06)
			file.store_line("voxel 0.019")
			file.store_line("fine %f %f %f 0.36 0.5 0.42 0.0085" % [head.x, head.y - 0.02, head.z])
			for side: float in [-1.0, 1.0]:
				var hold: Array = OpponentFigure.HOLDS.get(who, [])
				if not hold.is_empty() and hold[0] == side:
					file.store_line("fine %f %f %f 0.19 0.15 0.19 0.0085" % [hold[1].x, hold[1].y, hold[1].z])
				else:
					file.store_line("fine %f 0.1 0.86 0.2 0.12 0.2 0.0095" % (side * 0.6))
			file.store_line("mouth %f %f" % [figure._jaw_line, head.z])
		elif who == &"framed_portrait":
			file.store_line("voxel 0.018")
			file.store_line("fine 0 1.18 0.1 0.45 0.55 0.35 0.0085")
		else:
			file.store_line("voxel 0.0155")
		for node: MeshInstance3D in melted:
			_shape(file, node, from, "")
		if part[0] == "":
			for hollow: Array in figure._hollows:
				var place: Transform3D = _within(hollow[1], from)
				var tone: Color = Props.grade(hollow[4])
				if hollow[0] == "groove":
					var a: Vector3 = place * (hollow[2] as Vector3)
					var b: Vector3 = place * (hollow[3] as Vector3)
					file.store_line("groove 0 0 0 0 0 1 0 0 0 1 0 0 0 1 0 0 0 %f %f %f %f %f %f %f" % [a.x, a.y, a.z, b.x, b.y, b.z, hollow[4].r * place.basis.get_scale().x])
				else:
					var oval := Transform3D(Basis.from_scale(hollow[3]), hollow[2])
					file.store_line("%s 0 %f %f %f 0 %s" % [hollow[0], tone.r, tone.g, tone.b, _row(place * oval)])
			for node: Node in top.find_children("*", "MeshInstance3D", true, false):  # pour l'aperçu
				if not node in melted and (node as Node3D).visible:
					_shape(file, node as MeshInstance3D, from, "keep_")
		file.close()
		print("%s%s : %d formes" % [who, part[0], melted.size()])


func _within(node: Node3D, top: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	while node != top and node != null:
		place = node.transform * place
		node = node.get_parent() as Node3D
	return place


func _row(t: Transform3D) -> String:
	return "%f %f %f %f %f %f %f %f %f %f %f %f" % [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]


func _shape(file: FileAccess, node: MeshInstance3D, top: Node3D, prefix: String) -> void:
	var paint := node.mesh.surface_get_material(0) as StandardMaterial3D
	if paint == null or paint.albedo_color.a < 0.5:
		return
	var tone: Color = Props.grade(paint.get_meta(&"raw", paint.albedo_color))
	var start: String = " %d %f %f %f %d %s " % [node.get_meta(&"stuff", 0), tone.r, tone.g, tone.b, int(node.has_meta(&"flat")), _row(_within(node, top))]
	if node.mesh is SphereMesh:
		file.store_line(prefix + "ball" + start)
	elif node.mesh is CylinderMesh:
		var tube := node.mesh as CylinderMesh
		file.store_line(prefix + "cone" + start + "%f %f %f %d" % [tube.bottom_radius, tube.top_radius, tube.height, int(node.has_meta(&"round"))])
	elif node.mesh is TorusMesh:
		file.store_line(prefix + "ring" + start + "%f %f" % [(node.mesh as TorusMesh).inner_radius, (node.mesh as TorusMesh).outer_radius])
	elif node.has_meta(&"profile"):
		var spots: String = ""
		for spot: Vector2 in node.get_meta(&"profile"):
			spots += " %f %f" % [spot.x, spot.y]
		file.store_line(prefix + "lathe" + start + "%f%s" % [node.get_meta(&"depth"), spots])
	elif prefix != "":
		var half: Vector3 = node.mesh.get_aabb().size / 2.0
		file.store_line(prefix + "box" + start + "%f %f %f" % [half.x, half.y, half.z])
