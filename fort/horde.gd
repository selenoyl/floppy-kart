class_name Horde
extends Node3D
## The Replacements: newer dummies, and lots of them. The host runs them all
## here, without giving each one a body of its own, and tells everyone else where
## they are. HordeLooks knows what they look like.

enum Kind { GRUNT, TINY, GIANT, JET, LID, BOMBER, MECH }
enum At { NOTHING, PERSON, GATE, OIL }

const STEP := 1.0 / 30.0
const MOST_ALIVE := 56
const SECONDS_BETWEEN_NEWS := 1.0 / 12.0
const BYTES_EACH := 9
## As in the other dummies, but the knees of a mech are somewhere else.
const SIZES: Array[float] = [1.0, 0.58, 2.6, 1.0, 1.05, 1.0, 1.0]
const TALL: Array[float] = [1.62, 1.0, 4.2, 1.62, 1.7, 2.0, 4.0]
const WIDE: Array[float] = [0.3, 0.24, 0.8, 0.36, 0.38, 0.34, 1.15]
## Above this share of their height a hit is one in the head. Of a mech it is
## whoever sits in it.
const HEAD_FROM: Array[float] = [0.72, 0.66, 0.72, 0.72, 0.72, 0.6, 0.77]
const HEALTH: Array[float] = [0.45, 0.13, 9.0, 0.5, 0.65, 0.3, 9.0]
const SPEED: Array[float] = [3.3, 4.9, 2.1, 5.5, 2.7, 4.3, 2.0]
const HITS_PEOPLE: Array[float] = [0.15, 0.07, 0.45, 0.0, 0.15, 0.0, 0.5]
## What a hit takes off a gate, in boards, and out of the tank, in percent.
const HITS_GATES: Array[float] = [0.3, 0.1, 1.6, 0.0, 0.3, 4.0, 1.5]
const DRINKS: Array[float] = [0.55, 0.25, 2.4, 0.0, 0.55, 9.0, 2.4]
const SWING_SECONDS: Array[float] = [0.9, 0.65, 1.7, 1.0, 1.0, 0.5, 1.6]
const REACH: Array[float] = [0.75, 0.5, 2.5, 0.0, 0.8, 0.9, 2.3]
## What each one leaves behind when it is scrapped.
const SCRAP: Array[int] = [2, 1, 20, 5, 3, 4, 30]
## How many little ones one of them is worth, when a wave is put together.
const WORTH: Array[float] = [1.0, 0.45, 9.0, 2.5, 1.6, 2.2, 12.0]
const BIG: Array[Kind] = [Kind.GIANT, Kind.MECH]
const SIGHT: Array[float] = [9.0, 9.0, 11.0, 60.0, 9.0, 7.0, 9.0]
## Bangs are worth more against big ones, or there'd be no end to them.
const BANG_ON_BIG := 2.6
const OWN_BANGS := 0.35
## Most of a mech is plate.
const MECH_ARMOR := 0.45
const IN_COCKPIT := 0.45
const FALL := 18.0
## Walking on, this one's legs go around once every so many meters.
const STRIDE := 2.1
const FLIES_AT := 6.6
const JET_KEEPS := 4.5
const DROPS_EVERY := Vector2(3.2, 5.5)
const AIM_SECONDS := 1.5
const ROCKETS := 5
const ROCKETS_EVERY := 0.17
const ROCKET_SIGHT := 46.0
const RESTS := Vector2(4.5, 7.5)
const ROCKET_SPREAD := 0.055
## What their own rockets and grenades do: how much at most, and how far off.
const ROCKET_BANG := Vector2(0.4, 3.4)
const GRENADE_BANG := Vector2(0.6, 4.2)
const BURST_SECONDS := 2.8
const MOST_REMAINS := 40
const BOWLED_FROM := 5.0
const STUNNED := 0.9
const GONE_AFTER := 0.5
const SEEN_WITHIN := 110.0


class Attacker:
	var id: int
	var kind: Kind
	var at: Vector3
	var yaw := 0.0
	## As it was a step ago.
	var was := Vector3.ZERO
	var was_yaw := 0.0
	var health := 1.0
	var mode := HordeLooks.Mode.WALK
	## For so long, bangs don't count.
	var spared := 0.0
	var share := 0.0
	var phase := randf() * TAU
	var flash := 0.0
	var seed := randf()
	var speed := Vector2.ZERO
	## Where it is flying, and whether it comes apart when it lands.
	var launch := Vector3.ZERO
	var is_dying := false
	var stunned := 0.0
	var foe: Dummy
	var until_look := randf() * 0.4
	var aims_at := At.NOTHING
	var gate := -1
	var has_hit := false
	var until_shot := randf_range(2.0, 4.0)
	var rockets := 0
	var target := Vector3.ZERO
	var side := 1.0 if randf() < 0.5 else -1.0
	var by: Dummy
	## On other PCs: where it was said to be, and for how long it wasn't mentioned.
	var said := Vector3.ZERO
	var said_yaw := 0.0
	var unheard := 0.0

	func middle() -> Vector3:
		return at + Vector3.UP * TALL[kind] * 0.5


class Remains:
	var kind: Kind
	var place: Transform3D
	var since := 0.0
	var luck := randf() * 50.0
	var turn := 0.0
	var seed := 0.0


