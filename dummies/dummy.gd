class_name Dummy
extends CharacterBody3D
## A crash test dummy. While upright its parts are posed by code; when hit they
## become a ragdoll until it gets back up.
## Set move_input from outside (player, AI or network).

signal kart_changed(kart: Kart)
## Hit by a kart. By is whoever was driving it, if anyone.
signal launched(by: Dummy)
## Run over, punched, picked up or robbed by someone.
signal wronged(by: Dummy)
signal punched(by: Dummy)

enum State { ON_FOOT, GETTING_IN, DRIVING, GETTING_OUT, LIMP, GETTING_UP }

const RUN_SPEED := 6.5
const GROUND_ACCELERATION := 26.0
const AIR_ACCELERATION := 9.0
const JUMP_SPEED := 7.5
## Up and down ladders, how far out from the rungs, and to either side.
const LADDER_SPEED := 3.2
const OFF_LADDER := 0.33
const LADDER_REACH := Vector2(0.5, 0.75)
const TURN_RESPONSE := 12.0
## How far the head turns, in radians, and where the body starts to follow.
const MOST_LOOK := 1.25
const MOST_NOD := 0.7
const BODY_FOLLOWS_AT := 1.0
const TOO_FAR_BEHIND := 2.0
const LOOK_RESPONSE := 14.0
## The camera looks down a little when the view is level.
const CAMERA_TILT := 0.25
## A kart closing in faster than this knocks the dummy down.
const KNOCKDOWN_SPEED := 5.0
## Landing faster than this knocks the dummy down.
const HARD_LANDING_SPEED := 15.0
const JET_SPEED := 13.0
const JET_CLIMB := 3.6
const JET_ACCELERATION := 24.0
const JET_SWERVE := 4.5
## Losing this much speed at once hurts.
const JET_CRASH := 7.0
const MIN_LIMP_SECONDS := 1.5
const MAX_LIMP_SECONDS := 6.0
## Nothing throws anyone faster than this.
const FASTEST_LIMP := 60.0
const GET_UP_SECONDS := 0.45
const CLIMB_SECONDS := 0.55
const CLIMB_HEIGHT := 0.75
## A limp body flying into someone faster than this knocks them down too.
const BOWLED_OVER_SPEED := 5.0
const SECONDS_BETWEEN_LAUNCHES := 0.4
const REACH := 2.4
const CHUTE_FALL := 4.6
const CHUTE_SPEED := 8.5
const CHUTE_DRAG := 14.0
const CHUTE_BRAKES := 40.0
const CHUTE_OPENS_AT := 3.0
const CHUTE_ROOM := 7.0
const BAIL_OUT_SPEED := 7.0
## Being thrown out again right after getting in is no fun.
const SAFE_SECONDS_IN_KART := 3.0
const HIP_HEIGHT := 0.6
const STUNT_HEIGHT := 0.95
const STOOL_LIFT := 0.24
const SEATED_HIP_HEIGHT := 0.09
## What it gets up on without a jump, and how far onto it one step goes.
const STEP := 0.45
const STEP_LENGTH := 0.15
const WORLD := 1
const KARTS := 2
const PEOPLE := 4
const PARTS := 8
const KART_SHELLS := 16
## Light loose things, like cones. Karts plough through these without slowing.
const PROPS := 32
## The sea, which only boats notice.
const WATER := 64
## Only wheels notice it, see IslandGround.
const DITCHES := 256
## Only boats notice it: straight sides on things that they would slide up on.
const HULLS := 512
## Where the feet are when afloat, and how fast that is.
const AFLOAT := -0.95
const SWIM_SPEED := 0.6
const HEAVIEST_CARRY := 50.0
const CARRY_HEIGHT := 1.95
const SLIP_SPEED := 4.0
const CARRY_SLOWDOWN := 0.75
const THROW_SPEED := 12.0
## After being shaken off a kart.
const SECONDS_BEFORE_GRABBING_AGAIN := 0.6
const HAND_REACH := 0.65
## Being dragged further than this from the grip tears the hand loose.
const GRIP_BREAKS_AT := 1.2
## Time for the hands to lunge in before the grip can break.
const LUNGE_SECONDS := 0.4
## How long to hang on before the driver comes out.
const PULL_OUT_SECONDS := 2.0
## The same for lifting someone who is standing up, or lying down.
const LIFT_SECONDS := 1.4
const LIFT_LIMP_SECONDS := 0.8
const GRIP_SLIPS_AT := 1.9
const GRIPPED_SLOWDOWN := 0.25
const WINDING_SLOWDOWN := 0.6
const STAGGER_SECONDS := 0.45
## How fast a jab sends someone stumbling back, and up.
const JAB_PUSH := 6.5
const JAB_LIFT := 2.4
## A jab hurts 1, a haymaker 2 to 3.5. This much at once and a dummy comes apart.
const MOST_HURT := 7.5
## An arm or a leg comes off when it has been hurt this much.
const LIMBS_OFF_AT: Array[float] = [2.8, 4.6, 6.2]
const SECONDS_WITHOUT_LIMBS := 14.0
const ARM_L := 1
const ARM_R := 2
const LEG_L := 4
const LEG_R := 8
const LIMBS := {ARM_L: ["ArmL", "ForearmL"], ARM_R: ["ArmR", "ForearmR"], LEG_L: ["ThighL", "ShinL"], LEG_R: ["ThighR", "ShinR"]}
## Around the ball to where the shot is from.
const SHOT_WALK_SPEED := 4.0
const HOP_SPEED := 0.68
const HOP_HEIGHT := 0.24
const AIMING_SLOWDOWN := 0.6
const CROUCHING_SLOWDOWN := 0.5
const MOST_PELTED := 6.0
const HEALS_PER_SECOND := 0.35
const SECONDS_IN_PIECES := 2.3
## Getting back together takes a bit longer than getting up.
const REASSEMBLE_SECONDS := 0.8
## Nobody can be punched again right after getting up.
const SAFE_SECONDS_ON_FEET := 0.5
## The room a kart takes up, including the hollow part people sit in.
const KART_SPACE := AABB(Vector3(-0.75, -0.4, -1.1), Vector3(1.5, 1.35, 2.2))
## Turning at least this fast for this long shakes off anyone hanging on.
const SHAKE_OFF_TURN := 1.0
const SHAKE_OFF_SECONDS := 0.7
## Violent hits can pull joints apart; past this gap they snap back.
const MOST_JOINT_GAP := 0.08
const PART_HITS := WORLD | PROPS | PEOPLE | PARTS | KART_SHELLS

## The hips take this much of any lean, and the waist does the rest.
const HIPS_SHARE := 0.3
## A landing at this speed hardly bends the knees.
const SOFT_LANDING_SPEED := 2.0
## Which part each part hangs from. Legs hang from the root so that leaning the
## body does not swing them.
const PARENTS := {
	"Hips": "", "Torso": "Hips", "Head": "Torso",
	"ArmL": "Torso", "ForearmL": "ArmL", "ArmR": "Torso", "ForearmR": "ArmR",
	"ThighL": "", "ShinL": "ThighL", "ThighR": "", "ShinR": "ThighR",
}

## Mid-air pose for climbing in and out: arms up, knees tucked.
const CLIMB_ANGLES := {
	"Torso": Vector3(-0.45, 0, 0.1), "Head": Vector3(0.3, 0, 0),
	"ArmL": Vector3(1.2, 0, -0.9), "ForearmL": Vector3(0.6, 0, 0),
	"ArmR": Vector3(0.9, 0, 1.2), "ForearmR": Vector3(0.4, 0, 0),
	"ThighL": Vector3(1.9, 0, -0.25), "ShinL": Vector3(-1.5, 0, 0),
	"ThighR": Vector3(1.0, 0, 0.35), "ShinR": Vector3(-1.2, 0, 0),
}

@export var paint := Color(0.98, 0.78, 0.1):
	set(value):
		paint = value
		if is_node_ready():
			DummySkin.put_on(self)

## The color of its team, instead of its own.
var uniform := Color.TRANSPARENT:
	set(value):
		if value != uniform:
			uniform = value
			if is_node_ready():
				DummySkin.put_on(self)

## Putting a new magazine in.
var is_loading := false
## Aiming on another PC.
var aims_there := false
## The player looks out of these eyes.
var looks_out := false
## How far the arms have the gun up at the eyes, and how they are turned for that.
var _raised := 0.0
var _reaches := {}
## The same for hands on a wheel or on a gun that is bolted down.
var _holding := 0.0
const RAISE_SECONDS := 0.15
const HOLD_SECONDS := 0.25
const UPPER_ARM := 0.27
const LOWER_ARM := 0.3

@onready var item_view: Node3D = get_node_or_null("Parts/Torso/ItemView")

