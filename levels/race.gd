class_name Race
extends Node
## Countdown, laps, positions and results. The host works these out and tells
## everyone else.

signal changed

enum Phase { WAITING, COUNTDOWN, RACING, RESULTS }

## The lap is split into this many parts, which must be passed in order. That
## stops shortcuts from counting.
const PARTS := 16
const COUNTDOWN_SECONDS := 3.0
## After the first racer finishes, everyone else has this long.
const LAST_CALL_SECONDS := 40.0
const SECONDS_BETWEEN_UPDATES := 0.2

@export var road: TrackRoad
@export var laps := 3

class Racer:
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

var phase := Phase.WAITING
## Seconds since the start, or until it during the countdown.
var clock := 0.0
## In order of position, first to last.
var racers: Array[Racer] = []

var _until_update := 0.0
var _first_finish := -1.0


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
	if multiplayer.is_server() and phase != Phase.WAITING:
		_until_update -= delta
		if _until_update <= 0.0:
			_tell_everyone()


func racer_for(dummy: Dummy) -> Racer:
	for racer in racers:
		if racer.dummy == dummy:
			return racer
	return null


## Host only: starts the countdown for these racers.
func start(entrants: Array[Racer]) -> void:
	racers = entrants
	_first_finish = -1.0
	clock = COUNTDOWN_SECONDS
	_go_to(Phase.COUNTDOWN)


## Where to put a racer who needs rescuing: the furthest they fairly got.
func rescue_distance(dummy: Dummy) -> float:
	var here := road.distance_along(dummy.kart.global_position if dummy.kart else dummy.global_position)
	var racer := racer_for(dummy)
	if racer == null or _part_at(here) == racer.part:
		return here
	return (racer.part + 0.1) * road.length / PARTS


func _go_to(next: Phase) -> void:
	phase = next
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
	var still_racing := racers.any(func(racer: Racer) -> bool: return racer.finished_at < 0.0)
	if not still_racing or _first_finish >= 0.0 and clock > _first_finish + LAST_CALL_SECONDS:
		_go_to(Phase.RESULTS)


func _follow(racer: Racer) -> void:
	var at := racer.dummy.global_position
	var distance := road.distance_along(at)
	var part := _part_at(distance)
	if part == (racer.part + 1) % PARTS and road.has_on_it(at):
		racer.part = part
		if part == 0:
			racer.lap += 1
			if racer.lap > laps:
				racer.finished_at = clock
				if _first_finish < 0.0:
					_first_finish = clock
	var into_part := fposmod(distance / road.length * PARTS - racer.part, PARTS)
	racer.progress = racer.lap * PARTS + racer.part + (into_part if into_part < 1.0 else 0.0)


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
	if multiplayer.get_peers().is_empty():
		return
	var rows := []
	for racer in racers:
		rows.append([racer.id, racer.slot, racer.lap, racer.part, racer.finished_at])
	_take_news.rpc(phase, clock, laps, rows)


@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_laps: int, rows: Array) -> void:
	phase = new_phase
	clock = new_clock
	laps = new_laps
	racers.clear()
	for row: Array in rows:
		var racer := Racer.new()
		racer.id = row[0]
		racer.slot = row[1]
		racer.lap = row[2]
		racer.part = row[3]
		racer.finished_at = row[4]
		racer.place = racers.size() + 1
		racer.dummy = _dummy_with(racer.id)
		racers.append(racer)
	changed.emit()


func _dummy_with(id: int) -> Dummy:
	var sync: WorldSync = get_parent().sync
	return sync.players[id].dummy if sync and id in sync.players else null
