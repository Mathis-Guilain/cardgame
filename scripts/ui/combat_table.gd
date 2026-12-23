extends Node3D
## Table de combat en 3D (étapes 3 et 4.2). Affichage seulement : aucune règle ici.
##
## Elle joue la zone 1 grâce à ZoneRun : combat → coup de cloche → événement → combat
## suivant… jusqu'au vieux monsieur. Une défaite fait rejouer le même combat.
##
## Tout est construit en code (la scène ne contient qu'un nœud) :
## la table, la lumière, la caméra, les couloirs, les piles, la balance,
## et une surcouche 2D (boutons, une ligne de texte en bas, infobulles).
##
## Le moteur calcule un tour entier d'un coup et émet ses signaux. La table les
## range dans une FILE D'ANIMATIONS puis les joue une par une ; pendant ce temps,
## les clics sont ignorés. À la fin, `_sync()` aligne l'affichage sur l'état réel.

const STARTER_DECK: DeckData = preload("res://data/decks/starter_deck.tres")
const TRASH_CARD: CardData = preload("res://data/cards/trash.tres")
const ZONE_1: ZoneData = preload("res://data/zones/zone_1.tres")
## L'hermine explique la première défaite avec pénalités (brouillon, à réécrire).
const FIRST_DEFEAT_DIALOGUE: DialogueData = preload("res://data/dialogues/ermine_first_defeat.tres")
## L'hermine propose le raccourci (à partir de la 3e défaite dans la zone). Brouillon.
const SHORTCUT_DIALOGUE: DialogueData = preload("res://data/dialogues/ermine_shortcut.tres")
## Zone de test (structure des zones 2 à 6, étape 5), en attendant la zone 2.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY

# Disposition de la table (en mètres).
const LANE_SPACING: float = 0.9
const PLAYER_ROW_Z: float = 0.6
const ENEMY_ROW_Z: float = -0.6
## Hauteur d'où tombent les objets pendant un combat de boss.
const FALL_HEIGHT: float = 4.5
const HAND_Z: float = 2.0
const HAND_MAX_WIDTH: float = 4.8
const DECK_POS := Vector3(2.9, 0.0, 1.25)
const TRASH_POS := Vector3(2.9, 0.0, 0.2)
const DISCARD_POS := Vector3(2.9, 0.0, -0.85)
## La cloche de comptoir : finit le tour, puis passe à la suite après le combat.
const BELL_POS := Vector3(3.0, 0.0, 2.2)
const ENEMY_SPAWN := Vector3(0.0, 1.2, -2.6)
const SCALE_POS := Vector3(-2.4, 0.0, 0.1)
## La flèche qui montre à qui c'est de jouer, la bourse et les objets du joueur.
const DISC_POS := Vector3(1.85, 0.0, -1.78)
## La roue des règles (boss final), à la place du tourne-disque.
const WHEEL_POS := Vector3(2.0, 0.0, -1.86)
const ARROW_POS := Vector3(2.13, 0.0, 0.0)
const PURSE_POS := Vector3(-3.15, 0.0, 2.15)
const ITEMS_POS := Vector3(-3.35, 0.0, 1.35)
const ITEMS_SPACING: float = 0.52
## Un coup d'au moins 5 dégâts secoue toute la table.
const BIG_HIT: int = 5
## Hauteur du fléau.
const SCALE_HEIGHT: float = 1.1
const SCALE_HALF: float = 0.7
## Zoom sur la balance quand elle bouge : où se place la caméra, et où elle regarde.
const SCALE_ZOOM_EYE := Vector3(-0.85, 2.1, 2.35)
const SCALE_ZOOM_TARGET := Vector3(-2.35, 0.75, 0.15)
## L'aiguille du cadran tourne plus que le fléau, pour bien se lire.
const SCALE_MAX_ANGLE: float = 22.0

## Coffre : posé au milieu de la table ; ses cartes sortent vers le joueur.
const CHEST_POS := Vector3(0, 0, -0.5)
const CHEST_CARD_Z: float = 0.75
const CHEST_CARD_SPACING: float = 1.0
## Autel et établi : les cartes du deck sont posées sur deux rangées devant le joueur.
const CHOICE_ROWS_Z: Array[float] = [0.7, 1.75]
const CHOICE_MAX_WIDTH: float = 4.6
const CHOICE_SPACING: float = 0.74
const COLOR_SACRIFICE := Color(1.0, 0.4, 0.15)
## Autel de sacrifice : bloc de pierre au milieu de la table, deux emplacements.
const ALTAR_POS := Vector3(0, 0, -0.55)
const ALTAR_TOP: float = 0.36
const ALTAR_SLOT_X: float = 0.62
## Établi (amélioration) : plateau de bois au milieu de la table, marteau à droite.
const BENCH_POS := Vector3(0, 0, -0.55)
## Comptoir de la boutique (même place que l'établi) et poubelle à sa droite.
## Le décor des deux chemins est derrière la table, la caméra y va.
## L'adversaire est assis au bout de la table ; la caméra s'approche quand il parle.
## Ce qu'on voit en entrant dans une zone, avant de s'asseoir à la table.
static var ARRIVAL_VIEW := Transform3D(Basis(), Vector3(0, 2.3, 5.4)).looking_at(Vector3(0, 0.3, -4.0), Vector3.UP)
const FIGURE_POS := Vector3(0, 0, -3.1)
## Places des cartes qui discutent, devant la caméra : celle qui parle est plus haute et plus près.
const TALK_POS := Vector3(0, 0.29, -2.15)
const LISTEN_POS := Vector3(0, 0.17, -2.45)
const TALK_SPACING: float = 0.95
const FIGURE_EYE := Vector3(0, 2.35, 1.15)
## D'où l'on voit à la fois la balance et l'adversaire quand on gagne.
static var VICTORY_VIEW := Transform3D(Basis(), Vector3(0.55, 2.45, 3.3)).looking_at(Vector3(-0.55, 0.65, -1.5), Vector3.UP)
## Quand le joueur lève les yeux : d'où il regarde, vers quoi, et de combien la souris
## tourne la tête (gauche-droite, haut-bas, en radians).
const LOOK_EYE := Vector3(0, 2.25, 2.35)
const LOOK_AT := Vector3(0, 1.0, -3.1)
const LOOK_TURN := Vector2(0.5, 0.16)
const COUNTER_POS := Vector3(0, 0, -0.55)
const COUNTER_TOP: float = 0.3
const COUNTER_SLOTS_X: Array[float] = [-1.42, -0.72, -0.02]
const GOLDEN_SLOT_X: float = 0.74
const ITEM_SLOT_X: float = 1.42
const COUNTER_DEPTH: float = 1.4
## La poubelle prend la place des Ordures, rangées hors des combats.
const BIN_POS := TRASH_POS
## Création de carte : plateau du fond, avec 3 places (ATK, PV, sigils) et le résultat.
const FORGE_POS := Vector3(0, 0, -0.55)
const FORGE_TOP: float = 0.05
const FORGE_OFFER_Z: float = 1.35
## La carte qui naît est plus grande que les autres.
const FORGE_CARD_SCALE: float = 1.35
const ROLE_COLORS: Array[Color] = [Color(1.0, 0.45, 0.3), Color(0.45, 0.95, 0.45), Color(0.45, 0.7, 1.0)]
const BENCH_TOP: float = 0.3
## Rotation du marteau : levé, puis frappant la carte.
const HAMMER_UP: float = -55.0
const HAMMER_DOWN: float = 0.0

const SLOT_NORMAL := Color(0.25, 0.2, 0.16)
const SLOT_ENEMY := Color(0.28, 0.17, 0.15)
## Dans le vide blanc, la table est blanche : cases gris pâle, tracées au crayon.
const SLOT_WHITE := Color(0.7, 0.7, 0.73)
const PENCIL := Color(0.25, 0.25, 0.3, 0.5)
const HIGHLIGHT := {
	PlayInput.LaneState.CAN_SACRIFICE: Color(0.86, 0.58, 0.36),
	PlayInput.LaneState.SACRIFICE: Color(0.86, 0.26, 0.22),
	PlayInput.LaneState.TARGET: Color(0.74, 0.86, 0.68),
	PlayInput.LaneState.SACRIFICE_TARGET: Color(0.88, 0.8, 0.5),
}
const COLOR_SELECTED := Color(0.94, 0.8, 0.5)
const ECHO_COLOR := Color(0.78, 0.6, 1.0)
## Les marques sont tracées à la craie sur la table : à peine visibles, plus nettes quand
## elles servent.
const CHALK := Color(0.96, 0.93, 0.84)
const CHALK_FAINT: float = 0.13
const CHALK_CARD: Texture2D = preload("res://art/table/chalk_card.svg")
const CHALK_RING: Texture2D = preload("res://art/table/chalk_ring.svg")

## Vrai : pas d'animation (tests). Les étapes de la file s'enchaînent sans attendre.
var instant: bool = false
## Sauvegarde automatique entre les combats. Activée par le menu titre seulement :
## les tests et les démonstrations ne touchent jamais à la sauvegarde du joueur.
var autosave: bool = false
var save_path: String = SaveGame.DEFAULT_PATH
## Vrai si le menu titre demande de reprendre la partie sauvegardée (« Continuer »).
var resume_save: bool = false
## Dernier contenu écrit (on n'écrit que s'il a changé).
var _last_saved: String = ""
## Vrai une fois la scène de fin de zone (l'hermine qui se présente) jouée.
var _outro_done: bool = false
## Zone 1 : la nuit tombe d'un coup à la première carte étrange, et elle reste.
var _night_fallen: bool = false
var _pause: PauseMenu
var _music: Music
## Le joueur lève les yeux de la table pour regarder son adversaire (touche Z).
var _looking: bool = false
var _look_tween: Tween
var _look_button: Button
var _deck_button: Button
## Terre fertile (zone 3) : la terre et les pousses de chaque case, { camp : [Node3D] }.
var _soils: Dictionary = { P: [] as Array[Node3D], E: [] as Array[Node3D] }
## Givre (zone 4) : les cristaux de chaque case, { camp : [Node3D] }.
var _frosts: Dictionary = { P: [] as Array[Node3D], E: [] as Array[Node3D] }
## Écho (zone 5) : les ondes de chaque couloir.
var _echoes: Array[Node3D] = []
## Disque tournant (zone 6).
var _disc: DiscDial
## La roue des règles (boss final, zone 7).
var _wheel: RuleWheel
## La fin : l'enfant une fois libre, les cartes posées sur la table, le chapeau, les traces de
## pas, et vrai quand le vieux monsieur est devenu une carte.
var _child_figure: OpponentFigure
var _scene_cards: Dictionary = {}
var _scene_props: Array[Node3D] = []
var _old_man_is_card: bool = false
var _credits: Credits
## Le film qu'on rembobine (fin de l'enfant libéré), et ce qu'on a rangé pour montrer des salles vides.
var _rewind_film: ColorRect
var _put_away: Array[Node3D] = []
## Écart entre les cartes qui discutent (plus grand quand il y a quelqu'un à voir derrière).
var _talk_spacing: float = TALK_SPACING

var run: ZoneRun
var combat: Combat
var input: PlayInput
var journal: CombatLog

## CardInstance → Card3D, pour toutes les cartes visibles (main et plateau).
var _nodes: Dictionary = {}
var _queue: Array[Callable] = []
var _busy: bool = false

var _player_slots: Array[MeshInstance3D] = []
var _slot_chalks: Array[MeshInstance3D] = []
var _enemy_grounds: Array[StandardMaterial3D] = []
var _enemy_chalks: Array[StandardMaterial3D] = []
var _enemy_slots: Array[MeshInstance3D] = []
var _scale_beam: Node3D
var _scale_pans: Array[Node3D] = []
var _tilt_tween: Tween
## Aiguille du cadran (elle remplace le chiffre de la balance).
var _needle: Node3D
var _scale_base: Node3D
## Écart affiché quand la balance bouge (« +3 », « −2 ») : monte et s'efface.
var _camera: Camera3D
## Position normale de la caméra (on y revient après le zoom sur la balance).
var _camera_home: Transform3D
## Les bonbons de la balance (0 = plateau de l'ennemi, au fond ; 1 = joueur, devant).
var _candies: Candies
## Valeur actuellement montrée par la balance (elle ne bouge qu'en fin de tour).
var _shown_balance: int = 0
var _pile_labels: Dictionary = {}
## Pile sous la souris (« deck », « trash », « discard » ou rien).
var _hovered_pile: String = ""

## Paroles du vendeur et résultat des achats, en bas de l'écran.
var _subtitle_label: Label
## Grand aperçu de la carte survolée.
## Carte sous la souris, et carte soulevée (la même, sauf pendant une animation).
var _hovered_card: Card3D
var _raised_card: Card3D
var _bell: Node3D
var _bell_area: Area3D
var _bell_dome: MeshInstance3D
var _bell_knob: MeshInstance3D
var _bell_tween: Tween
## Lueurs qui respirent autour du deck et de la cloche quand on peut cliquer dessus.
var _deck_glow: MeshInstance3D
var _bell_glow: MeshInstance3D
var _purse: Purse
## Le nombre écrit sur la bourse.
var _money_label: Label3D
var _arrow: TurnArrow
## Objets du joueur, sur la table ; celui qu'on est en train de viser (sinon null).
var _item_models: Array[ItemModel] = []
var _aimed_item: ItemModel
## L'objet à vendre sur le comptoir, ou sorti du coffre.
var _offered_item: ItemModel
var _item_tag: Node3D
var _sheet: DrawingSheet
var _room: Room
var _piles: Dictionary = {}
## Fenêtre qui liste les cartes du deck ou de la défausse (clic sur la pile).
## Cartes du deck ou de la défausse étalées sur un tapis (clic sur la pile).
var _pile_display: PileDisplay
## Vrai pendant la marche d'une zone à la suivante.
var _walking: bool = false
var _walk: Tween
## La fin : le chapeau posé sur la table, et les cartes libérées qui volent avec la caméra.
var _hat: Node3D
var _flock: CardFlock
## Écran noir avec un texte, entre deux zones.
var _transition: ColorRect
## Le chemin qui se sépare en deux, pour choisir le prochain événement.
var _paths: PathChoice
var _shop: ShopChoice
var _lamps: ProgressLamps
var _dial: Node3D
## Décor que porte la balance en ce moment.
var _scale_place: StringName = &""
## La table elle-même (voir TableLook), et le lieu dont elle porte la tenue.
var _table_top: Node3D
var _table_place: StringName = &""
var _chest: Node3D
var _chest_lid: Node3D
## Ouverture du coffre : arrêtée si le joueur choisit avant la fin.
var _chest_tween: Tween
var _altar: Node3D
var _altar_choice: AltarChoice
## Bouton sous la flèche de l'autel, et une plaque par sigil quand il faut en choisir un.
var _graft_button: TableButton
var _sigil_buttons: Array[TableButton] = []
## « Partir » : quitte l'événement en cours.
var _leave_button: TableButton
var _creation_choice: CreationChoice
## Choix « prendre le raccourci ? » (oui / non).
var _shortcut_panel: PanelContainer
var _forge: Node3D
## Anneau de la couleur du choix en cours, sous la carte vierge.
var _forge_ring: StandardMaterial3D
var _create_button: TableButton
## Création de carte : le choix dont les 3 cartes sont posées sur la table (-1 = aucun).
var _laid_role: int = -1
var _forge_result: Card3D
var _bench: Node3D
var _hammer: Node3D
var _upgrade_choice: UpgradeChoice
## Cartes du deck posées sur la table pendant l'autel ou l'établi (une par carte différente).
var _choice_nodes: Array[Card3D] = []
## Carte posée sur l'établi.
var _bench_card: Card3D
## Les deux stats de la carte posée sur l'établi, mises en évidence et cliquables
## (indice ZoneRun.UpgradeStat : ATTACK, HEALTH).
var _stat_buttons: Array[Node3D] = []
## Cartes posées sur l'autel : à gauche la sacrifiée, à droite celle qui reçoit.
var _altar_left: Card3D
var _counter: Node3D
var _bin: Node3D
var _bin_label: Label3D
var _bin_model: BinModel
var _bin_price: Node3D
## Cartes posées sur le comptoir (à vendre, et l'Ordure dorée) et leurs étiquettes de prix.
var _shop_cards: Array[Card3D] = []
var _price_tags: Dictionary = {}
var _altar_right: Card3D
## Cartes sorties du coffre, en attente du choix du joueur.
var _chest_cards: Array[Card3D] = []
var _dialogue: DialoguePanel
## Carte qui arrive sur la table pendant une scène (l'hermine, Sergent Boulon…).
var _guest_node: Card3D
var _lamp: SpotLight3D
var _figure: OpponentFigure
## Ombre de l'objet qui va tomber (boss), et l'objet qui tombe en ce moment.
var _fall_shadow: MeshInstance3D
var _shadow_tween: Tween
var _falling_card: CardInstance
## L'objet en 3D posé sur sa case, avant qu'il devienne une carte.
var _fallen_object: FallingObject
## Ce que dit l'adversaire en ce moment (sous-titre), et le mouvement de caméra qui va avec.
var _speech: String = ""
var _speech_tween: Tween
## Vrai pendant la phrase d'ouverture : un clic la passe.
var _opening: bool = false
## Vrai pendant qu'un clic avance la scène jusqu'au bout : pas de son.
var _skipping: bool = false
var _name_plate: NamePlate
## Cartes qui discutent, au premier plan (l'hermine, le Sergent…), et celle qui parle.
var _talkers: Array[Card3D] = []
var _talking_card: Card3D
## Vrai une fois que la première carte étrange de ce combat est arrivée.
var _strange_seen: bool = false
## Réplique affichée au début d'un combat rejoué après une défaite.
var _defeat_line: String = ""
## Vrai une fois que l'hermine a expliqué la défaite avec pénalités (une seule fois par partie).
var _defeat_explained: bool = false
## À appeler quand le dialogue en cours se termine (sinon : fin de zone).
var _after_dialogue: Callable
## Les cartes qui parlent en combat : le tour de la dernière phrase, cette phrase, celles qui
## sont tombées (elles le diront en revenant), et celles qui ont déjà parlé du boss.
var _remark_turn: int = -1
var _last_remark: String = ""
var _fallen: Dictionary = {}
var _boss_was_named: Dictionary = {}


func _ready() -> void:
	Style.apply(get_tree())
	get_viewport().physics_object_picking = true
	add_child(Sounds.new())
	_music = Music.new()
	add_child(_music)
	_build_world()
	_build_hud()
	_pause = PauseMenu.new()
	add_child(_pause)
	if DebugMenu.is_enabled():
		add_child(DebugMenu.new(self))
	if resume_save and load_saved_game():
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var demo: bool = Array(args).any(func(arg: String) -> bool: return arg.begins_with("--demo"))
	if demo:
		instant = true
	if args.has("--demo-shop") or args.has("--demo-chest") or args.has("--demo-altar") or args.has("--demo-upgrade"):
		# Captures des événements : 10 bonbons pour avoir de quoi acheter.
		_new_run(ZONE_1, [], 10)
	else:
		_new_run()
	if args.has("--demo"):
		_play_demo_turns(2)
	elif args.has("--demo-shop"):
		# Capture d'écran : premier combat gagné, puis la boutique (avec l'aperçu de la 3e carte).
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		_on_continue_pressed()
		var forced_shop: Array[int] = [ZoneRun.EventType.SHOP]
		run.event_choices = forced_shop
		_on_event_chosen(ZoneRun.EventType.SHOP)
		instant = false
		get_viewport().warp_mouse(Vector2(670, 200))
		_on_card_hovered(_shop_cards[2], true)
	elif args.has("--demo-paths"):
		# Premier combat gagné : les deux chemins, à jouer à la souris.
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		instant = false
		_on_continue_pressed()
	elif args.has("--demo-chest"):
		# Capture d'écran : zone de test, premier combat gagné, puis le coffre (animé).
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		_on_continue_pressed()
		instant = false
		var forced_chest: Array[int] = [ZoneRun.EventType.CHEST]
		run.event_choices = forced_chest
		_on_event_chosen(ZoneRun.EventType.CHEST)
	elif args.has("--demo-altar"):
		# Capture d'écran : zone de test, premier combat gagné, puis l'autel avec un choix fait.
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		_on_continue_pressed()
		var forced: Array[int] = [ZoneRun.EventType.ALTAR]
		run.event_choices = forced
		_on_event_chosen(ZoneRun.EventType.ALTAR)
		instant = false
		for i: int in run.deck.size():
			if run.deck[i].id == &"pan_knight":
				_altar_choice.select_sacrifice(i)
				break
		for i: int in run.deck.size():
			if run.deck[i].id == &"goblin":
				_altar_choice.select_receiver(i)
				break
	elif args.has("--demo-upgrade"):
		# Capture d'écran : zone de test, premier combat gagné, puis l'établi (un Gobelin frappé).
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		_on_continue_pressed()
		var forced_upgrade: Array[int] = [ZoneRun.EventType.UPGRADE]
		run.event_choices = forced_upgrade
		_on_event_chosen(ZoneRun.EventType.UPGRADE)
		instant = false
		for i: int in run.deck.size():
			if run.deck[i].id == &"goblin":
				_upgrade_choice.select_card(i)
				break
		get_tree().create_timer(2.5, false).timeout.connect(_on_upgrade_requested.bind(ZoneRun.UpgradeStat.ATTACK))
	elif args.has("--demo-scale"):
		# Capture d'écran : l'ennemi a 4 points, le joueur passe de 6 à 9 (écart +5).
		var before: Array[int] = [4, 6]
		var after: Array[int] = [4, 9]
		_show_balance(2, before)
		instant = false
		_animate_balance(5, after)
	elif args.has("--demo-defeat") or args.has("--demo-shortcut"):
		# Défaite dans une zone « dure » (comme les zones 2 à 6, qui n'existent pas encore) :
		# on gagne un combat, on achète une carte, puis on perd → création de carte.
		var hard_zone := ZONE_1.duplicate() as ZoneData
		hard_zone.defeat_resets_zone = true
		_new_run(hard_zone, [], 10)
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		_on_continue_pressed()
		var forced_shop: Array[int] = [ZoneRun.EventType.SHOP]
		run.event_choices = forced_shop
		_on_event_chosen(ZoneRun.EventType.SHOP)
		_on_shop_card_clicked(_shop_cards[0])
		_on_shop_left()
		if args.has("--demo-shortcut"):
			# Comme si on avait déjà perdu deux fois : cette défaite est la 3e.
			run.zone_defeats = 2
			_defeat_explained = true
		combat.board.balance.add_player_damage(3)
		combat.board.balance.add_enemy_damage(Balance.WIN_GAP + 3)
		combat._check_end()
		_run_queue()
		instant = false
		_on_continue_pressed()  # la défaite est animée
	elif args.has("--demo-zone2"):
		# Zone 1 gagnée d'office (10 bonbons) : il reste à cliquer « Entrer dans le garage ».
		run.deck.append(ZONE_1.reward_card)
		run.money = 10
		run.encounter_index = ZONE_1.encounters.size()
		run.stage = ZoneRun.Stage.ZONE_DONE
		combat.phase = Combat.Phase.ENDED
		combat.outcome = Balance.Outcome.PLAYER_WON
		instant = false
		_show_zone_done()
	elif args.has("--demo-car"):
		# La voiture, tout de suite (des objets tombent un tour sur deux).
		_new_run(ZONE_1.next_zone)
		run.encounter_index = run.zone.encounters.size()
		instant = false
		_new_combat()
	elif args.has("--demo-zone3") or args.has("--demo-plant"):
		# La serre : premier combat, ou la plante géante.
		var third: ZoneData = ZONE_1.next_zone.next_zone
		run.deck.append_array([ZONE_1.reward_card, ZONE_1.next_zone.ally_card])
		_new_run(third, run.deck, 8, ZONE_1.next_zone.boss_choice_cards.slice(0, 2))
		if args.has("--demo-plant"):
			run.encounter_index = third.encounters.size()
		instant = false
		_new_combat()
	elif args.has("--demo-zone4") or args.has("--demo-snowman"):
		# La chambre froide : premier combat, ou le bonhomme de neige.
		var third: ZoneData = ZONE_1.next_zone.next_zone
		run.deck.append_array([ZONE_1.reward_card, ZONE_1.next_zone.ally_card, third.ally_card])
		_new_run(third.next_zone, run.deck, 10, third.boss_choice_cards.slice(0, 2))
		if args.has("--demo-snowman"):
			run.encounter_index = run.zone.encounters.size()
		instant = false
		_new_combat()
	elif args.has("--demo-zone5") or args.has("--demo-mirror") or args.has("--demo-betrayal"):
		# Le grenier : la trahison de la Naine, le premier combat, ou le grand miroir.
		var fourth: ZoneData = ZONE_1.next_zone.next_zone.next_zone
		run.deck.append_array([ZONE_1.reward_card, ZONE_1.next_zone.ally_card])
		if args.has("--demo-betrayal"):
			run.deck.append(fourth.next_zone.traitor_card)
		instant = not args.has("--demo-betrayal")
		_new_run(fourth.next_zone, run.deck, 12, fourth.boss_choice_cards.slice(0, 2))
		if args.has("--demo-mirror"):
			run.encounter_index = run.zone.encounters.size()
		if not args.has("--demo-betrayal"):
			instant = false
			_new_combat()
	elif args.has("--demo-zone6") or args.has("--demo-turntable") or args.has("--demo-sacrifice"):
		# La salle des souvenirs : premier combat, la platine géante, ou la scène du Sergent.
		var fifth := load("res://data/zones/zone_5.tres") as ZoneData
		run.deck.append_array([ZONE_1.reward_card, ZONE_1.next_zone.ally_card, fifth.ally_card])
		_new_run(fifth.next_zone, run.deck, 14, fifth.boss_choice_cards.slice(0, 2))
		if not args.has("--demo-zone6"):
			run.encounter_index = run.zone.encounters.size()
		if args.has("--demo-sacrifice"):
			_new_combat()
			combat.board.balance.add_player_damage(Balance.WIN_GAP)
			combat._check_end()
			_run_queue()
			_on_continue_pressed()
			instant = false
			_on_boss_card_clicked(_chest_cards[0])
		else:
			instant = false
			_new_combat()
	elif args.has("--demo-zone7") or args.has("--demo-final") or args.has("--demo-child") or args.has("--demo-freed") or args.has("--demo-spared"):
		# Le vide blanc : l'arrivée, le boss final, la carte de l'enfant, ou une des deux fins.
		run.deck.append_array([ZONE_1.reward_card, ZONE_1.next_zone.ally_card])
		var lost: Array[CardData] = [run.deck[0], run.deck[1]]
		instant = not args.has("--demo-zone7")
		_new_run(load("res://data/zones/zone_7.tres") as ZoneData, run.deck, 0, ZONE_1.next_zone.boss_choice_cards.slice(0, 2), lost)
		if not args.has("--demo-zone7"):
			_dialogue.visible = false
			_after_dialogue = Callable()
			_dismiss_talkers()
			run.end_arrival()
			run.encounter_index = run.zone.encounters.size()
			if args.has("--demo-final"):
				instant = false
				_new_combat()
			else:
				run.stage = ZoneRun.Stage.CHILD if args.has("--demo-child") else ZoneRun.Stage.ENDING
				run.child_spared = args.has("--demo-spared")
				_new_combat()
				_hide_combat()
				instant = false
				if args.has("--demo-child"):
					_play_last_card()
				else:
					_play_ending()
	elif args.has("--demo-ally") or args.has("--demo-choice"):
		# Zone 2 : on gagne d'office le combat 4 (Sergent Boulon) ou la voiture (choix d'une carte).
		run.deck.append(ZONE_1.reward_card)
		_new_run(ZONE_1.next_zone, run.deck)
		run.encounter_index = 3 if args.has("--demo-ally") else run.zone.encounters.size()
		run.ally_joined = args.has("--demo-choice")
		_new_combat()
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		instant = false
		_on_continue_pressed()
	elif args.has("--demo-sigils"):
		# Bagarreur et Susceptible déjà posés, face à des cartes : il suffit de finir le tour.
		var cards_shown: Array = [[P, 1, "mechanic"], [P, 2, "big_brother"], [E, 1, "tape_roll"], [E, 2, "goblin"]]
		for entry: Array in cards_shown:
			combat.board.remove_card(entry[0], entry[1])
			combat.board.place_card(entry[0], entry[1], CardInstance.new(load("res://data/cards/%s.tres" % entry[2]) as CardData))
		_run_queue()
		instant = false
	elif args.has("--demo-pile"):
		# Capture d'écran : la fenêtre du deck, au début du premier combat.
		open_pile("deck")
	elif args.has("--demo-outro"):
		# Capture d'écran : on gagne toute la zone d'office pour voir la scène de l'hermine.
		while not run.is_boss_fight():
			combat.board.balance.add_player_damage(Balance.WIN_GAP)
			combat._check_end()
			_run_queue()
			_on_continue_pressed()
			_demo_skip_event()
		combat.board.balance.add_player_damage(Balance.WIN_GAP)
		combat._check_end()
		_run_queue()
		instant = false
		_on_continue_pressed()
	elif args.has("--demo-boss"):
		# Capture d'écran : on saute au vieux monsieur et on joue jusqu'à la première carte étrange.
		for i: int in run.zone.encounters.size():
			combat.board.balance.add_player_damage(Balance.WIN_GAP)
			combat._check_end()
			_run_queue()
			_on_continue_pressed()
			_demo_skip_event()
		_on_draw_pressed()
		_on_end_turn_pressed()
		_on_draw_pressed()
		instant = false
		for node: Card3D in _nodes.values():
			node.instant = false
		_on_end_turn_pressed()


