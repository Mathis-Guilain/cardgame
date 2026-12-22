class_name Sounds
extends Node
## Tous les sons du jeu. `Sounds.play(&"hit")` joue audio/sfx/hit.wav ;
## `Sounds.talk(&"ermine", 2.0)` marmonne avec les syllabes audio/voices/ermine_1.wav, _2…
## Ajouter ou remplacer un son = ajouter ou remplacer un fichier .wav.
## La scène affichée (menu ou table) contient un nœud Sounds ; sans lui, rien ne se passe.

const SFX_PATH: String = "res://audio/sfx/%s.wav"
const VOICE_PATH: String = "res://audio/voices/%s_%d.wav"
const DEFAULT_VOLUME: float = 0.8
## Nombre de sons en même temps : au-delà, le plus ancien est coupé.
const CHANNELS: int = 14

## Réglages du jeu (à part de la sauvegarde de la partie).
static var settings_path: String = "user://settings.cfg"
static var _current: Sounds
static var _cache: Dictionary = {}

## Dernier bruitage demandé (pour les tests).
var last_played: StringName = &""
var voice: StringName = &""

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _voice_player: AudioStreamPlayer
var _syllables: Array[AudioStream] = []
var _voice_left: float = 0.0
var _voice_wait: float = 0.0


func _init() -> void:
	for i: int in CHANNELS:
		var player := AudioStreamPlayer.new()
		player.volume_db = -3.0  # de la marge quand plusieurs sons se superposent
		add_child(player)
		_players.append(player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.volume_db = -3.0
	add_child(_voice_player)


func _enter_tree() -> void:
	_current = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # les boutons du menu pause s'entendent aussi
	_apply_volume(volume())


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players + [_voice_player]:
		player.stop()
		player.stream = null
	_syllables.clear()
	if _current == self:
		_current = null
		_cache.clear()


# --- Bruitages -----------------------------------------------------------------

## Joue un bruitage, après `delay` secondes. La hauteur change un peu à chaque fois
## (`variation`) pour qu'un son répété ne lasse pas.
static func play(sound: StringName, delay: float = 0.0, variation: float = 0.06) -> void:
	if _current != null:
		_current._play(sound, delay, variation)


func _play(sound: StringName, delay: float, variation: float) -> void:
	last_played = sound
	if delay > 0.0:
		var timer: Tween = create_tween()
		timer.tween_interval(delay)
		timer.tween_callback(_play.bind(sound, 0.0, variation))
		return
	var stream: AudioStream = _load(SFX_PATH % sound)
	if stream == null:
		push_warning("Son introuvable : %s" % sound)
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % CHANNELS
	player.stream = stream
	player.pitch_scale = randf_range(1.0 - variation, 1.0 + variation)
	player.play()


# --- Voix marmonnées -----------------------------------------------------------

## Le personnage `who` marmonne pendant `duration` secondes (silence s'il n'a pas de voix).
static func talk(who: StringName, duration: float) -> void:
	if _current != null:
		_current._talk(who, duration)


## Coupe la voix en cours (le joueur passe la réplique).
static func hush() -> void:
	if _current != null:
		_current._voice_left = 0.0
		_current.voice = &""


## Quelqu'un marmonne en ce moment ?
static func is_talking() -> bool:
	return _current != null and _current._voice_left > 0.0


static func has_voice(who: StringName) -> bool:
	return ResourceLoader.exists(VOICE_PATH % [who, 1])


func _talk(who: StringName, duration: float) -> void:
	hush()
	_syllables.clear()
	var number: int = 1
	while ResourceLoader.exists(VOICE_PATH % [who, number]):
		_syllables.append(_load(VOICE_PATH % [who, number]))
		number += 1
	if _syllables.is_empty():
		return
	voice = who
	_voice_left = duration
	_voice_wait = 0.0


func _process(delta: float) -> void:
	if _voice_left <= 0.0:
		return
	_voice_left -= delta
	_voice_wait -= delta
	if _voice_left <= 0.0:
		voice = &""
		return
	if _voice_wait > 0.0:
		return
	var syllable: AudioStream = _syllables.pick_random()
	_voice_player.stream = syllable
	_voice_player.pitch_scale = randf_range(0.92, 1.1)
	_voice_player.play()
	_voice_wait = syllable.get_length() / _voice_player.pitch_scale
	if randf() < 0.18:
		_voice_wait += 0.12  # petite respiration, comme entre deux mots


static func _load(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _cache[path]


# --- Volume --------------------------------------------------------------------

## Volume général, de 0 (muet) à 1.
static func volume() -> float:
	var settings := ConfigFile.new()
	if settings.load(settings_path) != OK:
		return DEFAULT_VOLUME
	return clampf(float(settings.get_value("audio", "volume", DEFAULT_VOLUME)), 0.0, 1.0)


static func set_volume(value: float) -> void:
	_apply_volume(value)
	var settings := ConfigFile.new()
	settings.load(settings_path)
	settings.set_value("audio", "volume", clampf(value, 0.0, 1.0))
	settings.save(settings_path)


static func _apply_volume(value: float) -> void:
	var master: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(master, value <= 0.001)
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(value, 0.001)))
