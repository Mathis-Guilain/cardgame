class_name SigilRegistry
extends RefCounted
## Registre des sigils : retrouve le script de comportement d'un sigil à partir de son id.
##
## Convention : le sigil d'id `crab` a son comportement dans res://scripts/sigils/crab.gd.
## Ajouter un sigil = ajouter un .tres dans data/sigils/ et un .gd dans scripts/sigils/,
## sans modifier ce registre ni les autres sigils.
##
## Un sigil sans script (règle encore « à définir ») est ignoré : la carte joue sans.

const SIGILS_DIR: String = "res://scripts/sigils"

## Scripts déjà chargés, par id.
static var _scripts: Dictionary = {}


## Vrai si un comportement existe pour ce sigil.
static func has_behavior(sigil_id: StringName) -> bool:
	return _script_for(sigil_id) != null


## Crée une instance de comportement pour ce sigil, ou null s'il n'a pas de script.
static func create(sigil_data: SigilData) -> Sigil:
	if sigil_data == null:
		return null
	var script: GDScript = _script_for(sigil_data.id)
	if script == null:
		return null
	var sigil: Sigil = script.new() as Sigil
	if sigil == null:
		push_error("scripts/sigils/%s.gd doit hériter de Sigil" % sigil_data.id)
		return null
	sigil.data = sigil_data
	return sigil


static func _script_for(sigil_id: StringName) -> GDScript:
	if _scripts.has(sigil_id):
		return _scripts[sigil_id]
	var path: String = SIGILS_DIR.path_join(String(sigil_id) + ".gd")
	var script: GDScript = null
	if ResourceLoader.exists(path):
		script = load(path) as GDScript
	_scripts[sigil_id] = script
	return script