## Démonstrations : passe l'événement proposé sans rien y faire.
func _demo_skip_event() -> void:
	while run.stage == ZoneRun.Stage.ALLY and _dialogue.visible:
		_dialogue.advance()
	if run.stage != ZoneRun.Stage.EVENT_CHOICE:
		return
	_close_paths()
	run.choose_event(run.event_choices[0])
	if run.stage == ZoneRun.Stage.CHEST:
		run.take_chest_card(run.chest_offer[0])
	run.leave_event()
	_new_combat()


func _process(delta: float) -> void:
	_update_raised_card()
	if _looking:
		_follow_mouse(delta)
	_animate_echoes()
	var pulse: float = 0.5 + 0.18 * sin(Time.get_ticks_msec() / 420.0)
	for glow: MeshInstance3D in [_deck_glow, _bell_glow]:
		(glow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = pulse


## D : voir son deck. Pendant la création, on tape le nom.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_D and (_can_see_deck() or _pile_display.visible):
		_toggle_deck()
		get_viewport().set_input_as_handled()
	elif key != null and not _busy and _creation_choice.is_naming():
		if key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_on_create_requested()
			get_viewport().set_input_as_handled()
		elif _creation_choice.type_key(key):
			get_viewport().set_input_as_handled()


## Clic droit (ou Échap) : on repose la carte qu'on allait jouer, ou on annule le choix
## en cours à l'autel, à l'établi ou à la boutique. Échap sans rien à annuler : pause.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_opening or _busy or input == null):
		_pause.open()
		get_viewport().set_input_as_handled()
		return
	if _opening:
		var any_click := event as InputEventMouseButton
		if any_click != null and any_click.pressed:
			_skipping = true
			_speech_tween.custom_step(60.0)
			_skipping = false
			get_viewport().set_input_as_handled()
		return
	if input == null or _busy:
		return
	if _look_event(event):
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	var right_click: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT
	if not right_click and not event.is_action_pressed("ui_cancel"):
		return
	if _aimed_item != null:
		_aim_item(null)
	elif _altar_choice.is_open:
		_altar_choice.clear_selection()
	elif _upgrade_choice.is_open and _upgrade_choice.card_index != -1:
		_upgrade_choice.click_card(_upgrade_choice.card_index)
	elif _shop.is_open and _shop.to_remove != null:
		_shop.select_to_remove(_shop.to_remove)
	elif _creation_choice.is_open:
		_creation_choice.undo()
	elif input.mode != PlayInput.Mode.NONE:
		_on_cancel_pressed()
	elif not right_click:
		_pause.open()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Lever les yeux --------------------------------------------------------------

## On peut regarder l'adversaire pendant son tour, quand rien ne bouge.
func _can_look() -> bool:
	return run != null and run.stage == ZoneRun.Stage.COMBAT and not _busy and _figure.visible and _aimed_item == null


## Z, flèche du haut ou molette vers le haut : lever les yeux. S, flèche du bas, molette
## vers le bas, clic droit ou Échap : revenir à la table. (Touches à leur place sur le
## clavier : Z et S en AZERTY, W et S en QWERTY.)
func _look_event(event: InputEvent) -> bool:
	var up: bool = false
	var down: bool = false
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		up = key.physical_keycode == KEY_W or key.keycode == KEY_UP
		down = key.physical_keycode == KEY_S or key.keycode in [KEY_DOWN, KEY_ESCAPE]
	elif click != null and click.pressed:
		up = click.button_index == MOUSE_BUTTON_WHEEL_UP
		down = click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT]
	if up and not _looking and _can_look():
		_look(true)
		return true
	if down and _looking:
		_look(false)
		return true
	return false


