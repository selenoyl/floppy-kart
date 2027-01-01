extends SceneTree
## The battle for Wreckingham with robots, and whether one can get everywhere.
## Run: godot --headless --fixed-fps 60 --path . -s tests/city_test.gd
## One part at a time, with ONLY=map, walls, stairs or watch.

const SHAPE_ROOM := 0.27

var _failures := 0
var _battle: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").robots = 9
	load("res://menu/settings.gd").keeps_changes = false
	if OS.get_environment("ONLY") == "walls":
		load("res://looks/welder.gd").is_off = true
	_battle = load("res://city/city_battle.tscn").instantiate()
	root.add_child(_battle)
	var player: Node = _battle.player
	player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	var game: Node = _battle.game
	await _seconds(2.0)
	_check("teams are even", game.players.size() == 10 and game.players.filter(func(there: Object) -> bool: return there.team == 0).size() == 5, str(game.players.size()))
	game.ask(0, 5, true)
	await _seconds(0.5)
	var sides: Array = game.players.map(func(there: Object) -> bool: return (there.dummy.global_position.x < -90.0) == (there.team == 0) and absf(there.dummy.global_position.x) > 90.0)
	_check("each team starts at its own end", sides.all(func(is_right: bool) -> bool: return is_right))
	await _seconds(3.6)
	_check("the battle starts", game.is_on())
	var only := OS.get_environment("ONLY")
	if only in ["", "map"]:
		_map()
	if only in ["", "walls"]:
		_walls()
	if only in ["", "stairs"]:
		await _stairs(player, game)
	if only in ["", "watch"]:
		await _watch(game)
	print("%d failures" % _failures)
	quit(_failures)


func _hits(at: Vector3, room := SHAPE_ROOM) -> Array:
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = room
	ball.collision_mask = Dummy.WORLD
	ball.transform.origin = at
	return root.get_world_3d().direct_space_state.intersect_shape(ball)


## Rubble is there to be climbed over.
func _is_in_the_way(hit: Dictionary) -> bool:
	var body: StaticBody3D = hit.collider
	return not body.shape_owner_get_shape(body.shape_find_owner(hit.shape), 0) is ConvexPolygonShape3D


func _map() -> void:
	var map: CityMap = _battle.map
	var shell: CityShell = _battle.shell
	# What can be reached from the first yard.
	var grid: AStarGrid2D = map._feet
	var region := grid.region
	var seen := {Vector2i(-118, 0): true}
	var edge: Array[Vector2i] = [Vector2i(-118, 0)]
	while edge:
		var at: Vector2i = edge.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if region.has_point(next) and next not in seen and not grid.is_point_solid(next):
				seen[next] = true
				edge.append(next)
	var lost := {}
	var odd := []
	for x in range(region.position.x, region.end.x):
		for z in range(region.position.y, region.end.y):
			var cell := Vector2i(x, z)
			if grid.is_point_solid(cell):
				continue
			if cell not in seen:
				lost[Vector2i((Vector2(cell) / 9.0).round() * 9.0)] = lost.get(Vector2i((Vector2(cell) / 9.0).round() * 9.0), 0) + 1
			elif _hits(Vector3(x, CityShell.height(x, z) + 1.0, z)).any(_is_in_the_way):
				odd.append(cell)
	_check("there is a way to everywhere", lost.is_empty(), str(lost))
	_check("and nothing in it that the map doesn't know of", odd.is_empty(), "%d: %s" % [odd.size(), str(odd.slice(0, 30))])
	var far := []
	for team in 2:
		for number in 16:
			var at: Vector3 = _battle.start_of(team, FlagMatch.SHIP, number)
			if _hits(at + Vector3.UP * 0.6, 0.35):
				far.append([team, number, at.round()])
		for which in 5:
			for number in 16:
				var at: Vector3 = _battle.start_of(team, which, number)
				if _hits(at + Vector3.UP * 0.7, 0.3) or at.distance_to(CityShell.POSTS[which]) > FlagMatch.POST_REACH:
					far.append([which, number, at.round()])
	_check("everybody has room to start", far.is_empty(), str(far))
	var wrong := []
	for stand: Array in shell.parking:
		if not map.has_room_for_wheels(stand[0].origin):
			wrong.append(["parked", stand[0].origin.round()])
		for which in 5:
			var way := map.drive(stand[0].origin, CityShell.POSTS[which])
			var end := Vector3(way[-1].x, 0, way[-1].y)
			if end.distance_to(CityShell.POSTS[which]) > FlagBrain.GETS_OUT_AT - 3.0:
				wrong.append([which, stand[0].origin.round(), end.round()])
	_check("there is a street to every flag", wrong.is_empty(), str(wrong))
	var windows := [0, 0, 0, 0, 0]
	var blind := []
	for perch in shell.perches:
		windows[perch.trench] += 1
		var eye := perch.at + Vector3.UP * 1.05
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + perch.out * 5.0 + Vector3.DOWN * 0.8, Dummy.WORLD)
		if root.get_world_3d().direct_space_state.intersect_ray(ray) or _hits(perch.at + Vector3.UP * 0.5, 0.24):
			blind.append([perch.at.round(), perch.out.round()])
	print("  windows to look out of: %s" % [windows])
	_check("every window has a view", blind.is_empty(), str(blind))
	_check("and every flag has some", windows.min() >= 2, str(windows))


