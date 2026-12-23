class_name Board
extends RefCounted
## Le plateau : 4 couloirs face à face, un côté joueur et un côté ennemi.
##
## Règles appliquées ici (GAME_DESIGN.md, sections 2 et 4) :
## - on ne peut pas poser une carte sur un couloir occupé ;
## - une carte attaque la carte en face dans son couloir ; sans carte en face,
##   ses dégâts vont dans la balance ;
## - si l'attaque tue la carte en face, les dégâts en trop vont dans la balance ;
## - les cartes d'un camp agissent de gauche à droite (couloir 0 → 3) ;
## - une attaque contre une carte Planqué est redirigée vers le Bouclier humain
##   le plus proche, ou va dans la balance s'il n'y en a pas (sauf Fouineur).
##
## Le comportement propre à chaque sigil est dans scripts/sigils/ ; le plateau
## se contente de les appeler aux bons moments.
## Le plateau ne décide pas QUAND attaquer : c'est le déroulé du tour (combat.gd).

## Camp d'une carte. Les fonctions prennent un `int` (valeur de Side) : GDScript
## confond sinon « Side » et « Board.Side » quand on appelle depuis un autre script.
enum Side { PLAYER, ENEMY }

signal card_placed(side: int, lane: int, card: CardInstance)
signal card_removed(side: int, lane: int, card: CardInstance)
signal card_moved(side: int, from_lane: int, to_lane: int, card: CardInstance)
signal card_attacked(side: int, lane: int, attacker: CardInstance, target: CardInstance, damage: int)
signal attack_redirected(side: int, from_lane: int, shield_lane: int)
signal card_healed(side: int, lane: int, card: CardInstance, amount: int)
signal attack_raised(side: int, lane: int, card: CardInstance, amount: int)
signal card_damaged(side: int, lane: int, card: CardInstance, amount: int)
## Une carte vient de se cacher (Planqué, `hidden` vrai) ou de se montrer (faux).
signal hidden_changed(side: int, lane: int, card: CardInstance, hidden: bool)
## Un soin part de la carte de `from_lane` vers celle de `to_lane` (juste avant card_healed).
signal heal_sent(side: int, from_lane: int, to_lane: int)
## La carte `caller` appelle une petite carte à l'aide (Pleurnichard). Le combat la donne
## à son camp : dans la main du joueur, ou au prochain tour de pose de l'adversaire.
signal card_called(side: int, lane: int, caller: CardInstance, newcomer: CardInstance)
## La carte vient de renvoyer un coup à son attaquant (Rancunier), juste avant les dégâts.
signal struck_back(side: int, lane: int, card: CardInstance, attacker: CardInstance, amount: int)
## La carte a poussé (terre fertile) : elle a gagné `amount` PV.
signal card_grown(side: int, lane: int, card: CardInstance, amount: int)
## Écho : la carte attaque une deuxième fois.
signal attack_echoed(side: int, lane: int, card: CardInstance)
## Le disque a tourné (zone 6) : [{ side, from, to, card }] pour chaque carte déplacée.
signal lanes_turned(moves: Array[Dictionary])
signal card_frozen(side: int, lane: int, card: CardInstance)
## Une carte gelée aurait dû agir : elle reste prise dans la glace, puis dégèle.
signal card_stuck(side: int, lane: int, card: CardInstance)
signal card_died(side: int, lane: int, card: CardInstance)
## Attrapeur : `catcher` a disparu et `target` a changé de camp ; elle est maintenant dans le
## couloir `lane` de `side`.
signal card_captured(side: int, lane: int, catcher: CardInstance, target: CardInstance)
## Une carte vient d'être créée pendant le combat (juste après son `card_placed`).
signal card_summoned(side: int, lane: int, card: CardInstance)
## L'œuf `egg` vient d'éclore (juste avant que `chick` prenne sa place).
signal card_hatched(side: int, lane: int, egg: CardInstance, chick: CardInstance)
signal card_revived(side: int, lane: int, card: CardInstance)
signal direct_damage(side: int, lane: int, amount: int)

