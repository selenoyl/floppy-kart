class_name Training
extends Level
## Where new dummies learn everything a race asks of them. Each room teaches one
## thing, and its door opens once the player has done it. The boards on the walls
## say how. Only for one player.

signal race_over

enum Room { MOVE, PUNCH, THROW, LIMP, DRIVE, DRIFT, POWERUP, TRICK, STEAL, EXIT }

## On foot this far along, the player has made it over the barrier.
const OVER_THE_BARRIER := -9.0
const THROWN_SPEED := 3.0
const HALL_FLOOR := -4.0
const EXIT_AT := -292.0
const SECONDS_AFTER := 3.0
## The learner driver goes round in circles in here.
const CIRCLES_ROUND := Vector3(0, HALL_FLOOR, -256)
const CIRCLE := 9.0

var room := Room.MOVE

var _held: Node3D
var _had_item := false
var _is_done := false
## Where people who fall out of the world come back, by room.
var _starts: Array[Vector3] = []
## The labels with keys on them: what they say, and what they say for a controller.
var _keys := {}
var _is_for_pad := false

@onready var _gates: Array[Node] = $Gates.get_children()
@onready var _learner: Dummy = $People/Learner
@onready var _learners_kart: Kart = $Karts/Learners


func _ready() -> void:
	for spot_: Marker3D in $Starts.get_children():
		_starts.append(spot_.global_position)
	super()
	_learner.get_in(_learners_kart)
	_find_keys()


func first_kart() -> Kart:
	return null


func spot(_slot: int) -> Vector3:
	return $Starts.get_child(0).position


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.FLOOR


func is_done(_dummy: Dummy) -> bool:
	return false


## The keys on the signs, to be renamed whenever a controller is picked up or
## put down.
func _find_keys() -> void:
	for letter: Label3D in find_children("Letter*", "Label3D", true, false):
		var row := letter.name.trim_prefix("Letter").get_slice("_", 0)
		var keys := letter.get_parent().find_children("Letter%s_*" % row, "Label3D", false, false)
		_keys[letter] = [letter.text, _on_pad(letter.text, keys.size(), keys.find(letter))]
	_name_keys()


## Several keys in a row are one stick or two triggers.
static func _on_pad(key: String, many: int, which: int) -> String:
	if many == 4:
		return ["", "LEFT", "STICK", ""][which]
	if key in ["W", "S"]:
		return "RT" if key == "W" else "LT"
	if key in ["A", "D"]:
		return "◄" if key == "A" else "►"
	return Gamepad.CALLED.get(key, key)


func _name_keys() -> void:
	_is_for_pad = Gamepad.is_used
	for letter: Label3D in _keys:
		letter.text = _keys[letter][int(_is_for_pad)]


func _physics_process(delta: float) -> void:
	super(delta)
	if _is_for_pad != Gamepad.is_used:
		_name_keys()
	_drive_in_circles()
	if room < Room.EXIT:
		if _has_done(room):
			_gates[room].open()
			room = (room + 1) as Room
	elif not _is_done and player.global_position.z < EXIT_AT:
		_graduate()
	_held = player.held
	_had_item = player.item != Item.Kind.NONE


func _has_done(what: Room) -> bool:
	match what:
		Room.MOVE:
			return player.global_position.z < OVER_THE_BARRIER
		Room.PUNCH:
			return $People/Sparring.state == Dummy.State.LIMP
		Room.THROW:
			return is_instance_valid(_held) and player.held == null and _speed_of(_held) > THROWN_SPEED
		Room.LIMP:
			return player.global_position.y < HALL_FLOOR + 1.6 and (player.state == Dummy.State.LIMP or player.is_on_floor())
		Room.DRIVE:
			return player.kart != null and player.state == Dummy.State.DRIVING
		Room.DRIFT:
			return player.kart != null and player.kart.has_boost(Kart.Boost.DRIFT)
		Room.POWERUP:
			return _had_item and player.item == Item.Kind.NONE
		Room.TRICK:
			return player.kart != null and player.kart.has_boost(Kart.Boost.TRICK)
		Room.STEAL:
			return player.kart == _learners_kart and player.state == Dummy.State.DRIVING
	return false


static func _speed_of(thing: Node3D) -> float:
	if thing is RigidBody3D:
		return thing.linear_velocity.length()
	return thing.torso.linear_velocity.length() if thing is Dummy else 0.0


## Slow and careful, until somebody pulls them out.
func _drive_in_circles() -> void:
	if _learner.kart != _learners_kart or _learner.state != Dummy.State.DRIVING:
		return
	var from := _learners_kart.global_position - CIRCLES_ROUND
	var goal := CIRCLES_ROUND + from.slide(Vector3.UP).normalized().rotated(Vector3.UP, 0.5) * CIRCLE
	var way := (goal - _learners_kart.global_position).slide(Vector3.UP)
	_learners_kart.steer = clampf((-_learners_kart.global_basis.z).signed_angle_to(way, Vector3.UP) * 2.0, -1.0, 1.0)
	_learners_kart.throttle = 0.22 if room == Room.STEAL else 0.0


func _graduate() -> void:
	_is_done = true
	$Finish.play()
	for burst: CPUParticles3D in $Confetti.get_children():
		burst.emitting = true
	Feats.add("trained")
	await get_tree().create_timer(SECONDS_AFTER, false).timeout
	race_over.emit()


func _rescue_kart(kart: Kart) -> void:
	kart.place_at(_starts[clampi(room, Room.DRIVE, Room.EXIT)] + Vector3.UP * 0.7, 0.0)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(_starts[room], 0.0)
