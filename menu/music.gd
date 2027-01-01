class_name Music
extends AudioStreamPlayer
## Plays the tunes in the menu and the races. The Break Room has a jukebox
## instead. tools/make_music.py makes the tunes.

const TUNES: Array[String] = [
	"ten_w_thirty", "oil_change_bossa", "whiplash_blues", "headrest_rag", "crumple_zone_disco",
	"clipboard_groove", "airbag_surf", "brake_failure", "no_seatbelt", "fore", "high_noonish",
	"double_time", "coconut_concussion", "one_small_stomp", "beach_dent",
	"cold_feet", "scrap_value", "rubble_rouser",
]
const TITLES: Array[String] = [
	"10W-30", "Oil Change Bossa", "Whiplash Blues", "Headrest Rag", "Crumple Zone Disco",
	"Clipboard Groove", "Airbag Surf", "Brake Failure", "No Seatbelt", "Fore!", "High Noonish",
	"Double Time", "Coconut Concussion", "One Small Stomp", "Beach Dent",
	"Cold Feet", "Scrap Value", "Rubble Rouser",
]
const FOR_MENU := 5
const FOR_RACES: Array[int] = [6, 7, 8]
const FOR_GOLF := 9
const FOR_THE_WEST := 10
const FOR_THE_ARMY := 11
const FOR_THE_BAY := 12
const FOR_THE_MOON := 13
const FOR_THE_ISLAND := 14
const FOR_THE_SNOW := 15
const FOR_THE_FORT := 16
const FOR_THE_CITY := 17
const FOR_MESSING_ABOUT := 4
const LOUDNESS := -5.0
const FADE_SECONDS := 0.6
## The last lap is a little more urgent.
const LAST_LAP_PITCH := 1.09

static var _last_race_tune := -1

## The level being played, if any.
var level: Level
var _tune := -1


static func stream_of(tune: int) -> AudioStreamOggVorbis:
	var found: AudioStreamOggVorbis = load("res://music/%s.ogg" % TUNES[tune])
	found.loop = true
	return found


static func length_of(tune: int) -> float:
	return stream_of(tune).get_length()


func _init() -> void:
	bus = Settings.MUSIC_BUS
	volume_db = LOUDNESS
	process_mode = Node.PROCESS_MODE_ALWAYS


func start(tune: int) -> void:
	if tune == _tune and playing:
		return
	_tune = tune
	pitch_scale = 1.0
	stream = stream_of(tune)
	volume_db = LOUDNESS
	play()


func hush() -> void:
	_tune = -1
	stop()


func start_for(new_level: Level) -> void:
	level = new_level
	if level is BreakRoom:
		hush()
	elif level is GolfTrack:
		start(FOR_GOLF)
	elif level is WestTrack:
		start(FOR_THE_WEST)
	elif level is ArmyTrack:
		start(FOR_THE_ARMY)
	elif level is TropicTrack:
		start(FOR_THE_BAY)
	elif level is MoonTrack:
		start(FOR_THE_MOON)
	elif level is HordeBattle:
		start(FOR_THE_FORT)
	elif level is CityBattle:
		start(FOR_THE_CITY)
	elif level is SnowBattle:
		start(FOR_THE_SNOW)
	elif level is IslandBattle:
		start(FOR_THE_ISLAND)
	elif level is RaceTrack or level is SoccerArena or level is StuntBowl:
		# Never the same one twice in a row.
		var choices := FOR_RACES.filter(func(tune: int) -> bool: return tune != _last_race_tune)
		_last_race_tune = choices.pick_random()
		start(_last_race_tune)
	else:
		start(FOR_MESSING_ABOUT)


func _process(delta: float) -> void:
	if not is_instance_valid(level) or not level is RaceTrack:
		return
	var racer: Race.Racer = level._race.racer_for(level.player)
	var is_last_lap: bool = racer != null and level._race.laps > 1 and racer.lap >= level._race.laps and racer.finished_at < 0.0
	pitch_scale = move_toward(pitch_scale, LAST_LAP_PITCH if is_last_lap else 1.0, 0.1 * delta)
