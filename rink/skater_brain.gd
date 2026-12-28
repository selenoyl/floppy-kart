class_name SkaterBrain
extends PedestrianBrain
## Skates round and round the rink, in everybody's way. There is no road here,
## so nothing that needs one happens.

const LOOKS_AHEAD := 4.0
const SPREAD := 3.4
const KEEPS_MAD := 7.0

var shell: RinkShell
var _inside := RinkShell.LANE
var _pace := 1.0
var _at := 0.0
var _until_look := 0.0


func settle_in() -> void:
	_inside = RinkShell.LANE + randf_range(-SPREAD, SPREAD)
	_pace = randf_range(0.65, 1.25)
	_wait = 0.0


func go_home() -> void:
	var place := shell.lane_place(home, _inside)
	_dummy.place_at(place.origin + Vector3.UP * 0.2, place.basis.get_euler().y)
	_fuming = 0.0
	_foe = null
	_hits.clear()
	_dummy.grudge = null
	_dummy.is_angry = false


func measure(_point: Vector3) -> bool:
	return false


func _physics_process(delta: float) -> void:
	_since_hit += delta
	_until_next_brawl -= delta
	_tired -= delta
	_until_look -= delta
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	_dummy.is_holding = false
	_dummy.swing_held = false
	_dummy.pace = 1.0
	if _dummy.grudge and not is_instance_valid(_dummy.grudge):
		_dummy.grudge = null
	if _dummy.state != Dummy.State.ON_FOOT:
		return
	if _dummy.held:
		_dummy.use_item()
	elif _foe:
		_beat_up(delta)
	elif _fuming > 0.0:
		_fume(delta)
	elif _cheer_left > 0.0:
		_cheer(delta)
	elif not _mind_the_karts():
		_skate(delta)


## Swings from side to side, one foot after the other.
func _skate(delta: float) -> void:
	_dummy.is_angry = false
	_wait += delta
	if _until_look <= 0.0:
		_until_look = 0.4
		_at = shell.along_lane(_dummy.global_position)
	_at += _pace * Dummy.RUN_SPEED * delta
	var goal := shell.lane_place(_at + LOOKS_AHEAD, _inside + sin(_wait * 2.6) * 0.8).origin
	_walk_to(goal, _pace, delta)


func _beat_up(delta: float) -> void:
	_fight_left -= delta
	if not is_instance_valid(_foe) or _foe.kart or _fight_left < 0.0 or _foe.global_position.distance_to(_dummy.global_position) > FIGHT_DISTANCE:
		_foe = null
		_tired = TIRED_SECONDS
		return
	_dummy.is_angry = true
	if _foe.global_position.distance_to(_dummy.global_position) > 3.0:
		_walk_to(_foe.global_position, FURIOUS, delta)
	else:
		_brawler.fight(_foe, delta)


## Shows its fists, but never waits in anyone's way: it has no road to wait on.
func _on_launched(by: Dummy) -> void:
	super(by)
	_dummy.grudge = null
	if by and by.kart == null:
		_start_fight(by)
		_fight_left = KEEPS_MAD
