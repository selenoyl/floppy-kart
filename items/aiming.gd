class_name Aiming
## Where the crosshair in the middle of the screen points. The camera looks
## through the same spots, so what you see is what you hit.

const FAR := 260.0
## Over the right shoulder on foot, from the middle of the body.
const SHOULDER := Vector3(0.62, 0.72, 0.0)
## Above the driver's head.
const DRIVER := Vector3(0.0, 1.5, 0.0)
## The eyes of whoever sits at a gun that is bolted down, from its turret.
const GUNNER := Vector3(0.0, 1.22, 0.78)
## The eyes of whoever stands at the gun of a jeep or a boat, from where that gun
## turns up and down.
const STANDING_GUNNER := Vector3(0.0, 0.36, 0.74)
## Seen from behind a plane, from its middle.
const PILOT := Vector3(0.0, 2.7, 0.0)
## Where the two guns of a plane meet when nothing is in sight, and how far off
## something may be to count.
const GUNS_MEET := 110.0
const GUNS_REACH := 190.0
const KART_FOCUS := 0.4
## Drivers have nothing of their own for a ray to hit. How far from the middle of
## one still counts, and how far above the hips that middle is.
const DRIVER_SIZE := 0.62
const DRIVER_MIDDLE := Vector3(0.0, 0.2, 0.0)


## The way the aim points, without looking up or down.
static func flat(dummy: Dummy) -> Basis:
	return Basis(Vector3.UP, atan2(-dummy.aim.x, -dummy.aim.z))


## Whether someone looks along a gun on something they don't drive.
static func is_at_gun(dummy: Dummy) -> bool:
	return dummy.kart != null and (dummy.kart.stats.is_fixed or dummy.spot > 0 and dummy.kart.gunner() == dummy)


## A point the line of sight goes through, close to the dummy.
static func eye(dummy: Dummy) -> Vector3:
	if is_at_gun(dummy) and not dummy.kart.stats.is_fixed:
		return dummy.kart.gunner_eye(dummy.kart.turret.global_position, dummy.aim)
	if dummy.kart and dummy.kart.stats.is_fixed:
		return dummy.kart.turret.global_transform * GUNNER
	if dummy.kart and dummy.kart.stats.flies:
		return dummy.kart.global_position + Basis.looking_at(dummy.aim) * PILOT if dummy.aim.length() > 0.1 and absf(dummy.aim.normalized().y) < 0.99 else dummy.kart.global_position
	if dummy.kart:
		var size := dummy.kart.size
		return dummy.kart.global_position + Vector3.UP * KART_FOCUS * size + flat(dummy) * DRIVER * size
	return dummy.torso.global_position + flat(dummy) * SHOULDER


## What is under the crosshair, or a point far away.
static func target(dummy: Dummy) -> Vector3:
	var from := eye(dummy)
	var to := from + dummy.aim.normalized() * FAR
	var ray := PhysicsRayQueryParameters3D.create(from, to, Dummy.WORLD | Dummy.KARTS | Dummy.KART_SHELLS | Dummy.PEOPLE | Dummy.PARTS)
	ray.exclude = bodies(dummy)
	var hit := dummy.get_world_3d().direct_space_state.intersect_ray(ray)
	var end: Vector3 = hit.position if hit else to
	var driver := driver_between(dummy.get_tree(), dummy, from, end, [])
	return middle_of(driver) if driver else end


## What someone at a big gun wants to hit. In the sky there is nothing to go by,
## so the guns of a plane meet on the line of sight then.
static func sighted(dummy: Dummy) -> Vector3:
	var at := target(dummy)
	if not dummy.kart.stats.flies:
		return at
	var from := eye(dummy)
	return at if from.distance_to(at) < GUNS_REACH else from + dummy.aim.normalized() * GUNS_MEET


## Where the barrel has to point for that. Shots take along the speed of whatever
## the gun is on, so straight at it would miss.
static func barrel_target(dummy: Dummy) -> Vector3:
	var from := dummy.kart.barrel.global_position
	return from + way_to(dummy.kart, from, sighted(dummy)) * 50.0


## Which way a shot from there has to leave the gun on a kart to end up at a point.
static func way_to(kart: Kart, from: Vector3, at: Vector3) -> Vector3:
	var kind := Weapon.shot_of_big(kart.stats.gun)
	var fast := Weapon.SPEED[kind]
	var mine := kart.linear_velocity
	var gap := at - from
	var seconds := gap.length() / fast
	var way := gap.normalized()
	for i in 2:
		# Planes make up for the drop as well. On the ground that is for the gunner to do.
		var line := (gap + Vector3.UP * (Weapon.fallen(kind, seconds) if kart.stats.flies else 0.0)).normalized()
		var along := line.dot(mine)
		var speed := along + sqrt(maxf(along * along - mine.length_squared() + fast * fast, 0.0))
		way = (line * speed - mine) / fast
		seconds = gap.length() / maxf(speed, 1.0)
	return way.normalized()


static func middle_of(driver: Dummy) -> Vector3:
	return driver.torso.global_position + DRIVER_MIDDLE


## The first driver a straight line meets, leaving out the karts in `skips`.
static func driver_between(tree: SceneTree, by: Dummy, from: Vector3, to: Vector3, skips: Array[RID]) -> Dummy:
	var best: Dummy = null
	var closest := INF
	for kart: Kart in tree.get_nodes_in_group("karts"):
		if kart.get_rid() in skips or by and by.kart == kart:
			continue
		for aboard in kart.everyone():
			var middle := middle_of(aboard)
			var near := Geometry3D.get_closest_point_to_segment(middle, from, to)
			if near.distance_to(middle) < DRIVER_SIZE and from.distance_to(near) < closest:
				closest = from.distance_to(near)
				best = aboard
	return best


## Everything a dummy's own shots go through.
static func bodies(dummy: Dummy) -> Array[RID]:
	var found: Array[RID] = [dummy.get_rid()]
	for part: RigidBody3D in dummy.get_node("Parts").get_children():
		found.append(part.get_rid())
	if dummy.aboard:
		found.append(dummy.aboard.get_rid())
		found.append(dummy.aboard.shell.get_rid())
	if dummy.kart:
		found.append(dummy.kart.get_rid())
		found.append(dummy.kart.shell.get_rid())
		for mate in dummy.kart.everyone():
			if mate != dummy:
				found.append(mate.get_rid())
				for part: RigidBody3D in mate.get_node("Parts").get_children():
					found.append(part.get_rid())
	return found
