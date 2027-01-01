class_name IslandTrenches
## The places in the trenches where robots stand to look out over the bags, and
## the way along them.

## How far apart they are, how far from where it gets shallow, and how close to
## the wall on the side of the sea.
const APART := 2.6
const FROM_END := IslandGround.TRENCH_RAMP + 0.5
const TO_WALL := 0.3
## How far past its end one gets in and out.
const MOUTH := 1.6
const EYES := 1.5
const SEES_FROM := 12.0
## Nobody goes for a place with someone this close to it.
const ELBOW_ROOM := 1.7


class Spot:
	## The same as the number of the flag it is closest to.
	var trench := 0
	var at := Vector3.ZERO
	## Towards the sea, or whatever they look out over.
	var out := Vector3.FORWARD


var spots: Array[Spot] = []


func _init() -> void:
	for i in IslandGround.land.trenches.size():
		var line := IslandGround.land.trenches[i]
		var whole := _length(line)
		var count := int((whole - 2.0 * FROM_END) / APART) + 1
		for k in count:
			var far := whole / 2.0 + (k - (count - 1) / 2.0) * APART
			var spot := Spot.new()
			spot.trench = i
			var there := _place(line, far)
			var way := (_place(line, far + 0.2) - _place(line, far - 0.2)).normalized()
			var out := Vector2(-way.y, way.x)
			if not IslandGround.land.is_in_front(there + out, there):
				out = -out
			spot.out = Vector3(out.x, 0, out.y)
			there += out * TO_WALL
			spot.at = Vector3(there.x, IslandGround.ground_at(there.x, there.y) - IslandGround.TRENCH_DEPTH, there.y)
			if _has_view(spot):
				spots.append(spot)


## Whether someone there sees who comes up from the beach, over the bags and the
## ground in front.
func _has_view(spot: Spot) -> bool:
	var ground := func(far: float) -> float: return IslandGround.ground_at(spot.at.x + spot.out.x * far, spot.at.z + spot.out.z * far)
	var eye := spot.at.y + EYES
	var chest: float = ground.call(SEES_FROM) + 1.2
	for far: float in [1.4, 3.0, 4.5, 6.0, 7.5, 9.0, 10.5]:
		if lerpf(eye, chest, far / SEES_FROM) < ground.call(far) + (0.4 if far < 2.0 else 0.05):
			return false
	return true


## The closest one that is free, up to so far away, or null. In a certain trench
## only, if one is given.
func free_near(battle: Battle, who: Dummy, reach: float, trench := -1, foe := Vector3.INF) -> Spot:
	return closest_of(spots, battle, who, reach, trench, foe)


static func closest_of(among: Array[Spot], battle: Battle, who: Dummy, reach: float, trench := -1, foe := Vector3.INF) -> Spot:
	var best: Spot = null
	var closest := reach
	for spot in among:
		var gap := spot.at.distance_to(who.global_position)
		if gap > closest or trench >= 0 and spot.trench != trench:
			continue
		if foe.is_finite() and (spot.at.distance_to(foe) < 11.0 or spot.at.distance_to(foe) < gap):
			# Not into their arms.
			continue
		if not _is_taken(battle, who, spot):
			closest = gap
			best = spot
	return best


static func _is_taken(battle: Battle, who: Dummy, spot: Spot) -> bool:
	for there in battle.game.players:
		if there.dummy == who or not is_instance_valid(there.dummy) or there.back_in >= 0.0:
			continue
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain")
		if there.dummy.global_position.distance_to(spot.at) < ELBOW_ROOM or brain and brain.dugout == spot:
			return true
	return false


## Where people get in and out, at its start or its end.
static func mouth(line: PackedVector2Array, is_end: bool) -> Vector2:
	var tip := line[-1] if is_end else line[0]
	return tip + (tip - line[-2 if is_end else 1]).normalized() * MOUTH


## Around the corners from one place in it to another, behind the backs of those
## who stand there.
static func along(line: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _how_far(line, from)
	var end := _how_far(line, to)
	var found := PackedVector2Array()
	var far := 0.0
	for i in line.size():
		if i:
			far += line[i - 1].distance_to(line[i])
		if far > minf(start, end) + 0.1 and far < maxf(start, end) - 0.1:
			var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
			var back := line[i] + way * TO_WALL
			var other := line[i] - way * TO_WALL
			found.append(other if IslandGround.land.is_in_front(back, other) else back)
	if start > end:
		found.reverse()
	found.append(to)
	return found


## Whether it is shorter to go in at the end than at the start.
static func is_end_closer(line: PackedVector2Array, from: Vector2, to: Vector2) -> bool:
	var far := _how_far(line, to)
	return from.distance_to(line[-1]) + _length(line) - far < from.distance_to(line[0]) + far


static func _length(line: PackedVector2Array) -> float:
	var whole := 0.0
	for i in line.size() - 1:
		whole += line[i].distance_to(line[i + 1])
	return whole


static func _place(line: PackedVector2Array, far: float) -> Vector2:
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		if far <= long or i == line.size() - 2:
			return line[i].lerp(line[i + 1], far / long)
		far -= long
	return line[-1]


static func _how_far(line: PackedVector2Array, at: Vector2) -> float:
	var best := 0.0
	var closest := INF
	var far := 0.0
	for i in line.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
		if near.distance_to(at) < closest:
			closest = near.distance_to(at)
			best = far + line[i].distance_to(near)
		far += line[i].distance_to(line[i + 1])
	return best
