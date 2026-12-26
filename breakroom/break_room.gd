class_name BreakRoom
extends Level
## Where everyone waits between races: a bar, weapons, and no rules. Walking
## into one of the race doors goes to that race.

## The host, or a player alone, stood in a race door long enough.
signal door_taken(which: int)

const DOOR_SECONDS := 1.2
const DOOR_REACH := 1.5
## Regulars this close to a fight may join in.
const HEARD_FROM := 9.0
const SIP_SECONDS := 5.5

var _patrons: Array[Dummy] = []
var _mugs: Array[Node3D] = []
var _in_door := 0.0
var _incidents := 0
var _was_down := {}

@onready var _doors: Array[Node3D] = [$Doors/LabTrack, $Doors/TestArea]
@onready var _sign: Label3D = $Incidents/Count


func _ready() -> void:
	add_to_group("crowd")
	var stools := $PatronStools.get_children()
	for i in stools.size():
		var patron: Dummy = $Patrons.get_child(i)
		patron.stool = stools[i].global_position
		_patrons.append(patron)
		var mug: Node3D = preload("res://breakroom/held_mug.tscn").instantiate()
		add_child(mug)
		_mugs.append(mug)
	# She only pours. Nobody asks her to race.
	$Bartender/Brain.free()
	super()


func first_kart() -> Kart:
	return null


## In a loose crowd by the entrance.
func spot(slot: int) -> Vector3:
	@warning_ignore("integer_division")
	return $Entrance.global_position + Vector3((slot % 4) * 1.4 - 2.1, 0.0, (slot / 4) * 1.4)


func _process(delta: float) -> void:
	super(delta)
	_drink()
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var is_down := dummy.state == Dummy.State.LIMP
		if is_down and not _was_down.get(dummy, false):
			_incidents += 1
			_sign.text = str(_incidents)
		_was_down[dummy] = is_down


func _physics_process(delta: float) -> void:
	super(delta)
	if multiplayer.is_server():
		_watch_doors(delta)


## Everyone's own PC does this, since nothing depends on it.
func _drink() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in _patrons.size():
		var patron := _patrons[i]
		var share := fposmod(now / SIP_SECONDS + i * 0.37, 1.0)
		patron.sip = smoothstep(0.0, 0.12, share) * (1.0 - smoothstep(0.32, 0.44, share))
		_mugs[i].visible = patron.is_sitting()
		if _mugs[i].visible:
			var facing := Basis(Vector3.UP, patron.global_rotation.y) * Basis(Vector3.RIGHT, 1.1 * patron.sip)
			_mugs[i].global_transform = Transform3D(facing, patron.hand_drawn_at() + facing * Vector3(-0.06, 0.02, -0.1))


func _watch_doors(delta: float) -> void:
	var which := -1
	for i in _doors.size():
		if player.state == Dummy.State.ON_FOOT and player.global_position.distance_to(_doors[i].global_position) < DOOR_REACH:
			which = i
	_in_door = _in_door + delta if which >= 0 else 0.0
	for i in _doors.size():
		# The shutter rolls up while someone waits.
		_doors[i].get_node("Shutter").position.y = 2.6 * smoothstep(0.0, DOOR_SECONDS, _in_door if i == which else 0.0)
	if _in_door > DOOR_SECONDS:
		_in_door = -INF
		door_taken.emit(which)


## Whoever sees a punch nearby may feel like throwing one too.
func see_punch(by: Dummy, victim: Dummy) -> void:
	for patron in _patrons:
		if patron != by and patron != victim and patron.global_position.distance_to(victim.global_position) < HEARD_FROM:
			patron.get_node("Brain").hear_fight(by, victim)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(spot(0), 0.0)


func show_players() -> void:
	super()
	_online_label.text += "\nEsc: race settings and start" if multiplayer.is_server() else "\nWaiting for the host to pick a race"
