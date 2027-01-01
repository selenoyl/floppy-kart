class_name Kart
extends RigidBody3D
## Arcade kart: one rigid body held up by four raycast springs.
## Set throttle and steer from outside (player, AI or network).

## Hit something hard enough to throw the driver out.
signal crashed
## Bumped once too often.
signal lost_wheel(at: Vector3)
## A tank has had enough.
signal wrecked

enum Boost { DRIFT, PAD, ITEM, START, TRICK }

const HARD_LANDING := 14.0
const SPRING_LENGTH := 0.45
## Planes have all of their lift at this speed, and none at half of it.
const LIFT_SPEED := 16.0
const LET_DOWN_SPEED := 2.4
## In the water, just about.
const LET_GO_AT := 0.22
const THRUST := 13.0
## How much slower it gets going straight up, and faster going down.
const CLIMB_COST := 11.0
const LEVEL_POWER := 0.74
const LEAST_POWER := 0.5
const FLY_TURN := 1.25
const FLY_PITCH := 1.2
const STEEPEST := 1.1
const MOST_BANK := 1.05
## Planes turn back out here, and don't get any higher.
const SKY_ENDS := 385.0
const CEILING := 190.0
## A plane rolls over in 2 PI of these.
const ROLL_SPEED := 5.2
## Of its speed, with its wheels in the wind.
const WHEELS_DOWN := 0.85
## How far the guns in the wings can point off to the side.
const WING_GUNS_TURN := 0.13
## Losing this much speed at once is the end of a plane. A gentle landing on its
## wheels is not, and one on its belly has to be gentler still.
const PLANE_CRASH := 9.0
const BELLY_CRASH := 5.0
const TIPPED_CRASH := 2.5
const GEAR_SECONDS := 1.7
## Moved further than this at once, it was put there rather than going there.
const JUMPS_FROM := 4.0
## Seconds after takeoff until the wheels go up by themselves.
const TUCKS_AFTER := 1.2
## Which part of that time each leg of a plane takes, and how it swings away. One
## after the other, as the pump has only so much to give.
const GEAR_LEGS := {
	"L": [0.0, 0.78, Vector3(0.0, 0.0, -PI / 2.0)],
	"R": [0.2, 1.0, Vector3(0.0, 0.0, PI / 2.0)],
	"Tail": [0.08, 0.66, Vector3(PI / 2.0, 0.0, 0.0)],
}
## Between the ground and the body of a kart, more or less.
const CLEARANCE := 0.4
## Slower than this for this long, and an empty kart goes to sleep.
const STILL := 0.06
const RESTS_AFTER := 1.0
const MAX_WHEEL_ANGLE := 0.5
## Length of axle.res.
const AXLE := 1.24
const MAX_STEERING_ANGLE := 1.3
## Hands go along with this much of that, from a bit above the middle.
const HANDS_TURN := 0.55
const HANDS_UP := 0.25
const HANDLE_ENDS := 0.04
const SIDE_GRIP_RESPONSE := 12.0
const MIN_DRIFT_SPEED := 7.0
const DRIFT_ANGLE_RESPONSE := 4.0
## A drift starts this far into its slide.
const DRIFT_KICK := 0.4
## Steering against a drift works this much faster than steering into it.
const DRIFT_SWAP_BOOST := 2.0
## Sliding less than this earns no boost.
const LEAST_CHARGING_SLIDE := 0.25
## Seconds of drifting needed for each boost level, and the boost each one gives.
const BOOST_CHARGE_TIMES: Array[float] = [0.8, 1.8]
const BOOST_SECONDS: Array[float] = [0.7, 1.4]
const SPARK_COLORS: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.3, 0.7, 1.0), Color(1.0, 0.5, 0.1)]
const BOOST_ACCELERATION := 2.5
## Boosts of different kinds stack. Each one on top makes the kart faster, and
## they keep each other going for at least this long.
const STACK_SECONDS := 1.6
## Every click of a golden wheel makes the kart this much faster on top of the
## boost, up to so many clicks. They wear off at this many a second.
const SPUR_POWER := 0.045
const MOST_SPURS := 8.0
const SPURS_FADE := 3.0
const SPUR_PUSH := 1.6
const SPUR_SECONDS := 0.7
const STACK_POWER: Array[float] = [1.0, 1.0, 1.2, 1.35, 1.45, 1.5]
const STACK_COLORS: Array[Color] = [
	Color.WHITE, Color(1.0, 0.5, 0.1), Color(1.0, 0.25, 0.85), Color(0.55, 0.3, 1.0), Color(1.0, 0.95, 0.6), Color.WHITE,
]
## A hop this close to the end of a ramp, before or after, makes the driver do a
## trick. Landing it gives a boost.
const TRICK_WISH_SECONDS := 0.35
const TRICK_WINDOW := 0.45
const TRICK_CLEARANCE := 1.4
const TRICK_SECONDS := 0.75
const TRICK_BOOST_SECONDS := 0.8
const TRICKS := 3
## Where karts can leap: how much higher than a hop, and what a second press in
## the air does.
const LEAP := 2.75
const DODGE_PUSH := 7.0
const DODGE_LIFT := 2.2
## The keys give a leap a direction: this much to the side, and ahead or back.
const LEAP_ASIDE := 4.2
const LEAP_AHEAD := 1.2
## Just off the ground still counts as on it, but not right after a leap.
const LEAP_LATE := 0.15
const LEAP_AGAIN := 0.45
## Without a driver, karts slow down this much faster, so they are easier to
## catch up with.
const EMPTY_KART_DRAG := 4.0
const AIR_LEVELLING := 5.0
const AIR_STEERING := 2.0
## How much more firmly karts level out while flying over sticky road.
const STICKY_LEVELLING := 4.0
const SECONDS_BEFORE_SELF_RIGHTING := 2.5
const SECONDS_BEFORE_DRIVER_FALLS_OUT := 0.5
## Losing this much speed in a single physics step counts as a crash.
const CRASH_SPEED_LOST := 8.0
## Walls are more forgiving, so scraping along one is fine.
const WALL_CRASH_SPEED_LOST := 15.0
## Losing this much in one step dents the kart. A full helping of dents pops a
## wheel off.
const DENT_SPEED_LOST := 3.0
const FULL_DENT_SPEED := 22.0
const SECONDS_BETWEEN_DENTS := 0.5
const MOST_WHEELS_OFF := 2
## A spare turns up after this long.
const WHEEL_SECONDS := 45.0
const SPEED_PER_WHEEL_OFF := 0.12
const SAG := 0.17
const LIMP_PULL := 0.09
const LIMP_WOBBLE := 0.26
## Spinning on grease.
const SLIP_SECONDS := 1.1
const SLIP_SPIN := 8.5
const SLIP_GRIP := 0.12
## In sand, karts without a boost are held to this share of their top speed.
const SAND_SPEED := 0.42
const SAND_BRAKING := 16.0
const PARKED := 1.5
## Turrets tell where they point in the driver's look, which only goes so far.
const TURRET_LOOK := 1.25 / PI
const MOST_BARREL_DOWN := -0.34
const BARREL_KICK := 0.3
## Armor also makes crashes easier to sit through.
const ARMOR_IN_CRASHES := 1.4
const ARMOR_AGAINST_DENTS := 0.45
## How long the kart remembers scraping a wall.
const SCRAPE_SECONDS := 0.35
## How fast the nose swings away from a wall it is pushed against.
const WALL_TURN := 3.5
## Push away from the wall, giving the nose room to swing.
const WALL_PUSH := 6.0
## Noses pointing straighter at a wall than this stay put, unless steered.
const HEAD_ON := 0.9
## Scraping faster than this throws sparks.
const SPARK_SPEED := 4.0
const SPARK_SECONDS := 0.1
const SLOW_AT_WALL := 4.0
## Sticky road holds karts with this acceleration instead of gravity, as long as
## they keep moving.
const STICKING := 12.0
## Stronger while the wheels are off the road, so jumps come back down to it.
const STICKING_IN_AIR := 32.0
const SLOWEST_STICKING := 6.0
## Boosts are held to this on sticky road. Any faster and karts get flung off.
const FASTEST_STICKING := 30.0
## Keeps sticking this long after the wheels leave the road, such as in a hop.
const STICKY_SECONDS := 0.5