## Not for whoever looks out of its eyes: they only see their arms. See ViewArms.
var shows_body := true:
	set(value):
		if value != shows_body:
			shows_body = value
			for part: Node3D in _parts.values():
				# Its shadow stays.
				part.get_node(DummySkin.NODE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## How much hitting this dummy slows a kart down.
@export var hit_cost := 38.0
## Nothing knocks this one over. Karts come off worse.
@export var is_unmovable := false

## Went limp on purpose, so nothing falls out of its pockets.
var flopped := false
## What it wears and how good its kart is, as one number. See Outfit and Upgrades.
var look := 0:
	set(new_look):
		if new_look != look:
			look = new_look
			if is_node_ready():
				DummySkin.put_on(self)
## Some are too old to sway about much. From 0 to 1.
@export var bendiness := 1.0

## Shows the parts named "Angry...", such as eyebrows.
var is_angry := false:
	set(value):
		if value != is_angry:
			is_angry = value
			if is_node_ready():
				DummySkin.put_on(self)
## Holds on to this driver's kart instead of being knocked down by it.
var grudge: Dummy
## Jumps onto any kart about to run it over.
var catches_rides := false
## Whether the sea is at 0 here. People then float instead of sinking.
var swims := false
## Whether the level keeps track of how hurt people are, see Level.hurt. Then
## punches don't add up here.
var has_health := false
## Runs this many times faster than usual.
var pace := 1.0
## Direction to run in, flat, length 0 to 1.
var move_input := Vector3.ZERO
## Where the dummy is looking, for throwing.
var aim := Vector3.FORWARD
## Whether the head turns to where it aims while on foot, as players' do.
var follows_aim := false
## How far the head should be turned up and to the left, and how far it is.
var look_wanted := Vector2.ZERO
## Which way a passenger stands, compared to the kart.
var _facing := 0.0
var _look := Vector2.ZERO
## Reaching out to grab, or hanging on to a kart. Things picked up stay in hand
## after letting go of the button; pressing it again drops them.
var grab_held := false
## Staying limp on purpose.
var limp_held := false
## Winding up a punch for as long as this is on.
var swing_held := false
var crouch_held := false
## The physics frame it last fired a gun in, which gives it away.
var fired_in := -10000
var fists := Fists.new(self)
## Somebody is lifting this dummy, who can hardly walk like that.
var is_gripped := false
## All the parts have come off. They snap back on when it gets up.
var is_in_pieces := false
## True while someone is carrying this dummy.
var is_carried := false
## The loose thing or body part being carried, if any.
var held: RigidBody3D
## The kart this dummy is hanging on to, if any.
var hanging_on: Kart
## How far along pulling the driver out or lifting someone is, from 0 to 1.
var pull_progress := 0.0
var state := State.ON_FOOT
var kart: Kart
## The landing boat it stands in, and moves along with. Online, places are sent
## as seen from there.
var aboard: Kart
var _deck := Vector3.ZERO
var _is_on_deck := false
## How fast the boat went there, and which way it pointed.
var _boat_speed := Vector3.ZERO
var _boat_yaw := 0.0
## Which place in it: 0 is behind the wheel, and from 1 are for passengers.
var spot := 0
## Online: the host decides when this dummy is knocked down and gets back up.
var obeys_host := false
## Online: someone else's dummy, only copying what the host says.
var is_puppet := false
## Online: whether the host says something is in this dummy's hands.
var is_holding := false

## The item in this dummy's pocket. Items runs what it does.
var item := Item.Kind.NONE
## What they bought at the armory. See Arsenal.
var kit := 0
## Only racers pick items up.
var takes_items := false
var is_blowing := false
var is_fizzing := false
## Strapped to a burning jetpack.
var is_jetting := false
## Where the level hands out parachutes, everyone who falls from high up has one.
var has_chute := false:
	set(value):
		if value and not has_chute:
			add_child(Chute.new(self))
		has_chute = value
var is_under_chute := false
## Safe from the next thing that would throw this dummy out.
var is_wrapped := false
## Has a pie in the face, for this many more seconds.
var is_pied := false
var pied_left := 0.0
## Where this one sits down for a drink, if anywhere.
var stool := Vector3.INF
var stool_yaw := 0.0
## From 0 to 1, how high the mug is.
var sip := 0.0
## The ball about to be hit, and the pool table or golf course it is on.
var pool_ball := Vector3.INF
var ball_belongs_to: Node3D
## Where to stand for that shot, or INF to stay put.
var shot_spot := Vector3.INF
## How far a player has dragged the mouse back, up to 1. Below 0 for robots, who
## hold the button instead. See Fists.
var pull := -1.0
## How far the body turns to the right of where it aims, as golfers do for a putt.
var stance := 0.0
var _pelted := 0.0
## Using the item behind instead of in front.
var aims_back := false
## Seconds left of whichever item is running.
var item_left := 0.0

var _parts := {}
var _rest := {}
var _pivots := {}
var _state_time := 0.0
var _stride := 0.0
var _puppet_on_floor := true
var _lean := Vector2.ZERO
var _bendy := Bendy.new()
var _sway := randf() * 60.0
var _was_on_floor := true
var _fall_speed := 0.0
var _lean_speed := Vector2.ZERO
var _last_velocity := Vector3.ZERO
var _limp_pose := {}
var _held_person: Dummy
## The person being lifted, until they are up.
var _lifting: Dummy
## Can't walk properly for this long after being punched.
var _stagger := 0.0
var _hurt := 0.0
## Which arms and legs are missing. They fly off, and pop back on later.
var lost := 0:
	set(new_lost):
		for limb: int in LIMBS:
			if (new_lost ^ lost) & limb == 0:
				continue
			var is_off := new_lost & limb != 0
			if is_off and is_inside_tree() and not is_in_pieces:
				LooseLimb.throw(self, LIMBS[limb], velocity * 0.5 + _random_vector(3.0) + Vector3.UP * 5.5)
			for part: String in LIMBS[limb]:
				_parts[part].visible = not is_off
				if state == State.LIMP:
					_parts[part].collision_layer = 0 if is_off else PARTS
					_parts[part].collision_mask = 0 if is_off else PART_HITS
		lost = new_lost
var _limbs_back_in := 0.0
var _get_up_seconds := GET_UP_SECONDS
var _grab_wait := 0.0
var _grab_was_held := false
## After a throw or drop, the button must come up before grabbing again.
var _grab_used_up := false
## Where each hand grips the kart, in the kart's own space.
var _grips := {}
var _shaken := 0.0
## The limp pose to swing up from when climbing in off the side of a kart.
var _swing_pose := {}
var _limp_seconds := MIN_LIMP_SECONDS
var _climb_start := Transform3D.IDENTITY
var _climb_end := Transform3D.IDENTITY
var _seated_angles := {}
## The kart each part still overlaps after being thrown out of it.
var _clearing_kart: Kart
var _parts_clearing: Array[RigidBody3D] = []

@onready var torso: RigidBody3D = $Parts/Torso
@onready var _capsule: CollisionShape3D = $Capsule


func _ready() -> void:
	for part: RigidBody3D in $Parts.get_children():
		_parts[part.name] = part
		_rest[part.name] = part.transform
		_pivots[part.name] = Vector3(0, HIP_HEIGHT, 0)
		for other: RigidBody3D in $Parts.get_children():
			part.add_collision_exception_with(other)
	for joint: Node3D in $Joints.get_children():
		_pivots[joint.name] = joint.position
	DummySkin.put_on(self)
	_pose(_standing_angles(), global_transform)
	_reset_interpolation()
	_rest_parts()


## What was picked at the wardrobe, or else the color it came in.
func skin_color() -> Color:
	return uniform if uniform.a > 0.0 else Outfit.dyed(look, Outfit.Dye.BODY, paint)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_grab_wait = maxf(_grab_wait - delta, 0.0)
	_stagger = maxf(_stagger - delta, 0.0)
	_hurt = maxf(_hurt - HEALS_PER_SECOND * delta, 0.0)
	_pelted = maxf(_pelted - delta, 0.0)
	if lost and not obeys_host and not has_health:
		_limbs_back_in -= delta
		if _limbs_back_in <= 0.0 and state != State.LIMP:
			lost = 0
	_update_grab(delta)
	_check_chute()
	if state == State.ON_FOOT:
		fists.run(delta)
	else:
		fists.stop()
	match state:
		State.ON_FOOT:
			if is_puppet:
				_pose_on_foot(_puppet_on_floor, delta)
			elif is_jetting:
				aboard = null
				_jet_about(delta)
			elif aboard or _steps_aboard():
				_walk_aboard(delta)
			else:
				_walk(delta)
			if not obeys_host:
				_check_for_karts()
				_check_for_flying_bodies()
		State.GETTING_IN:
			_climb_in()
		State.DRIVING:
			_ride(delta)
		State.GETTING_OUT:
			_climb_out()
			_check_for_karts()
		State.LIMP:
			_flop()
			_check_for_karts()
		State.GETTING_UP:
			_get_up()
			_check_for_karts()


## Whether there is something under its feet.
func has_footing() -> bool:
	return _is_on_deck if aboard else is_on_floor()


## Moves the dummy, on its feet, to a point.
func place_at(point: Vector3, yaw: float) -> void:
	aboard = null
	fists.stop()
	_leave_kart()
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	velocity = Vector3.ZERO
	_stand_up()
	_pose(_standing_angles(), global_transform)
	_reset_interpolation()


## Online: changes to the state the host says this dummy is in.
func obey(new_state: State, new_kart: Kart, new_spot: int, point: Vector3, yaw: float, speed: Vector3) -> void:
	var boat: Kart = null
	if new_kart and new_state not in [State.GETTING_IN, State.DRIVING]:
		boat = new_kart
		var place := deck_of(boat) * Transform3D(Basis(Vector3.UP, yaw), point)
		point = place.origin
		yaw = place.basis.get_euler().y
	if new_state in [State.GETTING_IN, State.DRIVING]:
		if kart == new_kart and spot == new_spot:
			return
		if state == State.DRIVING and new_state == State.DRIVING and kart == new_kart:
			_move_to(new_spot)
		elif state == State.LIMP:
			_swing_in(new_kart)
		elif new_state == State.DRIVING:
			get_in(new_kart, new_spot)
		else:
			_leave_kart()
			_start_climbing_in(new_kart, new_spot)
	elif new_state == State.LIMP:
		go_limp(speed)
	elif kart:
		if new_state == State.GETTING_OUT:
			_start_climbing_out(Transform3D(Basis(Vector3.UP, yaw), point), boat)
		else:
			place_at(point, yaw)
	elif state == State.LIMP:
		get_up_at(point, yaw)
	elif new_state == State.GETTING_OUT and state == State.ON_FOOT and aboard and boat == null:
		_hop_to(Transform3D(Basis(Vector3.UP, yaw), point))
	if new_state == State.ON_FOOT and state == State.ON_FOOT and boat != aboard:
		aboard = null
		if boat:
			_step_aboard(boat, deck_of(boat).affine_inverse() * point)


## Online: moves someone else's dummy along with where the host has it.
func follow(point: Vector3, yaw: float, speed: Vector3, on_floor: bool) -> void:
	_puppet_on_floor = on_floor
	if state == State.LIMP:
		if hanging_on:
			return
		var gap := point - torso.global_position
		shift(gap if gap.length() > 3.0 else gap * 0.2)
		torso.linear_velocity = torso.linear_velocity.lerp(speed, 0.3)
	elif aboard and state == State.ON_FOOT:
		_deck = point
		_is_on_deck = on_floor
		var there := deck_of(aboard)
		velocity = speed + _speed_of_deck(there)
		global_transform = Transform3D(Basis(Vector3.UP, yaw + there.basis.get_euler().y), there * point)
	elif state in [State.ON_FOOT, State.GETTING_UP]:
		velocity = speed
		global_transform = Transform3D(Basis(Vector3.UP, yaw), point)


## Online: hangs on to a kart because the host says so. Null lets go.
func hang_on_to(which: Kart) -> void:
	if which == hanging_on:
		return
	let_go()
	if which and state == State.LIMP:
		_grip(which)


## Online: where to tell other PCs this dummy is, or is climbing out to.
func place_to_share() -> Transform3D:
	if state == State.GETTING_OUT:
		return _climb_end
	if aboard:
		return Transform3D(Basis(Vector3.UP, global_rotation.y - deck_of(aboard).basis.get_euler().y), _deck)
	return global_transform


## Online: the speed that goes with it.
func speed_to_share() -> Vector3:
	return velocity - _boat_speed if aboard else velocity


## Lets go of everything before being removed from the game.
func leave_world() -> void:
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		if other._held_person == self:
			other.let_go()
	let_go()
	_stop_clearing()
	_leave_kart()


## Moves the dummy without disturbing what it is doing.
func shift(offset: Vector3) -> void:
	if aboard:
		_deck += offset
		return
	global_position += offset
	if state == State.LIMP:
		for part: RigidBody3D in _parts.values():
			part.global_position += offset


func jump() -> void:
	if is_climbing and state == State.ON_FOOT:
		# Off to the back.
		_ladder_wait = 0.5
		velocity = _ladder[1] * 3.0 + Vector3.UP * 3.0
		is_climbing = false
		return
	if state == State.ON_FOOT and has_footing():
		velocity.y = JUMP_SPEED + (_boat_speed.y if aboard else 0.0)


## Flops on purpose, keeping whatever speed the dummy has.
func flop() -> void:
	if state == State.DRIVING:
		if not obeys_host:
			_bail_out()
	elif state in [State.ON_FOOT, State.GETTING_UP]:
		go_limp(velocity)
		_limp_seconds = 0.5
		flopped = true


## Uses what is in the dummy's hands. For now that means throwing it.
func use_item() -> void:
	if held == null:
		return
	var throw := velocity * 0.8 + Vector3(aim.x, 0.0, aim.z).normalized() * THROW_SPEED + Vector3.UP * (3.0 + maxf(aim.y, 0.0) * 8.0)
	var thing := held
	var person := _held_person
	let_go()
	_grab_used_up = true
	if person:
		person.fling(throw)
	else:
		thing.linear_velocity = throw
		thing.angular_velocity = _random_vector(8.0)


## Drops whatever is held and lets go of any kart.
func let_go() -> void:
	if held and is_instance_valid(held):
		for body in _held_bodies():
			body.remove_collision_exception_with(self)
			remove_collision_exception_with(body)
	if _held_person:
		_held_person.is_carried = false
	if hanging_on and hanging_on.grabbed_by == self:
		hanging_on.grabbed_by = null
	held = null
	_held_person = null
	hanging_on = null
	if is_instance_valid(_lifting):
		_lifting.is_gripped = false
	_lifting = null
	pull_progress = 0.0
	_shaken = 0.0
	_grips.clear()


## Gets into a nearby kart, heaves a tipped one upright, or gets out.
func interact() -> void:
	if state == State.DRIVING:
		if kart.boat and not kart.is_tipped():
			_stand_in_boat()
		else:
			climb_out()
	elif aboard and state == State.ON_FOOT:
		var place := _nearest_place()
		if place >= 0:
			_start_climbing_in(aboard, place)
	elif hanging_on and hanging_on.driver == null:
		_swing_in(hanging_on)
	elif state == State.ON_FOOT:
		var near := nearest_kart()
		if near == null:
			return
		if near.is_tipped():
			near.flip_upright()
		else:
			_start_climbing_in(near, near.place_for(self))


## The next place in the same kart that is free, or that a robot will give up.
func swap_seat() -> void:
	if state != State.DRIVING or is_puppet:
		return
	var places := kart.riders.size() + 1
	for i in range(1, places):
		var to := (spot + i) % places
		var them := kart.who_is_at(to)
		if them and (not them.has_node("Brain") or them.state != State.DRIVING):
			continue
		var from := spot
		_move_to(to)
		if them:
			them._move_to(from)
		return


func _move_to(new_spot: int) -> void:
	if spot == 0 and kart.driver == self:
		kart.release_controls()
		kart.driver = null
	elif spot and kart.riders[spot - 1] == self:
		kart.riders[spot - 1] = null
	_take_place(kart, new_spot)


## The closest kart within reach with a place for it, or null.
func nearest_kart(reach := REACH) -> Kart:
	var best: Kart = null
	for other: Kart in get_tree().get_nodes_in_group("karts"):
		# Bigger ones can be reached from further off.
		var distance := global_position.distance_to(other.global_position) - (other.size - 1.0) * 1.3 - (1.0 if other.stats.is_fixed else 1.4 if other.stats.flies else 0.0)
		if distance < reach and other.place_for(self) >= 0:
			best = other
			reach = distance
	return best


## Sits in a kart at once, without the climbing animation.
func get_in(new_kart: Kart, new_spot := 0) -> void:
	_leave_kart()
	_stand_up()
	_take_place(new_kart, new_spot)
	state = State.DRIVING
	_state_time = 0.0
	_capsule.disabled = true
	_last_velocity = kart.linear_velocity
	kart_changed.emit(kart)


## Called by the kart when it hits something hard.
func kart_crashed(speed_before: Vector3) -> void:
	if state != State.DRIVING or _state_time < SAFE_SECONDS_IN_KART:
		return
	if is_wrapped:
		# Bouncy, but still in the seat.
		is_wrapped = false
		kart.shift(Vector3.ZERO, Quaternion.IDENTITY, kart.linear_velocity * 0.6 + Vector3.UP * 4.0)
	else:
		go_limp(speed_before * 0.85 + Vector3.UP * 5.0)


## Hit by an explosion or something like it, in or out of a kart.
func knock_out(launch: Vector3) -> void:
	if state == State.LIMP:
		fling(launch)
	elif is_wrapped:
		is_wrapped = false
	elif kart == null or _state_time > SAFE_SECONDS_IN_KART:
		go_limp(launch)


func empty_pockets() -> void:
	item = Item.Kind.NONE
	is_blowing = false
	is_fizzing = false
	is_wrapped = false
	is_jetting = false


## Turns into a ragdoll flying at the given velocity.
func go_limp(launch: Vector3) -> void:
	if state == State.LIMP or is_unmovable:
		return
	_start_clearing(kart)
	_leave_kart()
	aboard = null
	let_go()
	_limp_seconds = MIN_LIMP_SECONDS
	state = State.LIMP
	flopped = false
	_state_time = 0.0
	_capsule.disabled = true
	for part: RigidBody3D in _parts.values():
		part.collision_layer = PARTS if part.visible else 0
		part.collision_mask = PART_HITS if part.visible else 0
		part.freeze = false
	for part: RigidBody3D in _parts.values():
		PhysicsServer3D.body_set_state(part.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, part.global_transform)
		PhysicsServer3D.body_set_space(part.get_rid(), get_world_3d().space)
	fling(launch)


## Limp ones go on tumbling the way they do, only faster or slower.
func push_all(change: Vector3) -> void:
	for part: RigidBody3D in _parts.values():
		part.linear_velocity += change


## Only for limp ones, until told otherwise. See BounceNet.
func pass_through_walls(does_so: bool) -> void:
	for part: RigidBody3D in _parts.values():
		# Lost ones hit nothing anyway.
		if part.collision_mask:
			part.collision_mask = part.collision_mask & ~WORLD if does_so else part.collision_mask | WORLD


## Sends an already limp dummy flying.
func fling(launch: Vector3) -> void:
	_state_time = 0.0
	var tumble := launch.cross(Vector3.UP) * -0.25 + _random_vector(3.0)
	for part: RigidBody3D in _parts.values():
		part.linear_velocity = launch + tumble.cross(part.global_position - torso.global_position)
		part.angular_velocity = tumble + _random_vector(4.0)


## Every ladder of the level that is being played: the foot, which way is away
## from the wall, and how high it goes.
static var ladders: Array = []
var is_climbing := false
var _ladder := []
var _ladder_wait := 0.0


## Whoever walks into a ladder climbs it, and whoever steps off the edge above
## one holds on to it.
func _find_ladder(wanted: Vector3) -> Array:
	if _ladder_wait > 0.0 or is_afloat() or is_under_chute or held or is_holding or aboard:
		return []
	for ladder: Array in ladders:
		var gap := global_position - (ladder[0] as Vector3)
		if gap.y < -0.4 or gap.y > ladder[2]:
			continue
		var out: Vector3 = ladder[1]
		var off := gap.dot(out)
		if off < 0.0 or off > LADDER_REACH.y or absf(gap.dot(out.cross(Vector3.UP))) > LADDER_REACH.x:
			continue
		var push := -wanted.dot(out) / RUN_SPEED
		if push > 0.12 or not is_on_floor() and (is_climbing or gap.y > ladder[2] - 1.2):
			return ladder
	return []


## Pushes someone up, down, or neither, right in front of the rungs.
func _climb_ladder(wanted: Vector3) -> Vector3:
	var out: Vector3 = _ladder[1]
	var gap := global_position - (_ladder[0] as Vector3)
	var push := -wanted.dot(out) / RUN_SPEED
	var beside := out.cross(Vector3.UP)
	var speed := beside * -gap.dot(beside) * 7.0 + out * (OFF_LADDER - gap.dot(out)) * 7.0
	if push > 0.12 and gap.y > _ladder[2] - 0.3:
		# Over the edge at the top.
		speed -= out * 2.5
	return speed.limit_length(3.0) + Vector3.UP * (LADDER_SPEED * signf(push) if absf(push) > 0.12 else 0.0)


## Away from the rungs, or nothing for whoever is not on any.
func off_ladder() -> Vector3:
	return _ladder[1] if is_climbing and _ladder else Vector3.ZERO


## Where the hands are on it for someone with their eyes this high up.
func hands_on_ladder(eyes: float) -> Dictionary:
	if _ladder.is_empty():
		return {}
	var out: Vector3 = _ladder[1]
	var rungs: Vector3 = (_ladder[0] as Vector3) + out * 0.08
	var hands := {}
	for side: float in [-1.0, 1.0]:
		var up := minf(eyes - 0.2 + 0.14 * side * sin(global_position.y * 5.5), rungs.y + _ladder[2] - 0.05)
		hands["L" if side < 0.0 else "R"] = Vector3(rungs.x, up, rungs.z) - out.cross(Vector3.UP) * 0.15 * side
	return hands


## Hand over hand, and one foot after the other.
func _climbing_angles() -> Dictionary:
	var angles := _falling_angles()
	var swing := sin(global_position.y * 5.5)
	angles["Torso"] = Vector3(0.06, 0, 0)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		var up := swing * side
		# Lower for someone looking through its eyes, or there is only arm.
		angles["Arm" + name] = Vector3((1.25 if looks_out else 2.25) + 0.45 * up, 0, -0.1 * side)
		angles["Forearm" + name] = Vector3(0.5 - 0.35 * up, 0, 0)
		angles["Thigh" + name] = Vector3(0.75 - 0.45 * up, 0, 0)
		angles["Shin" + name] = Vector3(-0.95 + 0.45 * up, 0, 0)
	return angles


func _walk(delta: float) -> void:
	var wanted := move_input.limit_length() * RUN_SPEED * pace * _slowdown()
	if shot_spot.is_finite() and PoolTable.is_shooting(self):
		wanted = ((shot_spot - global_position) * Vector3(1, 0, 1) * 9.0).limit_length(SHOT_WALK_SPEED)
	if is_afloat():
		wanted *= SWIM_SPEED
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(wanted, (GROUND_ACCELERATION if is_on_floor() and _stagger == 0.0 else AIR_ACCELERATION) * delta)
	var fall_speed := velocity.y - get_gravity().y * -delta
	if is_under_chute:
		flat = Vector3(velocity.x, 0.0, velocity.z).move_toward(move_input.limit_length() * CHUTE_SPEED, CHUTE_DRAG * delta)
		fall_speed = move_toward(velocity.y, -CHUTE_FALL, CHUTE_BRAKES * delta)
	if is_afloat():
		fall_speed = move_toward(velocity.y, clampf((AFLOAT - global_position.y) * 5.0, -2.0, 3.0), 45.0 * delta)
	velocity = Vector3(flat.x, fall_speed, flat.z)
	_ladder_wait = maxf(_ladder_wait - delta, 0.0)
	_ladder = _find_ladder(wanted) if ladders else []
	is_climbing = not _ladder.is_empty()
	if is_climbing:
		velocity = _climb_ladder(wanted)
		fall_speed = velocity.y
	var was_down := is_on_floor() and not is_climbing
	move_and_slide()
	if was_down and is_on_wall() and wanted.length() > 0.1:
		_step_up(wanted.normalized())
	_slip_off_people()
	if is_on_floor() and fall_speed < -HARD_LANDING_SPEED:
		go_limp(Vector3(flat.x, 2.0, flat.z))
		return
	_kick_loose_things()
	_face(delta)
	_pose_on_foot(is_on_floor(), delta)


## Over a doorstep or a kerb without a jump.
func _step_up(way: Vector3) -> void:
	var there := global_transform
	if test_move(there, Vector3.UP * STEP):
		return
	there.origin += Vector3.UP * STEP
	if test_move(there, way * STEP_LENGTH):
		return
	there.origin += way * STEP_LENGTH
	var landing := KinematicCollision3D.new()
	if test_move(there, Vector3.DOWN * STEP, landing) and landing.get_normal().y > 0.7 and landing.get_collider() is StaticBody3D and landing.get_travel().length() < STEP - 0.05:
		global_position = there.origin + landing.get_travel()


#region Standing in a boat

## Where to count from in a boat, which rocks a little.
static func deck_of(which: Kart) -> Transform3D:
	return which.global_transform * Transform3D(which.boat.basis, Vector3.ZERO)


## Whoever lands in a boat, or walks in over its door, moves along with it.
func _steps_aboard() -> bool:
	for which: Kart in get_tree().get_nodes_in_group("boats"):
		if which.global_position.distance_squared_to(global_position) > 25.0 or which.is_tipped() or has_node("Brain"):
			continue
		var at := deck_of(which).affine_inverse() * global_position
		if which.boat.holds(at) and velocity.y - which.linear_velocity.y < 0.5:
			_step_aboard(which, at)
			return true
	return false


func _step_aboard(which: Kart, at: Vector3) -> void:
	aboard = which
	_deck = at
	_is_on_deck = false
	var there := deck_of(which)
	_boat_yaw = there.basis.get_euler().y
	_boat_speed = _speed_of_deck(there)


func _speed_of_deck(there: Transform3D) -> Vector3:
	return aboard.linear_velocity + aboard.angular_velocity.cross(there * _deck - aboard.global_position)


## In the boat's own space, as if it lay still.
func _walk_aboard(delta: float) -> void:
	var boat := aboard.boat
	if boat == null or aboard.is_tipped():
		aboard = null
		return
	var there := deck_of(aboard)
	var way := velocity - _boat_speed
	var flat := Vector3(way.x, 0.0, way.z)
	flat = flat.move_toward(move_input.limit_length() * RUN_SPEED * pace * _slowdown(), (GROUND_ACCELERATION if _is_on_deck and _stagger == 0.0 else AIR_ACCELERATION) * delta)
	var fall := way.y + get_gravity().y * delta
	var wanted := _deck + there.basis.inverse() * (flat * delta)
	wanted.y = _deck.y + fall * delta
	_boat_speed = _speed_of_deck(there)
	var kept := boat.keep_in(wanted)
	var is_over := wanted.y > LandingBoat.RIM and kept.is_finite() and Vector2(kept.x - wanted.x, kept.z - wanted.z).length() > 0.001
	if not kept.is_finite() or is_over:
		velocity = flat + _boat_speed + Vector3.UP * fall
		var from := aboard
		global_position = there * wanted
		aboard = null
		if from.is_hanging():
			_hop_to(Transform3D(Basis(Vector3.UP, global_rotation.y), from.deck_spot))
		return
	if not kept.is_equal_approx(wanted):
		var moved := there.basis * (kept - _deck) / delta
		flat = Vector3(moved.x, 0.0, moved.z).limit_length(flat.length())
	var ground := boat.floor_at(kept)
	_is_on_deck = kept.y <= ground + 0.02 and fall <= 0.0
	if _is_on_deck:
		kept.y = ground
		fall = 0.0
	_deck = kept
	var yaw := there.basis.get_euler().y
	velocity = flat + _boat_speed + Vector3.UP * fall
	global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y + angle_difference(_boat_yaw, yaw)), there * kept)
	_boat_yaw = yaw
	_face(delta)
	_pose_on_foot(_is_on_deck, delta)


