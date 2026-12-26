class_name BreakRoom
extends Level
## Where everyone waits between races: a bar, weapons, and no rules. Walking
## into one of the race doors goes to that race.

## The host, or a player alone, stood in a race door long enough.
signal door_taken(which: int)

## A shutter rolls up when the host is this close to it.
const DOOR_REACH := 3.2
const DOOR_SPEED := 4.5
const DOOR_HEIGHT := 2.55
## How far behind the wall the race starts.
const THROUGH := 2.6
const WARDROBE_REACH := 0.9
const WARDROBE_SECONDS := 0.5
## Regulars this close to a fight may join in.
const HEARD_FROM := 9.0
const SIP_SECONDS := 5.5

var _patrons: Array[Dummy] = []
var _mugs: Array[Node3D] = []
var _has_left := false
var _in_wardrobe := 0.0
var _shop := ShopPage.new()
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
		patron.look = Outfit.random(0.35, 40 + i)
		_patrons.append(patron)
		var mug: Node3D = preload("res://breakroom/held_mug.tscn").instantiate()
		add_child(mug)
		_mugs.append(mug)
	# She only pours. Nobody asks her to race.
	$Bartender/Brain.free()
	super()
	add_child(_shop)
	_shop.closed.connect(_leave_wardrobe)
	_shop.tried_on.connect(func(look: int) -> void: player.look = look)
	_shop.chosen.connect(change_look)
	_shop.turned.connect(func(by: float) -> void: $FollowCamera.yaw += by)


func first_kart() -> Kart:
	return null


## In a loose crowd by the entrance.
func spot(slot: int) -> Vector3:
	@warning_ignore("integer_division")
	return $Entrance.global_position + Vector3((slot % 4) * 1.4 - 2.1, 0.0, (slot / 4) * 1.4)


## A few to get someone started, and one that takes some reaching.
func coin_spots() -> Array:
	return [
		[Vector3(-13.8, 0.7, 10.0), Coins.SILVER], [Vector3(13.8, 0.7, -10.0), Coins.SILVER], [Vector3(-13.8, 0.7, -10.2), Coins.SILVER],
		[Vector3(10.5, 0.7, 9.8), Coins.SILVER], [Vector3(-6.0, 0.6, 5.6), Coins.SILVER], [Vector3(0.0, 0.7, -9.6), Coins.GOLD],
	]


func player_arrived(id: int, _dummy: Dummy, _slot: int) -> void:
	$Pool.show_to(id)


func _process(delta: float) -> void:
	super(delta)
	_drink()
	_move_shutters(delta)
	_watch_wardrobe(delta)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var is_down := dummy.state == Dummy.State.LIMP
		if is_down and not _was_down.get(dummy, false):
			_incidents += 1
			_sign.text = str(_incidents)
		_was_down[dummy] = is_down


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server() or _has_left:
		return
	for i in _doors.size():
		if _doors[i].to_local(player.torso.global_position).z < -THROUGH and _is_in_tunnel(player, _doors[i]):
			_has_left = true
			door_taken.emit(i)


## The one who can start races.
func _leader() -> Dummy:
	if sync == null or multiplayer.is_server():
		return player
	return sync.players[1].dummy if 1 in sync.players else null


func _is_in_tunnel(dummy: Dummy, door: Node3D) -> bool:
	var local := door.to_local(dummy.torso.global_position)
	return absf(local.x) < 1.6 and local.z < -0.4 and local.z > -7.0


## They stay up while somebody is underneath or behind.
func _move_shutters(delta: float) -> void:
	var leader := _leader()
	for door in _doors:
		var is_open := leader != null and leader.torso.global_position.distance_to(door.global_position) < DOOR_REACH
		for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
			is_open = is_open or _is_in_tunnel(dummy, door)
		var shutter: Node3D = door.get_node("Shutter")
		shutter.position.y = move_toward(shutter.position.y, DOOR_HEIGHT if is_open else 0.0, DOOR_SPEED * delta)
		door.get_node("Block/Shape").set_deferred("disabled", shutter.position.y > DOOR_HEIGHT * 0.6)


## Standing on the mat in front of the mirror opens the shop.
func _watch_wardrobe(delta: float) -> void:
	var gap := player.global_position.distance_to($Wardrobe.global_position)
	if _shop.visible:
		if player.state != Dummy.State.ON_FOOT or gap > WARDROBE_REACH * 2.5:
			_shop.close()
	elif gap > WARDROBE_REACH or player.state != Dummy.State.ON_FOOT:
		_in_wardrobe = 0.0
	elif _in_wardrobe >= 0.0 and _input.is_listening:
		_in_wardrobe += delta
		if _in_wardrobe > WARDROBE_SECONDS:
			# Not again until they have stepped off it.
			_in_wardrobe = -1.0
			_enter_wardrobe()


func _enter_wardrobe() -> void:
	set_listening(false)
	$FollowCamera.yaw = -PI / 2.0
	player.global_rotation = Vector3(0, -PI / 2.0, 0)
	$Wardrobe/Camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_shop.open()


func _leave_wardrobe() -> void:
	$FollowCamera.make_current()
	set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
