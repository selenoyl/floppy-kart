class_name ViewArms
extends Node3D
## The arms of whoever looks out of their own eyes. Their body is out of sight
## then, or they would look into their own neck. These run from the hands to
## below the view, so that no shoulder ever shows.

const SIDES: Array[String] = ["L", "R"]
## Where the arms come from, as the eyes see it: just behind them and below, so
## that each arm leaves through the bottom of the view.
const FROM := {"L": Vector3(-0.3, -0.42, 0.1), "R": Vector3(0.3, -0.42, 0.1)}
## The middle of the hand on the forearm.
const HAND := 0.14
## How much longer than a real one, to always reach.
const LONGER := 1.2
## Hands closer than this, or behind the eyes, are out of sight. Their arms would
## come from the wrong side.
const CLOSEST := 0.1

var _dummy: Dummy
var _arms := {}
## The forearm each one was made of.
var _made_of := {}


func _init(dummy: Dummy) -> void:
	_dummy = dummy
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for side in SIDES:
		var arm := MeshInstance3D.new()
		arm.name = "Arm" + side
		# The shadow is that of the whole body.
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.visible = false
		add_child(arm)
		_arms[side] = arm


## Puts the hands there. One that isn't in the dictionary is out of sight.
func reach(eye: Transform3D, hands: Dictionary) -> void:
	for side in SIDES:
		var arm: MeshInstance3D = _arms[side]
		arm.visible = side in hands and not _dummy.lost & (Dummy.ARM_L if side == "L" else Dummy.ARM_R) and (hands[side] - eye.origin).dot(-eye.basis.z) > CLOSEST
		if not arm.visible:
			continue
		var forearm: Mesh = _dummy.get_node("Parts/Forearm%s/%s" % [side, DummySkin.NODE]).mesh
		if _made_of.get(side) != forearm:
			_made_of[side] = forearm
			arm.mesh = _stretched(forearm)
		var hand: Vector3 = hands[side]
		var up := hand.direction_to(eye * (FROM[side] as Vector3))
		var across := up.cross(eye.basis.z).normalized()
		arm.global_transform = Transform3D(Basis(across, up, across.cross(up)), hand + up * HAND)


func arm(side: String) -> MeshInstance3D:
	return _arms[side]


## The same forearm, sleeve and all, with everything above its middle further up.
static func _stretched(forearm: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if forearm.get_surface_count() == 0:
		return mesh
	var arrays := forearm.surface_get_arrays(0)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in spots.size():
		if spots[i].y > 0.02:
			spots[i].y += LONGER
	arrays[Mesh.ARRAY_VERTEX] = spots
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, forearm.surface_get_material(0))
	return mesh
