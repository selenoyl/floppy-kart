extends Node3D
## Shows what a dummy is carrying or using, in its hand and around its kart.

## Where the hand goes on each model, before scaling.
const GRIPS := {
	Item.Kind.PLUNGER: Vector3(0, 0, 0.3), Item.Kind.BLOWER: Vector3(0, 0.24, 0.14),
	Item.Kind.SODA: Vector3(0, -0.24, 0), Item.Kind.GOOSE: Vector3(0, -0.3, 0.05),
	Item.Kind.WRAP: Vector3(0, -0.2, 0),
	Item.Kind.GREASE: Vector3(0, 0, 0.16), Item.Kind.AIRBAG: Vector3(0, -0.2, 0),
	Item.Kind.BOWLING: Vector3(0, -0.28, 0), Item.Kind.SPRING: Vector3(0, -0.3, 0),
	Item.Kind.TOOLBOX: Vector3(0, 0.24, 0), Item.Kind.GLOVE: Vector3(0, 0, 0.3),
	Item.Kind.PIE: Vector3(0, -0.1, 0),
	Item.Kind.CLUB: Vector3(0, 0, 0.05), Item.Kind.LID: Vector3(0, 0, 0.06), Item.Kind.CHICKEN: Vector3(0, 0, 0.2),
	Item.Kind.CUE: Vector3(0, 0, 0.1), Item.Kind.JETPACK: Vector3.ZERO, Item.Kind.GOLDEN_WHEEL: Vector3(0, -0.28, 0),
	Item.Kind.GLUE: Vector3(0, -0.2, 0), Item.Kind.MALFUNCTION: Vector3(0, -0.24, 0),
}
const SCALE := 0.62
## Where a golf club's head is on the model.
const PUTTER_HEAD := Vector3(0, -0.06, -0.93)
## Where shots leave each gun.
const TIPS := {
	Item.Kind.RIFLE: Vector3(0, 0.02, -0.78), Item.Kind.SNIPER: Vector3(0, 0.045, -1.28),
	Item.Kind.BAZOOKA: Vector3(0, 0.05, -0.9), Item.Kind.BLUNDERBUSS: Vector3(0, 0.05, -0.77),
	Item.Kind.TENNIS: Vector3(0, 0.02, -0.57), Item.Kind.MACHINE_GUN: Vector3(0, 0.035, -1.0),
}
## From where a cue is held to its tip, and how far the tip can get from the hand.
const CUE_LENGTH := 1.34
const CUE_REACH := 1.44
## Where a jetpack sits on the body.
const BACK := Vector3(0, 0.08, 0.27)

## When what comes off a gun is off, and back on, as parts of a reload.
const OFF_BY := 0.2
const BACK_FROM := 0.42
const BACK_BY := 0.62
const KICK_FADES := 11.0
## Where the hand is for whoever looks out of their own eyes, seen from there. To
## the right, out of the middle of the view, and turned in a little.
const HELD := Vector3(0.2, -0.345, -0.52)
## A pipe that thick would fill half the view.
const HELD_BIG := {Item.Kind.BAZOOKA: Vector3(0.27, -0.43, -0.66)}
const HELD_TURN := Vector3(0.02, 0.035, 0.0)
## Small things are held up where they can be seen, with the hand right under them.
const HELD_SMALL := Vector3(0.24, -0.24, -0.54)
const UNDER := {Item.Kind.GRENADE: Vector3(0, -0.1, 0.02)}
## The hand that puts in a new magazine gets it from down there.
const POCKET := Vector3(-0.2, -0.6, -0.3)
const THROWN := Vector3(-0.06, -0.5, -0.12)
## How far steps shake it, and how much it lags behind a turn of the head.
const STEP_SHAKE := Vector2(0.009, 0.012)
const LAGS := 0.35
const MOST_LAG := 0.07

## Set by the camera when it looks out of these eyes: from where, and how much
## the gun is in front of them. The scope of a sniper takes over completely.
var eye := Transform3D.IDENTITY
var is_at_eye := 0.0
var is_scoped := false

var _arms: ViewArms
var _steps := 0.0
var _walks := 0.0
var _lag := Vector2.ZERO
var _looked := Vector2.ZERO

var _shown := Item.Kind.NONE
var _is_golden := false
## Nobody sees what is on their own back, only its shadow.
var _is_unseen := false
var _loads: Array[Node3D] = []
var _loads_at: Array[Vector3] = []
var _loading := 0.0
## How far the last shot has pushed the gun back.
var _kick := 0.0
var _was_wrapped := false
## How much a cue points at the white ball, and where that is.
var _points := 0.0
var _points_at := Vector3.ZERO

@onready var _dummy: Dummy = owner


