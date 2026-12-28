class_name FloatyTrack
extends RaceTrack
## A race where things weigh less than they should.

## What everything here falls with. Malfunctions change it, on every PC alike.
var gravity := _usual_gravity()


func _usual_gravity() -> float:
	return ProjectSettings.get_setting("physics/3d/default_gravity")


func _enter_tree() -> void:
	super()
	_pull()


## The space is shared with whichever level comes next, so it has to be as it was.
func _exit_tree() -> void:
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, ProjectSettings.get_setting("physics/3d/default_gravity"))


func _physics_process(delta: float) -> void:
	_pull()
	super(delta)


## Every step, because the level before this one may only close after this one opens.
func _pull() -> void:
	var space := get_world_3d().space
	if PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY) != gravity:
		PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, gravity)
