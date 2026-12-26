extends Node3D
## A bang, a peck, a bonk, a punch, a plunger landing or bubble wrap popping. Removes
## itself.

const SOUNDS: Array[AudioStream] = [
	preload("res://sounds/bang.wav"), null, preload("res://sounds/honk.wav"), preload("res://sounds/plunk.wav"),
	preload("res://sounds/pop.wav"), preload("res://sounds/bonk.wav"), preload("res://sounds/clang.wav"),
	preload("res://sounds/jab.wav"), preload("res://sounds/haymaker.wav"),
]
const BONKS: Array[String] = ["BONK!", "BOING!", "THWACK!", "OOF!", "FWUMP!", "SPROING!"]
const JABS: Array[String] = ["BIFF!", "BAP!", "BOP!"]
const HAYMAKERS: Array[String] = ["POW!", "KAPOW!", "WALLOP!", "GOODNIGHT!"]


func show_event(what: Items.Event) -> void:
	$Sound.stream = SOUNDS[what]
	$Sound.pitch_scale = randf_range(0.92, 1.1)
	$Sound.volume_db = 4.0 if what == Items.Event.BANG else -4.0
	$Sound.play()
	if what == Items.Event.BANG:
		$Foam.emitting = true
		$Cans.emitting = true
		$Flash.show()
		var tween := create_tween()
		tween.tween_property($Flash, "scale", Vector3.ONE * 4.0, 0.09).from(Vector3.ONE * 0.5)
		tween.tween_property($Flash, "scale", Vector3.ZERO, 0.12)
		tween.tween_callback($Flash.hide)
	elif what == Items.Event.PECK:
		$Feathers.emitting = true
	elif what == Items.Event.BONK:
		_show_word(BONKS.pick_random())
	elif what == Items.Event.UNMOVED:
		_show_word("SHE'S FINE")
	elif what == Items.Event.JAB:
		_show_word(JABS.pick_random())
	elif what == Items.Event.HAYMAKER:
		_show_word(HAYMAKERS.pick_random())
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)


## A comic book word that pops up and floats off.
func _show_word(word: String) -> void:
	$Word.text = word
	# Off to one side, so two at once can both be read.
	$Word.position = Vector3(randf_range(-1.2, 1.2), 0.3, 0.0)
	$Word.show()
	$Word.modulate = Color.from_hsv(randf_range(0.04, 0.15), 0.85, 1.0)
	var tween := create_tween()
	tween.tween_property($Word, "scale", Vector3.ONE, 0.16).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property($Word, "position:y", 1.6, 1.0).set_ease(Tween.EASE_OUT)
	tween.tween_property($Word, "scale", Vector3.ONE * 0.01, 0.15)
	tween.tween_callback($Word.hide)
