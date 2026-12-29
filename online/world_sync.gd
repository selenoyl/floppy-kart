class_name WorldSync
extends Node
## Keeps everyone's dummies, karts and loose things matching during an online game.
##
## The host runs everything for real. Other PCs send the host their buttons, and
## the host sends back where everything is. Your own dummy and the kart you drive
## also run on your PC so that they respond at once, then get nudged to where the
## host had them. Everything else is shown a moment late, which hides uneven
## connections.

signal players_changed
## The host will not have us. Says why.
signal refused(reason: String)

## Raise this whenever a change stops old and new versions playing together.
const VERSION := 48
## Of a meter, for places.
const NEAR_STEPS := 75.0
## Anything longer gets cut in two on the way, and arrives late.
const MOST_BYTES := 1380
const BYTES_PER_KART := 31
const MOVING_SPEED := 0.3
## Keeps an update small enough to travel in one piece.
const MOST_PEOPLE_SENT := 22
const STEPS_BETWEEN_UPDATES := 2
## Each message repeats the last few steps in case one gets lost.
const STEPS_PER_MESSAGE := 5
const MOST_WAITING_STEPS := 8
const SHOW_LATE_BY := 6.0
## When updates stop coming, karts roll on at the last known speed this long.
const MOST_STEPS_TO_GUESS := 12.0
const HISTORY_STEPS := 180
## Further off than this, jump there instead of sliding.
const JUMP_DISTANCE := 3.0
## Karts are fast, so one that got hit can be this far out before it jumps.
const KART_JUMP_DISTANCE := 8.0
const CORRECTION_PER_STEP := 0.12
## Height and tilt while on wheels. The springs settle those by themselves, and
## correcting them late makes the kart bounce forever.
const SPRING_CORRECTION_PER_STEP := 0.02
## Loose things sent in one update, to keep messages small.
const PROPS_PER_UPDATE := 16
## Updates in which my dummy stands in a boat only here, or only on the host's PC.
const MOST_STEPS_APART := 8
const NONE := 255
const PAINTS: Array[Color] = [
	Color(0.98, 0.78, 0.1), Color(0.3, 0.6, 0.95), Color(0.9, 0.3, 0.25), Color(0.4, 0.8, 0.35),
	Color(0.75, 0.45, 0.9), Color(1.0, 0.5, 0.1), Color(0.95, 0.95, 0.95), Color(0.95, 0.5, 0.7),
	Color(0.15, 0.75, 0.7), Color(0.2, 0.3, 0.75), Color(0.55, 0.12, 0.2), Color(0.7, 0.9, 0.2),
	Color(0.55, 0.36, 0.2), Color(0.45, 0.48, 0.52), Color(0.16, 0.17, 0.2), Color(1.0, 0.75, 0.55),
	Color(0.72, 0.68, 0.98), Color(0.12, 0.42, 0.25), Color(0.9, 0.15, 0.6), Color(0.6, 0.88, 1.0),
]
const DUMMY := preload("res://dummies/dummy.tscn")

var level: Level
var me: Dummy
var _steps_apart := 0
var my_input: PlayerInput

## One step of another PC's buttons.
class Step:
	var number: int
	var move: Vector2
	## Steering and throttle.
	var drive: Vector2
	var held: int
	## Of a shot at pool or golf. See Dummy.
	var pull := 0.0
	var presses: int

## Everyone with a dummy: players by connection id, everyone else below 0.
class Player:
	var dummy: Dummy
	var slot := 0
	## Host only: steps received but not played yet, oldest first.
	var waiting: Array[Step] = []
	var newest_step := 0
	var played_step := 0

class DummyState:
	var slot: int
	var played_step: int
	var state: int
	var on_floor: bool
	var is_holding: bool
	var is_carried: bool
	var is_gripped: bool
	var is_in_pieces: bool
	var fists: int
	var is_angry: bool
	var kart: int
	var hanging_on: int
	var pull_progress: float
	var item: int
	## Which item is running, one bit each.
	var item_flags: int
	var is_jetting: bool
	var is_crouching: bool
	var is_loading: bool
	var is_aiming: bool
	var lost: int
	var is_pied: bool
	var place: Vector3
	var yaw: float
	var look: Vector2
	var speed: Vector3

class KartState:
	var place: Vector3
	var turn: Quaternion
	var speed: Vector3
	var spin: Vector3
	var stats: int
	var steer: float
	var throttle: float
	var drift_side: int
	var boosts: int
	var boost_level: int
	var is_tricking: bool
	var wheels_off: int

