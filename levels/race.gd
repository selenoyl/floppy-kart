class_name Race
extends Node
## Countdown, laps, positions and results. The host works these out and tells
## everyone else.

signal changed
## Host only: the wait set by start_in is over.
signal time_to_start

enum Phase { WAITING, COUNTDOWN, RACING, RESULTS }

## The lap is split into this many parts, which must be passed in order. That
## stops shortcuts from counting.
const PARTS := 48
## Cutting a corner by up to this many parts is forgiven.
const MOST_SKIPPED := PARTS / 2
## Flying over the road any higher than this doesn't count as reaching it.
const HIGHEST_ON_ROAD := 3.0
const COUNTDOWN_SECONDS := 3.0
## Points for 1st place, 2nd and so on. They add up over the races.
const POINTS: Array[int] = [15, 12, 10, 8, 6, 4, 2, 1]
## After the first racer finishes, everyone else has this long.
const LAST_CALL_SECONDS := 45.0
const SECONDS_BETWEEN_UPDATES := 0.2
## Once every player has finished, they can watch the robots for this long.
const SECONDS_AFTER_PLAYERS := 30.0

@export var road: TrackRoad
@export var laps := 2
## The countdown starts with a look around the track. 0 for none.
@export var tour_seconds := 9.0

class Racer:
	## A player's connection id, or below 0 for a robot.
	var id: int
	var slot: int
	var dummy: Dummy
	## 0 until the start line is crossed the first time.
	var lap := 0
	## The last part of the lap reached.
	var part := PARTS - 1
	var place := 1
	## Seconds taken, or -1 while still racing.
	var finished_at := -1.0
	var progress := 0.0
	## People launched, and times stopped dead by Subject Zero.
	var launched := 0
	var stopped := 0
	var points := 0
	## How many of those came from the race that has just ended.
	var points_won := 0

var phase := Phase.WAITING
## Seconds since the start, or until it during the countdown.
var clock := 0.0
## In order of position, first to last.
var racers: Array[Racer] = []

## Seconds until the next race starts by itself, or -1 if it won't.
var starts_in := -1.0
## Things that have happened to the track this race, one bit each. What they mean
## is up to the track.
var flags := 0

## Host only: everyone's points, by id. Robots go by -1 minus their slot.
var points_so_far := {}
var _until_update := 0.0
var _first_finish := -1.0
var _players_done_at := -1.0


func _physics_process(delta: float) -> void:
	match phase:
		Phase.COUNTDOWN:
			clock = maxf(clock - delta, 0.0)
			if clock == 0.0 and multiplayer.is_server():
				_go_to(Phase.RACING)
		Phase.RACING:
			clock += delta
			if multiplayer.is_server():
				_follow_racers()
	# Not behind the loading screen, or that would be all there is to see of the tour.
	if starts_in >= 0.0 and not LoadingScreen.is_open():
		starts_in = maxf(starts_in - delta, 0.0)
		if starts_in == 0.0 and multiplayer.is_server():
			starts_in = -1.0
			time_to_start.emit()
	if multiplayer.is_server():
		_until_update -= delta
		if _until_update <= 0.0:
			_tell_everyone()


## Those whose dummy is here. Somebody may have just left, or not have arrived on
## this PC yet.
func present() -> Array:
	return racers.filter(func(racer: Racer) -> bool: return is_instance_valid(racer.dummy))


func racer_for(dummy: Dummy) -> Racer:
	for racer in racers:
		if racer.dummy == dummy:
			return racer
	return null


## Host only: starts the next race by itself after a while.
func start_in(seconds: float) -> void:
	starts_in = seconds
	_tell_everyone()


## Host only: starts the countdown for these racers.
func start(entrants: Array[Racer]) -> void:
	racers = entrants
	starts_in = -1.0
	flags = 0
	_first_finish = -1.0
	_players_done_at = -1.0
	clock = COUNTDOWN_SECONDS + tour_seconds
	for racer in racers:
		racer.points = points_so_far.get(_points_id(racer), 0)
	_go_to(Phase.COUNTDOWN)


## Whether the cameras are still showing the track off.
func is_touring() -> bool:
	return phase == Phase.COUNTDOWN and clock > COUNTDOWN_SECONDS


func tour_share() -> float:
	return clampf(1.0 - (clock - COUNTDOWN_SECONDS) / maxf(tour_seconds, 0.01), 0.0, 1.0)


## Host only: gets on with it, before the race or once only robots are left.
func skip_ahead() -> void:
	if is_touring():
		clock = COUNTDOWN_SECONDS
		_tell_everyone()
	elif phase == Phase.RACING and best_player_progress() < 0.0:
		_finish()


## Where to put a racer who needs rescuing: the furthest they fairly got.
func rescue_distance(dummy: Dummy) -> float:
	var here := road.distance_along(dummy.kart.global_position if dummy.kart else dummy.global_position)
	var racer := racer_for(dummy)
	if racer == null or _part_at(here) == racer.part:
		return road.before_stunts(here)
	return road.before_stunts((racer.part + 0.1) * road.length / PARTS)


