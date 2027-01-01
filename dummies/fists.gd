class_name Fists
extends RefCounted
## A dummy's punches. A quick press throws a jab, which only pushes people back.
## Holding on winds up a haymaker, which pushes harder and, from half way,
## knocks them out. Clubs and cues swing at balls with these as well.

enum Mode { IDLE, WINDING, SWINGING }

const JAB_SECONDS := 0.28
const HAYMAKER_SECONDS := 0.36
## Holding for longer than this starts charging, until it can't get any harder.
const CHARGE_AFTER := 0.25
const FULL_AFTER := 1.2
## Putting takes a finer touch.
const PUTT_FULL_AFTER := 2.8
## Pulled back less than this, there is no shot.
const LEAST_PULL := 0.03
## Charged at least this much, a punch knocks people out.
const KNOCKS_OUT_FROM := 0.5
## The part of a swing that can hit.
const HITS_FROM := 0.25
const HITS_TO := 0.7
const REACH := 0.7
## Shoulder and elbow at pool: about to shoot, all the way back and all the way
## through. The hand stays above the edge of the table.
const CUE_READY := Vector2(1.2, 1.4)
const CUE_BACK := Vector2(0.75, 2.2)
const CUE_THROUGH := Vector2(1.4, 1.1)
const FIST_SIZE := 0.45
## How long the fists stay up afterwards.
const GUARD_SECONDS := 2.0

var mode := Mode.IDLE
## Seconds in this mode.
var time := 0.0
## 0 is a jab and 1 is the hardest haymaker.
var charge := 0.0
## This swing is for a golf ball.
var is_putt := false
## Or for the white ball at pool.
var is_pool_shot := false
## Standing over a ball. Players click once to get here, then drag the mouse back
## with the button held and let go. Robots just hold on for as long as it takes.
var is_in_position := false
## Dragging back right now.
var is_pulling := false

var _dummy: Dummy
## 1 for the right hand, -1 for the left.
var _hand := -1.0
var _has_hit := false
var _guard := 0.0
## Not before the button and the way there are let go.
var _can_pull := false
var _can_walk_off := false


func _init(dummy: Dummy) -> void:
	_dummy = dummy


func wind_up() -> void:
	if mode == Mode.IDLE and _dummy.has_free_hands():
		_hand = 1.0 if _dummy.has_item_in_hand() else -_hand
		# With one arm off, the other does all the work.
		if _dummy.lost & Dummy.ARM_R:
			_hand = -1.0
		elif _dummy.lost & Dummy.ARM_L:
			_hand = 1.0
		charge = 0.0
		is_in_position = _dummy.pull >= 0.0 and _dummy.pool_ball.is_finite()
		is_pulling = false
		_can_pull = false
		_can_walk_off = false
		_go_to(Mode.WINDING)


func stop() -> void:
	mode = Mode.IDLE
	charge = 0.0
	_guard = 0.0
	is_in_position = false
	is_pulling = false


func run(delta: float) -> void:
	time += delta
	_guard = GUARD_SECONDS if mode != Mode.IDLE else maxf(_guard - delta, 0.0)
	if _dummy.is_puppet:
		return
	if mode == Mode.WINDING and is_in_position:
		_line_up()
	elif mode == Mode.WINDING:
		var full_after := PUTT_FULL_AFTER if _is_at_golf_ball() else FULL_AFTER
		charge = clampf((time - CHARGE_AFTER) / (full_after - CHARGE_AFTER), 0.0, 1.0)
		if not _dummy.has_free_hands():
			stop()
		elif not _dummy.swing_held and time > 0.06:
			_has_hit = false
			_go_to(Mode.SWINGING)
			if _dummy.pool_ball.is_finite():
				# That one was for the white ball.
				_has_hit = true
			else:
				_dummy.velocity += -_dummy.global_basis.z * (1.5 + 3.5 * charge)
	elif mode == Mode.SWINGING:
		var share := _share()
		if share >= 1.0:
			charge = 0.0
			_go_to(Mode.IDLE)
		elif share > HITS_FROM and share < HITS_TO and not _has_hit and not _dummy.obeys_host:
			_try_to_hit()