func _ready() -> void:
	# After the camera, or the sights lag behind.
	process_priority = 10
	# These follow the hand as drawn, so they mustn't be smoothed a second time.
	for node: Node3D in [$Hold, $Wind, $Fizz, $Cream, $Flames, $Smoke]:
		node.top_level = true
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	var kind := _dummy.item
	if _dummy.is_blowing:
		kind = Item.Kind.BLOWER
	elif _dummy.is_fizzing:
		kind = Item.Kind.SODA
	elif _dummy.is_jetting:
		kind = Item.Kind.JETPACK
	var is_golden := Arsenal.is_golden(kind, _dummy.kit)
	if kind != _shown or is_golden != _is_golden:
		_shown = kind
		_is_golden = is_golden
		_is_unseen = false
		for old in $Hold.get_children():
			old.queue_free()
		_loads.clear()
		if kind != Item.Kind.NONE:
			var model := Item.MODELS[kind].instantiate()
			if is_golden:
				Gilding.gild(model, Weapon.loose_parts(kind))
			Welder.weld_alike(model, Weapon.loose_parts(kind))
			_loads.assign(Weapon.loose_parts(kind).map(func(path: String) -> Node: return model.get_node(path)))
			_loads_at.assign(_loads.map(func(part: Node3D) -> Vector3: return part.position))
			model.scale = Vector3.ONE * _scale(kind)
			$Hold.add_child(model)
	$Wind.emitting = _dummy.is_blowing
	$Fizz.emitting = _dummy.is_fizzing
	$Flames.emitting = _dummy.is_jetting
	$Smoke.emitting = _dummy.is_jetting
	if _dummy.is_jetting != $Jet.playing:
		$Jet.playing = _dummy.is_jetting
	if _dummy.is_blowing != $Blower.playing:
		$Blower.playing = _dummy.is_blowing
	if not Weapon.is_gun(kind):
		$Hold.visible = true
	if kind != Item.Kind.NONE:
		var facing: Basis
		if _dummy.kart:
			facing = _dummy.kart.get_global_transform_interpolated().basis.orthonormalized()
		else:
			facing = Basis.looking_at(Items.way_of(_dummy))
			if Weapon.is_gun(kind):
				facing *= Basis(Vector3.RIGHT, _dummy.gun_pitch())
		if _dummy.kart and Weapon.is_gun(kind) and _dummy.follows_aim and _dummy.aim.length() > 0.1:
			facing = Basis.looking_at(_dummy.aim)
		if _dummy.kart and _dummy.aims_back and _dummy.is_blowing:
			facing = facing.rotated(facing.y, PI)
		var hand := _dummy.hand_drawn_at()
		if kind in [Item.Kind.CLUB, Item.Kind.CHICKEN, Item.Kind.CUE]:
			# Sticks out along the arm, so that it goes where the swing goes.
			facing = _dummy.forearm_drawn_at().basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2.0 + 0.6)
		var grip: Vector3 = Weapon.HANDLES[kind] if Weapon.is_gun(kind) else GRIPS[kind]
		var turned := _load(kind, delta) if Weapon.is_gun(kind) else Basis.IDENTITY
		facing *= turned
		$Hold.global_transform = Transform3D(facing, hand - facing * grip * _scale(kind))
		if Weapon.is_gun(kind):
			_aim_and_kick(kind, turned, delta)
		if kind == Item.Kind.CLUB:
			_point_putter(hand, delta)
		elif kind == Item.Kind.CUE:
			_point_cue(hand, delta)
		# Not left to turn with the body, which leans about.
		$Wind.global_transform = Transform3D(facing, hand - facing.z * 0.4)
		$Fizz.global_transform = $Hold.global_transform
		if kind == Item.Kind.JETPACK:
			# On the back, not in the hand.
			$Hold.global_transform = _dummy.torso.get_global_transform_interpolated() * Transform3D(Basis.IDENTITY, BACK)
			$Flames.global_transform = $Hold.global_transform.translated_local(Vector3.DOWN * 0.3)
			$Smoke.global_transform = $Flames.global_transform
			_hide_pack(not _dummy.shows_body)
	_show_arms(kind)
	$Cream.visible = _dummy.is_pied
	if _dummy.is_pied:
		$Cream.global_transform = _dummy.face_drawn_at()
	$Bubble.visible = _dummy.is_wrapped
	if _dummy.is_wrapped:
		$Bubble.global_position = _dummy.kart.get_global_transform_interpolated().origin + Vector3.UP * 0.55 if _dummy.kart else global_position
	if _dummy.is_wrapped != _was_wrapped:
		_was_wrapped = _dummy.is_wrapped
		$Pop.pitch_scale = 1.0
		$Pop.stream = preload("res://sounds/shield.wav") if _was_wrapped else preload("res://sounds/pop.wav")
		$Pop.play()


