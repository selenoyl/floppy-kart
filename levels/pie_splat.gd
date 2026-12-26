class_name PieSplat
extends Control
## Cream all over the screen, which slides off again.

const BLOBS := 17
const SLIDE_SECONDS := 5.0
const CREAM := Color(1.0, 0.97, 0.88)
const SHADE := Color(0.93, 0.84, 0.68)

var is_on := false:
	set(value):
		if value and not is_on:
			_splat()
		is_on = value

var _age := INF
var _blobs: Array[Vector3] = []


func _splat() -> void:
	_age = 0.0
	_blobs.clear()
	# One big one in the way of everything, and the rest around it.
	_blobs.append(Vector3(0.5, 0.4, 0.19))
	for i in BLOBS:
		var way := Vector2.from_angle(TAU * i / BLOBS + randf_range(-0.2, 0.2)) * randf_range(0.16, 0.42)
		_blobs.append(Vector3(0.5 + way.x, 0.45 + way.y, randf_range(0.05, 0.13)))


func _process(delta: float) -> void:
	if not is_on:
		# Wiped off early, by a crash or a new race.
		_age += delta * 4.0
	_age += delta
	visible = _age < SLIDE_SECONDS
	if visible:
		queue_redraw()


func _draw() -> void:
	var share := _age / SLIDE_SECONDS
	for layer in 2:
		for blob in _blobs:
			var slide := pow(share, 1.7) * (0.5 + 2.4 * blob.z) * 1.6
			var radius := blob.z * size.y * minf(_age * 14.0, 1.0) * (1.0 - 0.45 * share)
			var at := Vector2(blob.x * size.x, (blob.y + slide) * size.y)
			var colour := SHADE if layer == 0 else CREAM
			colour.a = 1.0 - smoothstep(0.75, 1.0, share)
			if layer == 0:
				at.y += radius * 0.1
			draw_circle(at, radius, colour)
			# The smear it leaves on the way down.
			var top := (blob.y + slide * 0.35) * size.y
			draw_rect(Rect2(at.x - radius * 0.45, top, radius * 0.9, at.y - top), colour)
			draw_circle(Vector2(at.x, top), radius * 0.45, colour)