## Stays over the ball until it is hit or they walk away from it.
func _line_up() -> void:
	var walks := _dummy.move_input.length() > 0.3
	_can_walk_off = _can_walk_off or not walks
	if not _dummy.has_free_hands() or not _dummy.pool_ball.is_finite() or walks and _can_walk_off and not is_pulling:
		stop()
	elif _dummy.swing_held:
		is_pulling = _can_pull
		charge = clampf(_dummy.pull, 0.0, 1.0) if is_pulling else 0.0
	elif is_pulling and charge >= LEAST_PULL:
		_has_hit = true
		is_in_position = false
		is_pulling = false
		_go_to(Mode.SWINGING)
	else:
		_can_pull = true
		is_pulling = false
		charge = 0.0


func _is_at_golf_ball() -> bool:
	return _dummy.item == Item.Kind.CLUB and _dummy.pool_ball.is_finite()


## Online: everything others need to see, in one byte.
func to_byte() -> int:
	return mode | int(_hand > 0.0) << 2 | roundi(charge * 31.0) << 3


func show_byte(byte: int) -> void:
	var new_mode := (byte & 3) as Mode
	_hand = 1.0 if byte & 4 else -1.0
	charge = (byte >> 3) / 31.0
	if new_mode != mode:
		_go_to(new_mode)


## Puts the arms where they should be, and twists the body into it.
func pose(angles: Dictionary) -> void:
	if _guard == 0.0:
		return
	angles["ArmL"] = Vector3(0.95, 0, 0.1)
	angles["ArmR"] = Vector3(0.95, 0, -0.1)
	angles["ForearmL"] = Vector3(1.6, 0, 0)
	angles["ForearmR"] = Vector3(1.6, 0, 0)
	if mode == Mode.IDLE:
		return
	if mode == Mode.WINDING:
		is_putt = _is_at_golf_ball()
		is_pool_shot = _dummy.item == Item.Kind.CUE and _dummy.pool_ball.is_finite()
	if is_putt and _dummy.has_arms():
		_pose_putt(angles)
		return
	var arm := Vector3.ZERO
	var elbow := 0.0
	var twist := 0.0
	var back := smoothstep(0.0, 0.2, time) * (0.35 + 0.65 * charge)
	if mode == Mode.WINDING:
		var shake := sin(time * 70.0) * 0.05 * charge
		arm = Vector3(-0.5, 0, 1.3) * back + Vector3(0.8, 0, 0) * (1.0 - back) + Vector3.ONE * shake
		elbow = 1.5
		twist = -0.8 * back
	else:
		var share := _share()
		# Out fast, and back slower.
		var out := smoothstep(0.0, 0.35, share) * (1.0 - smoothstep(0.65, 1.0, share))
		var is_haymaker := charge > 0.0
		arm = Vector3(0.6, 0, 0.9 if is_haymaker else 0.1).lerp(Vector3(1.6, 0, -0.1), out)
		elbow = lerpf(1.5, 0.05, out)
		twist = lerpf(-0.3, 1.0 if is_haymaker else 0.5, out)
	if is_pool_shot:
		var bend := CUE_READY.lerp(CUE_BACK, charge).lerp(CUE_THROUGH, cue_share())
		arm = Vector3(bend.x, 0, 0.12)
		elbow = bend.y
		twist = 0.0
	if not _dummy.has_arms():
		# Heads will do.
		angles["Torso"].x += 0.5 * back if mode == Mode.WINDING else -1.1 * sin(_share() * PI)
		angles["Head"].x += 0.3 * back if mode == Mode.WINDING else -0.4 * sin(_share() * PI)
		return
	var side := "R" if _hand > 0.0 else "L"
	angles["Arm" + side] = Vector3(arm.x, 0, arm.z * _hand)
	angles["Forearm" + side] = Vector3(elbow, 0, 0)
	angles["Torso"].y += twist * _hand
	# Eyes stay on the target.
	angles["Head"].y -= twist * _hand


## Bent over the ball with both hands on the club, which swings from the right to
## the left.
func _pose_putt(angles: Dictionary) -> void:
	var side := 0.55 - 1.1 * putt_share()
	angles["ArmL"] = Vector3(0.75, 0, 0.3 + side * 0.6)
	angles["ArmR"] = Vector3(0.75, 0, -0.3 + side * 0.6)
	angles["ForearmL"] = Vector3(0.2, 0, 0.2)
	angles["ForearmR"] = Vector3(0.2, 0, -0.2)
	angles["Torso"] = Vector3(-0.38, -0.35 * side, 0)
	angles["Head"] = Vector3(-0.35, 0.35 * side, 0)


## How far a pool shot has gone, from 0 while drawing back to 1 all the way
## through.
func cue_share() -> float:
	return smoothstep(0.0, 0.3, _share()) if mode == Mode.SWINGING else 0.0


