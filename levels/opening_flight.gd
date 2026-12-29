class_name OpeningFlight
extends Camera3D
## Shows off a level without a race when it opens: a few flights past the best
## of it, once round the player's kart, and then on to the camera behind it.
## Everyone sees their own, and can skip it.

signal landed

## Round the kart, at the end.
const GRID_SECONDS := 2.9
const BACK_SECONDS := 0.9
const TITLE_SECONDS := 4.6
## Nobody should skip it with the same press that picked the map.
const SKIP_FROM := 0.3
const FASTEST := 1.0 / 20.0
const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const THEME := preload("res://menu/theme.tres")
const OUTLINE := Color(0.04, 0.045, 0.06, 0.85)

var level: Level
## Each has the seconds it takes, the places it goes through, and what it looks
## at on the way there.
var flights: Array = []
var title := ""
var subtitle := ""
## Until the camera behind the player takes over. The player has to wait.
var is_flying := true

var _time := 0.0
var _back := 0.0
var _from := Transform3D.IDENTITY
var _bars := 1.0
var _layer := CanvasLayer.new()
var _bar_top := ColorRect.new()
var _bar_bottom := ColorRect.new()
var _title := Control.new()

@onready var _behind_player: FollowCamera = level.get_node("FollowCamera")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = RaceCamera.FOV
	far = _behind_player.far
	_build_signs()
	level.get_node("HUD").hide()
	_film()
	make_current()


func seconds() -> float:
	var sum := GRID_SECONDS
	for flight: Array in flights:
		sum += flight[0]
	return sum


## Where the camera is at that time during the flights, and what it looks at.
func place_at(time: float) -> Array[Vector3]:
	for flight: Array in flights:
		if time < flight[0]:
			return [_along(flight[1], time / flight[0]), _along(flight[2], time / flight[0])]
		time -= flight[0]
	return _round_kart(clampf(time / GRID_SECONDS, 0.0, 1.0))


func skip() -> void:
	if is_flying:
		_time = seconds()


func _unhandled_input(event: InputEvent) -> void:
	if not is_flying or is_waiting() or _time < SKIP_FROM:
		return
	if event.is_action_pressed("start_race") or event.is_action_pressed("jump"):
		skip()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if WarmUp.is_looking:
		return
	if is_flying:
		if not current:
			make_current()
		if not is_waiting():
			# A long frame just after loading shouldn't cost a piece of it.
			_time += minf(delta, FASTEST)
		_film()
		if _time >= seconds():
			_land()
	else:
		_go_back(delta)
	_show_signs(delta)


## Behind the loading screen, also for the others.
func is_waiting() -> bool:
	return LoadingScreen.is_open() or level.online != null and not level.online.is_everyone_in


func _film() -> void:
	var place := place_at(_time)
	look_at_from_position(place[0], place[1])


## Smoothly through all of them.
func _along(places: Array, share: float) -> Vector3:
	var along := clampf(share, 0.0, 1.0) * (places.size() - 1)
	var i := mini(int(along), places.size() - 2)
	var from: Vector3 = places[i]
	var to: Vector3 = places[i + 1]
	var before: Vector3 = places[i - 1] if i > 0 else from * 2.0 - to
	var after: Vector3 = places[i + 2] if i + 2 < places.size() else to * 2.0 - from
	return from.cubic_interpolate(to, before, after, along - i)


## From in front of it to behind it.
func _round_kart(share: float) -> Array[Vector3]:
	var player := level.player
	var turn := smoothstep(0.0, 1.0, share)
	var focus: Vector3 = player.kart.get_global_transform_interpolated().origin + Vector3.UP * 0.4 if player.kart else player.torso.get_global_transform_interpolated().origin
	var way := Basis(Vector3.UP, player.global_rotation.y + (1.0 - turn) * PI * 0.85)
	return [focus + way * Vector3(0, lerpf(1.4, 2.6, turn), lerpf(7.5, 5.5, turn)), focus + way * Vector3(0, 0.4, -2.0 * turn)]


func _land() -> void:
	is_flying = false
	_behind_player.snap()
	_from = global_transform
	# From far away, a glide would go through everything.
	_back = 0.0 if _from.origin.distance_to(level.player.global_position) < 20.0 else 1.0
	level.get_node("HUD").show()
	landed.emit()


func _go_back(delta: float) -> void:
	_back = minf(_back + delta / BACK_SECONDS, 1.0)
	var share := smoothstep(0.0, 1.0, _back)
	if current:
		global_transform = _from.interpolate_with(_behind_player.global_transform, share)
		fov = lerpf(RaceCamera.FOV, _behind_player.fov, share)
		if _back >= 1.0:
			_behind_player.make_current()
	if _back >= 1.0 and _bars <= 0.0:
		queue_free()


#region Signs

func _build_signs() -> void:
	_layer.layer = 1
	add_child(_layer)
	for bar: ColorRect in [_bar_top, _bar_bottom]:
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(bar)
	_bar_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_title)
	# The same places and sizes as before a race.
	_add_line(title, 84, Color(1.0, 0.82, 0.2), Rect2(48, -220, 852, 90))
	_add_line(subtitle, 32, Color.WHITE, Rect2(52, -134, 848, 40))
	_show_signs(0.0)


func _add_line(text: String, size: int, color: Color, place: Rect2) -> void:
	var line := Label.new()
	line.text = text
	line.theme = THEME
	line.add_theme_font_override("font", LILITA)
	line.add_theme_font_size_override("font_size", size)
	line.add_theme_color_override("font_color", color)
	line.add_theme_color_override("font_outline_color", OUTLINE)
	line.add_theme_constant_override("outline_size", 14)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = place.position
	line.size = place.size
	_title.add_child(line)


func _show_signs(delta: float) -> void:
	_bars = move_toward(_bars, float(is_flying), delta * 3.0)
	var height := smoothstep(0.0, 1.0, _bars) * RaceText.BAR_HEIGHT
	_bar_top.offset_bottom = height
	_bar_bottom.offset_top = -height
	_title.visible = is_flying and _time < TITLE_SECONDS
	_title.modulate.a = smoothstep(0.0, 0.4, _time) * (1.0 - smoothstep(TITLE_SECONDS - 0.6, TITLE_SECONDS, _time))
	_title.position.x = lerpf(-60.0, 0.0, smoothstep(0.0, 0.9, _time))

#endregion
