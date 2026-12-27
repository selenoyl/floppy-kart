extends SceneTree
## Checks voice chat on one PC: packing speech, when the microphone opens, and
## playing it back without gaps.
## Run: godot --headless --path . -s tests/voice_test.gd

const RATE := 48000.0

var _failures := 0
var _time := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var codec: GDScript = load("res://voice/voice_codec.gd")
	var microphone: GDScript = load("res://voice/microphone.gd")

	var mic: RefCounted = microphone.new()
	var sent: Array = mic.take(_noise(1.0, 0.003), RATE, false, true)
	_check("a quiet room sends nothing", sent.is_empty(), "%d packets" % sent.size())
	sent = mic.take(_speech(1.0, 0.1), RATE, false, true)
	_check("speech gets through at once", sent.size() >= 25 and sent.size() <= 27, "%d packets" % sent.size())
	_check("all packets are the same size", sent.all(func(packet: PackedByteArray) -> bool: return packet.size() == codec.BYTES))
	sent = mic.take(_noise(2.0, 0.003), RATE, false, true)
	_check("it closes soon after", sent.size() <= 12 and not mic.is_open, "%d packets" % sent.size())
	mic = microphone.new()
	mic.take(_noise(1.0, 0.003), RATE, false, false)
	sent = mic.take(_speech(1.0, 0.1), RATE, false, false)
	_check("not a word without the button", sent.is_empty())
	sent = mic.take(_speech(1.0, 0.1), RATE, true, false)
	_check("the button lets it through", sent.size() == 25, "%d packets" % sent.size())
	sent = mic.take(_speech(1.0, 0.1), RATE, false, false)
	_check("until it is let go", sent.size() <= 3, "%d packets" % sent.size())

	mic = microphone.new()
	sent = mic.take(_speech(4.0, 0.03), RATE, true, false)
	var peak := 0.0
	for sample: float in codec.unpack(sent[-1]):
		peak = maxf(peak, absf(sample))
	_check("a quiet voice is turned up", peak > 0.12, "%.2f from 0.03" % peak)
	for rate: float in [44100.0, 16000.0]:
		mic = microphone.new()
		sent = mic.take(_speech(1.0, 0.1, rate), rate, true, false)
		_check("works at %d Hz" % rate, sent.size() in [24, 25], "%d packets" % sent.size())
	var tone := PackedFloat32Array()
	for i in codec.SAMPLES:
		tone.append(0.4 * sin(i * TAU * 300.0 / codec.RATE) + 0.1 * sin(i * TAU * 1700.0 / codec.RATE))
	var back: PackedFloat32Array = codec.unpack(codec.pack(tone, 40))
	var off := 0.0
	var all := 0.0
	for i in codec.SAMPLES:
		off += (back[i] - tone[i]) ** 2
		all += tone[i] ** 2
	_check("packing keeps it clear", off < all * 0.01, "%.1f dB" % (10.0 * log(all / off) / log(10.0)))
	var junk := PackedByteArray()
	for i in codec.BYTES:
		junk.append(randi() % 256)
	_check("junk does no harm", codec.unpack(junk).size() == codec.SAMPLES)

	var voice: Node = load("res://voice/voice.gd").new()
	root.add_child(voice)
	var least := 100000
	for i in 50:
		voice.hear(tone)
		if i > 3:
			least = mini(least, voice.waiting_frames())
		await create_timer(0.04).timeout
	_check("nobody runs out of words", least > 0, "at least %d ms in hand" % (least * 1000.0 / codec.RATE))
	_check("the mouth moves", voice.loudness > 0.5, "%.2f" % voice.loudness)
	for i in 40:
		voice.hear(tone)
	_check("a rush of old speech is dropped", voice.waiting_frames() < 0.4 * codec.RATE, "%d ms" % (voice.waiting_frames() * 1000.0 / codec.RATE))
	await create_timer(1.5).timeout
	_check("and rests in silence", voice.loudness < 0.01 and voice.waiting_frames() == 0)
	voice.queue_free()

	var page: Node = load("res://menu/game.tscn").instantiate()
	root.add_child(page)
	await process_frame
	var settings: Node = page.get_node("StartMenu")._settings
	page.get_node("StartMenu")._open_settings()
	settings._show_voice()
	settings._voice._test.button_pressed = true
	_check("trying the microphone", page.online.voice.is_testing)
	page.online.voice.say(_speech(0.5, 0.1), RATE)
	_check("plays the player's own voice", page.online.voice._echo.waiting_frames() > 0 and page.online.voice.voices.is_empty())
	settings._voice.close()
	_check("until the page is closed", not page.online.voice.is_testing and settings.visible)
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _speech(seconds: float, loud: float, rate := RATE) -> PackedVector2Array:
	var frames := PackedVector2Array()
	for i in int(seconds * rate):
		_time += 1.0 / rate
		var sample := loud * (sin(_time * TAU * 170.0) + 0.5 * sin(_time * TAU * 900.0)) * (0.75 + 0.25 * sin(_time * 20.0))
		frames.append(Vector2(sample, sample))
	return frames


func _noise(seconds: float, loud: float) -> PackedVector2Array:
	var frames := PackedVector2Array()
	for i in int(seconds * RATE):
		frames.append(Vector2.ONE * randf_range(-loud, loud))
	return frames


func _check(what: String, is_good: bool, detail := "") -> void:
	if not is_good:
		_failures += 1
	print("  ok   " if is_good else "  FAIL ", what, "  ", detail)
