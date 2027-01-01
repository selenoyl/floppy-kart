class_name IslandBattle
extends Battle
## The battle for Crash Island. Each team comes from its own ship, and nobody
## has any of the flags at the start. Everyone chooses where to come back and
## with which guns. FlagMatch keeps the score.

const FLAK_REACH := 3.6
const SHOT_REACH := 2.0
const RADIO_REACH := 2.4
const PRIZE_WIN := 60
const PRIZE_DRAW := 35
const PRIZE_LOSS := 20
const PRIZE_CAPTURE := 10
const PRIZE_HIT := 2

var raid: AirRaid
var shell: IslandShell
var map: IslandMap
var trenches: IslandTrenches
var bridges: Array[IslandBridge] = []

## What Feats counts when it is over. See Tracks.MATCHES.
var counts_as := "island_matches"
## The ones that fly.
var _planes: Array[Kart] = []
var _team_paints := {}
var _lamp_on := StandardMaterial3D.new()


func _enter_tree() -> void:
	super()
	IslandGround.land = _new_land()
	shell = _new_shell()
	trenches = IslandTrenches.new()
	add_child(shell)
	move_child(shell, 0)
	for side: float in [-1.0, 1.0]:
		var bridge := IslandBridge.new(shell, side)
		bridge.battle = self
		bridges.append(bridge)
		add_child(bridge)
	map = IslandMap.new(shell)
	for i in shell.parking.size():
		var kart := _add_ride(shell.parking[i][0], shell.parking[i][1])
		if kart.stats.floats:
			kart.davit = _homes[i].origin
			kart.deck_spot = _homes[i] * Vector3(IslandShip.BOAT_OUT - IslandShip.HALF.y + 1.4, IslandShip.BOAT_DOWN, 0)
		if kart.stats.flies:
			_planes.append(kart)
	_add_game(FlagMatch.new(shell.posts))
	raid = AirRaid.new()
	raid.name = "Raid"
	raid.battle = self
	add_child(raid)
	_add_mines()


#region What another map does differently, see SnowBattle

func _new_land() -> IslandLand:
	return IslandLand.new()


func _new_shell() -> IslandShell:
	return IslandShell.new()


func chart() -> Texture2D:
	return preload("res://island/island_map.jpg")

#endregion


func _ready() -> void:
	super()
	Dummy.ladders = shell.ladders
	for post in game.posts:
		add_child(TeamFlag.new(post))
	var boats := _karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)
	add_child(Davits.new(boats, Array(boats.map(func(boat: Kart) -> Transform3D: return _homes[_karts.find(boat)]), TYPE_TRANSFORM3D, "", null)))
	_lamp_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.radio_lamp.material_override = _lamp_on


func _add_screens() -> void:
	var text := BattleText.new()
	text.name = "BattleText"
	text.battle = self
	add_child(text)
	var screen := DeployScreen.new()
	screen.name = "DeployScreen"
	screen.battle = self
	add_child(screen)


func deploy_title(mine: FlagMatch.Player) -> String:
	return "Join the %s" % SoccerMatch.TEAMS[mine.team].trim_prefix("The ")


func home_of(team: int) -> Vector3:
	return IslandGround.land.ships[team]


func home_name() -> String:
	return "Ship"


func post_name(which: int) -> String:
	return IslandGround.land.post_names[which]


func shown() -> Rect2:
	return IslandGround.land.shown


func is_road(x: float, z: float) -> bool:
	return IslandGround.road_gap(x, z) < 2.5


func _new_brain() -> Node:
	return IslandBrain.new()


func _clear_up() -> void:
	raid.stop()
	for bridge in bridges:
		bridge.mend()


func is_ground(what: Node) -> bool:
	return what.get_parent() is IslandGround


func lowest_ground() -> float:
	return 0.15


func ground_height(x: float, z: float) -> float:
	return IslandGround.height(x, z)


func ground_color(x: float, z: float) -> Color:
	return IslandGround.land.cover(x, z)


func hit_sky(from: Vector3, to: Vector3, kind: Weapon.Shot, by: Dummy) -> Vector3:
	var hit := raid.hit(from, to, kind, by)
	if hit != Vector3.INF or kind == Weapon.Shot.BOMB:
		return hit
	var room := FLAK_REACH if kind == Weapon.Shot.FLAK else SHOT_REACH
	for plane in _planes:
		if not plane.is_aloft or by and (plane == by.kart or plane.driver and spares(by, plane.driver)):
			continue
		var near := Geometry3D.get_closest_point_to_segment(plane.global_position, from, to)
		if near.distance_to(plane.global_position) < room:
			if multiplayer.is_server():
				items.hit_plane(plane, kind, by)
			return near
	return Vector3.INF


func flying_against(team: int) -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	if raid.against == team:
		found = raid.flying()
	for plane in _planes:
		var pilot := game.player_of(plane.driver) if plane.is_aloft and plane.driver else null
		if pilot and pilot.team != team:
			found.append(PackedVector3Array([plane.global_position, plane.linear_velocity]))
	return found