## Couloir que vise l'attaque en cours (Incontrôlable, Bouclier humain… : pas toujours
## celui d'en face). À lire pendant `card_attacked` et `direct_damage`.
## Couloirs qui résonnent ce tour-ci (zone 5, « Écho ») : des deux côtés, leurs cartes
## attaquent deux fois.
var echoes: Array[int] = []
var target_lane: int = -1

const LANE_COUNT: int = 4

var balance: Balance = Balance.new()

## Hasard du plateau (Incontrôlable). Le combat y met son propre générateur.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Cartes mortes qui reviendront au début du tour suivant (Rapiécée).
## Chaque entrée : { side, lane, card }.
var _pending_revivals: Array[Dictionary] = []

## Un seul couloir sur le plateau (la carte de l'enfant) : on ne pose et on n'attaque que là, et
## rien ne touche l'adversaire. -1 = les 4 couloirs.
var only_lane: int = -1

## Une liste de LANE_COUNT cases par camp ; null = couloir vide.
var _lanes: Dictionary = {
	Side.PLAYER: [null, null, null, null],
	Side.ENEMY: [null, null, null, null],
}


static func opponent(side: int) -> int:
	return Side.ENEMY if side == Side.PLAYER else Side.PLAYER


static func is_valid_lane(lane: int) -> bool:
	return lane >= 0 and lane < LANE_COUNT


## La carte du couloir `lane` pour ce camp, ou null.
func get_card(side: int, lane: int) -> CardInstance:
	if not is_valid_lane(lane):
		return null
	return _lanes[side][lane]


func is_lane_free(side: int, lane: int) -> bool:
	return is_open_lane(lane) and get_card(side, lane) == null


## Faux pour un couloir retiré du plateau (voir `only_lane`).
func is_open_lane(lane: int) -> bool:
	return is_valid_lane(lane) and (only_lane == -1 or lane == only_lane)


## Couloir où se trouve cette carte, ou -1 si elle n'est pas sur le plateau.
func lane_of(side: int, card: CardInstance) -> int:
	return (_lanes[side] as Array).find(card)


## Pose une carte. Renvoie false (et ne fait rien) si le couloir est occupé ou invalide.
func place_card(side: int, lane: int, card: CardInstance) -> bool:
	if card == null or not is_lane_free(side, lane):
		return false
	_lanes[side][lane] = card
	card_placed.emit(side, lane, card)
	for sigil: Sigil in card.sigils:
		sigil.on_placed(self, card, side, lane)
	return true


## Pose une carte créée pendant le combat (Invocateur, Fils à papa) et prévient les
## sigils de son camp. Renvoie false si le couloir n'est pas libre.
func summon_card(side: int, lane: int, card: CardInstance) -> bool:
	card.is_token = true
	card.is_summoned = true
	if not place_card(side, lane, card):
		return false
	card_summoned.emit(side, lane, card)
	for ally: CardInstance in cards_of(side):
		var ally_lane: int = lane_of(side, ally)
		if ally == card or ally_lane == -1:
			continue
		for sigil: Sigil in ally.sigils:
			sigil.on_ally_summoned(self, ally, side, ally_lane, card)
	return true


## Éclosion : la carte disparaît (sans mourir) et une carte neuve, invoquée, la remplace.
func hatch_card(side: int, lane: int, data: CardData) -> void:
	var egg: CardInstance = get_card(side, lane)
	if egg == null or data == null:
		return
	var chick := CardInstance.new(data)
	_lanes[side][lane] = null
	card_hatched.emit(side, lane, egg, chick)
	summon_card(side, lane, chick)


## Attrapeur : la carte de `lane` disparaît, et celle d'en face prend sa place dans son camp
## jusqu'à la fin du combat. Impossible sur un couloir vide, une carte planquée ou un obstacle.
func capture_card(side: int, lane: int) -> bool:
	var catcher: CardInstance = get_card(side, lane)
	var target: CardInstance = get_card(opponent(side), lane)
	if catcher == null or target == null or target.hidden or not target.data.can_be_moved:
		return false
	_lanes[opponent(side)][lane] = null
	_lanes[side][lane] = target
	target.is_token = true  # elle ne rejoint ni la défausse ni le deck
	card_captured.emit(side, lane, catcher, target)
	return true