## How far the leading player still racing has got, or -1 if there isn't one.
func best_player_progress() -> float:
	var best := -1.0
	for racer in racers:
		if racer.id > 0 and racer.finished_at < 0.0:
			best = maxf(best, racer.progress)
	return best


## Host only.
func raise_flag(flag: int) -> void:
	flags |= flag
	_tell_everyone()


func _go_to(next: Phase) -> void:
	phase = next
	if not get_parent().is_show:
		Watchdog.place = "%s, %s" % [get_parent().scene_file_path, Phase.keys()[phase]]
	if phase == Phase.RACING:
		clock = 0.0
	_tell_everyone()


func _follow_racers() -> void:
	for racer in racers.duplicate():
		if not is_instance_valid(racer.dummy) or racer.dummy.is_queued_for_deletion():
			racers.erase(racer)
		elif racer.finished_at < 0.0:
			_follow(racer)
	racers.sort_custom(_is_ahead)
	for i in racers.size():
		racers[i].place = i + 1
	var still_racing := racers.filter(func(racer: Racer) -> bool: return racer.finished_at < 0.0)
	var players_racing := still_racing.any(func(racer: Racer) -> bool: return racer.id > 0)
	if players_racing:
		_players_done_at = -1.0
	elif _players_done_at < 0.0:
		_players_done_at = clock
	var is_over := still_racing.is_empty() or not players_racing and clock > _players_done_at + SECONDS_AFTER_PLAYERS
	if is_over or _first_finish >= 0.0 and clock > _first_finish + LAST_CALL_SECONDS:
		_finish()


func _finish() -> void:
	for racer in racers:
		if racer.finished_at < 0.0 and racer.id <= 0:
			racer.finished_at = _guess_finish(racer)
	racers.sort_custom(_is_ahead)
	for i in racers.size():
		var racer := racers[i]
		racer.place = i + 1
		racer.points_won = POINTS[i] if i < POINTS.size() and racer.finished_at >= 0.0 else 0
		racer.points += racer.points_won
		points_so_far[_points_id(racer)] = racer.points
	_go_to(Phase.RESULTS)


func _points_id(racer: Racer) -> int:
	return racer.id if racer.id > 0 else -1 - racer.slot


## The time a robot would have got, going by its speed so far.
func _guess_finish(racer: Racer) -> float:
	# Everyone starts in the last part of lap 0.
	var done := maxf(racer.progress - (PARTS - 1), 1.0)
	return maxf(clock * (laps * PARTS + 1) / done, clock)


func _follow(racer: Racer) -> void:
	var at := racer.dummy.global_position
	var distance := road.distance_along(at)
	var part := _part_at(distance)
	var ahead := posmod(part - racer.part, PARTS)
	if ahead > 0 and ahead <= MOST_SKIPPED and _is_down_on_road(at, distance):
		var is_new_lap := racer.part + ahead >= PARTS
		racer.part = part
		if is_new_lap:
			racer.lap += 1
			if racer.lap > laps:
				racer.finished_at = clock
				if _first_finish < 0.0:
					_first_finish = clock
	var into_part := fposmod(distance / road.length * PARTS - racer.part, PARTS)
	racer.progress = racer.lap * PARTS + racer.part + (into_part if into_part < 1.0 else 0.0)


func _is_down_on_road(at: Vector3, distance: float) -> bool:
	var place := road.place_on(distance)
	return road.has_on_it(at) and (at - place.origin).dot(place.basis.y) < HIGHEST_ON_ROAD


func _part_at(distance: float) -> int:
	return int(distance / road.length * PARTS) % PARTS


func _is_ahead(a: Racer, b: Racer) -> bool:
	if a.finished_at >= 0.0 and b.finished_at >= 0.0:
		return a.finished_at < b.finished_at
	if a.finished_at >= 0.0 or b.finished_at >= 0.0:
		return a.finished_at >= 0.0
	return a.progress > b.progress


func _tell_everyone() -> void:
	_until_update = SECONDS_BETWEEN_UPDATES
	changed.emit()
	var sync: WorldSync = get_parent().sync
	if sync == null:
		return
	var rows := []
	for racer in racers:
		rows.append([racer.id, racer.slot, racer.lap, racer.part, racer.finished_at, racer.launched, racer.stopped, racer.points, racer.points_won])
	for id: int in sync.people():
		if id != 1:
			_take_news.rpc_id(id, phase, clock, laps, starts_in, flags, rows)


@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_laps: int, new_starts_in: float, new_flags: int, rows: Array) -> void:
	phase = new_phase
	clock = new_clock
	laps = new_laps
	starts_in = new_starts_in
	flags = new_flags
	racers.clear()
	for row: Array in rows:
		var racer := Racer.new()
		racer.id = row[0]
		racer.slot = row[1]
		racer.lap = row[2]
		racer.part = row[3]
		racer.finished_at = row[4]
		racer.launched = row[5]
		racer.stopped = row[6]
		racer.points = row[7]
		racer.points_won = row[8]
		racer.place = racers.size() + 1
		racer.dummy = _dummy_with(racer.id)
		racers.append(racer)
	changed.emit()


func _dummy_with(id: int) -> Dummy:
	var sync: WorldSync = get_parent().sync
	return sync.players[id].dummy if sync and id in sync.players else null
