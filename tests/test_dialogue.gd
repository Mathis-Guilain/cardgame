extends TestCase
## Tests du dialogue de l'hermine (étape 4.4).

const OUTRO: String = "res://data/dialogues/zone1_ermine_intro.tres"


func test_outro_dialogue_data() -> void:
	var dialogue := load(OUTRO) as DialogueData
	check(dialogue != null and dialogue.lines.size() >= 3, "plusieurs répliques")
	var ermine_lines: int = 0
	for line: DialogueLine in dialogue.lines:
		check(line.text != "", "réplique non vide")
		if line.speaker == "Hermine":
			ermine_lines += 1
	check(ermine_lines >= 3, "l'hermine parle")
	check((load("res://data/zones/zone_1.tres") as ZoneData).outro_dialogue == dialogue, "la zone 1 joue ce dialogue")


func test_panel_reads_all_lines_then_finishes() -> void:
	var panel := DialoguePanel.new()
	panel.instant = true
	var done: Array[bool] = [false]
	panel.finished.connect(func() -> void: done[0] = true)
	var dialogue := load(OUTRO) as DialogueData
	panel.play(dialogue)
	check_eq(panel._text_label.text, dialogue.lines[0].text, "première réplique affichée")
	for i: int in dialogue.lines.size() - 1:
		panel.advance()
	check(panel.is_last_line(), "dernière réplique")
	check_eq(panel._next_button.text, "Fermer", "bouton Fermer à la fin")
	check(not done[0], "pas encore fini")
	panel.advance()
	check(done[0], "dialogue terminé")
	check(not panel.visible, "la boîte se ferme")
	panel.free()