var battle: HordeBattle
var map: HordeMap
var all: Array[Attacker] = []
## Still to come, in order.
var queue: Array[Kind] = []
var strength := 1.0
## And of all the others.
var toughness := 1.0
## How much harder they are on boards and oil.
var fury := 1.0
## How fast they follow each other.
var hurry := 1.0
## Which lanes they come down, as numbers of gates.
var lanes: Array[int] = [0]

var _next_id := 0
var _until_next := 0.0
var _since_step := 0.0
var _until_news := 0.0
var _remains: Array[Remains] = []
var _views: Array[MultiMeshInstance3D] = []
## Bangs that are about to happen: where, whose, how strong, and in how long.
var _bangs: Array = []
var _sounds: Array[AudioStreamPlayer3D] = []
var _next_sound := 0
var _items: Items


func _ready() -> void:
	name = "Horde"
	add_to_group("horde")
	add_to_group("bang_sensitive")
	_items = battle.items
	for kind: Kind in Kind.values():
		_views.append(_view(kind, MOST_ALIVE + MOST_REMAINS))
		add_child(_views[kind])
	for i in 10:
		var sound := AudioStreamPlayer3D.new()
		sound.unit_size = 9.0
		sound.max_distance = 90.0
		add_child(sound)
		_sounds.append(sound)


static func _view(kind: Kind, most: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	# Without these, everything in the mesh would count as black.
	many.use_colors = true
	many.mesh = HordeLooks.mesh_of(kind)
	many.instance_count = most
	many.visible_instance_count = 0
	for i in most:
		many.set_instance_color(i, Color.WHITE)
	# They move every frame anyway.
	many.physics_interpolation_quality = MultiMesh.INTERP_QUALITY_FAST
	var view := MultiMeshInstance3D.new()
	view.name = Kind.keys()[kind].capitalize()
	view.multimesh = many
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.custom_aabb = AABB(Vector3(-80, -2, -40), Vector3(160, 30, 130))
	return view


## For the loading screen to draw: one of each.
func hidden_looks() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for kind: Kind in Kind.values():
		var view := _view(kind, 1)
		view.multimesh.visible_instance_count = 1
		view.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		view.multimesh.set_instance_custom_data(0, Color(0, 0, 0, 0))
		view.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 8.0)
		found.append(view)
	return found


func clear() -> void:
	all.clear()
	queue.clear()
	_bangs.clear()
	_remains.clear()


## How many there are still to scrap.
func left() -> int:
	return all.size() + queue.size()


func with_id(id: int) -> Attacker:
	for one in all:
		if one.id == id:
			return one
	return null


#region Host

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for bang: Array in _bangs.duplicate():
		bang[3] -= delta
		if bang[3] <= 0.0:
			_bangs.erase(bang)
			_items.explode(bang[0], bang[1] if is_instance_valid(bang[1]) else null, bang[2], Items.Event.KABOOM)
	_since_step += delta
	if _since_step < STEP - 0.001:
		return
	_since_step = 0.0
	if battle.game.is_on():
		_run_queue(STEP)
	for one: Attacker in all.duplicate():
		one.was = one.at
		one.was_yaw = one.yaw
		if one in all:
			_run(one, STEP)
	_keep_apart()
	_mind_karts()
	_until_news -= STEP
	if _until_news <= 0.0:
		_until_news = SECONDS_BETWEEN_NEWS
		_tell()


func _run_queue(delta: float) -> void:
	_until_next -= delta
	if queue.is_empty() or _until_next > 0.0 or all.size() >= MOST_ALIVE:
		return
	var kind: Kind = queue.pop_front()
	_until_next = randf_range(0.35, 1.1) * (2.2 if kind in BIG else 0.4 if kind == Kind.TINY else 1.0) / hurry
	var lane: int = lanes.pick_random()
	add(kind, battle.shell.door_of(lane, randf_range(-0.8, 0.8)), battle.shell.way_in(lane))


func add(kind: Kind, at: Vector3, way := Vector2(0, -1)) -> Attacker:
	_next_id = (_next_id + 1) % 256
	while with_id(_next_id):
		_next_id = (_next_id + 1) % 256
	var one := Attacker.new()
	one.id = _next_id
	one.kind = kind
	one.at = at
	one.was = at
	one.health = HEALTH[kind] * (strength if kind in BIG else toughness)
	one.yaw = atan2(-way.x, -way.y)
	one.was_yaw = one.yaw
	if kind == Kind.JET:
		one.mode = HordeLooks.Mode.FLY
	all.append(one)
	return one


func _run(one: Attacker, delta: float) -> void:
	one.stunned = maxf(one.stunned - delta, 0.0)
	one.spared = maxf(one.spared - delta, 0.0)
	match one.mode:
		HordeLooks.Mode.THROWN:
			_fall(one, delta)
			return
		HordeLooks.Mode.SWING:
			one.share += delta / SWING_SECONDS[one.kind]
			one.speed *= 0.8
			if one.share > 0.48 and not one.has_hit:
				one.has_hit = true
				_strike(one)
			if one.share >= 1.0 and one in all:
				_walk_on(one)
			return
		HordeLooks.Mode.AIM:
			_aim(one, delta)
			return
	one.until_look -= delta
	if one.until_look <= 0.0:
		one.until_look = randf_range(0.3, 0.5)
		_look(one)
	if one.kind == Kind.JET:
		_hover(one, delta)
		return
	if one.kind == Kind.MECH:
		one.until_shot -= delta
		if one.until_shot <= 0.0 and _start_aiming(one):
			return
	var way := _choose_way(one)
	if one.mode == HordeLooks.Mode.SWING:
		return
	one.speed = one.speed.lerp(way * SPEED[one.kind] * (0.0 if one.stunned > 0.0 else 1.0), minf(7.0 * delta, 1.0))
	_move(one, one.speed * delta)
	if one.speed.length() > 0.3:
		_turn(one, one.speed, delta)


