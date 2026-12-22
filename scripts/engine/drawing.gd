class_name Drawing
extends RefCounted
## Un dessin fait par le joueur sur une carte créée. L'image est gardée en texte (PNG
## en base 64) à côté de la texture, pour la sauvegarde.

const META: StringName = &"png64"


static func from_image(image: Image) -> Texture2D:
	return _make(image, Marshalls.raw_to_base64(image.save_png_to_buffer()))


## Relit un dessin sauvegardé ; null s'il est illisible.
static func from_text(text: String) -> Texture2D:
	var image := Image.new()
	if image.load_png_from_buffer(Marshalls.base64_to_raw(text)) != OK:
		return null
	return _make(image, text)


## Le texte à sauvegarder, vide si la texture n'est pas un dessin du joueur.
static func to_text(texture: Texture2D) -> String:
	return str(texture.get_meta(META)) if texture != null and texture.has_meta(META) else ""


## Version inquiétante du dessin du joueur : ses traits deviennent pâles sur fond de nuit.
static func haunt(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image == null:
		return texture
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var light: float = image.get_pixel(x, y).get_luminance()
			image.set_pixel(x, y, Color(0.09, 0.03, 0.08).lerp(Color(0.95, 0.75, 0.7), clampf(1.0 - light, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func _make(image: Image, text: String) -> Texture2D:
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta(META, text)
	return texture