func _hide_pack(is_unseen: bool) -> void:
	if is_unseen == _is_unseen:
		return
	_is_unseen = is_unseen
	for part: GeometryInstance3D in $Hold.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if is_unseen else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Turns the gun aside for a new magazine. Returns by how much.
func _load(kind: Item.Kind, delta: float) -> Basis:
	var before := _loading
	_loading = minf(_loading + delta / Arsenal.loading_seconds(kind, _dummy.kit), 1.0) if _dummy.is_loading else 0.0
	for i in _loads.size():
		var off := 0.0
		if _dummy.is_loading:
			off = _loading / OFF_BY if _loading < OFF_BY else 1.0 - smoothstep(BACK_FROM, BACK_BY, _loading)
		_loads[i].visible = not _dummy.is_loading or _loading < OFF_BY or _loading > BACK_FROM
		_loads[i].position = _loads_at[i] + Weapon.LOADS_FROM[kind] * off
	if not _dummy.is_loading:
		return Basis.IDENTITY
	if before == 0.0:
		_click(0.75)
	if before < BACK_BY and _loading >= BACK_BY:
		_click(1.1)
		_kick = maxf(_kick, 0.6)
	var turned := smoothstep(0.0, 0.14, _loading) * (1.0 - smoothstep(0.82, 1.0, _loading))
	return Basis.from_euler(Vector3(0.3, 0.12, -0.55) * turned)


## The gun of a humvee got too hot.
func sizzle() -> void:
	$Pop.stream = preload("res://sounds/fuse.wav")
	$Pop.pitch_scale = 1.3
	$Pop.play()


func _click(pitch: float) -> void:
	$Pop.stream = preload("res://sounds/click.wav")
	$Pop.pitch_scale = pitch
	$Pop.play()


## Lifts the gun until its sights are in front of the eye, and lets shots push it.
func _aim_and_kick(kind: Item.Kind, turned: Basis, delta: float) -> void:
	$Hold.visible = not is_scoped and not _dummy.has_gun_away()
	var close := smoothstep(0.0, 1.0, is_at_eye) if Weapon.SIGHTS.has(kind) else 0.0
	if _is_looking_out():
		$Hold.global_transform = eye * _in_view(kind, turned, delta)
	if close > 0.0:
		$Hold.global_transform = $Hold.global_transform.interpolate_with(Weapon.at_eye(kind, eye), close)
	_kick *= exp(-KICK_FADES * delta)
	if _kick > 0.01:
		# Big ones kick harder. Down the sights it mostly comes straight back.
		var hard := _kick * (1.0 if kind in Weapon.AUTOMATIC else 2.6)
		var hold: Transform3D = $Hold.global_transform
		$Hold.global_transform = hold.translated_local(Vector3.BACK * 0.035 * hard) * Transform3D(Basis(Vector3.RIGHT, hard * lerpf(0.07, 0.012, close)), Vector3.ZERO)


## On foot and out of their own eyes. Everything they hold is then where they
## see it best, and no longer in the hand of a body nobody sees.
func _is_looking_out() -> bool:
	return _dummy.looks_out and not _dummy.shows_body


