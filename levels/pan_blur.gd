class_name PanBlur
extends CanvasLayer
## The slightest motion blur while the view turns, which makes the steps between
## two pictures less visible. Hidden while the view is still, so that it costs
## nothing then.

## How much of what moved since the last picture is smeared.
const SHARE := 0.4
## Parts of the screen. Below the first it can't be seen, and above the last the
## view jumped rather than turned.
const LEAST := 0.0012
const MOST := 0.022
const JUMP := 0.3

var _rect := ColorRect.new()
var _paint := ShaderMaterial.new()
var _was := Vector3.FORWARD


func _init() -> void:
	name = "PanBlur"
	# Above the world, below everything that is written on the screen.
	layer = 0
	_paint.shader = preload("res://levels/pan_blur.gdshader")
	_rect.material = _paint
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.hide()
	add_child(_rect)


## Call with the view of this picture, once it is known.
func follow(view: Basis, fov: float, aspect: float) -> void:
	var was := _was * view
	_was = -view.z
	_rect.hide()
	if not Settings.motion_blur or Graphics.step() < Graphics.MEDIUM or was.z > -0.1:
		return
	var high := 2.0 * tan(deg_to_rad(fov) / 2.0)
	var moved := Vector2(was.x / (high * aspect), was.y / high) / -was.z
	if moved.length() < LEAST or moved.length() > JUMP:
		return
	_paint.set_shader_parameter("smear", (moved * SHARE).limit_length(MOST))
	_rect.show()