## The place that is best to get into from where it stands. The wheel goes first.
func _nearest_place() -> int:
	var best := -1
	var closest := INF
	if aboard.place_for(self) < 0:
		return best
	for i in aboard.riders.size() + 1:
		if aboard.who_is_at(i):
			continue
		var at := aboard.stats.riders[i - 1] if i else aboard.stats.seat
		var away := Vector2(at.x - _deck.x, at.z - _deck.z).length() - (1.2 if i == 0 else 0.0)
		if away < closest:
			closest = away
			best = i
	return best


## Up from a place in the boat, but not out of it.
func _stand_in_boat() -> void:
	var boat := kart
	_start_climbing_out(deck_of(boat) * Transform3D(Basis(Vector3.UP, _facing if spot else 0.0), boat.boat.stand_from(spot)), boat)


## Across to the deck of the ship.
func _hop_to(place: Transform3D) -> void:
	aboard = null
	_seated_angles = _standing_angles()
	_climb_start = global_transform
	_climb_end = place
	state = State.GETTING_OUT
	_state_time = 0.0
	_capsule.disabled = true

#endregion

func _face(delta: float) -> void:
	if is_aiming():
		_turn_to_aim(delta)
	elif move_input.length() > 0.1:
		var facing := atan2(-move_input.x, -move_input.z)
		global_rotation = Vector3(0.0, lerp_angle(global_rotation.y, facing, 1.0 - exp(-TURN_RESPONSE * delta)), 0.0)
	elif follows_aim:
		_turn_to_aim(delta)


