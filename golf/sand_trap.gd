class_name SandTrap
extends Node3D
## Sand on the road. Karts plow through it slowly, unless they are boosting.

const RINGS := 5
const SIDES := 36
const HEIGHT := 0.035
## Karts sink in a little before the edge.
const SOFT_FROM := 0.92

@export var road: TrackRoad
## Metres along the road, and to the right of its middle.
@export var along := 0.0
@export var side := 0.0
@export var half_width := 3.0
@export var half_length := 8.0
@export var material: Material

var _spot := Transform3D.IDENTITY


func _ready() -> void:
	_spot = road.place_on(along, side).affine_inverse()
	road.nuisances.append(Vector3(along, side, half_width))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS:
		for i in SIDES:
			var corners: Array[Vector2] = [_at(ring, i), _at(ring + 1, i), _at(ring + 1, i + 1), _at(ring, i + 1)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				var at := corners[corner]
				tool.set_uv(at)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(_on_road(at))
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func holds(point: Vector3) -> bool:
	var local := _spot * point
	return absf(local.y) < 1.5 and Vector2(local.x / half_width, local.z / half_length).length() < SOFT_FROM * _wobble(atan2(local.z / half_length, local.x / half_width))


## Not quite an oval.
func _wobble(angle: float) -> float:
	return 1.0 + 0.09 * sin(angle * 3.0 + along) + 0.05 * sin(angle * 5.0 + side)


func _at(ring: int, i: int) -> Vector2:
	return Vector2.from_angle(TAU * i / SIDES) * (float(ring) / RINGS)


func _on_road(at: Vector2) -> Vector3:
	var out := at * _wobble(at.angle()) if at != Vector2.ZERO else at
	# Highest halfway in, so it looks scooped.
	var share := at.length()
	var height := HEIGHT + 0.07 * sin(share * PI) * (1.0 if share < 1.0 else 0.0)
	return to_local(road.place_on(along - out.y * half_length, side + out.x * half_width, height).origin)