## Where a putt's swing is, from 0 all the way back to 1 all the way through. The
## ball is at a half.
func putt_share() -> float:
	var back := 0.5 - 0.1 - 0.4 * charge
	if mode == Mode.WINDING:
		return lerpf(0.5, back, smoothstep(0.0, 0.2, time))
	return lerpf(back, 0.6 + 0.4 * charge, smoothstep(0.0, 0.5, _share()))


func _share() -> float:
	return minf(time / (HAYMAKER_SECONDS if charge > 0.0 else JAB_SECONDS), 1.0)


func _go_to(new_mode: Mode) -> void:
	mode = new_mode
	time = 0.0


func _try_to_hit() -> void:
	var tree := _dummy.get_tree()
	var query := PhysicsShapeQueryParameters3D.new()
	var fist := SphereShape3D.new()
	fist.radius = FIST_SIZE + 0.15 * charge + Weapon.WIDER.get(_dummy.item, 0.0)
	query.shape = fist
	query.transform.origin = _dummy.to_global(Vector3(0, 0.85, -REACH - Weapon.REACH.get(_dummy.item, 0.0)))
	query.collision_mask = Dummy.PEOPLE | Dummy.PARTS | Dummy.PROPS
	var victim: Dummy = null
	var prop: RigidBody3D = null
	for hit in _dummy.get_world_3d().direct_space_state.intersect_shape(query, 24):
		var person := (hit.collider if hit.collider is Dummy else hit.collider.owner) as Dummy
		if person == _dummy:
			continue
		if person == null:
			prop = hit.collider as RigidBody3D
		elif victim == null or _gap(person) < _gap(victim):
			victim = person
	var way := (-_dummy.global_basis.z).slide(Vector3.UP).normalized()
	if victim == null:
		for horde: Node in tree.get_nodes_in_group("horde"):
			if horde.take_punch(_dummy, query.transform.origin, fist.radius, way, charge):
				_has_hit = true
				return
	var was_limp := victim != null and victim.state == Dummy.State.LIMP
	var was_apart := victim != null and victim.is_in_pieces
	if victim and victim.is_unmovable:
		_has_hit = true
		_tell(Items.Event.UNMOVED, victim)
		tree.call_group("feats", "credit", _dummy, "zeros")
		if charge >= KNOCKS_OUT_FROM:
			_dummy.go_limp(way * -(4.0 + 4.0 * charge) + Vector3.UP * 3.0)
		else:
			_dummy.velocity -= way * 5.0
	elif victim and victim.blocks(way):
		_has_hit = true
		_tell(Items.Event.CLANG, victim)
		_dummy.reel(-way, charge)
	elif victim and victim.take_punch(_dummy, way, charge):
		_has_hit = true
		if _dummy.item == Item.Kind.CLUB and charge >= KNOCKS_OUT_FROM:
			var drive := Weapon.DRIVE + Weapon.DRIVE_CHARGED * charge
			victim.fling(way * drive.x + Vector3.UP * drive.y)
			_tell(Items.Event.FORE, victim)
		elif _dummy.item == Item.Kind.CHICKEN and not victim.is_in_pieces:
			_tell(Items.Event.SQUAWK, victim, way)
		elif victim.is_in_pieces:
			_tell(Items.Event.BURST, victim)
		else:
			_tell(Items.Event.HAYMAKER if charge >= KNOCKS_OUT_FROM else Items.Event.JAB, victim, way)
		tree.call_group("crowd", "see_punch", _dummy, victim)
		tree.call_group("feats", "credit", _dummy, "punches")
		tree.call_group("feats", "judge", _dummy, victim, was_limp, was_apart)
	elif prop and victim == null:
		_has_hit = true
		prop.sleeping = false
		var force := 2.2 if _dummy.item == Item.Kind.CLUB else 1.0
		prop.linear_velocity += (way * (3.0 + 7.0 * charge) + Vector3.UP * 2.0) * force


func _gap(person: Dummy) -> float:
	return person.global_position.distance_squared_to(_dummy.global_position)


func _tell(what: Items.Event, victim: Dummy, way := Vector3.ZERO) -> void:
	# Which way it went in degrees, with how hard it was in the thousands.
	var turn := posmod(roundi(rad_to_deg(atan2(way.x, way.z))), 360) + roundi(charge * 10.0) * 1000
	_dummy.get_tree().call_group("items", "happen", what, victim.torso.global_position + Vector3.UP * 0.7, turn)
