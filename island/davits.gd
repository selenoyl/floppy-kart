class_name Davits
extends Node3D
## The ropes the landing boats hang from beside the ships. They pay out while a
## boat is let down (see Kart.is_hanging), and wind back up without it.

## From the middle of the boat to where the ropes hold it: stern and bow.
const ENDS: Array[float] = [-2.53, 2.79]
const RIM := 1.0
const WOUND_UP := 0.7
const WINDS := 1.6

var _boats: Array[Kart] = []
## Where each hangs, facing the bow of the ship.
var _homes: Array[Transform3D] = []
var _lengths: Array[float] = []
var _ropes := MultiMesh.new()
var _blocks := MultiMesh.new()


func _init(boats: Array[Kart], homes: Array[Transform3D]) -> void:
	_boats = boats
	_homes = homes
	_lengths.resize(boats.size())
	_lengths.fill(WOUND_UP)
	var rope := CylinderMesh.new()
	rope.top_radius = 0.035
	rope.bottom_radius = 0.035
	rope.height = 1.0
	rope.radial_segments = 6
	rope.rings = 0
	var block := BoxMesh.new()
	block.size = Vector3(0.26, 0.34, 0.2)
	for part: Array in [[_ropes, rope, Color(0.16, 0.16, 0.17)], [_blocks, block, Color(0.62, 0.22, 0.18)]]:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[2]
		part[1].material = paint
		part[0].transform_format = MultiMesh.TRANSFORM_3D
		part[0].mesh = part[1]
		part[0].instance_count = boats.size() * ENDS.size()
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = part[0]
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# They are put where the boat is shown, every frame.
		shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(shown)


func _process(delta: float) -> void:
	for i in _boats.size():
		var boat := _boats[i]
		var top := boat.davit + Vector3.UP * (IslandShip.ARM_TOP - (boat.davit.y - IslandShip.DECK))
		if boat.is_hanging():
			_lengths[i] = top.y - boat.get_global_transform_interpolated().origin.y - RIM
		else:
			_lengths[i] = move_toward(_lengths[i], WOUND_UP, WINDS * delta)
		for end in ENDS.size():
			var from := top + _homes[i].basis * Vector3.FORWARD * ENDS[end]
			_ropes.set_instance_transform(i * 2 + end, Transform3D(Basis.from_scale(Vector3(1, _lengths[i], 1)), from + Vector3.DOWN * _lengths[i] / 2.0))
			_blocks.set_instance_transform(i * 2 + end, Transform3D(_homes[i].basis * Basis(Vector3.UP, PI / 2.0), from + Vector3.DOWN * _lengths[i]))
