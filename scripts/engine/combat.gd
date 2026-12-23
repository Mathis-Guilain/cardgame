class_name Combat
extends RefCounted
## Un combat complet : plateau, balance, cartes du joueur, suite de cartes de l'ennemi.
##
## Déroulé (GAME_DESIGN.md, section 2) :
##   start()             → main de départ + setup de l'ennemi (tour 0), puis tour 1
##   phase DRAW          → draw_turn() : le joueur pioche 1 carte du deck + 1 Ordure
##   phase PLAY          → le joueur pose autant de cartes qu'il peut payer : play_card(...)
##                         (ou défausse sa main contre un sacrifice, sauf au tour 1)
##   end_turn()          → 2. le joueur attaque  3. vérification de la balance
##                         4. l'ennemi pose      5. l'ennemi attaque  6. vérification
##                         puis tour suivant, phase DRAW
## Dès qu'un camp atteint ±7 lors d'une vérification, le combat passe en phase ENDED.
##
## Le moteur ne fait qu'émettre des signaux ; l'affichage les écoute.

signal phase_changed(phase: int)
signal turn_started(turn: int)
signal card_played(card: CardInstance, lane: int, sacrificed: Array[CardInstance])
signal combat_ended(outcome: int)
## Début d'un moment de la fin du tour (pour que l'affichage puisse l'annoncer).
signal step_started(step: int)
## L'ombre d'un objet apparaît sur une case : il tombera au tour suivant.
signal obstacle_announced(side: int, lane: int)
## L'objet annoncé arrive (juste avant qu'il écrase la carte de la case).
## `obstacle` est null si la case a déjà un obstacle : rien ne tombe.
signal obstacle_falling(side: int, lane: int, obstacle: CardInstance)

## Le givre apparaît sur une case : la carte qui s'y trouvera à la fin du tour du joueur gèlera.
signal frost_announced(side: int, lane: int)
## Le givre prend sur la case (`card` est null si elle est vide : il ne se passe rien).
signal frost_settled(side: int, lane: int, card: CardInstance)

## Écho : ces couloirs résonnent pendant tout le tour (leurs cartes attaquent deux fois).
signal echo_announced(lanes: Array[int])

## Disque tournant (zone 6) : au prochain tour, toutes les cartes glisseront d'un couloir.
signal disc_announced()

## Boss final : la règle d'une zone commence, ou commencera au prochain tour (ZoneRule).
signal rule_started(rule: int)
signal rule_announced(rule: int)

## Fin d'un tour face à la carte de l'enfant : `calm` = tours de suite sans l'avoir touchée.
signal mercy_changed(calm: int)

enum Phase { NOT_STARTED, DRAW, PLAY, ENDED }
enum Step { PLAYER_ATTACK, ENEMY_TURN }

## Les règles des zones 2 à 6, dans l'ordre où le boss final les fait tourner.
enum ZoneRule { NONE = -1, OBSTACLES, FERTILE, FROST, ECHO, DISC }
const RULE_COUNT: int = 5

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY

## Terre fertile : PV gagnés par tour, et au plus.
const GROWTH: int = 1
const GROWTH_CAP: int = 3

## Boss final : cases fertiles par camp, cases givrées et couloirs en écho (comme dans les zones).
const RULE_FERTILE_CELLS: int = 2
const RULE_FROST_CELLS: int = 1
const RULE_ECHO_LANES: int = 1

var board: Board = Board.new()
var player_cards: CombatDeck

## Numéro du tour en cours, à partir de 1.
var turn: int = 1
var phase: int = Phase.NOT_STARTED

## Résultat final (Balance.Outcome), NONE tant que le combat continue.
var outcome: int = Balance.Outcome.NONE

## Obstacle posé au début du combat dans un couloir libre côté ennemi, au hasard
## (zone 2, « Établi encombré » : la Boîte à outils). Null = pas d'obstacle.
var start_obstacle: CardData = null

## Terre fertile (zone 3) : nombre de cases fertiles par camp, puis les couloirs tirés au
## hasard au début du combat : { camp : [couloirs] }.
var fertile_cells: int = 0
var fertile_lanes: Dictionary = { P: [] as Array[int], E: [] as Array[int] }

## Givre (zone 4) : nombre de cases givrées par tour, au hasard parmi les 8. Contre le
## bonhomme de neige, c'est EnemyPlan.frost_per_side cases dans CHAQUE camp.
var frost_cells: int = 0
## Cases givrées ce tour-ci : [{ side, lane }].
var frost: Array[Dictionary] = []

