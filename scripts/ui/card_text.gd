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


## Coût lisible : « Gratuit » ou « Coût : 2 sacrifices ».
static func cost(data: CardData) -> String:
	var amount: int = data.sacrifice_cost
	if amount == 0:
		return "Gratuit"
	return "Coût : %d sacrifice%s" % [amount, "s" if amount > 1 else ""]


## États en cours : [Planqué] [Gelé] [Version faible].
static func states(card: CardInstance) -> String:
	var parts: Array[String] = []
	if card.hidden:
		parts.append("[Planqué]")
	if card.frozen_phases > 0:
		parts.append("[Gelé]")
	if card.is_weak_copy:
		parts.append("[Version faible]")
	return " ".join(parts)


## Texte affiché au survol : chaque sigil avec son explication, et les états.
static func tooltip(card: CardInstance) -> String:
	var lines: Array[String] = [card.data.display_name]
	if card.data.sigils.is_empty():
		lines.append("Aucun sigil.")
	for sigil_data: SigilData in card.data.sigils:
		if sigil_data != null:
			lines.append("• %s : %s" % [sigil_data.display_name, sigil_data.description])
	if card.hidden:
		lines.append("[Planqué] ne tape pas et ne prend pas de dégâts ce tour-ci.")
	if card.frozen_phases > 0:
		lines.append("[Gelé] ne fera rien à son prochain tour.")
	if card.is_weak_copy:
		lines.append("[Version faible] invoquée par Fils à papa.")
	return "\n".join(lines)