## Détruit la carte d'un couloir (objet Ciseaux) : elle meurt comme au combat.
func destroy_card(side: int, lane: int) -> bool:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return false
	_kill(side, lane, card)
	return true


## Pousse d'un couloir vers la droite la carte de `lane` et toutes celles qui la
## touchent. Renvoie false (et rien ne bouge) si le bord ou un obstacle bloque.
func push_right(side: int, lane: int) -> bool:
	var last: int = lane
	while get_card(side, last) != null:
		if not get_card(side, last).data.can_be_moved:
			return false
		last += 1
	if last == lane or not is_valid_lane(last):
		return false
	for from_lane: int in range(last - 1, lane - 1, -1):
		move_card(side, from_lane, from_lane + 1)
	return true


## Retire la carte d'un couloir (sacrifice, etc.) et la renvoie, ou null si vide.
func remove_card(side: int, lane: int) -> CardInstance:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return null
	_lanes[side][lane] = null
	card_removed.emit(side, lane, card)
	return card


## `newcomer` tombe sur ce couloir et prend la place de la carte qui s'y trouve : elle
## meurt. Ses sigils de mort se déclenchent quand la case est déjà prise.
func crush_card(side: int, lane: int, newcomer: CardInstance) -> void:
	var crushed: CardInstance = get_card(side, lane)
	if crushed != null:
		_lanes[side][lane] = null
		card_died.emit(side, lane, crushed)
	place_card(side, lane, newcomer)
	if crushed != null:
		for sigil: Sigil in crushed.sigils:
			sigil.on_death(self, crushed, side, lane)


## Déplace une carte vers un couloir libre du même camp. Renvoie false si impossible.
func move_card(side: int, from_lane: int, to_lane: int) -> bool:
	var card: CardInstance = get_card(side, from_lane)
	if card == null or not is_lane_free(side, to_lane):
		return false
	_lanes[side][from_lane] = null
	_lanes[side][to_lane] = card
	card_moved.emit(side, from_lane, to_lane, card)
	return true


## Le disque tourne : dans chaque camp, toutes les cartes glissent en même temps d'un
## couloir vers la droite, et celle du bout revient à gauche. Même un obstacle suit.
func turn_disc() -> void:
	var moves: Array[Dictionary] = []
	for side: int in _lanes:
		var row: Array = (_lanes[side] as Array).duplicate()
		for lane: int in LANE_COUNT:
			var to: int = (lane + 1) % LANE_COUNT
			_lanes[side][to] = row[lane]
			if row[lane] != null:
				moves.append({ "side": side, "from": lane, "to": to, "card": row[lane] })
	lanes_turned.emit(moves)


## Soigne la carte du couloir `lane` (sans dépasser ses PV maximum).
func heal_card(side: int, lane: int, amount: int, from_lane: int = -1) -> void:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return
	var healed: int = card.heal(amount)
	if healed > 0:
		if from_lane != -1:
			heal_sent.emit(side, from_lane, lane)
		card_healed.emit(side, lane, card, healed)


## Augmente l'attaque de la carte du couloir `lane` jusqu'à la fin du combat.
func raise_attack(side: int, lane: int, amount: int) -> void:
	var card: CardInstance = get_card(side, lane)
	if card == null or amount <= 0:
		return
	card.attack += amount
	attack_raised.emit(side, lane, card, amount)


## Cache la carte (Planqué), ou la montre.
func set_hidden(side: int, lane: int, card: CardInstance, hidden: bool) -> void:
	if card.hidden == hidden:
		return
	card.hidden = hidden
	hidden_changed.emit(side, lane, card, hidden)


