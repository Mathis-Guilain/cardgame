class_name DebugMenu
extends CanvasLayer
## Outils de test : F1 pour choisir sa zone et son combat, F2 pour gagner le combat en
## cours, F3 pour le perdre. Absent de la version envoyée aux testeurs : présent seulement
## quand on lance le jeu depuis l'éditeur, et dans la version « Debug ».
##
## Chaque saut écrit une partie toute faite dans une sauvegarde à part, puis rouvre la
## table dessus : la vraie partie du joueur n'est jamais touchée.

const FEATURE: String = "debug_menu"
const SAVE_PATH: String = "user://save_debug.json"
const TABLE_SCENE: String = "res://scenes/combat_table.tscn"
const STARTER_DECK: DeckData = preload("res://data/decks/starter_deck.tres")
const ZONE_COUNT: int = 7
const MONEY: int = 10
## À la place d'un numéro de combat : la scène juste après le boss (zones 6 et 7).
const AFTER_BOSS: int = -1

## La table en cours (null dans le menu titre).
var table: Node3D

var _screen: Control
var _keep_deck: CheckBox
var _win_button: Button
var _lose_button: Button


static func in_debug_build() -> bool:
	return OS.has_feature(FEATURE)


static func is_enabled() -> bool:
	return in_debug_build() or (OS.has_feature("editor") and DisplayServer.get_name() != "headless")


func _init(for_table: Node3D = null) -> void:
	table = for_table
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var tag := Button.new()
	tag.text = "Debug (F1)"
	tag.focus_mode = Control.FOCUS_NONE
	tag.theme = Style.theme()
	tag.add_theme_font_size_override("font_size", 16)
	tag.modulate.a = 0.85
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	tag.pressed.connect(toggle)
	add_child(tag)
	_screen = Control.new()
	_screen.theme = Style.theme()
	_screen.visible = false
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.06, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)
	var paper := PaperPanel.new(36.0)
	center.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	paper.add_child(box)
	box.add_child(Style.ink_label("Debug", 34))
	Style.ornament(box)
	for number: int in range(1, ZONE_COUNT + 1):
		_add_zone_row(box, number)
	Style.ornament(box)
	if table != null:
		_keep_deck = CheckBox.new()
		_keep_deck.text = "Garder mon deck et mon argent"
		_keep_deck.focus_mode = Control.FOCUS_NONE
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			_keep_deck.add_theme_color_override(state, Style.INK)
		box.add_child(_keep_deck)
		_win_button = Style.menu_button(box, "", finish.bind(true))
		_lose_button = Style.menu_button(box, "", finish.bind(false))
	Style.menu_button(box, "Fermer", close)


