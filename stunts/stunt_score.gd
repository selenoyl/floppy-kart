class_name StuntScore
extends CanvasLayer
## Counts the player's stunts. One soon after another makes a combo, and each
## more in it multiplies the whole. Staying in the kart until it ends pays coins.

signal banked(points: int)

const COMBO_SECONDS := 2.6
const MOST_TIMES := 10
const POINTS_PER_COIN := 150.0
const MOST_COINS := 60
const LEAST_AIR := 0.9
const LEAST_WALL := 0.6
const LEAST_DRIFT := 0.8
## Drifting in circles all day gets nobody further than this.
const MOST_DRIFT := 8.0
## A drift may hop for this long.
const DRIFT_GAP := 0.3
const CHEERS_FROM := 2500
const SHOW_SECONDS := 2.6
const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const GOLD := Color(1.0, 0.8, 0.2)
const LOST := Color(1.0, 0.35, 0.3)
const POINTS := {"Big loop": 300, "Double loop": 250, "Corkscrew": 350, "Neon loop": 300, "Hoop": 250, "Trick": 100, "Strike": 800}
## Which achievement counts each.
const COUNTS := {"Big loop": "loops", "Double loop": "loops", "Corkscrew": "loops", "Neon loop": "loops", "Hoop": "hoops", "Bus jump": "bus_jumps", "Strike": "strikes"}

var level: StuntBowl
## Whose, if not the player's.
var who: Dummy
## For robots, who don't need to see any of it.
var is_silent := false
var names: Array[String] = []
var points := 0.0

var _quiet := 0.0
var _air := 0.0
var _left_at := Vector3.ZERO
var _wall := 0.0
var _drift := 0.0
var _drift_gap := 0.0
var _trick := 0
var _was_over := false
var _last_place := Vector3.ZERO
var _pins_down := 0
var _near_pins := 0.0
var _shown := 0.0
var _line := Label.new()
var _sum := Label.new()
var _box := VBoxContainer.new()


