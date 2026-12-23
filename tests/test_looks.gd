extends TestCase
## Les personnages sculptés d'avance et les gravures des cartes sont bien là.


func test_every_person_has_a_moving_face() -> void:
	var figure := OpponentFigure.new()
	figure.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(figure)
	for look: StringName in OpponentFigure.PEOPLE:
		figure.arrive(look)
		check(figure._faces.size() == 1, "%s : un visage sculpté qui parle" % look)
	figure.queue_free()


func test_every_card_has_its_engravings() -> void:
	for file: String in DirAccess.get_files_at("res://data/cards"):
		var card := load("res://data/cards/" + file.trim_suffix(".remap")) as CardData
		check(card != null and card.art != null, "%s : un dessin" % file)
		if card != null and card.art != null:
			check(card.art.get_width() == 750 and card.art.get_height() == 500, "%s : une gravure au format 3:2" % file)


func test_dark_places_are_brighter() -> void:
	var room := Room.new()
	room.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	room.build(&"attic")
	var lamp: float = room.lamp.light_energy
	room.build(&"garage")
	check(room.lamp.light_energy > lamp, "la zone 2 est plus claire")
	room.build(&"stand")
	room.day = 0.0
	room.set_mood(Room.Mood.NORMAL)
	check(room.lamp.light_energy > lamp, "le stand de nuit aussi")
	room.queue_free()


func open_figure() -> OpponentFigure:
	var figure := OpponentFigure.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(figure)
	return figure


## Tous les personnages des adversaires du jeu.
func all_looks() -> Array[StringName]:
	var looks: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var plan := load("res://data/enemies/" + file.trim_suffix(".remap")) as EnemyPlan
		if plan != null and plan.look != &"" and not looks.has(plan.look):
			looks.append(plan.look)
	return looks


func test_the_loser_bows_then_speaks() -> void:
	var figure := open_figure()
	figure.arrive(&"child")
	figure.bow(0.0)
	figure._tween.custom_step(5.0)
	check(figure._body.position.y > -0.5 and figure._body.rotation.x > 0.05, "il baisse la tête, sans tomber")
	check(figure._eyes_shut, "les yeux fermés")
	figure.talk(1.0)
	figure._tween.custom_step(5.0)
	check(figure._body.position.is_zero_approx() and is_zero_approx(figure._body.rotation.x) and not figure._eyes_shut, "il se redresse pour parler")
	figure.queue_free()


func test_everyone_is_drawn_and_alive() -> void:
	var figure := open_figure()
	figure.instant = true
	for look: StringName in all_looks():
		figure.arrive(look)
		var inked: int = 0
		for paint: ShaderMaterial in figure._drawn:
			inked += int(paint.next_pass != null)
		check(inked > 0, "%s : un contour à l'encre" % look)
		for node: Node in figure.body().find_children("*", "MeshInstance3D", true, false):
			var piece := node as MeshInstance3D
			for i: int in piece.mesh.get_surface_count():
				check(piece.get_active_material(i) is ShaderMaterial, "%s : rien n'est resté en photo" % look)
		if look != &"projection":
			check(figure.IDLES.has(look) or figure.PEOPLE.has(look) or look in [&"neighbor_and_cat", &"hedgehog_and_bird", &"chicken_and_egg", &"toy_box", &"horse_and_book"], "%s : son propre mouvement" % look)
	figure.queue_free()


func test_everyone_walks_in_and_leaves() -> void:
	var figure := open_figure()
	for look: StringName in all_looks():
		if look == &"projection":
			continue
		check(OpponentFigure.WAYS.has(look), "%s : sa façon d'entrer" % look)
		figure.arrive(look)
		check(figure._body.position.length() > 1.0, "%s : il arrive de loin" % look)
		figure._tween.custom_step(10.0)
		check(figure._body.position.is_zero_approx() and figure._body.rotation.is_zero_approx(), "%s : et s'assoit en face" % look)
		figure.leave()
		figure._tween.custom_step(10.0)
		check(not figure.visible, "%s : puis s'en va" % look)
	figure.queue_free()


func test_every_boss_has_its_entrance() -> void:
	var stage := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(stage)
	var room := Room.new()
	stage.add_child(room)
	for number: int in range(1, 8):
		var zone := load("res://data/zones/zone_%d.tres" % number) as ZoneData
		check(BossEntrance.has(zone.boss.look), "zone %d : %s a son entrée" % [number, zone.boss.opponent_name])
		room.build(zone.place_name())
		var figure := OpponentFigure.new()
		stage.add_child(figure)
		figure.arrive(zone.boss.look, true)
		check(not figure._body.visible, "caché au début")
		var named: Array[bool] = [false]
		var tween: Tween = stage.create_tween()
		var entrance := BossEntrance.new(figure, room, stage, func(_sound: StringName) -> void: pass, func() -> void: pass)
		entrance.play(tween, zone.boss.look, zone.is_empty_place, func() -> void: named[0] = true)
		var time: float = 0.0
		while tween.is_valid() and time < 12.0:  # `custom_step` rend faux à la fin
			if not tween.custom_step(0.05):
				break
			time += 0.05
		check(time > 3.0 and time < 5.6, "zone %d : environ 4 secondes (%.1f)" % [number, time])
		check(named[0], "son nom s'affiche")
		check(figure._body.visible and figure._body.transform.is_equal_approx(Transform3D.IDENTITY), "il finit assis en face")
		check_eq(room.focus, 0.0, "la lumière est revenue")
		figure.queue_free()
	stage.queue_free()


func test_visitors_come_from_out_of_sight() -> void:
	# Le chat du stand, le manchot : au début et à la fin de leur passage, ils sont derrière
	# une haie ou un mur, jamais au milieu de la vue.
	for place: StringName in [&"stand", &"garage", &"cold_room", &"attic", &"void"]:
		var life := RoomLife.new(place)
		(Engine.get_main_loop() as SceneTree).root.add_child(life)
		var crossing: int = 0
		for visit: Dictionary in life._visits:
			var node := visit["node"] as Node3D
			(visit["move"] as Callable).call(0.0)
			var from: Vector3 = node.position
			(visit["move"] as Callable).call(1.0)
			if from.distance_to(node.position) < 8.0:
				continue
			crossing += 1
			check(absf(from.x) > 7.5 and absf(node.position.x) > 7.5, "%s : hors de vue aux deux bouts" % place)
		check(crossing > 0, "%s : quelqu'un traverse" % place)
		life.queue_free()


func test_every_place_has_its_model() -> void:
	var paths := PathChoice.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(paths)
	var choices: Array[int] = [0, 1]
	for place: StringName in PathChoice.LANDS:
		paths.open(choices, { 0: Node3D.new(), 1: Node3D.new() }, place)
		check(paths._routes.size() == 3 and paths._glows.size() == 2, "%s : un tronc, deux chemins, leurs lanternes" % place)
		var off: float = 1.0
		for spot: Vector3 in PathChoice.SCENERY:
			off = minf(off, paths._off_path(spot.x, spot.z))
		check(off > PathChoice.PATH_WIDTH, "%s : rien ne pousse sur le sentier" % place)
	paths.queue_free()
