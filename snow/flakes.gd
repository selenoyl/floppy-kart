class_name Flakes
extends MeshInstance3D
## Snow that falls around the camera, all in one mesh that the graphics card
## moves. None of it falls under a roof.

const COUNT := 520
const ROOF := 14.0
const SECONDS_BETWEEN_LOOKS := 0.2
const STOPS_IN := 0.5

var _wait := 0.0
var _is_outside := true
var _share := 1.0


func _init() -> void:
	name = "Flakes"
	var luck := RandomNumberGenerator.new()
	luck.seed = 24
	var spots := PackedVector3Array()
	var corners := PackedVector2Array()
	var starts := PackedFloat32Array()
	var order := PackedInt32Array()
	for i in COUNT:
		var start := [luck.randf(), luck.randf(), luck.randf(), luck.randf()]
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			spots.append(Vector3.ZERO)
			corners.append(corner)
			starts.append_array(start)
		order.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_CUSTOM0] = starts
	arrays[Mesh.ARRAY_INDEX] = order
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# It is wherever the camera is.
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://snow/flakes.gdshader")


func _physics_process(delta: float) -> void:
	_wait -= delta
	var camera := get_viewport().get_camera_3d()
	if camera and _wait <= 0.0:
		_wait = SECONDS_BETWEEN_LOOKS
		var at := camera.global_position
		_is_outside = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * ROOF, Dummy.WORLD)).is_empty()
	var share := move_toward(_share, 1.0 if _is_outside else 0.0, delta / STOPS_IN)
	if share != _share:
		_share = share
		visible = _share > 0.0
		material_override.set_shader_parameter("share", _share)