## Opens by itself, and only over a real drop.
func _check_chute() -> void:
	if not has_chute or state != State.ON_FOOT or (_puppet_on_floor if is_puppet else has_footing()) or is_afloat():
		is_under_chute = false
	elif not is_under_chute and velocity.y < -CHUTE_OPENS_AT and global_position.y > CHUTE_ROOM:
		var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * CHUTE_ROOM, WORLD)
		is_under_chute = get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Swimming, or bobbing about.
func is_afloat() -> bool:
	return swims and aboard == null and state == State.ON_FOOT and global_position.y < AFLOAT + 0.12


## Flies where the camera looks, more or less. Any wall ends it.
func _jet_about(delta: float) -> void:
	# Depends only on where it is, so that every PC swerves the same way.
	var swerve := Vector3(sin(global_position.y * 1.7), 0.0, cos(global_position.x * 0.5 + global_position.z * 0.4)) * JET_SWERVE
	var wanted := aim.slide(Vector3.UP).normalized() * JET_SPEED + move_input * 4.0 + swerve
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, JET_ACCELERATION * delta)
	velocity = Vector3(flat.x, move_toward(velocity.y, JET_CLIMB + aim.y * 6.0, JET_ACCELERATION * delta), flat.z)
	var before := velocity
	move_and_slide()
	if before.distance_to(velocity) > JET_CRASH and get_slide_collision_count():
		is_jetting = false
		go_limp(before.bounce(get_slide_collision(0).get_normal()) * 0.6)
		return
	var facing := atan2(-aim.x, -aim.z)
	global_rotation = Vector3(0.0, lerp_angle(global_rotation.y, facing, 1.0 - exp(-TURN_RESPONSE * delta)), 0.0)
	_pose_on_foot(false, delta)


func _slowdown() -> float:
	if _stagger > 0.0:
		return 0.0
	if is_gripped:
		return GRIPPED_SLOWDOWN
	if held or is_holding or _lifting:
		return CARRY_SLOWDOWN
	if is_hopping():
		return HOP_SPEED
	if PoolTable.is_shooting(self):
		return 0.0
	if is_crouching():
		return CROUCHING_SLOWDOWN
	if is_aiming():
		return AIMING_SLOWDOWN
	return WINDING_SLOWDOWN if fists.mode == Fists.Mode.WINDING else 1.0


## The body comes along once the head can't turn any further, and sooner with
## something to point.
func _turn_to_aim(delta: float) -> void:
	var side := _side_of_aim()
	var most := 0.25 if has_item_in_hand() or grab_held else BODY_FOLLOWS_AT
	if fists.mode != Fists.Mode.IDLE:
		most = 0.05
	if absf(side) > most:
		var turn := (side - signf(side) * most) * (1.0 - exp(-TURN_RESPONSE * delta))
		global_rotation = Vector3(0.0, global_rotation.y + turn, 0.0)


## How far to the left of the body the aim is.
func _side_of_aim() -> float:
	return wrapf(atan2(-aim.x, -aim.z) - stance - global_rotation.y, -PI, PI)


func _turn_head(delta: float) -> void:
	if follows_aim and not is_puppet:
		var side := _side_of_aim()
		# Running towards the camera, looking ahead beats breaking its neck.
		if absf(side) > TOO_FAR_BEHIND:
			look_wanted = Vector2.ZERO
		else:
			look_wanted = Vector2(clampf(asin(clampf(aim.y, -1.0, 1.0)) + CAMERA_TILT, -MOST_NOD, MOST_NOD), clampf(side, -MOST_LOOK, MOST_LOOK))
	_look = _look.lerp(look_wanted, 1.0 - exp(-LOOK_RESPONSE * delta))


func _pose_on_foot(on_floor: bool, delta: float) -> void:
	_wobble(velocity, delta)
	_turn_head(delta)
	_raised = 0.0 if is_sitting() else move_toward(_raised, 1.0 if is_aiming() and not is_climbing else 0.0, delta / RAISE_SECONDS)
	if is_sitting():
		_pose(_bendy.follow(_sitting_angles(), delta, false), global_transform.translated(Vector3.UP * STOOL_LIFT), false)
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	_stride += speed * delta * 2.1
	if is_puppet:
		_ladder = _find_ladder(Vector3.ZERO) if ladders and not on_floor else []
		is_climbing = not _ladder.is_empty()
	var angles := _climbing_angles() if is_climbing else _running_angles(speed / RUN_SPEED) if on_floor else _falling_angles()
	angles["Head"] += Vector3(_look.x, _look.y, 0.0)
	if held or is_holding:
		_raise_arms(angles, 3.0)
	elif is_climbing:
		pass
	elif Weapon.is_gun(item) and fists.mode == Fists.Mode.IDLE:
		# Follows the eyes up and down, with both hands on the long ones.
		var up := gun_pitch()
		angles["ArmR"] = Vector3(1.15 - _lean.x + up, 0, 0.05)
		angles["ForearmR"] = Vector3(0.3, 0, 0)
		if Weapon.is_long(item) and not lost & ARM_L:
			angles["ArmL"] = Vector3(1.35 - _lean.x + up, 0, 0.55)
			angles["ForearmL"] = Vector3(0.15, 0, 0)
			if is_loading:
				# Down for a new one, and back up.
				var down := sin(clampf(item_view.loading() / 0.62, 0.0, 1.0) * PI)
				angles["ArmL"] = angles["ArmL"].lerp(Vector3(0.1, 0, -0.1), down)
	elif grab_held:
		_raise_arms(angles, 1.5)
	elif item == Item.Kind.LID and fists.mode == Fists.Mode.IDLE:
		angles["ArmR"] = Vector3(1.25 - _lean.x, 0, -0.35)
		angles["ForearmR"] = Vector3(0.55, 0, 0)
	elif has_item_in_hand() and fists.mode == Fists.Mode.IDLE:
		angles["ArmR"] = Vector3(1.15 - _lean.x, 0, 0.05)
		angles["ForearmR"] = Vector3(0.3, 0, 0)
	else:
		fists.pose(angles)
	var hop := 0.0
	if is_hopping() and on_floor:
		hop = _hop(angles, minf(speed / RUN_SPEED, 1.0))
	_squash(on_floor, delta)
	var is_punching := fists.mode != Fists.Mode.IDLE
	angles = _bendy.follow(angles, delta, is_punching)
	var lower := _bendy.bend_knees(angles)
	_pose(angles, global_transform.translated(Vector3.UP * (hop - lower)), false)


## Bounces along on the leg that is left, arms out for balance. Returns how far
## off the ground.
func _hop(angles: Dictionary, effort: float) -> float:
	var up := absf(sin(_stride * 0.6)) * effort
	var side := -1.0 if lost & LEG_R else 1.0
	var leg := "L" if lost & LEG_R else "R"
	angles["Thigh" + leg] = Vector3(0.75 * (1.0 - up) * effort, 0, side * -0.06)
	angles["Shin" + leg] = Vector3(-1.2 * (1.0 - up) * effort, 0, 0)
	angles["Torso"] += Vector3(-0.12 * effort, 0, side * -0.12 + sin(_sway * 2.6) * 0.07)
	if fists.mode == Fists.Mode.IDLE and not (held or is_holding):
		var flap := (0.5 - up) * 0.7 * effort
		angles["ArmL"] = Vector3(0.2, 0, -1.25 + flap)
		if not has_item_in_hand():
			angles["ArmR"] = Vector3(0.2, 0, 1.25 - flap)
	return up * HOP_HEIGHT - 0.05 * (1.0 - up) * effort


## Lets the knees give when landing.
func _squash(on_floor: bool, delta: float) -> void:
	if on_floor and not _was_on_floor and _fall_speed > SOFT_LANDING_SPEED:
		_bendy.land(_fall_speed * 1.6)
		for side: float in [-1.0, 1.0]:
			_bendy.kick("ArmL" if side < 0.0 else "ArmR", Vector3(0, 0, side * _fall_speed * 1.3))
		_bendy.kick("Torso", Vector3(-_fall_speed * 0.7, 0, 0))
		_bendy.kick("Head", Vector3(-_fall_speed * 0.8, 0, 0))
	_was_on_floor = on_floor
	_fall_speed = -velocity.y if not on_floor else 0.0
	_bendy.run_crouch(delta, is_crouching() and on_floor)


## How far up a gun in its hands points, like its eyes.
func gun_pitch() -> float:
	return _look.x - CAMERA_TILT if follows_aim or is_puppet else 0.0


## Down low: slower, harder to spot, and a steadier shot.
func is_crouching() -> bool:
	return crouch_held and state == State.ON_FOOT and not is_afloat() and not is_hopping() and not is_sitting()


## Looking down the barrel instead of grabbing things.
func is_aiming() -> bool:
	return (aims_there if is_puppet else grab_held) and state == State.ON_FOOT and Weapon.SIGHTS.has(item) and held == null and not is_loading


## Whether there is nothing to stop a punch.
func has_free_hands() -> bool:
	return state == State.ON_FOOT and not (held or is_holding or _lifting or has_item_in_hand() and not Weapon.is_swung(item))


## Whether a trash can lid is in the way of something flying in this direction.
func blocks(way: Vector3) -> bool:
	return item == Item.Kind.LID and state == State.ON_FOOT and fists.mode != Fists.Mode.SWINGING and global_basis.z.dot(way) > 0.35


