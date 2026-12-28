class_name Coconuts
extends TreeAcorns
## A monkey with too many coconuts. When the volcano goes off, the same thing
## with rocks that are still burning.

const LAST := 0.5

@export var ground: BayGround
## What the volcano throws.
@export var bomb: Mesh


func new_rain(seconds: float) -> TreeAcorns:
	var rain := Coconuts.new()
	rain.road = road
	rain.ground = ground
	rain.acorn_mesh = bomb
	rain.shadow_material = shadow_material
	rain.rain_seconds = seconds
	rain.level = level
	return rain


## Rolls on over the ground, and into it before it is gone.
func _beside_road(at: Vector3, seconds: float) -> Vector3:
	var floor_ := ground.height(at.x, at.z)
	var sunk := smoothstep(0.5, 1.1, seconds) * RADIUS * 2.3
	return Vector3(at.x, maxf(at.y, floor_ + RADIUS) - sunk, at.z)