func _look(up: bool) -> void:
	if _looking == up:
		return
	_looking = up
	if _look_tween != null:
		_look_tween.kill()
		_look_tween = null
	if instant:
		_camera.transform = _look_view(Vector2.ZERO) if up else _camera_home
	elif not up:
		_look_tween = create_tween()
		_look_tween.tween_property(_camera, "transform", _camera_home, Tempo.of(0.3)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_refresh_hud()


## La vue quand on lève les yeux. `turn` : la souris, de -1 à 1 dans les deux sens.
func _look_view(turn: Vector2) -> Transform3D:
	var view: Transform3D = Transform3D(Basis(), LOOK_EYE).looking_at(LOOK_AT, Vector3.UP)
	view.basis = Basis(Vector3.UP, -turn.x * LOOK_TURN.x) * view.basis * Basis(Vector3.RIGHT, -turn.y * LOOK_TURN.y)
	return view


## La tête suit la souris, en douceur.
func _follow_mouse(delta: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var turn: Vector2 = (get_viewport().get_mouse_position() / screen * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	_camera.transform = _camera.transform.interpolate_with(_look_view(turn), 1.0 - exp(-7.0 * delta))


# --- Combat --------------------------------------------------------------------

## Recommence la zone depuis le début, avec le deck de départ.
## `zone` : la zone à jouer. `cards` / `money` : ce que le joueur garde de la zone
## précédente (vide = deck de départ). L'argent est gardé d'une zone à l'autre, même
## quand la monnaie change de nom (GAME_DESIGN.md, « Monnaie »). `left_behind` : les cartes
## refusées après le mini-boss, que les ennemis joueront corrompues ; `lost_cards` : celles
## perdues en route, qu'on retrouve dans le vide blanc.
func _new_run(zone: ZoneData = ZONE_1, cards: Array[CardData] = [], money: int = 0, left_behind: Array[CardData] = [], lost_cards: Array[CardData] = []) -> void:
	var deck: DeckData = STARTER_DECK
	if not cards.is_empty():
		deck = DeckData.new()
		deck.cards = cards.duplicate()
	run = ZoneRun.new(zone, deck)
	# Après une défaite (zones 2 à 6), le deck est complété avec des cartes de départ.
	run.starter_cards = STARTER_DECK.cards.duplicate()
	run.money = money
	run.left_behind = left_behind.duplicate()
	run.lost_cards = lost_cards.duplicate()
	_clear_ending()
	_close_paths()
	_close_shop()
	_close_forge()
	_shortcut_panel.visible = false
	_after_dialogue = Callable()
	_close_chest()
	_close_altar()
	_close_bench()
	_dialogue.visible = false
	_dismiss_talkers()
	if _guest_node != null:
		_guest_node.queue_free()
		_guest_node = null
	_defeat_line = ""
	_outro_done = false
	_night_fallen = false
	_show_balance(0)  # plus un bonbon de la partie ou de la zone d'avant
	if run.begin_zone():
		_empty_table()
		if run.stage == ZoneRun.Stage.ARRIVAL:
			_play_arrival()
		elif run.stage == ZoneRun.Stage.COMPANION:
			_play_companion()
		else:
			_play_betrayal()
		return
	_new_combat()


## Reprend la partie sauvegardée, à l'étape où elle était (un combat recommence
## depuis le début). Rend faux s'il n'y a pas de sauvegarde lisible.
func load_saved_game() -> bool:
	var saved: Dictionary = SaveGame.read(save_path)
	if saved.is_empty():
		return false
	var saving: bool = autosave
	autosave = false  # la remise à zéro ne doit pas écraser la sauvegarde
	var was_instant: bool = instant
	instant = true
	_new_run()
	instant = was_instant
	autosave = saving
	run = saved["run"]
	var flags: Dictionary = saved["flags"]
	_defeat_explained = bool(flags.get("defeat_explained", false))
	_outro_done = bool(flags.get("outro_done", false))
	_night_fallen = bool(flags.get("night_fallen", _outro_done))
	instant = was_instant or run.stage != ZoneRun.Stage.COMBAT
	_new_combat()
	instant = was_instant
	if run.stage == ZoneRun.Stage.COMBAT:
		journal.add("Partie reprise.")
		_refresh_hud()
		return true
	_hide_combat()
	journal.add("Partie reprise.")
	match run.stage:
		ZoneRun.Stage.EVENT_CHOICE:
			_open_paths()
		ZoneRun.Stage.SHOP:
			_open_shop_scene()
		ZoneRun.Stage.CHEST:
			if run.chest_taken != null or run.chest_item_taken:
				# On avait déjà gardé une carte (ou un objet) : on sort du coffre.
				run.leave_event()
				_after_event()
			else:
				_open_chest_scene()
		ZoneRun.Stage.ALTAR:
			_open_altar_scene()
		ZoneRun.Stage.UPGRADE:
			_open_bench_scene()
		ZoneRun.Stage.CARD_CREATION:
			if not _defeat_explained:
				_play_defeat(0, run.money)
			else:
				_open_forge_scene()
		ZoneRun.Stage.SHORTCUT_OFFER:
			_offer_shortcut()
		ZoneRun.Stage.ALLY:
			_play_ally()
		ZoneRun.Stage.BETRAYAL:
			_play_betrayal()
		ZoneRun.Stage.FAREWELL:
			_play_farewell()
		ZoneRun.Stage.PROJECTION:
			_play_projection()
		ZoneRun.Stage.SACRIFICE:
			_play_sacrifice()
		ZoneRun.Stage.ARRIVAL:
			_play_arrival()
		ZoneRun.Stage.COMPANION:
			_play_companion()
		ZoneRun.Stage.CHILD:
			_play_last_card()
		ZoneRun.Stage.ENDING:
			_play_ending()
		ZoneRun.Stage.BOSS_CHOICE:
			_open_boss_choice()
		ZoneRun.Stage.ZONE_DONE:
			if _outro_done:
				_show_zone_done()
			else:
				_play_outro()
	_refresh_hud()
	return true


## Écrit la sauvegarde si la partie a changé depuis la dernière fois.
func _autosave() -> void:
	if not autosave or run == null:
		return
	var flags: Dictionary = { "defeat_explained": _defeat_explained, "outro_done": _outro_done, "night_fallen": _night_fallen }
	var text: String = JSON.stringify(SaveGame.to_dict(run, flags))
	if text == _last_saved:
		return
	if SaveGame.write(run, flags, save_path):
		_last_saved = text


func _new_combat() -> void:
	for node: Card3D in _nodes.values():
		node.queue_free()
	_nodes.clear()
	_queue.clear()
	_strange_seen = false
	_remark_turn = -1
	_boss_was_named.clear()
	_aimed_item = null
	_look(false)
	_hide_fall_shadow()
	if _fallen_object != null:
		_fallen_object.queue_free()
		_fallen_object = null
	_set_room_light(false)
	combat = run.create_combat(TRASH_CARD)
	input = PlayInput.new(combat)
	journal = CombatLog.new(combat)
	_connect_engine_signals()
	journal.add("— %s —" % _encounter_title())
	if _defeat_line != "":
		journal.add(_defeat_line)
	_figure.instant = instant
	_room.instant = instant
	_purse.instant = instant
	_arrow.instant = instant
	_room.build(run.zone.place_name())
	_room.day = 0.0 if _night_fallen else 1.0
	_dress_scale(run.zone.place_name())
	_dress_table(run.zone.place_name())
	_candies.place = run.zone.place_name()
	_candies.teeth = run.zone.currency_name == "dents"
	_candies.fingers = run.zone.currency_name == "doigts"
	_candies.eyes = run.zone.currency_name == "yeux"
	_room.set_focus(0.0, 0.5)
	_arrow.point_to(P)
	if not ((run.on_projection or run.on_child) and _figure.visible and _figure.look == run.current_enemy().look):
		_figure.arrive(run.current_enemy().look, _boss_makes_entrance())
	if run.on_projection:
		_set_room_light(true)  # il n'y a plus que la lumière du film
	var started: Combat = combat
	for side: int in [P, E]:
		for frost: Node3D in _frosts[side]:
			frost.visible = false
	for echo: Node3D in _echoes:
		echo.visible = false
	_disc.visible = false
	_disc.show_body(true)
	_wheel.visible = false
	_wheel.instant = instant
	_wheel.show_rule(-1)
	combat.start()
	_show_soils()
	_refresh_music()
	if not instant:
		if _boss_makes_entrance():
			await _play_boss_entrance()
			if combat != started:
				return
		await _play_opening()
		if combat != started:
			return
	_run_queue()


## Un boss fait son entrée la première fois ; quand on rejoue le combat perdu, il s'assoit.
func _boss_makes_entrance() -> bool:
	return not instant and run.is_boss_fight() and not run.on_projection and not run.on_child and _defeat_line == "" \
		and BossEntrance.has(run.current_enemy().look)


## L'arrivée du boss, les yeux levés vers lui, et son nom. Un clic la passe.
func _play_boss_entrance() -> void:
	_busy = true
	_opening = true
	_refresh_hud()
	if _look_tween != null:
		_look_tween.kill()
	if _walk != null and _walk.is_running():  # on vient d'entrer : on découvre d'abord la pièce
		await _walk.finished
	var enemy: EnemyPlan = run.current_enemy()
	var sound := func(what: StringName) -> void:
		if not _skipping:
			_sfx(what)
	var entrance := BossEntrance.new(_figure, _room, self, sound, func() -> void:
		if not _skipping:
			_shake_view())
	_speech_tween = create_tween()
	create_tween().tween_property(_camera, "transform", _look_view(Vector2.ZERO), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	entrance.play(_speech_tween, enemy.look, run.zone.is_empty_place, func() -> void: _name_plate.show_name(enemy.opponent_name))
	await _speech_tween.finished
	_name_plate.hide_name()
	_opening = false
	_busy = false


## La vue tremble (la voiture freine, la terre se soulève).
func _shake_view() -> void:
	var tremble := create_tween()
	for i: int in 6:
		var force: float = 0.05 * (1.0 - i / 6.0)
		tremble.tween_property(_camera, "h_offset", force * (1.0 if i % 2 == 0 else -1.0), 0.045)
		tremble.parallel().tween_property(_camera, "v_offset", -force * (1.0 if i % 3 == 0 else -1.0), 0.045)
	tremble.tween_property(_camera, "h_offset", 0.0, 0.05)
	tremble.parallel().tween_property(_camera, "v_offset", 0.0, 0.05)


## Début du combat : un zoom sur l'adversaire, une seule phrase, retour à la table.
## Après une défaite en zone 1, c'est la réplique de la défaite. Un clic passe la phrase.
func _play_opening() -> void:
	var line: String = _defeat_line if _defeat_line != "" else run.opening_line()
	if line == "":
		return
	_busy = true
	_opening = true
	_refresh_hud()
	# Quand on arrive dans une nouvelle zone, on la regarde d'abord un instant.
	# Il finit d'arriver avant de parler.
	_speak(line, maxf(1.7 if _walking else 0.35, _figure.entrance_time() / Tempo.FACTOR - 0.35))
	await _speech_tween.finished
	_opening = false
	_busy = false


## L'adversaire dit `line` : la caméra s'approche de lui, puis revient.
## Rend la durée (sans Tempo).
func _speak(line: String, delay: float = 0.0) -> float:
	if instant:
		return 0.0
	var hold: float = clampf(line.length() * 0.028, 1.1, 2.8)
	var view := Transform3D(Basis(), FIGURE_EYE).looking_at(FIGURE_POS + OpponentFigure.FACE, Vector3.UP)
	if _look_tween != null:
		_look_tween.kill()
	_speech_tween = create_tween()
	_speech_tween.tween_interval(Tempo.of(delay))
	_speech_tween.tween_property(_camera, "transform", view, Tempo.of(0.5)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_speech_tween.tween_callback(func() -> void:
		_speech = line
		_figure.talk(Tempo.of(hold))
		Sounds.talk(run.current_enemy().look, Tempo.of(hold * 0.85))
		_refresh_hud())
	_speech_tween.tween_interval(Tempo.of(hold))
	_speech_tween.tween_callback(func() -> void:
		_speech = ""
		_refresh_hud())
	_speech_tween.tween_property(_camera, "transform", _camera_home, Tempo.of(0.45)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return delay + 0.5 + hold + 0.45


## « Combat 2/3 : Une maman pressée » ou « Mini-boss : Le vieux monsieur ».
func _encounter_title() -> String:
	var enemy_name: String = run.current_enemy().opponent_name
	if run.on_betrayal or run.stage in [ZoneRun.Stage.BETRAYAL, ZoneRun.Stage.FAREWELL]:
		return run.zone.traitor_plan.opponent_name
	if run.on_projection or run.stage in [ZoneRun.Stage.PROJECTION, ZoneRun.Stage.SACRIFICE]:
		return run.zone.projection_plan.opponent_name
	if run.on_child or run.stage in [ZoneRun.Stage.CHILD, ZoneRun.Stage.ENDING]:
		return "La dernière carte"
	if run.stage in [ZoneRun.Stage.ARRIVAL, ZoneRun.Stage.COMPANION]:
		return run.zone.display_name
	if run.is_boss_fight():
		return "%s : %s" % ["Boss final" if run.zone.child_plan != null else "Mini-boss", enemy_name]
	return "Combat %d/%d : %s" % [run.encounter_index + 1, run.zone.encounters.size(), enemy_name]


## Après la fin d'un combat : le parcours de zone décide de la suite.
func _on_continue_pressed() -> void:
	if _busy or combat.phase != Combat.Phase.ENDED:
		return
	var won: bool = combat.outcome == Balance.Outcome.PLAYER_WON
	if won and not run.on_betrayal and not run.zone.is_empty_place:
		journal.add(_win_money_text())
	var ended: Combat = combat
	await _say_goodbye(won)
	if combat != ended:
		return
	var lit_before: int = run.combats_won()
	var money_before: int = run.money
	run.finish_combat(combat)
	_defeat_line = ""
	if not run.stage in [ZoneRun.Stage.COMBAT, ZoneRun.Stage.SACRIFICE, ZoneRun.Stage.CHILD, ZoneRun.Stage.ENDING]:
		_figure.leave()
	if run.combats_won() > lit_before:
		_refresh_lights()
	match run.stage:
		ZoneRun.Stage.COMBAT:
			if not won and not run.zone.defeat_lines.is_empty():
				_defeat_line = run.zone.defeat_lines[(run.defeats_on_current - 1) % run.zone.defeat_lines.size()]
			_new_combat()
		ZoneRun.Stage.EVENT_CHOICE:
			_collect_money(run.money - money_before)
			_open_paths(_empty_scale() * 0.7)
			_refresh_hud()
		ZoneRun.Stage.CARD_CREATION:
			journal.add("Défaite : retour au début de la zone.")
			if run.last_defeat_money_lost > 0:
				journal.add("−%d %s." % [run.last_defeat_money_lost, run.zone.currency_name])
			_play_defeat(lit_before, money_before)
		ZoneRun.Stage.FAREWELL:
			_empty_scale()
			_play_farewell()
		ZoneRun.Stage.SACRIFICE:
			_empty_scale()
			_play_sacrifice()
		ZoneRun.Stage.CHILD:
			_empty_scale()
			_play_last_card()
		ZoneRun.Stage.ENDING:
			_empty_scale()
			_play_ending()
		ZoneRun.Stage.ALLY:
			_collect_money(run.money - money_before)
			_empty_scale()
			_play_ally()
		ZoneRun.Stage.BOSS_CHOICE:
			_collect_money(run.money - money_before)
			_empty_scale()
			_open_boss_choice()
		ZoneRun.Stage.ZONE_DONE:
			_collect_money(run.money - money_before)
			_empty_scale()
			_play_outro()


## Fin du combat : l'adversaire dit une dernière phrase, puis s'en va. Un clic la passe.
func _say_goodbye(won: bool) -> void:
	var enemy: EnemyPlan = run.current_enemy()
	var lines: Array[String] = enemy.beaten_lines if won else enemy.winning_lines
	if lines.is_empty() or run.on_betrayal or run.on_projection or run.on_child:
		return
	var line: String = lines.pick_random()
	journal.add(line)
	if instant:
		return
	_busy = true
	_opening = true
	_look(false)
	_refresh_hud()
	_speak(line)
	await _speech_tween.finished
	_opening = false
	_busy = false


## L'argent gagné s'envole du plateau du joueur jusque dans la bourse.
func _collect_money(gain: int) -> void:
	if run.zone.is_empty_place:
		return
	_purse.set_money(run.money - gain, run.zone.currency_icon)
	_purse.receive(gain, run.money, SCALE_POS + Vector3(0, 0.5, 0.7))


## Fin de zone : le vieux monsieur part, une carte reste sur la table… et elle parle.
func _play_outro() -> void:
	_set_room_light(false)
	_clear_enemy_side()
	if run.zone.reward_card != null:
		_bring_guest(run.zone.reward_card)
	if run.zone.outro_dialogue != null:
		_dialogue.instant = instant
		_dialogue.play(run.zone.outro_dialogue)
		_refresh_hud()
	else:
		_on_outro_finished()


## Les cartes de l'adversaire repartent avec lui.
func _clear_enemy_side() -> void:
	for card: CardInstance in _nodes.keys():
		var node: Card3D = _nodes[card]
		if node.side == E:
			_nodes.erase(card)
			node.leave_to(ENEMY_SPAWN)


## Une nouvelle carte arrive sur la table (elle va parler).
func _bring_guest(data: CardData) -> void:
	_guest_node = Card3D.new()
	_guest_node.instant = instant
	_guest_node.position = ENEMY_SPAWN
	add_child(_guest_node)
	_guest_node.show_card(CardInstance.new(data), P, false, data.attack)
	_guest_node.set_highlight(COLOR_SELECTED)
	_guest_node.move_to(Vector3(0, 0.05, ENEMY_ROW_Z), 0.0, 0.9)


## L'allié de la zone sort de sa cachette, parle, puis rejoint le deck.
func _play_ally() -> void:
	_set_room_light(false)
	_clear_enemy_side()
	_bring_guest(run.zone.ally_card)
	_after_dialogue = _on_ally_welcomed
	_dialogue.instant = instant
	_dialogue.play(run.ally_scene())
	_refresh_hud()


func _on_ally_welcomed() -> void:
	_guest_node.leave_to(DECK_POS)
	_guest_node = null
	journal.add("%s rejoint ton deck." % run.zone.ally_card.display_name)
	run.welcome_ally()
	_announce([run.zone.ally_notice] as Array[String] if run.zone.ally_notice != "" else [] as Array[String], _after_ally)


func _after_ally() -> void:
	if run.stage == ZoneRun.Stage.EVENT_CHOICE:
		_open_paths(0.5)
		_refresh_hud()
	else:
		_new_combat()


## La table est prête (décor, balance, lumières), mais aucun combat n'a commencé.
func _empty_table() -> void:
	var was_instant: bool = instant
	instant = true
	_new_combat()
	instant = was_instant
	_hide_combat()


## Hors combat : le combat de la table reste fini et invisible.
func _hide_combat() -> void:
	_figure.visible = false
	_hide_fall_shadow()
	for node: Card3D in _nodes.values():
		node.visible = false
	for echo: Node3D in _echoes:
		echo.visible = false
	_disc.visible = false
	_wheel.visible = false
	combat.phase = Combat.Phase.ENDED
	combat.outcome = Balance.Outcome.PLAYER_WON


## Trahison (zone 5) : une carte quitte le deck et passe de l'autre côté de la table.
func _play_betrayal() -> void:
	_play_entrance(run.zone.traitor_dialogue, func() -> void:
		if run.start_betrayal_fight():
			_new_combat())


## Vide blanc (zone 7) : l'hermine fait le point sur l'histoire avant le premier combat.
func _play_arrival() -> void:
	_play_entrance(run.zone.arrival_dialogue, func() -> void:
		if run.end_arrival():
			_new_combat())


## Une carte du deck a quelque chose à dire avant le premier combat (le Sergent Boulon).
func _play_companion() -> void:
	_play_entrance(run.zone.companion_dialogue, func() -> void:
		if run.end_companion_scene():
			_new_combat())


## On découvre la pièce, on s'assoit, puis `dialogue` se joue ; `after` vient ensuite.
func _play_entrance(dialogue: DialogueData, after: Callable) -> void:
	var current: ZoneRun = run
	_after_dialogue = after
	_refresh_hud()
	if _walking and not instant:  # on découvre d'abord la pièce
		_busy = true
		await get_tree().create_timer(Tempo.of(2.2), false).timeout
		if run != current:
			return
		var sit: Tween = create_tween()
		sit.tween_property(_camera, "transform", _camera_home, Tempo.of(0.9)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await sit.finished
		_busy = false
	_dialogue.instant = instant
	_dialogue.play(dialogue)
	_refresh_hud()


## Gagné ou perdu : elle est libérée, puis la zone commence.
func _play_farewell() -> void:
	_set_room_light(false)
	_clear_enemy_side()
	for node: Card3D in _nodes.values():
		node.leave_to(DECK_POS)
	_nodes.clear()
	_after_dialogue = func() -> void:
		if run.end_betrayal():
			if run.stage == ZoneRun.Stage.COMPANION:
				_play_companion()
			else:
				_new_combat()
			journal.add("%s est libre." % run.zone.traitor_card.display_name)
	_dialogue.instant = instant
	_dialogue.play(run.zone.traitor_won_dialogue if run.betrayal_won else run.zone.traitor_lost_dialogue)
	_refresh_hud()


## Zone 6, après la platine : le vieux monsieur sort de l'écran. On lève les yeux vers lui,
## il parle, puis le combat écrit d'avance commence.
func _play_projection() -> void:
	var current: ZoneRun = run
	_set_room_light(true)
	_figure.instant = instant
	_figure.arrive(run.zone.projection_plan.look)
	_sfx(&"mutate")
	_refresh_hud()
	await _raise_eyes()
	if run != current or run.stage != ZoneRun.Stage.PROJECTION:
		return
	_after_dialogue = func() -> void:
		_talk_spacing = TALK_SPACING
		if run.start_projection_fight():
			if not instant:
				create_tween().tween_property(_camera, "transform", _camera_home, Tempo.of(0.6)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			_new_combat()
	_dialogue.instant = instant
	_dialogue.play(run.zone.projection_dialogue)
	_refresh_hud()


## Il a pris toutes les cartes : le Sergent parle une dernière fois, et saute.
func _play_sacrifice() -> void:
	var current: ZoneRun = run
	_set_room_light(true)
	if not _figure.visible:  # partie reprise ici
		_figure.instant = instant
		_figure.arrive(run.zone.projection_plan.look)
	_refresh_hud()
	_busy = not instant
	for node: Card3D in _nodes.values():  # les cartes s'arrachent de la table, une par une
		node.leave_to(FIGURE_POS + Vector3(0, 1.6, 0.4))
		if not instant:
			_sfx(&"draw")
			await get_tree().create_timer(Tempo.of(0.12), false).timeout
	_nodes.clear()
	await _raise_eyes()
	if run != current or run.stage != ZoneRun.Stage.SACRIFICE:
		return
	_after_dialogue = _burn_projection
	_dialogue.instant = instant
	_dialogue.play(run.zone.sacrifice_dialogue)
	_refresh_hud()


## Il a sauté dans la lumière : le film brûle, et toutes les autres cartes retombent.
func _burn_projection() -> void:
	var current: ZoneRun = run
	_talk_spacing = TALK_SPACING
	_busy = not instant
	_refresh_hud()
	if not instant:
		await get_tree().create_timer(Tempo.of(0.5), false).timeout
	_sfx(&"burn")
	_figure.burn(Tempo.of(1.4))
	if _room.screen != null:
		_room.screen.instant = instant
		_room.screen.burn()
	if not instant:
		_shake_table()
		Effects.sparkle(self, FIGURE_POS + Vector3(0, 1.5, 0.4), Color(1.0, 0.6, 0.25))
		await get_tree().create_timer(Tempo.of(1.5), false).timeout
		for i: int in mini(run.deck.size(), 10):  # les cartes libérées
			if run.deck[i].id == run.zone.hero_card.id:
				continue
			_fly_card(run.deck[i], FIGURE_POS + Vector3(randf_range(-0.8, 0.8), 2.2, 0.5), DECK_POS)
			_sfx(&"place")
			await get_tree().create_timer(Tempo.of(0.14), false).timeout
		var sit: Tween = create_tween()
		sit.tween_property(_camera, "transform", _camera_home, Tempo.of(0.9)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await sit.finished
		if run != current:
			return
	_busy = false
	_after_dialogue = func() -> void:
		if run.end_sacrifice():
			journal.add("%s a quitté ton deck pour toujours." % run.zone.hero_card.display_name)
			_play_outro()
	_dialogue.instant = instant
	_dialogue.play(run.zone.mourning_dialogue)
	_refresh_hud()


## Le boss final est battu : il ne reste qu'une carte dans la main du vieux monsieur.
func _play_last_card() -> void:
	var current: ZoneRun = run
	_set_room_light(false)
	_clear_table_cards()
	_seat_old_man()
	_refresh_hud()
	await _raise_eyes()
	if run != current or run.stage != ZoneRun.Stage.CHILD:
		return
	_after_dialogue = func() -> void:
		_talk_spacing = TALK_SPACING
		if run.start_child_fight():
			if not instant:
				create_tween().tween_property(_camera, "transform", _camera_home, Tempo.of(0.8)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			_new_combat()
	_dialogue.instant = instant
	_dialogue.play(run.zone.child_dialogue)
	_refresh_hud()


## La fin choisie par le joueur : l'enfant libéré, ou le vieux monsieur qui le rejoint. Ce qui
## se passe pendant le dialogue est dans `_play_cue`.
func _play_ending() -> void:
	var current: ZoneRun = run
	_set_room_light(false)
	var child: CardData = _child_card()
	if run.child_spared:  # sa carte reste sur la table
		for card: CardInstance in _nodes.keys():
			if card.data == child:
				_scene_cards[child] = _nodes[card]
				_nodes.erase(card)
		if not _scene_cards.has(child):
			_put_scene_card(child)
		(_scene_cards[child] as Card3D).set_highlight(Color.TRANSPARENT)
		(_scene_cards[child] as Card3D).move_to(_scene_pos(0))
	_clear_table_cards()
	_seat_old_man()
	_refresh_hud()
	await _raise_eyes()
	if run != current or run.stage != ZoneRun.Stage.ENDING:
		return
	_after_dialogue = _leave_the_white
	_dialogue.instant = instant
	_dialogue.play(run.zone.spared_dialogue if run.child_spared else run.zone.freed_dialogue)
	_refresh_hud()


func _child_card() -> CardData:
	return run.zone.child_plan.placements[0].card if run.zone.child_plan != null else null


func _clear_table_cards() -> void:
	for node: Card3D in _nodes.values():
		node.leave_to(ENEMY_SPAWN if node.side == E else DECK_POS)
	_nodes.clear()


## Le vieux monsieur est en face (il l'est déjà, sauf si on reprend une partie ici).
func _seat_old_man() -> void:
	if not _figure.visible:
		_figure.instant = instant
		_figure.arrive(run.zone.boss.look)


## Les cartes de la fin sont posées côte à côte au milieu de la table.
func _scene_pos(index: int) -> Vector3:
	return Vector3((index - 1) * LANE_SPACING, 0.05, ENEMY_ROW_Z)


func _put_scene_card(data: CardData) -> void:
	var node := Card3D.new()
	node.instant = instant
	add_child(node)
	node.position = _scene_pos(_scene_cards.size())
	node.show_card(CardInstance.new(data), P, false, data.attack)
	_scene_cards[data] = node


## Ce qui se passe sur la table pendant une réplique de la fin. Rend vrai si personne n'a
## plus à bouger pour cette réplique.
func _play_cue(cue: StringName) -> bool:
	match cue:
		&"child_out":  # il n'est plus dans sa carte
			_child_figure.instant = instant
			_child_figure.arrive(_child_card().id)
			_sfx(&"summon")
			if not instant:
				Effects.sparkle(self, _child_figure.position + Vector3(0, 1.3, 0.4), Color(1.0, 0.92, 0.7))
				Sounds.talk(_child_card().id, 1.0)
			return true
		&"they_leave":
			_child_figure.leave()
			for node: Card3D in _talkers:
				node.lower()
				node.leave_to(FIGURE_POS + Vector3(-1.1, -1.2, -3.0))
			_talkers.clear()
			_talking_card = null
			var steps := Node3D.new()
			add_child(steps)
			_scene_props.append(steps)
			VoidRoom.footprints(steps)
			if not instant:  # on les suit des yeux
				var view: Transform3D = Transform3D(Basis(), Vector3(-3.4, 3.0, -2.4)).looking_at(Vector3(-4.1, -1.7, -9.0), Vector3.UP)
				create_tween().tween_property(_camera, "transform", view, Tempo.of(1.8)).set_delay(Tempo.of(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			return true
		&"left_alone":  # retour vers le vieux monsieur
			if not instant:
				create_tween().tween_property(_camera, "transform", _look_view(Vector2.ZERO), Tempo.of(1.2)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		&"old_man_card":
			_old_man_is_card = true
			_put_scene_card(run.zone.old_man_card)
			_talk_spacing = 1.3  # ils seront trois à parler
			_blink(func() -> void:
				_figure.visible = false
				_lay_hat())
			return true
		&"three_cards":
			for node: Card3D in _talkers:
				node.lower()
				if not _scene_cards.has(node.card.data):
					_scene_cards[node.card.data] = node
					node.move_to(_scene_pos(2))
				node.set_highlight(Color.TRANSPARENT)
			_talkers.clear()
			_talking_card = null
			if not instant:
				create_tween().tween_property(_camera, "transform", _camera_home, Tempo.of(1.6)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			return true
	return false


## On ferme les yeux un instant : `change` se passe pendant ce temps.
func _blink(change: Callable) -> void:
	if instant:
		change.call()
		return
	_transition.color = Color.WHITE
	_transition.modulate.a = 0.0
	_transition.visible = true
	var blink: Tween = create_tween()
	blink.tween_property(_transition, "modulate:a", 1.0, Tempo.of(0.7))
	blink.tween_callback(change)
	blink.tween_interval(Tempo.of(0.5))
	blink.tween_property(_transition, "modulate:a", 0.0, Tempo.of(0.9))
	blink.tween_callback(func() -> void: _transition.visible = false)


## Le chapeau du vieux monsieur, posé au bout de la table.
func _lay_hat() -> void:
	var hat := Node3D.new()
	_hat = hat
	hat.position = Vector3(0, 0.02, -2.0)
	hat.rotation.y = 0.35
	add_child(hat)
	_scene_props.append(hat)
	var felt: Material = Props.plain(Color(0.16, 0.14, 0.2))
	Props.tube(hat, 0.5, 0.5, 0.03, Vector3(0, 0.015, 0), felt, 32)
	Props.tube(hat, 0.3, 0.28, 0.4, Vector3(0, 0.22, 0), felt, 28)
	Props.tube(hat, 0.292, 0.29, 0.08, Vector3(0, 0.08, 0), Props.plain(Color(0.48, 0.13, 0.15)), 28)


## Le dernier mot est dit. L'enfant libéré : tout se rembobine, salle après salle, et on
## ressort du garage au soleil. L'enfant épargné : la table et ses trois cartes s'effacent
## doucement dans le blanc. Un clic accélère.
func _leave_the_white() -> void:
	if instant:
		_show_credits()
		return
	_busy = true
	_look_button.visible = false
	_transition.color = Color.WHITE
	_transition.modulate.a = 0.0
	_transition.visible = true
	_walk = create_tween()
	if run.child_spared:
		_fade_into_white()
	else:
		_rewind_home()
	_walk.tween_callback(_show_credits)


## L'enfant épargné : les trois cartes et le chapeau sur la table, puis seuls dans le blanc,
## puis seulement les trois cartes, bien en face, et enfin plus rien (Mathis, 11e partie).
func _fade_into_white() -> void:
	var near: Transform3D = Transform3D(Basis(), Vector3(0, 3.6, 3.4)).looking_at(Vector3(0, 0.1, -0.9), Vector3.UP)
	var front: Transform3D = Transform3D(Basis(), Vector3(0, 2.2, 4.4)).looking_at(Vector3(0, 1.25, -0.6), Vector3.UP)
	var closer: Transform3D = front.translated_local(Vector3(0, 0, -0.55))
	_walk.tween_property(_camera, "transform", near, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walk.tween_property(_transition, "modulate:a", 1.0, 1.1)
	_walk.tween_callback(_empty_the_white)
	_walk.tween_interval(0.3)
	_walk.tween_property(_transition, "modulate:a", 0.0, 1.6)
	_walk.tween_interval(1.8)
	# Le chapeau s'efface, les cartes se lèvent.
	_walk.tween_method(_fade_hat, 1.0, 0.0, 1.6)
	_walk.tween_property(_camera, "transform", front, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var cards: Array = _scene_cards.values()
	for i: int in cards.size():
		var side: float = i - (cards.size() - 1) / 2.0
		var stands := Basis.from_euler(Vector3(PI / 2.0 - 0.17, 0, 0)).rotated(Vector3.UP, -0.14 * side)
		var pose := Transform3D(stands.scaled(Vector3.ONE * 1.25), Vector3(side * 1.75, 1.3 - 0.06 * absf(side), -0.5 + 0.22 * absf(side)))
		_walk.parallel().tween_property(cards[i], "transform", pose, 2.2).set_delay(0.18 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_walk.tween_property(_camera, "transform", closer, 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walk.parallel().tween_property(_transition, "modulate:a", 1.0, 4.0).set_delay(3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_walk.tween_interval(0.8)


## Plus de table ni de décor : il ne reste que les cartes de la fin et le chapeau, sur du blanc.
func _empty_the_white() -> void:
	var kept: Array = _scene_cards.values() + _scene_props + [_room, _camera]
	for part: Node in get_children():
		var thing := part as Node3D
		if thing != null and thing.visible and not thing in kept:
			thing.visible = false
			_put_away.append(thing)
	_room.show_decor(false)
	var soft := Node3D.new()
	add_child(soft)
	_scene_props.append(soft)
	Props.light(soft, Vector3(0, 3.4, 3.2), Color(1.0, 0.97, 0.92), 1.5, 9.0)


func _fade_hat(much: float) -> void:
	for node: Node in (_hat.find_children("*", "MeshInstance3D", true, false) if is_instance_valid(_hat) else []):
		(node as MeshInstance3D).transparency = 1.0 - much
		(node as MeshInstance3D).visible = much > 0.01


func _rewind_home() -> void:
	const PLACES: Array[StringName] = [&"void", &"memories", &"attic", &"cold_room", &"greenhouse", &"garage"]
	var film: ShaderMaterial = _rewind_film.material
	var show_film := func(on: bool) -> void:
		_rewind_film.visible = on
		_dialogue.visible = false
	_walk.tween_callback(show_film.bind(true))
	_flock = CardFlock.new()
	_camera.add_child(_flock)
	_walk.tween_method(func(much: float) -> void: film.set_shader_parameter("strength", much), 0.0, 1.0, 0.5)
	for i: int in PLACES.size():
		var time: float = maxf(1.35 - 0.12 * i, 0.75)  # de plus en plus vite
		if i > 0:
			_flash_to(film, func() -> void: _show_empty_room(PLACES[i]))
		_walk.tween_callback(func() -> void:
			_sfx(&"turn")
			_free_the_cards(PLACES[i]))
		_walk.tween_property(_camera, "transform", _backwards(1.0), time).from(_backwards(0.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Et dehors, il fait beau.
	var door: Transform3D = Transform3D(Basis(), Vector3(0, -0.45, -5.7)).looking_at(Vector3(0, -0.45, -7.0), Vector3.UP)
	var outside: Transform3D = Transform3D(Basis(), Vector3(0, 0.7, 4.4)).looking_at(Vector3(0.7, 2.5, -6.4), Vector3.UP)
	_flash_to(film, func() -> void:
		_show_empty_room(&"stand")
		_table_top.visible = false
		_room.show_sun(true)
		_room.open_exit(0.01)
		_camera.transform = door
		_go_outside())
	_walk.tween_method(func(much: float) -> void: film.set_shader_parameter("strength", much), 1.0, 0.0, 0.8)
	_walk.tween_callback(show_film.bind(false))
	_walk.tween_callback(func() -> void: _sfx(&"door"))
	_walk.tween_property(_camera, "transform", outside, 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Les cartes passent au-dessus de nous et montent ; on les suit des yeux.
	var sky: Transform3D = Transform3D(Basis(), Vector3(0.2, 1.0, 5.0)).looking_at(Vector3(2.6, 5.6, -6.4), Vector3.UP)
	_walk.tween_property(_camera, "transform", sky, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walk.parallel().tween_callback(_room.close_exit.bind(1.6)).set_delay(0.6)
	_walk.tween_interval(0.8)
	_walk.tween_property(_transition, "modulate:a", 1.0, 2.2)


## Quelques cartes de la salle rejoignent le vol : « J'ai beaucoup de monde à laisser sortir. »
func _free_the_cards(place: StringName) -> void:
	var zone: ZoneData = ZONE_1
	while zone != null and zone.place_name() != place:
		zone = zone.next_zone
	if zone == null or not is_instance_valid(_flock):
		return
	var from: Array[CardData] = zone.boss_choice_cards if not zone.boss_choice_cards.is_empty() else zone.merchant_cards
	for i: int in 3:
		_flock.add_bird(from[i % from.size()].art if not from.is_empty() else null)


## Dehors : le vol sort du garage, des traces de pas s'en vont dans l'herbe, et un ballon
## rouge monte.
func _go_outside() -> void:
	if is_instance_valid(_flock):
		_flock.reparent(self, false)
		_flock.transform = Transform3D.IDENTITY
		_flock.release(Vector3(0, -0.5, -6.9))
	var garden := Node3D.new()
	add_child(garden)
	_scene_props.append(garden)
	VoidRoom.steps_home(garden)
	var balloon := Node3D.new()
	garden.add_child(balloon)
	Props.ball(balloon, 0.3, Vector3.ZERO, Props.plain(Color(0.86, 0.2, 0.2), 0.25), Vector3(1.0, 1.18, 1.0))
	Props.tube(balloon, 0.0, 0.055, 0.08, Vector3(0, -0.38, 0), Props.plain(Color(0.7, 0.14, 0.15)), 8)
	Props.rod(balloon, Vector3(0, -0.4, 0), Vector3(0.05, -1.3, 0), 0.007, Props.plain(Color(0.9, 0.88, 0.82)))
	balloon.position = Vector3(-3.6, -0.6, -4.6)
	var rise: Tween = balloon.create_tween()
	rise.tween_property(balloon, "position", Vector3(3.2, 9.5, -9.0), 13.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Un éclair : la salle change pendant qu'on ne voit que du blanc.
func _flash_to(film: ShaderMaterial, change: Callable) -> void:
	var flash := func(much: float) -> void: film.set_shader_parameter("flash", much)
	_walk.tween_method(flash, 0.0, 1.0, 0.09)
	_walk.tween_interval(0.03)
	_walk.tween_callback(change)
	_walk.tween_interval(0.05)
	_walk.tween_method(flash, 1.0, 0.0, 0.12)


## La caméra qui recule à travers une salle : 0 = contre le mur du fond, 1 = derrière la table.
static func _backwards(way: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.9, -4.4).lerp(Vector3(0, 2.7, 4.6), way)).looking_at(Vector3(0, 0.9, -7.0).lerp(Vector3(0, 0.4, -4.0), way), Vector3.UP)


## Une salle où il n'y a plus personne, avec sa table.
func _show_empty_room(place: StringName) -> void:
	if _put_away.is_empty():
		for part: Node in get_children():
			var thing := part as Node3D
			if thing != null and thing.visible and not thing in [_room, _camera, _table_top]:
				thing.visible = false
				if not thing in [_figure, _child_figure]:
					_put_away.append(thing)
	_room.day = 1.0
	_room.build(place)
	_room.set_mood(Room.Mood.NORMAL)
	_dress_table(place)


## Le générique. La partie est terminée : sa sauvegarde est effacée.
func _show_credits() -> void:
	if autosave:
		SaveGame.erase(save_path)
		autosave = false
	_look_button.visible = false
	_credits.play()


## Une nouvelle partie (ou zone) commence : plus rien de la fin sur la table.
func _clear_ending() -> void:
	for node: Node3D in _scene_cards.values() + _scene_props:
		if is_instance_valid(node):
			node.queue_free()
	_scene_cards.clear()
	_scene_props.clear()
	_old_man_is_card = false
	_hat = null
	if is_instance_valid(_flock):
		_flock.queue_free()
	_flock = null
	_room.show_decor(true)
	for thing: Node3D in _put_away:
		if is_instance_valid(thing):
			thing.visible = true
	_put_away.clear()
	_table_top.visible = true
	_room.show_sun(false)
	_rewind_film.visible = false
	if _credits.visible:
		_transition.visible = false
		_busy = false
	_child_figure.visible = false
	_credits.visible = false


## La caméra se lève vers celui qui est en face, et les cartes qui parlent s'écartent.
func _raise_eyes() -> void:
	_talk_spacing = 2.15
	if instant:
		return
	_busy = true
	var glance: Tween = create_tween()
	glance.tween_property(_camera, "transform", _look_view(Vector2.ZERO), Tempo.of(1.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	glance.tween_interval(Tempo.of(0.4))
	await glance.finished
	_busy = false


## Après le mini-boss : les ennemis de la zone sont posés sur la table, le joueur en garde un.
func _open_boss_choice() -> void:
	_set_room_light(false)
	for card: CardInstance in _nodes.keys():
		(_nodes[card] as Card3D).leave_to(ENEMY_SPAWN if _nodes[card].side == E else DISCARD_POS)
	_nodes.clear()
	var count: int = run.zone.boss_choice_cards.size()
	for i: int in count:
		var data: CardData = run.zone.boss_choice_cards[i]
		var node := Card3D.new()
		node.instant = instant
		node.position = ENEMY_SPAWN
		add_child(node)
		node.show_card(CardInstance.new(data), P, false, data.attack)
		node.clicked.connect(_on_boss_card_clicked)
		node.hovered.connect(_on_card_hovered)
		_chest_cards.append(node)
		node.move_to(Vector3((i - (count - 1) / 2.0) * CHEST_CARD_SPACING, 0.02, 0.2), 0.0, 0.6 + 0.25 * i)
	_refresh_hud()


## La carte choisie rejoint le deck ; les autres s'enfoncent dans l'ombre
## (elles reviendront corrompues dans la zone suivante).
func _on_boss_card_clicked(node: Card3D) -> void:
	if _busy or run.stage != ZoneRun.Stage.BOSS_CHOICE or not run.take_boss_card(node.card.data):
		return
	_busy = true
	_hovered_card = null
	_update_raised_card()
	journal.add("Tu gardes : %s" % node.card.data.display_name)
	node.set_highlight(COLOR_SELECTED)
	node.leave_to(DECK_POS)
	_sfx(&"draw")
	for other: Card3D in _chest_cards:
		if other != node:
			other.sink_into_shadow(0.4)
	_chest_cards.clear()
	_refresh_hud()
	if not instant:
		await get_tree().create_timer(Tempo.of(1.6), false).timeout
	_busy = false
	if run.stage == ZoneRun.Stage.PROJECTION:
		_play_projection()
	else:
		_play_outro()


## Les cartes de la discussion sont au premier plan, et celle qui parle se soulève.
## Seule, une carte est au milieu ; à plusieurs, elles restent toutes à l'écran.
func _on_dialogue_line(speaker: String) -> void:
	if _play_cue(_dialogue.dialogue.lines[_dialogue.index].cue):
		return
	var cast: Array[CardData] = _dialogue_cast()
	var talking: CardData = _card_named(speaker)
	if talking == null and speaker != "" and _figure.visible and not instant:
		var time: float = DialoguePanel.reading_time(_dialogue.dialogue.lines[_dialogue.index].text)
		var face: OpponentFigure = _child_figure if _child_figure.visible and speaker == _child_card().display_name else _figure
		face.talk(time)  # celui d'en face
		Sounds.talk(face.look, time)
	if talking == null and (_talkers.is_empty() or cast.size() < 2):
		# Narration : personne n'est encore là, ou la carte seule se repose.
		for node: Card3D in _talkers:
			node.lower()
		return
	if _talkers.is_empty():
		for data: CardData in cast:
			_talkers.append(_make_talker(data))
	_talking_card = null
	for i: int in _talkers.size():
		var speaking: bool = _talkers[i].card.data == talking
		var x: float = (i - (_talkers.size() - 1) / 2.0) * _talk_spacing
		if _talkers.size() == 1 and _figure.visible:  # seule, elle ne cache pas celui d'en face
			x = _talk_spacing / 2.0
		var at: Vector3 = Vector3(x, 0, 0) + (TALK_POS if speaking else LISTEN_POS)
		_talkers[i].talk_at(_camera, at, speaking)
		_talkers[i].set_highlight(COLOR_SELECTED if speaking else Color.TRANSPARENT)
		if speaking:
			_talking_card = _talkers[i]
			if not instant:
				Sounds.talk(talking.id, DialoguePanel.reading_time(_dialogue.dialogue.lines[_dialogue.index].text))


## Les cartes qui parlent dans le dialogue en cours. Celle qui vient d'arriver est à droite.
func _dialogue_cast() -> Array[CardData]:
	var cast: Array[CardData] = []
	for line: DialogueLine in _dialogue.dialogue.lines:
		var data: CardData = _card_named(line.speaker)
		if data != null and not cast.has(data):
			cast.append(data)
	if _guest_node != null and cast.has(_guest_node.card.data):
		cast.erase(_guest_node.card.data)
		cast.append(_guest_node.card.data)
	return cast


func _make_talker(data: CardData) -> Card3D:
	if _guest_node != null and _guest_node.card.data == data:
		return _guest_node
	if _scene_cards.has(data):
		return _scene_cards[data]
	var node := Card3D.new()
	node.instant = instant
	add_child(node)
	node.position = ENEMY_SPAWN if run.stage == ZoneRun.Stage.FAREWELL and data == run.zone.traitor_card else DECK_POS
	node.show_card(CardInstance.new(data), P, false, data.attack)
	return node


## Carte du deck (ou récompense de la zone) qui porte le nom de celui qui parle.
func _card_named(speaker: String) -> CardData:
	var known: Array[CardData] = run.deck.duplicate()
	if run.zone.reward_card != null:
		known.append(run.zone.reward_card)
	if run.zone.ally_card != null:
		known.append(run.zone.ally_card)
	if run.zone.traitor_card != null:
		known.append(run.zone.traitor_card)
	if run.stage == ZoneRun.Stage.ENDING and run.child_spared:
		known.append(_child_card())
		if _old_man_is_card:
			known.append(run.zone.old_man_card)
	for data: CardData in known:
		if speaker != "" and data.display_name == speaker:
			return data
	return null


## La carte qui parlait retourne d'où elle vient.
func _dismiss_talkers() -> void:
	for node: Card3D in _talkers:
		node.lower()
		if _scene_cards.has(node.card.data):
			continue
		if run.stage == ZoneRun.Stage.SACRIFICE and node.card.data.id == run.zone.hero_card.id:
			node.leave_to(FIGURE_POS + Vector3(0, 1.5, 0.2))  # il saute dans la lumière
		elif node != _guest_node:
			node.leave_to(ENEMY_SPAWN if node.card.data == run.zone.traitor_card and run.zone.traitor_card != null else DECK_POS)
	_talkers.clear()
	_talking_card = null


func _on_dialogue_finished() -> void:
	_dismiss_talkers()
	if _after_dialogue.is_valid():
		var next: Callable = _after_dialogue
		_after_dialogue = Callable()
		next.call()
		return
	_on_outro_finished()


func _on_outro_finished() -> void:
	_outro_done = true
	if _guest_node != null:
		_guest_node.leave_to(DECK_POS)
		_guest_node = null
	_show_zone_done()


func _show_zone_done() -> void:
	var texts: Array[String] = []
	if run.zone.reward_card != null and run.zone.reward_notice != "":
		texts.append(run.zone.reward_notice)
	_announce(texts, _leave_zone)


## Écrit des annonces dans la boîte de dialogue, puis appelle `after`.
func _announce(texts: Array[String], after: Callable) -> void:
	if texts.is_empty():
		after.call()
		return
	_after_dialogue = after
	_dialogue.instant = instant
	_dialogue.play(DialoguePanel.notice(texts))
	_refresh_hud()


## La zone est finie : on marche jusqu'à la suivante (la dernière finit par le générique).
func _leave_zone() -> void:
	if run.zone.next_zone != null:
		_walk_to_next_zone()
	elif not instant:
		_pause.go_to_title()


## La porte de la zone s'ouvre, la caméra passe dedans, et on découvre la zone suivante.
## Le texte d'ambiance s'écrit en bas pendant ce temps. Un clic accélère.
func _walk_to_next_zone() -> void:
	if run.stage != ZoneRun.Stage.ZONE_DONE or run.zone.next_zone == null or _walking:
		return
	if instant:
		_enter_next_zone()
		return
	_walking = true
	_busy = true
	_look(false)
	_refresh_hud()
	_dialogue.instant = false
	_dialogue.caption(run.zone.next_zone.intro_text)
	_transition.color = Color.WHITE if run.zone.next_zone.is_empty_place else Color.BLACK
	_transition.modulate.a = 0.0
	_transition.visible = true
	var views: Array[Transform3D] = _room.exit_views()
	_walk = create_tween()
	_walk.tween_property(_camera, "transform", views[0], 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_walk.tween_callback(func() -> void:
		_sfx(&"door")
		_room.open_exit(1.9))
	_walk.tween_interval(2.1)
	_walk.tween_property(_camera, "transform", views[1], 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_walk.parallel().tween_property(_transition, "modulate:a", 1.0, 0.7).set_delay(0.8)
	_walk.tween_interval(0.4)
	_walk.tween_callback(func() -> void:
		_dialogue.hide_caption()
		_busy = false
		_enter_next_zone()
		_camera.transform = ARRIVAL_VIEW)
	_walk.tween_property(_transition, "modulate:a", 0.0, 0.9)
	_walk.tween_callback(func() -> void:
		_transition.visible = false
		_walking = false)


## Le joueur garde son deck et son argent.
func _enter_next_zone() -> void:
	var items: Array[ItemData] = run.items
	_new_run(run.zone.next_zone, run.deck, run.money, run.left_behind, run.lost_cards)
	run.items = items  # les objets de la table suivent le joueur
	_refresh_hud()
	_autosave()


## Les cartes du combat s'en vont, et les deux chemins se dessinent sur la table (après `delay`).
func _open_paths(delay: float = 0.0) -> void:
	for node: Card3D in _nodes.values():
		node.leave_to(ENEMY_SPAWN if node.side == E else DECK_POS)
	_nodes.clear()
	_hovered_card = null
	var props: Dictionary = {}
	for event_type: int in run.event_choices:
		props[event_type] = _event_prop(event_type)
	_set_room_light(false)
	_room.instant = instant
	_room.set_focus(1.0, 0.9)  # tout s'éteint sauf le chemin
	_paths.open(run.event_choices, props, run.zone.place_name())
	if not instant:
		_busy = true
		_refresh_hud()
		var opened: ZoneRun = run
		await get_tree().create_timer(Tempo.of(_paths.play_opening(delay + 0.3)), false).timeout
		if run != opened or not _paths.visible:
			return
		_busy = false
	_paths.active = true
	_refresh_hud()


func _close_paths() -> void:
	_paths.close()


## Le vrai objet de l'événement, à sa place sur la table.
func _event_model(event_type: int) -> Node3D:
	return {
		ZoneRun.EventType.SHOP: _counter, ZoneRun.EventType.CHEST: _chest,
		ZoneRun.EventType.ALTAR: _altar, ZoneRun.EventType.UPGRADE: _bench,
	}[event_type]


## Une copie miniature, sans texte ni bouton, de l'objet de l'événement.
func _event_prop(event_type: int) -> Node3D:
	var model: Node3D = _event_model(event_type)
	var sizes: Dictionary = {
		ZoneRun.EventType.SHOP: 0.4, ZoneRun.EventType.CHEST: 0.75,
		ZoneRun.EventType.ALTAR: 0.5, ZoneRun.EventType.UPGRADE: 0.6,
	}
	var prop: Node3D = model.duplicate(0)
	# On note d'abord ce qu'on enlève : supprimer décale les numéros des enfants.
	var extra: Array[Node] = []
	for button: Node3D in [_graft_button] + _stat_buttons:
		if button.get_parent() == model:
			extra.append(prop.get_child(button.get_index()))
	for part: Node in extra:
		part.free()
	for kind: String in ["Label3D", "Area3D"]:
		for part: Node in prop.find_children("*", kind, true, false):
			part.free()
	prop.scale = Vector3.ONE * float(sizes[event_type])
	prop.visible = true
	return prop


## L'objet choisi grandit jusqu'à sa place : l'événement est déjà sur la table.
func _on_path_chosen(event_type: int) -> void:
	if _busy:
		return
	if not instant:
		_busy = true
		_sfx(&"grow", 0.15)
		await get_tree().create_timer(Tempo.of(_paths.play_choice(event_type, _event_model(event_type).position)), false).timeout
		_busy = false
	_on_event_chosen(event_type)


func _on_event_chosen(event_type: int) -> void:
	if not run.choose_event(event_type):
		return
	_close_paths()
	_room.set_focus(0.0, 0.6)
	if run.stage == ZoneRun.Stage.SHOP:
		_open_shop_scene()
	elif run.stage == ZoneRun.Stage.CHEST:
		_open_chest_scene(true)
	elif run.stage == ZoneRun.Stage.ALTAR:
		_open_altar_scene()
	elif run.stage == ZoneRun.Stage.UPGRADE:
		_open_bench_scene()
	_refresh_hud()


## Texte des bonbons gagnés à la victoire (on n'en gagne qu'au-delà de l'écart de 7).
func _win_money_text() -> String:
	var gain: int = run.zone.win_bonus + combat.money_earned()
	if gain <= 0:
		return "Aucun %s : dépasse l'écart de 7 pour en gagner." % run.zone.currency_name.trim_suffix("s")
	return "+%d %s" % [gain, run.zone.currency_name]


# --- Amélioration (établi) -----------------------------------------------------

func _open_bench_scene() -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_bench.visible = true
	_hammer.rotation_degrees.z = HAMMER_UP
	_upgrade_choice.open(run)
	_lay_out_choices()
	_update_bench_card()


## Pose sur l'établi la carte choisie ; retirée, elle retourne sur la table.
func _update_bench_card() -> void:
	if _upgrade_choice.card_index == -1 and _bench_card != null:
		_bench_card.leave_to(Vector3(0, 0, CHOICE_ROWS_Z[0]))
		_bench_card = null
	var is_new: bool = _bench_card == null
	_bench_card = _place_deck_card(_bench_card, _upgrade_choice.card_index, BENCH_POS + Vector3(0, BENCH_TOP, 0))
	if is_new and _bench_card != null:
		_bench_card.clicked.connect(func(_node: Card3D) -> void:
			if not _busy:
				_upgrade_choice.click_card(_upgrade_choice.card_index))
	_refresh_stat_buttons()
	_refresh_choices()
	_refresh_hud()


## Le marteau frappe la carte trois fois, puis elle montre ses nouvelles stats.
func _on_upgrade_requested(stat: int) -> void:
	var panel: UpgradeChoice = _upgrade_choice
	var index: int = panel.card_index
	if _busy or not run.upgrade(index, stat):
		return
	var card: CardData = run.deck[index]
	var what: String = "+1 ATK" if stat == ZoneRun.UpgradeStat.ATTACK else "+1 PV"
	journal.add("%s : %s (%d/%d)" % [card.display_name, what, card.attack, card.health])
	panel.result_text = ("%s passe à %d ATK / %d PV." % [card.display_name, card.attack, card.health])
	_refresh_stat_buttons()
	if not instant:
		_busy = true
		for i: int in 3:
			var hit: Tween = create_tween()
			hit.tween_property(_hammer, "rotation_degrees:z", HAMMER_DOWN, Tempo.of(0.12)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			hit.tween_property(_hammer, "rotation_degrees:z", HAMMER_UP, Tempo.of(0.22)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await get_tree().create_timer(Tempo.of(0.12), false).timeout
			_sfx(&"hammer")
			if _bench_card != null:
				_bench_card.shake(Color(1.0, 0.9, 0.5))
			await hit.finished
		_busy = false
	if _bench_card != null:
		_bench_card.show_card(CardInstance.new(card), P, false, card.attack)
		_bench_card.set_highlight(COLOR_SELECTED)
		_sfx(&"heal")
		if not instant:
			var pulse: Tween = create_tween()
			pulse.tween_property(_bench_card, "scale", Vector3(1.35, 1.35, 1.35), Tempo.of(0.18)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pulse.tween_property(_bench_card, "scale", Vector3.ONE, Tempo.of(0.3))
	_lay_out_choices()
	_refresh_hud()
	_card_says(card, card.upgrade_lines)


func _on_bench_left() -> void:
	if _busy:
		return
	run.leave_event()
	_close_bench()
	_new_combat()


func _close_bench() -> void:
	_clear_choices()
	_upgrade_choice.is_open = false
	_bench.visible = false
	_refresh_stat_buttons()
	if _bench_card != null:
		_bench_card.queue_free()
	_bench_card = null


# --- Cartes du deck à choisir (autel, établi) ----------------------------------

## Pose les cartes du deck sur la table, une par carte différente, avec « ×N ».
func _lay_out_choices() -> void:
	# Une carte déjà posée glisse à sa nouvelle place au lieu de revenir du deck.
	var old_positions: Dictionary = {}
	for node: Card3D in _choice_nodes:
		old_positions[node.card.data] = node.position
	_clear_choices()
	var first_index: Dictionary = {}
	var counts: Dictionary = {}
	var order: Array[CardData] = []
	var creating: bool = _creation_choice.is_open
	var indices: Array = range(run.deck.size())
	if creating:
		# Création de carte : seulement les 3 cartes proposées pour le choix en cours.
		_laid_role = _creation_choice.current_role()
		indices = run.creation_offers[_laid_role] if _laid_role != -1 else []
	for i: int in indices:
		var data: CardData = run.deck[i]
		if not first_index.has(data):
			first_index[data] = i
			counts[data] = 0
			order.append(data)
		counts[data] += 1
	var columns: int = maxi(6, ceili(order.size() / float(CHOICE_ROWS_Z.size())))
	var spacing: float = minf(CHOICE_SPACING, CHOICE_MAX_WIDTH / maxf(columns - 1, 1))
	for i: int in order.size():
		var data: CardData = order[i]
		var row: int = i / columns
		var in_row: int = mini(columns, order.size() - row * columns)
		var column: int = i % columns
		var target := Vector3((column - (in_row - 1) / 2.0) * spacing, 0.0, CHOICE_ROWS_Z[mini(row, CHOICE_ROWS_Z.size() - 1)])
		if creating:
			target = Vector3((column - (in_row - 1) / 2.0) * 1.0, 0.0, FORGE_OFFER_Z)
		var node := Card3D.new()
		node.instant = instant
		node.position = old_positions.get(data, DECK_POS)
		add_child(node)
		node.show_card(CardInstance.new(data), P, false, data.attack)
		node.set_meta("deck_index", first_index[data])
		var count := Label3D.new()
		count.text = "×%d" % counts[data]
		count.visible = not creating and counts[data] > 1
		count.font_size = 40
		count.pixel_size = 0.004
		count.outline_size = 8
		count.modulate = Color(1.0, 0.92, 0.7)
		count.rotation_degrees = Vector3(-90, 0, 0)
		count.position = Vector3(Card3D.WIDTH / 2.0 - 0.09, Card3D.THICKNESS + 0.03, -0.2)
		node.add_child(count)
		node.clicked.connect(_on_choice_clicked)
		node.hovered.connect(_on_card_hovered)
		node.move_to(target, 0.0, 0.2 if old_positions.has(data) else 0.25 + 0.03 * i)
		_choice_nodes.append(node)
	_refresh_choices()


## Cadre doré (choisie), orange (sacrifiée) ; carte assombrie si on ne peut pas la choisir.
func _refresh_choices() -> void:
	for node: Card3D in _choice_nodes:
		var index: int = node.get_meta("deck_index")
		var color := Color.TRANSPARENT
		var can_pick: bool = true
		if _altar_choice.is_open:
			if index == _altar_choice.sacrifice_index:
				color = COLOR_SACRIFICE
			elif index == _altar_choice.receiver_index:
				color = COLOR_SELECTED
			can_pick = _altar_choice.can_pick(index)
		elif _upgrade_choice.is_open:
			if index == _upgrade_choice.card_index:
				color = COLOR_SELECTED
			can_pick = _upgrade_choice.can_pick(index)
		elif _creation_choice.is_open:
			# La partie qu'on est en train de choisir est surélevée.
			color = ROLE_COLORS[_laid_role]
			node.lift_part(_laid_role, color)
		elif _shop.is_open:
			if _shop.to_remove != null and run.deck[index] == _shop.to_remove:
				color = COLOR_SACRIFICE
			can_pick = _shop.can_pick(index)
		node.set_highlight(color)
		node.set_dimmed(not can_pick and color == Color.TRANSPARENT)


func _on_choice_clicked(node: Card3D) -> void:
	if _busy:
		return
	_sfx(&"move")
	var index: int = node.get_meta("deck_index")
	if _altar_choice.is_open:
		_altar_choice.click_card(index)
	elif _upgrade_choice.is_open:
		_upgrade_choice.click_card(index)
	elif _creation_choice.is_open:
		_on_offer_clicked(node)
	elif _shop.is_open and _shop.can_pick(index):
		_shop.select_to_remove(run.deck[index])


func _clear_choices() -> void:
	for node: Card3D in _choice_nodes:
		node.queue_free()
	_choice_nodes.clear()
	_hovered_card = null
	_update_raised_card()


# --- Boutique -----------------------------------------------------------------

func _open_shop_scene() -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_counter.visible = true
	_bin.visible = true
	_shop.open(run)
	_lay_out_choices()
	var cards: Array[CardData] = run.shop_offer.duplicate()
	for i: int in cards.size():
		_add_shop_card(cards[i], Vector3(COUNTER_SLOTS_X[mini(i, COUNTER_SLOTS_X.size() - 1)], 0, 0), cards[i].price, i, false)
	if run.zone.golden_trash_card != null:
		_add_shop_card(run.zone.golden_trash_card, Vector3(GOLDEN_SLOT_X, 0, 0), run.zone.shop_service_price, cards.size(), true)
	if run.item_offer != null:
		_offered_item = _make_item(run.item_offer, COUNTER_POS + Vector3(ITEM_SLOT_X, COUNTER_TOP, -0.2))
		_offered_item.clicked.connect(_on_shop_item_clicked)
		_item_tag = _make_price_tag(Vector3(ITEM_SLOT_X, 0, 0), run.item_offer.price, 1, false)
	_refresh_shop()


## Pose une carte sur le comptoir, avec son étiquette de prix accrochée devant.
func _add_shop_card(data: CardData, at: Vector3, price: int, order: int, golden: bool) -> void:
	var node := Card3D.new()
	node.instant = instant
	add_child(node)
	node.position = DECK_POS
	node.show_card(CardInstance.new(data), P, false, data.attack)
	node.set_meta("golden", golden)
	node.clicked.connect(_on_shop_card_clicked)
	node.hovered.connect(_on_card_hovered)
	node.move_to(COUNTER_POS + at + Vector3(0, COUNTER_TOP, -0.2), 0.0, 0.3 + 0.05 * order)
	_shop_cards.append(node)
	_price_tags[node] = _make_price_tag(at, price, order, golden)


## Étiquette de prix posée à plat devant la carte, un peu de travers (c'est un gamin).
func _make_price_tag(at: Vector3, price: int, order: int, golden: bool) -> Node3D:
	var tag := Node3D.new()
	tag.position = COUNTER_POS + at + Vector3(0, COUNTER_TOP + 0.005, 0.42)
	tag.rotation_degrees.y = -6.0 if order % 2 == 0 else 5.0
	add_child(tag)
	var paper := _box(Vector3(0.58, 0.01, 0.28), Color(1.0, 0.97, 0.86) if not golden else Color(1.0, 0.85, 0.4))
	tag.add_child(paper)
	_add_price(tag, price, 0.18)
	return tag


func _on_shop_item_clicked(model: ItemModel) -> void:
	if _busy or not _shop.is_open:
		return
	if not _shop.buy_item():
		model.refuse()
		_sfx(&"refuse")
		return
	journal.add("Boutique : %s acheté." % model.item.display_name)
	_sfx(&"buy")
	_remove_offered_item(ITEMS_POS)
	_refresh_shop()


func _remove_offered_item(to: Vector3) -> void:
	if _offered_item != null:
		_offered_item.fly_to(to)
	_offered_item = null
	if _item_tag != null:
		_item_tag.queue_free()
		_item_tag = null


## Un prix : autant de logos de la monnaie que nécessaire, sur une ou deux rangées.
func _add_price(parent: Node3D, price: int, size: float) -> void:
	var rows: int = 1 if price <= 3 else 2
	var columns: int = ceili(price / float(rows))
	for i: int in price:
		var row: int = i / columns
		var in_row: int = mini(columns, price - row * columns)
		var icon: Sprite3D = Card3D.make_icon(run.zone.currency_icon, size)
		icon.position = Vector3((i % columns - (in_row - 1) / 2.0) * size, 0.008, (row - (rows - 1) / 2.0) * size * 0.68)
		parent.add_child(icon)


func _on_shop_card_clicked(node: Card3D) -> void:
	if _busy or not _shop.is_open:
		return
	var bought: bool
	if node.get_meta("golden"):
		bought = _shop.buy_golden()
	else:
		bought = _shop.buy(node.card.data)
	if not bought:
		node.shake(Color(1.0, 0.4, 0.3))
		_sfx(&"refuse")
		return
	journal.add("Boutique : %s achetée." % node.card.data.display_name)
	_sfx(&"buy")
	_remove_shop_card(node, DECK_POS)
	_lay_out_choices()
	_refresh_shop()


func _remove_shop_card(node: Card3D, to: Vector3) -> void:
	_shop_cards.erase(node)
	(_price_tags[node] as Node3D).queue_free()
	_price_tags.erase(node)
	_on_card_hovered(node, false)
	if instant:
		node.queue_free()
	else:
		node.leave_to(to)


func _on_bin_clicked() -> void:
	if _busy or not _shop.is_open:
		return
	var thrown: CardData = _shop.to_remove
	if not _shop.click_bin():
		return
	journal.add("Boutique : %s jetée à la poubelle." % thrown.display_name)
	_sfx(&"trash", 0.15)
	if not instant:
		_bin_model.swallow()
	# La carte choisie s'envole dans la poubelle, les autres se resserrent.
	for node: Card3D in _choice_nodes:
		if node.card.data == thrown:
			_fly_card(thrown, node.position, BIN_POS + Vector3(0, 0.4, 0))
	_lay_out_choices()
	_refresh_shop()


## Met à jour la poubelle et assombrit les cartes trop chères.
func _refresh_shop() -> void:
	if not _shop.is_open:
		return
	_refresh_choices()
	_bin_label.text = _shop.bin_text()
	for icon: Node in _bin_price.get_children():
		_bin_price.remove_child(icon)
		icon.queue_free()
	if not run.removed_this_visit:
		_add_price(_bin_price, run.zone.shop_service_price, 0.24)
	for node: Card3D in _shop_cards:
		var can: bool
		if node.get_meta("golden"):
			can = run.can_buy_golden_trash()
		else:
			can = run.can_buy_card(node.card.data)
		node.set_dimmed(not can)
	_refresh_hud()


func _close_shop() -> void:
	_shop.is_open = false
	_counter.visible = false
	_bin.visible = false
	for node: Card3D in _shop_cards:
		node.queue_free()
		(_price_tags[node] as Node3D).queue_free()
	_shop_cards.clear()
	_price_tags.clear()
	_clear_offered_item()
	_clear_choices()


func _clear_offered_item() -> void:
	if _offered_item != null:
		_offered_item.queue_free()
		_offered_item = null
	if _item_tag != null:
		_item_tag.queue_free()
		_item_tag = null


# --- Objets du joueur -----------------------------------------------------------

func _make_item(item: ItemData, at: Vector3) -> ItemModel:
	var model := ItemModel.new(item)
	model.instant = instant
	model.position = at
	add_child(model)
	return model


## Aligne les objets sur la table avec ceux de la partie.
func _refresh_items() -> void:
	var shown: Array = _item_models.map(func(model: ItemModel) -> ItemData: return model.item)
	if shown != run.items:
		for model: ItemModel in _item_models:
			model.queue_free()
		_item_models.clear()
		_aimed_item = null
		for i: int in run.items.size():
			var model: ItemModel = _make_item(run.items[i], ITEMS_POS + Vector3(i * ITEMS_SPACING, 0, 0))
			model.clicked.connect(_on_item_clicked)
			_item_models.append(model)
	for model: ItemModel in _item_models:
		model.set_halo(model == _aimed_item)


## Un clic utilise l'objet ; les ciseaux demandent d'abord une carte ennemie.
func _on_item_clicked(model: ItemModel) -> void:
	if _busy or model.is_queued_for_deletion():
		return
	if run.stage != ZoneRun.Stage.COMBAT or not input.can_draw() and not input.can_end_turn():
		model.refuse()
		return
	input.cancel()
	if model == _aimed_item:
		_aim_item(null)
	elif Item.create(model.item).needs_target():
		var targets: bool = range(Board.LANE_COUNT).any(func(lane: int) -> bool: return combat.can_use_item(model.item, E, lane))
		if not targets:
			model.refuse()
			_sfx(&"refuse")
			input.message = "Aucune carte ennemie à viser."
			_refresh_hud()
			return
		_aim_item(model)
	else:
		_use_item(model, -1, -1)


func _aim_item(model: ItemModel) -> void:
	_aimed_item = model
	_hovered_card = null
	_sync()


func _use_item(model: ItemModel, side: int, lane: int) -> void:
	if not combat.can_use_item(model.item, side, lane):
		return
	var target: Vector3 = _slot_pos(side, lane) if side != -1 else Vector3(0, 0, HAND_Z)
	var sound: StringName = &"bag"
	if model.item.id == &"scissors":
		sound = &"scissors"
	elif model.item.id == &"big_candy":
		sound = &"candy"
		target = SCALE_POS + Vector3(0, 0.5, 0.7)
	journal.add("Tu utilises : %s." % model.item.display_name)
	_aimed_item = null
	_item_models.erase(model)
	_queue.append(func() -> float:
		model.fly_to(target, _sfx.bind(sound))
		return 0.45)
	run.spend_item(model.item)
	combat.use_item(model.item, side, lane)
	if combat.phase != Combat.Phase.ENDED:
		_balance_checkpoint()
	_run_queue()


# --- Création de carte (après une défaite, zones 2 à 6) -------------------------

## Défaite avec pénalités : les cartes gagnées dans la zone noircissent et s'enfoncent,
## les bonbons tombent de la balance, l'argent baisse, les lumières s'éteignent.
## Puis l'hermine explique (la première fois) et la création de carte s'ouvre.
func _play_defeat(lit_before: int, money_before: int) -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_refresh_hud()
	if not instant:
		_busy = true
		var duration: float = _animate_defeat(lit_before, money_before)
		await get_tree().create_timer(Tempo.of(duration), false).timeout
		_busy = false
		_refresh_hud()
	else:
		_candies.clear()
	if not _defeat_explained:
		_defeat_explained = true
		_after_dialogue = _open_forge_scene
		_dialogue.instant = instant
		_dialogue.play(FIRST_DEFEAT_DIALOGUE)
		return
	_open_forge_scene()


## Lance les animations de la défaite ; rend leur durée (sans Tempo).
func _animate_defeat(lit_before: int, money_before: int) -> float:
	var lost: Array[CardData] = run.last_defeat_cards_lost
	var speakers: Array[Card3D] = []
	# Les cartes perdues sortent du deck, se rangent au milieu, puis sombrent.
	for i: int in lost.size():
		var node := Card3D.new()
		add_child(node)
		node.position = DECK_POS
		node.show_card(CardInstance.new(lost[i]), P, false, lost[i].attack)
		node.move_to(Vector3((i - (lost.size() - 1) / 2.0) * 0.8, 0.02, 0.2), 0.0, 0.4)
		if lost[i].farewell_lines.is_empty():
			node.sink_into_shadow(0.6 + 0.15 * i)
		else:
			speakers.append(node)
	# Les bonbons de la balance tombent et roulent hors de la table.
	var candy_time: float = _empty_scale()
	# L'argent descend petit à petit.
	var count_down: Tween = create_tween()
	count_down.tween_method(func(shown: int) -> void:
		_money_label.text = str(shown),
		money_before, run.money, Tempo.of(1.0)).set_delay(Tempo.of(0.3))
	var cards_time: float = 0.6 + 0.15 * lost.size() + 1.8
	# Celles qui ont du caractère disent adieu avant de partir, chacune son tour. L'hermine,
	# elle, ne part jamais : elle commente (sauf la première fois, où elle explique tout).
	var farewell: float = 0.9
	for node: Card3D in speakers:
		farewell += _say_farewell(node, farewell)
		node.sink_into_shadow(farewell - 0.2)
	if not lost.is_empty() and _defeat_explained:
		var ermine := Card3D.new()
		add_child(ermine)
		ermine.position = DECK_POS
		ermine.show_card(CardInstance.new(ZONE_1.reward_card), P, false, ZONE_1.reward_card.attack)
		ermine.visible = false
		farewell = maxf(farewell, 1.6)
		get_tree().create_timer(Tempo.of(farewell - 0.4), false).timeout.connect(func() -> void:
			ermine.visible = true
			ermine.move_to(Vector3(0, 0.02, 1.35), 0.0, 0.35))
		farewell += _say_farewell(ermine, farewell)
		get_tree().create_timer(Tempo.of(farewell), false).timeout.connect(func() -> void: ermine.leave_to(DECK_POS))
		farewell += 0.3
	if farewell > 0.9:
		cards_time = maxf(cards_time, farewell + (1.6 if not speakers.is_empty() and not _defeat_explained else 0.0))
	var table_time: float = maxf(candy_time, maxf(cards_time if not lost.is_empty() else 0.0, 1.4)) + 0.2
	# Les lumières de progression s'éteignent une à une, de la dernière à la première.
	for i: int in lit_before:
		_set_light(i, true)
	for i: int in lit_before:
		var bulb: int = lit_before - 1 - i
		_sfx(&"light_off", table_time + 0.7 + 0.35 * i)
		get_tree().create_timer(Tempo.of(table_time + 0.7 + 0.35 * i), false).timeout.connect(_set_light.bind(bulb, false))
	if lit_before == 0:
		return table_time
	return table_time + 0.7 + 0.35 * lit_before + 0.3


## Dans `delay` secondes, la carte se soulève et dit adieu. Rend la durée de sa phrase.
func _say_farewell(node: Card3D, delay: float) -> float:
	var line: String = node.card.data.farewell_lines.pick_random()
	var hold: float = clampf(line.length() * 0.045, 1.6, 3.0)
	get_tree().create_timer(Tempo.of(delay), false).timeout.connect(func() -> void:
		node.hop()
		_card_says(node.card.data, [line] as Array[String], hold))
	return hold + 0.25


func _set_light(index: int, lit: bool) -> void:
	_lamps.set_lit(index, lit)


func _open_forge_scene() -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_forge.visible = true
	_room.set_mood(Room.Mood.NORMAL, 0.8)  # la lumière revient : on voit bien les couleurs
	_creation_choice.open(run)
	_sheet.clear()
	_lay_out_choices()
	_update_forge()


## La carte vierge se remplit avec ce qui est déjà choisi ; ce qui manque est un « ? ».
func _update_forge() -> void:
	if not _creation_choice.is_open:
		return
	var picks: Array[int] = _creation_choice.picks
	var role: int = _creation_choice.current_role()
	var preview: CardData = run.preview_created_card(picks[0], picks[1], picks[2], _creation_choice.card_name)
	if _forge_result == null:
		_forge_result = Card3D.new()
		_forge_result.instant = instant
		add_child(_forge_result)
		_forge_result.scale = Vector3.ONE * FORGE_CARD_SCALE
		_forge_result.position = FORGE_POS + Vector3(0, FORGE_TOP + 0.8, 0)
		_forge_result.move_to(FORGE_POS + Vector3(0, FORGE_TOP, 0))
	_sheet.visible = role == -1
	if role == -1:
		preview.art = _sheet.texture  # le dessin apparaît en direct sur la carte
	_forge_result.show_card(CardInstance.new(preview), P, false, preview.attack)
	_forge_result.show_blanks(picks[0] == -1, picks[1] == -1, _creation_choice.card_name + "_" if role == -1 else "?")
	var color: Color = COLOR_SELECTED if role == -1 else ROLE_COLORS[role]
	_forge_result.set_highlight(color)
	_forge_ring.albedo_color = color
	_forge_ring.emission = color
	_create_button.visible = role == -1
	_create_button.set_enabled(_creation_choice.can_create())
	if _laid_role != role:
		_lay_out_choices()  # choix suivant : trois nouvelles cartes
	else:
		_refresh_choices()
	_refresh_hud()


## La carte cliquée fond dans la carte vierge.
func _on_offer_clicked(node: Card3D) -> void:
	var data: CardData = node.card.data
	var from: Vector3 = node.position
	if _creation_choice.click_card(node.get_meta("deck_index")):
		_fly_card(data, from, FORGE_POS + Vector3(0, FORGE_TOP + 0.1, 0))


## Une copie de la carte vole de `from` à `to` puis disparaît.
func _fly_card(data: CardData, from: Vector3, to: Vector3) -> void:
	if instant:
		return
	var ghost := Card3D.new()
	add_child(ghost)
	ghost.position = from
	ghost.show_card(CardInstance.new(data), P, false, data.attack)
	ghost.leave_to(to)


func _on_create_requested() -> void:
	if _busy or not _creation_choice.can_create():
		return
	var picks: Array[int] = _creation_choice.picks
	var card: CardData = run.create_card(picks[0], picks[1], picks[2], _creation_choice.card_name, _sheet.result())
	if card == null:
		return
	journal.add("« %s » rejoint ton deck (ATK %d, PV %d)." % [card.display_name, card.attack, card.health])
	_create_button.visible = false
	_sheet.visible = false
	_forge_result.show_card(CardInstance.new(card), P, false, card.attack)
	if not instant:
		_busy = true
		_sfx(&"create")
		Effects.sparkle(self, FORGE_POS, Color(1.0, 0.8, 0.35))
		_refresh_hud()
		var pulse: Tween = create_tween()
		pulse.tween_property(_forge_result, "scale", Vector3(1.8, 1.8, 1.8), Tempo.of(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pulse.tween_property(_forge_result, "scale", Vector3.ONE, Tempo.of(0.3))
		await pulse.finished
		await _forge_result.leave_to(DECK_POS).finished
		_forge_result = null
		_busy = false
	_close_forge()
	if run.stage == ZoneRun.Stage.SHORTCUT_OFFER:
		_offer_shortcut()
	else:
		_new_combat()


## L'hermine propose le raccourci, puis le joueur choisit.
func _offer_shortcut() -> void:
	_after_dialogue = func() -> void:
		_shortcut_panel.visible = true
		_refresh_hud()
	_dialogue.instant = instant
	_dialogue.play(SHORTCUT_DIALOGUE)
	_refresh_hud()


func _on_shortcut_chosen(accepted: bool) -> void:
	_shortcut_panel.visible = false
	if accepted and run.accept_shortcut():
		journal.add("Raccourci : un coffre, un autel, puis le mini-boss.")
		_open_chest_scene()
	elif run.refuse_shortcut():
		journal.add("Tu refuses le raccourci : on recommence la pièce.")
		_new_combat()
	_refresh_hud()


## Après un événement : pendant le raccourci, le coffre mène à l'autel ; sinon, combat suivant.
func _after_event() -> void:
	if run.stage == ZoneRun.Stage.ALTAR:
		_open_altar_scene()
	elif run.stage == ZoneRun.Stage.ALLY:
		_play_ally()
	else:
		_new_combat()


func _close_forge() -> void:
	_clear_choices()
	_creation_choice.is_open = false
	_sheet.visible = false
	_forge.visible = false
	if _forge_result != null:
		_forge_result.queue_free()
	_forge_result = null


# --- Autel de sacrifice --------------------------------------------------------

func _open_altar_scene() -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_altar.visible = true
	_altar_choice.open(run)
	_lay_out_choices()
	_update_altar_cards()


## Pose sur l'autel les cartes choisies.
func _update_altar_cards() -> void:
	_altar_left = _place_on_altar(_altar_left, _altar_choice.sacrifice_index, -ALTAR_SLOT_X)
	_altar_right = _place_on_altar(_altar_right, _altar_choice.receiver_index, ALTAR_SLOT_X)
	_graft_button.set_enabled(_altar_choice.can_graft())
	_refresh_sigil_buttons()
	_refresh_choices()
	_refresh_hud()


## Une carte retirée de l'autel retourne vers les cartes posées sur la table.
func _place_on_altar(node: Card3D, deck_index: int, x: float) -> Card3D:
	if deck_index == -1 and node != null:
		node.leave_to(Vector3(node.position.x, 0.0, CHOICE_ROWS_Z[0]))
		return null
	var is_new: bool = node == null
	node = _place_deck_card(node, deck_index, ALTAR_POS + Vector3(x, ALTAR_TOP, 0))
	if is_new and node != null:
		node.clicked.connect(_on_altar_card_clicked)
	return node


## Clic sur une carte posée sur l'autel : on la retire.
func _on_altar_card_clicked(node: Card3D) -> void:
	if node == _altar_left:
		_altar_choice.click_card(_altar_choice.sacrifice_index)
	elif node == _altar_right:
		_altar_choice.click_card(_altar_choice.receiver_index)


## Carte sacrifiée à plusieurs sigils : une plaque par sigil, à droite de l'autel.
func _refresh_sigil_buttons() -> void:
	for button: TableButton in _sigil_buttons:
		button.visible = false
		button.queue_free()
	_sigil_buttons.clear()
	var options: Array[SigilData] = _altar_choice.sigil_options()
	for i: int in options.size():
		var chosen: bool = options[i] == _altar_choice.sigil
		var button := TableButton.new(options[i].display_name, Vector2(1.15, 0.28), Color(0.8, 0.58, 0.15) if chosen else Color(0.36, 0.3, 0.42))
		button.instant = instant
		button.position = ALTAR_POS + Vector3(1.84, 0.0, (i - (options.size() - 1) / 2.0) * 0.42)
		button.pressed.connect(_altar_choice.select_sigil.bind(options[i]))
		add_child(button)
		_sigil_buttons.append(button)


## Pose la carte n° `deck_index` du deck à `target` (la crée si besoin, l'enlève si -1).
func _place_deck_card(node: Card3D, deck_index: int, target: Vector3) -> Card3D:
	if deck_index == -1:
		if node != null:
			node.queue_free()
		return null
	var data: CardData = run.deck[deck_index]
	if node == null:
		node = Card3D.new()
		node.instant = instant
		add_child(node)
		node.hovered.connect(_on_card_hovered)
		node.position = DECK_POS
	node.show_card(CardInstance.new(data), P, false, data.attack)
	node.move_to(target)
	return node


## Greffe : la carte de gauche brûle, le sigil passe sur celle de droite.
func _on_graft_requested() -> void:
	var panel: AltarChoice = _altar_choice
	if not panel.can_graft():
		return
	var receiver_data: CardData = run.deck[panel.receiver_index]
	var sacrifice_name: String = run.deck[panel.sacrifice_index].display_name
	var sigil: SigilData = panel.sigil
	# Après la greffe, l'index de la carte qui reçoit peut changer : on la retrouve.
	var receiver_index: int = panel.receiver_index
	if panel.sacrifice_index < receiver_index:
		receiver_index -= 1
	if not run.graft(panel.sacrifice_index, panel.receiver_index, sigil):
		return
	journal.add("%s est sacrifié(e) : « %s » passe sur %s." % [sacrifice_name, sigil.display_name, receiver_data.display_name])
	var grafted: CardData = run.deck[receiver_index]
	_sfx(&"altar")
	if _altar_left != null:
		_altar_left.shake(Color(1.0, 0.45, 0.1))
		_altar_left.die()
		_altar_left = null
	if _altar_right != null:
		_altar_right.show_card(CardInstance.new(grafted), P, false, grafted.attack)
		_altar_right.set_highlight(COLOR_SELECTED)
		_altar_right.shake(Color(1.0, 0.9, 0.5))
	panel.sacrifice_index = -1
	panel.receiver_index = receiver_index
	panel.result_text = "%s porte maintenant « %s »." % [grafted.display_name, sigil.display_name]
	_graft_button.set_enabled(false)
	_refresh_sigil_buttons()
	_lay_out_choices()
	_refresh_hud()


func _on_leave_pressed() -> void:
	if _busy:
		return
	if _altar_choice.is_open:
		_on_altar_left()
	elif _shop.is_open:
		_on_shop_left()
	elif _upgrade_choice.is_open:
		_on_bench_left()


func _on_altar_left() -> void:
	run.leave_event()
	_close_altar()
	_after_event()


func _close_altar() -> void:
	_clear_choices()
	_altar_choice.is_open = false
	_refresh_sigil_buttons()
	_altar.visible = false
	for node: Card3D in [_altar_left, _altar_right]:
		if node != null:
			node.queue_free()
	_altar_left = null
	_altar_right = null


# --- Coffre --------------------------------------------------------------------

## Le coffre apparaît, s'ouvre, et ses cartes sortent vers le joueur.
## `already_there` : le coffre est déjà sur la table (il vient du chemin choisi).
func _open_chest_scene(already_there: bool = false) -> void:
	for node: Card3D in _nodes.values():
		node.visible = false
	_chest.visible = true
	_chest_lid.rotation.x = 0.0
	var cards: int = run.chest_offer.size()
	var count: int = cards + (1 if run.item_offer != null else 0)
	if run.item_offer != null:
		_offered_item = _make_item(run.item_offer, CHEST_POS + Vector3(0, 0.3, 0))
		_offered_item.clicked.connect(_on_chest_item_clicked)
	for i: int in cards:
		var data: CardData = run.chest_offer[i]
		var node := Card3D.new()
		node.instant = instant
		node.position = CHEST_POS + Vector3(0, 0.3, 0)
		add_child(node)
		node.show_card(CardInstance.new(data), P, false, data.attack)
		node.clicked.connect(_on_chest_card_clicked)
		node.hovered.connect(_on_card_hovered)
		_chest_cards.append(node)
	# Tout ce qui sort du coffre : les cartes, puis l'objet s'il y en a un.
	var contents: Array[Node3D] = []
	contents.assign(_chest_cards)
	if _offered_item != null:
		contents.append(_offered_item)
	if instant:
		_chest_lid.rotation.x = deg_to_rad(-105.0)
		for i: int in count:
			contents[i].position = _chest_card_pos(i, count)
		return
	if not already_there:
		_chest.scale = Vector3(0.05, 0.05, 0.05)
	for node: Node3D in contents:
		node.scale = Vector3(0.3, 0.3, 0.3)
		node.visible = false
	_sfx(&"chest_open", 0.35)
	var tween: Tween = create_tween()
	_chest_tween = tween
	tween.tween_property(_chest, "scale", Vector3.ONE, Tempo.of(0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_chest_lid, "rotation:x", deg_to_rad(-105.0), Tempo.of(0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i: int in count:
		var node: Node3D = contents[i]
		tween.tween_callback(func() -> void:
			node.visible = true
			_sfx(&"draw"))
		tween.tween_property(node, "position", _chest_card_pos(i, count), Tempo.of(0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "scale", Vector3.ONE, Tempo.of(0.35))


func _chest_card_pos(index: int, count: int) -> Vector3:
	return Vector3((index - (count - 1) / 2.0) * CHEST_CARD_SPACING, 0.5, CHEST_CARD_Z)


## Le joueur garde une carte : elle part dans son deck, les autres retournent au coffre.
func _on_chest_card_clicked(node: Card3D) -> void:
	if _busy or run.stage != ZoneRun.Stage.CHEST or not run.take_chest_card(node.card.data):
		return
	node.set_highlight(COLOR_SELECTED)
	node.leave_to(DECK_POS)
	_chest_cards.erase(node)
	_leave_chest(node.card.data.display_name)


## Il garde l'objet à la place d'une carte.
func _on_chest_item_clicked(model: ItemModel) -> void:
	if _busy or run.stage != ZoneRun.Stage.CHEST or not run.take_chest_item():
		return
	_offered_item = null
	model.fly_to(ITEMS_POS)
	_leave_chest(model.item.display_name)


## Le reste retourne dans le coffre, qui se referme.
func _leave_chest(kept: String) -> void:
	_busy = true
	if _chest_tween != null:
		_chest_tween.kill()
	_chest.scale = Vector3.ONE
	_hovered_card = null
	_update_raised_card()
	_refresh_hud()
	journal.add("Tu gardes : %s" % kept)
	_sfx(&"draw")
	for other: Card3D in _chest_cards:
		other.leave_to(CHEST_POS + Vector3(0, 0.3, 0))
	_chest_cards.clear()
	if _offered_item != null:
		_offered_item.fly_to(CHEST_POS + Vector3(0, 0.2, 0))
		_offered_item = null
	if not instant:
		await get_tree().create_timer(Tempo.of(0.6), false).timeout
		_sfx(&"chest_close", 0.25)
		var tween: Tween = create_tween()
		tween.tween_property(_chest_lid, "rotation:x", 0.0, Tempo.of(0.3))
		tween.tween_property(_chest, "scale", Vector3(0.05, 0.05, 0.05), Tempo.of(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await tween.finished
	_close_chest()
	_busy = false
	run.leave_event()
	_after_event()


func _close_chest() -> void:
	if _chest_tween != null:
		_chest_tween.kill()
	for node: Card3D in _chest_cards:
		node.queue_free()
	_chest_cards.clear()
	_clear_offered_item()
	_chest.visible = false
	_chest.scale = Vector3.ONE


func _on_shop_left() -> void:
	if _busy:
		return
	_close_shop()
	run.leave_event()
	_new_combat()


func _connect_engine_signals() -> void:
	var board: Board = combat.board
	board.card_placed.connect(_on_card_placed)
	board.card_removed.connect(_on_card_removed)
	board.card_moved.connect(_on_card_moved)
	board.card_attacked.connect(_on_card_attacked)
	board.direct_damage.connect(_on_direct_damage)
	board.card_died.connect(_on_card_died)
	board.card_captured.connect(_on_card_captured)
	board.card_healed.connect(_on_card_healed)
	board.attack_raised.connect(_on_attack_raised)
	board.struck_back.connect(_on_struck_back)
	board.card_grown.connect(_on_card_grown)
	board.card_frozen.connect(_on_card_frozen)
	board.card_stuck.connect(_on_card_stuck)
	board.card_hatched.connect(_on_card_hatched)
	combat.echo_announced.connect(_on_echo_announced)
	board.attack_echoed.connect(_on_attack_echoed)
	combat.disc_announced.connect(_on_disc_announced)
	combat.rule_started.connect(_on_rule_started)
	combat.rule_announced.connect(_on_rule_announced)
	combat.mercy_changed.connect(_on_mercy_changed)
	board.lanes_turned.connect(_on_lanes_turned)
	combat.frost_announced.connect(_on_frost_announced)
	combat.frost_settled.connect(_on_frost_settled)
	board.hidden_changed.connect(_on_hidden_changed)
	board.heal_sent.connect(_on_heal_sent)
	board.card_called.connect(_on_card_called)
	board.balance.changed.connect(_on_balance_changed)
	combat.combat_ended.connect(_on_combat_ended)
	combat.step_started.connect(_on_step_started)
	combat.obstacle_announced.connect(_on_obstacle_announced)
	combat.obstacle_falling.connect(_on_obstacle_falling)
	board.card_summoned.connect(_on_card_summoned)
	# Après chaque changement sur le plateau, les bonus des voisines se voient tout de suite.
	for changed: Signal in [board.card_placed, board.card_removed, board.card_died, board.card_summoned]:
		changed.connect(_queue_attack_refresh.unbind(3))
	board.card_moved.connect(_queue_attack_refresh.unbind(4))
	board.card_captured.connect(_queue_attack_refresh.unbind(4))
	combat.turn_started.connect(_on_turn_started)


## Fin du tour adverse : la balance bouge, puis la flèche revient vers le joueur.
func _on_turn_started(turn: int) -> void:
	_balance_checkpoint()
	_queue.append(func() -> float: return _arrow.point_to(P))
	if combat.disc_period() > 0 and turn > 1:
		var left: int = combat.turns_before_disc()
		_queue.append(func() -> float:
			_disc.show_turns(left)
			return 0.0)


## Note l'attaque de toutes les cartes du plateau maintenant, et corrige à ce moment de
## l'animation celles qui ont changé (Chef de bande qui arrive, qui meurt…).
func _queue_attack_refresh() -> void:
	var attacks: Dictionary = {}
	for side: int in [P, E]:
		for lane: int in Board.LANE_COUNT:
			var card: CardInstance = combat.board.get_card(side, lane)
			if card != null:
				attacks[card] = combat.board.attack_of(side, lane)
	_queue.append(func() -> float:
		var changed: bool = false
		for card: CardInstance in attacks:
			var node: Card3D = _nodes.get(card)
			if node != null and node.card == card and node.refresh_attack(attacks[card]):
				changed = true
		if changed:
			_sfx(&"attack_up")
		return 0.25 if changed else 0.0)


func _on_card_summoned(side: int, lane: int, _card: CardInstance) -> void:
	_queue.append(func() -> float:
		if not instant:
			Effects.sparkle(self, _slot_pos(side, lane), Color(0.65, 0.85, 1.0))
		_sfx(&"summon")
		return 0.3)


# --- Actions du joueur ---------------------------------------------------------

## Joue un son (rien en mode instantané). `delay` : en temps du jeu, comme les animations.
func _sfx(sound: StringName, delay: float = 0.0) -> void:
	if not instant:
		Sounds.play(sound, Tempo.of(delay))


func _on_draw_pressed() -> void:
	if _busy:
		return
	var names: Array[String] = []
	for card: CardInstance in input.draw():
		_sfx(&"draw", 0.1 * names.size())
		names.append(card.data.display_name)
	if not names.is_empty():
		journal.add("Tu pioches : %s" % " + ".join(names))
	_run_queue()


func _on_end_turn_pressed() -> void:
	if _busy:
		return
	input.end_turn()
	_run_queue()


func _can_draw() -> bool:
	return not _busy and run.stage == ZoneRun.Stage.COMBAT and input.can_draw()


## La cloche sert à finir son tour, puis à passer à la suite quand le combat est fini.
func _can_ring() -> bool:
	return not _busy and run.stage == ZoneRun.Stage.COMBAT \
		and (input.can_end_turn() or combat.phase == Combat.Phase.ENDED)


## Pile du deck. Clic gauche : piocher, ou voir ses cartes quand il n'y a rien à piocher.
## Clic droit : toujours voir ses cartes, comme le bouton « Mon deck » et la touche D.
func _on_deck_clicked(right_button: bool) -> void:
	if not right_button and _can_draw():
		_on_draw_pressed()
	elif not _busy:
		open_pile("deck")


## Vrai quand on peut regarder son deck : presque tout le temps.
func _can_see_deck() -> bool:
	return run != null and not _busy and not _opening and not _dialogue.visible and not _creation_choice.is_open \
		and run.stage != ZoneRun.Stage.ZONE_DONE


## Bouton « Mon deck » ou touche D : ouvre le tiroir du deck, ou le referme.
func _toggle_deck() -> void:
	if _pile_display.visible:
		_pile_display.close()
	elif _can_see_deck():
		_look(false)
		open_pile("deck")


func _on_bell_clicked() -> void:
	if not _can_ring():
		return
	_ring_bell()
	if combat.phase == Combat.Phase.ENDED:
		_on_continue_pressed()
	else:
		_on_end_turn_pressed()


## Le bouton de la cloche s'enfonce et le dôme vibre.
func _ring_bell() -> void:
	if instant:
		return
	_sfx(&"bell")
	if _bell_tween != null and _bell_tween.is_valid():
		_bell_tween.kill()
	_bell_knob.position.y = BELL_KNOB_Y
	_bell_dome.rotation = Vector3.ZERO
	_bell_tween = create_tween()
	_bell_tween.tween_property(_bell_knob, "position:y", BELL_KNOB_Y - 0.05, 0.06)
	_bell_tween.tween_property(_bell_knob, "position:y", BELL_KNOB_Y, 0.12)
	for angle: float in [5.0, -4.0, 3.0, -2.0, 0.0]:
		_bell_tween.tween_property(_bell_dome, "rotation:z", deg_to_rad(angle), 0.05)


func _on_cancel_pressed() -> void:
	input.cancel()
	_sync()


func _on_card_clicked(node: Card3D) -> void:
	if _busy or combat.phase == Combat.Phase.ENDED:
		return
	if _aimed_item != null:
		var aimed: ItemModel = _aimed_item
		if node.side == E and combat.can_use_item(aimed.item, E, combat.board.lane_of(E, node.card)):
			_use_item(aimed, E, combat.board.lane_of(E, node.card))
		else:
			_aim_item(null)
		return
	if combat.player_cards.hand.has(node.card):
		input.press_hand_card(node.card)
		_sync()
		return
	if node.side == P:
		var lane: int = combat.board.lane_of(P, node.card)
		if lane != -1:
			_on_slot_clicked(lane)


func _on_slot_clicked(lane: int) -> void:
	if _busy or combat.phase == Combat.Phase.ENDED:
		return
	input.press_player_lane(lane)
	_run_queue()


func _on_card_hovered(node: Card3D, is_over: bool) -> void:
	if is_over:
		_hovered_card = node
	elif _hovered_card == node:
		_hovered_card = null
	_update_raised_card()


## La carte sous la souris se soulève ; les autres se reposent. Pendant une animation
## (attaque, pose…) ou quand on choisit un couloir, toutes les cartes restent sur la
## table : une carte soulevée cacherait les couloirs.
func _update_raised_card() -> void:
	var wanted: Card3D = null
	if is_instance_valid(_hovered_card) and not _hovered_card.is_queued_for_deletion() \
			and not _busy and not _looking and _aimed_item == null and input.mode == PlayInput.Mode.NONE:
		wanted = _hovered_card
	if is_instance_valid(_raised_card) and _raised_card != wanted:
		_raised_card.lower()
	_raised_card = wanted
	if wanted != null:
		wanted.raise(_camera)


# --- Signaux du moteur → file d'animations -------------------------------------
# On note l'état AU MOMENT du signal (PV, attaque), car l'animation est jouée plus tard.

func _on_card_placed(side: int, lane: int, card: CardInstance) -> void:
	if card == _falling_card:
		_queue_object_becomes_card(side, lane, card)  # sa chute est déjà dans la file
		return
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = card.health
	var spawn: Vector3 = ENEMY_SPAWN if side == E else DISCARD_POS
	# Une carte corrompue (sans `original`) arrive déjà transformée : elle ne mute pas.
	if card.data.is_strange and card.data.original != null:
		var first: bool = not _strange_seen
		_strange_seen = true
		# Le journal suit le moteur (tout de suite) ; l'animation viendra dans la file.
		if first and run.zone.strange_line != "":
			journal.add(run.zone.strange_line)
		_queue.append(func() -> float:
			# 1. Elle arrive comme une carte normale (la carte du joueur qu'elle copie)…
			var strange_node: Card3D = _node_for(card, side, spawn)
			strange_node.show_disguised(card.data.original if card.data.original != null else card.data, side)
			strange_node.move_to(_slot_pos(side, lane))
			_sfx(&"place", 0.12)
			return 0.7)
		_queue.append(func() -> float:
			# 2. … puis elle mute sous les yeux du joueur.
			var strange_node: Card3D = _nodes.get(card)
			if strange_node == null:
				return 0.0
			strange_node.mutate(card, side, attack, health, first)
			_sfx(&"mutate")
			if first:
				_darken_room()
			return 2.0 if first else 1.0)
		if first and run.zone.strange_line != "":
			_queue.append(_speak.bind(run.zone.strange_line))
		return
	_queue.append(func() -> float:
		var node: Card3D = _node_for(card, side, spawn)
		node.show_card(card, side, combat.player_cards.is_trash(card), attack, health)
		node.set_highlight(Color.TRANSPARENT)
		node.move_to(_slot_pos(side, lane))
		_sfx(&"place", 0.12)
		return 0.4)
	if side == P and not card.data.is_strange:
		_remark_on_arrival(card)


## Boss : une ombre grandit sur la case où un objet va tomber au tour suivant.
func _on_obstacle_announced(side: int, lane: int) -> void:
	_queue.append(func() -> float:
		_show_fall_shadow(_slot_pos(side, lane))
		_sfx(&"shadow")
		return 0.9)


## L'objet tombe, secoue la table et reste sur la case. La carte écrasée meurt juste
## après (_on_card_died). `obstacle` null : rien ne tombe, l'ombre s'en va.
func _on_obstacle_falling(side: int, lane: int, obstacle: CardInstance) -> void:
	_falling_card = obstacle
	if obstacle == null:
		_queue.append(func() -> float:
			_hide_fall_shadow()
			return 0.0)
		return
	_queue.append(func() -> float:
		_sfx(&"fall")
		if obstacle.data.falling_model == null or instant:
			_node_for(obstacle, side, _slot_pos(side, lane)).drop_from(FALL_HEIGHT, _on_object_landed)
			return 0.5
		_fallen_object = obstacle.data.falling_model.instantiate() as FallingObject
		_fallen_object.position = _slot_pos(side, lane)
		add_child(_fallen_object)
		_fallen_object.fall(FALL_HEIGHT, _on_object_landed)
		return FallingObject.FALL_TIME + 0.15)
	_queue.append(func() -> float:
		_hide_fall_shadow()
		return 0.0)


## Une fois la carte écrasée partie, l'objet s'aplatit et devient une carte.
func _queue_object_becomes_card(side: int, lane: int, card: CardInstance) -> void:
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = card.health
	_queue.append(func() -> float:
		if _fallen_object == null:
			return 0.0
		return 0.45)  # on le regarde un instant
	_queue.append(func() -> float:
		if _fallen_object == null:
			return 0.0
		var object: FallingObject = _fallen_object
		_fallen_object = null
		var fight: Combat = combat
		object.flatten(func() -> void:
			if combat != fight:
				return  # une autre partie a commencé entre-temps
			var node: Card3D = _node_for(card, side, _slot_pos(side, lane))
			node.show_card(card, side, false, attack, health)
			node.pop_in()
			_sfx(&"become_card"))
		return 0.75)


func _show_fall_shadow(at: Vector3) -> void:
	# Au-dessus des cartes, pour qu'on la voie aussi sur une case occupée.
	_fall_shadow.position = at + Vector3(0, 0.1, 0)
	_fall_shadow.visible = true
	_fall_shadow.scale = Vector3.ONE
	if instant:
		return
	_fall_shadow.scale = Vector3(0.1, 1, 0.1)
	_shadow_tween = create_tween()
	_shadow_tween.tween_property(_fall_shadow, "scale", Vector3.ONE, Tempo.of(0.8)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Elle respire doucement jusqu'à la chute.
	_shadow_tween.tween_callback(_pulse_fall_shadow)


func _pulse_fall_shadow() -> void:
	_shadow_tween = create_tween().set_loops()
	for size: float in [0.85, 1.0]:
		_shadow_tween.tween_property(_fall_shadow, "scale", Vector3(size, 1, size), Tempo.of(0.5)).set_trans(Tween.TRANS_SINE)


func _hide_fall_shadow() -> void:
	if _shadow_tween != null:
		_shadow_tween.kill()
		_shadow_tween = null
	_fall_shadow.visible = false


func _on_object_landed() -> void:
	_shake_table()
	_sfx(&"crash")


## Petite secousse de la caméra quand quelque chose s'écrase sur la table.
func _shake_table(strength: float = 1.0) -> void:
	var shake: Tween = create_tween()
	for offset: Vector3 in [Vector3(0.05, -0.07, 0), Vector3(-0.04, 0.05, 0), Vector3(0.02, -0.02, 0), Vector3.ZERO]:
		shake.tween_property(_camera, "position", _camera_home.origin + offset * strength, 0.05)


## Gros coup : la table tremble, une onde de choc part de l'impact.
func _big_hit(at: Vector3, damage: int) -> void:
	_sfx(&"big_hit", 0.06)
	if instant:
		return
	var strength: float = minf(1.0 + 0.12 * (damage - BIG_HIT), 1.8)
	await get_tree().create_timer(Tempo.of(0.08), false).timeout
	Effects.impact(self, at, strength)
	_shake_table(1.8 * strength)


## La carte `data` dit une de ses phrases (au hasard). Rend le temps qu'il faut pour la lire.
func _card_says(data: CardData, lines: Array[String], during: float = 0.0) -> float:
	if lines.is_empty():
		return 0.0
	var line: String = "%s : « %s »" % [data.display_name, lines.pick_random()]
	journal.add(line)
	if instant:
		return 0.0
	var hold: float = during if during > 0.0 else clampf(line.length() * 0.03, 1.3, 2.4)
	_speech = line
	Sounds.talk(data.id, Tempo.of(hold * 0.8))
	_refresh_hud()
	get_tree().create_timer(Tempo.of(hold), false).timeout.connect(func() -> void:
		if _speech == line:
			_speech = ""
			_refresh_hud())
	return hold


## Une carte qui a du caractère dit un mot pendant le combat, sans arrêter la partie. Jamais
## deux fois de suite la même phrase, et pas plus d'une fois par tour. `chance` : de 0 à 1.
func _remark(card: CardInstance, lines: Array[String], chance: float) -> void:
	if lines.is_empty() or _remark_turn == combat.turn or randf() >= chance:
		return
	_remark_turn = combat.turn
	var fresh: Array[String] = lines.filter(func(line: String) -> bool: return line != _last_remark)
	_last_remark = (fresh if not fresh.is_empty() else lines).pick_random()
	var line: Array[String] = [_last_remark]
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node != null and not instant:
			node.hop()
		var hold: float = _card_says(card.data, line)
		return minf(hold, 0.6))


## On vient de poser une carte du joueur : face à un boss, de retour, ou comme d'habitude.
func _remark_on_arrival(card: CardInstance) -> void:
	if run.is_boss_fight() and not _boss_was_named.has(card.data.id) and not card.data.boss_lines.is_empty():
		_boss_was_named[card.data.id] = true
		_remark(card, card.data.boss_lines, 1.0)
	elif _fallen.has(card.data.id) and not card.data.return_lines.is_empty():
		_fallen.erase(card.data.id)
		_remark(card, card.data.return_lines, 1.0)
	else:
		_remark(card, card.data.placed_lines, 0.6)


func _on_card_removed(side: int, _lane: int, card: CardInstance) -> void:
	if side == P and not card.data.sacrifice_lines.is_empty():
		_queue.append(func() -> float:
			# Avant de partir, elle se lève pour dire ce qu'elle en pense.
			var speaker: Card3D = _nodes.get(card)
			if speaker != null:
				speaker.move_to(speaker.position + Vector3(0, 0.45, 0.2))
			return _card_says(card.data, card.data.sacrifice_lines))
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		_nodes.erase(card)
		node.leave_to(DISCARD_POS)
		_sfx(&"sacrifice")
		return 0.35)


## Attrapeur : une pince descend, prend la carte d'en face et la repose dans l'autre camp.
func _on_card_captured(side: int, lane: int, catcher: CardInstance, target: CardInstance) -> void:
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = target.health
	_queue.append(func() -> float:
		var catcher_node: Card3D = _nodes.get(catcher)
		if catcher_node != null:
			_nodes.erase(catcher)
			catcher_node.die()
		var node: Card3D = _nodes.get(target)
		if node == null:
			return 0.0
		var landed: Callable = func() -> void:
			node.show_card(target, side, false, attack, health)
			_sfx(&"place")
			_refresh_music()
		if instant:
			node.position = _slot_pos(side, lane)
			landed.call()
			return 0.0
		_sfx(&"claw", 0.2)
		return Claw.grab(self, node, _slot_pos(side, lane), landed))


func _on_card_moved(side: int, _from_lane: int, to_lane: int, card: CardInstance) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.move_to(_slot_pos(side, to_lane))
		_sfx(&"move")
		return 0.35)


func _on_card_attacked(side: int, lane: int, attacker: CardInstance, target: CardInstance, damage: int) -> void:
	var target_side: int = Board.opponent(side)
	var target_lane: int = combat.board.lane_of(target_side, target)
	var target_attack: int = combat.board.attack_of(target_side, target_lane)
	var target_health: int = target.health
	var reach: Vector3 = _reach(side, lane, combat.board.target_lane)
	_queue.append(func() -> float:
		var attacker_node: Card3D = _nodes.get(attacker)
		if attacker_node != null:
			attacker_node.lunge(reach)
			_sfx(&"attack")
		var target_node: Card3D = _nodes.get(target)
		if target_node != null:
			target_node.show_card(target, target_side, combat.player_cards.is_trash(target), target_attack, target_health)
			target_node.shake()
			if damage >= BIG_HIT:
				_big_hit(target_node.position, damage)
			else:
				_sfx(&"hit", 0.06)
		return 0.8 if damage >= BIG_HIT else 0.45)
	if target_side == P and target_health > 0 and damage > 0 and not target.data.is_strange:
		_remark(target, target.data.hurt_lines, 0.45)


func _on_direct_damage(side: int, lane: int, amount: int) -> void:
	var attacker: CardInstance = combat.board.get_card(side, lane)
	var aimed: int = combat.board.target_lane
	var reach: Vector3 = _reach(side, lane, aimed)
	# Fantôme face à une carte : son double la traverse.
	var through: bool = attacker != null and attacker.attacks_through() and combat.board.get_card(Board.opponent(side), aimed) != null
	var beyond: Vector3 = _slot_pos(Board.opponent(side), aimed) - _slot_pos(side, lane)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(attacker)
		if node != null and through:
			node.haunt(beyond + beyond.normalized() * 0.75)
			_sfx(&"ghost")
			if amount < BIG_HIT:
				return 0.75
		elif node != null:
			node.lunge(reach)
			_sfx(&"attack")
		if amount >= BIG_HIT:
			_big_hit(Vector3(_lane_x(aimed), 0, ENEMY_ROW_Z - 0.7 if side == P else PLAYER_ROW_Z + 0.7), amount)
			return 0.8
		return 0.35)


func _on_card_died(side: int, _lane: int, card: CardInstance) -> void:
	if side == P and not card.data.is_strange and not card.data.death_lines.is_empty():
		_fallen[card.data.id] = true
		_remark(card, card.data.death_lines, 0.8)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		_nodes.erase(card)
		_refresh_music()
		node.die()
		_sfx(&"die")
		return 0.4)


func _on_card_healed(side: int, lane: int, card: CardInstance, _amount: int) -> void:
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = card.health
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.show_card(card, side, combat.player_cards.is_trash(card), attack, health)
		node.shake(Color(0.5, 1.0, 0.5))
		_sfx(&"heal")
		return 0.3)


## Bagarreur, Susceptible : l'attaque monte, avec un éclair orange.
func _on_attack_raised(side: int, lane: int, card: CardInstance, _amount: int) -> void:
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = card.health
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.show_card(card, side, combat.player_cards.is_trash(card), attack, health)
		node.shake(Color(1.0, 0.65, 0.2))
		node.pop_attack()
		_sfx(&"attack_up")
		return 0.35)


## Rancunier : la carte rougit et ses piquants filent vers l'attaquant, qui encaisse. Les
## piquants partent de sa case.
func _on_struck_back(side: int, lane: int, card: CardInstance, attacker: CardInstance, amount: int) -> void:
	var other: int = Board.opponent(side)
	var attack: int = combat.board.attack_of(other, combat.board.lane_of(other, attacker))
	var health: int = maxi(attacker.health - amount, 0)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node != null:
			node.bristle()
		_sfx(&"spite")
		if instant:
			return 0.0
		var target: Card3D = _nodes.get(attacker)
		var to: Vector3 = target.position if target != null else _slot_pos(other, lane)
		Effects.spikes(self, _slot_pos(side, lane), to, Tempo.of(0.3), Tempo.of(0.22))
		return 0.42)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(attacker)
		if node == null:
			return 0.0
		node.show_card(attacker, other, combat.player_cards.is_trash(attacker), attack, health)
		node.shake(Color(1.0, 0.2, 0.45))
		_sfx(&"hit")
		return 0.35)


## Terre fertile : une pousse sort de la case, la carte gagne des PV.
func _on_card_grown(side: int, lane: int, card: CardInstance, _amount: int) -> void:
	var attack: int = combat.board.attack_of(side, lane)
	var health: int = card.health
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.show_card(card, side, combat.player_cards.is_trash(card), attack, health)
		node.shake(Color(0.55, 1.0, 0.35))
		if not instant:
			Effects.sparkle(self, _slot_pos(side, lane), Color(0.5, 0.95, 0.3))
		_sfx(&"grow")
		return 0.18)


func _on_card_frozen(_side: int, _lane: int, card: CardInstance) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.set_frozen(true)
		node.shake(Color(0.55, 0.8, 1.0))
		_sfx(&"freeze")
		return 0.3)


## Gelée au moment d'agir : on la voit tirer dans la glace, puis la glace éclate.
func _on_card_stuck(side: int, lane: int, card: CardInstance) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null or instant:
			return 0.0
		node.strain()
		_sfx(&"freeze")
		return 0.5)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.thaw()
		if not instant:
			Effects.shards(self, _slot_pos(side, lane))
			_sfx(&"hatch")
		return 0.25)


## Givre : des cristaux poussent tout autour de la case. La carte qui y sera à la fin du
## tour du joueur gèlera.
func _on_frost_announced(side: int, lane: int) -> void:
	_queue.append(func() -> float:
		var frost: Node3D = _frosts[side][lane]
		frost.visible = true
		frost.scale = Vector3.ONE
		if instant:
			return 0.0
		frost.scale = Vector3(1.0, 0.01, 1.0)
		var grow: Tween = frost.create_tween()
		grow.tween_property(frost, "scale", Vector3.ONE, Tempo.of(0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_sfx(&"frost")
		return 0.4)


## Le givre prend : il disparaît, et passe sur la carte s'il y en a une (_on_card_frozen).
func _on_frost_settled(side: int, lane: int, card: CardInstance) -> void:
	_queue.append(func() -> float:
		(_frosts[side][lane] as Node3D).visible = false
		if card != null and not instant:
			Effects.sparkle(self, _slot_pos(side, lane), Color(0.7, 0.92, 1.0))
		return 0.0)


## Écho : le couloir se met à résonner, des ondes courent entre les deux cases.
func _on_echo_announced(lanes: Array[int]) -> void:
	_queue.append(func() -> float:
		for lane: int in Board.LANE_COUNT:
			_echoes[lane].visible = lanes.has(lane)
			if lanes.has(lane) and not instant:
				_echoes[lane].scale = Vector3(0.2, 1.0, 0.2)
				_echoes[lane].create_tween().tween_property(_echoes[lane], "scale", Vector3.ONE, Tempo.of(0.5)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_sfx(&"echo")
		return 0.5)


## Boss final : la roue tourne vers la règle d'une autre zone, et la table change.
func _on_rule_started(rule: int) -> void:
	var left: int = combat.turns_before_rule()
	_queue.append(func() -> float:
		_wheel.visible = true
		_wheel.show_rule(rule)
		_wheel.show_turns(left)
		_disc.show_body(false)
		_disc.visible = combat.disc_period() > 0
		_show_soils()
		_sfx(&"light_on")
		return 0.6)
	var lines: Array[String] = run.current_enemy().rule_lines
	if combat.turn > 1 and rule < lines.size() and lines[rule] != "":
		_queue.append(_speak.bind(lines[rule]))


func _on_rule_announced(rule: int) -> void:
	_queue.append(func() -> float:
		_wheel.announce(rule)
		_sfx(&"disc_warning")
		return 0.25)


## Carte de l'enfant : l'hermine réagit à ce que le joueur en a fait pendant ce tour.
func _on_mercy_changed(calm: int) -> void:
	var lines: Array[String] = run.zone.child_hurt_lines if calm == 0 else run.zone.child_calm_lines
	if lines.is_empty() or combat.spared:
		return
	var line: String = lines[(combat.turn - 1) % lines.size() if calm == 0 else mini(calm - 1, lines.size() - 1)]
	_queue.append(func() -> float: return _card_says(ZONE_1.reward_card, [line] as Array[String]))


## Disque tournant : les flèches s'allument, il tourne au prochain tour.
func _on_disc_announced() -> void:
	_queue.append(func() -> float:
		_disc.warn(true)
		_sfx(&"disc_warning")
		return 0.25)


## Le disque tourne : toutes les cartes glissent en même temps, et celle du bout passe
## au-dessus des autres pour revenir à gauche.
func _on_lanes_turned(moves: Array[Dictionary]) -> void:
	_queue.append(func() -> float:
		_disc.warn(false)
		_disc.spin(Tempo.of(0.9))
		_sfx(&"disc")
		for move: Dictionary in moves:
			var node: Card3D = _nodes.get(move["card"])
			if node == null:
				continue
			var target: Vector3 = _slot_pos(move["side"], move["to"])
			if move["to"] < move["from"]:
				node.fly_over(target, 1.1, Tempo.of(0.8))
			else:
				node.move_to(target, 0.0, Tempo.of(0.7))
		return 0.85)
	_queue_attack_refresh()


## La carte du couloir qui résonne repart pour une deuxième attaque.
func _on_attack_echoed(side: int, lane: int, card: CardInstance) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null or instant:
			return 0.0
		node.set_highlight(ECHO_COLOR)
		Effects.sparkle(self, _slot_pos(side, lane), ECHO_COLOR)
		_sfx(&"echo")
		return 0.35)


## Les ondes s'élargissent et s'effacent, et le diapason tremble.
func _animate_echoes() -> void:
	var time: float = Time.get_ticks_msec() / 1000.0
	for echo: Node3D in _echoes:
		if not echo.visible:
			continue
		for k: int in 3:
			var wave := echo.get_child(k) as MeshInstance3D
			var at: float = fmod(time * 0.45 + k / 3.0, 1.0)
			wave.scale = Vector3.ONE * lerpf(0.25, 1.0, at)
			(wave.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.9 * sin(PI * at)
		(echo.get_child(3) as Node3D).rotation.z = 0.05 * sin(time * 42.0)


## Éclosion : l'œuf tremble, la coquille vole en éclats, et la nouvelle carte est dessous.
func _on_card_hatched(side: int, lane: int, egg: CardInstance, chick: CardInstance) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(egg)
		if node == null or instant:
			return 0.0
		node.shake(Color(1.0, 0.95, 0.7))
		_sfx(&"hatch")
		return 0.5)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(egg)
		if node != null:
			_nodes.erase(egg)
			node.queue_free()
		_node_for(chick, side, _slot_pos(side, lane))
		if not instant:
			Effects.shell(self, _slot_pos(side, lane))
		return 0.0)


## Planqué : la carte rentre dans son carton, ou en sort d'un bond.
func _on_hidden_changed(_side: int, _lane: int, card: CardInstance, hidden: bool) -> void:
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(card)
		if node == null:
			return 0.0
		node.set_hiding(hidden)
		_sfx(&"reveal")
		return 0.3 if hidden else 0.45)


## Un soin : la carte qui soigne se soulève, et des petites croix volent jusqu'à l'autre.
func _on_heal_sent(side: int, from_lane: int, to_lane: int) -> void:
	var healer: CardInstance = combat.board.get_card(side, from_lane)
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(healer)
		if node == null or instant:
			return 0.0
		node.hop()
		_sfx(&"summon")
		Effects.healing(self, _slot_pos(side, from_lane), _slot_pos(side, to_lane), Tempo.of(0.18), Tempo.of(0.38))
		return 0.5)


## Pleurnichard : la carte fond en larmes, et une petite carte sort de derrière elle pour
## rejoindre la main du joueur (ou l'ombre, chez l'adversaire : elle sera posée plus tard).
func _on_card_called(side: int, lane: int, caller: CardInstance, newcomer: CardInstance) -> void:
	var place: int = combat.player_cards.hand.find(newcomer)
	var count: int = combat.player_cards.hand.size()
	_queue.append(func() -> float:
		var node: Card3D = _nodes.get(caller)
		if node != null:
			node.shake(Color(0.5, 0.75, 1.0))
		_sfx(&"cry")
		if not instant:
			Effects.tears(self, _slot_pos(side, lane))
		return 0.0 if instant else 0.45)
	_queue.append(func() -> float:
		var at: Vector3 = _slot_pos(side, lane) + Vector3(0, 0.05, 0)
		if side == P:
			var helper: Card3D = _node_for(newcomer, P, at)
			helper.come_out(_hand_pos(place, count, false))
		elif not instant:
			var shade := Card3D.new()
			shade.position = at
			add_child(shade)
			shade.show_card(newcomer, E, false, newcomer.attack)
			shade.come_out(ENEMY_SPAWN, true)
		_sfx(&"move")
		return 0.6)


## La balance ne bouge pas à chaque coup : elle est mise à jour à la fin de
## l'attaque du joueur et à la fin du tour de l'adversaire (_balance_checkpoint).
func _on_balance_changed(_value: int) -> void:
	pass


## Met la balance à jour (animation marquée) avec la valeur du moment.
func _balance_checkpoint() -> void:
	var balance: Balance = combat.board.balance
	var value: int = balance.value
	var points: Array[int] = [balance.enemy_points, balance.player_points]
	_queue.append(func() -> float:
		if value == _shown_balance and points == _candies.shown_points:
			return 0.0
		return _animate_balance(value, points))


## La flèche se tourne vers celui qui joue ; les cartes qui attaquent se soulignent.
func _on_step_started(step: int) -> void:
	if step == Combat.Step.ENEMY_TURN:
		_balance_checkpoint()  # fin de l'attaque du joueur
	_queue.append(func() -> float:
		if step == Combat.Step.ENEMY_TURN:
			return _arrow.point_to(E)
		_pulse_row(P)
		return 0.0 if instant else 0.35)


## Une lueur passe sous les cartes du camp qui attaque.
func _pulse_row(side: int) -> void:
	if instant:
		return
	for lane: int in Board.LANE_COUNT:
		var node: Card3D = _nodes.get(combat.board.get_card(side, lane))
		if node == null:
			continue
		node.set_highlight(COLOR_SELECTED)
		var fade: Tween = node.create_tween()  # s'arrête avec la carte si elle disparaît
		fade.tween_interval(Tempo.of(0.35))
		fade.tween_callback(func() -> void:
			node.set_highlight(Card3D.COLOR_STRANGE_FRAME if node.card.data.is_strange else Color.TRANSPARENT))


## Pas de message : la victoire se joue sur la table, ou la lampe rouge faiblit.
func _on_combat_ended(outcome: int) -> void:
	_balance_checkpoint()
	var won: bool = outcome == Balance.Outcome.PLAYER_WON
	_queue.append(func() -> float:
		_hide_fall_shadow()
		if run.on_projection:
			return 0.4
		if run.on_child:  # personne ne gagne
			return 1.2
		_room.set_mood(Room.Mood.WON if won else Room.Mood.LOST, 0.8)
		_refresh_music()
		_sfx(&"win" if won else &"lose")
		if won and not instant and not run.on_betrayal and not run.zone.is_empty_place:
			return _play_victory()
		return 0.0)


## Victoire, sobrement : on lève un peu les yeux, le fléau descend jusqu'en bas du côté du
## joueur, et l'adversaire baisse la tête. Rend la durée (sans Tempo).
func _play_victory() -> float:
	const GLIDE: float = 0.75
	if _look_tween != null:
		_look_tween.kill()
	_look_tween = create_tween()
	_look_tween.tween_property(_camera, "transform", VICTORY_VIEW, Tempo.of(GLIDE)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _tilt_tween != null:
		_tilt_tween.kill()
	var down: float = _beam_angle(_shown_balance)
	_tilt_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tilt_tween.tween_method(_set_beam, down, down * 0.8, Tempo.of(0.35)).set_trans(Tween.TRANS_SINE)
	_tilt_tween.tween_method(_set_beam, down * 0.8, down * 1.15, Tempo.of(0.5)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tilt_tween.tween_method(_set_beam, down * 1.15, down, Tempo.of(0.35)).set_trans(Tween.TRANS_SINE)
	_sfx(&"scale", 0.8)
	_figure.bow(Tempo.of(0.7))
	_look_tween.tween_interval(Tempo.of(0.75))
	return 1.5


func _set_beam(angle: float) -> void:
	_scale_beam.rotation.x = angle
	for pan: Node3D in _scale_pans:
		pan.rotation.x = -angle


## Joue la file d'animations, puis aligne l'affichage sur l'état réel du combat.
func _run_queue() -> void:
	if _busy:
		return
	if not _queue.is_empty():
		_look(false)  # on ne rate rien de ce qui se passe sur la table
	_busy = true
	_refresh_hud()
	while not _queue.is_empty():
		var step: Callable = _queue.pop_front()
		var wait: float = step.call()
		if not instant and wait > 0.0:
			await get_tree().create_timer(Tempo.of(wait + Tempo.PAUSE), false).timeout
	_busy = false
	_sync()
	# La projection : personne ne gagne, la scène continue toute seule.
	if run.on_projection and combat.phase == Combat.Phase.ENDED:
		_on_continue_pressed()
	elif run.on_child and combat.phase == Combat.Phase.ENDED:  # la fin vient toute seule
		_on_continue_pressed()


# --- Alignement de l'affichage sur l'état du combat ----------------------------

func _sync() -> void:
	var board: Board = combat.board
	var visible_cards: Array[CardInstance] = []

	for side: int in [P, E]:
		for lane: int in Board.LANE_COUNT:
			var card: CardInstance = board.get_card(side, lane)
			if card == null:
				continue
			visible_cards.append(card)
			var node: Card3D = _node_for(card, side, _slot_pos(side, lane))
			node.show_card(card, side, combat.player_cards.is_trash(card), board.attack_of(side, lane))
			node.set_hiding(card.hidden)
			node.set_frozen(card.frozen_phases > 0)
			_move_if_needed(node, _slot_pos(side, lane))
			var state: int = input.lane_state(lane) if side == P else PlayInput.LaneState.NORMAL
			var frame: Color = Card3D.COLOR_STRANGE_FRAME if card.data.is_strange else Color.TRANSPARENT
			if _aimed_item != null and side == E and combat.can_use_item(_aimed_item.item, E, lane):
				frame = HIGHLIGHT[PlayInput.LaneState.SACRIFICE]
			node.set_highlight(HIGHLIGHT.get(state, frame))

	var hand: Array[CardInstance] = combat.player_cards.hand
	for i: int in hand.size():
		var card: CardInstance = hand[i]
		visible_cards.append(card)
		var is_trash: bool = combat.player_cards.is_trash(card)
		var node: Card3D = _node_for(card, P, TRASH_POS if is_trash else DECK_POS)
		node.show_card(card, P, is_trash, card.attack)
		var selected: bool = card == input.selected_card
		node.set_highlight(COLOR_SELECTED if selected else Color.TRANSPARENT)
		_move_if_needed(node, _hand_pos(i, hand.size(), selected))

	for side: int in [P, E]:
		for lane: int in Board.LANE_COUNT:
			(_frosts[side][lane] as Node3D).visible = combat.is_frosted(side, lane) and combat.phase != Combat.Phase.ENDED
	for lane: int in Board.LANE_COUNT:
		_echoes[lane].visible = combat.is_echoing(lane) and combat.phase != Combat.Phase.ENDED
	_disc.visible = combat.disc_period() > 0 and combat.phase != Combat.Phase.ENDED
	_disc.show_turns(combat.turns_before_disc())
	_disc.warn(combat.is_disc_coming() and _disc.visible)
	_wheel.visible = combat.current_rule() != Combat.ZoneRule.NONE and combat.phase != Combat.Phase.ENDED
	_wheel.show_turns(combat.turns_before_rule())

	for card: CardInstance in _nodes.keys():
		if not visible_cards.has(card):
			var node: Card3D = _nodes[card]
			_nodes.erase(card)
			node.leave_to(DISCARD_POS)

	var white: bool = _table_place == &"void"
	for lane: int in Board.LANE_COUNT:
		var state: int = input.lane_state(lane)
		# Une case utilisable : son trait de craie devient net, le fond change à peine.
		var chalk: Color = HIGHLIGHT.get(state, PENCIL if white else Color(CHALK, CHALK_FAINT))
		(_slot_chalks[lane].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = chalk
		var plain: Color = SLOT_WHITE if white else SLOT_NORMAL
		var ground: Color = plain.lerp(HIGHLIGHT[state], 0.16) if HIGHLIGHT.has(state) else plain
		(_player_slots[lane].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = ground

	# La balance garde sa valeur de fin de tour ; on ne la recale que si elle est fausse
	# (nouveau combat).
	var points: Array[int] = [board.balance.enemy_points, board.balance.player_points]
	if (board.balance.value != _shown_balance or points != _candies.shown_points) and combat.phase != Combat.Phase.ENDED:
		if points == [0, 0]:
			_empty_scale()
		else:
			_show_balance(board.balance.value, points)
	_refresh_hud()


func _node_for(card: CardInstance, side: int, spawn: Vector3) -> Card3D:
	if _nodes.has(card):
		return _nodes[card]
	var node := Card3D.new()
	node.instant = instant
	node.position = spawn
	node.clicked.connect(_on_card_clicked)
	node.hovered.connect(_on_card_hovered)
	add_child(node)
	node.show_card(card, side, combat.player_cards.is_trash(card), card.attack)
	if spawn == DECK_POS or spawn == TRASH_POS:
		node.flip_in()
	_nodes[card] = node
	return node


func _move_if_needed(node: Card3D, target: Vector3) -> void:
	if node.position.distance_to(target) > 0.01:
		node.move_to(target)


func _slot_pos(side: int, lane: int) -> Vector3:
	return Vector3(_lane_x(lane), 0.0, PLAYER_ROW_Z if side == P else ENEMY_ROW_Z)


func _lane_x(lane: int) -> float:
	if combat != null and combat.board.only_lane == lane:
		return 0.0  # un seul couloir : au milieu de la table
	return (lane - (Board.LANE_COUNT - 1) / 2.0) * LANE_SPACING


func _hand_pos(index: int, count: int, selected: bool) -> Vector3:
	var spacing: float = minf(Card3D.WIDTH + 0.08, HAND_MAX_WIDTH / maxf(count, 1))
	var x: float = (index - (count - 1) / 2.0) * spacing
	var pos := Vector3(x, 0.01 + index * 0.004, HAND_Z)
	if selected:
		pos += Vector3(0, 0.12, -0.25)
	return pos


## Le bond d'une attaque, du couloir `lane` vers le couloir visé en face.
func _reach(side: int, lane: int, aimed: int) -> Vector3:
	var way: Vector3 = _slot_pos(Board.opponent(side), aimed) - _slot_pos(side, lane)
	return way * (0.38 if aimed == lane else 0.62)


## Balance qui bouge pour de bon : la caméra s'approche, le fléau oscille,
## l'aiguille du cadran se déplace, les bonbons des points marqués tombent sur
## les plateaux (et débordent), puis la caméra revient.
## `points` : [points de l'ennemi, points du joueur]. Rend la durée totale.
func _animate_balance(value: int, points: Array[int] = []) -> float:
	if points.is_empty():
		points = _points_for(value)
	if instant:
		_show_balance(value, points)
		return 0.0
	var zoom_in: float = 0.45
	var candy_time: float = _candies.add(points, zoom_in)
	var hold: float = maxf(1.3, candy_time + 0.4)
	if _look_tween != null:
		_look_tween.kill()
	var zoom := create_tween()
	zoom.tween_property(_camera, "transform", Transform3D(Basis(), SCALE_ZOOM_EYE).looking_at(SCALE_ZOOM_TARGET, Vector3.UP), Tempo.of(zoom_in)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	zoom.tween_interval(Tempo.of(hold))
	zoom.tween_property(_camera, "transform", _camera_home, Tempo.of(0.45)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_sfx(&"scale", zoom_in)
	_shown_balance = value
	_tilt_scale(value, zoom_in, Tween.TRANS_BACK)
	return zoom_in + hold + 0.45


## Place la balance sur `value`, sans animation.
func _show_balance(value: int, points: Array[int] = []) -> void:
	if points.is_empty():
		points = _points_for(value)
	if _tilt_tween != null:
		_tilt_tween.kill()
	_shown_balance = value
	_scale_beam.rotation.x = _beam_angle(value)
	# Les plateaux restent à l'horizontale.
	for pan: Node3D in _scale_pans:
		pan.rotation.x = -_beam_angle(value)
	_needle.rotation.z = _needle_angle(value)
	_candies.clear()
	_candies.add(points, 0.0, false)


## La balance se vide de ses bonbons et revient au centre. Rend la durée (sans Tempo).
func _empty_scale() -> float:
	if instant:
		_show_balance(0)
		return 0.0
	var duration: float = _candies.dump()
	_shown_balance = 0
	_tilt_scale(0, 0.3 if duration > 0.0 else 0.0, Tween.TRANS_BACK)
	return duration


## Penche le fléau et l'aiguille. Au rythme de la physique : les plateaux portent les bonbons.
func _tilt_scale(value: int, delay: float, transition: Tween.TransitionType) -> void:
	if _tilt_tween != null:
		_tilt_tween.kill()
	_tilt_tween = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tilt_tween.tween_property(_scale_beam, "rotation:x", _beam_angle(value), Tempo.of(0.9)).set_trans(transition).set_ease(Tween.EASE_OUT).set_delay(Tempo.of(delay))
	for pan: Node3D in _scale_pans:
		_tilt_tween.tween_property(pan, "rotation:x", -_beam_angle(value), Tempo.of(0.9)).set_trans(transition).set_ease(Tween.EASE_OUT).set_delay(Tempo.of(delay))
	_tilt_tween.tween_property(_needle, "rotation:z", _needle_angle(value), Tempo.of(0.9)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(Tempo.of(delay))


## Sans détail des points (tests, démonstrations) : seul le camp qui mène en a.
func _points_for(value: int) -> Array[int]:
	return [maxi(-value, 0), maxi(value, 0)]


## Le fléau penche vers le joueur (devant) quand il mène.
func _beam_angle(value: int) -> float:
	return deg_to_rad(clampf(value, -Balance.WIN_GAP, Balance.WIN_GAP) / Balance.WIN_GAP * SCALE_MAX_ANGLE)


## L'aiguille penche vers le plateau du camp qui mène ; elle touche la zone rouge à ±7.
func _needle_angle(value: int) -> float:
	return deg_to_rad(clampf(value, -Balance.WIN_GAP, Balance.WIN_GAP) / Balance.WIN_GAP * ScaleLook.NEEDLE_MAX_ANGLE)


func _refresh_hud() -> void:
	_purse.set_money(run.money, run.zone.currency_icon)
	_purse.visible = not run.zone.is_empty_place
	_refresh_items()
	# Couloirs, flèche et Ordures ne servent qu'en combat : la table se vide ensuite.
	var fighting: bool = run.stage == ZoneRun.Stage.COMBAT
	for lane: int in Board.LANE_COUNT:
		for slot: MeshInstance3D in [_player_slots[lane], _enemy_slots[lane]]:
			slot.visible = fighting and combat.board.is_open_lane(lane)
			slot.position.x = _lane_x(lane)
	_arrow.visible = fighting
	(_piles["trash"] as Node3D).visible = fighting
	(_piles["discard"] as Node3D).visible = fighting
	_show_pile_count("deck", combat.player_cards.draw_pile.size() if fighting and combat.phase != Combat.Phase.ENDED else run.deck.size())
	_show_pile_count("discard", combat.player_cards.discard_pile.size())
	_subtitle_label.text = _speech
	if _shop.is_open:
		_subtitle_label.text = _shop.status_text
	elif _creation_choice.is_open and not _busy:
		_subtitle_label.text = _creation_choice.hint()
	elif _aimed_item != null:
		_subtitle_label.text = "%s : clique une carte ennemie (clic droit : annuler)." % _aimed_item.item.display_name
	elif _speech == "" and not _busy and not _dialogue.visible:
		_subtitle_label.text = _help()
	_deck_glow.visible = _can_draw()
	_bell_glow.visible = _can_ring()
	_bell.visible = run.stage == ZoneRun.Stage.COMBAT
	_bell_area.input_ray_pickable = _bell.visible
	_look_button.visible = _can_look() or _looking
	_look_button.text = "Revenir à la table (S)" if _looking else "Regarder en face (Z)"
	_deck_button.visible = _can_see_deck()
	_refresh_music()
	_leave_button.visible = _altar_choice.is_open or _shop.is_open or _upgrade_choice.is_open
	_refresh_lights()
	_autosave()


## Une ligne en bas de l'écran, seulement quand on ne peut pas deviner : une action refusée,
## un choix à faire hors combat. Le reste du temps, rien.
func _help() -> String:
	if _paths.visible:
		return ""
	if _upgrade_choice.is_open:
		return _upgrade_choice.hint()
	if _altar_choice.is_open:
		return _altar_choice.hint()
	if run.stage == ZoneRun.Stage.CHEST and not _chest_cards.is_empty():
		return "Garde une seule de ces cartes."
	if run.stage == ZoneRun.Stage.BOSS_CHOICE:
		return "Une seule de ces cartes vient avec toi."
	if run.stage != ZoneRun.Stage.COMBAT or combat.phase == Combat.Phase.ENDED:
		return ""
	if input.message != "":
		return input.message
	if input.mode == PlayInput.Mode.CHOOSE_SACRIFICES:
		return input.hint()
	return ""  # les effets du terrain ne sont jamais expliqués : on les découvre (Mathis)


## Première carte étrange : le jour s'éteint d'un coup, la lumière vire au froid (puis le
## vieux monsieur parle).
func _darken_room() -> void:
	_night_fallen = true
	_refresh_music()
	_room.day = 0.0
	_room.set_mood(Room.Mood.STRANGE, 2.2)


## La musique suit l'histoire (zone, nuit, boss) et les cartes du joueur en jeu.
func _refresh_music() -> void:
	var dark: float = run.zone.darkness
	if _night_fallen and run.zone.outdoor:
		dark = maxf(dark, 0.5)
	var boss: bool = run.stage == ZoneRun.Stage.COMBAT and run.is_boss_fight() and not run.on_child
	if boss:
		dark += 0.25
	_music.darkness = minf(dark, 1.0)
	_music.theme = &"boss" if boss else (run.zone.music if run.zone.music != &"" else run.zone.place_name())
	var playing: Array[CardData] = []
	if run.stage == ZoneRun.Stage.COMBAT and combat.phase != Combat.Phase.ENDED:
		for card: CardInstance in combat.board.cards_of(P):
			if _nodes.has(card):  # pas avant qu'on la voie sur la table
				playing.append(card.data)
	_music.set_cards(playing)
	_music.lost = run.stage == ZoneRun.Stage.CARD_CREATION or _room.mood == Room.Mood.LOST


## Zone 3 : montre la terre sur les cases fertiles de ce combat.
func _show_soils() -> void:
	for side: int in [P, E]:
		for lane: int in Board.LANE_COUNT:
			(_soils[side][lane] as Node3D).visible = combat.is_fertile(side, lane)


## Lumière normale (false) ou sombre (true), sans animation.
func _set_room_light(dark: bool) -> void:
	_room.set_mood(Room.Mood.STRANGE if dark else Room.Mood.NORMAL)


## L'avancée dans la zone : une lumière par combat, allumée quand il est gagné.
func _refresh_lights() -> void:
	_lamps.build(run.zone.place_name(), run.zone.encounters.size())
	var won: int = run.combats_won()
	for i: int in _lamps.count():
		_lamps.set_lit(i, i < won)
	if _room.screen != null and not run.zone.memories.is_empty():
		_room.screen.instant = instant
		_room.screen.show_picture(run.zone.memories[mini(won, run.zone.memories.size() - 1)])


## Démonstration (option « -- --demo ») : joue quelques tours tout seul, sans animation.
func _play_demo_turns(turns: int) -> void:
	for i: int in turns:
		_on_draw_pressed()
		for card: CardInstance in combat.player_cards.hand.duplicate():
			if card.data.sacrifice_cost == 0:
				for lane: int in Board.LANE_COUNT:
					if combat.can_play_card(card, lane):
						input.press_hand_card(card)
						_on_slot_clicked(lane)
						break
		_on_end_turn_pressed()
	_on_draw_pressed()
	instant = false
	for node: Card3D in _nodes.values():
		node.instant = false


# --- Construction du monde 3D --------------------------------------------------

func _build_world() -> void:
	_room = Room.new()
	add_child(_room)
	_lamp = _room.lamp

	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_camera.position = Vector3(0, 4.75, 4.05)
	_camera.look_at(Vector3(0, 0, 0.5))
	_camera.current = true
	_camera_home = _camera.transform

	_build_table()

	for lane: int in Board.LANE_COUNT:
		_player_slots.append(_make_slot(P, lane))
		_enemy_slots.append(_make_slot(E, lane))
		_echoes.append(_make_echo(lane))

	_make_pile("deck", DECK_POS, &"pile")
	_make_pile("trash", TRASH_POS, &"pile_trash")
	(_pile_labels["trash"] as Label3D).text = "∞"
	_make_pile("discard", DISCARD_POS, &"pile_discard")
	_build_bell()
	_leave_button = TableButton.new("Partir", Vector2(0.66, 0.34), Color(0.3, 0.5, 0.28))
	_leave_button.position = BELL_POS
	_leave_button.visible = false
	_leave_button.pressed.connect(_on_leave_pressed)
	add_child(_leave_button)
	_deck_glow = _make_glow(self, DECK_POS + Vector3(0, 0.004, 0), Vector2(Card3D.WIDTH + 0.22, Card3D.LENGTH + 0.22), false)
	_build_scale()
	_lamps = ProgressLamps.new()
	add_child(_lamps)
	_build_chest()
	_build_altar()
	_build_bench()
	_build_counter()
	_build_forge()
	_fall_shadow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.002
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0, 0, 0, 0.55)
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = dark
	_fall_shadow.mesh = disc
	_fall_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fall_shadow.visible = false
	add_child(_fall_shadow)
	_disc = DiscDial.new(-DISC_POS)
	_disc.position = DISC_POS
	_disc.visible = false
	add_child(_disc)
	_wheel = RuleWheel.new()
	_wheel.position = WHEEL_POS
	_wheel.visible = false
	add_child(_wheel)
	_figure = OpponentFigure.new()
	_figure.position = FIGURE_POS
	add_child(_figure)
	_child_figure = OpponentFigure.new()
	_child_figure.position = FIGURE_POS + Vector3(-1.75, 0, 0.3)
	_child_figure.rotation.y = 0.3
	_child_figure.visible = false
	add_child(_child_figure)
	_paths = PathChoice.new()
	_paths.visible = false
	_paths.chosen.connect(_on_path_chosen)
	add_child(_paths)
	_arrow = TurnArrow.new()
	_arrow.position = ARROW_POS
	add_child(_arrow)
	_purse = Purse.new()
	_purse.position = PURSE_POS
	add_child(_purse)
	_money_label = _purse.label
	_sheet = DrawingSheet.new()
	_sheet.position = Vector3(0, 0, 1.55)
	add_child(_sheet)
	_pile_display = PileDisplay.new()
	_pile_display.on_hover = _on_card_hovered
	add_child(_pile_display)


## La table : un plateau de planches, un bord, des pieds et un tapis sous les couloirs.
func _build_table() -> void:
	_table_top = Node3D.new()
	add_child(_table_top)


## La table change de matière et d'ornements avec la zone.
func _dress_table(place: StringName) -> void:
	if place == _table_place:
		return
	_table_place = place
	TableLook.dress(place, _table_top)
	var white: bool = place == &"void"
	for material: StandardMaterial3D in _enemy_grounds:
		material.albedo_color = SLOT_WHITE if white else SLOT_ENEMY
	for material: StandardMaterial3D in _enemy_chalks:
		material.albedo_color = PENCIL if white else Color(CHALK, CHALK_FAINT)


func _make_slot(side: int, lane: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = SLOT_NORMAL if side == P else SLOT_ENEMY
	var plane := PlaneMesh.new()
	plane.size = Vector2(Card3D.WIDTH + 0.14, Card3D.LENGTH + 0.14)
	plane.material = material
	var slot := MeshInstance3D.new()
	slot.mesh = plane
	slot.position = _slot_pos(side, lane) + Vector3(0, 0.0055, 0)
	add_child(slot)
	var chalk: MeshInstance3D = Props.decal(slot, CHALK_CARD, plane.size, Vector3(0, 0.001, 0), Color(CHALK, CHALK_FAINT))
	(_soils[side] as Array[Node3D]).append(_make_soil(slot, plane.size, side * 4 + lane))
	(_frosts[side] as Array[Node3D]).append(_make_frost(slot, plane.size, side * 4 + lane))
	if side == E:
		_enemy_grounds.append(material)
		_enemy_chalks.append(chalk.mesh.surface_get_material(0) as StandardMaterial3D)
	if side == P:
		_slot_chalks.append(chalk)
	if side == P:
		var area := Area3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(Card3D.WIDTH + 0.14, 0.02, Card3D.LENGTH + 0.14)
		shape.shape = box
		area.add_child(shape)
		area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
			var mouse := event as InputEventMouseButton
			if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
				_on_slot_clicked(lane))
		slot.add_child(area)
	return slot


## Terre fertile : un carré de terre retournée, des pousses et des cailloux tout autour
## (la carte posée au milieu ne les cache pas). Caché hors de la serre.
func _make_soil(slot: Node3D, size: Vector2, seed_value: int) -> Node3D:
	var soil := Node3D.new()
	soil.visible = false
	slot.add_child(soil)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_value
	var earth: Material = Props.speckle(Color(0.3, 0.18, 0.1), Color(0.2, 0.115, 0.07), 5.0, 60.0)
	Props.box(soil, Vector3(size.x + 0.02, 0.006, size.y + 0.02), Vector3(0, 0.0005, 0), earth)
	var leaf: Material = Props.plain(Color(0.42, 0.72, 0.26), 0.7)
	var young: Material = Props.plain(Color(0.62, 0.86, 0.36), 0.7)
	for i: int in 16:
		var along: float = rng.randf_range(-0.5, 0.5)
		var edge: float = (0.5 if i % 2 == 0 else -0.5) * rng.randf_range(0.95, 1.0)
		var at := Vector3(along * size.x, 0.0, edge * size.y) if i % 4 < 2 else Vector3(edge * size.x, 0.0, along * size.y)
		Props.ball(soil, rng.randf_range(0.018, 0.034), at + Vector3(0, 0.004, 0), earth, Vector3(1.3, 0.6, 1.0))
		if i % 3 == 2:
			continue
		var tall: float = rng.randf_range(0.05, 0.1)
		Props.tube(soil, 0.004, 0.006, tall, at + Vector3(0, tall / 2.0, 0), leaf, 6)
		for turn: float in [-1.0, 1.0]:  # deux petites feuilles
			var blade: MeshInstance3D = Props.ball(soil, 0.026, at + Vector3(turn * 0.02, tall, 0), young, Vector3(1.0, 0.25, 0.55))
			blade.rotation = Vector3(0, i * 0.9, turn * 0.5)
	return soil


## Écho : trois ondes, un diapason au bout du couloir, et une lueur sur les deux cases.
func _make_echo(lane: int) -> Node3D:
	var echo := Node3D.new()
	echo.visible = false
	echo.position = (_slot_pos(P, lane) + _slot_pos(E, lane)) / 2.0
	add_child(echo)
	for k: int in 3:
		Props.decal(echo, CHALK_RING, Vector2(2.0, 2.0), Vector3(0, 0.02 + 0.001 * k, 0), ECHO_COLOR)
	var fork := Node3D.new()
	fork.position = Vector3(0, 0.0, _slot_pos(E, lane).z - echo.position.z - 0.66)
	echo.add_child(fork)
	var steel: Material = Props.plain(Color(0.86, 0.8, 0.95), 0.2, 0.6)
	Props.ball(fork, 0.05, Vector3(0, 0.03, 0), steel)
	Props.rod(fork, Vector3(0, 0.02, 0), Vector3(0, 0.16, 0), 0.016, steel)
	Props.rod(fork, Vector3(-0.055, 0.17, 0), Vector3(0.055, 0.17, 0), 0.016, steel)
	for side: float in [-1.0, 1.0]:
		Props.rod(fork, Vector3(side * 0.055, 0.17, 0), Vector3(side * 0.055, 0.42, 0), 0.015, steel)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(ECHO_COLOR, 0.3)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: int in [P, E]:
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(Card3D.WIDTH + 0.14, Card3D.LENGTH + 0.14)
		sheet.material = glow
		var light := MeshInstance3D.new()
		light.mesh = sheet
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.position = _slot_pos(side, lane) - echo.position + Vector3(0, 0.011, 0)
		echo.add_child(light)
	return echo


## Givre : une plaque blanche sous la case et des aiguilles de glace sur les bords.
func _make_frost(slot: Node3D, size: Vector2, seed_value: int) -> Node3D:
	var frost := Node3D.new()
	frost.visible = false
	slot.add_child(frost)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + seed_value
	Props.box(frost, Vector3(size.x + 0.05, 0.005, size.y + 0.05), Vector3(0, 0.0015, 0), Props.speckle(Color(0.62, 0.82, 0.94), Color(0.86, 0.95, 1.0), 6.0, 50.0))
	var ice: Material = Props.plain(Color(0.68, 0.9, 1.0), 0.06)
	var snow: Material = Props.plain(Color(0.94, 0.98, 1.0))
	for i: int in 30:
		var along: float = rng.randf_range(-0.5, 0.5)
		var edge: float = (0.5 if i % 2 == 0 else -0.5) * rng.randf_range(0.94, 1.05)
		var at := Vector3(along * size.x, 0.0, edge * size.y) if i % 4 < 2 else Vector3(edge * size.x, 0.0, along * size.y)
		if i % 3 == 0:
			Props.ball(frost, rng.randf_range(0.03, 0.05), at, snow, Vector3(1.5, 0.45, 1.2))
			continue
		var tall: float = rng.randf_range(0.06, 0.15)
		var spike: MeshInstance3D = Props.tube(frost, 0.0, rng.randf_range(0.014, 0.026), tall, at + Vector3(0, tall * 0.42, 0), ice, 5)
		spike.rotation = Vector3(at.z * 0.7, 0, -at.x * 1.1)
	return frost


func _make_pile(key: String, at: Vector3, look: StringName) -> void:
	var pile: MeshInstance3D = Card3D.make_pile(look, 0.12)
	pile.position = at
	add_child(pile)
	_piles[key] = pile
	# Le nombre de cartes, inscrit dans la porte entrouverte dessinée au dos.
	var label := Label3D.new()
	label.position = Vector3(0, 0.122, 0.092)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.pixel_size = 0.002
	label.font = Style.title_font()
	label.font_size = 118
	label.modulate = Color(1.0, 0.86, 0.5)
	label.outline_size = 0
	pile.add_child(label)
	_pile_labels[key] = label
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(Card3D.WIDTH, 0.14, Card3D.LENGTH)
	shape.shape = box_shape
	area.position = at + Vector3(0, 0.07, 0)
	area.add_child(shape)
	area.input_event.connect(func(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
		var click := event as InputEventMouseButton
		if click == null or not click.pressed or not click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		if key == "deck":
			_on_deck_clicked(click.button_index == MOUSE_BUTTON_RIGHT)
		elif key == "discard":
			open_pile(key))
	area.mouse_entered.connect(_on_pile_hovered.bind(key))
	area.mouse_exited.connect(_on_pile_hovered.bind(""))
	add_child(area)


## La souris passe sur une pile : le conseil en haut de l'écran dit ce que c'est.
func _on_pile_hovered(key: String) -> void:
	_hovered_pile = key
	if input != null:
		_refresh_hud()


## Le nombre écrit sur la pile, et une pile plus ou moins épaisse.
func _show_pile_count(key: String, count: int) -> void:
	(_pile_labels[key] as Label3D).text = str(count)
	(_piles[key] as Node3D).scale.y = clampf(0.16 + count * 0.07, 0.16, 1.6)


const BELL_KNOB_Y: float = 0.27


## Une cloche de comptoir en laiton : un socle, un dôme et un bouton dessus.
func _build_bell() -> void:
	_bell = Node3D.new()
	_bell.position = BELL_POS
	add_child(_bell)
	var foot := CylinderMesh.new()
	foot.top_radius = 0.25
	foot.bottom_radius = 0.28
	foot.height = 0.06
	_bell_part(foot, Color(0.16, 0.1, 0.07), 0.0).position.y = 0.03
	var dome := SphereMesh.new()
	dome.radius = 0.22
	dome.height = 0.19
	dome.is_hemisphere = true
	_bell_dome = _bell_part(dome, Color(0.95, 0.72, 0.28), 0.55)
	_bell_dome.position.y = 0.07
	var knob := CylinderMesh.new()
	knob.top_radius = 0.045
	knob.bottom_radius = 0.045
	knob.height = 0.07
	_bell_knob = _bell_part(knob, Color(0.75, 0.2, 0.14), 0.0)
	_bell_knob.position.y = BELL_KNOB_Y
	_bell_glow = _make_glow(_bell, Vector3(0, 0.004, 0), Vector2(0.86, 0.86), true)

	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.32
	cylinder.height = 0.34
	shape.shape = cylinder
	_bell_area = area
	area.position.y = 0.17
	area.add_child(shape)
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_on_bell_clicked())
	area.mouse_entered.connect(func() -> void: _bell.scale = Vector3.ONE * (1.1 if _can_ring() else 1.0))
	area.mouse_exited.connect(func() -> void: _bell.scale = Vector3.ONE)
	_bell.add_child(area)


func _bell_part(mesh: PrimitiveMesh, color: Color, metallic: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.35
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	_bell.add_child(part)
	return part


## Trait de craie autour d'un objet cliquable (rond ou carte). Un trait pâle reste toujours
## sur la table ; celui qui est rendu ici s'affiche par-dessus quand l'objet sert.
func _make_glow(parent: Node3D, at: Vector3, size: Vector2, is_round: bool) -> MeshInstance3D:
	var texture: Texture2D = CHALK_RING if is_round else CHALK_CARD
	Props.decal(parent, texture, size, at, Color(CHALK, CHALK_FAINT))
	var glow: MeshInstance3D = Props.decal(parent, texture, size, at + Vector3(0, 0.001, 0), CHALK)
	glow.visible = false
	return glow


## Montre les cartes du deck (triées : l'ordre de pioche reste secret) ou de la défausse.
func open_pile(key: String) -> void:
	_pile_display.instant = instant
	var in_combat: bool = combat != null and run.stage == ZoneRun.Stage.COMBAT and combat.phase != Combat.Phase.ENDED
	var cards: Array[CardInstance] = []
	if key == "discard":
		if in_combat:
			cards = combat.player_cards.discard_pile.duplicate()
		_pile_display.show_pile("Ta défausse", cards, DISCARD_POS)
		return
	if in_combat:
		cards = combat.player_cards.draw_pile.duplicate()
		_pile_display.show_pile("Ton deck", cards, DECK_POS, "Les cartes qu'il te reste à piocher (dans le désordre)")
		return
	for data: CardData in run.deck:
		cards.append(CardInstance.new(data))
	_pile_display.show_pile("Ton deck", cards, DECK_POS)


## Balance : un poteau, un fléau orienté vers les deux camps (plateau de l'ennemi
## au fond, plateau du joueur devant) et, en haut, un cadran à aiguille. Ici, la mécanique ;
## ce qu'on voit vient de ScaleLook et change avec la zone (_dress_scale).
func _build_scale() -> void:
	_scale_base = Node3D.new()
	_scale_base.position = SCALE_POS
	add_child(_scale_base)
	_scale_beam = Node3D.new()
	_scale_beam.position = Vector3(0, SCALE_HEIGHT, 0)
	_scale_base.add_child(_scale_beam)
	for i: int in 2:
		var pan := AnimatableBody3D.new()
		pan.sync_to_physics = false
		Candies.setup_solid(pan)
		pan.position = Vector3(0, 0, -SCALE_HALF if i == 0 else SCALE_HALF)
		_scale_beam.add_child(pan)
		# Des boîtes invisibles retiennent les bonbons : un fond épais vers le bas (un bonbon
		# rapide ne passe pas au travers) et un petit rebord tout autour.
		Candies.add_disc(pan, ScaleLook.PAN_RADIUS, 0.15, Vector3(0, -0.51, 0))
		for k: int in 12:
			var turn: float = TAU * k / 12.0
			Candies.add_box(pan, Vector3(0.14, 0.05, 0.02), Vector3(sin(turn), 0, cos(turn)) * ScaleLook.PAN_RADIUS + Vector3(0, -0.42, 0), turn)
		_scale_pans.append(pan)
	var solid := StaticBody3D.new()
	Candies.setup_solid(solid)
	Candies.add_box(solid, Vector3(8.2, 1.0, 5.6), Vector3(0, -0.5, 0.3) - SCALE_POS)  # la table
	Candies.add_box(solid, Vector3(0.5, 0.08, 0.5), Vector3(0, 0.04, 0))
	Candies.add_box(solid, Vector3(0.08, SCALE_HEIGHT, 0.08), Vector3(0, SCALE_HEIGHT / 2.0, 0))
	_scale_base.add_child(solid)
	_candies = Candies.new()
	_candies.pans = _scale_pans
	add_child(_candies)
	# Le cadran est tourné vers la caméra ; son côté gauche est celui du joueur (devant), le
	# droit celui de l'ennemi (au fond).
	_dial = Node3D.new()
	_dial.position = Vector3(0, SCALE_HEIGHT + ScaleLook.DIAL_HEIGHT, 0)
	_dial.rotation_degrees.y = 38.0
	_scale_base.add_child(_dial)
	_needle = Node3D.new()
	_needle.position = Vector3(0, 0, 0.012)
	_dial.add_child(_needle)


## La balance s'habille comme le décor de la zone.
func _dress_scale(place: StringName) -> void:
	if place == _scale_place:
		return
	_scale_place = place
	ScaleLook.dress(place, _scale_base, _scale_beam, _scale_pans, _dial, _needle, SCALE_HEIGHT, SCALE_HALF)


## Plateau de la création : trois places marquées ATK, PV et Sigils, une flèche,
## et la place de la carte qui naît.
func _build_forge() -> void:
	_forge = Node3D.new()
	_forge.position = FORGE_POS
	_forge.visible = false
	add_child(_forge)
	var cloth := CylinderMesh.new()
	cloth.top_radius = 0.98
	cloth.bottom_radius = 0.98
	cloth.height = 0.02
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color(0.17, 0.1, 0.21)
	cloth.material = velvet
	var cloth_node := MeshInstance3D.new()
	cloth_node.mesh = cloth
	cloth_node.position.y = 0.012
	_forge.add_child(cloth_node)
	var ring: MeshInstance3D = Props.decal(_forge, CHALK_RING, Vector2(1.96, 1.96), Vector3(0, 0.026, 0))
	_forge_ring = ring.mesh.surface_get_material(0) as StandardMaterial3D
	_create_button = TableButton.new("Créer", Vector2(0.66, 0.34), Color(0.72, 0.5, 0.12))
	_create_button.position = Vector3(1.55, 0, 0.3)
	_create_button.pressed.connect(_on_create_requested)
	_create_button.visible = false
	_forge.add_child(_create_button)


## Comptoir de la boutique (une caisse en bois) et poubelle cliquable à sa droite.
func _build_counter() -> void:
	_counter = Node3D.new()
	_counter.position = COUNTER_POS
	_counter.visible = false
	add_child(_counter)
	var wood := Color(0.62, 0.45, 0.25)
	var crate := _box(Vector3(3.6, COUNTER_TOP, COUNTER_DEPTH), wood, Props.wood(wood, 0.28))
	crate.position = Vector3(0, COUNTER_TOP / 2.0, 0)
	_counter.add_child(crate)
	for y: float in [0.08, 0.22]:
		var plank := _box(Vector3(3.62, 0.015, COUNTER_DEPTH + 0.01), wood.darkened(0.3))
		plank.position = Vector3(0, y, 0)
		_counter.add_child(plank)
	_build_awning()

	_bin = Node3D.new()
	_bin.position = BIN_POS
	_bin.visible = false
	add_child(_bin)
	_bin_model = BinModel.new()
	_bin.add_child(_bin_model)
	_bin_label = Label3D.new()
	_bin_label.font_size = 28
	_bin_label.pixel_size = 0.004
	_bin_label.outline_size = 8
	_bin_label.modulate = Color(1.0, 0.92, 0.75)
	_bin_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bin_label.position = Vector3(0, 0.3, -0.78)
	_bin_label.no_depth_test = true  # lisible même couvercle ouvert
	_bin_label.render_priority = 3
	_bin_label.outline_render_priority = 2
	_bin.add_child(_bin_label)
	_bin_price = Node3D.new()
	_bin_price.position = Vector3(0, 0.12, -0.62)
	_bin_price.rotation_degrees.x = 50.0  # tourné vers la caméra
	_bin.add_child(_bin_price)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.78, 0.9, 0.78)
	shape.shape = box
	shape.position = Vector3(0, 0.45, 0)
	area.add_child(shape)
	area.mouse_entered.connect(func() -> void: _bin_model.open(true))
	area.mouse_exited.connect(func() -> void: _bin_model.open(false))
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_on_bin_clicked())
	_bin.add_child(area)


## Le stand : une nappe à carreaux sur le comptoir, deux poteaux et un auvent rayé
## bordé de petites ampoules.
func _build_awning() -> void:
	var red := Color(0.72, 0.16, 0.14)
	var cream := Color(0.96, 0.9, 0.76)
	var columns: int = 18
	var tile: float = 3.6 / columns
	for column: int in columns:
		for row: int in 2:
			var square := _box(Vector3(tile, 0.012, tile), red if (column + row) % 2 == 0 else cream)
			square.position = Vector3((column - (columns - 1) / 2.0) * tile, COUNTER_TOP + 0.002, COUNTER_DEPTH / 2.0 - tile * (row + 0.5))
			_counter.add_child(square)
		var fold := _box(Vector3(tile, 0.13, 0.012), cream if column % 2 == 0 else red)
		fold.position = Vector3((column - (columns - 1) / 2.0) * tile, COUNTER_TOP - 0.06, COUNTER_DEPTH / 2.0 + 0.008)
		_counter.add_child(fold)
	for x: float in [-1.72, 1.72]:
		var post := _box(Vector3(0.07, 0.6, 0.07), Color(0.42, 0.28, 0.15))
		post.position = Vector3(x, 0.3, -COUNTER_DEPTH / 2.0 - 0.02)
		_counter.add_child(post)
	var roof := Node3D.new()
	roof.position = Vector3(0, 0.62, -COUNTER_DEPTH / 2.0)
	roof.rotation_degrees.x = 38.0
	_counter.add_child(roof)
	var stripes: int = 13
	var width: float = 3.9 / stripes
	for i: int in stripes:
		var x: float = (i - (stripes - 1) / 2.0) * width
		var color: Color = red if i % 2 == 0 else cream
		var stripe := _box(Vector3(width, 0.03, 0.42), color)
		stripe.position = Vector3(x, 0, -0.21)
		roof.add_child(stripe)
		# Bord arrondi de l'auvent.
		var disc := CylinderMesh.new()
		disc.top_radius = width / 2.0
		disc.bottom_radius = width / 2.0
		disc.height = 0.03
		disc.material = (stripe.mesh as BoxMesh).material
		var scallop := MeshInstance3D.new()
		scallop.mesh = disc
		scallop.position = Vector3(x, 0, 0)
		roof.add_child(scallop)
		if i < stripes - 1:
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(1.0, 0.85, 0.5)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.75, 0.35)
			glow.emission_energy_multiplier = 1.6
			var sphere := SphereMesh.new()
			sphere.radius = 0.035
			sphere.height = 0.07
			sphere.material = glow
			var bulb := MeshInstance3D.new()
			bulb.mesh = sphere
			bulb.position = Vector3(x + width / 2.0, 0.0, 0.05)
			roof.add_child(bulb)


## Établi en bois : un plateau sur quatre pieds, avec un marteau articulé à droite.
func _build_bench() -> void:
	_bench = Node3D.new()
	_bench.position = BENCH_POS
	_bench.visible = false
	add_child(_bench)
	var wood := Color(0.55, 0.36, 0.18)
	var top := _box(Vector3(1.9, 0.08, 1.15), wood, Props.wood(wood, 0.23))
	top.position = Vector3(0, BENCH_TOP - 0.04, 0)
	_bench.add_child(top)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.5, 0.5]:
			var leg := _box(Vector3(0.09, BENCH_TOP - 0.08, 0.09), wood.darkened(0.25))
			leg.position = Vector3(x, (BENCH_TOP - 0.08) / 2.0, z)
			_bench.add_child(leg)
	var vise := _box(Vector3(0.28, 0.14, 0.2), Color(0.35, 0.37, 0.4))
	vise.position = Vector3(-0.75, BENCH_TOP + 0.07, -0.38)
	_bench.add_child(vise)
	# Le marteau tourne autour de l'axe Z, au bout de son manche (à droite de la carte) :
	# levé, sa tête monte ; baissé, sa face plate tombe sur le centre de la carte.
	_hammer = Node3D.new()
	_hammer.position = Vector3(0.68, BENCH_TOP + Card3D.THICKNESS + 0.17, 0)
	_hammer.rotation_degrees.z = HAMMER_UP
	_bench.add_child(_hammer)
	var handle := _box(Vector3(0.62, 0.06, 0.06), Color(0.75, 0.52, 0.28))
	handle.position = Vector3(-0.31, 0, 0)
	_hammer.add_child(handle)
	# La tête est en travers du manche : face plate en bas, panne pointue en haut.
	var steel: StandardMaterial3D = Props.plain(Color(0.38, 0.4, 0.44), 0.4, 0.5)
	Props.box(_hammer, Vector3(0.15, 0.16, 0.15), Vector3(-0.66, 0.0, 0), steel)
	Props.tube(_hammer, 0.07, 0.07, 0.05, Vector3(-0.66, -0.1, 0), steel)
	Props.tube(_hammer, 0.1, 0.1, 0.05, Vector3(-0.66, -0.145, 0), steel)
	Props.tube(_hammer, 0.012, 0.085, 0.16, Vector3(-0.66, 0.16, 0), steel, 4)
	for stat: int in [ZoneRun.UpgradeStat.ATTACK, ZoneRun.UpgradeStat.HEALTH]:
		_stat_buttons.append(_make_stat_button(stat))


## Zone cliquable au-dessus d'une stat de la carte de l'établi : un clic l'augmente.
## (La stat elle-même est surélevée par Card3D.lift_part.)
func _make_stat_button(stat: int) -> Node3D:
	var button := Node3D.new()
	var x: float = -Card3D.STAT_X if stat == ZoneRun.UpgradeStat.ATTACK else Card3D.STAT_X
	button.position = Vector3(x, BENCH_TOP + Card3D.THICKNESS, Card3D.STAT_Z)
	button.visible = false
	_bench.add_child(button)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# Plus haute que la zone de clic de la carte, sinon c'est la carte qui reçoit le clic.
	box.size = Vector3(0.24, 0.18, 0.24)
	shape.shape = box
	shape.position = Vector3(0, 0.09, 0)
	area.add_child(shape)
	button.add_child(area)
	# Au survol, la stat montre ce qu'elle deviendra.
	area.mouse_entered.connect(func() -> void: _preview_upgrade(stat))
	area.mouse_exited.connect(func() -> void: _preview_upgrade(-1))
	area.input_event.connect(func(_cam: Node, event: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and button.visible:
			_on_upgrade_requested(stat))
	return button


## Montre la stat survolée avec son +1 (`stat` = -1 : stats normales).
func _preview_upgrade(stat: int) -> void:
	if _bench_card == null or not _stat_buttons_shown():
		return
	var data: CardData = _bench_card.card.data
	_bench_card.show_card(_bench_card.card, P, false, data.attack)
	_bench_card.preview_stat(stat)


## Les stats se soulèvent et sont cliquables quand une carte est sur l'établi et qu'on
## peut encore améliorer.
func _refresh_stat_buttons() -> void:
	var shown: bool = _bench.visible and not _busy and run.can_upgrade(_upgrade_choice.card_index) \
		and not run.upgraded_this_visit
	for button: Node3D in _stat_buttons:
		button.visible = shown
		(button.get_child(0) as Area3D).input_ray_pickable = shown
	if _bench_card == null:
		return
	if shown:
		_bench_card.lift_part(Card3D.Part.ATTACK, Color(1.0, 0.75, 0.2))
		_bench_card.lift_part(Card3D.Part.HEALTH, Color(1.0, 0.75, 0.2))
	else:
		_bench_card.clear_lift()


func _stat_buttons_shown() -> bool:
	return _stat_buttons[0].visible


## Autel en pierre : un gros bloc avec deux dalles (sacrifiée à gauche, receveuse à droite).
func _build_altar() -> void:
	_altar = Node3D.new()
	_altar.position = ALTAR_POS
	_altar.visible = false
	add_child(_altar)
	var block := _box(Vector3(2.2, ALTAR_TOP - 0.02, 1.25), Color.GRAY, Props.speckle(Color(0.46, 0.46, 0.5), Color(0.3, 0.31, 0.35), 5.0, 45.0))
	block.position = Vector3(0, (ALTAR_TOP - 0.02) / 2.0, 0)
	_altar.add_child(block)
	for i: int in 2:
		var x: float = -ALTAR_SLOT_X if i == 0 else ALTAR_SLOT_X
		var slab := _box(Vector3(Card3D.WIDTH + 0.12, 0.02, Card3D.LENGTH + 0.12), Color(0.55, 0.2, 0.15) if i == 0 else Color(0.6, 0.55, 0.3))
		slab.position = Vector3(x, ALTAR_TOP - 0.01, 0)
		_altar.add_child(slab)
	var arrow := Label3D.new()
	arrow.text = "→"
	arrow.font_size = 96
	arrow.pixel_size = 0.004
	arrow.rotation_degrees = Vector3(-90, 0, 0)
	arrow.position = Vector3(0, ALTAR_TOP + 0.01, -0.12)
	arrow.modulate = Color(0.95, 0.85, 0.5)
	_altar.add_child(arrow)
	_graft_button = TableButton.new("Greffer", Vector2(0.42, 0.24), Color(0.72, 0.2, 0.14))
	_graft_button.position = Vector3(0, ALTAR_TOP - 0.02, 0.3)
	_graft_button.pressed.connect(_on_graft_requested)
	_altar.add_child(_graft_button)


## Coffre en bois avec un couvercle articulé à l'arrière (caché hors des événements).
func _build_chest() -> void:
	_chest = ChestModel.new()
	_chest.position = CHEST_POS
	_chest.visible = false
	add_child(_chest)
	_chest_lid = (_chest as ChestModel).lid


func _box(size: Vector3, color: Color, material: Material = null) -> MeshInstance3D:
	if material == null:
		material = Props.plain(color)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance


# --- Surcouche 2D --------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.theme = Style.theme()
	# Bords de l'écran assombris, comme une vieille photo.
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mood := ShaderMaterial.new()
	mood.shader = preload("res://art/shaders/mood.gdshader")
	vignette.material = mood
	root.add_child(vignette)

	# Contour noir : le texte reste lisible devant l'auvent de la boutique.
	_subtitle_label = Label.new()
	_subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_label.offset_left = -400
	_subtitle_label.offset_right = 400
	_subtitle_label.offset_bottom = -22
	_subtitle_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_subtitle_label)
	_subtitle_label.add_theme_constant_override("outline_size", 8)
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03))

	_look_button = Button.new()
	_look_button.focus_mode = Control.FOCUS_NONE
	_look_button.add_theme_font_size_override("font_size", 16)
	_look_button.modulate.a = 0.85
	_look_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_look_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_look_button.offset_top = 12
	_look_button.offset_right = -108
	_look_button.offset_left = -330
	_look_button.pressed.connect(func() -> void:
		if _looking or _can_look():
			_look(not _looking))
	root.add_child(_look_button)
	_deck_button = Button.new()
	_deck_button.text = "Voir mon deck (D)"
	_deck_button.focus_mode = Control.FOCUS_NONE
	_deck_button.add_theme_font_size_override("font_size", 16)
	_deck_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_deck_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_deck_button.offset_top = 50
	_deck_button.offset_right = -20
	_deck_button.offset_left = -180
	_deck_button.pressed.connect(_toggle_deck)
	root.add_child(_deck_button)

	# Écran noir entre deux zones : au-dessus de tout, il bloque aussi les clics.
	_transition = ColorRect.new()
	_transition.color = Color.BLACK
	_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition.z_index = 200
	_transition.visible = false
	_rewind_film = ColorRect.new()
	_rewind_film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rewind_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewind_film.z_index = 190
	_rewind_film.visible = false
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/shaders/rewind.gdshader")
	_rewind_film.material = film
	root.add_child(_rewind_film)
	root.add_child(_transition)
	_name_plate = NamePlate.new()
	root.add_child(_name_plate)
	_transition.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and _walk != null and _walk.is_valid():
			_walk.set_speed_scale(3.0))

	_upgrade_choice = UpgradeChoice.new()
	_upgrade_choice.selection_changed.connect(_update_bench_card)

	_altar_choice = AltarChoice.new()
	_altar_choice.selection_changed.connect(_update_altar_cards)

	_creation_choice = CreationChoice.new()
	_creation_choice.selection_changed.connect(_update_forge)

	_shortcut_panel = PaperPanel.new(40.0)
	_shortcut_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_shortcut_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shortcut_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shortcut_panel.offset_bottom = -24
	_shortcut_panel.visible = false
	root.add_child(_shortcut_panel)
	var shortcut_box := VBoxContainer.new()
	shortcut_box.add_theme_constant_override("separation", 6)
	_shortcut_panel.add_child(shortcut_box)
	shortcut_box.add_child(Style.ink_label("Suivre l'hermine ?", 24))
	Style.ornament(shortcut_box)
	Style.menu_button(shortcut_box, "Oui, le raccourci", _on_shortcut_chosen.bind(true))
	Style.menu_button(shortcut_box, "Non, je recommence la pièce", _on_shortcut_chosen.bind(false)).custom_minimum_size.x = 380

	_shop = ShopChoice.new()
	_shop.changed.connect(_refresh_shop)

	_dialogue = DialoguePanel.new()
	_dialogue.visible = false
	_dialogue.line_shown.connect(_on_dialogue_line)
	_dialogue.finished.connect(_on_dialogue_finished)
	root.add_child(_dialogue)
	_credits = Credits.new()
	_credits.z_index = 210
	_credits.finished.connect(func() -> void:
		if not instant:
			_pause.go_to_title())
	root.add_child(_credits)
