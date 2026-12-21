class_name CardPreview
extends PanelContainer
## Grand aperçu d'une carte, affiché au survol de n'importe quelle carte du jeu :
## nom, coût, chaque sigil avec son explication, stats en gros, modifications
## et états. Il se place du côté de l'écran opposé à la souris pour ne rien cacher.
## Affichage seulement.

## Proportions d'une carte ; elle s'allonge seulement si le texte ne tient pas.
const SIZE := Vector2(330, 420)
const MARGIN: float = 24.0

const TEXT_DARK := Color(0.15, 0.11, 0.08)
const TEXT_SOFT := Color(0.38, 0.32, 0.26)
const TEXT_GREEN := Color(0.1, 0.5, 0.15)
const TEXT_RED := Color(0.72, 0.1, 0.08)
const TEXT_GOLD := Color(0.7, 0.45, 0.0)

var _style: StyleBoxFlat
var _name_label: Label
var _cost_label: Label
var _sigils_box: VBoxContainer
var _extra_label: Label
var _attack_label: Label
var _health_label: Label
var _dark: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100  # toujours devant les panneaux
	custom_minimum_size = SIZE
	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(14)
	_style.set_border_width_all(5)
	_style.set_content_margin_all(18)
	_style.shadow_color = Color(0, 0, 0, 0.5)
	_style.shadow_size = 10
	add_theme_stylebox_override("panel", _style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_name_label = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_name_label)
	_cost_label = _label(16, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_cost_label)
	box.add_child(HSeparator.new())
	_sigils_box = VBoxContainer.new()
	_sigils_box.add_theme_constant_override("separation", 6)
	_sigils_box.custom_minimum_size = Vector2(0, 90)
	box.add_child(_sigils_box)
	_extra_label = _label(15, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(_extra_label)
	# Pousse les stats en bas de la carte.
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	box.add_child(HSeparator.new())
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stats)
	_attack_label = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_attack_label.custom_minimum_size = Vector2.ZERO
	_attack_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(_attack_label)
	_health_label = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_health_label.custom_minimum_size = Vector2.ZERO
	_health_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(_health_label)
	visible = false


## Remplit l'aperçu. `attack` : attaque effective (-1 = celle de la carte).
## `body` : couleur de la carte (celle de la carte 3D survolée).
func show_card(card: CardInstance, attack: int = -1, body: Color = Card3D.COLOR_PLAYER) -> void:
	var data: CardData = card.data
	_dark = body.get_luminance() < 0.4
	_style.bg_color = body
	_style.border_color = Color(0.55, 0.3, 0.8) if data.is_strange else body.darkened(0.45)
	_name_label.text = data.display_name
	_cost_label.text = CardText.cost(data)

	for child: Node in _sigils_box.get_children():
		_sigils_box.remove_child(child)
		child.queue_free()
	if data.sigils.is_empty():
		_sigils_box.add_child(_label(16, HORIZONTAL_ALIGNMENT_LEFT, "Aucun sigil.", true))
	for sigil_data: SigilData in data.sigils:
		if sigil_data == null:
			continue
		var grafted: bool = data.grafted_sigils.has(sigil_data)
		var title := _label(19, HORIZONTAL_ALIGNMENT_LEFT, sigil_data.display_name + (" (greffé)" if grafted else ""))
		if grafted:
			_color(title, TEXT_GOLD.lightened(0.4) if _dark else TEXT_GOLD)
		_sigils_box.add_child(title)
		_sigils_box.add_child(_label(15, HORIZONTAL_ALIGNMENT_LEFT, sigil_data.description, true))

	var extra: Array[String] = []
	var bonus: Array[String] = []
	if data.attack_bonus > 0:
		bonus.append("+%d ATK" % data.attack_bonus)
	if data.health_bonus > 0:
		bonus.append("+%d PV" % data.health_bonus)
	if not bonus.is_empty():
		extra.append("Améliorée : %s" % ", ".join(bonus))
	if card.hidden:
		extra.append("[Planqué] ne tape pas et ne prend pas de dégâts ce tour-ci.")
	if card.frozen_phases > 0:
		extra.append("[Gelé] ne fera rien à son prochain tour.")
	if card.is_weak_copy:
		extra.append("[Version faible] invoquée par Fils à papa.")
	if data.is_created:
		extra.append("Créée par toi après une défaite.")
	if not data.can_be_sacrificed:
		extra.append("Ne peut pas être sacrifiée.")
	if data.is_permanent:
		extra.append("Ne quitte jamais ton deck.")
	_extra_label.text = "\n".join(extra)
	_extra_label.visible = not extra.is_empty()

	var shown_attack: int = card.attack if attack < 0 else attack
	_attack_label.text = "ATK %d" % shown_attack
	_health_label.text = "PV %d" % card.health
	_color(_attack_label, _stat_color(shown_attack - card.attack))
	var damaged: bool = card.health < card.max_health
	_color(_health_label, TEXT_RED if damaged else _stat_color(0))
	for label: Label in [_name_label, _cost_label, _extra_label]:
		_color(label, Color(0.92, 0.88, 0.96) if _dark else TEXT_DARK)
	visible = true
	size = Vector2.ZERO
	reset_size()


## Place l'aperçu à côté de la souris, du côté où il y a le plus de place.
func place(mouse: Vector2, screen: Vector2) -> void:
	var x: float = mouse.x + MARGIN if mouse.x < screen.x / 2.0 else mouse.x - size.x - MARGIN
	var y: float = clampf(mouse.y - size.y / 2.0, MARGIN, maxf(MARGIN, screen.y - size.y - MARGIN))
	position = Vector2(clampf(x, MARGIN, screen.x - size.x - MARGIN), y)


## Vert si la stat monte pendant le combat (ex. carte voisine), rouge si elle baisse.
func _stat_color(change: int) -> Color:
	if change < 0:
		return TEXT_RED.lightened(0.3) if _dark else TEXT_RED
	if change > 0:
		return TEXT_GREEN.lightened(0.45) if _dark else TEXT_GREEN
	return Color(0.92, 0.88, 0.96) if _dark else TEXT_DARK


func _label(font_size: int, align: HorizontalAlignment, text: String = "", soft: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Largeur fixe : sans elle, le texte replié rend le panneau immense.
	label.custom_minimum_size = Vector2(SIZE.x - 40, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	_color(label, (Color(0.75, 0.7, 0.8) if _dark else TEXT_SOFT) if soft else (Color(0.92, 0.88, 0.96) if _dark else TEXT_DARK))
	return label


func _color(label: Label, color: Color) -> void:
	label.add_theme_color_override("font_color", color)
