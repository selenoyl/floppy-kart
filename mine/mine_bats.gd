class_name MineBats
extends MultiMeshInstance3D
## Bats that hang from the ceiling until somebody drives up, and then all leave
## at once, past everyone's ears. They hurt nobody, so every PC has its own.

const COUNT := 34
const NOTICED := 46.0
const SECONDS := 5.0
const REST_SECONDS := 9.0
const SPEED := 17.0

## Which way they fly, and how far down from the ceiling the road is.
@export var way := Vector3.FORWARD
@export var drop := 7.0

var _time := INF
var _hangs: Array[Vector3] = []

@onready var _level: Level = owner


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(position)
	var bats := MultiMesh.new()
	bats.transform_format = MultiMesh.TRANSFORM_3D
	bats.use_custom_data = true
	bats.mesh = _bat()
	bats.instance_count = COUNT
	bats.custom_aabb = AABB(Vector3(-90.0, -40.0, -90.0), Vector3(180.0, 80.0, 180.0))
	multimesh = bats
	for i in COUNT:
		_hangs.append(Vector3(luck.randf_range(-6.0, 6.0), luck.randf_range(-0.6, 0.6), luck.randf_range(-6.0, 6.0)))
	_hang()


## Two wings and a bit in between. The shader does the flapping.
func _bat() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for corner: Vector3 in [
			Vector3(0.0, 0.0, -0.22), Vector3(side * 0.42, 0.0, -0.32), Vector3(side * 0.1, 0.0, 0.2),
			Vector3(side * 0.42, 0.0, -0.32), Vector3(side * 0.85, 0.0, 0.05), Vector3(side * 0.1, 0.0, 0.2),
			Vector3(0.0, 0.12, -0.25), Vector3(side * 0.12, 0.0, 0.0), Vector3(0.0, 0.0, 0.3),
		]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner)
	return tool.commit()


func _hang() -> void:
	for i in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * 0.8), _hangs[i]))
		multimesh.set_instance_custom_data(i, Color(i * 0.37, 0.0, 0.0))


func _process(delta: float) -> void:
	if _time > SECONDS + REST_SECONDS:
		var camera := get_viewport().get_camera_3d()
		if camera and camera.global_position.distance_to(global_position) < NOTICED:
			_time = 0.0
			$Squeak.play()
		return
	_time += delta
	if _time > SECONDS:
		if _time - delta <= SECONDS:
			_hang()
		return
	for i in COUNT:
		var since := maxf(_time - i * 0.022, 0.0)
		var swing := Vector3(sin(since * 3.1 + i) * 2.4, sin(since * 4.3 + i * 2.0) * 1.3, cos(since * 2.7 + i) * 2.0) * minf(since, 1.0)
		# Down over the road first, then up and away.
		var height := -drop * smoothstep(0.0, 0.8, since) + (drop + 6.0) * smoothstep(1.8, 4.6, since)
		var at := _hangs[i] + way * SPEED * since + Vector3.UP * height + swing
		var size := 1.0 - smoothstep(SECONDS - 1.0, SECONDS - 0.2, _time)
		multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(way).scaled(Vector3.ONE * maxf(size, 0.01)), at))
		multimesh.set_instance_custom_data(i, Color(i * 0.37, minf(since * 4.0, 1.0), 0.0))
