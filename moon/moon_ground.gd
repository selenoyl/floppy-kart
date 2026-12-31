class_name MoonGround
extends BayGround
## The part of the moon that is raced on, with a crack full of melted cheese.
## What is around it is in the outskirts.

var outskirts: MoonOutskirts


func _enter_tree() -> void:
	super()
	outskirts = $Outskirts
	deepest = -900.0
	lava.shader = preload("res://moon/fondue.gdshader")


func height(x: float, z: float) -> float:
	var on_it := x >= from.x and z >= from.y and x <= from.x + (columns - 1) * step and z <= from.y + (rows - 1) * step
	return super(x, z) if on_it else outskirts.height(x, z)


func _beyond(column: int, row: int, _edge: float) -> float:
	return outskirts.height(from.x + column * step, from.y + row * step)


func _build_sea() -> void:
	pass


func _build_lava() -> void:
	pass


## The crack is round at both ends.
func lava_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var last := lava_line.size() - 1
	for i in lava_line.size():
		var near_end := minf(lava_line[i].distance_to(lava_line[0]), lava_line[i].distance_to(lava_line[last]))
		var share := clampf(near_end / lava_half, 0.0, 1.0)
		var half := lava_half * sqrt(maxf(1.0 - (1.0 - share) * (1.0 - share), 0.0004))
		for side: float in [-1.0, 1.0]:
			tool.set_uv(Vector2(side, lava_line[i].x))
			tool.add_vertex(lava_line[i] + Vector3(0, 0, half * side))
	for i in last:
		for corner: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + corner)
	return tool.commit()
