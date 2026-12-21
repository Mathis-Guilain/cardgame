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


static func _make(image: Image, text: String) -> Texture2D:
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta(META, text)
	return texture
