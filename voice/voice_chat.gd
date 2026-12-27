class_name VoiceChat
extends Node
## Lets players online talk to whoever is near them. What each one says goes to
## the host, who passes it on to those close enough to hear it. While everyone
## waits or votes, they all hear each other.

enum Mode { OFF, HOLD, OPEN }

const MODE_NAMES: Array[String] = ["Off", "Hold to talk", "Always on"]
const GROUP := "voice_chat"
const CHANNEL := 3
## Nobody can follow more than this many people at once.
const MOST_AT_ONCE := 4
const STILL_TALKING := 300
## Packets a second that the host takes from one person. Speech needs 25.
const MOST_PACKETS := 40
## Recordings older than this are no use, for example after loading a level.
const STALE_SECONDS := 0.4
const NOWHERE := Vector3.INF

var online: Online
## Whoever the player doesn't want to hear, by connection id.
var muted := {}
## People who have talked lately, by connection id.
var voices := {}
## Plays the player's own voice back, to try the microphone.
var is_testing := false:
	set(on):
		if on != is_testing:
			is_testing = on
			_microphone.forget()
## Whether Windows lets the game listen.
var has_microphone := true

var _microphone := Microphone.new()
var _is_listening := false
var _device := ""
var _echo := Voice.new()
## Host only: when each person last talked, and packets taken this second.
var _talked_at := {}
var _taken := {}
var _taken_since := 0
## Dummies whose heads are moving.
var _moving := {}


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.apply_sound()
	add_child(_echo)
	add_child(VoiceSigns.new())


func _exit_tree() -> void:
	_listen(false)


## Whether the player is being heard right now, and how loud from 0 to 1.
func is_talking() -> bool:
	return _is_listening and _microphone.is_open and not is_testing


func my_loudness() -> float:
	return _microphone.loudness if _is_listening else 0.0


## Another device was picked, or the player wants to try again.
func listen_again() -> void:
	_listen(false)
	has_microphone = true


func _process(_delta: float) -> void:
	_listen(is_testing or Settings.voice_mode != Mode.OFF and online.is_online())
	if _is_listening:
		_record()
	for id: int in voices.keys():
		if id not in online.members:
			voices[id].queue_free()
			voices.erase(id)
	if not online.is_online():
		muted.clear()
		_talked_at.clear()
	_place_voices()
	_move_heads()

#region The microphone

func _listen(on: bool) -> void:
	if on == _is_listening or on and not has_microphone:
		return
	if on:
		_device = Settings.microphone if Settings.microphone in AudioServer.get_input_device_list() else "Default"
		if AudioServer.input_device != _device:
			AudioServer.input_device = _device
		has_microphone = AudioServer.set_input_device_active(true) == OK
		_is_listening = has_microphone
	else:
		AudioServer.set_input_device_active(false)
		_is_listening = false
	_microphone.forget()


func _record() -> void:
	var count := AudioServer.get_input_frames_available()
	if count <= 0:
		return
	var rate := AudioServer.get_input_mix_rate()
	var frames := AudioServer.get_input_frames(count)
	if frames.size() > STALE_SECONDS * rate:
		return
	say(frames, rate)


## The player's own voice, as recorded.
func say(frames: PackedVector2Array, rate: float) -> void:
	var is_held := Settings.voice_mode == Mode.HOLD and Input.is_action_pressed("talk") and get_viewport().gui_get_focus_owner() is not LineEdit
	var packets := _microphone.take(frames, rate, is_held or is_testing, Settings.voice_mode == Mode.OPEN)
	for packet in packets:
		if is_testing:
			_echo.hear(VoiceCodec.unpack(packet))
		elif not online.is_online():
			pass
		elif multiplayer.is_server():
			_spread(1, packet)
		else:
			_say.rpc_id(1, packet)

#endregion
#region Passing it on

@rpc("any_peer", "call_remote", "unreliable_ordered", CHANNEL)
func _say(packet: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or id not in online.members or packet.size() != VoiceCodec.BYTES:
		return
	var now := Time.get_ticks_msec()
	if now - _taken_since > 1000:
		_taken_since = now
		_taken.clear()
	_taken[id] = _taken.get(id, 0) + 1
	if _taken[id] <= MOST_PACKETS:
		_spread(id, packet)


func _spread(from: int, packet: PackedByteArray) -> void:
	_talked_at[from] = Time.get_ticks_msec()
	for id: int in online.members:
		if id == from or not _can_hear(id, from):
			continue
		if id == 1:
			_play(from, packet)
		else:
			_hear.rpc_id(id, from, packet)


@rpc("authority", "call_remote", "unreliable_ordered", CHANNEL)
func _hear(from: int, packet: PackedByteArray) -> void:
	if packet.size() == VoiceCodec.BYTES and from in online.members:
		_play(from, packet)


func _can_hear(id: int, from: int) -> bool:
	var far := _distance(id, from)
	if far > Voice.REACH:
		return false
	var closer := 0
	for other: int in _talked_at:
		if other != from and other != id and Time.get_ticks_msec() - _talked_at[other] < STILL_TALKING and _distance(id, other) < far:
			closer += 1
	return closer < MOST_AT_ONCE


## 0 when they all hear each other anyway.
func _distance(id: int, other: int) -> float:
	var one := _dummy_of(id)
	var two := _dummy_of(other)
	if is_for_everyone() or one == null or two == null:
		return 0.0
	return one.torso.global_position.distance_to(two.torso.global_position)

#endregion
#region Hearing it

func _play(from: int, packet: PackedByteArray) -> void:
	if from in muted or Settings.voices <= 0.0:
		return
	if from not in voices:
		voices[from] = Voice.new()
		add_child(voices[from])
		_place_voices()
	voices[from].hear(VoiceCodec.unpack(packet))


## While people load, vote or look at the standings.
func is_for_everyone() -> bool:
	return online.is_voting or online.is_playing and not online.is_everyone_in or online.cup != null and online.cup.is_between()


func _dummy_of(id: int) -> Dummy:
	var sync: WorldSync = get_tree().get_first_node_in_group("world_sync")
	var player: WorldSync.Player = sync.players.get(id) if sync else null
	return player.dummy if player and is_instance_valid(player.dummy) and player.dummy.is_inside_tree() else null


## As far off and on the same side as they are from the player's own dummy, even
## while the camera flies about somewhere else.
func _place_voices() -> void:
	var camera := get_viewport().get_camera_3d()
	var me := _dummy_of(multiplayer.get_unique_id()) if online.is_online() else null
	for id: int in voices:
		var them := _dummy_of(id)
		if them and me and camera and not is_for_everyone():
			voices[id].place(camera.global_position + them.torso.global_position - me.torso.global_position)
		else:
			voices[id].place(NOWHERE)


func _move_heads() -> void:
	var now := {}
	if online.is_online():
		for id: int in voices:
			_add_moving(now, id, voices[id].loudness)
		if is_talking():
			_add_moving(now, multiplayer.get_unique_id(), my_loudness())
	for dummy: Variant in _moving:
		if is_instance_valid(dummy) and dummy not in now:
			TalkingHead.move(dummy, 0.0)
	for dummy: Dummy in now:
		TalkingHead.move(dummy, now[dummy])
	_moving = now


func _add_moving(now: Dictionary, id: int, loudness: float) -> void:
	var dummy := _dummy_of(id)
	if dummy and loudness > 0.02:
		now[dummy] = lerpf(_moving.get(dummy, 0.0), loudness, 0.5)

#endregion