@export var stats: KartStats:
	set(value):
		stats = value
		if is_node_ready():
			_apply_stats()

## -1 (brake or reverse) to 1 (full power).
var throttle := 0.0
## -1 (right) to 1 (left).
var steer := 0.0
## True while the drift button is held.
var drift_held := false
var driver: Dummy
## Passengers, or null, for each place in the stats.
var riders: Array[Dummy] = []
## Whoever is hanging on to the kart from outside.
var grabbed_by: Dummy
## Online: the host decides about crashes and rescues.
var obeys_host := false
## Online: only copying what the host says, not driven on this PC.
var is_puppet := false:
	set(value):
		is_puppet = value
		gravity_scale = 0.0 if value else 1.0
## True while waiting for a race to start: the engine does nothing.
var is_held := false
## Where it hangs beside the ship, for landing boats.
var davit := Vector3.INF
## What people can stand in, for landing boats.
var boat: LandingBoat
## Back on deck, for whoever changes their mind.
var deck_spot := Vector3.INF
## House rules change these: how fast it is, how well it holds the road and how
## easily it falls apart, compared to usual.
var pace := 1.0
var grip_share := 1.0
var frailty := 1.0
var wheels_on_ground := 0
## Which wheels have come off, one bit each.
var wheels_off := 0:
	set(value):
		for i in 4:
			if (value & ~wheels_off) >> i & 1:
				_throw_wheel(i)
			elif (wheels_off & ~value) >> i & 1:
				_put_wheel_back(i)
		wheels_off = value
## Which set of wheels is on, see Wheels. Drivers bring their own, which stay on
## until someone else drives.
var wheels := Wheels.ORDINARY
var wheel_radius := Wheels.ORDINARY_RADIUS
## 0 is good as new. At 1 a wheel comes off. Below 0 is tougher than new.
var dents := 0.0
## In a war it doesn't lose wheels, but smokes, then burns, and then blows up.
var can_blow_up := false
## Seconds until the bang, or -1 while there's no fire.
var _burning := -1.0
var _flames: CPUParticles3D
const BURN_SECONDS := 4.0
## Bumping into things does less than being shot at.
const CRASH_SHARE := 0.22
const BURNING := 4
## Which road this races on, if any.
var road: TrackRoad
## 0 when not drifting, 1 when drifting left, -1 when drifting right.
var drift_side := 0
## How far into the drift the kart is, from -1 (hard right) to 1 (hard left).
## Steering moves it, so a drift can be held anywhere in between.
var slide := 0.0
## Seconds of boost left.
var boost_left: float:
	get:
		return _boosts.max()
## Which trick the driver is doing, from 1, or 0 for none.
var trick := 0
var trick_time := 0.0
## What can be seen and heard from outside, also for other players' karts.
var is_sliding := false
var is_boosting := false
## How many boosts are stacked up.
var boosts_shown := 0

## Away from whatever is holding the kart down. Only differs from straight up on
## sticky road.
var up := Vector3.UP

static var _stack_glows := {}

## Seconds left of each kind.
var _spurs := 0.0
var _boosts: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _trick_wish := 0.0
## Whether a hop is a real jump here, which goes where the keys say.
var can_leap := false
## How much harder than usual a crash has to be here to throw the driver out.
var sturdiness := 1.0
## Up in the air, on its wings.
var is_aloft := false
## The driver leaves the gun on top alone, as there is a place for someone else.
var needs_gunner := false
## Whoever is at the wheel puts their own gun away.
var keeps_hands_on_wheel := false
var _is_wrecking := false
var _propeller: Node3D
## A plane's, which go up into the wings.
var wheels_up := false
## Whether the next takeoff pulls them up, and whether it was the last to do so.
var _will_tuck := false
var _has_tucked := false
var _leaving_for := 0.0
var _gear: Node3D
var _smoke: CPUParticles3D
## How bad things are for a plane, from 0 to 3.
var damage_shown := 0
var _gear_up := 0.0
## How long it still sticks after leaving a sticky road.
var sticky_seconds := STICKY_SECONDS
## How much of its weight it keeps while sticking.
var weight_on_walls := 0.0
## The color of a team, on karts with a place for it.
var team_paint: Material:
	set(value):
		if value != team_paint:
			team_paint = value
			_paint_team()
var _has_dodged := false
var _since_leap := 9.0
var _air_time := 0.0
var _sticky_left := 0.0
var _drift_time := 0.0
var _drift_was_held := false
var _time_tipped := 0.0
var _last_velocity := Vector3.ZERO
var _wall_normal := Vector3.ZERO
var _scrape_point := Vector3.ZERO
var _scrape_left := 0.0
var _body: Node3D
## What the driver holds on to, which turns with the front wheels.
var _steering: Node3D
var _steering_at_rest := Basis.IDENTITY
## Where hands go, left and right: on the wheel or the stick, or on the gun.
var _rim := 0.0
var _grips: Array[Node3D] = []
var _handles := AABB()
var _steered := 0.0
var _body_shapes: Array[Node] = []
var _wheel_spin := 0.0
## Set by the level every step.
var is_in_sand := false
## Where the water is, for a boat that has run aground. Boats only go that way.
var way_to_water := Vector3.ZERO
var _rested := 0.0

## 1 for a kart, and more for bigger things.
var size := 1.0
## Only on things with a gun on top.
var turret: Node3D
var barrel: Node3D
var _barrel_at := Vector3.ZERO
var _kick := 0.0
var _shapes := {}

static var _chassis: PackedVector3Array = []

var _until_dent := 0.0
var _until_wheel := 0.0
var _slip_left := 0.0
var _slip_side := 1.0

## The part of the kart that people can touch, climb into and be hit by.
@onready var shell: AnimatableBody3D = $Shell
@onready var _sparks: Array[CPUParticles3D] = [$SparksLeft, $SparksRight]
@onready var _halo: MeshInstance3D = $Halo
@onready var _scrape_sparks: CPUParticles3D = $ScrapeSparks
@onready var _wheels: Array[RayCast3D] = [$FrontLeft, $FrontRight, $BackLeft, $BackRight]
@onready var _axles: Array[MeshInstance3D] = [$AxleFront, $AxleBack]


func _ready() -> void:
	add_to_group("karts")
	_apply_stats()


## Speed along the direction the kart is facing. Negative in reverse.
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


## Puts the kart upright and still at a position, facing along yaw.
func place_at(point: Vector3, yaw: float) -> void:
	sleeping = false
	if point.distance_to(global_position) > JUMPS_FROM:
		for who: Dummy in get_tree().get_nodes_in_group("dummies"):
			# Whoever holds on to it or stands in it stays behind.
			if who.hanging_on == self:
				who.let_go()
			if who.aboard == self:
				who.aboard = null
	_jump_to(Transform3D(Basis(Vector3.UP, yaw), point))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_end_drift()
	stop_boosting()
	_time_tipped = 0.0
	is_aloft = false
	wheels_up = false
	_will_tuck = false
	_last_velocity = Vector3.ZERO
	up = Vector3.UP
	_sticky_left = 0.0
	reset_physics_interpolation()


## Puts it somewhere else at once. Left to itself the shell would fly there within
## one step, and drag along whoever touches it at thousands of meters a second.
func _jump_to(where: Transform3D) -> void:
	global_transform = where
	if not is_node_ready():
		return
	var body := shell.get_rid()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, shell.global_transform)
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_KINEMATIC)


## Puts a tipped-over kart back on its wheels where it is.
func flip_upright() -> void:
	place_at(global_position + Vector3.UP, global_rotation.y)


## Online: heads for where the host says the kart is. It still bumps into things
## on the way, so hitting it feels solid.
func follow(point: Vector3, turn: Quaternion, speed: Vector3, spin: Vector3) -> void:
	var gap := point - global_position
	if gap.length() > JUMPS_FROM:
		_jump_to(Transform3D(Basis(turn), point))
		reset_physics_interpolation()
		gap = Vector3.ZERO
	var turn_gap := turn * quaternion.inverse()
	if turn_gap.w < 0.0:
		turn_gap = -turn_gap
	linear_velocity = speed + gap * 12.0
	angular_velocity = spin + Vector3(turn_gap.x, turn_gap.y, turn_gap.z) * 24.0