func _walk_on(one: Attacker) -> void:
	one.mode = HordeLooks.Mode.SHIELD if one.kind == Kind.LID else HordeLooks.Mode.CARRY if one.kind == Kind.BOMBER else HordeLooks.Mode.WALK
	one.share = 0.0
	one.until_look = 0.0


func _turn(one: Attacker, way: Vector2, delta: float) -> void:
	one.yaw = rotate_toward(one.yaw, atan2(-way.x, -way.y), (3.0 if one.kind in BIG else 9.0) * delta)


func _can_go(one: Attacker, at: Vector3) -> bool:
	return map.is_free(at) and _gate_ahead(one.at, at, WIDE[one.kind]) < 0


func _move(one: Attacker, step: Vector2) -> void:
	var flat := Vector3(step.x, 0, step.y)
	if _can_go(one, one.at + flat) or not map.is_free(one.at):
		one.at += flat
	elif _can_go(one, one.at + Vector3(flat.x, 0, 0)):
		one.at.x += flat.x
	elif _can_go(one, one.at + Vector3(0, 0, flat.z)):
		one.at.z += flat.z


## The gate with boards on it between those two, or -1.
func _gate_ahead(from: Vector3, to: Vector3, room: float) -> int:
	for which in battle.shell.gates.size():
		if battle.fight.boards[which] <= 0.0:
			continue
		var gate: FortShell.Gate = battle.shell.gates[which]
		var a := gate.inside(from)
		var b := gate.inside(to)
		# How far outside or inside it, and no closer than they are wide.
		if absf(b.x) < gate.half + 0.5 and absf(b.y) < room + 0.2 and absf(b.y) < absf(a.y) or absf(b.x) < gate.half + 0.5 and a.y * b.y < 0.0:
			return which
	return -1


## Whoever is standing and close enough.
func _look(one: Attacker) -> void:
	one.foe = null
	var closest := SIGHT[one.kind]
	for there in battle.game.players:
		if there.back_in >= 0.0 or not is_instance_valid(there.dummy):
			continue
		var at := there.dummy.torso.global_position
		var gap := Vector2(at.x - one.at.x, at.z - one.at.z).length()
		if there.dummy.state == Dummy.State.LIMP:
			gap += 3.0
		if gap > closest or not _can_reach(one, at, gap):
			continue
		closest = gap
		one.foe = there.dummy


func _can_reach(one: Attacker, at: Vector3, gap: float) -> bool:
	if one.kind == Kind.JET:
		return true
	if at.y > TALL[one.kind] * 0.55 + 0.9:
		# Up on the wall. Only the big ones are big enough.
		return one.kind in BIG and at.y < TALL[one.kind] + 0.6 and gap < REACH[one.kind] + WIDE[one.kind]
	return map.is_clear(one.at, Vector3(at.x, 0, at.z)) and _gate_ahead(one.at, Vector3(at.x, 0, at.z), 0.0) < 0


## Which way to go now, or starts to swing at what is in front of it.
func _choose_way(one: Attacker) -> Vector2:
	var reach := REACH[one.kind] + WIDE[one.kind]
	if one.foe and is_instance_valid(one.foe):
		var to := one.foe.torso.global_position - one.at
		var gap := Vector2(to.x, to.z)
		if gap.length() < reach:
			_swing(one, At.PERSON, gap)
			return Vector2.ZERO
		if to.y < TALL[one.kind] * 0.55 + 0.9:
			return gap.normalized()
	var way := map.way_from(one.at)
	var oil := Vector2(FortShell.TANK.x - one.at.x, FortShell.TANK.z - one.at.z)
	if oil.length() < FortShell.TANK_RADIUS + reach:
		_swing(one, At.OIL, oil)
		return Vector2.ZERO
	var ahead := one.at + Vector3(way.x, 0, way.y) * (WIDE[one.kind] + 0.35)
	var gate := _gate_ahead(one.at, ahead, WIDE[one.kind])
	if gate >= 0:
		one.gate = gate
		_swing(one, At.GATE, -battle.shell.gates[gate].out * signf(battle.shell.gates[gate].inside(one.at).y))
		return Vector2.ZERO
	return way


func _swing(one: Attacker, what: At, way: Vector2) -> void:
	one.aims_at = what
	_turn(one, way, 0.12)
	if one.stunned > 0.0:
		return
	if absf(angle_difference(one.yaw, atan2(-way.x, -way.y))) > 0.9:
		# Has to turn around first.
		return
	one.mode = HordeLooks.Mode.SWING
	one.share = 0.0
	one.has_hit = false


