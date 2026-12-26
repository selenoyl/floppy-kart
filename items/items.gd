class_name Items
extends Node3D
## Runs every item in the level. The host decides what they do; other PCs only
## show what the host says.

enum Event { BANG, BOOST, PECK, PLUNK, POP, BONK, UNMOVED, JAB, HAYMAKER, BURST, SHOUT }

const CRATE_REACH := 1.7
const DROP_REACH := 1.5
const DROPPED_SECONDS := 15.0
const SECONDS_BEFORE_DROP_IS_FREE := 1.0

const ROPE_RANGE := 40.0
const ROPE_SECONDS := 2.6
const ROPE_WALL_SECONDS := 1.0
## Sideways aim is forgiving: about 25 degrees.
const ROPE_AIM := 0.9
const ROPE_PULL := 30.0
const ROPE_DRAG := 10.0
const ROPE_ENDS_AT := 4.0
const SLINGSHOT_SECONDS := 0.5

const BLOW_SECONDS := 3.0
const BLOW_RANGE := 12.0
const BLOW_AIM := 0.7
const BLOW_PUSH := 28.0
const BLOW_RECOIL := 7.0

const FIZZ_SECONDS := 2.2
const BANG_RANGE := 7.5
const BANG_THROWS_OUT := 5.0
const BANG_SPEED := 15.0
const SODA_FALL := 18.0
const MINE_SECONDS := 14.0
const MINE_REACH := 2.4
const SECONDS_BEFORE_ARMED := 0.5

const GOOSE_SPEED := 35.0
const GOOSE_SECONDS := 14.0
const GOOSE_REACH := 2.2
const GOOSE_RANGE := 160.0
const PECKS := 4
const SECONDS_BETWEEN_PECKS := 0.55

const WRAP_SECONDS := 10.0

## Something loose in the world: a dropped item, a flying soda crate or a goose.
class Thing:
	var id: int
	var kind: Item.Kind
	## Waiting to be picked up, rather than doing its job.
	var is_dropped := false
	var node: Node3D
	var speed := Vector3.ZERO
	var age := 0.0
	var owner: Dummy
	var target: Dummy
	var is_mine := false
	var pecks := 0
	var until_peck := 0.0
	## Other PCs only: where the host has it.
	var place := Vector3.ZERO
	var yaw := 0.0

## A plunger stuck to a kart, or to a point if there is no kart.
class Rope:
	var from: Dummy
	var to: Kart
	var point: Vector3
	var left: float
	var node: Node3D

var road: TrackRoad
var is_host := true

var _crates: Array[ItemCrate] = []
var _things: Array[Thing] = []
var _ropes: Array[Rope] = []
var _next_id := 0
var _was_limp := {}

@onready var _level: Level = get_parent()


func _ready() -> void:
	is_host = multiplayer.is_server()
	add_to_group("items")
	_crates.assign(get_tree().get_nodes_in_group("item_crates"))
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		kart.crashed.connect(_on_kart_crashed.bind(kart))


## Back to how everything was before anyone picked anything up.
func clear() -> void:
	for thing in _things:
		thing.node.queue_free()
	_things.clear()
	for rope in _ropes:
		rope.node.queue_free()
	_ropes.clear()
	for crate in _crates:
		crate.is_here = true
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		dummy.empty_pockets()


func _physics_process(delta: float) -> void:
	if not is_host:
		for thing in _things:
			_glide(thing)
		_push_own_kart()
		_show_ropes()
		return
	_run_crates(delta)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		_run_dummy(dummy, delta)
	for thing: Thing in _things.duplicate():
		_run_thing(thing, delta)
	for rope: Rope in _ropes.duplicate():
		_run_rope(rope, delta)
	_show_ropes()


#region Picking up and dropping

func _run_crates(delta: float) -> void:
	for crate in _crates:
		if crate.is_here:
			var taker := _who_touches(crate.global_position, CRATE_REACH)
			if taker:
				taker.item = Item.draw(_level.place_share(taker))
				crate.is_here = false
				crate.away_left = ItemCrate.SECONDS_AWAY
		else:
			crate.away_left -= delta
			if crate.away_left <= 0.0:
				crate.is_here = true