## Écho (zone 5) : nombre de couloirs qui résonnent à chaque tour, au hasard (Board.echoes).
## Contre le grand miroir, c'est EnemyPlan.echo_lanes.
var echo_lanes: int = 0

## Disque tournant (zone 6) : il tourne au début des tours multiples de ce nombre (0 : jamais).
## Contre la platine géante, c'est EnemyPlan.disc_every.
var disc_every: int = 0

## Cartes que le joueur n'a pas gardées après le mini-boss précédent : l'ennemi les joue
## corrompues (EnemyPlacement.left_behind).
var left_behind: Array[CardData] = []
var _left_behind_used: int = 0
## Vrai : chacune ne sert qu'une fois, puis l'adversaire joue la carte prévue (zone 7).
var left_behind_once: bool = false

## Carte de l'enfant : tours de suite sans qu'elle perde de PV, et vrai si on l'a épargnée.
var calm_turns: int = 0
var spared: bool = false
var _child: CardInstance
var _child_health: int = 0

## Case visée par le prochain objet qui tombe : { side, lane }, vide si aucun.
var announced_fall: Dictionary = {}

## Cartes ennemies prévues mais pas encore posées (couloir occupé), dans l'ordre.
var _pending_enemy: Array[EnemyPlacement] = []
## Petites cartes appelées à l'aide par l'adversaire (Pleurnichard), pas encore posées.
var _called_enemy: Array[CardInstance] = []
var _enemy_plan: EnemyPlan
## Deck du joueur pour ce combat (le vieux monsieur en copie des cartes).
var _player_deck: DeckData


func _init(deck: DeckData, trash_card: CardData, rng: RandomNumberGenerator = null, enemy_plan: EnemyPlan = null) -> void:
	var combat_rng: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	player_cards = CombatDeck.new(deck, trash_card, combat_rng)
	_player_deck = deck
	board.rng = combat_rng
	_enemy_plan = enemy_plan if enemy_plan != null else EnemyPlan.new()
	if _enemy_plan.scripted_turns > 0 or _enemy_plan.mercy_turns > 0:
		board.balance.limit = Balance.WIN_GAP - 1
		board.balance.limits_player_only = _enemy_plan.scripted_turns > 0
	board.only_lane = _enemy_plan.only_lane
	board.card_died.connect(_on_card_died)
	board.card_revived.connect(_on_card_revived)
	board.card_called.connect(_on_card_called)


## Lance le combat : main de départ, setup de l'ennemi, début du tour 1.
func start() -> void:
	if phase != Phase.NOT_STARTED:
		return
	player_cards.draw_starting_hand()
	_pick_fertile_lanes()
	_enemy_places_cards(0)
	if start_obstacle != null:
		place_obstacle(E, start_obstacle)
	if _enemy_plan.mercy_turns > 0:
		_child = board.cards_of(E)[0]
		_child_health = _child.health
	turn = 1
	turn_started.emit(turn)
	_start_turn_rules()
	_set_phase(Phase.DRAW)


## Pioche du tour : 1 carte du deck (s'il en reste) ET 1 Ordure, puis phase de pose.
## Renvoie les cartes piochées, ou un tableau vide si ce n'est pas le moment.
func draw_turn() -> Array[CardInstance]:
	var drawn: Array[CardInstance] = []
	if phase != Phase.DRAW:
		return drawn
	var from_deck: CardInstance = player_cards.draw_from_deck()
	if from_deck != null:
		drawn.append(from_deck)
	drawn.append(player_cards.draw_trash())
	_set_phase(Phase.PLAY)
	return drawn


## Vrai si la carte peut être posée dans `lane` en sacrifiant les cartes des couloirs `sacrifice_lanes`.
func can_play_card(card: CardInstance, lane: int, sacrifice_lanes: Array[int] = []) -> bool:
	if phase != Phase.PLAY or card == null or not player_cards.hand.has(card):
		return false
	if not Board.is_valid_lane(lane):
		return false
	if sacrifice_lanes.size() != card.data.sacrifice_cost:
		return false
	var seen: Array[int] = []
	for sacrifice_lane: int in sacrifice_lanes:
		if seen.has(sacrifice_lane) or not can_sacrifice_at(sacrifice_lane):
			return false
		seen.append(sacrifice_lane)
	# Le couloir doit être libre, ou libéré par un des sacrifices.
	return board.is_lane_free(P, lane) or sacrifice_lanes.has(lane)