## Until told otherwise. See BounceNet.
func pass_through_walls(does_so: bool) -> void:
	collision_mask = collision_mask & ~Dummy.WORLD if does_so else collision_mask | Dummy.WORLD


## Online: nudges the kart without disturbing how it drives.
func shift(offset: Vector3, turn: Quaternion, push: Vector3) -> void:
	if stats.is_fixed:
		return
	var there := Transform3D(Basis(turn * quaternion).orthonormalized(), global_position + offset)
	if offset.length() > JUMPS_FROM:
		_jump_to(there)
	else:
		global_transform = there
	linear_velocity += push
	_last_velocity += push


## Knocks some of the kart's health off. Only the host's opinion counts.
func dent(amount: float) -> void:
	if obeys_host or is_puppet:
		return
	if can_blow_up:
		if _burning >= 0.0 or _is_wrecking:
			return
		dents = minf(dents + amount, 1.0)
		if dents == 1.0:
			_burning = BURN_SECONDS
		return
	dents += amount * frailty * (1.0 - Upgrades.TOUGHNESS * _upgrade(Upgrades.Kind.BUMPER))
	if dents >= 1.0:
		dents = 0.0
		pop_wheel()


## Of the box it drives on, seen from above.
func half_size() -> Vector2:
	var half := Vector2.ZERO
	for point: Vector3 in $Shape.shape.points:
		half = half.max(Vector2(absf(point.x), absf(point.z)))
	return half


## The share of a push that gets through its armor.
func push_share() -> float:
	return 1.0 - 0.8 * stats.armor


## How bad a bang is for it.
func bang(amount: float) -> void:
	dent(amount * (1.0 - ARMOR_AGAINST_DENTS * stats.armor))


func pop_wheel() -> void:
	if obeys_host or is_puppet:
		return
	if stats.has_treads:
		if stats.flies:
			wreck()
			return
		if driver:
			wrecked.emit()
		for aboard in everyone():
			aboard.go_limp(linear_velocity * 0.5 + Vector3.UP * 11.0)
		return
	if wheels_lost() >= MOST_WHEELS_OFF:
		return
	var on := range(4).filter(func(i: int) -> bool: return not wheels_off >> i & 1)
	var wheel: int = on.pick_random()
	wheels_off |= 1 << wheel
	_until_wheel = WHEEL_SECONDS
	lost_wheel.emit(_wheels[wheel].global_position)


## The end of a plane. Whoever is in charge puts a new one somewhere.
func wreck() -> void:
	if obeys_host or is_puppet or _is_wrecking:
		return
	_is_wrecking = true
	_burning = -1.0
	wrecked.emit()
	for aboard in everyone():
		aboard.go_limp(linear_velocity * 0.4 + Vector3.UP * 9.0)
	_is_wrecking = false


## Up into the wings, or back out for landing. Not while it stands on them.
func toggle_wheels() -> void:
	if not stats.flies or not wheels_up and wheels_on_ground > 0:
		return
	if _has_tucked and is_folding():
		# They are on their way up as it is, and whoever presses it wants that.
		return
	wheels_up = not wheels_up
	_will_tuck = false
	_has_tucked = false


## Pulls the wheels up once a plane is on its way, unless its pilot already did.
## Only once after each time on the ground, so that they stay down for a landing.
func _tuck_wheels(delta: float) -> void:
	# A bounce while landing is no takeoff.
	_leaving_for = _leaving_for + delta if throttle > 0.05 and linear_velocity.y > -1.0 else 0.0
	if _will_tuck and _leaving_for > TUCKS_AFTER:
		_will_tuck = false
		_has_tucked = not wheels_up
		wheels_up = true


func _fold_gear() -> void:
	for leg: String in GEAR_LEGS:
		var how: Array = GEAR_LEGS[leg]
		var share := smoothstep(how[0], how[1], _gear_up)
		(_gear.get_node(leg) as Node3D).rotation = how[2] * share


## Whether its legs are on the move, for the sound.
func is_folding() -> bool:
	return _gear != null and _gear_up != float(wheels_up)


## What the other PCs should know about its wheels, in 4 bits.
func wheels_to_share() -> int:
	return int(wheels_up) if stats.flies else damage() if can_blow_up else wheels_off


func show_wheels(bits: int) -> void:
	if stats.flies:
		wheels_up = bits & 1
	elif can_blow_up:
		damage_shown = bits
	elif wheels_off != bits:
		wheels_off = bits


func fix() -> void:
	dents = 0.0
	_burning = -1.0
	wheels_off = 0


## 0 is as new, 2 and 3 smoke, and from 4 on it is time to get out.
func damage() -> int:
	if obeys_host or is_puppet:
		return damage_shown
	return BURNING if _burning >= 0.0 else clampi(int(dents * 4.0), 0, 3)


func is_burning() -> bool:
	return can_blow_up and damage() == BURNING


func _burn(delta: float) -> void:
	_show_damage(damage())
	if _burning >= 0.0 and not (obeys_host or is_puppet):
		_burning -= delta
		if _burning < 0.0:
			wreck()


func wheels_lost() -> int:
	return (wheels_off & 1) + (wheels_off >> 1 & 1) + (wheels_off >> 2 & 1) + (wheels_off >> 3 & 1)


## Spins the kart round, out of control.
func slip(side: float) -> void:
	_slip_left = SLIP_SECONDS
	_slip_side = side
	_end_drift()


func is_slipping() -> bool:
	return _slip_left > 0.0


func is_on_ground() -> bool:
	return _wheels.any(func(wheel: RayCast3D) -> bool: return wheel.is_colliding())


func is_tipped() -> bool:
	return global_basis.y.dot(up) < 0.4


## The driver, and whoever rides along.
func everyone() -> Array[Dummy]:
	var aboard: Array[Dummy] = []
	if driver:
		aboard.append(driver)
	for rider in riders:
		if rider:
			aboard.append(rider)
	return aboard


## Where someone could sit: 0 behind the wheel, from 1 for passengers, or -1.
## Nobody rides along with the other side.
func place_for(who: Dummy) -> int:
	if driver == null:
		return 0
	var level: Level = get_tree().get_first_node_in_group("levels") if riders else null
	return riders.find(null) + 1 if level and level.spares(who, driver) and null in riders else -1


## Whoever has the gun on top: the first passenger, or else the driver.
func gunner() -> Dummy:
	return null if barrel == null else riders[0] if riders and riders[0] or stats.gun_needs_gunner or needs_gunner else driver


## How big the wheel is, and where the gun on top is held.
func _measure_grips() -> void:
	_rim = 0.0
	_handles = AABB()
	_grips.assign(_body.find_children("Grip?", "Marker3D"))
	var rim: MeshInstance3D = _body.get_node_or_null("Steering/Rim")
	if rim:
		var half := rim.get_aabb().size / 2.0
		_rim = maxf(half.x, half.z) - half[half.min_axis_index()]
	var handles: MeshInstance3D = _body.get_node_or_null("Turret/Barrel/Handles")
	if handles:
		_handles = handles.transform * handles.get_aabb()


## The places for the hands of whoever sits there, left and right. None for
## passengers.
func hands_of(who: Dummy) -> Array[Vector3]:
	if who == gunner() and _grips.size() == 2:
		return [_grips[0].global_position, _grips[1].global_position]
	if who == gunner() and who != driver:
		if not _handles.has_volume():
			return []
		var middle := _handles.get_center()
		var wide := _handles.size.x / 2.0 - HANDLE_ENDS
		return [barrel.global_transform * Vector3(-wide, middle.y, middle.z), barrel.global_transform * Vector3(wide, middle.y, middle.z)]
	if who != driver:
		if not who.sits_on_back():
			return []
		return [global_transform * stats.back_holds[0], global_transform * stats.back_holds[1]]
	if _rim == 0.0:
		# A stick, with one hand above the other.
		if not _steering.visible:
			return []
		return [_steering.global_transform * Vector3(-0.03, -0.02, 0.02), _steering.global_transform * Vector3(0.03, 0.05, 0.02)]
	# The hands slide along the rim, or they'd end up crossed.
	var column := _steering.get_parent_node_3d().global_transform * Transform3D(_steering_at_rest, _steering.position)
	var turned := _steered * MAX_STEERING_ANGLE * HANDS_TURN
	return [column * (Vector3(-_rim, 0, 0).rotated(Vector3.UP, turned - HANDS_UP)), column * (Vector3(_rim, 0, 0).rotated(Vector3.UP, turned + HANDS_UP))]


