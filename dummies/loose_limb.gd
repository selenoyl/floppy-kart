class_name LooseLimb
extends RigidBody3D
## An arm or leg that has come off. Bounces about and shrinks away. Everyone's
## own PC makes these, since nothing depends on them.

const SECONDS := 9.0
const SHRINK_SECONDS := 0.4

var _looks := Node3D.new()


## Copies how these parts of a dummy look and throws them off it.
static func throw(dummy: Dummy, parts: Array, speed: Vector3) -> void:
	var limb := LooseLimb.new()
	limb.mass = 3.0
	limb.collision_layer = 0
	limb.collision_mask = Dummy.WORLD
	limb.continuous_cd = true
	limb.physics_material_override = PhysicsMaterial.new()
	limb.physics_material_override.bounce = 0.55
	limb.add_child(limb._looks)
	var top: Node3D = dummy.get_node("Parts/" + parts[0])
	for part: String in parts:
		var from: Node3D = dummy.get_node("Parts/" + part)
		# The lower half hangs straight down from the upper one.
		var down := Vector3.DOWN * 0.28 * parts.find(part)
		for mesh in from.get_children():
			if mesh is MeshInstance3D and mesh.visible:
				var copy: MeshInstance3D = mesh.duplicate(0)
				copy.position += down
				# It may come off someone who only sees its shadow.
				copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				limb._looks.add_child(copy)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.08
	shape.shape.height = 0.6
	shape.position.y = -0.14
	limb.add_child(shape)
	dummy.get_parent().add_child(limb)
	limb.global_transform = top.global_transform.orthonormalized()
	limb.reset_physics_interpolation()
	limb.linear_velocity = speed
	limb.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 16.0


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(_looks, "scale", Vector3.ONE * 0.05, SHRINK_SECONDS).set_delay(SECONDS)
	tween.tween_callback(queue_free)