## Pose une carte de la main, après avoir sacrifié les cartes des couloirs `sacrifice_lanes`.
## Renvoie false (et ne fait rien) si c'est interdit.
func play_card(card: CardInstance, lane: int, sacrifice_lanes: Array[int] = []) -> bool:
	if not can_play_card(card, lane, sacrifice_lanes):
		return false
	var sacrificed: Array[CardInstance] = []
	for sacrifice_lane: int in sacrifice_lanes:
		var victim: CardInstance = board.remove_card(P, sacrifice_lane)
		player_cards.discard(victim)
		sacrificed.append(victim)
	player_cards.take_from_hand(card)
	board.place_card(P, lane, card)
	card_played.emit(card, lane, sacrificed)
	return true


## Vrai si le joueur peut utiliser cet objet maintenant (pendant son tour), sur cette
## case si l'objet se vise.
func can_use_item(item: ItemData, side: int = -1, lane: int = -1) -> bool:
	if phase != Phase.DRAW and phase != Phase.PLAY:
		return false
	var effect: Item = Item.create(item)
	if effect == null:
		return false
	return not effect.needs_target() or effect.can_target(self, side, lane)


## Utilise un objet. L'appelant le retire ensuite de la réserve du joueur (ZoneRun).
func use_item(item: ItemData, side: int = -1, lane: int = -1) -> bool:
	if not can_use_item(item, side, lane):
		return false
	Item.create(item).use(self, side, lane)
	return true


## Termine la phase de pose du joueur et joue la fin du tour (phases 2 à 6).
## Renvoie false si ce n'est pas le moment (il faut d'abord piocher).
func end_turn() -> bool:
	if phase != Phase.PLAY:
		return false
	_settle_frost()
	# 2-3. Le joueur attaque, puis vérification.
	step_started.emit(Step.PLAYER_ATTACK)
	board.resolve_attacks(P)
	if _check_end():
		return true
	# 4-6. L'ennemi pose, attaque, puis vérification.
	step_started.emit(Step.ENEMY_TURN)
	_enemy_places_cards(turn)
	board.resolve_attacks(E)
	if _check_end(true):
		return true
	turn += 1
	board.start_turn(P)
	board.new_turn()
	board.revive_pending()
	_grow_cards()
	turn_started.emit(turn)
	_start_turn_rules()
	_set_phase(Phase.DRAW)
	return true


## Tout ce que la zone (ou le boss) fait au début d'un tour.
func _start_turn_rules() -> void:
	_change_rule()
	_update_falling_obstacle()
	_announce_frost()
	_announce_echo()
	_update_disc()


## Vrai s'il y a dans ce couloir du joueur une carte qu'on a le droit de sacrifier
## (l'hermine ne se sacrifie jamais).
func can_sacrifice_at(lane: int) -> bool:
	var card: CardInstance = board.get_card(P, lane)
	return card != null and card.data.can_be_sacrificed


## Nombre de cartes du joueur qu'il a le droit de sacrifier en ce moment.
func sacrificable_count() -> int:
	var count: int = 0
	for lane: int in Board.LANE_COUNT:
		if can_sacrifice_at(lane):
			count += 1
	return count


## Monnaie gagnée par le joueur : écart final − 7, plus les bonus de sigils (Radin)
## des cartes encore sur son terrain. 0 s'il n'a pas gagné.
func money_earned() -> int:
	if outcome != Balance.Outcome.PLAYER_WON:
		return 0
	var total: int = board.balance.money_earned()
	for card: CardInstance in board.cards_of(P):
		for sigil: Sigil in card.sigils:
			total += sigil.bonus_money()
	return total


