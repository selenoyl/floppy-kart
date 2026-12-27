class_name VoiceCodec
## Packs speech into a quarter of its size (IMA ADPCM): for each sample, 4 bits
## that say how far it is from the last one. Every packet starts afresh, so a
## lost one leaves only a short gap.

const RATE := 16000
## 40 milliseconds.
const SAMPLES := 640
## Where it starts from, how big its steps are, and then two samples in each byte.
const HEADER := 3
const BYTES := HEADER + SAMPLES / 2

const STEPS: PackedInt32Array = [
	7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143,
	157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552,
	1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487,
	12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const NEXT: PackedInt32Array = [-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8]

## What a step does for each of the 89 sizes and 16 codes, worked out once.
static var _jumps := PackedInt32Array()
static var _nexts := PackedInt32Array()
## The size of the last step packed, a good start for the next packet.
static var ended_with := 0


static func _prepare() -> void:
	_jumps.resize(89 * 16)
	_nexts.resize(89 * 16)
	for size in 89:
		for code in 16:
			var jump := STEPS[size] >> 3
			if code & 4:
				jump += STEPS[size]
			if code & 2:
				jump += STEPS[size] >> 1
			if code & 1:
				jump += STEPS[size] >> 2
			_jumps[size << 4 | code] = -jump if code & 8 else jump
			_nexts[size << 4 | code] = clampi(size + NEXT[code], 0, 88)


## Takes SAMPLES samples from -1 to 1. The size is what the last packet ended
## with, so that this one doesn't have to find it again.
static func pack(speech: PackedFloat32Array, size := 0) -> PackedByteArray:
	if _jumps.is_empty():
		_prepare()
	var packed := PackedByteArray()
	packed.resize(BYTES)
	var now := clampi(int(speech[0] * 32767.0), -32768, 32767)
	packed.encode_s16(0, now)
	packed[2] = size
	var at := HEADER
	var first := 0
	for i in SAMPLES:
		var gap := int(speech[i] * 32767.0) - now
		var code := 0
		if gap < 0:
			code = 8
			gap = -gap
		code |= mini((gap << 2) / STEPS[size], 7)
		var both := size << 4 | code
		now = clampi(now + _jumps[both], -32768, 32767)
		size = _nexts[both]
		if i & 1:
			packed[at] = first | code << 4
			at += 1
		else:
			first = code
	ended_with = size
	return packed


static func unpack(packed: PackedByteArray) -> PackedFloat32Array:
	if _jumps.is_empty():
		_prepare()
	var speech := PackedFloat32Array()
	speech.resize(SAMPLES)
	var now := packed.decode_s16(0)
	var size := mini(packed[2], 88)
	var i := 0
	for at in range(HEADER, BYTES):
		var pair := packed[at]
		var both := size << 4 | pair & 15
		now = clampi(now + _jumps[both], -32768, 32767)
		speech[i] = now / 32768.0
		both = _nexts[both] << 4 | pair >> 4
		now = clampi(now + _jumps[both], -32768, 32767)
		speech[i + 1] = now / 32768.0
		size = _nexts[both]
		i += 2
	return speech