func _ready() -> void:
	layer = 2
	add_child(_box)
	for label: Label in [_sum, _line]:
		_box.add_child(label)
	_box.hide()
	if is_silent:
		return
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -96.0
	_box.add_theme_constant_override("separation", -4)
	for part: Array in [[_sum, 46, 12], [_line, 24, 8]]:
		var label: Label = part[0]
		label.add_theme_font_override("font", LILITA)
		label.add_theme_font_size_override("font_size", part[1])
		label.add_theme_color_override("font_outline_color", Color(0.07, 0.08, 0.11))
		label.add_theme_constant_override("outline_size", part[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_show_best()


static func with_commas(number: int) -> String:
	var text := str(number)
	return text if number < 1000 else "%s,%s" % [text.left(-3), text.right(3)]


func total() -> int:
	return roundi(points * clampi(names.size(), 1, MOST_TIMES) / 10.0) * 10


func add(what: String, worth: float) -> void:
	names.append(what)
	points += worth
	_quiet = 0.0
	if what in COUNTS and not is_silent:
		Feats.add(COUNTS[what])
	_write()


func _physics_process(delta: float) -> void:
	var me := who if who else level.player
	if not is_instance_valid(me):
		return
	var kart := me.kart
	if me.state != Dummy.State.DRIVING or kart == null:
		if not names.is_empty() and me.state == Dummy.State.LIMP:
			_lose()
		_air = 0.0
		_wall = 0.0
		_drift = 0.0
		_was_over = false
		_last_place = me.global_position
		if not names.is_empty() and me.state == Dummy.State.ON_FOOT:
			_quiet += delta
			if _quiet > COMBO_SECONDS:
				_bank()
		return
	var here := kart.global_position
	_watch_air(kart, me, here, delta)
	_watch_road(kart, here, delta)
	_watch_drift(kart, delta)
	for hoop in level.shell.hoops:
		var from := hoop.affine_inverse() * _last_place
		var to := hoop.affine_inverse() * here
		if from.z * to.z < 0.0 and to.slide(Vector3.BACK).length() < 1.0 and absf(from.z - to.z) < 2.0:
			add("Hoop", POINTS["Hoop"])
	_last_place = here
	_near_pins = 4.0 if here.distance_to(StuntBowl.PINS_AT + Vector3.BACK * 3.0) < 7.5 else _near_pins - delta
	var down := level.pins_down()
	if down > _pins_down and _near_pins > 0.0 and down == level.pins.size():
		add("Strike", POINTS["Strike"])
	_pins_down = down
	if names.is_empty():
		return
	if kart.wheels_on_ground > 1 and _wall <= 0.0 and _drift < LEAST_DRIFT:
		_quiet += delta
	if _quiet > COMBO_SECONDS:
		_bank()


func _watch_air(kart: Kart, me: Dummy, here: Vector3, delta: float) -> void:
	if kart.trick > 0 and _trick <= 0:
		add("Trick", POINTS["Trick"])
	_trick = kart.trick
	if kart.wheels_on_ground == 0 and not me.is_jetting:
		if _air == 0.0:
			_left_at = here
		_air += delta
		return
	if _air > LEAST_AIR and kart.wheels_on_ground > 1:
		add("Air %.1f s" % _air, 100.0 * pow(_air, 1.5))
		if _left_at.y > 4.0 and level.shell.outside_by(_left_at) > -3.0 and here.y > StuntShell.deck_height() - 0.5 and level.shell.outside_by(here) > 0.0:
			add("On deck", 100.0)
	if kart.wheels_on_ground > 1:
		if _air > 0.0:
			for jump: Array in level.jumped(_left_at, here, _air):
				add(jump[0], jump[1])
		_air = 0.0


func _watch_road(kart: Kart, here: Vector3, delta: float) -> void:
	if kart.up.y < -0.7 and kart.wheels_on_ground > 0:
		_was_over = true
	elif _was_over and kart.up.y > 0.7 and kart.wheels_on_ground > 1:
		_was_over = false
		var best := ""
		var nearest := 9.0
		for stunt in level.shell.stunts:
			for i in range(0, stunt.frames.size(), 4):
				var gap := stunt.frames[i].origin.distance_to(here)
				if gap < nearest and stunt.name in COUNTS:
					nearest = gap
					best = stunt.name
		if best:
			add(best, POINTS[best])
	var is_on_wall := kart.up.y < 0.6 and kart.wheels_on_ground > 1 and level.shell.outside_by(here) > -StuntShell.WALL_RADIUS
	if is_on_wall:
		_wall += delta
	elif _wall > 0.0 and kart.wheels_on_ground != 1:
		if _wall > LEAST_WALL:
			add("Wall ride", 200.0 * _wall)
		_wall = 0.0


## Longer ones are worth more for each second.
func _watch_drift(kart: Kart, delta: float) -> void:
	if kart.is_sliding:
		_drift += delta
		_drift_gap = 0.0
		if _drift >= LEAST_DRIFT:
			_write("Drift %.1f s" % minf(_drift, MOST_DRIFT))
	elif _drift > 0.0:
		_drift_gap += delta
		if _drift_gap > DRIFT_GAP:
			if _drift >= LEAST_DRIFT:
				_drift = minf(_drift, MOST_DRIFT)
				add("Drift %.1f s" % _drift, 80.0 * pow(_drift, 1.5))
				if not is_silent:
					Feats.reach("longest_drift", _drift)
			_drift = 0.0


## As if nothing had happened yet.
func forget() -> void:
	_finish()
	_shown = 0.0
	_box.hide()


## Ends the combo at once, for when time is up.
func hurry() -> void:
	if not names.is_empty():
		_bank()


func _bank() -> void:
	var sum := total()
	if is_silent:
		_finish()
		banked.emit(sum)
		return
	level.coins.win(clampi(roundi(sum / POINTS_PER_COIN), 1, MOST_COINS))
	Feats.reach("best_stunt", sum)
	if sum >= CHEERS_FROM:
		level.shell.cheer_all()
		level.get_node("Cheer").play()
	_sum.text = with_commas(sum)
	_sum.modulate = GOLD
	_finish()
	_show_best()
	banked.emit(sum)


func _lose() -> void:
	if is_silent:
		_finish()
		return
	_sum.modulate = LOST
	_sum.text = "Wiped out"
	_finish()


func _finish() -> void:
	names.clear()
	points = 0.0
	_quiet = 0.0
	_shown = 0.0 if is_silent else SHOW_SECONDS


## With what is still going on at the end, if anything.
func _write(ongoing := "") -> void:
	if is_silent:
		return
	_shown = 0.0
	_box.show()
	_box.modulate.a = 1.0
	_sum.modulate = Color.WHITE
	var times := clampi(names.size(), 1, MOST_TIMES)
	_sum.text = with_commas(roundi(points / 10.0) * 10) + (" x %d" % times if times > 1 else "")
	var shown := names.slice(-4)
	if ongoing:
		shown.append(ongoing)
	_line.text = ("... + " if names.size() > 4 else "") + " + ".join(shown)


func _process(delta: float) -> void:
	if _shown > 0.0:
		_shown -= delta
		_box.modulate.a = clampf(_shown / 0.6, 0.0, 1.0)
		if _shown <= 0.0:
			_box.hide()


func _show_best() -> void:
	var best := roundi(Feats.counts.get("best_stunt", 0.0))
	for screen in level.shell.screens:
		screen.text = "Your best stunt\n%s" % with_commas(best) if best else level.title()