func _add_zone_row(box: Container, number: int) -> void:
	var zone: ZoneData = zone_at(number)
	var row := HBoxContainer.new()
	box.add_child(row)
	var title: Label = Style.ink_label("%d. %s" % [number, zone.display_name], 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.custom_minimum_size.x = 260
	row.add_child(title)
	for index: int in zone.encounters.size():
		_add_stop(row, str(index + 1), number, index)
	_add_stop(row, "Boss", number, zone.encounters.size())
	if zone.projection_plan != null:
		_add_stop(row, "Projection", number, AFTER_BOSS)
	elif zone.child_plan != null:
		_add_stop(row, "Enfant", number, AFTER_BOSS)


func _add_stop(row: Container, text: String, number: int, index: int) -> void:
	var button: Button = Style.menu_button(row, text, jump.bind(number, index))
	button.custom_minimum_size = Vector2(44, 36)
	button.add_theme_font_size_override("font_size", 18)


func toggle() -> void:
	if _screen.visible:
		close()
	else:
		open()


func open() -> void:
	if get_tree().paused:
		return  # le menu pause est déjà ouvert
	if table != null:
		var last_card: bool = table.run.on_child
		_win_button.text = "Libérer l'enfant (F2)" if last_card else "Gagner ce combat (F2)"
		_lose_button.text = "Épargner l'enfant (F3)" if last_card else "Perdre ce combat (F3)"
		_win_button.disabled = not can_finish(true)
		_lose_button.disabled = not can_finish(false)
		get_tree().paused = true
	_screen.visible = true


func close() -> void:
	if _screen.visible and table != null:
		get_tree().paused = false
	_screen.visible = false


func _exit_tree() -> void:
	close()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F1 or (key.keycode == KEY_ESCAPE and _screen.visible):
		toggle()
	elif key.keycode == KEY_F2:
		finish(true)
	elif key.keycode == KEY_F3:
		finish(false)
	else:
		return
	get_viewport().set_input_as_handled()


# --- Finir le combat --------------------------------------------------------------

## La projection (zone 6) est perdue d'avance : on ne peut que la perdre.
func can_finish(player_wins: bool) -> bool:
	return table != null and table.run != null and table.combat != null \
		and table.run.stage == ZoneRun.Stage.COMBAT and table.combat.phase in [Combat.Phase.DRAW, Combat.Phase.PLAY] \
		and not (player_wins and table.run.on_projection)


## Termine le combat en cours, comme si la balance avait penché. La suite (argent,
## pénalités, scènes) est celle du vrai jeu.
func finish(player_wins: bool) -> void:
	close()
	if not can_finish(player_wins) or get_tree().paused:
		return
	var combat: Combat = table.combat
	while table._busy or table._opening:  # on laisse finir ce qui bouge ; la phrase d'ouverture est passée
		if table._opening and table._speech_tween != null and table._speech_tween.is_running():
			table._skipping = true
			table._speech_tween.custom_step(60.0)
			table._skipping = false
		await get_tree().process_frame
	if table.combat != combat or not can_finish(player_wins):
		return
	if table._aimed_item != null:
		table._aim_item(null)
	if table.input.mode != PlayInput.Mode.NONE:
		table._on_cancel_pressed()
	combat.force_end(player_wins)
	table._run_queue()


# --- Changer de zone ----------------------------------------------------------------

static func zone_at(number: int) -> ZoneData:
	return load("res://data/zones/zone_%d.tres" % number) as ZoneData


## Une partie arrivée au combat `index` de la zone `number`. Sans `kept`, le deck est celui
## d'un joueur qui aurait gagné chaque zone sans rien acheter ni améliorer : cartes de
## départ, alliés, et la première carte proposée après chaque mini-boss.
static func make_run(number: int, index: int, kept: ZoneRun = null) -> ZoneRun:
	var zone: ZoneData = zone_at(number)
	var run := ZoneRun.new(zone, STARTER_DECK)
	run.money = MONEY
	if kept != null:
		run.deck = kept.deck.duplicate()
		run.money = kept.money
		run.items = kept.items + kept.items_used
		run.left_behind = kept.left_behind.duplicate()
		run.lost_cards = kept.lost_cards.duplicate()
	else:
		for earlier: int in range(1, number):
			_win_zone(run, zone_at(earlier))
	run.encounter_index = zone.encounters.size() if index == AFTER_BOSS else index
	if zone.traitor_card != null and index > 0:
		_leave_deck(run, zone.traitor_card)
	if zone.ally_card != null and run.encounter_index >= zone.ally_after:
		run.ally_joined = true
		run.ally_met = true
		if not _has_card(run, zone.ally_card):
			run.deck.append(zone.ally_card)
			run.gained_this_zone.append(zone.ally_card)
	if index == AFTER_BOSS:
		run.stage = ZoneRun.Stage.CHILD if zone.child_plan != null else ZoneRun.Stage.PROJECTION
		if zone.hero_card != null and not _has_card(run, zone.hero_card):
			run.deck.append(zone.hero_card)  # pas de projection sans le Sergent
	else:
		run.begin_zone()  # arrivée dans le vide, ou trahison au grenier
	return run


static func _win_zone(run: ZoneRun, zone: ZoneData) -> void:
	if zone.traitor_card != null:
		_leave_deck(run, zone.traitor_card)
	for card: CardData in [zone.reward_card, zone.ally_card]:
		if card != null:
			run.deck.append(card)
	for i: int in zone.boss_choice_cards.size():
		if i == 0:
			run.deck.append(zone.boss_choice_cards[i])
		else:
			run.left_behind.append(zone.boss_choice_cards[i])
	if zone.hero_card != null:
		_leave_deck(run, zone.hero_card)


static func _has_card(run: ZoneRun, card: CardData) -> bool:
	return run.deck.any(func(other: CardData) -> bool: return other.id == card.id)


static func _leave_deck(run: ZoneRun, card: CardData) -> void:
	run.deck = run.deck.filter(func(other: CardData) -> bool: return other.id != card.id)


func jump(number: int, index: int) -> void:
	var keeps: bool = _keep_deck != null and _keep_deck.button_pressed
	var next: ZoneRun = make_run(number, index, table.run if keeps else null)
	var flags: Dictionary = { "defeat_explained": false, "outro_done": false, "night_fallen": false }
	close()
	if SaveGame.write(next, flags, SAVE_PATH):
		_open_table.call_deferred(get_tree(), table if table != null else get_parent())


## L'ancienne scène part d'abord : deux décors en même temps se gêneraient.
static func _open_table(tree: SceneTree, old_scene: Node) -> void:
	old_scene.free()
	var fresh: Node = (load(TABLE_SCENE) as PackedScene).instantiate()
	fresh.autosave = true
	fresh.save_path = SAVE_PATH
	fresh.resume_save = true
	tree.root.add_child(fresh)
	tree.current_scene = fresh
