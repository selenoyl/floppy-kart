class_name Crosshair
extends Control
## The aim of whoever holds a gun, the sniper's scope, and a mark when a shot
## hits someone.

const MARK_SECONDS := 0.22
const GAP := 7.0
const ARM := 9.0
const INK := Color(0.05, 0.05, 0.07, 0.75)
const LIGHT := Color(1.0, 0.98, 0.9, 0.95)
const HIT := Color(1.0, 0.3, 0.15)
## Of the height of the screen.
const SCOPE := 0.44

var level: Level

var _marked := 0.0
var _camera: FollowCamera


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_camera = level.player.get_node("PlayerInput").camera


func mark() -> void:
	_marked = MARK_SECONDS


func _process(delta: float) -> void:
	_marked = maxf(_marked - delta, 0.0)
	visible = _camera.is_armed() and _camera.current and not level.is_done(level.player)
	if visible:
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var is_scoped := _camera.is_scoped()
	if level.player.is_loading:
		draw_arc(middle, 24.0, 0.0, TAU, 40, INK, 7.0, true)
		draw_arc(middle, 24.0, -PI / 2.0, -PI / 2.0 + TAU * level.player.item_view.loading(), 40, LIGHT, 3.5, true)
	if is_scoped:
		_draw_scope(middle)
	elif not _camera.is_down_the_sights():
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(middle + way * (GAP - 1.5), middle + way * (GAP + ARM + 1.5), INK, 5.0)
			draw_line(middle + way * GAP, middle + way * (GAP + ARM), LIGHT, 2.5)
		draw_circle(middle, 2.6, INK)
		draw_circle(middle, 1.6, LIGHT)
	var kart := level.player.kart
	var is_gunner := Items.has_turret(level.player)
	if is_gunner:
		# Where the barrel has got to, as big ones take a while to turn.
		var point := kart.muzzle() + kart.way_of_gun() * 60.0
		if not _camera.is_position_behind(point):
			var at := _camera.unproject_position(point)
			draw_arc(at, 15.0, 0.0, TAU, 32, INK, 5.0, true)
			draw_arc(at, 15.0, 0.0, TAU, 32, LIGHT, 2.5, true)
	if is_gunner and kart.stats.gun != KartStats.Gun.CANNON and level.items.my_heat > 0.01:
		_draw_heat(middle + Vector2(0, 52), level.items.my_heat, level.items.is_my_gun_over)
	if kart and kart.stats.flies and level.player.spot == 0:
		for i in Items.BOMBS:
			var at := middle + Vector2(84.0 + i * 22.0, 0.0)
			draw_circle(at, 8.0, INK)
			if i < level.items.my_bombs:
				draw_circle(at, 5.0, Color(1.0, 0.82, 0.2))
	if _marked > 0.0:
		for way: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(middle + way * 9.0, middle + way * 20.0, INK, 7.0)
			draw_line(middle + way * 10.0, middle + way * 19.0, HIT, 3.5)


## Yellow, then red, and blinking while the gun is too hot to shoot.
func _draw_heat(at: Vector2, share: float, is_over: bool) -> void:
	var half := Vector2(62.0, 5.0)
	draw_rect(Rect2(at - half - Vector2.ONE * 3.0, half * 2.0 + Vector2.ONE * 6.0), INK)
	var color := Color(1.0, 0.82, 0.2).lerp(HIT, smoothstep(0.45, 0.9, share))
	if is_over:
		color = HIT if Time.get_ticks_msec() % 300 < 170 else LIGHT
	draw_rect(Rect2(at - half, Vector2(half.x * 2.0 * share, half.y * 2.0)), color)


func _draw_scope(middle: Vector2) -> void:
	var radius := size.y * SCOPE
	# A ring so thick that it covers the rest of the screen.
	var thick := size.length()
	draw_arc(middle, radius + thick / 2.0, 0.0, TAU, 96, Color(0.02, 0.02, 0.03), thick)
	draw_arc(middle, radius, 0.0, TAU, 96, Color(0.0, 0.0, 0.0), 8.0, true)
	draw_line(middle + Vector2.LEFT * radius, middle + Vector2.RIGHT * radius, Color(0, 0, 0, 0.8), 1.5)
	draw_line(middle + Vector2.UP * radius, middle + Vector2.DOWN * radius, Color(0, 0, 0, 0.8), 1.5)
	for i in range(1, 6):
		var along := radius * i / 6.0
		draw_line(middle + Vector2(-6, along), middle + Vector2(6, along), Color(0, 0, 0, 0.8), 1.5)
	draw_circle(middle, 2.2, HIT)
