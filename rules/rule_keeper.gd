class_name RuleKeeper
extends Node
## Makes a race stick to its house rule. Every PC does this for itself; only the
## host decides about hits and glue.

const LOW_GRAVITY := 9.0
const ICY := 0.16
const HEAD_SIZE := 2.3
const PACE := 1.4
const FRAILTY := 4.5
const SECONDS_BETWEEN_LOOKS := 0.4
## Karts this near, on top of their own size, and closing in on each other bounce.
const BUMP_GAP := 0.35
const LEAST_CLOSING := 1.5
const BUMP := 9.0
const BUMP_UP := 3.0
const SECONDS_BETWEEN_BUMPS := 0.6
## Pairs that end up further apart than this come unstuck, until they are close
## enough again.
const GLUE_SNAPS := 16.0
const GLUE_AGAIN := 9.0
const FOREVER := 100000.0

var rule: HouseRule.Kind = HouseRule.Kind.NONE
var track: RaceTrack
var race: Race

var _until_look := 0.0
var _bumped := {}
## Karts that belong together, two by two.
var _pairs: Array[Array] = []


func _ready() -> void:
	_announce()
	if rule == HouseRule.Kind.PIES:
		track.only_item = Item.Kind.PIE
	elif rule == HouseRule.Kind.GOLD:
		track.only_item = Item.Kind.GOLDEN_WHEEL
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		match rule:
			HouseRule.Kind.ICE:
				kart.grip_share = ICY
			HouseRule.Kind.FAST:
				kart.pace = PACE
			HouseRule.Kind.WHEELS:
				kart.frailty = FRAILTY


## Above the name of the track, before the countdown.
func _announce() -> void:
	var title: Control = track.get_node("RaceText/Title")
	var label: Label = title.get_node("Laps").duplicate()
	label.name = "Rule"
	label.text = HouseRule.name_of(rule)
	label.add_theme_font_size_override("font_size", 46)
	label.add_theme_color_override("font_color", HouseRule.COLOR)
	label.position.y = -262.0
	title.add_child(label)


func _exit_tree() -> void:
	if rule == HouseRule.Kind.LOW_GRAVITY:
		_pull(ProjectSettings.get_setting("physics/3d/default_gravity"))


func _pull(strength: float) -> void:
	PhysicsServer3D.area_set_param(track.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, strength)


func _physics_process(delta: float) -> void:
	if rule == HouseRule.Kind.LOW_GRAVITY and not Malfunction.is_on(track):
		_pull(LOW_GRAVITY)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = SECONDS_BETWEEN_LOOKS
		if rule == HouseRule.Kind.BIG_HEADS:
			for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
				grow_head(dummy)
		elif rule == HouseRule.Kind.GLUED and multiplayer.is_server():
			_keep_pairs()
	if rule == HouseRule.Kind.BUMPERS and multiplayer.is_server():
		_bump(delta)


## Only what can be seen. The neck stays where it is.
static func grow_head(dummy: Dummy) -> void:
	var skin: Node3D = dummy.get_node_or_null("Parts/Head/" + DummySkin.NODE)
	if skin and skin.scale.x < HEAD_SIZE - 0.01:
		var neck := dummy.neck()
		skin.transform = Transform3D(Basis.from_scale(Vector3.ONE * HEAD_SIZE), neck - neck * HEAD_SIZE)


func _bump(delta: float) -> void:
	for kart: Kart in _bumped.keys():
		_bumped[kart] -= delta
		if _bumped[kart] <= 0.0:
			_bumped.erase(kart)
	if race.phase != Race.Phase.RACING or race.clock < GhostStart.SECONDS + 0.5:
		return
	var karts := get_tree().get_nodes_in_group("karts")
	for i in karts.size():
		var one: Kart = karts[i]
		for j in i:
			var other: Kart = karts[j]
			var gap := other.global_position - one.global_position
			# Nearly all pairs are far apart.
			if absf(gap.x) > 5.0 or absf(gap.z) > 5.0 or absf(gap.y) > 1.5 or one.driver == null and other.driver == null or one in _bumped or other in _bumped:
				continue
			var way := gap.slide(Vector3.UP).normalized()
			var closing := (one.linear_velocity - other.linear_velocity).dot(way)
			if gap.length() < _reach(one, way) + _reach(other, way) + BUMP_GAP and closing > LEAST_CLOSING:
				var push := way * (BUMP + closing * 0.5)
				track.items.shove(one, -push + Vector3.UP * BUMP_UP)
				track.items.shove(other, push + Vector3.UP * BUMP_UP)
				track.items.happen(Items.Event.SPROING, (one.global_position + other.global_position) / 2.0 + Vector3.UP)
				_bumped[one] = SECONDS_BETWEEN_BUMPS
				_bumped[other] = SECONDS_BETWEEN_BUMPS


func _reach(kart: Kart, way: Vector3) -> float:
	var half := kart.half_size()
	return absf(kart.global_basis.x.dot(way)) * half.x + absf(kart.global_basis.z.dot(way)) * half.y


## Side by side on the grid, from GO on.
func _keep_pairs() -> void:
	if race.phase != Race.Phase.RACING:
		_pairs.clear()
		return
	if _pairs.is_empty():
		var karts := race.present().filter(func(racer: Race.Racer) -> bool: return racer.dummy.kart != null)
		karts.sort_custom(func(a: Race.Racer, b: Race.Racer) -> bool: return a.slot < b.slot)
		for i in range(0, karts.size() - 1, 2):
			_pairs.append([karts[i].dummy.kart, karts[i + 1].dummy.kart])
	for pair: Array in _pairs:
		var one: Kart = pair[0]
		var other: Kart = pair[1]
		var gap := one.global_position.distance_to(other.global_position)
		var by := one.driver if one.driver else other.driver
		if track.items.is_glued(one) or track.items.is_glued(other):
			if gap > GLUE_SNAPS:
				track.items.unglue(one)
		elif gap < GLUE_AGAIN and by:
			track.items.glue(by, one, other, FOREVER)