## Whether anyone sits or stands in it.
func is_in_use() -> bool:
	return not everyone().is_empty() or boat != null and get_tree().get_nodes_in_group("dummies").any(func(who: Dummy) -> bool: return who.aboard == self)


## Whoever sits there. See place_for.
func who_is_at(place: int) -> Dummy:
	return riders[place - 1] if place else driver


## Lets go of everything, for when the driver leaves.
func release_controls() -> void:
	throttle = 0.0
	steer = 0.0
	drift_held = false


func boost(kind: Boost, seconds: float) -> void:
	_boosts[kind] = maxf(_boosts[kind], seconds * (1.0 + Upgrades.BOOST_TIME * _upgrade(Upgrades.Kind.BOOST)))
	if boost_stack() > 1:
		for i in _boosts.size():
			if _boosts[i] > 0.0:
				_boosts[i] = maxf(_boosts[i], STACK_SECONDS)


## One click of a golden wheel.
func spur() -> void:
	boost(Boost.ITEM, SPUR_SECONDS)
	_spurs = minf(_spurs + 1.0, MOST_SPURS)
	if _spurs < MOST_SPURS:
		linear_velocity -= global_basis.z * SPUR_PUSH


func stop_boosting() -> void:
	_boosts.fill(0.0)
	_spurs = 0.0
	trick = 0


func has_boost(kind: Boost) -> bool:
	return _boosts[kind] > 0.0


## How many kinds of boost are going at once.
func boost_stack() -> int:
	return _boosts.filter(func(left: float) -> bool: return left > 0.0).size()


## Does a trick if the kart is just leaving a ramp.
func wish_for_trick() -> void:
	_trick_wish = TRICK_WISH_SECONDS


## 0 for no boost earned yet, then 1 and 2.
func boost_level() -> int:
	if stats.flies:
		# Nothing to charge up there, so this tells how bad things are.
		return damage()
	var level := 0
	for seconds in BOOST_CHARGE_TIMES:
		if _drift_time >= seconds:
			level += 1
	return level


func _apply_stats() -> void:
	mass = stats.mass
	riders.resize(stats.riders.size())
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = stats.is_fixed
	_grow(stats.size)
	collision_mask = Dummy.WORLD | Dummy.KARTS | (Dummy.WATER | Dummy.HULLS if stats.floats else 0)
	for wheel in _wheels:
		wheel.collision_mask = Dummy.WORLD | Dummy.DITCHES | (Dummy.WATER if stats.floats else 0)
	if _body:
		_body.queue_free()
		for shape in _body_shapes:
			shape.queue_free()
	_body = stats.body_scene.instantiate()
	_measure_grips()
	Welder.weld_alike(_body, ["Steering", "Turret", "Turret/Barrel", "Team", "Propeller", "Gear", "Gear/L", "Gear/R", "Gear/Tail", "Ramp"])
	add_child(_body)
	_paint_team()
	boat = _body as LandingBoat
	if boat:
		boat.kart = self
		add_to_group("boats")
	_steering = _body.get_node("Steering")
	_steering_at_rest = _steering.basis
	turret = _body.get_node_or_null("Turret")
	barrel = turret.get_node("Barrel") if turret else null
	_propeller = _body.get_node_or_null("Propeller")
	_gear = _body.get_node_or_null("Gear")
	_barrel_at = barrel.position if barrel else Vector3.ZERO
	for wheel in _wheels:
		wheel.get_node("Visual").visible = not stats.has_treads
	for axle in _axles:
		axle.visible = not stats.has_treads
	# People bump into the real shape of the kart. The kart itself drives on a
	# simple box, which keeps the handling smooth.
	_body_shapes = _body.find_children("Solid*", "CollisionShape3D")
	for shape: CollisionShape3D in _body_shapes:
		shape.owner = null
		shape.reparent(shell, false)


func _paint_team() -> void:
	var parts: Node = _body.get_node_or_null("Team") if _body else null
	if parts:
		for part: MeshInstance3D in parts.find_children("*", "MeshInstance3D", true, false):
			part.material_override = team_paint


## Moves the wheels apart and makes them bigger. The shapes are shared by all
## karts, so bigger ones get their own.
func _grow(new_size: float) -> void:
	wheel_radius = Wheels.radius(wheels) * _wheel_size()
	if is_equal_approx(new_size, size) and wheels == Wheels.ORDINARY and _shapes.is_empty() and stats.legs == 0.0:
		return
	size = new_size
	if _chassis.is_empty():
		_chassis = $Shape.shape.points
	var shape := ConvexPolygonShape3D.new()
	var points := Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * _chassis
	# Big ones reach down as far as karts do, or karts would fit underneath.
	for i in points.size():
		if points[i].y < 0.0:
			points[i].y -= maxf(CLEARANCE * (size - 1.0), 0.0)
	# Wheels that stick out keep walls away too.
	var wheel_width := Wheels.width(wheels) * _wheel_size()
	var wide := clampf(_wheel_room(0) + (wheel_width - Wheels.ORDINARY_WIDTH) / 2.0, 0.0, 0.25)
	for i in points.size():
		points[i].x += signf(points[i].x) * wide * size
	shape.points = points
	$Shape.shape = shape
	var things: Array[Node3D] = [$Shape, $SparksLeft, $SparksRight, $Halo]
	things.append_array(_wheels)
	for child: Node3D in $Shell.get_children():
		if child.name.begins_with("Wheel"):
			things.append(child)
	for child in $Effects.get_children():
		if child is Node3D:
			things.append(child)
	for thing in things:
		if thing not in _shapes:
			_shapes[thing] = thing.position
		thing.position = _shapes[thing] * size
		if thing is RayCast3D:
			thing.target_position = Vector3.DOWN * (SPRING_LENGTH + wheel_radius + stats.legs) * size
			thing.get_node("Visual").scale = Vector3.ONE * size
			if thing.has_node("Visual/Special"):
				thing.get_node("Visual/Special").scale = Vector3.ONE * _wheel_size()
		elif thing.name.begins_with("Wheel"):
			thing.position.x += signf(thing.position.x) * _wheel_room(0 if thing.position.z < 0.0 else 2) * size
			var tire := CylinderShape3D.new()
			tire.radius = (wheel_radius - 0.04) * size
			tire.height = wheel_width * size
			thing.shape = tire
			thing.disabled = stats.has_treads
	_halo.scale = Vector3.ONE * size


func _wheel_size() -> float:
	return stats.wheel_sizes[wheels] if wheels < stats.wheel_sizes.size() else 1.0


## How much further out than usual a wheel sits.
func _wheel_room(i: int) -> float:
	var at := wheels + (0 if i < 2 else Wheels.SETS.size() + 1)
	return stats.wheel_room[at] if at < stats.wheel_room.size() else 0.0


## Where a driver who looks at a point would hold their head, for the turret.
func look_for(point: Vector3) -> Vector2:
	# Not the kart itself: a boat rocks on the waves, and its gun with it.
	var way := turret.get_parent_node_3d().global_basis.inverse() * (point - barrel.global_position)
	return Vector2(clampf(atan2(way.y, Vector2(way.x, way.z).length()), MOST_BARREL_DOWN, stats.barrel_up), atan2(-way.x, -way.z) * TURRET_LOOK)


## The eyes of a standing gunner who looks that way, with the turret there.
func gunner_eye(turret_at: Vector3, way: Vector3) -> Vector3:
	var flat := way.slide(up)
	if flat.length() < 0.01:
		flat = -turret.global_basis.z
	return turret_at + Basis.looking_at(flat.normalized(), up) * (_barrel_at + Aiming.STANDING_GUNNER)


func muzzle() -> Vector3:
	return barrel.get_node("Muzzle").global_position


## The end of each barrel. Most guns have one.
func muzzle_ends() -> Array[Node3D]:
	if barrel.has_node("MuzzleL"):
		return [barrel.get_node("MuzzleL"), barrel.get_node("MuzzleR")]
	return [barrel.get_node("Muzzle")]


