extends Node
## Countdown beeps, and a chime for each lap and the finish.

@export var race: Race
@export var player: Dummy

var _last_count := 0
var _last_phase := Race.Phase.WAITING
var _last_lap := 0
var _has_finished := false


func _process(_delta: float) -> void:
	var count := ceili(race.clock) if race.phase == Race.Phase.COUNTDOWN and not race.is_touring() else 0
	if count > 0 and count != _last_count:
		$Beep.play()
	_last_count = count
	if race.phase == Race.Phase.RACING and _last_phase == Race.Phase.COUNTDOWN:
		$Go.play()
	_last_phase = race.phase
	var mine := race.racer_for(player)
	if mine == null:
		return
	if mine.lap > _last_lap and mine.lap > 1 and mine.finished_at < 0.0:
		$Lap.pitch_scale = 1.3 if mine.lap == race.laps else 1.0
		$Lap.play()
	_last_lap = mine.lap
	var is_finished := mine.finished_at >= 0.0
	if is_finished and not _has_finished:
		$Finish.play()
	_has_finished = is_finished
