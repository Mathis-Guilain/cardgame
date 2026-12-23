extends SceneTree
## Prépare les matières du jeu (art/textures) à partir de photos libres de droits (CC0) de
## Poly Haven (https://polyhaven.com). Chaque photo est ramenée à une moyenne claire et
## neutre : c'est le code du décor qui choisit la couleur, la photo donne le détail.
##
##   godot --headless --path . --script res://tools/make_textures.gd -- <dossier des photos>
## Ensuite, tools/Smoother.cs les lisse (une seule fois) pour le rendu dessin animé.

## nom dans le jeu : [nom sur Poly Haven, taille, part des couleurs de la photo gardée]
const WANTED: Dictionary = {
	"wood": ["dark_wood", 512, 0.35], "table": ["wood_table_worn", 1024, 0.4], "planks": ["old_planks_02", 1024, 0.8],
	"boards": ["dark_wooden_planks", 1024, 0.8], "brick": ["mossy_brick", 1024, 0.75], "wallpaper": ["decrepit_wallpaper", 1024, 0.9],
	"iron": ["corrugated_iron", 512, 0.6], "plaster": ["worn_plaster_wall", 1024, 0.7], "concrete": ["concrete_wall_008", 1024, 0.5],
	"wear": ["concrete_floor_worn_001", 512, 0.2], "linen": ["rough_linen", 512, 0.0], "hessian": ["hessian_230", 512, 0.2],
	"velvet": ["velour_velvet", 512, 0.0], "leather": ["brown_leather", 512, 0.3], "pores": ["leather_white", 512, 0.0],
	"fleece": ["curly_teddy_natural", 512, 0.2], "snow": ["snow_02", 512, 0.2], "grass": ["leafy_grass", 1024, 0.6],
	"soil": ["farm_soil", 512, 0.4], "rust": ["rusty_metal_02", 512, 0.9],
}


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for wanted: String in WANTED:
		var spec: Array = WANTED[wanted]
		var photo: Image = _load(from, spec[0], "diff", spec[1])
		var mean := Vector3.ZERO
		var small: Image = photo.duplicate()
		small.resize(32, 32, Image.INTERPOLATE_TRILINEAR)
		for y: int in 32:
			for x: int in 32:
				var c: Color = small.get_pixel(x, y)
				mean += Vector3(c.r, c.g, c.b) / 1024.0
		var grey: float = mean.x * 0.3 + mean.y * 0.59 + mean.z * 0.11
		for y: int in spec[1]:
			for x: int in spec[1]:
				var c: Color = photo.get_pixel(x, y)
				var light: float = (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) / grey
				var own := Color(c.r / mean.x, c.g / mean.y, c.b / mean.z)
				var out: Color = Color(light, light, light).lerp(own, spec[2])
				photo.set_pixel(x, y, Color(out.r * 0.72, out.g * 0.72, out.b * 0.72))
		photo.save_jpg("res://art/textures/%s.jpg" % wanted, 0.86)
		_load(from, spec[0], "nor", spec[1]).save_jpg("res://art/textures/%s_n.jpg" % wanted, 0.88)
		print("%s moyenne %.3f %.3f %.3f" % [wanted, mean.x, mean.y, mean.z])
	quit()


func _load(from: String, asset: String, map: String, size: int) -> Image:
	var image: Image = Image.load_from_file("%s/%s_%s.jpg" % [from, asset, map])
	image.convert(Image.FORMAT_RGB8)
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return image