## Hit by a tennis ball. One is nothing, but enough of them in a row are.
func pelt(by: Dummy, way: Vector3, how_hard := 1.0) -> void:
	if has_health:
		how_hard = minf(how_hard, 0.4)
	if state == State.LIMP:
		torso.linear_velocity += way * 2.0
	if state != State.ON_FOOT or is_unmovable or _state_time < SAFE_SECONDS_ON_FEET:
		return
	_pelted += how_hard * float(not has_health)
	velocity += way * 2.2 * how_hard
	_bendy.kick("Head", global_basis.inverse() * way.cross(Vector3.UP) * -5.0 * bendiness)
	if _pelted > MOST_PELTED:
		_pelted = 0.0
		knock_out(way * 7.0 + Vector3.UP * 4.0)
	punched.emit(by)


## INF when there is no ball to hit there. That doesn't change anything for a
## ball that belongs somewhere else.
func stand_at_ball(where: Node3D, ball: Vector3) -> void:
	if ball.is_finite():
		pool_ball = ball
		ball_belongs_to = where
	elif ball_belongs_to == where:
		pool_ball = Vector3.INF
		ball_belongs_to = null
		shot_spot = Vector3.INF


## Where the head hangs on, as the head sees it.
func neck() -> Vector3:
	return _rest["Head"].affine_inverse() * (_pivots["Head"] as Vector3)


## Whether this one is up on its barstool.
func is_sitting() -> bool:
	return stool.is_finite() and state == State.ON_FOOT and not has_item_in_hand() and fists.mode == Fists.Mode.IDLE and velocity.length() < 0.6 and (global_position - stool).slide(Vector3.UP).length() < 0.25


## Whether the right hand has an item in it, waiting or in use.
func has_item_in_hand() -> bool:
	return item not in [Item.Kind.NONE, Item.Kind.JETPACK] or is_blowing or is_fizzing


## The lower right arm, as drawn. It points down along its own y.
func forearm_drawn_at() -> Transform3D:
	return _parts["ForearmR"].get_global_transform_interpolated()


func hand_at(side: String) -> Vector3:
	return _parts["Forearm" + side].global_transform * Vector3(0, -0.16, 0)


## At the wheel of something that takes both hands, at a gun that is bolted down,
## or along for the ride. The one of their own is out of sight, and can't be fired.
func has_gun_away() -> bool:
	if state == State.ON_FOOT:
		return is_climbing
	return state == State.DRIVING and (spot > 0 or kart.gunner() == self or kart.keeps_hands_on_wheel)


## The middle of the right hand, as drawn.
func hand_drawn_at(side := "R") -> Vector3:
	return _parts["Forearm" + side].get_global_transform_interpolated() * Vector3(0, -0.16, 0)


## Where the face is, as drawn.
func face_drawn_at() -> Transform3D:
	return _parts["Head"].get_global_transform_interpolated()


func _raise_arms(angles: Dictionary, angle: float) -> void:
	angles["ArmL"] = Vector3(angle, 0, 0.12)
	angles["ArmR"] = Vector3(angle, 0, -0.12)
	angles["ForearmL"] = Vector3(0.15, 0, 0)
	angles["ForearmR"] = Vector3(0.15, 0, 0)


## Grabs, carries, hangs on, or lets go, depending on the grab button.
func _update_grab(delta: float) -> void:
	if obeys_host:
		if hanging_on:
			_pull_hands(false)
		return
	var just_pressed := grab_held and not _grab_was_held
	_grab_was_held = grab_held
	if not grab_held:
		_grab_used_up = false
	if state not in [State.ON_FOOT, State.LIMP] or held and just_pressed or (hanging_on or _lifting) and not grab_held:
		if held or hanging_on or _lifting:
			_grab_used_up = grab_held
			let_go()
	elif held:
		_carry()
	elif hanging_on:
		_hang_on(delta)
	elif _lifting:
		_lift(delta)
	elif grab_held and not _grab_used_up and _grab_wait == 0.0 and has_arms() and not Weapon.is_gun(item):
		_reach()


func _reach() -> void:
	var state_space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var nearest: RigidBody3D = null
	var nearest_distance := INF
	for from in _reach_points():
		var sphere := SphereShape3D.new()
		sphere.radius = HAND_REACH
		query.shape = sphere
		query.transform = Transform3D(Basis.IDENTITY, from)
		query.collision_mask = WORLD | PROPS | PEOPLE | PARTS | KARTS
		for hit in state_space.intersect_shape(query, 16):
			var body := hit.collider as RigidBody3D
			var person := hit.collider as Dummy
			if person and person.is_unmovable:
				continue
			if person and person != self:
				body = person.torso
			if body == null or body.owner == self or body.freeze and person == null:
				continue
			var distance := from.distance_to(body.global_position)
			if distance < nearest_distance:
				nearest = body
				nearest_distance = distance
	if nearest is Kart:
		_grab_kart(nearest)
	elif nearest and state == State.ON_FOOT and nearest.mass < HEAVIEST_CARRY:
		if nearest.owner is Dummy:
			_start_lifting(nearest.owner)
		else:
			_pick_up(nearest)


## On foot, reach in front from the floor to the chest. Limp hands grab what
## they touch.
func _reach_points() -> Array[Vector3]:
	if state == State.LIMP:
		return [_hand("ForearmL"), _hand("ForearmR")]
	return [to_global(Vector3(0, 0.4, -0.8)), to_global(Vector3(0, 1.0, -0.8))]


func _hand(forearm: String) -> Vector3:
	return _parts[forearm].to_global(Vector3(0, -0.14, 0))


func _start_lifting(person: Dummy) -> void:
	if person.is_carried or person.is_gripped or person.is_in_pieces or person.kart:
		return
	_lifting = person
	person.is_gripped = true
	person.wronged.emit(self)


## People take a moment to get off the ground, more so if they are standing.
func _lift(delta: float) -> void:
	var is_gone := not is_instance_valid(_lifting) or _lifting.kart or _lifting.is_carried or _lifting.is_in_pieces
	if is_gone or _lifting.torso.global_position.distance_to(torso.global_position) > GRIP_SLIPS_AT:
		let_go()
		_grab_wait = SECONDS_BEFORE_GRABBING_AGAIN
		return
	var is_down := _lifting.state == State.LIMP
	if is_down:
		# Holds on to them, and slowly gets them off the ground.
		var spot := to_global(Vector3(0, lerpf(0.4, 1.0, pull_progress), -0.75))
		_lifting.torso.linear_velocity = velocity + ((spot - _lifting.torso.global_position) * 10.0).limit_length(6.0)
	pull_progress += delta / (LIFT_LIMP_SECONDS if is_down else LIFT_SECONDS)
	if pull_progress >= 1.0:
		var person := _lifting
		let_go()
		_pick_up(person.torso)


## Returns whether it hurt. The harder it is, the further they fly.
func take_punch(by: Dummy, way: Vector3, charge: float) -> bool:
	if state not in [State.ON_FOOT, State.LIMP] or state == State.ON_FOOT and _state_time < SAFE_SECONDS_ON_FEET or is_carried:
		return false
	let_go()
	fists.stop()
	var is_knockout := charge >= Fists.KNOCKS_OUT_FROM
	if has_health:
		get_tree().call_group("levels", "hurt", by, self, 0.45 + 0.4 * charge if is_knockout else 0.12 + 0.1 * charge)
		if state == State.LIMP:
			torso.linear_velocity += way * 3.0
			return true
	var hurt_before := _hurt
	_hurt += 0.0 if has_health else 2.0 + 1.5 * charge if is_knockout else 1.0 + charge
	if _hurt >= MOST_HURT and not is_wrapped and not is_in_pieces:
		_hurt = 0.0
		knock_out(way * 3.0 + Vector3.UP * 5.0)
		come_apart()
	elif is_knockout:
		knock_out(way * (4.5 + 7.5 * charge) + Vector3.UP * (2.5 + 3.0 * charge))
		_limp_seconds = MIN_LIMP_SECONDS * (1.0 + charge)
	elif state == State.LIMP:
		torso.linear_velocity += way * 3.0
	else:
		reel(way, charge)
	if not is_in_pieces:
		_lose_limbs(hurt_before)
	wronged.emit(by)
	punched.emit(by)
	return true


## Hurts without a punch, which may cost an arm or a leg.
func wound(amount: float) -> void:
	if has_health:
		return
	var before := _hurt
	_hurt = minf(_hurt + amount, MOST_HURT - 0.1)
	_lose_limbs(before)


func _lose_limbs(hurt_before: float) -> void:
	if is_wrapped or is_unmovable:
		return
	for limit in LIMBS_OFF_AT:
		if hurt_before < limit and _hurt >= limit:
			_lose_one()


## Bits come off as people get hurt, but never the arm a gun needs. Host only.
func lose_most(limbs: int) -> void:
	for limb: int in LIMBS:
		if limbs & limb and not lost & limb and not is_wrapped:
			get_tree().call_group("items", "happen", Items.Event.LEG if limb & (LEG_L | LEG_R) else Items.Event.ARM, _parts[LIMBS[limb][0]].global_position)
			lost |= limb


## Never both legs, or there would be nothing left to hop on.
func _lose_one() -> void:
	var left: Array[int] = []
	for limb: int in LIMBS:
		if not lost & limb and not (limb & (LEG_L | LEG_R) and lost & (LEG_L | LEG_R)):
			left.append(limb)
	if left.is_empty():
		return
	var limb: int = left.pick_random()
	_limbs_back_in = SECONDS_WITHOUT_LIMBS
	get_tree().call_group("items", "happen", Items.Event.LEG if limb & (LEG_L | LEG_R) else Items.Event.ARM, _parts[LIMBS[limb][0]].global_position)
	lost |= limb
	if limb == ARM_R or lost & (ARM_L | ARM_R) == ARM_L | ARM_R:
		let_go()
		get_tree().call_group("items", "drop_from", self)


## Whether this one has to get about on one leg.
func is_hopping() -> bool:
	return lost & (LEG_L | LEG_R) != 0


func has_arms() -> bool:
	return lost & (ARM_L | ARM_R) != ARM_L | ARM_R


## Every part of a limp dummy flies off by itself.
func come_apart() -> void:
	if state != State.LIMP or is_in_pieces:
		return
	# All of them come off now, so there have to be some.
	lost = 0
	is_in_pieces = true
	_limp_seconds = SECONDS_IN_PIECES
	for joint: Joint3D in $Joints.get_children():
		joint.set_meta("ends", [joint.node_a, joint.node_b])
		joint.node_a = NodePath()
		joint.node_b = NodePath()
	for part: RigidBody3D in _parts.values():
		if part == torso:
			continue
		var out := (part.global_position - torso.global_position).normalized() + _random_vector(0.5)
		part.linear_velocity = torso.linear_velocity * 0.5 + out * randf_range(4.0, 8.0) + Vector3.UP * randf_range(2.0, 6.0)
		part.angular_velocity = _random_vector(18.0)


## Joints remember how the parts sit when they are joined, so that has to be
## done in the pose they were made in.
func _put_together() -> void:
	is_in_pieces = false
	var places := {}
	for part: String in _parts:
		places[part] = _parts[part].global_transform
		_parts[part].global_transform = _rest[part]
	for joint: Joint3D in $Joints.get_children():
		var ends: Array = joint.get_meta("ends")
		joint.node_a = ends[0]
		joint.node_b = ends[1]
	for part: String in places:
		_parts[part].global_transform = places[part]


## Stumbles back from a punch, with the head and chest whipping that way.
func reel(way: Vector3, charge: float) -> void:
	var force := 1.0 + 0.8 * charge
	if not is_puppet:
		velocity = way * JAB_PUSH * force + Vector3.UP * JAB_LIFT
		_stagger = STAGGER_SECONDS
	var side := global_basis.inverse() * way
	var lean := Vector3(side.z, 0, -side.x) * bendiness * force
	_bendy.kick("Torso", lean * 10.0)
	_bendy.kick("Head", lean * 14.0)
	_bendy.kick("ArmL", lean * 9.0 + Vector3(0, 0, -6.0) * bendiness)
	_bendy.kick("ArmR", lean * 9.0 + Vector3(0, 0, 6.0) * bendiness)


