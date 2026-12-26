class_name Brawler
extends RefCounted
## How a dummy without a player fights: get close, swing, wait, swing again.

const CLOSE := 1.05
const SWINGS_FROM := 1.5
const HAYMAKER_CHANCE := 0.35
## Never more jabs in a row than this.
const MOST_JABS := 2

var _dummy: Dummy
var _until_swing := 0.0
var _hold_for := 0.0
var _jabs := 0


func _init(dummy: Dummy) -> void:
	_dummy = dummy
	_until_swing = randf_range(0.0, 0.5)


## Call every step while fighting.
func fight(foe: Dummy, delta: float) -> void:
	var way := (foe.global_position - _dummy.global_position).slide(Vector3.UP)
	var is_down := foe.state != Dummy.State.ON_FOOT
	if way.length() > (1.8 if is_down else CLOSE):
		_dummy.move_input = way.normalized()
	elif way.length() > 0.1:
		# Hardly moving, just enough to keep facing them.
		_dummy.move_input = way.normalized() * 0.12
	var fists := _dummy.fists
	if fists.mode == Fists.Mode.WINDING:
		_dummy.swing_held = fists.time < _hold_for
	elif fists.mode == Fists.Mode.IDLE and not is_down:
		_until_swing -= delta
		if _until_swing < 0.0 and way.length() < SWINGS_FROM:
			_until_swing = randf_range(0.25, 0.9)
			var is_haymaker := _jabs >= MOST_JABS or randf() < HAYMAKER_CHANCE
			_hold_for = randf_range(0.85, 1.3) if is_haymaker else 0.08
			_jabs = 0 if is_haymaker else _jabs + 1
			_dummy.swing_held = true
			fists.wind_up()
