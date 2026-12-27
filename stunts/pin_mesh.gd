extends MeshInstance3D
## A bowling pin with two red bands.

const OUTLINE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.33, 0.0), Vector2(0.42, 0.25), Vector2(0.55, 0.75), Vector2(0.5, 1.15), Vector2(0.3, 1.65), Vector2(0.22, 1.95), Vector2(0.3, 2.25), Vector2(0.3, 2.45), Vector2(0.16, 2.66), Vector2(0.0, 2.72)]
const SIDES := 16
const WHITE := Color(0.97, 0.95, 0.9)
const RED := Color(0.85, 0.1, 0.1)
## The band goes between these heights.
const BAND := Vector2(1.6, 2.0)

static var _made: Mesh


func _init() -> void:
	if _made == null:
		_made = _make()
	mesh = _made


func _make() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OUTLINE.size() - 1:
		var low := OUTLINE[i]
		var high := OUTLINE[i + 1]
		var along := high - low
		var color := RED if low.y >= BAND.x and high.y <= BAND.y else WHITE
		for side in SIDES:
			var one := TAU * side / SIDES
			var two := TAU * (side + 1) / SIDES
			var corners := [[low, one], [low, two], [high, two], [high, one]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var angle: float = corners[k][1]
				var out := Vector3(cos(angle), 0, sin(angle))
				tool.set_normal((out * along.y - Vector3.UP * along.x).normalized())
				tool.set_color(color)
				tool.add_vertex(out * corners[k][0].x + Vector3.UP * corners[k][0].y)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()
