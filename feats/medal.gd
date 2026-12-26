class_name Medal
extends Control
## A gold star on a disc, or a grey one if it has yet to be earned.

const GOLD: Array[Color] = [Color(0.69, 0.44, 0.04), Color(0.98, 0.78, 0.1), Color(1.0, 0.9, 0.5)]
const GREY: Array[Color] = [Color(0.16, 0.17, 0.2), Color(0.25, 0.27, 0.31), Color(0.36, 0.39, 0.44)]

var is_earned := false:
	set(value):
		is_earned = value
		queue_redraw()


func _draw() -> void:
	var colors := GOLD if is_earned else GREY
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	draw_circle(middle + Vector2(0, radius * 0.08), radius * 0.92, colors[0], true, -1.0, true)
	draw_circle(middle - Vector2(0, radius * 0.04), radius * 0.92, colors[1], true, -1.0, true)
	var star := PackedVector2Array()
	for i in 10:
		var far := radius * (0.66 if i % 2 == 0 else 0.29)
		star.append(middle - Vector2(0, radius * 0.02) + Vector2.UP.rotated(i * TAU / 10.0) * far)
	draw_colored_polygon(star, colors[2])
	draw_polyline(star + PackedVector2Array([star[0]]), colors[0], radius * 0.07, true)