func way_of_gun() -> Vector3:
	return -barrel.global_basis.z


func kick_gun(amount: float) -> void:
	_kick = amount


func _turn_turret(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 2.2)
	if barrel == null:
		return
	var by := gunner()
	var look := by.look_wanted if by and by.state == Dummy.State.DRIVING else Vector2(-0.05, turret.rotation.y * TURRET_LOOK)
	if stats.flies:
		look = Vector2(clampf(look.x, -WING_GUNS_TURN, WING_GUNS_TURN), clampf(look.y / TURRET_LOOK, -WING_GUNS_TURN, WING_GUNS_TURN) * TURRET_LOOK)
	turret.rotation.y = rotate_toward(turret.rotation.y, look.y / TURRET_LOOK, stats.turret_speed * delta)
	barrel.rotation.x = move_toward(barrel.rotation.x, look.x, stats.turret_speed * 0.6 * delta)
	barrel.position = _barrel_at + barrel.basis.z * BARREL_KICK * _kick


func _physics_process(delta: float) -> void:
	_scrape_left -= delta
	_show_scraping()
	_turn_turret(delta)
	if can_blow_up:
		_burn(delta)
	if stats.is_fixed:
		return
	var wanted := Wheels.on(driver.look) if driver and stats.size == 1.0 and not stats.has_treads else wheels
	if wanted != wheels:
		_change_wheels(wanted)
	if _gear and _gear_up != float(wheels_up):
		_gear_up = move_toward(_gear_up, float(wheels_up), delta / GEAR_SECONDS)
		_fold_gear()
	if _propeller and driver:
		_propeller.rotate_z(-(12.0 + 26.0 * clampf(linear_velocity.length() / stats.top_speed, 0.0, 1.0)) * delta)
	if is_puppet:
		trick_time += delta
		_last_velocity = linear_velocity
		is_aloft = stats.flies and linear_velocity.length() > LIFT_SPEED * 0.5 and not is_on_ground()
		for wheel in _wheels:
			wheel.force_raycast_update()
		_stick(_wheel_normal(), delta)
		_move_wheel_visuals(delta)
		return
	if driver:
		_rested = 0.0
	elif sleeping:
		return
	can_sleep = false
	if is_hanging():
		_hang()
		return
	_check_for_crash(delta)
	_slip_left -= delta
	var ground_normal := _push_springs()
	_stick(ground_normal, delta)
	for i in _boosts.size():
		_boosts[i] = maxf(_boosts[i] - delta, 0.0)
	_spurs = maxf(_spurs - SPURS_FADE * delta, 0.0)
	if stats.flies:
		_fly(delta)
	else:
		_update_trick(delta)
		_update_drift(delta)
	if is_aloft:
		_time_tipped = 0.0
		_move_wheel_visuals(delta)
		continuous_cd = true
		return
	if wheels_on_ground > 0:
		var traction := wheels_on_ground / 4.0
		_drive(ground_normal, traction, delta)
		if _slip_left > 0.0:
			_hold_sideways(ground_normal, traction * SLIP_GRIP)
			_spin_towards(SLIP_SPIN * _slip_side, ground_normal, traction)
		elif _is_against_wall():
			_turn_from_wall(ground_normal, traction)
		elif drift_side != 0:
			_slide_through_corner(ground_normal, traction)
		else:
			_hold_sideways(ground_normal, traction)
			_turn(ground_normal, traction)
	else:
		_steady_in_air()
	_right_itself(delta)
	_move_wheel_visuals(delta)
	continuous_cd = _might_go_through(delta)
	if driver == null:
		_rest(delta)


## Lift, and once off the ground, everything else as well. It goes where the
## driver looks, by leaning into the turn, but never upside down.
func _fly(delta: float) -> void:
	var ahead := -global_basis.z
	var speed := linear_velocity.dot(ahead)
	var lift := smoothstep(LIFT_SPEED * 0.5, LIFT_SPEED, speed)
	is_aloft = wheels_on_ground == 0 and lift > 0.0
	show_effects(false, 0, boost_level())
	if driver == null:
		lift *= 0.6
	apply_central_force(-get_gravity() * mass * lift)
	if wheels_on_ground > 0:
		_will_tuck = true
		_leaving_for = 0.0
		if driver and throttle > 0.0 and lift > 0.9:
			apply_central_force(Vector3.UP * mass * 7.0)
		elif throttle <= 0.0:
			# Down for good, and not back up at the first bump.
			apply_central_force(get_gravity() * mass * lift * 0.7)
		return
	var is_on_belly := wheels_up and throttle <= 0.0 and _wheels.any(func(wheel: RayCast3D) -> bool: return wheel.is_colliding())
	if is_on_belly:
		apply_central_force(-linear_velocity.slide(Vector3.UP) * 0.9 * mass)
	if not is_aloft:
		return
	_tuck_wheels(delta)
	var wanted := stats.top_speed * (1.0 if throttle > 0.05 else LEAST_POWER if throttle < -0.05 else LEVEL_POWER) * (1.0 if wheels_up else WHEELS_DOWN) if driver and not is_on_belly else 0.0
	wanted -= ahead.y * CLIMB_COST
	apply_central_force(ahead * (move_toward(speed, wanted, (THRUST if wanted > speed else THRUST * 0.5) * delta) - speed) / delta * mass)
	apply_central_force(-(linear_velocity - ahead * speed) * 3.6 * lift * mass)
	var aim := driver.aim.normalized() if driver and driver.aim.length() > 0.1 else ahead - Vector3.UP * 0.4
	var at := global_position
	if maxf(absf(at.x), absf(at.z)) > SKY_ENDS:
		aim = Vector3(-at.x, 0.0, -at.z).normalized()
	if at.y > CEILING:
		aim.y = minf(aim.y, -0.08)
	var turned := global_basis.orthonormalized().get_euler()
	var aside := angle_difference(turned.y, atan2(-aim.x, -aim.z))
	var climb := clampf((clampf(asin(clampf(aim.y, -1.0, 1.0)), -STEEPEST, STEEPEST) - turned.x) * 2.8, -FLY_PITCH, FLY_PITCH) - (1.0 - lift) * 0.9
	var bank := clampf(angle_difference(turned.z, clampf(aside * 1.7, -MOST_BANK, MOST_BANK)) * 4.0, -3.2, 3.2)
	if driver and absf(steer) > 0.2:
		# Round and round, for as long as the button is held.
		bank = steer * ROLL_SPEED
	var spin := Vector3.UP * clampf(aside * 2.6, -FLY_TURN, FLY_TURN) + ahead.cross(Vector3.UP).normalized() * climb + global_basis.z * bank
	angular_velocity = angular_velocity.lerp(spin, 1.0 - exp(-6.0 * delta))


## Whether it is still on the ropes beside the ship. Goes by nothing but where
## it is, so that every PC agrees.
func is_hanging() -> bool:
	if not davit.is_finite() or global_position.y < LET_GO_AT:
		return false
	return Vector2(global_position.x - davit.x, global_position.z - davit.z).length() < 1.0


## Goes down once somebody steps on it, and then all the way.
func _hang() -> void:
	var goes_down := global_position.y < davit.y - 0.05 or driver and throttle > 0.1 and not is_held
	linear_velocity = (davit - global_position).slide(Vector3.UP) * 4.0 + Vector3.DOWN * (LET_DOWN_SPEED if goes_down else 0.0)
	apply_central_force(-get_gravity() * mass)
	angular_velocity = global_basis.y.cross(Vector3.UP) * 4.0
	_last_velocity = linear_velocity
	wheels_on_ground = 0


## Nobody in it and not going anywhere. There can be twenty of them about, and
## pushing against the ground is work. Anything that touches it wakes it up.
func _rest(delta: float) -> void:
	var is_still := wheels_on_ground == 4 and linear_velocity.length() < STILL and angular_velocity.length() < STILL and boost_left <= 0.0 and _slip_left <= 0.0
	_rested = _rested + delta if is_still else 0.0
	if _rested > RESTS_AFTER:
		can_sleep = true
		sleeping = true
		_rested = 0.0


