class_name ItemCrate
extends Node3D
## Gives an item to whoever touches it, then comes back after a while.

const SECONDS_AWAY := 6.0

var is_here := true:
	set(value):
		if is_here and not value and is_inside_tree():
			$Burst.restart()
			$Burst.emitting = true
			$Pop.play()
		is_here = value
		$Box.visible = value

var away_left := 0.0


func _process(delta: float) -> void:
	$Box.rotate_y(delta * 1.2)
	$Box.position.y = 0.95 + 0.12 * sin(Time.get_ticks_msec() / 400.0 + global_position.x)
