class_name RaceText
extends CanvasLayer
## Everything written on the screen during a race.

const RESULTS_UP := 60.0
const RESULTS_TALLER := 150.0
const PLACES: Array[String] = ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th",
	"11th", "12th", "13th", "14th", "15th", "16th", "17th", "18th", "19th", "20th"]
const GO_SECONDS := 1.0
const FINAL_LAP_SECONDS := 2.2
const FINISHED_SECONDS := 4.0
const WRONG_WAY := "Wrong way!"
const WARNING_Y := 22.0
const WARNING_SIZE := 44
const BAR_HEIGHT := 74.0
const MAP_TALL := 204.0
const GOLD := Color(1.0, 0.82, 0.2)

@export var race: Race
@export var camera: RaceCamera
@export var player: Dummy
@export var track_name := "Crash Lab"

var _bars := 0.0
var _last_place := 0
var _last_lap := 0
var _final_lap_left := 0.0
var _last_big := ""
var _big_y := 0.0
var _big_size := 0
var _awards_y := 0.0

@onready var _place: Label = $Place
@onready var _lap: Label = $Lap
@onready var _big: Label = $Big
@onready var _starts_in: Label = $StartsIn
@onready var _standings: Leaderboard = $Standings
@onready var _results: Control = $Results
@onready var _final: Leaderboard = $Results/Board
@onready var _awards: Label = $Results/Awards
@onready var _title: Control = $Title
@onready var _watching: Label = $Watching


func _ready() -> void:
	_big_y = _big.position.y
	_awards_y = _awards.position.y
	_big_size = _big.get_theme_font_size("font_size")


func _process(delta: float) -> void:
	var mine := race.racer_for(player)
	var mode := camera.mode
	var is_racing := race.phase == Race.Phase.RACING and mine != null
	var is_done := is_racing and mine.finished_at >= 0.0
	_show_bars(mode in [RaceCamera.Mode.TOUR, RaceCamera.Mode.SPECTATE], delta)
	_show_place(mine if is_racing and not is_done else null)
	_lap.text = "Lap %d / %d     %s" % [clampi(mine.lap, 1, race.laps), race.laps, Leaderboard.time_text(race.clock)] if is_racing and not is_done else ""
	_note_final_lap(mine if is_racing else null, delta)
	_show_big(_big_text(mine))
	# Out of the way of the driver's face.
	_big.position.y = WARNING_Y if _last_big == WRONG_WAY else _big_y - (100.0 if is_done else 0.0)
	if is_racing and race.racers.size() > 1:
		_standings.show_racers(race.racers, player, delta)
	else:
		_standings.hide()
	var has_map := $Map.visible as bool
	$Map.visible = mine != null and mode == RaceCamera.Mode.OFF and race.phase in [Race.Phase.COUNTDOWN, Race.Phase.RACING]
	if has_map != $Map.visible:
		_move_coins()
	_show_results(delta)
	_show_title(mode == RaceCamera.Mode.TOUR)
	_starts_in.text = _starts_in_text()
	var target := race.racer_for(camera.target) if mode == RaceCamera.Mode.SPECTATE and is_instance_valid(camera.target) and camera.target != player else null
	_watching.text = "Watching %s   %s" % [Leaderboard.name_of(target, player), PLACES[target.place - 1]] if target else ""


## The coins go above the map while there is one.
func _move_coins() -> void:
	var coins: Control = get_node_or_null("../HUD/CoinCounter")
	if coins:
		var up := MAP_TALL if $Map.visible else -MAP_TALL
		coins.offset_top -= up
		coins.offset_bottom -= up


## Black bars at the top and bottom, for the film-like parts.
func _show_bars(on: bool, delta: float) -> void:
	_bars = move_toward(_bars, float(on), delta * 3.0)
	var height := smoothstep(0.0, 1.0, _bars) * BAR_HEIGHT
	$BarTop.offset_bottom = height
	$BarBottom.offset_top = -height