## Pleurnichard : une petite carte vient aider ce camp. Elle disparaît après sa mort.
func call_card(side: int, lane: int, caller: CardInstance, data: CardData) -> void:
	var newcomer := CardInstance.new(data)
	newcomer.is_token = true
	card_called.emit(side, lane, caller, newcomer)


## Un nouveau tour commence pour `side` : prévient ses cartes, de gauche à droite.
func start_turn(side: int) -> void:
	for card: CardInstance in cards_of(side):
		for sigil: Sigil in card.sigils:
			sigil.on_turn_start(self, card, side, lane_of(side, card))


## Un nouveau tour commence : prévient les cartes des deux camps (Éclosion).
func new_turn() -> void:
	for side: int in [Side.PLAYER, Side.ENEMY]:
		for card: CardInstance in cards_of(side):
			for sigil: Sigil in card.sigils:
				if lane_of(side, card) != -1:
					sigil.on_new_turn(self, card, side, lane_of(side, card))


## Toutes les cartes posées par ce camp, de gauche à droite.
func cards_of(side: int) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for lane: int in LANE_COUNT:
		var card: CardInstance = get_card(side, lane)
		if card != null:
			result.append(card)
	return result


## Phase d'attaque de `side` : chaque carte agit puis attaque, de gauche à droite.
func resolve_attacks(side: int) -> void:
	# On fige la liste au départ : une carte qui se déplace (Crabe) n'agit qu'une fois,
	# et une carte invoquée pendant la phase (Fils à papa) attend la suivante.
	var acting: Array[CardInstance] = cards_of(side)
	for card: CardInstance in acting:
		var lane: int = lane_of(side, card)
		if lane != -1:
			for sigil: Sigil in card.sigils:
				sigil.on_attack_phase_start(self, card, side, lane)
	for card: CardInstance in acting:
		var lane: int = lane_of(side, card)
		if lane == -1:
			continue  # morte ou retirée entre-temps
		if card.frozen_phases > 0:
			card.frozen_phases -= 1  # gelée : elle n'agit pas cette fois
			card_stuck.emit(side, lane, card)
			continue
		for sigil: Sigil in card.sigils:
			sigil.on_activate(self, card, side, lane)
		if lane_of(side, card) == -1:
			continue
		if attack_of(side, lane) <= 0 or not card.can_attack():
			continue
		var echoing: bool = echoes.has(lane)
		_attack_from(side, lane, card)
		lane = lane_of(side, card)
		if echoing and lane != -1 and attack_of(side, lane) > 0:
			attack_echoed.emit(side, lane, card)
			_attack_from(side, lane, card)
			lane = lane_of(side, card)
		if lane == -1:
			continue  # morte pendant son attaque (Rancunier)
		for sigil: Sigil in card.sigils:
			sigil.after_attack(self, card, side, lane)
	for card: CardInstance in cards_of(opponent(side)):
		for sigil: Sigil in card.sigils:
			sigil.on_survived_attacks(self, card, opponent(side), lane_of(opponent(side), card))


## Attaque effective de la carte du couloir `lane` : la sienne + les bonus de ses voisines
## − les malus des cartes adverses proches. Jamais sous 0.
func attack_of(side: int, lane: int) -> int:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return 0
	var total: int = card.attack
	for neighbour_lane: int in [lane - 1, lane + 1]:
		var neighbour: CardInstance = get_card(side, neighbour_lane)
		if neighbour == null:
			continue
		for sigil: Sigil in neighbour.sigils:
			total += sigil.neighbour_attack_bonus()
	# Bonus des cartes invoquées (Parrain), où qu'il soit de son côté.
	if card.is_summoned:
		for ally: CardInstance in cards_of(side):
			if ally == card:
				continue
			for sigil: Sigil in ally.sigils:
				total += sigil.summoned_attack_bonus()
	# Malus des cartes adverses en face et en diagonale (Berceuse).
	for facing_lane: int in [lane - 1, lane, lane + 1]:
		var facing: CardInstance = get_card(opponent(side), facing_lane)
		if facing == null:
			continue
		for sigil: Sigil in facing.sigils:
			total -= sigil.opposing_attack_malus()
	return maxi(total, 0)


