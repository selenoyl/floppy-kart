extends RigidBody3D
## A wheel that has come off a kart. Bounces about, then shrinks away.

const SECONDS := 7.0


func _ready() -> void:
	var tween := create_tween()
	tween.tween_interval(SECONDS)
	for part: Node3D in find_children("*", "MeshInstance3D", false, false):
		tween.parallel().tween_property(part, "scale", Vector3.ONE * 0.05, 0.4).set_delay(SECONDS)
	tween.tween_callback(queue_free)
