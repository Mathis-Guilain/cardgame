class_name Music
extends Node
## La musique du jeu : des boucles jouées ensemble, dont le volume change en douceur.
##
## - `theme` : chaque décor a sa musique (accompagnement + mélodie), et les boss la leur ;
##   changer de thème fait un fondu, toujours en mesure ;
## - `dark` s'ajoute quand `darkness` monte (nuit, zones suivantes, boss) ;
## - en combat, chaque carte posée du côté du joueur ajoute son instrument
##   (CardData.instrument), qui s'arrête quand elle s'en va.
##
## Toutes les pistes sont lues par un seul lecteur synchronisé : elles restent en mesure.
## Fabriquées par tools/make_music.py ; audio/music/<nom>.ogg passe avant <nom>.res.

const PATH: String = "res://audio/music/%s.%s"
const INSTRUMENTS: Array[StringName] = [&"pan", &"chime", &"pizzicato", &"bassoon", &"harp", &"kazoo",
	&"cans", &"flute", &"march", &"music_box", &"tuba", &"anvil", &"rubber", &"theremin", &"marimba"]
const THEMES: Array[StringName] = [&"stand", &"garage", &"greenhouse", &"cold_room", &"attic", &"memories", &"void", &"boss"]
const LONG_TRACKS: Array[StringName] = [&"stand", &"stand_tune", &"garage", &"garage_tune",
	&"greenhouse", &"greenhouse_tune", &"cold_room", &"cold_room_tune", &"attic", &"attic_tune", &"memories", &"memories_tune", &"void", &"void_tune", &"boss", &"boss_tune", &"dark"]
const BUS: StringName = &"Music"
const DEFAULT_VOLUME: float = 0.6
## Temps pour qu'une piste apparaisse ou disparaisse, en secondes.
const FADE_TIME: float = 1.2
const SILENCE: float = -60.0

## 0 = tout va bien, 1 = plus rien ne va.
var darkness: float = 0.0
## La musique du moment (une de THEMES).
var theme: StringName = &"stand"

static var _current: Music
## La musique reprend où elle en était quand on passe du menu à la table.
static var _position: float = 0.0

var _player: AudioStreamPlayer
var _stream: AudioStreamSynchronized
var _tracks: Array[StringName] = LONG_TRACKS + INSTRUMENTS
var _volumes: Array[float] = []
## Instrument → nombre de cartes qui en jouent.
var _playing: Dictionary = {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = _tracks.size()
	for i: int in _tracks.size():
		_volumes.append(0.0)
		for extension: String in ["ogg", "res"]:
			var path: String = PATH % [_tracks[i], extension]
			if ResourceLoader.exists(path):
				_stream.set_sync_stream(i, load(path) as AudioStream)
				break
		_stream.set_sync_stream_volume(i, SILENCE)
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	_player.stream = _stream
	add_child(_player)


func _enter_tree() -> void:
	_current = self
	_apply_volume(volume())


func _ready() -> void:
	_player.play(_position)


func _exit_tree() -> void:
	_position = _player.get_playback_position()
	_player.stop()
	if _current == self:
		_current = null


## Les cartes du joueur en jeu : chacune ajoute son instrument.
func set_cards(cards: Array[CardData]) -> void:
	_playing.clear()
	for card: CardData in cards:
		var instrument: StringName = instrument_of(card)
		_playing[instrument] = int(_playing.get(instrument, 0)) + 1


## L'instrument d'une carte. Une carte créée par le joueur en reçoit un d'après son nom,
## toujours le même.
static func instrument_of(card: CardData) -> StringName:
	if INSTRUMENTS.has(card.instrument):
		return card.instrument
	return INSTRUMENTS[absi(card.display_name.hash()) % INSTRUMENTS.size()]


## Volume voulu pour une piste, de 0 à 1 (un peu plus si deux cartes jouent pareil).
func wanted_volume(track: StringName) -> float:
	if track == &"dark":
		return darkness * 0.75
	if track == theme:
		return 1.0
	if track == StringName(theme + "_tune"):
		return 1.0 if theme == &"boss" else lerpf(1.0, 0.55, darkness)  # la mélodie s'efface
	if LONG_TRACKS.has(track):
		return 0.0
	var count: int = _playing.get(track, 0)
	return 0.0 if count == 0 else minf(0.75 + 0.15 * (count - 1), 1.0)


func _process(delta: float) -> void:
	for i: int in _tracks.size():
		var wanted: float = wanted_volume(_tracks[i])
		if is_equal_approx(_volumes[i], wanted):
			continue
		_volumes[i] = move_toward(_volumes[i], wanted, delta / FADE_TIME)
		_stream.set_sync_stream_volume(i, maxf(linear_to_db(_volumes[i]), SILENCE))
	# Elle se fait plus discrète quand quelqu'un parle.
	_player.volume_db = move_toward(_player.volume_db, -7.0 if Sounds.is_talking() else 0.0, delta * 20.0)


# --- Volume --------------------------------------------------------------------

static func volume() -> float:
	var settings := ConfigFile.new()
	settings.load(Sounds.settings_path)
	return clampf(float(settings.get_value("audio", "music", DEFAULT_VOLUME)), 0.0, 1.0)


static func set_volume(value: float) -> void:
	_apply_volume(value)
	var settings := ConfigFile.new()
	settings.load(Sounds.settings_path)
	settings.set_value("audio", "music", clampf(value, 0.0, 1.0))
	settings.save(Sounds.settings_path)


static func _apply_volume(value: float) -> void:
	var bus: int = AudioServer.get_bus_index(BUS)
	if bus == -1:
		return
	AudioServer.set_bus_mute(bus, value <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.001)))
