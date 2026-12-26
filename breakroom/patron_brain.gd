class_name PatronBrain
extends Node
## A regular in the Break Room. Drinks oil, minds its own business, and drops
## all of that the moment somebody starts something.

const JOINS_CHANCE := 0.45
const ARMS_CHANCE := 0.6
const FIGHT_SECONDS := Vector2(9.0, 18.0)
const SECONDS_BETWEEN_FIGHTS := 6.0
const WEAPON_REACH := 9.0
const FETCH_SECONDS := 5.0
const SHOOTS_FROM := 6.5
const BACKS_OFF_AT := 2.5
const SECONDS_BEFORE_SKIPPING_THE_WALK := 7.0

var _foe: Dummy
var _fight_left := 0.0
var _fetch_left := 0.0
var _calm_for := 0.0
var _walked_for := 0.0
var _burst := randf() * TAU

@onready var _dummy: Dummy = get_parent()
@onready var _level: Level = owner
@onready var _brawler := Brawler.new(_dummy)


func _ready() -> void:
	_dummy.punched.connect(_on_punched)


func hear_fight(by: Dummy, victim: Dummy) -> void:
	if _foe == null and _calm_for > SECONDS_BETWEEN_FIGHTS and randf() < JOINS_CHANCE:
		_start_on(by if randf() < 0.5 else victim)


func _on_punched(by: Dummy) -> void:
	if by != _dummy:
		_start_on(by)


func _start_on(foe: Dummy) -> void:
	if _foe == null:
		_fetch_left = FETCH_SECONDS if randf() < ARMS_CHANCE else 0.0
	_foe = foe
	_fight_left = randf_range(FIGHT_SECONDS.x, FIGHT_SECONDS.y)
	_dummy.is_angry = true


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.pace = 0.75
	_dummy.takes_items = _foe != null and _fetch_left > 0.0
	if _dummy.fists.mode != Fists.Mode.WINDING:
		_dummy.swing_held = false
	if _foe:
		_fight_left -= delta
		if not is_instance_valid(_foe) or _fight_left < 0.0:
			_calm_down()
	else:
		_calm_for += delta
	if _dummy.state != Dummy.State.ON_FOOT:
		return
	if _foe:
		_fight(delta)
	else:
		_go_and_sit(delta)


func _calm_down() -> void:
	_foe = null
	_calm_for = 0.0
	_walked_for = 0.0
	_dummy.is_angry = false
	_dummy.swing_held = false
	_level.items.drop(_dummy)


func _fight(delta: float) -> void:
	_fetch_left -= delta
	var weapon := _level.items.weapon_near(_dummy.global_position, WEAPON_REACH) if _dummy.takes_items and _dummy.item == Item.Kind.NONE else null
	if weapon:
		_dummy.move_input = (weapon.global_position - _dummy.global_position).slide(Vector3.UP).normalized()
	elif Weapon.is_gun(_dummy.item):
		_shoot(delta)
	else:
		_brawler.fight(_foe, delta)
		if Patio.is_outside(_foe.global_position) != Patio.is_outside(_dummy.global_position):
			_dummy.move_input = (Patio.by_the_door(_dummy.global_position, _foe.global_position) - _dummy.global_position).slide(Vector3.UP).normalized()


func _shoot(delta: float) -> void:
	var gap := (_foe.global_position - _dummy.global_position).slide(Vector3.UP)
	var way := gap.normalized()
	# Hardly moving, just enough to keep facing them.
	_dummy.move_input = way * 0.12
	if gap.length() > SHOOTS_FROM:
		_dummy.move_input = way
	elif gap.length() < BACKS_OFF_AT:
		_dummy.move_input = way.rotated(Vector3.UP, 1.2) * 0.5
	_burst += delta * 2.0
	if _foe.state == Dummy.State.ON_FOOT and gap.length() < SHOOTS_FROM and sin(_burst) > 0.2 and (-_dummy.global_basis.z).dot(way) > 0.95:
		_dummy.swing_held = true
		_level.items.use(_dummy)


func _go_and_sit(delta: float) -> void:
	if _dummy.is_sitting():
		_walked_for = 0.0
		_dummy.global_rotation.y = lerp_angle(_dummy.global_rotation.y, _dummy.stool_yaw, 6.0 * delta)
		return
	var gap := (Patio.by_the_door(_dummy.global_position, _dummy.stool) - _dummy.global_position).slide(Vector3.UP)
	# It is a longer way from outside.
	_walked_for += delta * (0.3 if Patio.is_outside(_dummy.global_position) else 1.0)
	if _walked_for > SECONDS_BEFORE_SKIPPING_THE_WALK:
		_walked_for = 0.0
		_dummy.place_at(_dummy.stool, _dummy.stool_yaw)
	elif gap.length() > 0.12:
		_dummy.move_input = gap.normalized() * clampf(gap.length() * 1.5, 0.2, 0.7)
