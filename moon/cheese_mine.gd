class_name CheeseMine
extends StaticBody3D
## A block of cheese as big as a hill, with the road dug through it.

const STEP := 5.0
## How far from the middle of the road the walls inside are.
const WALL := 11.3
## From the sidewalk to the wall, just under the top of the kerb.
const LEDGE := 10.4
## Half of the hole from the ledge up, and half of the block from its foot up.
const INSIDE: Array[Vector2] = [Vector2(WALL, 3.6), Vector2(9.9, 6.4), Vector2(6.4, 8.9), Vector2(0.0, 9.9)]
const OUTSIDE: Array[Vector2] = [Vector2(25.0, -9.0), Vector2(24.0, 1.4), Vector2(23.0, 9.6), Vector2(20.5, 13.4), Vector2(0.0, 14.6)]
## Which corner outside goes with each inside, for the ends.
const PARTNERS: Array[int] = [0, 0, 1, 2, 3, 3, 4]

@export var road: TrackRoad
@export var from := 0.0
@export var to := 0.0
@export var material: Material


func _ready() -> void:
	var high := road.kerb_height - 0.02
	var inside: Array[Vector2] = [Vector2(LEDGE, -1.4), Vector2(LEDGE, high), Vector2(WALL, high)]
	inside.append_array(INSIDE)
	var foot: Array[Vector2] = [inside[0], OUTSIDE[0]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := roundi((to - from) / STEP)
	for i in count:
		var near := road.place_on(lerpf(from, to, float(i) / count))
		var far := road.place_on(lerpf(from, to, float(i + 1) / count))
		var middle := (near.origin + far.origin) / 2.0 + Vector3.UP * 3.0
		for side: float in [-1.0, 1.0]:
			for line: Array[Vector2] in [inside, OUTSIDE, foot]:
				for j in line.size() - 1:
					var a := near * Vector3(line[j].x * side, line[j].y, 0)
					var b := far * Vector3(line[j].x * side, line[j].y, 0)
					var c := far * Vector3(line[j + 1].x * side, line[j + 1].y, 0)
					var d := near * Vector3(line[j + 1].x * side, line[j + 1].y, 0)
					var in_ := middle - (a + c) / 2.0
					RockPile.add_square(tool, a, b, c, d, Vector3.DOWN if line == foot else -in_ if line == OUTSIDE else in_)
	for end: float in [from, to]:
		var place := road.place_on(end)
		var out := place.basis.z * (1.0 if end == from else -1.0)
		for side: float in [-1.0, 1.0]:
			for j in inside.size() - 1:
				var corners: Array[Vector3] = []
				for point: Vector2 in [inside[j], OUTSIDE[PARTNERS[j]], OUTSIDE[PARTNERS[j + 1]], inside[j + 1]]:
					corners.append(place * Vector3(point.x * side, point.y, 0))
				RockPile.add_square(tool, corners[0], corners[1], corners[2], corners[3], out)
	RockPile.finish(self, tool, material)
