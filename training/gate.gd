class_name TrainingGate
extends Node3D
## A door that stays shut until the player has got the hang of something. Its
## lamps turn from red to green.

const SECONDS := 1.1

@export var rises := 3.4
@export var shut: Material
@export var passed: Material

var is_open := false


func open() -> void:
	if is_open:
		return
	is_open = true
	for lamp: MeshInstance3D in $Lamps.get_children():
		lamp.material_override = passed
	for sound: AudioStreamPlayer3D in [$Bell, $Slide]:
		sound.play()
	var door: AnimatableBody3D = $Door
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD).tween_property(door, "position:y", door.position.y + rises, SECONDS)


## The door moves and the lamps change. See Welder.
func loose_parts() -> Array[Node3D]:
	return [$Door, $Lamps]
