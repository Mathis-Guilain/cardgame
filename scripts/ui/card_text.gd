class_name CardText
extends RefCounted
## Textes affichés pour une carte (nom, stats, sigils, infobulle).
## Partagé par toutes les interfaces.


## Noms des sigils, séparés par des virgules.
static func sigil_names(data: CardData) -> String:
	var names: Array[String] = []
	for sigil_data: SigilData in data.sigils:
		if sigil_data != null:
			names.append(sigil_data.display_name)
	return ", ".join(names)


## Nom, stats et sigils sur quelques lignes (boutons des panneaux).
static func summary(card: CardData) -> String:
	var text: String = "%s\nATK %d   PV %d" % [card.display_name, card.attack, card.health]
	var sigils: String = sigil_names(card)
	if sigils != "":
		text += "\n" + sigils
	return text


## Coût lisible : « Gratuit » ou « Coût : 2 sacrifices ».
static func cost(data: CardData) -> String:
	var amount: int = data.sacrifice_cost
	if amount == 0:
		return "Gratuit"
	return "Coût : %d sacrifice%s" % [amount, "s" if amount > 1 else ""]


## États en cours : [Planqué] [Gelé].
static func states(card: CardInstance) -> String:
	var parts: Array[String] = []
	if card.hidden:
		parts.append("[Planqué]")
	if card.frozen_phases > 0:
		parts.append("[Gelé]")
	return " ".join(parts)


## Texte affiché au survol : chaque sigil avec son explication, et les états.
static func tooltip(card: CardInstance) -> String:
	var lines: Array[String] = [card.data.display_name]
	if card.data.sigils.is_empty():
		lines.append("Aucun sigil.")
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null:
			var grafted: String = " (greffé)" if card.data.grafted_sigils.has(sigil_data) else ""
			lines.append("• %s%s : %s" % [sigil_data.display_name, grafted, sigil_data.description])
	var bonus: Array[String] = []
	if card.data.attack_bonus > 0:
		bonus.append("+%d ATK" % card.data.attack_bonus)
	if card.data.health_bonus > 0:
		bonus.append("+%d PV" % card.data.health_bonus)
	if not bonus.is_empty():
		lines.append("Améliorée : %s" % ", ".join(bonus))
	if card.hidden:
		lines.append("[Planqué] ne tape pas et ne prend pas de dégâts ce tour-ci.")
	if card.frozen_phases > 0:
		lines.append("[Gelé] ne fera rien à son prochain tour.")
	if card.is_weak_copy:
		lines.append("[Version faible]")
	return "\n".join(lines)


## Petites notes écrites sur une carte soulevée : états et particularités.
static func notes(card: CardInstance) -> Array[String]:
	var lines: Array[String] = []
	if card.hidden:
		lines.append("[Planqué] intouchable ce tour-ci")
	if card.frozen_phases > 0:
		lines.append("[Gelé] ne fera rien à son prochain tour")
	var bonus: Array[String] = []
	if card.data.attack_bonus > 0:
		bonus.append("+%d ATK" % card.data.attack_bonus)
	if card.data.health_bonus > 0:
		bonus.append("+%d PV" % card.data.health_bonus)
	if not bonus.is_empty():
		lines.append("Améliorée : %s" % ", ".join(bonus))
	if card.is_summoned:
		lines.append("Carte invoquée")
	if card.data.is_created:
		lines.append("Créée par toi")
	return lines