func _who_touches(point: Vector3, reach: float) -> Dummy:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var can_take := dummy.state in [Dummy.State.DRIVING, Dummy.State.ON_FOOT] and dummy.takes_items
		if can_take and dummy.item == Item.Kind.NONE and not dummy.is_blowing:
			var at := dummy.kart.global_position if dummy.kart else dummy.global_position
			if (at - point).slide(Vector3.UP).length() < reach and absf(at.y - point.y) < 2.0:
				return dummy
	return null


func _run_dummy(dummy: Dummy, delta: float) -> void:
	var is_limp := dummy.state == Dummy.State.LIMP
	if is_limp and not _was_limp.get(dummy, false):
		if dummy.item != Item.Kind.NONE:
			_drop(dummy)
		dummy.is_blowing = false
		dummy.is_wrapped = false
		dummy.is_fizzing = false
	_was_limp[dummy] = is_limp
	if dummy.is_wrapped or dummy.is_blowing or dummy.is_fizzing:
		dummy.item_left -= delta
		if dummy.is_blowing:
			_blow(dummy, delta)
		if dummy.item_left <= 0.0 or dummy.is_fizzing and dummy.kart == null:
			dummy.is_blowing = false
			dummy.is_wrapped = false
			dummy.is_fizzing = false


func _drop(dummy: Dummy) -> void:
	var thing := _add_thing(dummy.item, dummy.torso.global_position)
	thing.is_dropped = true
	thing.speed = dummy.torso.linear_velocity * 0.3 + Vector3.UP * 4.0
	dummy.item = Item.Kind.NONE


## Throws away what a dummy has, far enough that it doesn't pick it up again.
func drop(dummy: Dummy) -> void:
	if dummy.item == Item.Kind.NONE or dummy.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]:
		return
	_drop(dummy)
	var thing: Thing = _things.back()
	if dummy.kart:
		# Over the back.
		thing.speed = dummy.kart.linear_velocity * 0.3 + dummy.kart.global_basis.z * 6.0 + Vector3.UP * 5.0
	else:
		thing.speed = dummy.velocity + way_of(dummy) * 6.0 + Vector3.UP * 4.0


func _add_thing(kind: Item.Kind, at: Vector3) -> Thing:
	var thing := Thing.new()
	_next_id = (_next_id + 1) % 256
	thing.id = _next_id
	thing.kind = kind
	_place_thing(thing, at)
	_things.append(thing)
	return thing


func _place_thing(thing: Thing, at: Vector3) -> void:
	thing.node = Item.MODELS[thing.kind].instantiate()
	thing.place = at
	add_child(thing.node)
	thing.node.global_position = at


func _remove_thing(thing: Thing) -> void:
	thing.node.queue_free()
	_things.erase(thing)

#endregion
#region Using

## Uses what a dummy has, ahead of it or behind it.
func use(dummy: Dummy, backwards := false) -> void:
	if dummy.item == Item.Kind.NONE or dummy.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]:
		return
	var kind := dummy.item
	if kind == Item.Kind.WRAP and dummy.kart == null:
		return
	if dummy.is_wrapped or dummy.is_blowing or dummy.is_fizzing:
		return
	dummy.item = Item.Kind.NONE
	dummy.aims_back = backwards
	match kind:
		Item.Kind.PLUNGER:
			_fire_plunger(dummy)
		Item.Kind.BLOWER:
			dummy.is_blowing = true
			dummy.item_left = BLOW_SECONDS
		Item.Kind.SODA:
			if dummy.kart and not backwards:
				dummy.is_fizzing = true
				dummy.item_left = FIZZ_SECONDS
				_boost(dummy.kart, FIZZ_SECONDS)
			else:
				_throw_soda(dummy, backwards)
		Item.Kind.GOOSE:
			var goose := _add_thing(kind, _start_of(dummy) + way_of(dummy) * 1.8)
			goose.owner = dummy
		Item.Kind.WRAP:
			dummy.is_wrapped = true
			dummy.item_left = WRAP_SECONDS


## The kart a dummy would hit by firing now, if any.
func kart_in_sight(dummy: Dummy, reach := ROPE_RANGE, aim := ROPE_AIM) -> Kart:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	var best: Kart = null
	var best_distance := reach
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - from
		if kart != dummy.kart and gap.length() < best_distance and gap.normalized().dot(way) > aim:
			best = kart
			best_distance = gap.length()
	return best