func _strike(one: Attacker) -> void:
	if one.kind == Kind.BOMBER:
		if one.aims_at == At.GATE:
			battle.fight.hit_gate(one.gate, HITS_GATES[one.kind] * fury)
		elif one.aims_at == At.OIL:
			battle.fight.drain(DRINKS[one.kind] * fury)
		_scrap(one, null, Vector2.ZERO)
		return
	match one.aims_at:
		At.GATE:
			battle.fight.hit_gate(one.gate, HITS_GATES[one.kind] * fury)
		At.OIL:
			battle.fight.drain(DRINKS[one.kind] * fury)
		At.PERSON:
			if not is_instance_valid(one.foe):
				return
			var gap := one.foe.torso.global_position - one.at
			if Vector2(gap.x, gap.z).length() > (REACH[one.kind] + WIDE[one.kind]) * 1.35:
				return
			_hit_person(one.foe, HITS_PEOPLE[one.kind], gap.slide(Vector3.UP).normalized(), one.kind in BIG)


func _hit_person(who: Dummy, amount: float, way: Vector3, is_big: bool) -> void:
	if who.kart:
		_items.hurt_ride(who.kart, amount * 0.35, false, null)
		_items.happen(Items.Event.CLANG, who.torso.global_position)
		if is_big:
			who.knock_out(way * 8.0 + Vector3.UP * 7.0)
		else:
			battle.hurt(null, who, amount * 0.7)
		return
	_items.happen(Items.Event.HAYMAKER if is_big else Items.Event.JAB, who.torso.global_position + Vector3.UP * 0.6)
	if is_big:
		who.knock_out(way * 10.0 + Vector3.UP * 7.0)
	elif who.state == Dummy.State.ON_FOOT:
		who.reel(way, 0.2)
	battle.hurt(null, who, amount)


## On its way through the air, and then it gets up or falls to bits.
func _fall(one: Attacker, delta: float) -> void:
	one.launch.y -= FALL * delta
	var next := one.at + one.launch * delta
	if map.is_free(next) or one.kind == Kind.JET or next.y > 3.0:
		one.at = next
	else:
		one.launch.x *= -0.3
		one.launch.z *= -0.3
		one.at.y = next.y
	one.yaw += (9.0 if one.kind == Kind.JET else 3.0) * delta
	if one.at.y > 0.0:
		return
	one.at.y = 0.0
	if one.is_dying:
		_scrap(one, one.by, Vector2(one.launch.x, one.launch.z))
		return
	one.at = map.free_near(one.at)
	one.speed = Vector2.ZERO
	one.stunned = STUNNED
	_walk_on(one)


## Above whoever it is after, and drops something on them now and then.
func _hover(one: Attacker, delta: float) -> void:
	var goal := FortShell.TANK
	if one.foe and is_instance_valid(one.foe):
		goal = one.foe.torso.global_position
	var to := Vector2(goal.x - one.at.x, goal.z - one.at.z)
	var around := to.normalized().orthogonal() * one.side
	var way := around * 0.6
	if to.length() > JET_KEEPS + 1.0:
		way = to.normalized()
	elif to.length() < JET_KEEPS - 1.0:
		way = around - to.normalized() * 0.5
	one.speed = one.speed.lerp(way * SPEED[one.kind] * (0.3 if one.stunned > 0.0 else 1.0), minf(2.5 * delta, 1.0))
	one.at += Vector3(one.speed.x, 0, one.speed.y) * delta
	one.at.y = move_toward(one.at.y, FLIES_AT + 0.5 * sin(one.phase * 0.5), 4.0 * delta)
	_turn(one, to if to.length() > 0.5 else one.speed, delta)
	one.until_shot -= delta
	if one.until_shot > 0.0 or one.foe == null or to.length() > JET_KEEPS + 2.5 or one.at.y < FLIES_AT - 1.5:
		return
	one.until_shot = randf_range(DROPS_EVERY.x, DROPS_EVERY.y)
	var from := one.at + Vector3.UP * 0.4
	_items.fire_from(from, (goal + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)) - from).normalized(), Weapon.Shot.GRENADE)


## Picks someone it can see from up there.
func _start_aiming(one: Attacker) -> bool:
	one.until_shot = 0.6
	var eye := one.at + Vector3.UP * 3.3
	var best: Dummy = null
	var closest := ROCKET_SIGHT
	for there in battle.game.players:
		if there.back_in >= 0.0 or not is_instance_valid(there.dummy) or there.dummy.state == Dummy.State.LIMP:
			continue
		var at := there.dummy.torso.global_position + Vector3.UP * 0.4
		var gap := at.distance_to(eye)
		if gap < closest and gap > 4.0 and battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, Dummy.WORLD)).is_empty():
			closest = gap
			best = there.dummy
	if best == null:
		return false
	one.foe = best
	one.target = best.torso.global_position
	one.mode = HordeLooks.Mode.AIM
	one.share = 0.0
	one.rockets = ROCKETS
	return true


