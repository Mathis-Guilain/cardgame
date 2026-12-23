class_name PaperPanel
extends PanelContainer
## Une feuille de vieux papier imprimé, à la taille de ce qu'on met dedans : les menus, la
## question avant d'effacer une partie, le nom d'un boss.

const PAPER: Shader = preload("res://art/shaders/paper.gdshader")

var _look: ShaderMaterial


## `margin` : la place entre le bord et le contenu ; `rules` : le filet imprimé tout autour.
func _init(margin: float = 40.0, rules: bool = true) -> void:
	_look = ShaderMaterial.new()
	_look.shader = PAPER
	_look.set_shader_parameter("seed", randf_range(0.0, 50.0))
	_look.set_shader_parameter("rules", 1.0 if rules else 0.0)
	material = _look
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(margin)
	add_theme_stylebox_override("panel", room)
	resized.connect(func() -> void: _look.set_shader_parameter("size", size))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