func _show_place(mine: Race.Racer) -> void:
	if mine == null or race.racers.size() < 2:
		_place.text = ""
		_last_place = 0
		return
	if mine.place != _last_place:
		_place.text = PLACES[mine.place - 1]
		_place.add_theme_color_override("font_color", GOLD if mine.place == 1 else Color.WHITE)
		if _last_place:
			_pop(_place, 1.45)
		_last_place = mine.place


func _note_final_lap(mine: Race.Racer, delta: float) -> void:
	_final_lap_left = maxf(_final_lap_left - delta, 0.0)
	var lap := mine.lap if mine else 0
	if lap > _last_lap and lap == race.laps and lap > 1:
		_final_lap_left = FINAL_LAP_SECONDS
	_last_lap = lap


func _show_big(text: String) -> void:
	if text != _last_big:
		_last_big = text
		_big.text = text
		# At the top, so that the road can be seen.
		_big.add_theme_font_size_override("font_size", WARNING_SIZE if text == WRONG_WAY else _big_size)
		if text:
			_pop(_big, 1.7)


func _pop(label: Label, size: float) -> void:
	label.pivot_offset = label.size * Vector2(0.5 if label == _big else 0.0, 0.5)
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.28).from(Vector2.ONE * size).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _big_text(mine: Race.Racer) -> String:
	match race.phase:
		Race.Phase.COUNTDOWN:
			return "" if race.is_touring() else str(maxi(ceili(race.clock), 1))
		Race.Phase.RACING:
			if race.clock < GO_SECONDS:
				return "GO!"
			if mine == null:
				return ""
			if mine.finished_at >= 0.0:
				if race.clock > mine.finished_at + FINISHED_SECONDS:
					return ""
				return "Finished %s!" % PLACES[mine.place - 1] if race.racers.size() > 1 else "Finished!"
			if _is_going_backwards():
				return WRONG_WAY
			if _final_lap_left > 0.0:
				return "Final lap!"
	return ""


func _starts_in_text() -> String:
	if race.starts_in <= 1.5:
		return ""
	if race.phase == Race.Phase.WAITING:
		return "Waiting for everyone"
	var is_online := (get_parent() as Level).online != null
	return ("Back to the lobby in %d" if is_online else "Next race in %d") % ceili(race.starts_in)


func _show_results(delta: float) -> void:
	_results.visible = race.phase == Race.Phase.RESULTS
	if not _results.visible:
		_final.hide()
		return
	# A big race needs the whole height of the screen.
	var more := clampf((race.racers.size() - 8) / 4.0, 0.0, 1.0)
	_results.position.y = RESULTS_UP * -more
	_final.most_height = 340.0 + RESULTS_TALLER * more
	_awards.position.y = _awards_y + RESULTS_TALLER * more
	_final.show_racers(race.racers, player, delta)
	var lines: Array[String] = []
	var most: Race.Racer = null
	for racer in race.racers:
		if racer.launched > 0 and (most == null or racer.launched > most.launched):
			most = racer
	if most:
		lines.append("Most people launched: %s" % Leaderboard.name_of(most, player))
	var stopped := race.racers.filter(func(racer: Race.Racer) -> bool: return racer.stopped > 0)
	if stopped:
		lines.append("Failed by Subject Zero: %s" % ", ".join(stopped.map(func(racer: Race.Racer) -> String: return Leaderboard.name_of(racer, player))))
	_awards.text = "\n".join(lines)


func _show_title(on: bool) -> void:
	_title.visible = on
	if on:
		$Title/Name.text = track_name
		$Title/Laps.text = "%d laps" % race.laps if race.laps != 1 else "1 lap"
		var share := race.tour_share()
		_title.modulate.a = smoothstep(0.0, 0.05, share) * (1.0 - smoothstep(0.62, 0.7, share))
		_title.position.x = lerpf(-60.0, 0.0, smoothstep(0.0, 0.12, share))


func _is_going_backwards() -> bool:
	var kart := player.kart
	if kart == null or kart.linear_velocity.length() < 5.0:
		return false
	var road := race.road
	var ahead := -road.place_on(road.distance_along(kart.global_position)).basis.z
	return kart.linear_velocity.normalized().dot(ahead) < -0.5