## Arm up, lights on, and only then the rockets. Whoever keeps moving is missed.
func _aim(one: Attacker, delta: float) -> void:
	one.speed = Vector2.ZERO
	if one.foe and is_instance_valid(one.foe):
		one.target = one.target.lerp(one.foe.torso.global_position, minf(2.2 * delta, 1.0))
	_turn(one, Vector2(one.target.x - one.at.x, one.target.z - one.at.z), delta * 1.3)
	if one.share < 1.0:
		one.share = minf(one.share + delta / AIM_SECONDS, 1.0)
		one.until_shot = 0.0
		return
	one.until_shot -= delta
	if one.until_shot > 0.0:
		return
	one.until_shot = ROCKETS_EVERY
	one.rockets -= 1
	var from := one.at + Basis(Vector3.UP, one.yaw) * HordeLooks.WRIST
	var way := (one.target + Vector3.UP * 0.1 - from).normalized()
	way = (way + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * ROCKET_SPREAD).normalized()
	_items.fire_from(from, way, Weapon.Shot.WRIST)
	if one.rockets <= 0:
		_walk_on(one)
		one.until_shot = randf_range(RESTS.x, RESTS.y)


## Nobody stands in anybody else, people included.
func _keep_apart() -> void:
	for i in all.size():
		var one := all[i]
		if one.mode == HordeLooks.Mode.THROWN:
			continue
		for k in range(i + 1, all.size()):
			var other := all[k]
			var x := other.at.x - one.at.x
			var room := WIDE[one.kind] + WIDE[other.kind]
			if x > room or x < -room:
				continue
			var z := other.at.z - one.at.z
			if z > room or z < -room or absf(other.at.y - one.at.y) > 2.0 or other.mode == HordeLooks.Mode.THROWN:
				continue
			var far := sqrt(x * x + z * z)
			if far >= room:
				continue
			var out := Vector2(x, z) / far if far > 0.01 else Vector2(1, 0)
			var share := 0.5 if (one.kind in BIG) == (other.kind in BIG) else 1.0 if other.kind in BIG else 0.0
			var gap := (room - far) * 0.6
			_move(one, -out * gap * share)
			_move(other, out * gap * (1.0 - share))
	for there in battle.game.players:
		if there.back_in >= 0.0 or not is_instance_valid(there.dummy) or there.dummy.kart:
			continue
		var at := there.dummy.torso.global_position if there.dummy.state == Dummy.State.LIMP else there.dummy.global_position
		for one in all:
			var gap := Vector2(one.at.x - at.x, one.at.z - at.z)
			var room := WIDE[one.kind] + 0.28
			if one.mode == HordeLooks.Mode.THROWN or gap.length() >= room or at.y > one.at.y + TALL[one.kind] or at.y + 1.6 < one.at.y:
				continue
			var out := gap.normalized() if gap.length() > 0.01 else Vector2(0, 1)
			if one.kind in BIG:
				if there.dummy.state == Dummy.State.ON_FOOT:
					there.dummy.shove(Vector3(-out.x, 0, -out.y) * 3.0)
			else:
				_move(one, out * (room - gap.length()))


## Around what is parked, and off the hood of what isn't.
func _mind_karts() -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.y < -5.0:
			continue
		var half := kart.half_size()
		var back := kart.global_transform.affine_inverse()
		var speed := kart.linear_velocity
		for one: Attacker in all.duplicate():
			if one.at.distance_squared_to(kart.global_position) > 30.0 or one.mode == HordeLooks.Mode.THROWN or one.at.y > 2.0:
				continue
			var inside := back * (one.at + Vector3.UP * 0.5)
			var room := half + Vector2.ONE * WIDE[one.kind]
			if absf(inside.x) > room.x or absf(inside.z) > room.y:
				continue
			if speed.length() > BOWLED_FROM and one.kind not in BIG:
				_items.happen(Items.Event.BOWLED, one.middle())
				hurt(one, speed.length() * 0.07, kart.driver, Vector2(speed.x, speed.z).normalized())
				if one in all:
					_throw(one, speed * 0.7 + Vector3.UP * 5.0)
				kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -speed * 0.06)
				continue
			if one.kind in BIG:
				if speed.length() > BOWLED_FROM:
					hurt(one, speed.length() * 0.06, kart.driver, Vector2.ZERO)
					kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -speed * 0.9)
				continue
			# Out by the side that is closest.
			var out := Vector3(signf(inside.x) * (room.x - absf(inside.x)), 0, 0) if room.x - absf(inside.x) < room.y - absf(inside.z) else Vector3(0, 0, signf(inside.z) * (room.y - absf(inside.z)))
			var push := kart.global_basis * out
			_move(one, Vector2(push.x, push.z))


func _throw(one: Attacker, launch: Vector3) -> void:
	one.mode = HordeLooks.Mode.THROWN
	one.launch = launch
	one.at.y = maxf(one.at.y, 0.01)
	one.share = 0.0

#endregion
#region Getting hurt

## Host only. Returns whether that was the end of it.
func hurt(one: Attacker, amount: float, by: Dummy, way: Vector2) -> bool:
	if one not in all or one.is_dying:
		return false
	one.health -= amount
	one.flash = 1.0
	if by:
		one.by = by
		_items.tell_hit(by)
	if one.health > 0.0:
		if one.kind not in BIG:
			one.speed += way * 2.2
			if one.mode == HordeLooks.Mode.WALK or one.mode == HordeLooks.Mode.SHIELD:
				one.stunned = maxf(one.stunned, 0.12)
		return false
	if one.kind == Kind.JET:
		# It takes a moment to come down.
		one.is_dying = true
		_throw(one, Vector3(way.x * 3.0 + randf_range(-3, 3), 5.0, way.y * 3.0 + randf_range(-3, 3)))
		return true
	_scrap(one, by, way)
	return true


