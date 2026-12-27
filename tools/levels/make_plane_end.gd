extends SceneTree
## Makes the wall that closes an end of the cargo plane, round with a square doorway. Run:
## godot --headless --path . -s tools/levels/make_plane_end.gd

const RADIUS := 5.0
const SIDES := 56
## The doorway, measured from the middle of the hull.
const DOORWAY := Rect2(-3.8, -3.6, 7.6, 5.95)


func _initialize() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var angles: Array[float] = []
	for i in SIDES:
		angles.append(TAU * i / SIDES)
	# The corners of the doorway need a cut of their own.
	for corner: Vector2 in [DOORWAY.position, DOORWAY.end, Vector2(DOORWAY.position.x, DOORWAY.end.y), Vector2(DOORWAY.end.x, DOORWAY.position.y)]:
		angles.append(fposmod(corner.angle(), TAU))
	angles.sort()
	for i in angles.size():
		var a := Vector2.from_angle(angles[i])
		var b := Vector2.from_angle(angles[(i + 1) % angles.size()])
		var inner_a := a * minf(_to_doorway(a), RADIUS)
		var inner_b := b * minf(_to_doorway(b), RADIUS)
		for corner: Vector2 in [inner_a, b * RADIUS, a * RADIUS, inner_a, inner_b, b * RADIUS]:
			tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
	print("saved ", ResourceSaver.save(tool.commit(), "res://army/plane_end.res"))
	quit()


func _to_doorway(way: Vector2) -> float:
	var across := INF if is_zero_approx(way.x) else (DOORWAY.end.x if way.x > 0.0 else DOORWAY.position.x) / way.x
	var along := INF if is_zero_approx(way.y) else (DOORWAY.end.y if way.y > 0.0 else DOORWAY.position.y) / way.y
	return minf(across, along)