## Whether to have the engine look for collisions between steps. That holds the
## kart back for a step at every bump, so only near walls and before a hard
## landing.
func _might_go_through(delta: float) -> bool:
	var from := global_position + up * 0.3
	var side := global_basis.x * 1.7 * size
	for way: Vector3 in [linear_velocity * delta * 2.0 + linear_velocity.normalized() * 1.2 * size, side, -side]:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, Dummy.WORLD))
		if hit.is_empty():
			continue
		if absf(hit.normal.dot(up)) < 0.6 or wheels_on_ground < 2 and hit.normal.dot(linear_velocity) < -HARD_LANDING:
			return true
	return false


func _check_for_crash(delta: float) -> void:
	_until_dent -= delta
	if wheels_off and not obeys_host:
		_until_wheel -= delta
		if _until_wheel <= 0.0:
			fix()
	var lost := _last_velocity - linear_velocity
	if stats.flies and (driver or is_aloft or _last_velocity.length() > LIFT_SPEED * 0.5):
		var most := TIPPED_CRASH if global_basis.y.y < 0.3 else BELLY_CRASH if wheels_up else PLANE_CRASH
		if lost.length() > most:
			_last_velocity = linear_velocity
			wreck()
			return
	# Landing hard is not a crash, so only count speed lost along the ground.
	var hit := lost.slide(up).length()
	# So is brushing anything while hanging upside down.
	var is_scrape := _scrape_left > SCRAPE_SECONDS - 0.03 or _sticky_left > 0.0
	var limit := WALL_CRASH_SPEED_LOST * sturdiness if is_scrape else CRASH_SPEED_LOST * sturdiness
	limit *= 1.0 + ARMOR_IN_CRASHES * stats.armor
	if driver and not obeys_host and hit > limit:
		crashed.emit()
		for aboard in everyone():
			aboard.kart_crashed(_last_velocity)
	if driver and hit > DENT_SPEED_LOST and _until_dent <= 0.0:
		_until_dent = SECONDS_BETWEEN_DENTS
		dent(clampf(hit / FULL_DENT_SPEED, 0.15, 0.55) * (CRASH_SHARE if can_blow_up else 1.0))
	_last_velocity = linear_velocity


## Holds the body up. Returns the average normal of the ground under the wheels.
func _push_springs() -> Vector3:
	var omega := TAU * stats.spring_frequency
	var stiffness := mass / 4.0 * omega * omega
	var damping := mass / 4.0 * 2.0 * stats.spring_damping * omega
	var normal_sum := Vector3.ZERO
	wheels_on_ground = 0
	for i in _wheels.size():
		var wheel := _wheels[i]
		wheel.force_raycast_update()
		if wheels_up or not wheel.is_colliding():
			continue
		wheels_on_ground += 1
		var normal := wheel.get_collision_normal()
		normal_sum += normal
		var length := wheel.global_position.distance_to(wheel.get_collision_point())
		var squash := (SPRING_LENGTH + wheel_radius + stats.legs - (SAG if wheels_off >> i & 1 else 0.0)) * size - length
		var offset := wheel.global_position - global_position
		var point_velocity := linear_velocity + angular_velocity.cross(offset)
		var push := squash * stiffness - point_velocity.dot(normal) * damping
		apply_force(normal * maxf(push, 0.0), offset)
	return normal_sum.normalized() if normal_sum.length() > 0.01 else Vector3.UP


func _wheel_normal() -> Vector3:
	var sum := Vector3.ZERO
	for wheel in _wheels:
		if wheel.is_colliding():
			sum += wheel.get_collision_normal()
	return sum.normalized() if sum.length() > 0.01 else up


## On sticky road, swaps gravity for a pull towards the road.
func _stick(ground_normal: Vector3, delta: float) -> void:
	var is_on_sticky := _wheels.any(func(wheel: RayCast3D) -> bool:
		var ground := wheel.get_collider() as Node if wheel.is_colliding() else null
		return ground != null and ground.is_in_group(TrackRoad.STICKY))
	var above := Vector3.ZERO
	if not is_on_sticky and wheels_on_ground == 0 and _sticky_left > 0.0 and road:
		above = road.up_in_stunt(global_position)
	_sticky_left = sticky_seconds if is_on_sticky or above != Vector3.ZERO else _sticky_left - delta
	if _sticky_left <= 0.0 or linear_velocity.length() < SLOWEST_STICKING:
		up = Vector3.UP
		_sticky_left = 0.0
		return
	if is_on_sticky:
		up = ground_normal
	elif above != Vector3.ZERO:
		up = above
	elif wheels_on_ground > 0:
		# Rolled off the end, onto normal ground.
		_sticky_left = 0.0
		up = Vector3.UP
		return
	if not is_puppet:
		var pull := STICKING if wheels_on_ground > 0 else STICKING_IN_AIR
		var sideways := road.pull_to_middle(global_position) if above != Vector3.ZERO else Vector3.ZERO
		apply_central_force((-up * pull + sideways - get_gravity() * (1.0 - weight_on_walls)) * mass)


func _update_trick(delta: float) -> void:
	_trick_wish -= delta
	trick_time += delta
	if wheels_on_ground > 0:
		_air_time = 0.0
		if trick and wheels_on_ground > 1:
			trick = 0
			if driver:
				boost(Boost.TRICK, TRICK_BOOST_SECONDS)
		return
	_air_time += delta
	if trick == 0 and _trick_wish > 0.0 and driver and _air_time < TRICK_WINDOW and _sticky_left <= 0.0 and _is_well_clear():
		trick = randi_range(1, TRICKS)
		trick_time = 0.0
		_trick_wish = 0.0


## Hops and speed bumps don't get this high.
func _is_well_clear() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * TRICK_CLEARANCE * size, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _update_drift(delta: float) -> void:
	var just_pressed := drift_held and not _drift_was_held
	_drift_was_held = drift_held
	if just_pressed:
		wish_for_trick()
	_since_leap += delta
	if can_leap and just_pressed:
		if _since_leap > LEAP_AGAIN and (wheels_on_ground > 1 or _air_time < LEAP_LATE):
			_leap()
		elif wheels_on_ground < 2 and not _has_dodged and driver:
			_dodge()
	elif just_pressed and wheels_on_ground > 2:
		apply_central_impulse(up * stats.hop * mass)
	elif wheels_on_ground > 2 and _since_leap > LEAP_AGAIN:
		_has_dodged = false
	if drift_side == 0:
		# Steering any time while holding the button starts the drift, so a hop
		# can come first.
		if drift_held and wheels_on_ground > 2 and absf(steer) > 0.3 and forward_speed() > MIN_DRIFT_SPEED and _since_leap > LEAP_AGAIN:
			drift_side = 1 if steer > 0.0 else -1
			slide = DRIFT_KICK * drift_side
	elif not drift_held:
		var level := boost_level()
		if level > 0:
			boost(Boost.DRIFT, BOOST_SECONDS[level - 1])
		_end_drift()
	elif linear_velocity.length() < MIN_DRIFT_SPEED * 0.6:
		_end_drift()
	elif wheels_on_ground > 0:
		var rate := stats.drift_response if absf(steer) > 0.05 else stats.drift_ease
		if steer * slide < 0.0:
			rate *= DRIFT_SWAP_BOOST
		slide = move_toward(slide, steer, rate * delta)
		# The boost charge carries over when changing sides, so linking drifts
		# pays off.
		if slide != 0.0:
			drift_side = 1 if slide > 0.0 else -1
		if absf(slide) > LEAST_CHARGING_SLIDE:
			_drift_time += delta
	show_effects(drift_side != 0 and wheels_on_ground > 0, boost_stack(), boost_level())


## Off the ground or a wall, and a bit to where the driver steers.
func _leap() -> void:
	_since_leap = 0.0
	_has_dodged = false
	if drift_side:
		_end_drift()
	apply_central_impulse((up * stats.hop * LEAP - global_basis.x * steer * LEAP_ASIDE - global_basis.z * throttle * LEAP_AHEAD) * mass)


## Lunges ahead in the air, or to where the driver steers, with a flip.
func _dodge() -> void:
	_has_dodged = true
	trick = randi_range(1, TRICKS)
	trick_time = 0.0
	_trick_wish = 0.0
	var ahead := (-global_basis.z).slide(Vector3.UP).normalized()
	if absf(steer) > 0.3 or throttle < -0.1:
		ahead = (ahead * signf(throttle) + ahead.cross(Vector3.DOWN) * steer).normalized()
	apply_central_impulse((ahead * DODGE_PUSH + Vector3.UP * DODGE_LIFT) * mass)


