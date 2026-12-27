class_name Voice
extends Node
## One person talking. Speech arrives in little pieces, some later than others,
## so it starts a moment late and keeps a few in hand.

## Seconds.
const HOLDS := 0.5
const LEAD := 0.12
const MOST_WAITING := 0.32
const REST_AFTER := 1.0
## Metres. As loud as it gets up to the first, and gone at the second.
const NEAR := 10.0
const REACH := 55.0
const LOUD := 0.16

## From 0 to 1, for whoever draws the talking.
var loudness := 0.0
## Since the last piece of speech.
var silent_for := 100.0

var _around := AudioStreamPlayer3D.new()
var _flat := AudioStreamPlayer.new()
var _is_flat := true
var _room := 0
var _wanted := 0.0


func _ready() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate_mode = AudioStreamGenerator.MIX_RATE_CUSTOM
	stream.mix_rate = VoiceCodec.RATE
	stream.buffer_length = HOLDS
	_flat.stream = stream
	_flat.bus = Settings.VOICE_BUS
	add_child(_flat)
	_around.stream = stream
	_around.bus = Settings.VOICE_BUS
	_around.unit_size = NEAR
	_around.max_distance = REACH
	_around.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_around)


func hear(speech: PackedFloat32Array) -> void:
	silent_for = 0.0
	var sum := 0.0
	var frames := PackedVector2Array()
	frames.resize(speech.size())
	for i in speech.size():
		var sample := speech[i]
		sum += sample * sample
		frames[i] = Vector2(sample, sample)
	_wanted = clampf(sqrt(sum / speech.size()) / LOUD, 0.0, 1.0)
	var player := _player()
	if not player.playing:
		player.play()
		_room = _feed().get_frames_available()
	var waiting := waiting_frames()
	if waiting > MOST_WAITING * VoiceCodec.RATE:
		return
	if waiting <= 0:
		var lead := PackedVector2Array()
		lead.resize(int(LEAD * VoiceCodec.RATE))
		_feed().push_buffer(lead)
	_feed().push_buffer(frames)


## Somewhere in the world, or right in everyone's ear if that isn't finite.
func place(at: Vector3) -> void:
	if at.is_finite():
		_around.global_position = at
	if at.is_finite() == _is_flat:
		_player().stop()
		_is_flat = not _is_flat


func waiting_frames() -> int:
	return _room - _feed().get_frames_available() if _player().playing else 0


func is_flat() -> bool:
	return _is_flat


func _process(delta: float) -> void:
	silent_for += delta
	if silent_for > 0.12:
		_wanted = 0.0
	loudness = lerpf(loudness, _wanted, 1.0 - exp(-22.0 * delta))
	if silent_for > REST_AFTER and _player().playing:
		_player().stop()


func _player() -> Node:
	return _flat if _is_flat else _around


func _feed() -> AudioStreamGeneratorPlayback:
	return _player().get_stream_playback()
