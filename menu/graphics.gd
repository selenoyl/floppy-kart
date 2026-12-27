class_name Graphics
extends Node
## How nicely everything is drawn. Left on Auto it starts from what kind of
## graphics card there is, and takes it down a step when races don't run
## smoothly on this PC. Changing that makes the graphics card prepare everything
## anew, so it waits for the next loading screen unless it is really bad.

enum Choice { AUTO, LOW, MEDIUM, HIGH }

const CHOICES: Array[String] = ["Auto", "Low", "Medium", "High"]
const LOWEST := 0
const LOW := 1
const MEDIUM := 2
const HIGH := 3
## The world is never drawn with more lines than this. Text and buttons always
## get every pixel of the screen.
const MOST_LINES: Array[float] = [540.0, 720.0, 1080.0, 1440.0]
const MSAA: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X]
const SHADOW_REACH: Array[float] = [0.0, 40.0, 60.0, 80.0]
const SHADOW_SIZE: Array[int] = [1024, 2048, 2048, 4096]
## Part of a processor, or a stand-in for a real card.
const WEAK_CARDS: Array[String] = ["intel", "radeon(tm) graphics", "radeon graphics", "vega", "llvmpipe", "swiftshader", "basic render"]
const STRONG_AFTER_ALL := "arc(tm) a"

const SMOOTH := 54.0
const WINDOW := 4.0
## New places need a moment to settle.
const WAIT := 12.0
## A step down that gains less than this wasn't worth it.
const WORTH := 0.95
## Too slow to put up with until the next loading screen.
const AWFUL := 1.0 / 22.0
## Slower than this is loading, not drawing.
const HITCH := 0.25

## Which step Auto is at on this PC, or -1 if it has never run.
static var auto_step := -1
## Going below this has been tried on this PC, and made no difference.
static var auto_floor := LOWEST

var _wait := WAIT
var _time := 0.0
var _frames := 0
var _place := ""
## What a frame took in each place, and at which step that was.
var _known := {}
var _is_settled := false
var _label := Label.new()
var _layer := CanvasLayer.new()
var _shown_for := 0.0
var _shown_frames := 0
var _longest := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(func() -> void: apply(get_tree()))
	_layer.layer = 90
	add_child(_layer)
	_layer.add_child(_label)
	_label.position = Vector2(10, 6)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_constant_override("outline_size", 6)
	_layer.hide()


static func step() -> int:
	if Settings.graphics != Choice.AUTO:
		return [MEDIUM, LOW, MEDIUM, HIGH][Settings.graphics]
	if auto_step < 0:
		auto_step = MEDIUM if is_weak(RenderingServer.get_video_adapter_name()) else HIGH
	return auto_step


static func is_weak(card: String) -> bool:
	card = card.to_lower()
	return STRONG_AFTER_ALL not in card and WEAK_CARDS.any(func(name: String) -> bool: return name in card)


static func apply(tree: SceneTree) -> void:
	var now := step()
	var root := tree.root
	root.scaling_3d_scale = clampf(MOST_LINES[now] / maxf(root.size.y, 1.0), 0.25, 1.0)
	root.msaa_3d = MSAA[now]
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[now], true)
	for light: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		if not light.has_meta("shadow_reach"):
			light.set_meta("shadow_reach", light.directional_shadow_max_distance if light.shadow_enabled else 0.0)
		var reach := minf(light.get_meta("shadow_reach"), SHADOW_REACH[now])
		light.shadow_enabled = reach > 0.0
		light.directional_shadow_max_distance = maxf(reach, 1.0)
		if now <= LOW:
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	tree.call_group("fancy", "set_visible", now > LOW)
	for world: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
		if not world.has_meta("glows"):
			world.set_meta("glows", world.environment.glow_enabled)
		world.environment.glow_enabled = world.get_meta("glows") and now > LOW


## Somewhere else, so whatever was slow there may not be here.
func start_over(place := "") -> void:
	_place = place
	_wait = WAIT
	_is_settled = false
	_time = 0.0
	_frames = 0


func _process(delta: float) -> void:
	_show_speed(delta)
	if Settings.graphics != Choice.AUTO or _is_settled or DisplayServer.get_name() == "headless":
		return
	if get_tree().paused or not RenderingServer.render_loop_enabled or Engine.max_fps > 0 or delta > HITCH:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	_time += delta
	_frames += 1
	if _time < WINDOW:
		return
	var took := _time / _frames
	_time = 0.0
	_frames = 0
	# One look at each place is enough.
	_is_settled = true
	var last: Array = _known.get(_place, [])
	_known[_place] = [step(), took]
	if last and last[0] > step() and took > last[1] * WORTH:
		# That made no difference here, so it is something else that takes the time.
		auto_floor = last[0]
		_change(last[0] - step(), false)
	elif took > 1.0 / SMOOTH and step() > auto_floor:
		_change(-1, took > AWFUL)
		if took > AWFUL:
			_is_settled = false
			_wait = 1.0


## Shows at the next loading screen, or at once.
func _change(by: int, now: bool) -> void:
	auto_step = clampi(auto_step + by, auto_floor, HIGH)
	if now:
		apply(get_tree())
	Settings.save()


func _show_speed(delta: float) -> void:
	_layer.visible = Settings.shows_fps
	if not Settings.shows_fps:
		return
	_shown_for += delta
	_shown_frames += 1
	_longest = maxf(_longest, delta)
	if _shown_for < 0.5:
		return
	_label.text = "%d fps, slowest frame %d ms, graphics %s, %d draws" % [roundi(_shown_frames / _shown_for), roundi(_longest * 1000.0),
			["lowest", "low", "medium", "high"][step()], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	_shown_for = 0.0
	_shown_frames = 0
	_longest = 0.0