func show_effects(drifting: bool, stack: int, level: int) -> void:
	if stats.flies:
		_show_damage(level)
		return
	is_sliding = drifting
	is_boosting = stack > 0
	_halo.visible = is_boosting
	if stack != boosts_shown:
		boosts_shown = stack
		_halo.material_override = glow_for(stack) if stack > 1 else null
		_halo.scale = Vector3.ONE * size * (1.0 + 0.2 * maxi(stack - 1, 0))
	for spark in _sparks:
		spark.emitting = drifting or is_boosting
		spark.color = STACK_COLORS[stack] if is_boosting else SPARK_COLORS[level]


## Smoke from the engine, from halfway on.
func _show_damage(level: int) -> void:
	damage_shown = level
	if _smoke == null:
		if level < 2:
			return
		_smoke = CPUParticles3D.new()
		_smoke.amount = 30
		_smoke.lifetime = 1.1
		_smoke.mesh = ShotLooks.cloud()
		_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_smoke.gravity = Vector3.UP * 2.0
		_smoke.spread = 180.0
		_smoke.initial_velocity_max = 0.8
		_smoke.position = Vector3(0, 0.5, -1.9)
		_smoke.emitting = false
		add_child(_smoke)
	_smoke.emitting = level > 1 and (is_aloft or can_blow_up)
	if can_blow_up and not stats.flies:
		_smoke.position = Vector3(0, 0.75, -half_size().y * 0.55)
		if level == BURNING:
			_smoke.position += Vector3(0, 0.9, 0.3)
		_smoke.gravity = Vector3.UP * 3.5
		_smoke.color = Color(0.75, 0.75, 0.75) if level < 3 else Color(0.24, 0.23, 0.22)
	if level == BURNING and _flames == null:
		_flames = _smoke.duplicate()
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo = true
		_flames.material_override = glow
		_flames.emitting = true
		_flames.amount = 36
		_flames.lifetime = 0.5
		_flames.color = Color.WHITE
		_flames.color_ramp = _flame_colors()
		_flames.position = Vector3(0, 0.55, -half_size().y * 0.4)
		_flames.gravity = Vector3.UP * 6.0
		_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_flames.emission_box_extents = Vector3(half_size().x * 0.6, 0.1, half_size().y * 0.5)
		_flames.scale_amount_min = 0.3
		_flames.scale_amount_max = 0.75
		add_child(_flames)
		var hiss := AudioStreamPlayer3D.new()
		hiss.stream = preload("res://sounds/fuse.wav")
		hiss.unit_size = 14.0
		_flames.add_child(hiss)
		hiss.play()
	if _flames and level != BURNING:
		_flames.queue_free()
		_flames = null
	_smoke.scale_amount_min = 0.25 if level < 3 else 0.45
	_smoke.scale_amount_max = 0.6 if level < 3 else 1.1


static func _flame_colors() -> Gradient:
	var colors := Gradient.new()
	colors.offsets = [0.0, 0.45, 1.0]
	colors.colors = [Color(1.0, 0.85, 0.3), Color(1.0, 0.42, 0.08), Color(0.3, 0.1, 0.05)]
	return colors


## Other players' tricks are only copied, so which one it is may differ.
func show_trick(is_tricking: bool) -> void:
	if is_tricking and trick == 0:
		trick = randi_range(1, TRICKS)
		trick_time = 0.0
	elif not is_tricking and trick_time > TRICK_SECONDS:
		trick = 0


func glow_for(stack: int) -> ShaderMaterial:
	if stack not in _stack_glows:
		var glow: ShaderMaterial = _halo.mesh.surface_get_material(0).duplicate()
		glow.set_shader_parameter("paint", STACK_COLORS[stack])
		glow.set_shader_parameter("strength", 1.6 + 0.6 * (stack - 1))
		_stack_glows[stack] = glow
	return _stack_glows[stack]


func _end_drift() -> void:
	drift_side = 0
	_drift_time = 0.0
	slide = 0.0


func _drive(normal: Vector3, traction: float, delta: float) -> void:
	var forward := (-global_basis.z).slide(normal).normalized()
	var speed := linear_velocity.dot(forward)
	if drift_side != 0:
		speed = linear_velocity.slide(normal).length()
	var engine := _upgrade(Upgrades.Kind.ENGINE)
	var top_speed := stats.top_speed * pace * (1.0 + Upgrades.TOP_SPEED * engine)
	var acceleration := stats.acceleration * pace * (1.0 + Upgrades.ACCELERATION * engine)
	var target := 0.0
	var rate := stats.coasting if driver else stats.coasting * EMPTY_KART_DRAG
	if _slip_left > 0.0:
		pass
	elif boost_left > 0.0:
		target = top_speed * stats.boost_power * STACK_POWER[boost_stack()] * (1.0 + SPUR_POWER * _spurs)
		if _sticky_left > 0.0:
			target = minf(target, FASTEST_STICKING)
		rate = acceleration * BOOST_ACCELERATION
	elif is_held:
		pass
	elif throttle > 0.0:
		target = top_speed * throttle
		if speed < -0.5:
			rate = stats.braking
		elif speed < target:
			rate = acceleration
	elif throttle < 0.0:
		target = stats.reverse_speed * throttle
		rate = stats.braking if speed > 0.5 else acceleration
	var is_parked := driver == null and stats.gun and not stats.floats and absf(speed) < PARKED
	if is_parked:
		rate = stats.braking
	if is_in_sand and stats.floats:
		# Grinds to a stop, and can only be backed out again.
		target *= SAND_SPEED if forward.dot(way_to_water) * target > 0.0 else 0.0
		is_parked = target == 0.0 and absf(speed) < PARKED
		if absf(speed) > absf(target):
			rate = SAND_BRAKING
	elif is_in_sand and boost_left <= 0.0:
		target *= SAND_SPEED
		if absf(speed) > absf(target):
			rate = SAND_BRAKING
	# Boosts make up for it, or nobody would make a jump until the spare turns up.
	if wheels_off and boost_left <= 0.0:
		target *= 1.0 - SPEED_PER_WHEEL_OFF * wheels_lost()
	var change := move_toward(speed, target, rate * delta) - speed
	var push := forward * change / delta
	if is_parked:
		# Or it would creep down the hill.
		push -= get_gravity().slide(normal)
	if _is_against_wall() and push.dot(_wall_normal) < 0.0:
		push = push.slide(_wall_normal)
	apply_force(push * mass * traction, _lean_point())


func _hold_sideways(normal: Vector3, traction: float) -> void:
	if _since_leap < LEAP_LATE:
		# On its way up already.
		return
	var right := global_basis.x.slide(normal).normalized()
	var slide := linear_velocity.dot(right)
	var grip := stats.grip * grip_share * (1.0 + Upgrades.GRIP * _upgrade(Upgrades.Kind.TIRES))
	var push := clampf(-slide * SIDE_GRIP_RESPONSE, -grip, grip)
	apply_force(right * push * mass * traction, _lean_point())


func _turn(normal: Vector3, traction: float) -> void:
	var speed := forward_speed()
	# No turning on the spot, and steering flips in reverse like a real car.
	var target := (steer + _limp()) * _turn_rate_at(speed) * clampf(speed / 5.0, -1.0, 1.0)
	_spin_towards(target, normal, traction)


## With a wheel missing, the kart pulls to that side and wobbles.
func _limp() -> float:
	if wheels_off == 0:
		return 0.0
	var pull := 0.0
	for i in 4:
		if wheels_off >> i & 1:
			pull += LIMP_PULL if i % 2 == 0 else -LIMP_PULL
	return pull + LIMP_WOBBLE * sin(Engine.get_physics_frames() * 0.16)


