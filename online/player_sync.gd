class_name PlayerSync
extends Node
## Keeps everyone's dummies matching during an online game.
##
## The host runs every dummy for real. Other PCs send the host their buttons,
## and the host sends back where everyone is. Your own dummy also runs on your
## PC so that it responds at once, then gets nudged to where the host had it.
## Everyone else's are shown a moment late, which hides uneven connections.

signal players_changed
## The host will not have us. Says why.
signal refused(reason: String)

## Raise this whenever a change stops old and new versions playing together.
const VERSION := 1
const STEPS_BETWEEN_UPDATES := 2
## Each message repeats the last few steps in case one gets lost.
const STEPS_PER_MESSAGE := 5
const MOST_WAITING_STEPS := 8
const SHOW_LATE_BY := 6.0
const LIMP := 1
const ON_FLOOR := 2
const HISTORY_STEPS := 180
## Further off than this, jump there instead of sliding.
const JUMP_DISTANCE := 3.0
const CORRECTION_PER_STEP := 0.12
const PAINTS: Array[Color] = [
	Color(0.98, 0.78, 0.1), Color(0.3, 0.6, 0.95), Color(0.9, 0.3, 0.25), Color(0.4, 0.8, 0.35),
	Color(0.75, 0.45, 0.9), Color(1.0, 0.5, 0.1), Color(0.95, 0.95, 0.95), Color(0.95, 0.5, 0.7),
]
const DUMMY := preload("res://dummies/dummy.tscn")

@export var me: Dummy
@export var my_input: PlayerInput

## One buttons-for-one-step entry from another PC.
class Step:
	var number: int
	var move: Vector2
	var presses: int
	var limp_held: bool

## What the host knows about, or a joined PC has been told about, a player.
class Player:
	var dummy: Dummy
	var slot: int
	## Host only: steps received but not played yet, oldest first.
	var waiting: Array[Step] = []
	var newest_step := 0
	var played_step := 0
	## Joined PCs only: recent updates to play back, oldest first.
	var updates: Array[Array] = []

var players := {}

var _step := 0
var _sent: Array[Step] = []
## Where my own dummy was after each step: [position, was limp].
var _history := {}
var _correction := Vector3.ZERO
var _limp_since := 0
var _was_limp := false
var _newest_update := 0
var _showing := -1.0


func _ready() -> void:
	# After the dummies have moved.
	process_physics_priority = 100
	get_tree().physics_frame.connect(_before_step)
	if multiplayer.is_server():
		multiplayer.peer_disconnected.connect(_remove)
		_add(1, 0)
	else:
		me.obeys_host = true
		_hello.rpc_id(1, VERSION)


func _before_step() -> void:
	_step += 1
	if multiplayer.is_server():
		for id: int in players:
			if id != 1:
				_play_step(players[id])
	else:
		_send_step()
		_show_others()


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		_remember_step()
		_correct_me()
	elif _step % STEPS_BETWEEN_UPDATES == 0 and players.size() > 1:
		_send_updates()


## The first free colour and starting spot.
func _free_slot() -> int:
	var taken := players.values().map(func(player: Player) -> int: return player.slot)
	for slot in PAINTS.size():
		if slot not in taken:
			return slot
	return -1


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
		# Start next to each other, alternating sides.
		player.dummy.position = me.get_parent().spot(slot)
		add_child(player.dummy)
	players[id] = player
	players_changed.emit()


func _remove(id: int) -> void:
	if id in players:
		players[id].dummy.queue_free()
		players.erase(id)
		players_changed.emit()


#region Host