func _start_of(dummy: Dummy) -> Vector3:
	return dummy.kart.global_position + Vector3.UP * 0.5 if dummy.kart else dummy.torso.global_position


## Where a dummy's items go: the way the kart points, or the way the dummy is
## facing on foot.
static func way_of(dummy: Dummy) -> Vector3:
	if dummy.kart == null:
		# Where they look, even if the body hasn't quite turned that way.
		return (-dummy.global_basis.z).rotated(Vector3.UP, dummy.look_wanted.y)
	return dummy.kart.global_basis.z if dummy.aims_back else -dummy.kart.global_basis.z


func _fire_plunger(dummy: Dummy) -> void:
	var rope := Rope.new()
	rope.from = dummy
	rope.to = kart_in_sight(dummy)
	rope.left = ROPE_SECONDS
	if rope.to == null:
		var from := _start_of(dummy)
		var ray := PhysicsRayQueryParameters3D.create(from, from + way_of(dummy) * ROPE_RANGE, Dummy.WORLD)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		rope.point = hit.position if hit else ray.to
		rope.left = ROPE_WALL_SECONDS if hit else 0.25
	_ropes.append(rope)
	happen(Event.PLUNK, rope.to.global_position if rope.to else rope.point)


func _run_rope(rope: Rope, delta: float) -> void:
	rope.left -= delta
	var is_gone := not is_instance_valid(rope.from) or rope.from.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]
	if is_gone or rope.left <= 0.0:
		_cut(rope)
		return
	var end := rope.to.global_position if rope.to else rope.point
	var gap := end - _start_of(rope.from)
	if gap.length() < ROPE_ENDS_AT:
		if rope.from.kart and rope.to:
			_boost(rope.from.kart, SLINGSHOT_SECONDS)
		_cut(rope)
		return
	_pull_rope(rope)


func _pull_rope(rope: Rope) -> void:
	var end := rope.to.global_position if rope.to else rope.point
	var pull := (end - _start_of(rope.from)).normalized()
	_push_kart(rope.from.kart, pull * ROPE_PULL)
	_push_kart(rope.to, -pull * (ROPE_DRAG if rope.from.kart else ROPE_PULL))


## Karts copied from the host already move the way it says.
func _push_kart(kart: Kart, push: Vector3) -> void:
	if kart and not kart.is_puppet:
		kart.apply_central_force(push * kart.mass)


## Other PCs only: what items do to the kart driven here, without waiting to be
## told by the host.
func _push_own_kart() -> void:
	for rope in _ropes:
		if is_instance_valid(rope.from):
			_pull_rope(rope)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.is_blowing:
			_blow_karts(dummy)


func _cut(rope: Rope) -> void:
	if rope.node:
		rope.node.queue_free()
	_ropes.erase(rope)


func _show_ropes() -> void:
	for rope in _ropes:
		if not is_instance_valid(rope.from):
			continue
		if rope.node == null:
			rope.node = preload("res://items/rope.tscn").instantiate()
			add_child(rope.node)
		var from := rope.from.torso.global_position
		var to := rope.to.global_position + Vector3.UP * 0.4 if rope.to else rope.point
		if from.distance_to(to) < 0.1:
			continue
		var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
		rope.node.global_transform = Transform3D(Basis.looking_at(to - from, up), from)
		rope.node.get_node("Line").scale.z = from.distance_to(to)
		rope.node.get_node("End").position.z = -from.distance_to(to)