func _pick_up(thing: RigidBody3D) -> void:
	_held_person = thing.owner as Dummy
	if _held_person:
		if _held_person.is_carried:
			_held_person = null
			return
		_held_person.go_limp(Vector3.UP)
		_held_person.is_carried = true
		thing = _held_person.torso
	held = thing
	for body in _held_bodies():
		body.add_collision_exception_with(self)
		add_collision_exception_with(body)


func _held_bodies() -> Array[RigidBody3D]:
	var bodies: Array[RigidBody3D] = [held]
	if _held_person:
		bodies.assign(_held_person._parts.values())
	return bodies


## Keeps the held thing over the dummy's head.
func _carry() -> void:
	if not is_instance_valid(held) or (_held_person and _held_person.state != State.LIMP):
		let_go()
		return
	var spot := global_position + Vector3.UP * CARRY_HEIGHT
	held.linear_velocity = velocity + ((spot - held.global_position) * 14.0).limit_length(9.0)
	held.angular_velocity *= 0.85


func _grab_kart(which: Kart) -> void:
	if state == State.ON_FOOT:
		go_limp(velocity)
	_grip(which)


func _grip(which: Kart) -> void:
	hanging_on = which
	which.grabbed_by = self
	for hand: String in ["ForearmL", "ForearmR"]:
		# Hands go to the nearest edge of the kart, not wherever they were waving.
		_grips[hand] = which.to_local(_hand(hand)).clamp(Vector3(-0.65, 0.1, -1.0) * which.size, Vector3(0.65, 0.6, 1.0) * which.size)


## Drags the hands along with the kart; the rest of the body follows.
func _pull_hands(can_slip: bool) -> void:
	for hand: String in _grips.keys():
		var grip := hanging_on.to_global(_grips[hand])
		var gap := grip - _hand(hand)
		if can_slip and gap.length() > GRIP_BREAKS_AT and _state_time > LUNGE_SECONDS:
			_grips.erase(hand)
			continue
		var offset := grip - hanging_on.global_position
		var kart_speed := hanging_on.linear_velocity + hanging_on.angular_velocity.cross(offset)
		_parts[hand].linear_velocity = kart_speed + (gap * 15.0).limit_length(9.0)


func _hang_on(delta: float) -> void:
	_pull_hands(true)
	if _grips.is_empty():
		let_go()
		return
	# Dead weight slows the kart down.
	hanging_on.apply_central_force(-hanging_on.linear_velocity * 12.0)
	_state_time = minf(_state_time, 0.5)
	var turning := absf(hanging_on.angular_velocity.y) > SHAKE_OFF_TURN
	_shaken = maxf(_shaken + (delta if turning else -delta), 0.0)
	if _shaken > SHAKE_OFF_SECONDS:
		let_go()
		_grab_wait = SECONDS_BEFORE_GRABBING_AGAIN
	elif hanging_on.driver:
		pull_progress += delta / PULL_OUT_SECONDS
		if pull_progress >= 1.0:
			_steal(hanging_on)


## Throws the driver out of the far side and takes their seat.
func _steal(which: Kart) -> void:
	var my_side := signf(which.to_local(torso.global_position).x)
	var victim := which.driver
	victim.go_limp(which.linear_velocity - which.global_basis.x * my_side * 6.0 + Vector3.UP * 5.5)
	_swing_in(which)
	victim.wronged.emit(self)


## Climbs in straight from hanging off the side.
func _swing_in(which: Kart) -> void:
	_swing_pose.clear()
	for part: String in _parts:
		_swing_pose[part] = which.global_transform.affine_inverse() * _parts[part].global_transform
	global_transform = Transform3D(Basis(Vector3.UP, which.global_rotation.y), torso.global_position + Vector3.DOWN * HIP_HEIGHT)
	var pose := _swing_pose
	_stand_up()
	_start_climbing_in(which)
	_swing_pose = pose


## Nobody can stand on somebody else's head.
func _slip_off_people() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var person := hit.get_collider() as Dummy
		if person and hit.get_normal().y > 0.3:
			var away := (global_position - person.global_position).slide(Vector3.UP)
			away = away.normalized() if away.length() > 0.02 else global_basis.z
			velocity = away * SLIP_SPEED + Vector3.UP * minf(velocity.y, 0.0)
			return


## Small loose things get shoved along instead of acting like walls.
func _kick_loose_things() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var person := hit.get_collider() as Dummy
		if person:
			person.shove(-hit.get_normal() * 2.5)
		var body := hit.get_collider() as RigidBody3D
		if body and body.mass < 50.0:
			body.apply_impulse(-hit.get_normal() * body.mass * 2.0, hit.get_position() - body.global_position)


## Makes a standing dummy stumble back a little.
func shove(push: Vector3) -> void:
	if state == State.ON_FOOT:
		push.y = 0.0
		velocity = (velocity + push).limit_length(3.0) if move_input.is_zero_approx() else velocity


## Bodies flying into a standing dummy bowl it over.
func _check_for_flying_bodies() -> void:
	for hit in _touching(0.6, PARTS):
		var part := hit.collider as RigidBody3D
		if part == held or part.owner == _held_person:
			continue
		var closing := part.linear_velocity - velocity
		if closing.dot((torso.global_position - part.global_position).normalized()) > BOWLED_OVER_SPEED:
			go_limp(part.linear_velocity * 0.6 + Vector3.UP * 3.0)
			return


func _check_for_karts() -> void:
	if state == State.LIMP and _state_time < SECONDS_BETWEEN_LAUNCHES:
		return
	var middle := torso.global_position
	for hit in _touching(0.5, KARTS):
		var other := hit.collider as Kart
		if other == null or other == _clearing_kart or other == hanging_on or other == aboard:
			continue
		var closing := other.linear_velocity - velocity
		var towards_me := (middle - other.global_position).slide(Vector3.UP).normalized()
		# The kart has to come at me. Running into a parked one does nothing.
		if minf(closing.dot(towards_me), other.linear_velocity.dot(towards_me)) > KNOCKDOWN_SPEED:
			if is_unmovable:
				_stop_kart(other)
				return
			var wants_it := catches_rides or grudge and other.driver == grudge
			if wants_it and other.grabbed_by == null and state == State.ON_FOOT:
				_grab_kart(other)
				return
			var launch := other.linear_velocity * 1.05 + Vector3.UP * (2.0 + closing.length() * 0.2)
			if state == State.LIMP:
				fling(launch)
			else:
				go_limp(launch)
			# Hitting people costs the driver some speed.
			other.apply_central_impulse(-closing * hit_cost)
			launched.emit(other.driver)
			if other.driver and other.barrel and not obeys_host:
				get_tree().call_group("feats", "credit", other.driver, "flattened")
			if other.driver:
				wronged.emit(other.driver)
			return


## The kart bounces off and its driver carries on without it.
func _stop_kart(other: Kart) -> void:
	var driver := other.driver
	var speed := other.linear_velocity
	other.shift(Vector3.ZERO, Quaternion.IDENTITY, speed * -1.4 + Vector3.UP * 4.0)
	other.angular_velocity += other.up * (6.0 if randf() < 0.5 else -6.0)
	if driver:
		driver.knock_out(speed * 0.7 + Vector3.UP * 7.0)
	launched.emit(driver)


func _touching(radius: float, mask: int) -> Array[Dictionary]:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = 1.5 if state != State.LIMP else radius * 2.0
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, torso.global_position)
	query.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_shape(query, 8)


func _ride(delta: float) -> void:
	velocity = kart.linear_velocity
	if spot and kart.gunner() != self:
		if not is_puppet:
			var way := kart.global_basis.inverse() * aim
			look_wanted = Vector2(clampf(atan2(way.y, Vector2(way.x, way.z).length()), -1.2, 1.2), atan2(-way.x, -way.z) * Kart.TURRET_LOOK) if aim.length() > 0.1 else Vector2.ZERO
	elif kart.gunner() == self and not is_puppet:
		look_wanted = kart.look_for(Aiming.barrel_target(self) if follows_aim else kart.barrel.global_position + aim * 50.0) if aim.length() > 0.1 else Vector2(-0.05, 0.0)
	_wobble(velocity, delta)
	_rest_against_seat()
	global_transform = _seat()
	_holding = 0.0 if kart.trick else move_toward(_holding, 1.0, delta / HOLD_SECONDS)
	_bendy.follow(_stunt_angles() if kart.trick else _driving_angles(), delta)
	# The springs can't go through the back of the seat either.
	_bendy.stop_at("Torso", 0, -INF, 0.1 + kart.stats.most_lean_back)
	_bendy.stop_at("Torso", 2, -kart.stats.most_lean_sideways, kart.stats.most_lean_sideways)
	_bendy.stop_at("Head", 0, -INF, kart.stats.most_lean_back)
	_bendy.stop_at("Head", 2, -kart.stats.most_lean_sideways, kart.stats.most_lean_sideways)
	_pose(_bendy.pose(), global_transform, false)


## The seat back and sides catch the driver, with a little bounce.
func _rest_against_seat() -> void:
	if _lean.x > kart.stats.most_lean_back:
		_lean.x = kart.stats.most_lean_back
		_lean_speed.x = minf(_lean_speed.x, -_lean_speed.x * 0.3)
	if absf(_lean.y) > kart.stats.most_lean_sideways:
		_lean.y = kart.stats.most_lean_sideways * signf(_lean.y)
		_lean_speed.y *= -0.3


## Where to put the dummy so its hips rest on the kart's seat.
func _seat() -> Transform3D:
	if spot:
		_facing = lerp_angle(_facing, look_wanted.y / Kart.TURRET_LOOK, 0.2)
		var around := Transform3D(Basis(Vector3.UP, _facing), Vector3.ZERO)
		if kart.stats.gunner_walks and kart.gunner() == self:
			# Behind the gun, but not on top of the driver.
			var back := around.basis.z * kart.stats.gunner_walks
			around.origin = Vector3(back.x, 0.0, maxf(back.z, back.z * 0.65))
		var place := (deck_of(kart) if kart.boat else kart.global_transform).translated_local(kart.stats.riders[spot - 1])
		if sits_on_back():
			return place * Transform3D(Basis(Vector3.UP, PI), Vector3(0, SEATED_HIP_HEIGHT - HIP_HEIGHT, 0))
		return place * around
	if kart.stats.is_fixed:
		return kart.turret.global_transform.translated_local(kart.stats.seat - Vector3(0, HIP_HEIGHT - SEATED_HIP_HEIGHT, 0))
	var seat := kart.global_transform.translated_local(
			kart.stats.seat - Vector3(0, HIP_HEIGHT - SEATED_HIP_HEIGHT, 0))
	return seat * _stunt() if kart.trick and state == State.DRIVING else seat


## Where a trick takes the dummy, compared to sitting: up out of the seat, and
## round once before coming down.
func _stunt() -> Transform3D:
	var share := minf(kart.trick_time / Kart.TRICK_SECONDS, 1.0)
	var up := sin(PI * share)
	var turn := Basis.IDENTITY
	match kart.trick:
		1:
			turn = Basis(Vector3.RIGHT, TAU * smoothstep(0.12, 0.88, share))
		2:
			turn = Basis(Vector3.UP, TAU * smoothstep(0.05, 0.95, share))
		3:
			turn = Basis(Vector3.RIGHT, -1.45 * minf(up * 1.6, 1.0))
	var hips := Vector3(0, HIP_HEIGHT, 0)
	return Transform3D(turn, hips - turn * hips + Vector3.UP * STUNT_HEIGHT * _stunt_height())


## Tucked up for a flip, spread out for a twirl, or stretched out flying.
func _stunt_angles() -> Dictionary:
	var angles := _standing_angles()
	match kart.trick:
		1:
			for side in ["L", "R"]:
				angles["Thigh" + side] = Vector3(1.7, 0, 0)
				angles["Shin" + side] = Vector3(-2.0, 0, 0)
				angles["Arm" + side] = Vector3(1.2, 0, 0)
		2:
			for side: String in ["L", "R"]:
				var out := -1.0 if side == "L" else 1.0
				angles["Arm" + side] = Vector3(0, 0, out * 1.9)
				angles["Thigh" + side] = Vector3(0, 0, out * 0.7)
		3:
			for side in ["L", "R"]:
				angles["Arm" + side] = Vector3(2.9, 0, 0)
	# In the seat there is a floor under the feet, also when the jump lasts longer than the trick.
	var seated := _driving_angles()
	var out_of_seat := smoothstep(0.45, 0.95, _stunt_height())
	for part: String in ["ThighL", "ThighR", "ShinL", "ShinR"]:
		angles[part] = (seated[part] as Vector3).lerp(angles[part], out_of_seat)
	return angles