## Bends the kart's path around the corner without losing speed, while the body
## points further into the corner than it is travelling.
func _slide_through_corner(normal: Vector3, traction: float) -> void:
	var travel := linear_velocity.slide(normal)
	var speed := travel.length()
	if speed < 1.0:
		return
	var forward := (-global_basis.z).slide(normal).normalized()
	var angle := travel.signed_angle_to(forward, normal)
	# The path bends with how sideways the kart really is, so what you see is
	# what you get.
	var path_turn := _turn_rate_at(speed) * stats.drift_turn * clampf(angle / stats.drift_angle, -1.0, 1.0)
	var left := normal.cross(travel).normalized()
	apply_force(left * speed * path_turn * mass * traction, _lean_point())
	var correction := (stats.drift_angle * slide - angle) * DRIFT_ANGLE_RESPONSE
	_spin_towards(path_turn + correction, normal, traction)


## Remembers the wall being scraped, so the kart can peel off it.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	for i in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		if absf(normal.dot(up)) < 0.5 and state.get_contact_collider_object(i) is StaticBody3D:
			_wall_normal = normal.slide(up).normalized()
			_scrape_left = SCRAPE_SECONDS
			_scrape_point = state.get_contact_collider_position(i)


## Whether metal is grinding along a wall right now.
func is_scraping() -> bool:
	return _scrape_left > SCRAPE_SECONDS - SPARK_SECONDS and linear_velocity.length() > SPARK_SPEED


func _show_scraping() -> void:
	var bare := _bare_corner()
	_scrape_sparks.emitting = is_scraping() or bare != Vector3.ZERO
	if bare != Vector3.ZERO and not is_scraping():
		_scrape_sparks.global_position = bare
		_scrape_sparks.direction = global_basis.z + up * 0.4
	elif _scrape_sparks.emitting:
		_scrape_sparks.global_position = _scrape_point + Vector3.UP * 0.15
		_scrape_sparks.direction = _wall_normal * 0.5 + linear_velocity.normalized() * 0.6 + Vector3.UP * 0.5


## Where a corner without its wheel drags along the ground, if one does.
func _bare_corner() -> Vector3:
	if wheels_off and linear_velocity.length() > SPARK_SPEED:
		for i in 4:
			if wheels_off >> i & 1 and _wheels[i].is_colliding():
				return _wheels[i].get_collision_point() + up * 0.05
	return Vector3.ZERO


## The wheel bounces away for show. It touches nobody, so every PC has its own.
func _change_wheels(which: int) -> void:
	wheels = which
	_grow(stats.size)
	for i in _wheels.size():
		var visual: Node3D = _wheels[i].get_node("Visual")
		Wheels.put_on(visual, which)
		if not wheels_off >> i & 1:
			_pop_in(visual)


func _pop_in(visual: Node3D) -> void:
	for part: Node3D in visual.get_children():
		create_tween().tween_property(part, "scale", Vector3.ONE * _wheel_size(), 0.5).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _throw_wheel(i: int) -> void:
	if not is_node_ready():
		return
	var visual: Node3D = _wheels[i].get_node("Visual")
	visual.hide()
	var loose: RigidBody3D = preload("res://karts/loose_wheel.tscn").instantiate()
	Wheels.put_on(loose, wheels)
	get_parent().add_child(loose)
	for part: Node3D in loose.get_children():
		part.scale *= size * _wheel_size()
	loose.global_transform = Transform3D(global_basis.orthonormalized(), visual.global_position + up * 0.3)
	var side := global_basis.x * (-1.0 if i % 2 == 0 else 1.0)
	loose.linear_velocity = linear_velocity * 0.9 + side * randf_range(3.0, 6.0) + up * randf_range(6.0, 9.0)
	loose.angular_velocity = -global_basis.x * randf_range(12.0, 25.0)


func _put_wheel_back(i: int) -> void:
	if not is_node_ready():
		return
	var visual: Node3D = _wheels[i].get_node("Visual")
	visual.show()
	_pop_in(visual)
	$Sounds/Fixed.play()


## Whether the kart is being driven nose first into a wall.
func _is_against_wall() -> bool:
	return _scrape_left > 0.0 and throttle > 0.0 and (-global_basis.z).dot(_wall_normal) < -0.05


## Swings the nose along the wall, even when stopped, so nobody gets stuck.
func _turn_from_wall(normal: Vector3, traction: float) -> void:
	var forward := (-global_basis.z).slide(normal).normalized()
	var side := signf(forward.cross(_wall_normal).dot(normal))
	if linear_velocity.length() < SLOW_AT_WALL:
		# Nearly stopped, so the player chooses which way to swing round.
		if absf(steer) > 0.3:
			side = signf(steer)
		elif forward.dot(_wall_normal) < -HEAD_ON:
			side = 0.0
	_spin_towards(side * WALL_TURN, normal, traction)
	if side != 0.0 and linear_velocity.dot(_wall_normal) < 1.0:
		apply_central_force(_wall_normal * WALL_PUSH * mass * traction)


func _turn_rate_at(speed: float) -> float:
	var speed_share := clampf(absf(speed) / stats.top_speed, 0.0, 1.0)
	var better := 1.0 + Upgrades.TURNING * _upgrade(Upgrades.Kind.TIRES)
	return stats.turn_rate * better * lerpf(1.0, stats.high_speed_turn, speed_share)


## How far the driver has upgraded something.
func _upgrade(kind: Upgrades.Kind) -> int:
	return Upgrades.level(driver.look, kind) if driver else 0


func _spin_towards(target: float, normal: Vector3, traction: float) -> void:
	var spin_up := (target - angular_velocity.dot(normal)) * stats.steer_response
	apply_torque(get_inverse_inertia_tensor().inverse() * normal * spin_up * traction)


## Gently levels the kart and allows a little steering while flying.
func _steady_in_air() -> void:
	var firmness := 1.0 if _sticky_left <= 0.0 else STICKY_LEVELLING
	var level := global_basis.y.cross(up) * AIR_LEVELLING * firmness * firmness
	var steering := up * (steer * AIR_STEERING - angular_velocity.dot(up))
	var damping := -angular_velocity.slide(up) * 1.5 * firmness
	apply_torque(get_inverse_inertia_tensor().inverse() * (level + steering + damping))


## Rescues a kart that has been lying on its side or roof for a while.
func _right_itself(delta: float) -> void:
	if is_tipped() and not obeys_host and linear_velocity.length() < 3.0:
		_time_tipped += delta
		if _time_tipped > SECONDS_BEFORE_DRIVER_FALLS_OUT:
			for aboard in everyone():
				aboard.go_limp(linear_velocity)
		if _time_tipped > SECONDS_BEFORE_SELF_RIGHTING:
			flip_upright()
	else:
		_time_tipped = 0.0


## Pushing below the centre of mass makes the body lean.
func _lean_point() -> Vector3:
	return -global_basis.y * stats.lean


func _move_wheel_visuals(delta: float) -> void:
	_steered = lerpf(_steered, steer, 1.0 - exp(-14.0 * delta))
	_steering.basis = _steering_at_rest * Basis(Vector3.UP, _steered * MAX_STEERING_ANGLE)
	if _body.has_method("roll") and linear_velocity.length() > 0.05:
		_body.roll(forward_speed() * delta, steer * delta)
	_wheel_spin = wrapf(_wheel_spin - forward_speed() / (wheel_radius * size) * delta, 0.0, TAU)
	for i in _wheels.size():
		var wheel := _wheels[i]
		var visual: Node3D = wheel.get_node("Visual")
		var drop := SPRING_LENGTH * size
		if wheel.is_colliding():
			drop = wheel.global_position.distance_to(wheel.get_collision_point()) - wheel_radius * size
		var angle := steer * MAX_WHEEL_ANGLE if i < 2 else 0.0
		visual.position = Vector3(_wheel_room(i) * size * (-1.0 if i % 2 == 0 else 1.0), -drop, 0.0)
		visual.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, _wheel_spin) * Basis.from_scale(Vector3.ONE * size)
	for i in _axles.size():
		var left: Vector3 = _wheels[i * 2].position + _wheels[i * 2].get_node("Visual").position
		var right: Vector3 = _wheels[i * 2 + 1].position + _wheels[i * 2 + 1].get_node("Visual").position
		var tilt := Basis(Vector3.BACK, atan2(right.y - left.y, right.x - left.x))
		_axles[i].transform = Transform3D(tilt * Basis.from_scale(Vector3(left.distance_to(right) / AXLE, size, size)), (left + right) / 2.0)