func _blow(dummy: Dummy, delta: float) -> void:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	_blow_karts(dummy)
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		var push := _blow_strength(from, way, other.torso.global_position)
		if other != dummy and other.kart == null and push > 0.25:
			if other.state == Dummy.State.LIMP:
				other.torso.linear_velocity += way * push * 40.0 * delta
			else:
				other.knock_out(way * 9.0 + Vector3.UP * 4.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _blow_strength(from, way, prop.global_position)
		if push > 0.0:
			prop.sleeping = false
			prop.linear_velocity += (way + Vector3.UP * 0.4) * push * 50.0 * delta


func _blow_karts(dummy: Dummy) -> void:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	_push_kart(dummy.kart, -way * BLOW_RECOIL)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart != dummy.kart:
			_push_kart(kart, way * _blow_strength(from, way, kart.global_position) * BLOW_PUSH)


func _blow_strength(from: Vector3, way: Vector3, at: Vector3) -> float:
	var gap := at - from
	if gap.length() > BLOW_RANGE or gap.normalized().dot(way) < BLOW_AIM:
		return 0.0
	return 1.0 - 0.6 * gap.length() / BLOW_RANGE


func _boost(kart: Kart, seconds: float) -> void:
	kart.boost(Kart.Boost.ITEM, seconds)
	if _level.sync:
		happen(Event.BOOST, Vector3(seconds, 0, 0), get_tree().get_nodes_in_group("karts").find(kart))

#endregion
#region Soda, geese and things on the ground

func _throw_soda(dummy: Dummy, backwards: bool) -> void:
	var way := way_of(dummy)
	var soda := _add_thing(Item.Kind.SODA, _start_of(dummy) + way * 1.6 + Vector3.UP * 0.4)
	soda.owner = dummy
	soda.is_mine = backwards
	var speed := dummy.kart.linear_velocity if dummy.kart else dummy.velocity
	soda.speed = speed * (0.4 if backwards else 1.0) + way * (6.0 if backwards else 17.0) + Vector3.UP * 5.0


func _run_thing(thing: Thing, delta: float) -> void:
	thing.age += delta
	if thing.is_dropped:
		_fall(thing, delta)
		if thing.age > SECONDS_BEFORE_DROP_IS_FREE:
			var taker := _who_touches(thing.node.global_position, DROP_REACH)
			if taker:
				taker.item = thing.kind
			if taker or thing.age > DROPPED_SECONDS:
				_remove_thing(thing)
	elif thing.kind == Item.Kind.SODA:
		_run_soda(thing, delta)
	else:
		_run_goose(thing, delta)


## Moves a thing through the air. Returns what it hit, if anything.
func _fall(thing: Thing, delta: float, mask := Dummy.WORLD) -> Dictionary:
	thing.speed.y -= SODA_FALL * delta
	var from := thing.node.global_position
	var to := from + thing.speed * delta
	var ray := PhysicsRayQueryParameters3D.create(from, to + thing.speed.normalized() * 0.3, mask)
	if is_instance_valid(thing.owner) and thing.age < SECONDS_BEFORE_ARMED:
		ray.exclude = [thing.owner.get_rid()] + ([thing.owner.kart.get_rid()] if thing.owner.kart else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		to = hit.position + hit.normal * 0.3
		if hit.normal.y > 0.6:
			thing.speed = Vector3.ZERO
		else:
			thing.speed = thing.speed.bounce(hit.normal) * 0.4
	thing.node.global_position = to
	thing.node.rotate_y(delta * 2.0)
	return hit


func _run_soda(soda: Thing, delta: float) -> void:
	var mask := Dummy.WORLD if soda.is_mine else Dummy.WORLD | Dummy.KARTS | Dummy.PEOPLE | Dummy.PARTS
	var hit := _fall(soda, delta, mask)
	var at := soda.node.global_position
	var is_set_off := soda.age > MINE_SECONDS or at.y < -8.0
	if not soda.is_mine:
		is_set_off = is_set_off or not hit.is_empty()
	elif soda.age > SECONDS_BEFORE_ARMED:
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			is_set_off = is_set_off or kart.global_position.distance_to(at) < MINE_REACH
	if is_set_off:
		_remove_thing(soda)
		explode(at)


## Throws karts and people away from a point.
func explode(at: Vector3) -> void:
	happen(Event.BANG, at)
	var drivers := []
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var push := _bang_push(at, kart.global_position)
		if push != Vector3.ZERO:
			if kart.driver and kart.global_position.distance_to(at) < BANG_THROWS_OUT:
				drivers.append(kart.driver)
				kart.driver.knock_out(kart.linear_velocity * 0.6 + push + Vector3.UP * 4.0)
			kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var push := _bang_push(at, dummy.torso.global_position)
		if dummy.kart == null and dummy not in drivers and push != Vector3.ZERO:
			dummy.knock_out(push + Vector3.UP * 3.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _bang_push(at, prop.global_position)
		if push != Vector3.ZERO:
			prop.sleeping = false
			prop.linear_velocity += push * 1.3


func _bang_push(at: Vector3, where: Vector3) -> Vector3:
	var gap := where - at
	if gap.length() > BANG_RANGE:
		return Vector3.ZERO
	# Even a bang on the roof sends things up and away, never into the ground.
	gap.y = maxf(gap.y, 0.0)
	return (gap.normalized() + Vector3.UP * 0.55).normalized() * BANG_SPEED * (1.0 - 0.6 * gap.length() / BANG_RANGE)


func _on_kart_crashed(kart: Kart) -> void:
	if is_host and kart.driver and kart.driver.is_fizzing:
		kart.driver.is_fizzing = false
		kart.stop_boosting()
		explode.call_deferred(kart.global_position)


## Runs after the nearest driver, along the road if they are far away, then
## hops on and pecks.
func _run_goose(goose: Thing, delta: float) -> void:
	var is_chasing := is_instance_valid(goose.target) and goose.target.kart != null
	if not is_chasing:
		goose.pecks = 0
		goose.target = _nearest_driver(goose)
	if goose.age > GOOSE_SECONDS or goose.pecks >= PECKS:
		_remove_thing(goose)
		return
	if goose.target == null:
		return
	var kart := goose.target.kart
	var at := goose.node.global_position
	var gap := kart.global_position - at
	if goose.pecks > 0 or gap.length() < GOOSE_REACH:
		goose.node.global_position = kart.to_global(Vector3(0, 1.0, 0.85))
		goose.node.global_rotation.y = kart.global_rotation.y
		goose.until_peck -= delta
		if goose.until_peck <= 0.0:
			goose.until_peck = SECONDS_BETWEEN_PECKS
			goose.pecks += 1
			_peck(kart)
		return
	var goal := kart.global_position
	var up := road.place_on(road.distance_along(at)).basis.y if road else Vector3.UP
	if road and gap.length() > 14.0:
		var mine := road.distance_along(at)
		var ahead := fposmod(road.distance_along(goal) - mine + road.length / 2.0, road.length) - road.length / 2.0
		goal = road.place_on(mine + clampf(ahead, -10.0, 10.0)).origin
	var step := (goal - at).slide(up).limit_length(GOOSE_SPEED * delta)
	var next := at + step
	var ray := PhysicsRayQueryParameters3D.create(next + up * 2.0, next - up * 6.0, Dummy.WORLD)
	var ground := get_world_3d().direct_space_state.intersect_ray(ray)
	if ground:
		next += up * (ground.position - next).dot(up) * 0.35
	goose.node.global_position = next
	if step.length() > 0.01:
		goose.node.global_rotation.y = atan2(-step.x, -step.z)


## The nearest driver. Whoever let it go is only safe at first, or if there is
## someone else around.
func _nearest_driver(goose: Thing) -> Dummy:
	var best: Dummy = null
	var best_distance := GOOSE_RANGE
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null:
			continue
		var distance := dummy.kart.global_position.distance_to(goose.node.global_position)
		if dummy == goose.owner:
			if goose.age < 1.5:
				continue
			distance += 40.0
		if distance < best_distance:
			best = dummy
			best_distance = distance
	return best


func _peck(kart: Kart) -> void:
	happen(Event.PECK, kart.global_position, get_tree().get_nodes_in_group("karts").find(kart))


func _feel_peck(kart: Kart, where: Vector3) -> void:
	if kart.is_puppet or kart.driver and kart.driver.is_wrapped:
		return
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, kart.linear_velocity * -0.28)
	# Either way, but the same way on every PC.
	kart.angular_velocity += kart.up * (5.0 if int(absf(where.x) * 10.0) % 2 else -5.0)

#endregion
#region Shown to everyone

## Something everyone should see and hear. Host only.
func happen(what: Event, where: Vector3, which := -1) -> void:
	_show_event(what, where, which)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_show_event.rpc_id(id, what, where, which)


@rpc("authority", "reliable")
func _show_event(what: Event, where: Vector3, which: int) -> void:
	if what == Event.BOOST:
		# Other PCs run their own kart, so they need telling.
		var boosted: Kart = get_tree().get_nodes_in_group("karts")[which]
		if not is_host and not boosted.is_puppet:
			boosted.boost(Kart.Boost.ITEM, where.x)
		return
	if what == Event.PECK:
		_feel_peck(get_tree().get_nodes_in_group("karts")[which], where)
	elif what == Event.BANG and not is_host:
		for near: Kart in get_tree().get_nodes_in_group("karts"):
			if not near.is_puppet:
				near.shift(Vector3.ZERO, Quaternion.IDENTITY, _bang_push(where, near.global_position))
	elif what == Event.JAB and not is_host:
		@warning_ignore("integer_division")
		_show_reeling(where, deg_to_rad(which % 1000), (which / 1000) / 10.0)
	var effect: Node3D = preload("res://items/effect.tscn").instantiate()
	add_child(effect)
	effect.global_position = where
	effect.show_event(what)


## Online: the host only says where a punch landed, which way it went and how
## hard it was.
func _show_reeling(where: Vector3, turn: float, charge: float) -> void:
	var victim: Dummy = null
	var closest := 1.5
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := dummy.torso.global_position.distance_to(where + Vector3.DOWN * 0.7)
		if gap < closest and dummy.state == Dummy.State.ON_FOOT:
			closest = gap
			victim = dummy
	if victim:
		victim.reel(Vector3(sin(turn), 0, cos(turn)), charge)


## Online: writes everything about items into an update.
func pack(out: StreamPeerBuffer, id_of: Callable) -> void:
	var here := 0
	for i in _crates.size():
		here |= int(_crates[i].is_here) << i
	out.put_u64(here)
	out.put_u8(_things.size())
	for thing in _things:
		out.put_u8(thing.id)
		out.put_u8(thing.kind | int(thing.is_dropped) << 4)
		for axis in 3:
			out.put_float(thing.node.global_position[axis])
		out.put_half(thing.node.global_rotation.y)
	out.put_u8(_ropes.size())
	var karts := get_tree().get_nodes_in_group("karts")
	for rope in _ropes:
		out.put_32(id_of.call(rope.from))
		out.put_u8(karts.find(rope.to) if rope.to else 255)
		for axis in 3:
			out.put_float(rope.point[axis])


## Online: reads what pack wrote and shows it.
func unpack(from: StreamPeerBuffer, dummy_of: Callable) -> void:
	var here := from.get_u64()
	for i in _crates.size():
		var is_here := bool(here >> i & 1)
		if _crates[i].is_here != is_here:
			_crates[i].is_here = is_here
	var seen := []
	for i in from.get_u8():
		var id := from.get_u8()
		var kind := from.get_u8()
		var place := Vector3(from.get_float(), from.get_float(), from.get_float())
		var yaw := from.get_half()
		seen.append(id)
		var known := _things.filter(func(thing: Thing) -> bool: return thing.id == id and thing.kind == kind & 15)
		var thing: Thing = known[0] if known else Thing.new()
		if known.is_empty():
			thing.id = id
			thing.kind = kind & 15 as Item.Kind
			_place_thing(thing, place)
			_things.append(thing)
		thing.is_dropped = kind & 16
		thing.place = place
		thing.yaw = yaw
	for thing: Thing in _things.duplicate():
		if thing.id not in seen:
			_remove_thing(thing)
	var ropes: Array[Rope] = []
	var karts := get_tree().get_nodes_in_group("karts")
	for i in from.get_u8():
		var rope := Rope.new()
		rope.from = dummy_of.call(from.get_32())
		var kart := from.get_u8()
		rope.to = karts[kart] if kart < karts.size() else null
		rope.point = Vector3(from.get_float(), from.get_float(), from.get_float())
		if i < _ropes.size():
			rope.node = _ropes[i].node
			_ropes[i].node = null
		if rope.from:
			ropes.append(rope)
	for rope in _ropes:
		if rope.node:
			rope.node.queue_free()
	_ropes = ropes


func _glide(thing: Thing) -> void:
	var is_far := thing.node.global_position.distance_to(thing.place) > 6.0
	thing.node.global_position = thing.place if is_far else thing.node.global_position.lerp(thing.place, 0.35)
	thing.node.global_rotation.y = lerp_angle(thing.node.global_rotation.y, thing.yaw, 0.35)

#endregion
