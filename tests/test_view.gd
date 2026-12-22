extends TestCase
## Rien du décor ne doit cacher la table, dans aucune zone.
## (Bug de la 8e partie : le plafond de la chambre froide passait sous la caméra.)

const TABLE: PackedScene = preload("res://scenes/combat_table.tscn")
## Les coins de la table, là où sont les cartes, la balance et les pioches.
const SEEN: Array[Vector3] = [Vector3(0, 0.1, 0), Vector3(-2.6, 0.1, -1.6), Vector3(2.6, 0.1, -1.6), Vector3(-2.6, 0.1, 2.0), Vector3(2.6, 0.1, 2.0), Vector3(0, 0.1, 2.2)]


func test_nothing_hides_the_table() -> void:
	var table: Node3D = TABLE.instantiate() as Node3D
	table.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(table)
	table._opening = false
	var zone: ZoneData = table.ZONE_1
	while zone != null:
		table._new_run(zone)
		table._room.show_ceiling_from(table._camera_home.origin)
		var in_front: Array[String] = _in_front(table._room._decor, table._room.life, table._camera_home.origin)
		check(in_front.is_empty(), "%s : rien devant la table (%s)" % [zone.display_name, ", ".join(in_front)])
		zone = zone.next_zone
	table.queue_free()


func test_cold_room_ceiling_shows_only_from_below() -> void:
	var room := Room.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	room.build(&"cold_room")
	room.show_ceiling_from(Vector3(0, 4.75, 4.05))
	check(not room._ceiling.visible, "penché sur la table : pas de plafond")
	room.show_ceiling_from(Vector3(1.4, 1.0, 1.0))
	check(room._ceiling.visible, "en regardant en l'air : le plafond et la trappe")
	room.queue_free()


func _in_front(decor: Node3D, life: Node, eye: Vector3) -> Array[String]:
	var found: Array[String] = []
	for node: Node in decor.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		# Ce qui vole (papillons, cartes blanches) est petit et ne fait que passer.
		if not part.is_visible_in_tree() or part.mesh == null or life.is_ancestor_of(part):
			continue
		var back: Transform3D = part.global_transform.affine_inverse()
		for goal: Vector3 in SEEN:
			if part.get_aabb().intersects_segment(back * eye, back * goal):
				found.append("%s en %s" % [part.name, part.global_position])
				break
	return found