## Where a gun is, seen from the eyes. It moves along with every step, and is a
## bit late when they turn.
func _in_view(kind: Item.Kind, turned: Basis, delta: float) -> Transform3D:
	var looks := eye.basis.get_euler()
	var turn := Vector2(angle_difference(_looked.x, looks.x), angle_difference(_looked.y, looks.y))
	_looked = Vector2(looks.x, looks.y)
	_lag = ((_lag - turn * LAGS) * exp(-12.0 * delta)).limit_length(MOST_LAG)
	var speed := Vector2(_dummy.velocity.x, _dummy.velocity.z).length() if _dummy.is_on_floor() else 0.0
	_walks = lerpf(_walks, clampf(speed / Dummy.RUN_SPEED, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_steps = wrapf(_steps + speed * delta * 2.1, 0.0, TAU)
	var at: Vector3 = HELD_BIG.get(kind, HELD) if Weapon.SIGHTS.has(kind) else HELD_SMALL
	at += Vector3(sin(_steps) * STEP_SHAKE.x, -absf(cos(_steps)) * STEP_SHAKE.y, 0.0) * _walks
	if _loading > 0.0 and not Weapon.SIGHTS.has(kind):
		# It has been thrown. The hand goes down for another one.
		at += THROWN * sin(_loading * PI)
		turned = Basis.IDENTITY
		$Hold.visible = _loading > 0.5
	elif _loading > 0.0:
		# Up where it can be seen.
		at += Vector3(-0.08, 0.11, -0.04) * smoothstep(0.0, 0.14, _loading) * (1.0 - smoothstep(0.82, 1.0, _loading))
	var way := Basis.from_euler(HELD_TURN + Vector3(_lag.x, _lag.y, 0.0)) * turned
	return Transform3D(way, at - way * (Weapon.HANDLES[kind] as Vector3))


## The arms of someone who sees nothing else of themselves.
func _show_arms(kind: Item.Kind) -> void:
	if _dummy.shows_body:
		if _arms:
			_arms.visible = false
		return
	if _arms == null:
		_arms = ViewArms.new(_dummy)
		add_child(_arms)
	_arms.visible = true
	_arms.reach(eye, _hands_in_view(kind))


func _hands_in_view(kind: Item.Kind) -> Dictionary:
	if _dummy.looks_out and Weapon.is_gun(kind) and not _dummy.has_gun_away():
		if is_scoped:
			return {}
		var gun: Transform3D = $Hold.global_transform
		var hands := {"R": gun * (UNDER.get(kind, Weapon.HANDLES[kind]) as Vector3)}
		if Weapon.is_long(kind):
			var away := sin(clampf(_loading / BACK_BY, 0.0, 1.0) * PI)
			hands["L"] = (gun * (Weapon.GRIPS[kind] as Vector3)).lerp(eye * POCKET, away)
		return hands
	if _dummy.is_climbing:
		return _dummy.hands_on_ladder(eye.origin.y)
	# Whatever the hands are busy with: a punch, or a gun that is bolted down.
	if _dummy.kart or _dummy.fists.mode != Fists.Mode.IDLE or _dummy.held or _dummy.is_holding or _dummy.grab_held:
		return {"L": _dummy.hand_drawn_at("L"), "R": _dummy.hand_drawn_at("R")}
	if _dummy.has_item_in_hand():
		return {"R": _dummy.hand_drawn_at("R")}
	return {}


## A cue slides through the hand, over the edge of the table, and its tip stays
## behind the ball until the shot.
func _point_cue(hand: Vector3, delta: float) -> void:
	var fists := _dummy.fists
	var is_shooting := fists.is_pool_shot and fists.mode != Fists.Mode.IDLE
	if is_shooting and _dummy.pool_ball.is_finite():
		_points_at = _dummy.pool_ball + Vector3.UP * 0.045
	_points = move_toward(_points, 1.0 if is_shooting else 0.0, delta * 6.0)
	var away := hand.distance_to(_points_at)
	if _points == 0.0 or away < 0.1 or away > 3.5:
		return
	var way := hand.direction_to(_points_at)
	var gap := lerpf(PoolTable.RADIUS + 0.05 + 0.3 * fists.charge, 0.0, fists.cue_share())
	var facing := Basis.looking_at(way)
	var there := Transform3D(facing, hand + way * (minf(away - gap, CUE_REACH) - CUE_LENGTH))
	$Hold.global_transform = $Hold.global_transform.interpolate_with(there, smoothstep(0.0, 1.0, _points))


## A putter swings with its head close to the ground, past the ball.
func _point_putter(hand: Vector3, delta: float) -> void:
	var fists := _dummy.fists
	var is_putting := fists.is_putt and fists.mode != Fists.Mode.IDLE
	if is_putting:
		if _dummy.pool_ball.is_finite():
			_points_at = _dummy.pool_ball
	_points = move_toward(_points, 1.0 if is_putting else 0.0, delta * 6.0)
	if _points == 0.0 or hand.distance_to(_points_at) > 2.5:
		return
	var left := -_dummy.global_basis.x
	var head := _points_at + left * (fists.putt_share() - 0.56) * 1.3 + Vector3.UP * (0.02 + absf(fists.putt_share() - 0.5) * 0.35)
	var facing := Basis.looking_at(head - hand, left)
	var there := Transform3D(facing, head - facing * PUTTER_HEAD)
	$Hold.global_transform = $Hold.global_transform.interpolate_with(there, smoothstep(0.0, 1.0, _points))


## Puts a flash on the tip of the gun, where it stays however the gun moves.
func light_up(flash: Node3D) -> void:
	_kick = 1.0
	flash.position = TIPS.get(_shown, Vector3.ZERO) + Vector3.FORWARD * ShotLooks.FLASH_AHEAD * flash.scale.x
	$Hold.add_child(flash)


func tip() -> Vector3:
	return $Hold.global_transform * (TIPS.get(_shown, Vector3.ZERO) as Vector3)


## How far along a reload is, from 0 to 1.
func loading() -> float:
	return _loading


func shows_gun() -> bool:
	return _shown in TIPS


func _scale(kind: Item.Kind) -> float:
	return 1.0 if Weapon.is_one(kind) else SCALE
