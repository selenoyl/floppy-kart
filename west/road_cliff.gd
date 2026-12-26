class_name RoadCliff
extends StaticBody3D
## The rock a climbing road stands on. Follows the road and gets wider towards
## the ground.

const STEP := 6.0
const LAYERS := 5
## Just under the road, and a bit wider than it.
const UNDER := 0.56
const SHOULDER := 0.7
const FLARE := 0.26

@export var road: TrackRoad
@export var from := 0.0
@export var to := 0.0
@export var bottom := -0.6
@export var rough := 1.8
@export var number := 1
@export var material: Material


func _ready() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var count := maxi(roundi((to - from) / STEP), 1)
	# For each slice: down the left side, then down the right side.
	var slices: Array[PackedVector3Array] = []
	for i in count + 1:
		var place := road.place_on(lerpf(from, to, float(i) / count))
		var out := place.basis.x.slide(Vector3.UP).normalized()
		var top := place.origin.y - UNDER
		var points := PackedVector3Array()
		for side: float in [-1.0, 1.0]:
			for layer in LAYERS + 1:
				var share := float(layer) / LAYERS
				var wide := road.edge + SHOULDER + (top - bottom) * FLARE * share
				if layer > 0:
					wide += luck.randf_range(0.0, rough)
				var at := place.origin + out * side * wide
				at.y = lerpf(top, bottom, share)
				points.append(at)
		slices.append(points)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var near := slices[i]
		var far := slices[i + 1]
		var right := (near[LAYERS + 1] - near[0]).normalized()
		RockPile.add_square(tool, near[0], far[0], far[LAYERS + 1], near[LAYERS + 1], Vector3.UP)
		for side in 2:
			for layer in LAYERS:
				var a := side * (LAYERS + 1) + layer
				RockPile.add_square(tool, near[a], far[a], far[a + 1], near[a + 1], right * (side * 2.0 - 1.0))
	for end in 2:
		var points := slices[count * end]
		var way := road.place_on(lerpf(from, to, end)).basis.z * (1.0 - end * 2.0)
		for layer in LAYERS:
			RockPile.add_square(tool, points[layer], points[LAYERS + 1 + layer], points[LAYERS + 2 + layer], points[layer + 1], way)
	RockPile.finish(self, tool, material)