## How far a trick has the dummy out of the seat, from 0 to 1.
func _stunt_height() -> float:
	return minf(sin(PI * minf(kart.trick_time / Kart.TRICK_SECONDS, 1.0)) * 1.3, 1.0)


func _take_place(new_kart: Kart, new_spot: int) -> void:
	aboard = null
	kart = new_kart
	spot = new_spot
	if spot:
		kart.riders[spot - 1] = self
	else:
		kart.driver = self


func _start_climbing_in(new_kart: Kart, new_spot := 0) -> void:
	let_go()
	# Kept relative to the kart, which may be moving.
	_climb_start = new_kart.global_transform.affine_inverse() * global_transform
	_swing_pose = {}
	velocity = Vector3.ZERO
	_take_place(new_kart, new_spot)
	state = State.GETTING_IN
	_state_time = 0.0
	_capsule.disabled = true
	kart_changed.emit(kart)


func _climb_in() -> void:
	var share := minf(_state_time / CLIMB_SECONDS, 1.0)
	_climb(kart.global_transform * _climb_start, _seat(), share, _standing_angles(), _driving_angles())
	var swing := smoothstep(0.0, 0.5, share)
	for part: String in _swing_pose:
		var body: RigidBody3D = _parts[part]
		body.global_transform = (kart.global_transform * _swing_pose[part]).interpolate_with(body.global_transform, swing)
	if share >= 1.0:
		var new_kart := kart
		state = State.DRIVING
		_state_time = 0.0
		_last_velocity = new_kart.linear_velocity
		_lean_speed = Vector2(-5.0, 0.0)
		# Dropping into the seat makes the springs bounce.
		new_kart.apply_central_impulse(Vector3.DOWN * new_kart.mass * 1.6)


func _climb_out() -> void:
	var share := minf(_state_time / CLIMB_SECONDS, 1.0)
	var base := deck_of(aboard) if aboard else Transform3D.IDENTITY
	_climb(base * _climb_start, base * _climb_end, share, _seated_angles, _standing_angles())
	if share >= 1.0:
		velocity = Vector3.ZERO
		if aboard:
			_step_aboard(aboard, _climb_end.origin)
			velocity = _boat_speed
		_stand_up()
		_lean_speed = Vector2(-4.0, 0.0)


## A hop from one place to another, tucking the legs over the side on the way.
func _climb(from: Transform3D, to: Transform3D, share: float, first: Dictionary, last: Dictionary) -> void:
	# A small crouch at the start sells the effort.
	var travel := smoothstep(0.15, 1.0, share)
	var at := from.interpolate_with(to, travel)
	at.origin.y += sin(travel * PI) * CLIMB_HEIGHT - sin(minf(share / 0.15, 1.0) * PI) * 0.12
	global_transform = at
	var angles := {}
	for part: String in CLIMB_ANGLES:
		var tuck: Vector3 = CLIMB_ANGLES[part]
		if travel < 0.5:
			angles[part] = first[part].lerp(tuck, smoothstep(0.0, 0.5, travel))
		else:
			angles[part] = tuck.lerp(last[part], smoothstep(0.5, 1.0, travel))
	_pose(angles, at)


func climb_out() -> void:
	var old_kart := kart
	if old_kart.linear_velocity.length() > BAIL_OUT_SPEED:
		_bail_out()
		return
	var yaw := old_kart.global_rotation.y
	if old_kart.is_hanging():
		_start_climbing_out(Transform3D(Basis(Vector3.UP, yaw), old_kart.deck_spot))
		return
	for side: Vector3 in [Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.8), Vector3(0, 0, -1.8)]:
		var point := old_kart.global_position + Basis(Vector3.UP, yaw) * side * old_kart.size
		if _has_room(point):
			_start_climbing_out(Transform3D(Basis(Vector3.UP, yaw), _floor_below(point)))
			return
	place_at(old_kart.global_position + Vector3.UP * 1.2 * old_kart.size, yaw)


## Into a boat, it moves along while it does.
func _start_climbing_out(to: Transform3D, boat: Kart = null) -> void:
	_seated_angles = _driving_angles()
	var base := deck_of(boat).affine_inverse() if boat else Transform3D.IDENTITY
	_climb_start = base * global_transform
	_climb_end = base * to
	kart.apply_central_impulse(Vector3.DOWN * kart.mass * 1.2)
	_leave_kart()
	aboard = boat
	state = State.GETTING_OUT
	_state_time = 0.0


func _floor_below(point: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 0.5, point + Vector3.DOWN * 2.0, WORLD | PROPS | KART_SHELLS)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else point


func _bail_out() -> void:
	if kart.is_aloft and has_chute:
		# Up and over the tail.
		var speed := kart.linear_velocity
		var ahead := atan2(kart.global_basis.z.x, kart.global_basis.z.z)
		place_at(kart.global_position + Vector3.UP * 3.0, ahead)
		velocity = speed * 0.4 + Vector3.UP * 7.0
		return
	go_limp(kart.linear_velocity - kart.global_basis.x * 4.0 + Vector3.UP * 3.0)
	flopped = true


func _has_room(point: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule.shape
	query.transform = Transform3D(Basis.IDENTITY, point + _capsule.position)
	query.collision_mask = WORLD | PROPS | KART_SHELLS | PEOPLE
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _leave_kart() -> void:
	if kart == null:
		return
	# Whoever stole it may be in the seat already.
	if kart.driver == self:
		kart.release_controls()
		kart.driver = null
	if spot and spot <= kart.riders.size() and kart.riders[spot - 1] == self:
		kart.riders[spot - 1] = null
	kart = null
	spot = 0
	kart_changed.emit(null)


## A thrown driver starts out inside their own kart. Each part passes through
## the kart only until it is clear, then bumps into it like anything else.
func _start_clearing(old_kart: Kart) -> void:
	if old_kart == null:
		return
	_clearing_kart = old_kart
	_parts_clearing.assign(_parts.values())
	for part in _parts_clearing:
		part.add_collision_exception_with(old_kart.shell)


func _keep_clearing() -> void:
	for i in range(_parts_clearing.size() - 1, -1, -1):
		var part := _parts_clearing[i]
		if not KART_SPACE.has_point(_clearing_kart.to_local(part.global_position) / _clearing_kart.size) and not _is_inside_kart(part, _clearing_kart):
			part.remove_collision_exception_with(_clearing_kart.shell)
			_parts_clearing.remove_at(i)
	if _parts_clearing.is_empty():
		_clearing_kart = null


func _stop_clearing() -> void:
	for part in _parts_clearing:
		part.remove_collision_exception_with(_clearing_kart.shell)
	_parts_clearing.clear()
	_clearing_kart = null


## Pulls parts back together after a hit violent enough to separate them.
func _close_joints() -> void:
	for part: String in PARENTS:
		if part == "Hips":
			continue
		var parent: String = PARENTS[part] if PARENTS[part] else "Hips"
		var pivot: Vector3 = _pivots[part]
		var here: Vector3 = _parts[part].global_transform * (_rest[part].affine_inverse() * pivot)
		var there: Vector3 = _parts[parent].global_transform * (_rest[parent].affine_inverse() * pivot)
		var gap := there - here
		var body: RigidBody3D = _parts[part]
		if gap.length() > MOST_JOINT_GAP:
			body.global_position += gap
			# It is probably wedged in a kart, so let it slip out.
			body.collision_mask &= ~KART_SHELLS
		elif not body.collision_mask & KART_SHELLS and not _is_inside_kart(body):
			body.collision_mask |= KART_SHELLS


## Whether a part overlaps the given kart, or any kart if none is given.
func _is_inside_kart(part: RigidBody3D, which: Kart = null) -> bool:
	var shape: CollisionShape3D = part.get_node("Shape")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape.shape
	query.transform = shape.global_transform
	query.collision_mask = KART_SHELLS
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 8):
		if which == null or hit.collider == which.shell:
			return true
	return false


func _flop() -> void:
	global_position = torso.global_position
	velocity = torso.linear_velocity
	_keep_clearing()
	if not is_in_pieces:
		_close_joints()
	if velocity.length() > FASTEST_LIMP:
		for part: RigidBody3D in _parts.values():
			part.linear_velocity = part.linear_velocity.limit_length(FASTEST_LIMP)
	if swims and global_position.y < 1.0:
		for part: RigidBody3D in _parts.values():
			var depth := -0.2 - part.global_position.y
			if depth > 0.0:
				part.linear_velocity = part.linear_velocity * 0.93 + Vector3.UP * minf(0.33 + depth * 0.5, 1.0)
	if is_carried or is_gripped or limp_held or obeys_host:
		return
	var still := velocity.length() < 1.5
	if _state_time < _limp_seconds or not (still or _state_time > MAX_LIMP_SECONDS):
		return
	var spot := _place_to_stand()
	if spot == Vector3.INF and swims and torso.global_position.y < 0.4:
		spot = Vector3(torso.global_position.x, AFLOAT, torso.global_position.z)
	if spot == Vector3.INF:
		# Wedged somewhere with no room. Pop out on top rather than wait forever.
		if not still or _state_time < MAX_LIMP_SECONDS:
			return
		spot = torso.global_position + Vector3.UP * 0.5
	# Get up facing the way the head was pointing.
	var up_body := torso.global_basis.y
	var yaw := atan2(-up_body.x, -up_body.z) if Vector2(up_body.x, up_body.z).length() > 0.3 else global_rotation.y
	get_up_at(spot, yaw)


func get_up_at(spot: Vector3, yaw: float) -> void:
	if spot.distance_to(torso.global_position) > 4.0:
		# Put back on the map, most likely.
		place_at(spot, yaw)
		return
	for part: String in _parts:
		_limp_pose[part] = _parts[part].global_transform
	_get_up_seconds = REASSEMBLE_SECONDS if is_in_pieces else GET_UP_SECONDS
	global_transform = Transform3D(Basis(Vector3.UP, yaw), spot)
	velocity = Vector3.ZERO
	_stand_up()
	state = State.GETTING_UP


## The nearest free bit of floor, or INF when there is none, such as in mid-air.
func _place_to_stand() -> Vector3:
	var middle := torso.global_position
	for ring: float in [0.0, 0.6, 1.2, 1.8]:
		for step in (8 if ring > 0.0 else 1):
			var spot := middle + Basis(Vector3.UP, step * TAU / 8.0) * Vector3(ring, 0.0, 0.0)
			var ray := PhysicsRayQueryParameters3D.create(
					spot + Vector3.UP * 0.3, spot + Vector3.DOWN * 1.2, WORLD | PROPS | KART_SHELLS)
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and _has_room(hit.position + Vector3.UP * 0.05):
				return hit.position
	return Vector3.INF


func _get_up() -> void:
	var share := smoothstep(0.0, 1.0, _state_time / _get_up_seconds)
	_pose(_standing_angles(), global_transform)
	for part: String in _parts:
		var body: RigidBody3D = _parts[part]
		body.global_transform = _limp_pose[part].interpolate_with(body.global_transform, share)
	if _state_time >= _get_up_seconds:
		state = State.ON_FOOT
		# Not quite steady yet.
		_bendy.kick("Torso", _random_vector(5.0) * bendiness)
		_bendy.kick("Head", _random_vector(6.0) * bendiness)


## Stops being a ragdoll; the parts go back to being posed.
func _stand_up() -> void:
	let_go()
	_stop_clearing()
	if is_in_pieces:
		_put_together()
	for part: RigidBody3D in _parts.values():
		part.freeze = true
		part.collision_layer = 0
		part.collision_mask = 0
	_rest_parts()
	state = State.ON_FOOT
	_state_time = 0.0
	_capsule.disabled = false
	_lean = Vector2.ZERO
	_lean_speed = Vector2.ZERO
	_last_velocity = velocity
	_was_on_floor = true


