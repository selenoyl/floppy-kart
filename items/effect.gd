extends Node3D
## A bang, a peck, a plunger landing or bubble wrap popping. Removes itself.

const SOUNDS: Array[AudioStream] = [
	preload("res://sounds/bang.wav"), null, preload("res://sounds/honk.wav"), preload("res://sounds/plunk.wav"),
	preload("res://sounds/pop.wav"),
]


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
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)