func _scrap(one: Attacker, by: Dummy, way: Vector2) -> void:
	all.erase(one)
	var at := one.middle()
	battle.fight.credit(by, one.kind)
	match one.kind:
		Kind.BOMBER:
			_bangs.append([one.at + Vector3.UP * 1.9, by, 0.8, 0.0 if by == null else 0.1])
		Kind.JET:
			_bangs.append([at, by, 0.35, 0.0])
		Kind.MECH:
			_bangs.append([at, by, 0.5, 0.0])
			# Whoever was in there isn't done yet.
			var pilot := add(Kind.GRUNT, one.at + Vector3.UP * 2.4, -way)
			_throw(pilot, Vector3(randf_range(-2.5, 2.5), 9.0, randf_range(-2.5, 2.5)))
			pilot.yaw = one.yaw
			pilot.spared = 0.5
	_show_end(one.id, one.kind, one.at, one.yaw, atan2(way.x, way.y))
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_show_end.rpc_id(id, one.id, one.kind, one.at, one.yaw, atan2(way.x, way.y))


## The first one a shot meets on its way, and where, or INF. On the host it also
## hurts them.
func hit(from: Vector3, to: Vector3, shot: Items.Shot) -> Vector3:
	if shot.is_hostile or shot.kind == Weapon.Shot.WRIST:
		return Vector3.INF
	var best: Attacker = null
	var closest := 2.0
	var step := Vector2(to.x - from.x, to.z - from.z)
	var length := maxf(step.length_squared(), 0.0001)
	for one in all:
		var gap := Vector2(one.at.x - from.x, one.at.z - from.z)
		var share := clampf(gap.dot(step) / length, 0.0, 1.0)
		if share >= closest:
			continue
		var off := (gap - step * share).length_squared()
		var wide := WIDE[one.kind]
		if off > wide * wide:
			continue
		var y := lerpf(from.y, to.y, share) - one.at.y
		if y < 0.0 or y > TALL[one.kind]:
			continue
		closest = share
		best = one
	if best == null:
		return Vector3.INF
	var at := from.lerp(to, closest) - (to - from).normalized() * WIDE[best.kind] * 0.8
	if multiplayer.is_server():
		_take_shot(best, at, step.normalized(), shot)
	else:
		best.flash = 1.0
	return at


func _take_shot(one: Attacker, at: Vector3, way: Vector2, shot: Items.Shot) -> void:
	if shot.kind in [Weapon.Shot.ROCKET, Weapon.Shot.SHELL]:
		# The bang does the rest.
		return
	var by: Dummy = shot.by if is_instance_valid(shot.by) else null
	var is_head := (at.y - one.at.y) / TALL[one.kind] > HEAD_FROM[one.kind]
	var front := Vector2(-sin(one.yaw), -cos(one.yaw))
	var amount := _items._worth(shot, null)
	if one.kind == Kind.MECH:
		# In from the front, or it only hits the back of the seat.
		is_head = is_head and front.dot(way) < -0.3
		amount = amount * IN_COCKPIT / Weapon.HURTS[Weapon.Shot.BULLET] if is_head else amount * (MECH_ARMOR if shot.kind in Weapon.SMALL else 1.0)
		if not is_head and randf() < 0.12:
			_items.happen(Items.Event.CLANG, at)
	elif is_head:
		amount = maxf(amount * 2.2, Weapon.IN_THE_HEAD if shot.kind == Weapon.Shot.BULLET else 0.0)
	elif one.kind == Kind.LID and front.dot(way) < -0.35 and shot.kind != Weapon.Shot.SLUG:
		if randf() < 0.3:
			_items.happen(Items.Event.CLANG, at)
		one.speed += way * 0.8
		return
	if shot.kind == Weapon.Shot.FLAK:
		amount *= 1.5
	hurt(one, amount, by, way)


## Whether any of them stands on that spot.
func is_on(at: Vector3, reach: float) -> bool:
	for one in all:
		if absf(one.at.y - at.y) < 0.4 and Vector2(one.at.x - at.x, one.at.z - at.z).length() < reach + WIDE[one.kind] * 0.5:
			return true
	return false


## Everyone in front of the blunderbuss leaves.
func blast(by: Dummy, from: Vector3, way: Vector3) -> void:
	for one: Attacker in all.duplicate():
		var gap := one.middle() - from
		gap.y = clampf(0.0, one.at.y - from.y, one.at.y + TALL[one.kind] - from.y)
		var far := maxf(gap.length() - WIDE[one.kind], 0.0)
		if far > Items.BLAST_RANGE or far > 0.8 and gap.normalized().dot(way) < Items.BLAST_AIM:
			continue
		var near := 1.0 - far / Items.BLAST_RANGE
		var flat := Vector2(way.x, way.z).normalized()
		hurt(one, (0.3 + 0.95 * near) * Arsenal.power(by.item, by.kit) * (1.3 if one.kind in BIG else 1.0), by, flat * 2.0)
		if one in all and one.kind not in BIG and one.kind != Kind.JET:
			_throw(one, way * 10.0 * (0.5 + near) + Vector3.UP * 4.0)


