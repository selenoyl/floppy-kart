extends StaticBody3D
## The inside of a hole through the rock, dug along the road.

const STEP := 5.0
const ROUGH := 0.7
## Half of the shape it was dug in, from the foot of the wall to the top.
const SHAPE: Array[Vector2] = [Vector2(11.4, -1.2), Vector2(11.6, 2.4), Vector2(11.0, 5.0), Vector2(7.6, 8.4), Vector2(3.0, 9.6)]

@export var road: TrackRoad
@export var from := 0.0
@export var to := 0.0
@export var material: Material


func _ready() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var line: Array[Vector2] = []
	for point in SHAPE:
		line.append(Vector2(-point.x, point.y))
	for i in range(SHAPE.size() - 1, -1, -1):
		line.append(SHAPE[i])
	var count := roundi((to - from) / STEP)
	var rings: Array[PackedVector3Array] = []
	for i in count + 1:
		var place := road.place_on(lerpf(from, to, float(i) / count))
		var ring := PackedVector3Array()
		for point in line:
			# Only ever outwards, away from the karts.
			var more := 1.0 + luck.randf() * ROUGH / 10.0 if i > 0 and i < count else 1.0
			ring.append(place * Vector3(point.x * more, point.y * more, 0.0))
		rings.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var middle := road.place_on(lerpf(from, to, (i + 0.5) / count), 0.0, 3.0).origin
		for j in line.size() - 1:
			var here := (rings[i][j] + rings[i + 1][j + 1]) / 2.0
			RockPile.add_square(tool, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], middle - here)
	RockPile.finish(self, tool, material)