## Pose les cartes ennemies prévues jusqu'au tour `for_turn` inclus.
## Une carte dont le couloir est occupé attend un tour où il sera libre.
func _enemy_places_cards(for_turn: int) -> void:
	for placement: EnemyPlacement in _enemy_plan.placements:
		if placement.turn != for_turn:
			continue
		if placement.strange_copy:
			var strange: CardData = StrangeCards.pick(_player_deck, board.rng)
			if strange != null:
				strange.attack += _enemy_plan.strange_power
				strange.health += _enemy_plan.strange_power
				_pending_enemy.append(EnemyPlan.new().add(placement.turn, placement.lane, strange).placements[0])
		elif placement.card != null and (placement.corrupted or placement.left_behind):
			var model: CardData = placement.card
			if placement.left_behind and not left_behind.is_empty() and not (left_behind_once and _left_behind_used >= left_behind.size()):
				model = left_behind[_left_behind_used % left_behind.size()]
				_left_behind_used += 1
			var corrupted: CardData = StrangeCards.corrupt(model)
			_pending_enemy.append(EnemyPlan.new().add(placement.turn, placement.lane, corrupted).placements[0])
		elif placement.card != null and placement.disguise != null:
			var disguised: CardData = placement.card.duplicate() as CardData
			disguised.original = placement.disguise
			_pending_enemy.append(EnemyPlan.new().add(placement.turn, placement.lane, disguised).placements[0])
		elif placement.card != null:
			_pending_enemy.append(placement)
	var still_waiting: Array[EnemyPlacement] = []
	for placement: EnemyPlacement in _pending_enemy:
		if not board.place_card(E, placement.lane, CardInstance.new(placement.card)):
			still_waiting.append(placement)
	_pending_enemy = still_waiting
	_place_called_cards()


## Les petites cartes appelées à l'aide prennent les couloirs restés libres, au hasard.
func _place_called_cards() -> void:
	while not _called_enemy.is_empty():
		var free: Array[int] = []
		for lane: int in Board.LANE_COUNT:
			if board.is_lane_free(E, lane):
				free.append(lane)
		if free.is_empty():
			return  # elles attendent
		board.place_card(E, free[board.rng.randi_range(0, free.size() - 1)], _called_enemy.pop_front())


# --- Règles tournantes (boss final) ------------------------------------------------

## La règle en cours au tour `at_turn` (ZoneRule.NONE si ce combat n'en fait pas tourner).
func rule_at(at_turn: int) -> int:
	if _enemy_plan.rules_every <= 0 or at_turn < 1:
		return ZoneRule.NONE
	@warning_ignore("integer_division")
	return ((at_turn - 1) / _enemy_plan.rules_every) % RULE_COUNT


func current_rule() -> int:
	return rule_at(turn)


## Nombre de tours avant le changement de règle (1 = au prochain tour).
func turns_before_rule() -> int:
	return _enemy_plan.rules_every - (turn - 1) % _enemy_plan.rules_every if _enemy_plan.rules_every > 0 else 0


## Vrai si cette règle est là et le sera encore au prochain tour (elle peut annoncer la suite).
func _rule_goes_on(rule: int) -> bool:
	return current_rule() == rule and rule_at(turn + 1) == rule


## Début d'un tour : la règle change si c'est le moment, et la suivante est annoncée un tour avant.
func _change_rule() -> void:
	if _enemy_plan.rules_every <= 0:
		return
	var rule: int = current_rule()
	if rule_at(turn - 1) != rule:
		fertile_cells = RULE_FERTILE_CELLS if rule == ZoneRule.FERTILE else 0
		frost_cells = RULE_FROST_CELLS if rule == ZoneRule.FROST else 0
		echo_lanes = RULE_ECHO_LANES if rule == ZoneRule.ECHO else 0
		_pick_fertile_lanes()
		rule_started.emit(rule)
	if rule_at(turn + 1) != rule:
		rule_announced.emit(rule_at(turn + 1))


func is_fertile(side: int, lane: int) -> bool:
	return (fertile_lanes[side] as Array[int]).has(lane)


## Tire les cases fertiles des deux camps (toutes, contre la plante géante).
func _pick_fertile_lanes() -> void:
	var count: int = Board.LANE_COUNT if _enemy_plan.boss_growth > 0 else fertile_cells
	for side: int in [P, E]:
		var lanes: Array[int] = []
		var pool: Array = range(Board.LANE_COUNT)
		while lanes.size() < count and not pool.is_empty():
			lanes.append(pool.pop_at(board.rng.randi_range(0, pool.size() - 1)))
		lanes.sort()
		fertile_lanes[side] = lanes


## Début d'un tour (sauf le premier) : les cartes posées sur la terre fertile poussent.
func _grow_cards() -> void:
	for side: int in [P, E]:
		var boss: bool = side == E and _enemy_plan.boss_growth > 0
		for lane: int in fertile_lanes[side]:
			board.grow_card(side, lane, _enemy_plan.boss_growth if boss else GROWTH, _enemy_plan.growth_cap if boss else GROWTH_CAP)