@rpc("any_peer", "reliable")
func _hello(version: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or id in players:
		return
	var slot := _free_slot()
	if version != VERSION:
		_refuse.rpc_id(id, "You and the host have different versions of the game.")
	elif slot < 0:
		_refuse.rpc_id(id, "That game is full.")
	else:
		_add(id, slot)


@rpc("any_peer", "unreliable_ordered")
func _take_steps(newest: int, moves: PackedVector2Array, buttons: PackedByteArray) -> void:
	var player: Player = players.get(multiplayer.get_remote_sender_id())
	if not multiplayer.is_server() or player == null or moves.size() != buttons.size() or moves.size() > STEPS_PER_MESSAGE:
		return
	for i in moves.size():
		var step := Step.new()
		step.number = newest - moves.size() + 1 + i
		if step.number <= player.newest_step or not moves[i].is_finite():
			continue
		step.move = moves[i].limit_length()
		step.limp_held = buttons[i] & 1
		step.presses = buttons[i] >> 1
		player.waiting.append(step)
		player.newest_step = step.number
	# After a hiccup, skip ahead rather than lag behind for good.
	while player.waiting.size() > MOST_WAITING_STEPS:
		var skipped: Step = player.waiting.pop_front()
		player.waiting[0].presses |= skipped.presses


## Plays one step of another player's buttons. If none has arrived, the dummy
## carries on as it was.
func _play_step(player: Player) -> void:
	if player.waiting.is_empty():
		return
	var step: Step = player.waiting.pop_front()
	player.played_step = step.number
	player.dummy.move_input = Vector3(step.move.x, 0.0, step.move.y)
	player.dummy.limp_held = step.limp_held
	if step.presses & PlayerInput.JUMP:
		player.dummy.jump()
	if step.presses & PlayerInput.FLOP:
		player.dummy.flop()


func _send_updates() -> void:
	var update := []
	for id: int in players:
		var player: Player = players[id]
		var dummy := player.dummy
		var flags := (LIMP if dummy.state == Dummy.State.LIMP else 0) | (ON_FLOOR if dummy.is_on_floor() else 0)
		update.append([id, player.slot, player.played_step, dummy.global_position, dummy.global_rotation.y, dummy.velocity, flags])
	for id: int in players:
		if id != 1:
			_take_update.rpc_id(id, _step, update)

#endregion
#region Joined PCs

@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	refused.emit(reason)


func _send_step() -> void:
	var step := Step.new()
	step.number = _step
	step.move = Vector2(me.move_input.x, me.move_input.z)
	step.limp_held = me.limp_held
	step.presses = my_input.take_presses()
	_sent.append(step)
	if _sent.size() > STEPS_PER_MESSAGE:
		_sent.pop_front()
	var moves := PackedVector2Array()
	var buttons := PackedByteArray()
	for sent in _sent:
		moves.append(sent.move)
		buttons.append(int(sent.limp_held) | sent.presses << 1)
	_take_steps.rpc_id(1, _step, moves, buttons)


@rpc("authority", "unreliable_ordered")
func _take_update(step: int, update: Array) -> void:
	_newest_update = step
	var present := []
	for entry: Array in update:
		var id: int = entry[0]
		present.append(id)
		if id not in players:
			_add(id, entry[1])
			if id == multiplayer.get_unique_id():
				me.place_at(entry[3], entry[4])
				_history.clear()
		if id == multiplayer.get_unique_id():
			_compare_me(entry[2], entry[3], entry[4], entry[5], entry[6] & LIMP)
		else:
			players[id].updates.append([step] + entry.slice(3))
	for id: int in players.keys():
		if id not in present:
			_remove(id)


func _remember_step() -> void:
	var limp := me.state == Dummy.State.LIMP
	if limp and not _was_limp:
		_limp_since = _step
	_was_limp = limp
	_history[_step] = [me.global_position, limp]
	_history.erase(_step - HISTORY_STEPS)


## Checks where the host had my dummy after a step against where I had it.
func _compare_me(step: int, at: Vector3, yaw: float, speed: Vector3, limp: bool) -> void:
	if step not in _history:
		return
	var was_limp: bool = _history[step][1]
	if limp == was_limp:
		_correction = at - _history[step][0]
	elif limp and me.state != Dummy.State.LIMP:
		me.go_limp(speed)
	elif not limp and me.state == Dummy.State.LIMP and step >= _limp_since:
		_correction = Vector3.ZERO
		me.get_up_at(at, yaw)


## Slides my dummy towards the host's version, a little each step.
func _correct_me() -> void:
	var nudge := _correction
	if nudge.length() < JUMP_DISTANCE:
		nudge *= CORRECTION_PER_STEP
	if nudge.length() < 0.0005:
		return
	me.shift(nudge)
	_correction -= nudge
	for past: Array in _history.values():
		past[0] += nudge


## Plays back everyone else slightly late, blending between updates.
func _show_others() -> void:
	if _newest_update == 0:
		return
	var target := _newest_update - SHOW_LATE_BY
	if absf(target - _showing) > 30.0:
		_showing = target
	else:
		# Speeds up or slows down a touch to stay the right amount behind.
		_showing += 1.0 + clampf((target - _showing) * 0.05, -0.3, 0.3)
	for player: Player in players.values():
		if player.dummy != me and not player.updates.is_empty():
			while player.updates.size() > 1 and player.updates[1][0] <= _showing:
				player.updates.pop_front()
			_show(player)


func _show(player: Player) -> void:
	var from: Array = player.updates[0]
	var to: Array = player.updates[mini(1, player.updates.size() - 1)]
	var share := clampf((_showing - from[0]) / maxf(to[0] - from[0], 1.0), 0.0, 1.0)
	var flags: int = from[4]
	# Getting up moves a body's middle to its feet; that isn't real movement.
	if flags & LIMP != to[4] & LIMP or from[1].distance_to(to[1]) > JUMP_DISTANCE:
		share = 0.0
	player.dummy.follow(from[1].lerp(to[1], share), lerp_angle(from[2], to[2], share),
			from[3].lerp(to[3], share), flags & ON_FLOOR, flags & LIMP)

#endregion