## Gèle la carte du couloir `lane` : elle n'agira pas pendant les `phases` prochaines phases de son camp.
func freeze_card(side: int, lane: int, phases: int = 1) -> void:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return
	card.frozen_phases = maxi(card.frozen_phases, phases)
	card_frozen.emit(side, lane, card)


## Inflige des dégâts hors attaque (ex. Rancunier). Ne déclenche pas les réactions
## aux attaques, mais une carte tuée meurt normalement. Les dégâts en trop sont perdus.
func deal_damage(side: int, lane: int, amount: int) -> void:
	var card: CardInstance = get_card(side, lane)
	if card == null or amount <= 0:
		return
	card.take_damage(amount)
	card_damaged.emit(side, lane, card, amount)
	if card.is_dead():
		_kill(side, lane, card)


## La carte du couloir `lane` renvoie `amount` dégâts à celle qui vient de la frapper.
func strike_back(side: int, lane: int, card: CardInstance, attacker_lane: int, amount: int) -> void:
	var attacker: CardInstance = get_card(opponent(side), attacker_lane)
	if attacker == null or amount <= 0:
		return
	struck_back.emit(side, lane, card, attacker, amount)
	deal_damage(opponent(side), attacker_lane, amount)


## Terre fertile : la carte gagne `amount` PV (elle peut dépasser ses PV de départ), sans
## jamais gagner plus de `cap` PV de cette façon. Rien ne pousse sur un obstacle.
func grow_card(side: int, lane: int, amount: int, cap: int) -> void:
	var card: CardInstance = get_card(side, lane)
	if card == null or not card.data.can_be_moved:
		return
	var gained: int = card.grow(amount, cap)
	if gained > 0:
		card_grown.emit(side, lane, card, gained)


## Prévoit le retour d'une carte morte dans son couloir au début du tour suivant.
func schedule_revival(side: int, lane: int, card: CardInstance) -> void:
	_pending_revivals.append({ "side": side, "lane": lane, "card": card })


## Fait revenir les cartes prévues, avec 1 PV, si leur couloir est libre.
## Appelé par le combat au début de chaque nouveau tour.
func revive_pending() -> void:
	var revivals: Array[Dictionary] = _pending_revivals
	_pending_revivals = []
	for revival: Dictionary in revivals:
		var side: int = revival["side"]
		var lane: int = revival["lane"]
		var card: CardInstance = revival["card"]
		if not is_lane_free(side, lane):
			continue  # couloir occupé : le retour est perdu
		card.health = 1
		card.frozen_phases = 0
		card.hidden = false
		card_revived.emit(side, lane, card)
		place_card(side, lane, card)


## Bouclier humain du camp `side` le plus proche du couloir `lane` (à égalité : à gauche).
## Un Bouclier planqué ne compte pas. Renvoie -1 s'il n'y en a pas.
func closest_human_shield(side: int, lane: int) -> int:
	var best: int = -1
	for other: int in LANE_COUNT:
		var card: CardInstance = get_card(side, other)
		if other == lane or card == null or card.hidden or not card.is_human_shield():
			continue
		if best == -1 or absi(other - lane) < absi(best - lane):
			best = other
	return best


func _attack_from(side: int, lane: int, attacker: CardInstance) -> void:
	var damage: int = attack_of(side, lane)
	var aim_lane: int = lane
	if not attacker.attacks_through():
		for sigil: Sigil in attacker.sigils:
			aim_lane = sigil.choose_target_lane(self, attacker, side, aim_lane)
	# Attaque double : plusieurs attaques complètes au lieu d'une, de gauche à droite.
	var aims: Array[int] = [aim_lane]
	for sigil: Sigil in attacker.sigils:
		var split: Array[int] = sigil.split_lanes(aim_lane)
		if not split.is_empty():
			aims = split
	if only_lane != -1:
		aims = [only_lane]
	for aim: int in aims:
		if lane_of(side, attacker) == -1:
			return  # morte pendant sa première attaque (Rancunier)
		_attack_lane(side, lane, attacker, aim, damage)


