class_name Microphone
## What the player says, cut into pieces ready to send. Quiet voices are turned
## up, and with an open microphone only speech gets through.

## Loudness of a piece, as its root mean square.
const LEAST_SPEECH := 0.012
const OVER_NOISE := 2.6
const NOISE_CREEPS := 1.004
## Pieces of 40 ms to go on for after the last loud one, or letting go.
const LINGERS := 10
const LINGERS_HELD := 3
const GOOD_PEAK := 0.55
const MOST_GAIN := 7.0
const MOST_PEAK := 0.95

## Whether the last piece was worth sending, and how loud it was from 0 to 1.
var is_open := false
var loudness := 0.0

var _pending := PackedFloat32Array()
## Samples being added up into the next one.
var _sum := 0.0
var _count := 0
var _phase := 0.0
var _middle := 0.0
var _noise := 0.02
var _peak := 0.08
## Of the last piece, so that the next one starts where it left off.
var _gain := 1.0
var _left := 0
var _before := PackedFloat32Array()
var _size := 0


## Takes what the sound card recorded, and gives back packets for the others.
## Someone holding the button is always heard. Otherwise it has to be speech.
func take(frames: PackedVector2Array, rate: float, is_held: bool, is_hands_free: bool) -> Array[PackedByteArray]:
	var step := VoiceCodec.RATE / rate
	for frame in frames:
		var sample := (frame.x + frame.y) * 0.5
		# Some microphones are off center.
		_middle += (sample - _middle) * 0.002
		_sum += sample - _middle
		_count += 1
		_phase += step
		if _phase >= 1.0:
			_phase -= 1.0
			_pending.append(_sum / _count)
			_sum = 0.0
			_count = 0
	var packets: Array[PackedByteArray] = []
	var at := 0
	while _pending.size() - at >= VoiceCodec.SAMPLES:
		_weigh(_pending.slice(at, at + VoiceCodec.SAMPLES), is_held, is_hands_free, packets)
		at += VoiceCodec.SAMPLES
	if at:
		_pending = _pending.slice(at)
	return packets


func forget() -> void:
	_pending.clear()
	_before.clear()
	_left = 0
	is_open = false
	loudness = 0.0


func _weigh(piece: PackedFloat32Array, is_held: bool, is_hands_free: bool, packets: Array[PackedByteArray]) -> void:
	var sum := 0.0
	var peak := 0.0
	for sample in piece:
		sum += sample * sample
		peak = maxf(peak, absf(sample))
	var level := sqrt(sum / piece.size())
	var is_speech := level > maxf(LEAST_SPEECH, _noise * OVER_NOISE)
	_noise = clampf(minf(_noise * NOISE_CREEPS, level), 0.0005, 0.05)
	if is_speech:
		_peak = lerpf(_peak, peak, 0.35 if peak > _peak else 0.03)
	var gain := clampf(GOOD_PEAK / maxf(_peak, 0.01), 1.0, MOST_GAIN)
	# Someone who suddenly shouts would crackle.
	gain = minf(gain, MOST_PEAK / maxf(peak, 0.01))
	loudness = clampf(level * gain / Voice.LOUD, 0.0, 1.0) if is_speech else 0.0
	if is_held:
		_left = LINGERS_HELD
	elif is_hands_free and is_speech:
		_left = LINGERS
	else:
		_left = maxi(_left - 1, 0)
	var was_open := is_open
	is_open = _left > 0
	if not is_open:
		_before = piece
		return
	# The first sound of a word is quiet, and would be lost.
	if not was_open and is_hands_free and not _before.is_empty():
		packets.append(_pack(_before, gain))
	packets.append(_pack(piece, gain))


func _pack(piece: PackedFloat32Array, gain: float) -> PackedByteArray:
	var step := (gain - _gain) / piece.size()
	for i in piece.size():
		_gain += step
		piece[i] = clampf(piece[i] * _gain, -1.0, 1.0)
	var packed := VoiceCodec.pack(piece, _size)
	_size = VoiceCodec.ended_with
	return packed
