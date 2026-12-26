class_name MineBelt
extends Node3D
## A conveyor belt set into one lane of the road. It carries along whatever
## stands or drives on it, for better or worse.

const HEIGHT := 0.035
const STEP := 2.0

@export var road: TrackRoad
@export var from := 0.0
@export var to := 0.0
@export var side := 0.0
@export var half_width := 2.4
## Metres per second along the road. Below 0 runs against the traffic.
@export var speed := 8.0
@export var material: ShaderMaterial


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili((to - from) / STEP)
	for i in count:
		var near := lerpf(from, to, float(i) / count)
		var far := lerpf(from, to, float(i + 1) / count)
		var corners := [[near, -1.0], [far, -1.0], [far, 1.0], [near, -1.0], [far, 1.0], [near, 1.0]]
		for corner: Array in corners:
			var place := road.place_on(corner[0], side + corner[1] * half_width, HEIGHT)
			tool.set_normal(place.basis.y)
			tool.set_uv(Vector2((corner[1] + 1.0) * half_width, corner[0]))
			tool.add_vertex(to_local(place.origin))
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	if speed < 0.0:
		for i in ceili((to - from) / 8.0):
			road.nuisances.append(Vector3(from + i * 8.0, side, half_width * 0.6))


func holds(point: Vector3) -> bool:
	var distance := road.distance_along(point)
	if distance < from or distance > to:
		return false
	var local := road.place_on(distance).affine_inverse() * point
	return absf(local.x - side) < half_width and local.y > -0.5 and local.y < 2.0


## Every PC moves what it runs itself.
func _physics_process(delta: float) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not kart.is_puppet and kart.wheels_on_ground > 1 and holds(kart.global_position):
			kart.shift(_way(kart.global_position) * speed * delta, Quaternion.IDENTITY, Vector3.ZERO)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and not dummy.is_puppet and dummy.state == Dummy.State.ON_FOOT and holds(dummy.global_position):
			dummy.global_position += _way(dummy.global_position) * speed * 0.5 * delta


func _way(point: Vector3) -> Vector3:
	return -road.place_on(road.distance_along(point)).basis.z