## In the colors of whoever flies them, or of the ship they stand on.
func _paint_planes() -> void:
	for plane in _planes:
		var pilot := game.player_of(plane.driver) if plane.driver else null
		var home := _homes[_karts.find(plane)].origin
		if pilot:
			plane.team_paint = _paint_of(pilot.team)
		elif plane.global_position.distance_to(home) < 4.0:
			plane.team_paint = _paint_of(IslandShip.team_at(home)) if IslandShip.is_aboard(home) else null


func _paint_of(team: int) -> StandardMaterial3D:
	if team not in _team_paints:
		_team_paints[team] = StandardMaterial3D.new()
		_team_paints[team].albedo_color = SoccerMatch.COLORS[team]
		_team_paints[team].roughness = 0.6
	return _team_paints[team]


## The one that is out on the road from there to that flag, or null.
func bridge_out(from: Vector3, which: int) -> IslandBridge:
	var here := IslandGround.round_of(from.x, from.z).x
	var there: float = IslandGround.land.posts[which].x
	for bridge in bridges:
		var at := IslandGround.land.cut * bridge.side
		if not bridge.is_whole() and (here < at) != (there < at):
			return bridge
	return null


## The first bridge on the road from there to that flag, or null.
func bridge_between(from: Vector3, which: int) -> IslandBridge:
	var here := IslandGround.round_of(from.x, from.z).x
	var there: float = IslandGround.land.posts[which].x if which >= 0 else here
	var found: IslandBridge = null
	for bridge in bridges:
		var at := IslandGround.land.cut * bridge.side
		if (here < at) != (there < at) and (found == null or absf(here - at) < absf(here - IslandGround.land.cut * found.side)):
			found = bridge
	return found


func weld_cell() -> float:
	return 92.0


func loose_parts() -> Array[Node3D]:
	return [shell.radio_lamp, raid, mines]


func spot(slot: int) -> Vector3:
	return IslandShip.start(slot % 2, slot)


## Around a flag, or on the team's ship.
func start_of(team: int, where: int, number: int) -> Vector3:
	if where == FlagMatch.SHIP:
		return IslandShip.start(team, number)
	var turn := number * 2.4
	var at: Vector3 = shell.posts[where] + Vector3(cos(turn), 0, sin(turn)) * (6.0 + number % 3 * 2.0)
	return map.free_near(at) + Vector3.UP * 0.1


## Facing the island from the ship, and the lagoon from a flag.
func _facing(team: int, where: int, at: Vector3) -> float:
	return IslandShip.place(team).basis.get_euler().y if where == FlagMatch.SHIP else atan2(at.x - IslandGround.land.center.x, at.z - IslandGround.land.center.y)


func look_spots() -> Array[Vector3]:
	var found: Array[Vector3] = [IslandShip.start(0, 4) + Vector3.UP * 1.8, IslandShip.start(1, 4) + Vector3.UP * 1.8]
	for post in shell.posts:
		found.append(post + Vector3.UP * 4.0)
	return found


func coin_spots() -> Array:
	var found := []
	for i in 46:
		var by := lerpf(-1.0, 1.0, i / 45.0) * (IslandGround.land.posts[4].x + 0.03)
		var at := IslandGround.on_round(by, sin(i * 0.9) * 2.0, 0.9)
		at.y = maxf(at.y, IslandBridge.deck_at(at.x, at.z) + 0.9)
		found.append([at, Coins.GOLD if i % 6 == 3 else Coins.SILVER])
	return found


func ground_below(at: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 60.0, Dummy.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else IslandGround.on(at.x, at.z)


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var prize := PRIZE_DRAW if won < 0 else PRIZE_WIN if won == mine.team else PRIZE_LOSS
	coins.win(prize + PRIZE_CAPTURE * mine.captures + PRIZE_HIT * mine.hits)
	Feats.add(counts_as)
	if won == mine.team:
		Feats.add("island_wins")
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	if is_done(dummy):
		return
	if presses & PlayerInput.INTERACT and _is_at_radio(dummy):
		if multiplayer.is_server():
			raid.call_in(dummy)
		presses &= ~PlayerInput.INTERACT
	# That button shows the scores here.
	super(dummy, presses & ~PlayerInput.NEXT_KART)


func _is_at_radio(dummy: Dummy) -> bool:
	return dummy.state == Dummy.State.ON_FOOT and dummy.global_position.distance_to(shell.radio_at) < RADIO_REACH


func _process(delta: float) -> void:
	super(delta)
	_lamp_on.albedo_color = Color(0.3, 1.0, 0.35) if raid.is_ready() else Color(0.9, 0.15, 0.1)


func _physics_process(delta: float) -> void:
	super(delta)
	_paint_planes()
	for kart in _karts:
		if kart.stats.floats:
			# Runs aground on a beach.
			kart.is_in_sand = kart.is_on_ground() and kart.global_position.z < 180.0 and IslandGround.height(kart.global_position.x, kart.global_position.z) > -0.5
			kart.way_to_water = IslandGround.land.way_to_water(kart.global_position.x, kart.global_position.z)
