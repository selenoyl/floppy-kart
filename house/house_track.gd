class_name HouseTrack
extends RaceTrack
## The Big House: four rooms of an ordinary home, for people about as tall as a thumb.

const JUMP_COINS := 6
## Empty karts lying about on the floor go back up to the road after this long.
const SECONDS_BEFORE_TIDYING := 6.0

## Metres along the road, height and metres to the right.
@export var flights_from := PackedVector3Array()

## Karts someone has driven this race, and how long they have been lying off the road.
var _lost := {}


func _ready() -> void:
	var flights := []
	for i in range(0, flights_from.size(), 4):
		flights.append({from = flights_from[i], to = flights_from[i + 1], look_from = flights_from[i + 2], look_to = flights_from[i + 3]})
	$RaceCamera.flights = flights
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	if _race.phase != Race.Phase.RACING:
		_lost.clear()
		return
	for kart in _karts:
		if kart.driver:
			_lost[kart] = 0.0
		elif kart in _lost:
			_lost[kart] = 0.0 if _road.has_on_it(kart.global_position) else _lost[kart] + delta
			if _lost[kart] > SECONDS_BEFORE_TIDYING:
				_lost[kart] = 0.0
				_rescue_kart(kart)


## It is a wild one.
func malfunction_share() -> float:
	return 0.35


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "The cat wants to play"


func malfunction_seconds() -> float:
	return HousePlaytime.SECONDS


func begin_malfunction(malfunction: Malfunction) -> void:
	var playtime := HousePlaytime.new()
	playtime.level = self
	malfunction.add_child(playtime)
	$Meow.play()


## Down to the pillows and up again to the dresser.
func _jump_coins() -> Array:
	var found := []
	var bed: Vector3 = $Mattress/Middle.global_position
	var goal: Vector3 = $Mattress.goal
	var seconds: float = $Mattress.seconds
	var speed: Vector3 = $Mattress.speed_to(bed, goal)
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	for i in JUMP_COINS:
		var time := seconds * (i + 1.0) / (JUMP_COINS + 1.0)
		var share := time / seconds
		var spot := bed.lerp(goal, share)
		spot.y = bed.y + speed.y * time - gravity * time * time / 2.0
		found.append([spot, Coins.RED if i == JUMP_COINS / 2 else Coins.GOLD])
	return found
