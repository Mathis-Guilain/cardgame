class_name CombatLog
extends RefCounted
## Journal du combat : écoute les signaux du moteur et en fait des phrases.
## Partagé par toutes les interfaces.

signal changed()

const MAX_LINES: int = 14

var lines: Array[String] = []


## Référence « faible » au combat : le journal ne doit pas l'empêcher d'être libéré
## (les signaux du combat gardent déjà le journal en vie, sinon on ferait une boucle).
var _combat_ref: WeakRef

## Dernier objet tombé du ciel (boss).
var _falling: CardInstance


func _init(combat: Combat) -> void:
	_combat_ref = weakref(combat)
	var board: Board = combat.board
	combat.turn_started.connect(func(turn: int) -> void: add("— Tour %d —" % turn))
	combat.combat_ended.connect(_on_combat_ended)
	combat.obstacle_announced.connect(func(side: int, lane: int) -> void:
		add("Une ombre grandit… (%s, couloir %d)" % [side_name(side), lane + 1]))
	combat.obstacle_falling.connect(func(_side: int, lane: int, obstacle: CardInstance) -> void:
		_falling = obstacle
		if obstacle != null:
			add("%s tombe du ciel ! (couloir %d)" % [obstacle.data.display_name, lane + 1]))
	board.card_placed.connect(func(side: int, lane: int, card: CardInstance) -> void:
		if card == _falling:
			return  # déjà annoncé : personne ne l'a posé
		add("%s pose %s (couloir %d)" % [side_name(side), card.data.display_name, lane + 1]))
	board.card_attacked.connect(func(_side: int, _lane: int, attacker: CardInstance, target: CardInstance, damage: int) -> void:
		add("%s frappe %s : −%d PV" % [attacker.data.display_name, target.data.display_name, damage]))
	board.direct_damage.connect(_on_direct_damage)
	board.attack_redirected.connect(func(_side: int, _from: int, shield_lane: int) -> void:
		add("Bouclier humain ! L'attaque part vers le couloir %d" % (shield_lane + 1)))
	board.card_died.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		add("%s meurt" % card.data.display_name))
	board.card_healed.connect(func(_side: int, _lane: int, card: CardInstance, amount: int) -> void:
		add("%s est soigné(e) : +%d PV" % [card.data.display_name, amount]))
	board.attack_raised.connect(func(_side: int, _lane: int, card: CardInstance, amount: int) -> void:
		add("%s s'énerve : +%d attaque" % [card.data.display_name, amount]))
	board.card_grown.connect(func(_side: int, _lane: int, card: CardInstance, amount: int) -> void:
		add("%s pousse : +%d PV" % [card.data.display_name, amount]))
	board.struck_back.connect(func(_side: int, _lane: int, card: CardInstance, attacker: CardInstance, amount: int) -> void:
		add("%s se venge sur %s : −%d PV" % [card.data.display_name, attacker.data.display_name, amount]))
	board.card_called.connect(func(side: int, _lane: int, caller: CardInstance, newcomer: CardInstance) -> void:
		add("%s pleurniche : %s arrive %s" % [caller.data.display_name, newcomer.data.display_name, "dans ta main" if side == Board.Side.PLAYER else "bientôt"]))
	board.card_frozen.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		add("%s est gelé(e)" % card.data.display_name))
	combat.rule_started.connect(func(rule: int) -> void: add("La maison se souvient : %s" % RuleWheel.NAMES[rule]))
	combat.rule_announced.connect(func(rule: int) -> void: add("Au prochain tour, la règle change : %s" % RuleWheel.NAMES[rule]))
	combat.mercy_changed.connect(func(calm: int) -> void:
		add("La carte de l'enfant a été touchée" if calm == 0 else "La carte de l'enfant n'a pas été touchée (%d de suite)" % calm))
	combat.disc_announced.connect(func() -> void: add("Le disque tourne au prochain tour : tout glisse d'un couloir vers la droite"))
	combat.board.lanes_turned.connect(func(_moves: Array[Dictionary]) -> void: add("Le disque tourne : toutes les cartes changent de couloir"))
	combat.echo_announced.connect(func(lanes: Array[int]) -> void:
		for lane: int in lanes:
			add("Le couloir %d résonne : ses cartes attaquent deux fois" % (lane + 1)))
	combat.frost_announced.connect(func(side: int, lane: int) -> void:
		add("Du givre apparaît… (%s, couloir %d)" % [side_name(side), lane + 1]))
	board.card_hatched.connect(func(_side: int, _lane: int, egg: CardInstance, chick: CardInstance) -> void:
		add("%s éclôt : voilà %s !" % [egg.data.display_name, chick.data.display_name]))
	board.card_moved.connect(func(_side: int, _from: int, to_lane: int, card: CardInstance) -> void:
		add("%s se déplace au couloir %d" % [card.data.display_name, to_lane + 1]))
	board.card_revived.connect(func(_side: int, _lane: int, card: CardInstance) -> void:
		add("%s se recoud et revient !" % card.data.display_name))


func _on_combat_ended(outcome: int) -> void:
	# Les bonbons sont annoncés par l'interface : le bonus de zone n'est pas connu ici.
	if outcome == Balance.Outcome.PLAYER_WON:
		add("VICTOIRE !")
	else:
		add("Défaite…")


func _on_direct_damage(side: int, lane: int, amount: int) -> void:
	var combat: Combat = _combat_ref.get_ref() as Combat
	var attacker: CardInstance = combat.board.get_card(side, lane) if combat != null else null
	var attacker_name: String = attacker.data.display_name if attacker != null else "?"
	add("%s : %d dans la balance (%s)" % [attacker_name, amount, side_name(side)])


func add(line: String) -> void:
	lines.append(line)
	while lines.size() > MAX_LINES:
		lines.pop_front()
	changed.emit()


func text() -> String:
	return "\n".join(lines)


static func side_name(side: int) -> String:
	return "Toi" if side == Board.Side.PLAYER else "Ennemi"