func is_frosted(side: int, lane: int) -> bool:
	return frost.has({ "side": side, "lane": lane })


## Début d'un tour : tire les cases où le givre va prendre.
func _announce_frost() -> void:
	frost.clear()
	if _enemy_plan.frost_per_side > 0:
		for side: int in [P, E]:
			_draw_frost(range(side * Board.LANE_COUNT, (side + 1) * Board.LANE_COUNT), _enemy_plan.frost_per_side)
	else:
		_draw_frost(range(2 * Board.LANE_COUNT), frost_cells)


## Tire `count` cases différentes parmi `cells` (0 à 3 : le joueur, 4 à 7 : l'ennemi).
func _draw_frost(cells: Array, count: int) -> void:
	for i: int in mini(count, cells.size()):
		var cell: int = cells.pop_at(board.rng.randi_range(0, cells.size() - 1))
		@warning_ignore("integer_division")
		var spot: Dictionary = { "side": cell / Board.LANE_COUNT, "lane": cell % Board.LANE_COUNT }
		frost.append(spot)
		frost_announced.emit(spot["side"], spot["lane"])


## Fin du tour du joueur : les cartes posées sur le givre gèlent.
func _settle_frost() -> void:
	for spot: Dictionary in frost:
		var side: int = spot["side"]
		var lane: int = spot["lane"]
		frost_settled.emit(side, lane, board.get_card(side, lane))
		board.freeze_card(side, lane)
	frost.clear()


func is_echoing(lane: int) -> bool:
	return board.echoes.has(lane)


## Début d'un tour : tire les couloirs qui résonnent jusqu'au tour suivant.
func _announce_echo() -> void:
	board.echoes.clear()
	var count: int = _enemy_plan.echo_lanes if _enemy_plan.echo_lanes > 0 else echo_lanes
	var pool: Array = range(Board.LANE_COUNT)
	for i: int in mini(count, pool.size()):
		board.echoes.append(pool.pop_at(board.rng.randi_range(0, pool.size() - 1)))
	board.echoes.sort()
	if not board.echoes.is_empty():
		echo_announced.emit(board.echoes.duplicate())


## Tous les combien de tours le disque tourne dans ce combat (0 : jamais).
func disc_period() -> int:
	if _enemy_plan.rules_every > 0:
		return 1 if current_rule() == ZoneRule.DISC else 0
	return _enemy_plan.disc_every if _enemy_plan.disc_every > 0 else disc_every


## Vrai pendant le tour qui précède une rotation.
func is_disc_coming() -> bool:
	if _enemy_plan.rules_every > 0:
		return _rule_goes_on(ZoneRule.DISC)
	return disc_period() > 0 and (turn + 1) % disc_period() == 0


## Nombre de tours avant la prochaine rotation (1 = au prochain tour).
func turns_before_disc() -> int:
	if _enemy_plan.rules_every > 0:
		return 1 if is_disc_coming() else 0
	return disc_period() - turn % disc_period() if disc_period() > 0 else 0


## Début d'un tour : le disque tourne si c'est le moment, et on annonce la rotation suivante.
func _update_disc() -> void:
	if disc_period() == 0:
		return
	if _enemy_plan.rules_every > 0:
		if rule_at(turn - 1) == ZoneRule.DISC:  # pas au tour où la règle commence
			board.turn_disc()
	elif turn > 1 and turn % disc_period() == 0:
		board.turn_disc()
	if is_disc_coming():
		disc_announced.emit()


## Pose un obstacle dans un couloir libre de `side`, au hasard. Renvoie le couloir,
## ou -1 s'il n'y a aucune place.
func place_obstacle(side: int, obstacle: CardData) -> int:
	var free: Array[int] = []
	for lane: int in Board.LANE_COUNT:
		if board.is_lane_free(side, lane):
			free.append(lane)
	if free.is_empty():
		return -1
	var lane: int = free[board.rng.randi_range(0, free.size() - 1)]
	board.place_card(side, lane, CardInstance.new(obstacle))
	return lane