## A fist, or whatever is in it.
func take_punch(by: Dummy, at: Vector3, room: float, way: Vector3, charge: float) -> bool:
	var best: Attacker = null
	var closest := INF
	for one in all:
		var gap := Vector2(one.at.x - at.x, one.at.z - at.z).length() - WIDE[one.kind]
		if gap < room + 0.12 and gap < closest and at.y > one.at.y - 0.3 and at.y < one.at.y + TALL[one.kind] + 0.2:
			closest = gap
			best = one
	if best == null:
		return false
	var flat := Vector2(way.x, way.z).normalized()
	_items.happen(Items.Event.HAYMAKER if charge >= Fists.KNOCKS_OUT_FROM else Items.Event.JAB, at + Vector3.UP * 0.4)
	get_tree().call_group("feats", "credit", by, "punches")
	hurt(best, 0.22 + 0.9 * charge, by, flat)
	if best in all and best.kind not in BIG and charge >= Fists.KNOCKS_OUT_FROM:
		_throw(best, way * (5.0 + 8.0 * charge) + Vector3.UP * 5.0)
	return true


## Something blew up. Their own are not as hard on them.
func feel_bang(at: Vector3, power: float, by: Dummy) -> void:
	if not multiplayer.is_server():
		return
	for one: Attacker in all.duplicate():
		var gap := one.middle() - at
		gap.y = signf(gap.y) * maxf(absf(gap.y) - TALL[one.kind] * 0.5, 0.0)
		var far := maxf(gap.length() - WIDE[one.kind], 0.0)
		if far > Items.BANG_RANGE or one.spared > 0.0:
			continue
		var amount := power * clampf(1.25 - 1.15 * far / Items.BANG_RANGE, 0.0, 1.0) * (OWN_BANGS if by == null else 1.0)
		var flat := Vector2(gap.x, gap.z).normalized()
		hurt(one, amount * (BANG_ON_BIG if one.kind in BIG else 1.0), by, flat * 2.0)
		if one in all and one.kind not in BIG and not one.is_dying and one.kind != Kind.JET:
			_throw(one, Vector3(flat.x, 0, flat.y) * 9.0 * power * (1.0 - far / Items.BANG_RANGE) + Vector3.UP * 5.5)


## One of theirs goes off: smaller than ours, so that there is a way out.
func bang(at: Vector3, kind: Weapon.Shot) -> void:
	var does := ROCKET_BANG if kind == Weapon.Shot.WRIST else GRENADE_BANG
	_items.happen(Items.Event.CRUMP, at)
	for there in battle.game.players:
		if there.back_in >= 0.0 or not is_instance_valid(there.dummy):
			continue
		var dummy := there.dummy
		var gap := dummy.torso.global_position - at
		var near := 1.0 - gap.length() / does.y
		if near <= 0.0:
			continue
		var way := gap.slide(Vector3.UP).normalized()
		if dummy.kart:
			_items.hurt_ride(dummy.kart, does.x * near * 0.5, true, null)
			battle.hurt(null, dummy, does.x * near * (1.0 - dummy.kart.stats.armor))
			continue
		if near > 0.55:
			dummy.knock_out(way * 6.0 + Vector3.UP * 5.0)
		elif dummy.state == Dummy.State.ON_FOOT:
			dummy.reel(way, 0.4)
		battle.hurt(null, dummy, does.x * minf(near * 1.4, 1.0))

#endregion
#region On every PC

func _process(delta: float) -> void:
	if not multiplayer.is_server():
		_follow(delta)
	var share := clampf(_since_step / STEP + delta * 30.0 * 0.5, 0.0, 1.0) if multiplayer.is_server() else 1.0
	var counts := PackedInt32Array()
	counts.resize(Kind.size())
	for one in all:
		one.flash = maxf(one.flash - delta * 7.0, 0.0)
		var place := one.was.lerp(one.at, share)
		var yaw := lerp_angle(one.was_yaw, one.yaw, share)
		var gone := one.speed.length()
		_step(one, gone, delta)
		var size := SIZES[one.kind]
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
		if one.mode == HordeLooks.Mode.THROWN:
			# Head over heels, around the middle.
			var spin := Basis(Vector3(cos(one.seed * TAU), 0, sin(one.seed * TAU)), one.phase * 0.9)
			var middle := Vector3.UP * TALL[one.kind] * 0.5
			basis = spin * basis
			place += middle - spin * middle
		var many := _views[one.kind].multimesh
		many.set_instance_transform(counts[one.kind], Transform3D(basis, place))
		many.set_instance_custom_data(counts[one.kind], Color(one.phase, one.mode + one.seed * 0.8, _shown_share(one, gone), one.flash))
		counts[one.kind] += 1
	for rest: Remains in _remains.duplicate():
		rest.since += delta
		if rest.since > BURST_SECONDS:
			_remains.erase(rest)
			continue
		var many := _views[rest.kind].multimesh
		many.set_instance_transform(counts[rest.kind], rest.place)
		many.set_instance_custom_data(counts[rest.kind], Color(rest.luck, HordeLooks.Mode.BURST + rest.seed * 0.8, rest.since, rest.turn / TAU))
		counts[rest.kind] += 1
	for kind in _views.size():
		_views[kind].multimesh.visible_instance_count = counts[kind]