## From every place where someone can stand, whether any wall, floor or roof is
## seen from the side that isn't there.
func _walls() -> void:
	var things := []
	for shown: MeshInstance3D in _battle.shell.find_children("Houses*", "MeshInstance3D", true, false):
		things.append([shown.mesh.generate_triangle_mesh(), shown.mesh.get_faces()])
	var eyes: Array[Vector3] = []
	for x in range(-130, 131, 3):
		for z in range(-49, 50, 3):
			if _battle.map.is_free(Vector3(x, 0, z)):
				eyes.append(Vector3(x, 1.05, z))
	for house: Array in _battle.shell.houses:
		var ruin: Ruin = house[3]
		for level in range(1, ruin.floors + 1):
			for bay in ruin.bays.x * ruin.bays.y:
				var cell := Vector2i(bay % ruin.bays.x, bay / ruin.bays.x)
				if ruin.has_room(level, cell):
					eyes.append(ruin.place * Vector3((cell.x + 0.5) * Ruin.BAY, level * Ruin.STOREY + 1.05, (cell.y + 0.5) * Ruin.BAY))
	var backs := {}
	seed(4)
	for eye in eyes:
		for i in 40:
			var way := Vector3(randfn(0.0, 1.0), randfn(0.1, 0.5), randfn(0.0, 1.0)).normalized()
			var closest := 140.0
			var seen := Vector3.INF
			for thing: Array in things:
				var hit: Dictionary = thing[0].intersect_ray(eye, way)
				if hit and hit.position.distance_to(eye) < closest:
					closest = hit.position.distance_to(eye)
					var faces: PackedVector3Array = thing[1]
					var first: int = hit.face_index * 3
					var is_back := (faces[first + 2] - faces[first]).cross(faces[first + 1] - faces[first]).dot(way) > 0.0
					seen = (hit.position / 3.0).round() * 3.0 if is_back else Vector3.INF
			if seen.is_finite():
				backs[seen] = backs.get(seen, 0) + 1
	# Now and then a ray slips through right where two walls meet.
	for at: Vector3 in backs.keys():
		if backs[at] < 4:
			backs.erase(at)
	_check("no wall has a side missing", backs.is_empty() and things.size() > 4, "%d walls, %s" % [things.size(), backs])


## Up every flight, and back down.
func _stairs(player: Node, game: Node) -> void:
	for there: Object in game.players:
		if there.dummy != player:
			there.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var stuck := []
	var count := 0
	for house: Array in _battle.shell.houses:
		for flight: Array in house[2]:
			count += 1
			for is_up: bool in [true, false]:
				var from: Vector3 = flight[1 if is_up else 2]
				var to: Vector3 = flight[2 if is_up else 1]
				player.place_at(from + Vector3.UP * 0.05, 0.0)
				var left := 60 * 5
				while left > 0 and player.global_position.distance_to(to) > 0.6:
					player.move_input = (to - player.global_position).slide(Vector3.UP).normalized()
					left -= 1
					await physics_frame
				if left == 0:
					stuck.append(["up" if is_up else "down", from.round(), player.global_position.round(), to.round(), player.state])
				player.move_input = Vector3.ZERO
	_check("all %d flights of stairs work" % count, stuck.is_empty(), str(stuck))


func _watch(game: Node) -> void:
	_battle._add_brain(_battle.player)
	var seconds := int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") else 120
	var drives := 0
	var stuck := {}
	var worst := 0
	var last := {}
	var upstairs := 0
	var dug_in := 0
	var ups := {}
	var started := Time.get_ticks_msec()
	for i in seconds:
		await _seconds(1.0)
		if game.phase != 2:
			break
		for there: Object in game.players:
			var at: Vector3 = there.dummy.global_position
			drives += int(there.dummy.state == 2)
			var brain: Node = there.dummy.get_node("Brain")
			var is_dug_in: bool = brain._is_dug_in()
			dug_in += int(is_dug_in)
			if at.y > 2.4 and there.back_in < 0.0:
				upstairs += 1
				ups[there] = true
			var still: bool = there.back_in < 0.0 and not is_dug_in and at.distance_to(last.get(there, Vector3.INF)) < 0.25
			stuck[there] = stuck.get(there, 0) + 1 if still else 0
			if stuck[there] > worst:
				worst = stuck[there]
				if worst > 6:
					print("  still for %d s: %s at %s state %d, wants %s" % [worst, there.dummy.name, at, there.dummy.state, brain._goal])
			last[there] = at
	var hits := 0
	var losses := 0
	var captures := 0
	for there: Object in game.players:
		hits += there.hits
		losses += there.losses
		captures += there.captures
	print("  %d s at windows, %d s upstairs, %d of them have been" % [dug_in, upstairs, ups.size()])
	print("  %d s: flags %s, tickets %s, hits %d, losses %d, captures %d, seconds driven %d, %.1f ms a step" % [seconds, game.posts.map(func(post: Object) -> int: return post.holder), game.tickets, hits, losses, captures, drives, (Time.get_ticks_msec() - started) / (seconds * 60.0)])
	_check("robots fight", hits > 2, str(hits))
	_check("and go for the flags", captures > 0, str(captures))
	_check("nobody stands still for long", worst < 20, "%d s" % worst)


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, ok: bool, more := "") -> void:
	print("  ok  " if ok else "FAIL  ", what, "" if ok or more.is_empty() else ": " + more)
	if not ok:
		_failures += 1