## Everything the host says about one moment.
class Update:
	var step: int
	var dummies := {}
	## The people beside the track who are up to something, by number.
	var crowd := {}
	var karts: Array[KartState] = []

var players := {}

var _next_robot := -100
## What everyone wears, by id.
var _looks := {}
var _karts: Array[Kart] = []
var _props: Array[RigidBody3D] = []
var _next_prop := 0
## Guests only: where the host says each loose thing is.
var _prop_places := {}
var _step := 0
var _sent: Array[Step] = []
## Where my own dummy was after each step: [position, was limp], if on foot or limp.
var _history := {}
var _correction := Vector3.ZERO
## The same for the kart I drive: [position, turn, speed].
var _kart_history := {}
var _kart_correction := Vector3.ZERO
var _turn_correction := Quaternion.IDENTITY
var _speed_correction := Vector3.ZERO
var _limp_since := 0
var _was_limp := false
var _next_parked := 0
var _updates: Array[Update] = []
var _showing := -1.0


func _ready() -> void:
	add_to_group("world_sync")
	# After everything has moved.
	process_physics_priority = 100
	get_tree().physics_frame.connect(_before_step)
	_karts.assign(get_tree().get_nodes_in_group("karts"))
	_props.assign(get_tree().get_nodes_in_group("props").filter(func(prop: Node) -> bool: return not prop.is_in_group("own_sync")))
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy != me and not dummy.is_in_group("pedestrians"):
			var bystander := Player.new()
			bystander.dummy = dummy
			players[-players.size() - 1] = bystander
	if multiplayer.is_server():
		multiplayer.peer_disconnected.connect(_remove)
		_add(1, 0)
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		dummy.obeys_host = true
		dummy.is_puppet = dummy != me
		var brain := dummy.get_node_or_null("Brain")
		if brain:
			brain.queue_free()
	for kart in _karts:
		kart.obeys_host = true
		kart.is_puppet = true
	for prop in _props:
		prop.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		prop.freeze = true
		# A frozen thing that touches karts would stop mine dead.
		prop.collision_mask = 0
	_hello.rpc_id(1, VERSION)
	_wear.rpc_id(1, me.look)


## The people playing, without bystanders.
func people() -> Array:
	return players.keys().filter(func(id: int) -> bool: return id > 0)


func _before_step() -> void:
	_step += 1
	if multiplayer.is_server():
		for id: int in people():
			if id != 1:
				_play_step(players[id])
	else:
		_send_step()
		_show_everything()


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		_remember_step()
		_correct_me()
	elif _step % STEPS_BETWEEN_UPDATES == 0 and people().size() > 1:
		_send_update()


func _add(id: int, slot: int) -> void:
	var player := Player.new()
	player.slot = slot
	if id == multiplayer.get_unique_id():
		player.dummy = me
		me.paint = PAINTS[slot]
	else:
		player.dummy = DUMMY.instantiate()
		player.dummy.name = "Player%d" % id
		player.dummy.paint = PAINTS[slot]
		player.dummy.is_puppet = not multiplayer.is_server()
		player.dummy.obeys_host = player.dummy.is_puppet
		player.dummy.position = level.spot(slot)
		player.dummy.takes_items = true
		player.dummy.follows_aim = true
		player.dummy.look = _looks.get(id, 0)
		add_child(player.dummy)
	players[id] = player
	players_changed.emit()


## Host only: shares a dummy that joined after the start and isn't a player's.
## Returns its id.
func add_robot(dummy: Dummy, slot: int) -> int:
	var robot := Player.new()
	robot.dummy = dummy
	robot.slot = slot
	_next_robot -= 1
	players[_next_robot] = robot
	_looks[_next_robot] = dummy.look
	_tell_looks()
	return _next_robot


func remove_robot(id: int) -> void:
	players.erase(id)
	_looks.erase(id)


## My player changed clothes, or bought something for the kart.
func change_look(look: int) -> void:
	me.look = look
	if multiplayer.is_server():
		_tell_looks()
	else:
		_wear.rpc_id(1, look)


## Host only.
func _tell_looks() -> void:
	# Not what they are only trying on.
	_looks[1] = Wallet.look
	for id: int in people():
		if id != 1:
			_wear_all.rpc_id(id, _looks)