func _shown_share(one: Attacker, gone: float) -> float:
	match one.mode:
		HordeLooks.Mode.SWING, HordeLooks.Mode.AIM:
			return one.share
	return clampf(gone / (SPEED[one.kind] * 0.8), 0.0, 1.0)


## Moves its legs on, with a thud for the heavy ones.
func _step(one: Attacker, gone: float, delta: float) -> void:
	var before := one.phase
	match one.mode:
		HordeLooks.Mode.FLY, HordeLooks.Mode.THROWN:
			one.phase += delta * (4.0 if one.mode == HordeLooks.Mode.FLY else 8.0)
		HordeLooks.Mode.SWING, HordeLooks.Mode.AIM:
			pass
		_:
			one.phase += (gone / (STRIDE * (1.6 if one.kind == Kind.MECH else SIZES[one.kind])) * TAU + 0.6) * delta
			if one.kind in BIG and floorf(before / PI) != floorf(one.phase / PI):
				_play(one.at, preload("res://sounds/thud.wav"), -7.0, 0.55 if one.kind == Kind.GIANT else 0.75)
	# A whole number of rounds for everything the shader makes of it.
	if one.phase > 20.0 * PI:
		one.phase -= 20.0 * PI


func _play(at: Vector3, what: AudioStream, loud := 0.0, pitch := 1.0) -> void:
	_next_sound = (_next_sound + 1) % _sounds.size()
	var sound := _sounds[_next_sound]
	sound.global_position = at
	sound.stream = what
	sound.volume_db = loud
	sound.pitch_scale = pitch * randf_range(0.92, 1.08)
	sound.play()


@rpc("authority", "reliable")
func _show_end(id: int, kind: Kind, at: Vector3, yaw: float, turn: float) -> void:
	if not multiplayer.is_server():
		var one := with_id(id)
		if one:
			at = one.at
			yaw = one.yaw
			all.erase(one)
	var rest := Remains.new()
	rest.kind = kind
	rest.place = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * SIZES[kind]), at)
	rest.turn = fposmod(turn, TAU)
	_remains.append(rest)
	if _remains.size() > MOST_REMAINS:
		_remains.pop_front()
	_play(at + Vector3.UP, preload("res://sounds/burst.wav"), -3.0, 0.6 if kind in BIG else 1.5 if kind == Kind.TINY else 1.0)


## Out there they only go where they are said to be.
func _follow(delta: float) -> void:
	for one: Attacker in all.duplicate():
		one.unheard += delta
		if one.unheard > GONE_AFTER:
			all.erase(one)
			continue
		var before := one.at
		var guess := one.said + Vector3(one.speed.x, 0, one.speed.y) * minf(one.unheard, SECONDS_BETWEEN_NEWS * 1.5)
		one.at = one.at.lerp(guess, 1.0 - exp(-14.0 * delta)) if one.at.distance_to(guess) < 4.0 else guess
		one.yaw = lerp_angle(one.yaw, one.said_yaw, 1.0 - exp(-14.0 * delta))
		one.was = one.at
		one.was_yaw = one.yaw
		if one.mode == HordeLooks.Mode.SWING:
			one.share = minf(one.share + delta / SWING_SECONDS[one.kind], 1.0)


func _tell() -> void:
	if battle.sync == null:
		return
	var news := StreamPeerBuffer.new()
	for one in all:
		news.put_u8(one.id)
		news.put_u8(one.kind | one.mode << 3)
		news.put_16(roundi(clampf(one.at.x, -160.0, 160.0) * 200.0))
		news.put_16(roundi(clampf(one.at.z, -160.0, 160.0) * 200.0))
		news.put_u8(roundi(clampf(one.at.y, 0.0, 15.0) * 17.0))
		news.put_u8(roundi(fposmod(one.yaw, TAU) / TAU * 255.0))
		news.put_u8(roundi(clampf(one.share, 0.0, 1.0) * 255.0))
	for id: int in battle.sync.people():
		if id != 1:
			_take.rpc_id(id, all.size(), news.data_array)


@rpc("authority", "unreliable_ordered")
func _take(count: int, news: PackedByteArray) -> void:
	var from := StreamPeerBuffer.new()
	from.data_array = news
	@warning_ignore("integer_division")
	for i in mini(count, news.size() / BYTES_EACH):
		var id := from.get_u8()
		var what := from.get_u8()
		var at := Vector3(from.get_16() / 200.0, 0, from.get_16() / 200.0)
		at.y = from.get_u8() / 17.0
		var yaw := from.get_u8() / 255.0 * TAU
		var share := from.get_u8() / 255.0
		var kind := what & 7
		if kind >= Kind.size():
			continue
		var one := with_id(id)
		if one and one.kind != kind:
			all.erase(one)
			one = null
		if one == null:
			one = Attacker.new()
			one.id = id
			one.kind = kind as Kind
			one.at = at
			one.said = at
			one.yaw = yaw
			all.append(one)
		var gone := (at - one.said) / maxf(one.unheard, 0.03)
		one.speed = one.speed.lerp(Vector2(gone.x, gone.z), 0.6).limit_length(SPEED[kind] * 1.5)
		one.said = at
		one.said_yaw = yaw
		one.unheard = 0.0
		var mode := (what >> 3) as HordeLooks.Mode
		if mode != one.mode or mode == HordeLooks.Mode.AIM:
			one.share = share
		one.mode = mode

#endregion