## Posed parts are only looked at, so the physics needn't keep up with them.
func _rest_parts() -> void:
	for part: RigidBody3D in _parts.values():
		PhysicsServer3D.body_set_space(part.get_rid(), RID())


## A loose spring that throws the torso and head around when the speed changes.
func _wobble(now: Vector3, delta: float) -> void:
	var push := global_basis.inverse() * (now - _last_velocity) / delta
	_last_velocity = now
	var target := Vector2(-push.z, push.x) * 0.02
	target = target.limit_length(0.7)
	_sway += delta
	_lean_speed += ((target - _lean) * 90.0 - _lean_speed * 7.0) * delta
	_lean = (_lean + _lean_speed * delta).limit_length(0.8)


func _standing_angles() -> Dictionary:
	return _running_angles(0.0)


func _running_angles(effort: float) -> Dictionary:
	var swing := sin(_stride) * effort
	# Nobody made of rubber stands quite still.
	var idle := (1.0 - minf(effort, 1.0)) * bendiness
	var sway := Vector2(sin(_sway * 1.3) * 0.05, sin(_sway * 1.9) * 0.07) * idle
	var roll := 0.16 * swing * bendiness
	var twist := 0.22 * swing * bendiness
	var drag := _lean * bendiness
	return {
		"Torso": Vector3(-0.22 * effort + _lean.x + sway.x, twist, _lean.y + sway.y + roll),
		"Head": Vector3(_lean.x * 0.8 + 0.12 * effort - sway.x, -twist, _lean.y * 0.8 - sway.y * 1.4 - roll * 1.2),
		"ArmL": Vector3(-0.9 * swing + drag.x, 0, -0.18 - 0.5 * effort + drag.y * 0.6), "ForearmL": Vector3(0.2 + 0.8 * effort, 0, 0),
		"ArmR": Vector3(0.9 * swing + drag.x, 0, 0.18 + 0.5 * effort + drag.y * 0.6), "ForearmR": Vector3(0.2 + 0.8 * effort, 0, 0),
		"ThighL": Vector3(1.0 * swing, 0, 0), "ShinL": Vector3(-0.7 * effort * (1.0 - cos(_stride)), 0, 0),
		"ThighR": Vector3(-1.0 * swing, 0, 0), "ShinR": Vector3(-0.7 * effort * (1.0 + cos(_stride)), 0, 0),
	}


## Hunched over the bar, with one hand on a mug.
func _sitting_angles() -> Dictionary:
	var sway := sin(_sway * 0.8) * 0.06
	return {
		"Torso": Vector3(-0.32 + 0.35 * sip, 0, sway), "Head": Vector3(-0.12 + 0.6 * sip + _look.x, _look.y, -sway),
		"ArmL": Vector3(0.85, 0, -0.15), "ForearmL": Vector3(0.9, 0, 0.3),
		"ArmR": Vector3(0.75 + 0.55 * sip, 0, 0.1), "ForearmR": Vector3(0.8 + 1.15 * sip, 0, -0.35 * sip),
		"ThighL": Vector3(1.35, 0.12, 0), "ShinL": Vector3(-1.2, 0, 0),
		"ThighR": Vector3(1.35, -0.12, 0), "ShinR": Vector3(-1.2, 0, 0),
	}


func _falling_angles() -> Dictionary:
	var flail := sin(Time.get_ticks_msec() * 0.02) * 0.5
	return {
		"Torso": Vector3(_lean.x, 0, _lean.y), "Head": Vector3(_lean.x + 0.2, 0, _lean.y),
		"ArmL": Vector3(0.3, 0, -2.3 + flail), "ForearmL": Vector3(0.4, 0, 0),
		"ArmR": Vector3(0.3, 0, 2.3 + flail), "ForearmR": Vector3(0.4, 0, 0),
		"ThighL": Vector3(0.7 + flail, 0, -0.2), "ShinL": Vector3(-0.8, 0, 0),
		"ThighR": Vector3(0.1 - flail, 0, 0.2), "ShinR": Vector3(-0.5, 0, 0),
	}


func _driving_angles() -> Dictionary:
	if spot:
		return _riding_angles()
	var turn := kart.steer * 0.35
	var angles := {
		"Torso": Vector3(0.1 + _lean.x, 0, _lean.y), "Head": Vector3(_lean.x, turn, _lean.y),
		"ArmL": Vector3(1.15 - turn - _lean.x, 0, 0.12), "ForearmL": Vector3(0.35, 0, 0),
		"ArmR": Vector3(1.15 + turn - _lean.x, 0, -0.12), "ForearmR": Vector3(0.35, 0, 0),
		"ThighL": Vector3(1.5, 0.15, 0), "ShinL": Vector3(-kart.stats.knee_bend, 0, 0),
		"ThighR": Vector3(1.5, -0.15, 0), "ShinR": Vector3(-kart.stats.knee_bend, 0, 0),
	}
	if Weapon.is_gun(item) and not has_gun_away():
		angles["ArmR"] = Vector3(1.5 - _lean.x, 0, 0.25)
		angles["ForearmR"] = Vector3(0.1, 0, 0)
	elif is_blowing:
		angles["ArmR"] = Vector3(1.6 - _lean.x, 0, 0.3)
		angles["ForearmR"] = Vector3(0.1, 0, 0)
	elif has_item_in_hand() and not Weapon.is_gun(item):
		# Up over the head, for everyone to see.
		angles["ArmR"] = Vector3(2.7 - _lean.x, 0, 0.3)
		angles["ForearmR"] = Vector3(0.25, 0, 0)
	return angles


## Whether this is a passenger with their legs dangling off the back.
func sits_on_back() -> bool:
	return spot > 0 and spot == kart.stats.back_rider


## How far they look to the side, and how much they turn that way: not at all
## when they look over the front, which is right behind them.
func _look_from_back() -> Vector2:
	var aside := wrapf(_facing - PI, -PI, PI)
	return Vector2(aside, 1.0 - smoothstep(2.1, 2.9, absf(aside)))


func _perched_angles() -> Dictionary:
	var look := _look_from_back()
	var turn := clampf(look.x, -0.9, 0.9) * look.y
	var swing := sin(_sway * 1.7) * 0.07
	return {
		"Torso": Vector3(0.05 + _lean.x, turn, _lean.y),
		"Head": Vector3(_lean.x * 0.5 + look_wanted.x * 0.6 * look.y, clampf(look.x - turn, -0.9, 0.9) * look.y, _lean.y),
		"ArmL": Vector3(0.6, 0, -0.5), "ForearmL": Vector3(0.6, 0, 0),
		"ArmR": Vector3(0.6, 0, 0.3), "ForearmR": Vector3(0.6, 0, 0),
		"ThighL": Vector3(1.42, 0.05, 0), "ShinL": Vector3(-1.32 + swing, 0, 0),
		"ThighR": Vector3(1.42, -0.05, 0), "ShinR": Vector3(-1.32 - swing, 0, 0),
	}


## Standing up, or with both hands on the gun on top.
func _riding_angles() -> Dictionary:
	if sits_on_back():
		return _perched_angles()
	var angles := _standing_angles()
	angles["Head"] = Vector3(look_wanted.x * 0.6, 0, 0)
	if kart.gunner() == self:
		angles["ArmL"] = Vector3(1.5 + look_wanted.x * 0.5, 0, 0.2)
		angles["ArmR"] = Vector3(1.5 + look_wanted.x * 0.5, 0, -0.2)
	return angles


## Places every part by turning it, and whatever hangs from it, about its joint.
## A lean is shared between the hips and the waist, which bends the body.
func _pose(angles: Dictionary, base: Transform3D, snaps := true) -> void:
	if snaps:
		_bendy.snap(angles)
	var lean: Vector3 = angles["Torso"]
	angles["Hips"] = lean * HIPS_SHARE
	angles["Torso"] = lean * (1.0 - HIPS_SHARE)
	var turned := {"": Transform3D.IDENTITY}
	var holds: Array[Vector3] = []
	if state == State.DRIVING and _holding > 0.0:
		holds = kart.hands_of(self)
	for part: String in PARENTS:
		var pivot: Vector3 = _pivots[part]
		var way := Basis.from_euler(angles[part])
		if _raised > 0.0 and state == State.ON_FOOT:
			if part == "ArmL" or part == "ArmR":
				_reach_for_gun(part.right(1), base * turned["Torso"], pivot)
			if part in _reaches:
				way = way.slerp(_reaches[part], smoothstep(0.0, 1.0, _raised))
		elif holds:
			if part == "ArmL" or part == "ArmR":
				_hold_on(part.right(1), holds[0 if part == "ArmL" else 1], base * turned["Torso"], pivot)
			if part in _reaches:
				way = way.slerp(_reaches[part], smoothstep(0.0, 1.0, _holding))
		var turn := Transform3D(way, pivot).translated_local(-pivot)
		turned[part] = turned[PARENTS[part]] * turn
		_parts[part].global_transform = base * turned[part] * _rest[part]


## Works out how to bend an arm so that its hand is on a gun held up to the eyes.
func _reach_for_gun(side: String, body: Transform3D, shoulder: Vector3) -> void:
	_reaches.erase("Arm" + side)
	_reaches.erase("Forearm" + side)
	if not Weapon.SIGHTS.has(item) or side == "L" and (not Weapon.is_long(item) or lost & ARM_L):
		return
	var facing := Basis.looking_at(Items.way_of(self)) * Basis(Vector3.RIGHT, gun_pitch())
	var eye: Vector3 = _parts["Torso"].global_position + Vector3.UP * 0.4 + Basis(Vector3.UP, facing.get_euler().y) * FollowCamera.EYES
	var gun := Weapon.at_eye(item, Transform3D(facing, eye))
	if not looks_out and Weapon.SIGHTS[item].x == 0.0:
		gun = gun.translated_local(Weapon.SHOULDERED)
	var hand: Vector3 = Weapon.HANDLES[item] if side == "R" else Weapon.GRIPS[item]
	_bend_arm(side, body.affine_inverse() * (gun * hand) - shoulder)


## The same for a hand on the wheel, unless it is busy.
func _hold_on(side: String, at: Vector3, body: Transform3D, shoulder: Vector3) -> void:
	_reaches.erase("Arm" + side)
	_reaches.erase("Forearm" + side)
	var is_busy := is_blowing or has_item_in_hand() and not has_gun_away()
	if side == "R" and is_busy or lost & (ARM_L if side == "L" else ARM_R):
		return
	_bend_arm(side, body.affine_inverse() * at - shoulder)


func _bend_arm(side: String, gap: Vector3) -> void:
	var reach := clampf(gap.length(), 0.12, UPPER_ARM + LOWER_ARM - 0.005)
	var bend := acos(clampf((reach * reach - UPPER_ARM * UPPER_ARM - LOWER_ARM * LOWER_ARM) / (2.0 * UPPER_ARM * LOWER_ARM), -1.0, 1.0))
	# Turns the bent arm to where the hand has to be, with the elbow hanging down.
	var bent := Vector3(0.0, -UPPER_ARM - LOWER_ARM * cos(bend), -LOWER_ARM * sin(bend)).normalized()
	var elbow := Vector3(0.35 if side == "R" else -0.35, -1.0, 0.0)
	_reaches["Arm" + side] = _frame(gap.normalized(), elbow) * _frame(bent, Vector3.DOWN).transposed()
	_reaches["Forearm" + side] = Basis(Vector3.RIGHT, bend)


static func _frame(along: Vector3, beside: Vector3) -> Basis:
	var across := along.cross(beside).normalized()
	return Basis(along, across, along.cross(across))


func _reset_interpolation() -> void:
	reset_physics_interpolation()
	for part: RigidBody3D in _parts.values():
		part.reset_physics_interpolation()


func _random_vector(size: float) -> Vector3:
	return Vector3(randf_range(-size, size), randf_range(-size, size), randf_range(-size, size))
