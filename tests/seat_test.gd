extends SceneTree
## How people sit in everything there is to drive: on the seat, not above or in
## it, with their hands on the wheel or the gun, and their own gun put away
## where both hands are needed.

## The middle of a hand may be this far from the middle of the rim.
const HAND_GAP := 0.07
const FROM_SEAT := Vector2(-0.06, 0.11)
## Cushions give, and in a tank or a plane it is the hatch that shows.
const SOFT := {"bathtub": -0.2, "resurfacer": -0.2, "tank": -0.3, "plane": -0.3}

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var level: Node = load("res://levels/test_box.tscn").instantiate()
	root.add_child(level)
	await _frames(20)
	var who: Node = level.player
	var kart: Node = who.kart if who.kart else level.first_kart()
	var files := Array(DirAccess.get_files_at("res://karts/stats"))
	# The one people can stand in goes last.
	files.sort_custom(func(a: String, b: String) -> bool: return b.begins_with("landing_boat") and a != b)
	for file: String in files:
		var stats: Resource = load("res://karts/stats/" + file)
		who.climb_out()
		await _frames(50)
		kart.stats = stats
		kart.place_at(Vector3(0, 1.6, 0), 0.0)
		for spot in stats.riders.size() + 1:
			who.get_in(kart, spot)
			await _frames(45)
			var name: String = "%s %d" % [file.get_basename(), spot]
			var hands: Array = kart.hands_of(who)
			if hands:
				var left: float = who.hand_at("L").distance_to(hands[0])
				var right: float = who.hand_at("R").distance_to(hands[1])
				_check(name + " has both hands on it", maxf(left, right) < HAND_GAP, "%.2f and %.2f m off" % [left, right])
			else:
				_check(name + " is a passenger", spot > 0, "nothing to hold")
			var sits: bool = spot == 0 or spot == stats.back_rider
			var gap := _gap_below(kart, who, sits)
			_check(name + (" sits on the seat" if sits else " stands on the floor"), gap > SOFT.get(file.get_basename(), FROM_SEAT.x) and gap < FROM_SEAT.y, "%.2f m above" % gap)
	print("%d failure(s)" % _failures)
	quit(_failures)


## From the bottom of the thighs, or the feet, down to whatever is below.
func _gap_below(kart: Node, who: Node, sits: bool) -> float:
	var lowest := INF
	var middle := Vector3.ZERO
	var parts := ["ThighL", "ThighR"] if sits else ["ShinL", "ShinR"]
	for part: String in parts:
		for shape: CollisionShape3D in who._parts[part].find_children("*", "CollisionShape3D", true, false):
			var at: Transform3D = kart.global_transform.affine_inverse() * shape.global_transform
			var capsule: CapsuleShape3D = shape.shape as CapsuleShape3D
			if capsule:
				var end := at * Vector3(0, capsule.height / 2.0 - capsule.radius, 0) if sits else at * Vector3(0, -capsule.height / 2.0 + capsule.radius, 0)
				lowest = minf(lowest, end.y - capsule.radius)
				middle += end / 2.0
	var best := -INF
	for part: MeshInstance3D in kart._body.find_children("*", "MeshInstance3D", true, false):
		var into: Transform3D = part.global_transform.affine_inverse() * kart.global_transform
		var mesh: TriangleMesh = part.mesh.generate_triangle_mesh() if part.mesh else null
		if mesh == null:
			continue
		for i in 9:
			var from := Vector3(middle.x + (i % 3 - 1) * 0.08, lowest + 0.3, middle.z + (i / 3 - 1) * 0.06)
			var hit := mesh.intersect_segment(into * from, into * (from + Vector3.DOWN * 2.0))
			if hit:
				best = maxf(best, (into.affine_inverse() * hit.position).y)
	return lowest - best


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(what: String, is_right: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if is_right else "FAIL", what, detail])
	if not is_right:
		_failures += 1
