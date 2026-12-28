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
## Of a gun that isn't up to the eyes, from where the hand would have it.
const ASIDE := Vector3(0.085, 0.0, 0.0)
## Small things are held up where they can be seen.
const IN_HAND := Vector3(0.04, 0.2, -0.16)

## Set by the camera when it looks out of these eyes: from where, and how much
## the gun is in front of them. The scope of a sniper takes over completely.
var eye := Transform3D.IDENTITY
var is_at_eye := 0.0
var is_scoped := false

var _shown := Item.Kind.NONE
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
	if kind != _shown:
		_shown = kind
		for old in $Hold.get_children():
			old.queue_free()
		_loads.clear()
		if kind != Item.Kind.NONE:
			var model := Item.MODELS[kind].instantiate()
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
		if Weapon.is_gun(kind):
			facing *= _load(kind, delta)
		$Hold.global_transform = Transform3D(facing, hand - facing * grip * _scale(kind))
		if Weapon.is_gun(kind):
			_aim_and_kick(kind, delta)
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


## Turns the gun aside for a new magazine. Returns by how much.
func _load(kind: Item.Kind, delta: float) -> Basis:
	var before := _loading
	_loading = minf(_loading + delta / Weapon.MAGAZINE_SECONDS[kind], 1.0) if _dummy.is_loading else 0.0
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
func _aim_and_kick(kind: Item.Kind, delta: float) -> void:
	$Hold.visible = not is_scoped and not Items.has_turret(_dummy)
	if _dummy.looks_out and _loading > 0.0:
		# Up where it can be seen.
		var up := smoothstep(0.0, 0.14, _loading) * (1.0 - smoothstep(0.82, 1.0, _loading))
		$Hold.global_position += eye.basis * Vector3(-0.12, 0.13, -0.05) * up
	var close := smoothstep(0.0, 1.0, is_at_eye) if Weapon.SIGHTS.has(kind) else 0.0
	if _dummy.looks_out:
		# A bit to the side, out of the middle of the view.
		$Hold.global_position += eye.basis * (ASIDE if Weapon.SIGHTS.has(kind) else IN_HAND)
	if close > 0.0:
		$Hold.global_transform = $Hold.global_transform.interpolate_with(Weapon.at_eye(kind, eye), close)
	_kick *= exp(-KICK_FADES * delta)
	if _kick > 0.01:
		# Big ones kick harder. Down the sights it mostly comes straight back.
		var hard := _kick * (1.0 if kind in Weapon.AUTOMATIC else 2.6)
		var hold: Transform3D = $Hold.global_transform
		$Hold.global_transform = hold.translated_local(Vector3.BACK * 0.035 * hard) * Transform3D(Basis(Vector3.RIGHT, hard * lerpf(0.07, 0.012, close)), Vector3.ZERO)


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