## Boss : fait tomber l'objet annoncé au tour d'avant, puis annonce le suivant si
## c'est le moment. La case est tirée au hasard parmi les 8, des deux côtés.
func _update_falling_obstacle() -> void:
	var obstacle: CardData = _enemy_plan.falling_obstacle
	if obstacle == null:
		return
	if not announced_fall.is_empty():
		var side: int = announced_fall["side"]
		var lane: int = announced_fall["lane"]
		announced_fall = {}
		var target: CardInstance = board.get_card(side, lane)
		if target != null and target.data == obstacle:
			obstacle_falling.emit(side, lane, null)
		else:
			var fallen := CardInstance.new(obstacle)
			obstacle_falling.emit(side, lane, fallen)
			board.crush_card(side, lane, fallen)
	var next_one: bool = _rule_goes_on(ZoneRule.OBSTACLES) if _enemy_plan.rules_every > 0 else (turn + 1) % _enemy_plan.falling_every == 0
	if next_one and _count_cards(obstacle) < _enemy_plan.max_obstacles:
		var cell: int = board.rng.randi_range(0, 2 * Board.LANE_COUNT - 1)
		@warning_ignore("integer_division")
		announced_fall = { "side": cell / Board.LANE_COUNT, "lane": cell % Board.LANE_COUNT }
		obstacle_announced.emit(announced_fall["side"], announced_fall["lane"])


## Nombre de cartes de ce modèle sur le plateau, des deux côtés.
func _count_cards(data: CardData) -> int:
	var count: int = 0
	for card: CardInstance in board.cards_of(P) + board.cards_of(E):
		if card.data == data:
			count += 1
	return count


## Vérification de la balance. Renvoie true si le combat est terminé.
## Un combat écrit d'avance (EnemyPlan.scripted_turns) est perdu d'avance : au plus tard à la
## fin de son dernier tour (`turn_over`), l'ennemi fait tomber la balance de son côté.
func _check_end(turn_over: bool = false) -> bool:
	if _enemy_plan.mercy_turns > 0:
		outcome = _check_child(turn_over)
	elif _enemy_plan.scripted_turns > 0:
		if turn_over and turn >= _enemy_plan.scripted_turns and board.balance.value > -Balance.WIN_GAP:
			board.balance.add_enemy_damage(board.balance.value + Balance.WIN_GAP)
		outcome = board.balance.check_outcome()
	else:
		outcome = board.balance.check_outcome()
	if outcome == Balance.Outcome.NONE:
		return false
	_set_phase(Phase.ENDED)
	combat_ended.emit(outcome)
	return true


## La carte de l'enfant : détruite, le combat finit aussitôt ; épargnée assez longtemps, il
## finit à la fin du tour. On ne peut pas perdre.
func _check_child(turn_over: bool) -> int:
	if _child.is_dead():
		return Balance.Outcome.PLAYER_WON
	if not turn_over:
		return Balance.Outcome.NONE
	calm_turns = 0 if _child.health < _child_health else calm_turns + 1
	_child_health = _child.health
	spared = calm_turns >= _enemy_plan.mercy_turns
	mercy_changed.emit(calm_turns)
	return Balance.Outcome.PLAYER_WON if spared else Balance.Outcome.NONE


## Outil de test (menu de debug) : le combat finit tout de suite. Contre la carte de l'enfant,
## « gagner » la libère et « perdre » l'épargne.
func force_end(player_wins: bool) -> void:
	if phase != Phase.DRAW and phase != Phase.PLAY:
		return
	if _enemy_plan.mercy_turns > 0:
		if player_wins:
			_child.health = 0
		else:
			_child_health = _child.health
			calm_turns = _enemy_plan.mercy_turns - 1
	elif player_wins:
		board.balance.add_player_damage(Balance.WIN_GAP - board.balance.value)
	else:
		board.balance.add_enemy_damage(board.balance.value + Balance.WIN_GAP)
	_check_end(true)


func _set_phase(new_phase: int) -> void:
	phase = new_phase
	phase_changed.emit(phase)


## Une carte du joueur qui revient en jeu (Rapiécée) quitte la défausse.
func _on_card_revived(side: int, _lane: int, card: CardInstance) -> void:
	if side == P:
		player_cards.discard_pile.erase(card)


func _on_card_died(side: int, _lane: int, card: CardInstance) -> void:
	if side == P:
		player_cards.discard(card)


func _on_card_called(side: int, _lane: int, _caller: CardInstance, newcomer: CardInstance) -> void:
	if side == P:
		player_cards.hand.append(newcomer)
	else:
		_called_enemy.append(newcomer)