func _remove(id: int) -> void:
	if id in players:
		var dummy: Dummy = players[id].dummy
		dummy.leave_world()
		dummy.queue_free()
		players.erase(id)
		_looks.erase(id)
		players_changed.emit()


#region Host

@rpc("any_peer", "reliable")
func _hello(version: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or id in players:
		return
	# Whoever was in the lobby keeps their colour.
	var slot: int = level.online.members.get(id, -1)
	if version != VERSION:
		_refuse.rpc_id(id, "You and the host have different versions of the game.")
	elif slot < 0:
		_refuse.rpc_id(id, "That game is full.")
	else:
		level.make_room(slot)
		_add(id, slot)
		level.player_arrived(id, players[id].dummy, slot)
		level.coins.show_to(id)


# These two come last in the alphabet on purpose. Godot numbers calls by name,
# and an older game must still be able to say hello to be turned away nicely.
@rpc("any_peer", "reliable")
func _wear(look: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and id in players:
		players[id].dummy.look = look
		_looks[id] = look
		_tell_looks()
		level.give_own_kart(players[id].dummy)


@rpc("authority", "reliable")
func _wear_all(looks: Dictionary) -> void:
	_looks = looks
	for id: int in looks:
		if id in players and players[id].dummy != me:
			players[id].dummy.look = looks[id]


@rpc("any_peer", "unreliable_ordered")
func _take_steps(newest: int, moves: PackedVector2Array, drives: PackedVector2Array, buttons: PackedInt32Array, aim: Vector3) -> void:
	var player: Player = players.get(multiplayer.get_remote_sender_id())
	var count := moves.size()
	if not multiplayer.is_server() or player == null or count > STEPS_PER_MESSAGE or drives.size() != count or buttons.size() != count:
		return
	if aim.is_finite():
		player.dummy.aim = aim.limit_length()
	for i in count:
		var step := Step.new()
		step.number = newest - count + 1 + i
		if step.number <= player.newest_step or not moves[i].is_finite() or not drives[i].is_finite():
			continue
		step.move = moves[i].limit_length()
		step.drive = drives[i].clampf(-1.0, 1.0)
		step.held = buttons[i] & 15 | buttons[i] >> 24 & 16
		step.presses = buttons[i] >> 4 & 0xfff | (buttons[i] >> 24 & 15) << 12
		step.pull = (buttons[i] >> 16 & 0xff) / 255.0
		player.waiting.append(step)
		player.newest_step = step.number
	# After a hiccup, skip ahead rather than lag behind for good.
	while player.waiting.size() > MOST_WAITING_STEPS:
		var skipped: Step = player.waiting.pop_front()
		player.waiting[0].presses |= skipped.presses


## Plays one step of another player's buttons. If none has arrived, everything
## carries on as it was.
func _play_step(player: Player) -> void:
	if player.waiting.is_empty():
		return
	var step: Step = player.waiting.pop_front()
	var dummy := player.dummy
	player.played_step = step.number
	dummy.move_input = Vector3(step.move.x, 0.0, step.move.y)
	dummy.limp_held = step.held & PlayerInput.HOLD_LIMP
	dummy.grab_held = step.held & PlayerInput.HOLD_GRAB
	dummy.swing_held = step.held & PlayerInput.HOLD_SWING
	dummy.crouch_held = step.held & PlayerInput.HOLD_CROUCH
	dummy.pull = step.pull
	if dummy.state == Dummy.State.DRIVING and dummy.spot == 0:
		dummy.kart.steer = step.drive.x
		dummy.kart.throttle = step.drive.y
		dummy.kart.drift_held = step.held & PlayerInput.HOLD_DRIFT
	level.press(dummy, step.presses)


func _send_update() -> void:
	var message := _pack_update()
	var rest := _pack_rest()
	for id: int in people():
		if id != 1:
			_take_update.rpc_id(id, message)
			_take_rest.rpc_id(id, rest)


## Everyone who races and their karts. This has to fit in one piece, so
## everything else goes separately.
func _pack_update() -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u32(_step)
	out.put_u8(players.size())
	for id: int in players:
		var player: Player = players[id]
		var dummy := player.dummy
		var place := dummy.place_to_share()
		out.put_32(id)
		out.put_u8(player.slot)
		out.put_u32(player.played_step)
		out.put_u8(dummy.state | int(dummy.has_footing()) << 3 | int(dummy.held != null or dummy.is_holding) << 4 | int(dummy.is_carried) << 5 | int(dummy.is_gripped) << 6 | int(dummy.is_in_pieces) << 7)
		out.put_u8(dummy.fists.to_byte())
		out.put_u8(_karts.find(dummy.kart) | dummy.spot << 6 if dummy.kart else _karts.find(dummy.aboard) if dummy.aboard else NONE)
		out.put_u8(int(dummy.crouch_held))
		out.put_u8(_karts.find(dummy.hanging_on) if dummy.hanging_on else NONE)
		out.put_u8(int(dummy.pull_progress * 100.0) | int(dummy.is_pied) << 7)
		out.put_u8(dummy.item | int(dummy.is_jetting) << 5 | int(dummy.is_loading) << 6 | int(dummy.is_aiming()) << 7)
		out.put_u8(dummy.lost | int(dummy.is_blowing) << 4 | int(dummy.is_fizzing) << 5 | int(dummy.is_wrapped) << 6 | int(dummy.aims_back) << 7)
		_put_near_place(out, place.origin)
		out.put_half(place.basis.get_euler().y)
		out.put_8(roundi(dummy.look_wanted.x * 100.0))
		out.put_8(roundi(dummy.look_wanted.y * 100.0))
		_put_small(out, dummy.speed_to_share())
	var chosen := _karts_to_send((MOST_BYTES - out.get_size() - 1) / BYTES_PER_KART)
	out.put_u8(chosen.size())
	for i in chosen:
		var kart := _karts[i]
		out.put_u8(i)
		_put_near_place(out, kart.global_position)
		_put_turn(out, kart.quaternion)
		_put_small(out, kart.linear_velocity)
		_put_small(out, kart.angular_velocity)
		out.put_u8(level.stats_number(kart.stats) | kart.wheels_to_share() << 4)
		out.put_8(roundi(kart.steer * 100.0))
		out.put_8(roundi(kart.throttle * 100.0))
		out.put_u8(kart.drift_side + 1 | kart.boost_level() << 2 | kart.boost_stack() << 4 | int(kart.trick > 0) << 7)
	return out.data_array


## Whoever is driving goes first, then what still moves. Parked ones take turns.
func _karts_to_send(most: int) -> Array:
	var all := range(_karts.size())
	if all.size() <= most:
		return all
	var chosen := all.filter(func(i: int) -> bool: return _karts[i].driver != null and not _karts[i].stats.is_fixed)
	chosen.append_array(all.filter(func(i: int) -> bool: return _karts[i].driver == null and _karts[i].linear_velocity.length() > MOVING_SPEED))
	chosen = chosen.slice(0, most)
	for tries in all.size():
		if chosen.size() >= most:
			break
		_next_parked = (_next_parked + 1) % all.size()
		if _next_parked not in chosen:
			chosen.append(_next_parked)
	return chosen


func _pack_rest() -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u32(_step)
	var moving := _props_to_send()
	out.put_u8(moving.size())
	for i in moving:
		out.put_u8(i)
		_put_near_place(out, _props[i].global_position)
		_put_turn(out, _props[i].quaternion)
	level.items.pack(out, id_of)
	_put_crowd(out)
	return out.data_array


## Pedestrians are many, so they get a shorter version.
func _put_crowd(out: StreamPeerBuffer) -> void:
	var awake := []
	if level.crowd:
		awake = level.crowd.closest_to_players(MOST_PEOPLE_SENT)
	out.put_u8(awake.size())
	for dummy: Dummy in awake:
		out.put_u8(level.crowd.people.find(dummy))
		out.put_u8(dummy.state | int(dummy.has_footing()) << 3 | int(dummy.held != null or dummy.is_holding) << 4 | int(dummy.is_carried) << 5 | int(dummy.is_angry) << 6 | int(dummy.is_in_pieces) << 7)
		out.put_u8(dummy.fists.to_byte())
		out.put_u8(_karts.find(dummy.kart) | dummy.spot << 6 if dummy.kart else _karts.find(dummy.aboard) if dummy.aboard else NONE)
		out.put_u8(_karts.find(dummy.hanging_on) if dummy.hanging_on else NONE)
		var place := dummy.place_to_share()
		_put_near_place(out, place.origin)
		out.put_half(place.basis.get_euler().y)
		_put_small(out, dummy.speed_to_share())


## Things that are moving, plus a couple that aren't, so everyone catches up.
func _props_to_send() -> Array[int]:
	var chosen: Array[int] = []
	for tries in _props.size():
		var i := (_next_prop + tries) % _props.size()
		if tries < 2 or not _props[i].sleeping:
			chosen.append(i)
		if chosen.size() == PROPS_PER_UPDATE:
			break
	if not chosen.is_empty():
		_next_prop = (chosen[-1] + 1 if chosen.size() == PROPS_PER_UPDATE else _next_prop + 2) % _props.size()
	return chosen


## Tells another player's PC that they did something for an achievement.
func tell_feat(who: Dummy, number: int) -> void:
	var id := id_of(who)
	if id > 1 and number >= 0:
		_your_feat.rpc_id(id, number)


@rpc("authority", "reliable")
func _your_feat(number: int) -> void:
	if level.feats:
		level.feats.hear(number)


func id_of(dummy: Dummy) -> int:
	for id: int in players:
		if players[id].dummy == dummy:
			return id
	return 0


## Only up to 426 m from the middle of the level.
func _put_near_place(out: StreamPeerBuffer, place: Vector3) -> void:
	for axis in 3:
		out.put_16(roundi(clampf(place[axis] * NEAR_STEPS, -32000.0, 32000.0)))


func _put_small(out: StreamPeerBuffer, value: Vector3) -> void:
	for axis in 3:
		out.put_half(value[axis])


func _put_turn(out: StreamPeerBuffer, turn: Quaternion) -> void:
	for part: float in [turn.x, turn.y, turn.z, turn.w]:
		out.put_half(part)

#endregion
#region Guests

@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	refused.emit(reason)


func _send_step() -> void:
	var step := Step.new()
	step.number = _step
	step.presses = my_input.take_presses()
	step.held = my_input.held_buttons()
	step.pull = maxf(me.pull, 0.0)
	if me.state in [Dummy.State.ON_FOOT, Dummy.State.LIMP]:
		step.move = Vector2(me.move_input.x, me.move_input.z)
	else:
		step.presses &= ~PlayerInput.JUMP
	if me.state == Dummy.State.DRIVING:
		step.drive = Vector2(me.kart.steer, me.kart.throttle)
	_sent.append(step)
	if _sent.size() > STEPS_PER_MESSAGE:
		_sent.pop_front()
	var moves := PackedVector2Array()
	var drives := PackedVector2Array()
	var buttons := PackedInt32Array()
	for sent in _sent:
		moves.append(sent.move)
		drives.append(sent.drive)
		buttons.append(sent.held & 15 | (sent.held & 16) << 24 | (sent.presses & 0xfff) << 4 | (sent.presses >> 12 & 15) << 24 | roundi(sent.pull * 255.0) << 16)
	_take_steps.rpc_id(1, _step, moves, drives, buttons, me.aim)


@rpc("authority", "unreliable_ordered")
func _take_update(message: PackedByteArray) -> void:
	var update := _unpack_update(message)
	if _updates:
		# Until the rest arrives, which it may not.
		update.crowd = _updates[-1].crowd
	_updates.append(update)
	for id: int in update.dummies:
		if id not in players:
			var state: DummyState = update.dummies[id]
			_add(id, state.slot)
			if players[id].dummy == me:
				me.place_at(state.place, state.yaw)
	for id: int in players.keys():
		if id not in update.dummies:
			_remove(id)
	for i in _karts.size():
		var stats: KartStats = level.stats_from(update.karts[i].stats)
		if _karts[i].stats != stats:
			_karts[i].stats = stats
		_karts[i].show_wheels(update.karts[i].wheels_off)
	var mine: DummyState = update.dummies.get(multiplayer.get_unique_id())
	if mine:
		_compare_me(mine)
		if mine.kart != NONE and mine.kart < 64 and mine.state == Dummy.State.DRIVING:
			_compare_my_kart(mine.played_step, update.karts[mine.kart])


## Loose things, items and the people beside the track.
@rpc("authority", "unreliable_ordered")
func _take_rest(message: PackedByteArray) -> void:
	var from := StreamPeerBuffer.new()
	from.data_array = message
	var step := from.get_u32()
	for i in from.get_u8():
		var prop := from.get_u8()
		_prop_places[prop] = Transform3D(Basis.IDENTITY, _get_near_place(from))
		_prop_places[prop].basis = Basis(_get_turn(from))
	level.items.unpack(from, _dummy_of)
	var crowd := _get_crowd(from)
	for update in _updates:
		if update.step == step:
			update.crowd = crowd


func _unpack_update(message: PackedByteArray) -> Update:
	var from := StreamPeerBuffer.new()
	from.data_array = message
	var update := Update.new()
	update.step = from.get_u32()
	for i in from.get_u8():
		var id := from.get_32()
		var state := DummyState.new()
		state.slot = from.get_u8()
		state.played_step = from.get_u32()
		var flags := from.get_u8()
		state.state = flags & 7
		state.on_floor = flags & 8
		state.is_holding = flags & 16
		state.is_carried = flags & 32
		state.is_gripped = flags & 64
		state.is_in_pieces = flags & 128
		state.fists = from.get_u8()
		state.kart = from.get_u8()
		state.is_crouching = from.get_u8() & 1
		state.hanging_on = from.get_u8()
		var progress := from.get_u8()
		state.pull_progress = (progress & 127) / 100.0
		state.is_pied = progress & 128
		var pocket := from.get_u8()
		state.item = pocket & 31
		state.is_jetting = pocket & 32
		state.is_loading = pocket & 64
		state.is_aiming = pocket & 128
		var item_byte := from.get_u8()
		state.item_flags = item_byte >> 4
		state.lost = item_byte & 15
		state.place = _get_near_place(from)
		state.yaw = from.get_half()
		state.look.x = from.get_8() / 100.0
		state.look.y = from.get_8() / 100.0
		state.speed = _get_small(from)
		update.dummies[id] = state
	update.karts.resize(_karts.size())
	for i in from.get_u8():
		var number := from.get_u8()
		var kart := KartState.new()
		kart.place = _get_near_place(from)
		kart.turn = _get_turn(from)
		kart.speed = _get_small(from)
		kart.spin = _get_small(from)
		var body := from.get_u8()
		kart.stats = body & 15
		kart.wheels_off = body >> 4
		kart.steer = from.get_8() / 100.0
		kart.throttle = from.get_8() / 100.0
		var drift := from.get_u8()
		kart.drift_side = (drift & 3) - 1
		kart.boost_level = drift >> 2 & 3
		kart.boosts = drift >> 4 & 7
		kart.is_tricking = drift & 128
		update.karts[number] = kart
	for i in _karts.size():
		if update.karts[i] == null:
			update.karts[i] = _updates[-1].karts[i] if _updates else _parked(_karts[i])
	return update


## Where the level put it, until the host says something else.
func _parked(kart: Kart) -> KartState:
	var state := KartState.new()
	state.place = kart.global_position
	state.turn = kart.quaternion
	state.stats = level.stats_number(kart.stats)
	return state


func _get_crowd(from: StreamPeerBuffer) -> Dictionary:
	var crowd := {}
	for i in from.get_u8():
		var number := from.get_u8()
		var state := DummyState.new()
		var flags := from.get_u8()
		state.state = flags & 7
		state.on_floor = flags & 8
		state.is_holding = flags & 16
		state.is_carried = flags & 32
		state.fists = from.get_u8()
		state.is_angry = flags & 64
		state.is_in_pieces = flags & 128
		state.kart = from.get_u8()
		state.hanging_on = from.get_u8()
		state.place = _get_near_place(from)
		state.yaw = from.get_half()
		state.speed = _get_small(from)
		crowd[number] = state
	return crowd


func _dummy_of(id: int) -> Dummy:
	return players[id].dummy if id in players else null


func _get_near_place(from: StreamPeerBuffer) -> Vector3:
	return Vector3(from.get_16(), from.get_16(), from.get_16()) / NEAR_STEPS


func _get_small(from: StreamPeerBuffer) -> Vector3:
	return Vector3(from.get_half(), from.get_half(), from.get_half())


func _get_turn(from: StreamPeerBuffer) -> Quaternion:
	return Quaternion(from.get_half(), from.get_half(), from.get_half(), from.get_half()).normalized()


func _kart(index: int) -> Kart:
	index &= 63
	return _karts[index] if index < _karts.size() else null


## Which place in it they have.
func _spot(index: int) -> int:
	return 0 if index == NONE else index >> 6


func _remember_step() -> void:
	var limp := me.state == Dummy.State.LIMP
	if limp and not _was_limp:
		_limp_since = _step
	_was_limp = limp
	if limp or me.state in [Dummy.State.ON_FOOT, Dummy.State.GETTING_UP]:
		_history[_step] = [me.place_to_share().origin, limp, me.aboard]
	_history.erase(_step - HISTORY_STEPS)
	if me.state == Dummy.State.DRIVING and me.spot == 0:
		_kart_history[_step] = [me.kart.global_position, me.kart.quaternion, me.kart.linear_velocity]
	else:
		_kart_history.clear()
	_kart_history.erase(_step - HISTORY_STEPS)


## Checks what the host says about my dummy after a step against what I had.
func _compare_me(host: DummyState) -> void:
	_show_items_of(me, host)
	me.is_holding = host.is_holding
	me.pull_progress = host.pull_progress
	me.is_carried = host.is_carried
	me.is_gripped = host.is_gripped
	var in_kart := host.state in [Dummy.State.GETTING_IN, Dummy.State.DRIVING]
	if in_kart or me.kart:
		_correction = Vector3.ZERO
		_history.clear()
		me.obey(host.state, _kart(host.kart), _spot(host.kart), host.place, host.yaw, host.speed)
		return
	me.hang_on_to(_kart(host.hanging_on))
	if host.played_step not in _history or host.state == Dummy.State.GETTING_OUT:
		return
	var limp := host.state == Dummy.State.LIMP
	var was_limp: bool = _history[host.played_step][1]
	var boat := _kart(host.kart)
	if limp == was_limp and not limp and boat != _history[host.played_step][2]:
		# In or out of a boat, but not here. It usually only takes a moment.
		_steps_apart += 1
		if _steps_apart > MOST_STEPS_APART:
			_steps_apart = 0
			_history.clear()
			_correction = Vector3.ZERO
			me.obey(host.state, boat, 0, host.place, host.yaw, host.speed)
			if boat == null:
				me.global_position = host.place
	elif limp == was_limp:
		_steps_apart = 0
		_correction = host.place - _history[host.played_step][0] if boat == me.aboard else Vector3.ZERO
	elif limp and me.state != Dummy.State.LIMP or not limp and me.state == Dummy.State.LIMP and host.played_step >= _limp_since:
		_correction = Vector3.ZERO
		me.obey(host.state, boat, 0, host.place, host.yaw, host.speed)
	if host.is_in_pieces and limp:
		me.come_apart()


func _compare_my_kart(step: int, host: KartState) -> void:
	me.kart.damage_shown = host.boost_level
	if step not in _kart_history:
		return
	var mine: Array = _kart_history[step]
	_kart_correction = host.place - mine[0]
	_turn_correction = host.turn * mine[1].inverse()
	_speed_correction = host.speed - mine[2]


## Slides my dummy or kart towards the host's version, a little each step.
func _correct_me() -> void:
	if me.state == Dummy.State.DRIVING:
		_correct_my_kart()
		return
	var nudge := _correction
	if nudge.length() < JUMP_DISTANCE:
		nudge *= CORRECTION_PER_STEP
	if nudge.length() < 0.0005 or me.kart or me.hanging_on:
		return
	me.shift(nudge)
	_correction -= nudge
	for past: Array in _history.values():
		past[0] += nudge


func _correct_my_kart() -> void:
	var share := CORRECTION_PER_STEP if _kart_correction.length() < KART_JUMP_DISTANCE else 1.0
	var up := me.kart.up
	var spring_share := share
	if share < 1.0 and me.kart.wheels_on_ground > 0 and not me.kart.is_tipped():
		spring_share = SPRING_CORRECTION_PER_STEP
	var nudge := _kart_correction.slide(up) * share + _kart_correction.project(up) * spring_share
	var around_up := Vector3(_turn_correction.x, _turn_correction.y, _turn_correction.z).dot(up)
	var heading := Quaternion(up, 2.0 * atan2(around_up, _turn_correction.w))
	var tilt := _turn_correction * heading.inverse()
	var turn := Quaternion.IDENTITY.slerp(tilt, spring_share) * Quaternion.IDENTITY.slerp(heading, share)
	var push := _speed_correction * share
	if spring_share < share:
		push = push.slide(up)
	me.kart.shift(nudge, turn, push)
	_kart_correction -= nudge
	_turn_correction = _turn_correction * turn.inverse()
	_speed_correction -= push
	for past: Array in _kart_history.values():
		past[0] += nudge
		past[1] = turn * past[1]
		past[2] += push


## Plays back everything else slightly late, blending between updates.
func _show_everything() -> void:
	if _updates.is_empty():
		return
	var target := _updates[-1].step - SHOW_LATE_BY
	if absf(target - _showing) > 30.0:
		_showing = target
	else:
		# Speeds up or slows down a touch to stay the right amount behind.
		_showing += 1.0 + clampf((target - _showing) * 0.05, -0.3, 0.3)
	while _updates.size() > 1 and _updates[1].step <= _showing:
		_updates.pop_front()
	var from := _updates[0]
	var to := _updates[mini(1, _updates.size() - 1)]
	var share := clampf((_showing - from.step) / maxf(to.step - from.step, 1.0), 0.0, 1.0)
	var gap := (to.step - from.step) / float(Engine.physics_ticks_per_second)
	var overdue := clampf(_showing - to.step, 0.0, MOST_STEPS_TO_GUESS) / Engine.physics_ticks_per_second
	for i in _karts.size():
		_karts[i].is_puppet = me.state != Dummy.State.DRIVING or me.kart != _karts[i] or me.spot > 0
		if _karts[i].is_puppet:
			_show_kart(_karts[i], from.karts[i], to.karts[i], share, gap, overdue)
	for id: int in from.dummies:
		if id in players and players[id].dummy != me:
			_show_dummy(players[id].dummy, from.dummies[id], to.dummies.get(id, from.dummies[id]), share, gap)
	if level.crowd:
		level.crowd.show_awake(from.crowd.keys())
		for i: int in from.crowd:
			# What these hold isn't sent. Whatever gives them something does so on every PC.
			from.crowd[i].item = level.crowd.people[i].item
			_show_dummy(level.crowd.people[i], from.crowd[i], to.crowd.get(i, from.crowd[i]), share, gap)
	for i: int in _prop_places:
		var prop := _props[i]
		var place: Transform3D = _prop_places[i]
		var is_far := prop.global_position.distance_to(place.origin) > JUMP_DISTANCE
		prop.global_transform = place if is_far else prop.global_transform.interpolate_with(place, 0.3)


## Whether something was put somewhere else, rather than moving there itself.
func _was_moved(from: Vector3, speed: Vector3, to: Vector3, seconds: float) -> bool:
	return to.distance_to(from + speed * seconds) > JUMP_DISTANCE


func _show_dummy(dummy: Dummy, from: DummyState, to: DummyState, share: float, gap: float) -> void:
	_show_items_of(dummy, from)
	dummy.crouch_held = from.is_crouching
	dummy.is_holding = from.is_holding
	dummy.is_carried = from.is_carried
	dummy.fists.show_byte(from.fists)
	dummy.is_angry = from.is_angry
	dummy.look_wanted = from.look.lerp(to.look, share)
	dummy.obey(from.state, _kart(from.kart), _spot(from.kart), from.place, from.yaw, from.speed)
	if from.is_in_pieces:
		dummy.come_apart()
	dummy.hang_on_to(_kart(from.hanging_on))
	# Getting up moves a body's middle to its feet; that isn't real movement.
	if from.state != to.state or from.kart != to.kart or _was_moved(from.place, from.speed, to.place, gap):
		share = 0.0
	dummy.follow(from.place.lerp(to.place, share), lerp_angle(from.yaw, to.yaw, share), from.speed.lerp(to.speed, share), from.on_floor)


func _show_items_of(dummy: Dummy, host: DummyState) -> void:
	dummy.item = host.item as Item.Kind
	dummy.is_jetting = host.is_jetting
	dummy.is_loading = host.is_loading
	dummy.aims_there = host.is_aiming
	dummy.is_blowing = host.item_flags & 1
	dummy.is_fizzing = host.item_flags & 2
	dummy.is_wrapped = host.item_flags & 4
	dummy.aims_back = host.item_flags & 8
	dummy.lost = host.lost
	dummy.is_pied = host.is_pied


func _show_kart(kart: Kart, from: KartState, to: KartState, share: float, gap: float, overdue: float) -> void:
	if _was_moved(from.place, from.speed, to.place, gap):
		share = 0.0
	kart.steer = lerpf(from.steer, to.steer, share)
	kart.throttle = from.throttle
	kart.follow(from.place.lerp(to.place, share) + to.speed * overdue, from.turn.slerp(to.turn, share), from.speed.lerp(to.speed, share), from.spin)
	kart.show_effects(from.drift_side != 0, from.boosts, from.boost_level)
	kart.show_trick(from.is_tricking)

#endregion