## Une attaque complète vers le couloir `aim_lane`.
func _attack_lane(side: int, lane: int, attacker: CardInstance, aim_lane: int, damage: int) -> void:
	target_lane = aim_lane
	if attacker.attacks_through():
		_damage_balance(side, lane, damage)  # Fantôme : traverse tout
		return
	_strike(side, lane, attacker, aim_lane, damage)
	# Frappes secondaires (Tourbillon), seulement si l'attaquant a survécu.
	for sigil: Sigil in attacker.sigils:
		for extra_lane: int in sigil.extra_target_lanes(aim_lane):
			if lane_of(side, attacker) == -1:
				return
			_strike_card_only(side, lane, attacker, extra_lane, damage)


## Attaque principale vers le couloir `target_lane` du camp adverse :
## Planqué / Bouclier humain, balance si vide, dégâts en trop dans la balance.
func _strike(side: int, lane: int, attacker: CardInstance, aimed_lane: int, damage: int) -> void:
	target_lane = aimed_lane
	var defender_side: int = opponent(side)
	var target: CardInstance = get_card(defender_side, aimed_lane)

	if target != null and target.hidden and not attacker.ignores_hidden():
		var shield_lane: int = closest_human_shield(defender_side, aimed_lane)
		if shield_lane == -1:
			_damage_balance(side, lane, damage)
			return
		aimed_lane = shield_lane
		target_lane = shield_lane
		target = get_card(defender_side, aimed_lane)
		attack_redirected.emit(side, lane, aimed_lane)

	if target == null:
		_damage_balance(side, lane, damage)
		return

	var overflow: int = target.take_damage(damage)
	card_attacked.emit(side, lane, attacker, target, damage)
	if target.is_dead():
		_kill(defender_side, aimed_lane, target)
		if overflow > 0:
			_damage_balance(side, lane, overflow)
	for sigil: Sigil in target.sigils:
		sigil.on_hit_by_attack(self, target, defender_side, aimed_lane, attacker, lane, damage)
	_after_strike(side, attacker, target)


## Frappe secondaire : ne touche qu'une carte visible. Couloir vide ou carte Planqué
## (sauf Fouineur) : rien. Pas de dégâts en trop dans la balance.
func _strike_card_only(side: int, lane: int, attacker: CardInstance, aimed_lane: int, damage: int) -> void:
	target_lane = aimed_lane
	var defender_side: int = opponent(side)
	var target: CardInstance = get_card(defender_side, aimed_lane)
	if target == null or (target.hidden and not attacker.ignores_hidden()):
		return
	target.take_damage(damage)
	card_attacked.emit(side, lane, attacker, target, damage)
	if target.is_dead():
		_kill(defender_side, aimed_lane, target)
	for sigil: Sigil in target.sigils:
		sigil.on_hit_by_attack(self, target, defender_side, aimed_lane, attacker, lane, damage)
	_after_strike(side, attacker, target)


## Sigils de l'attaquant après avoir touché une carte (Bagarreur), s'il a survécu.
func _after_strike(side: int, attacker: CardInstance, target: CardInstance) -> void:
	var lane: int = lane_of(side, attacker)
	if lane == -1:
		return
	for sigil: Sigil in attacker.sigils:
		sigil.on_struck_card(self, attacker, side, lane, target)


## Retire une carte morte, prévient l'affichage, puis déclenche ses sigils de mort.
func _kill(side: int, lane: int, card: CardInstance) -> void:
	_lanes[side][lane] = null
	card_died.emit(side, lane, card)
	for sigil: Sigil in card.sigils:
		sigil.on_death(self, card, side, lane)


func _damage_balance(side: int, lane: int, amount: int) -> void:
	if only_lane != -1:
		return  # il n'y a que la carte en face, pas d'adversaire à toucher
	if side == Side.PLAYER:
		balance.add_player_damage(amount)
	else:
		balance.add_enemy_damage(amount)
	direct_damage.emit(side, lane, amount)
