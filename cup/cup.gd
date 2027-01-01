class_name Cup
extends RefCounted
## A Grand Prix: four races, and points that add up. The host, or a player
## alone, keeps the score.

const RACES := 4
## Fewer racers than this and the podium looks silly.
const LEAST_RACERS := 4
const RULE_CHANCE := 0.4
## Online, the standings stay up this long.
const SECONDS_BETWEEN := 12.0

class Entry:
	## A connection id, or -1 minus the slot of an AI racer.
	var id: int
	var slot: int
	var points := 0
	## How many of those came from the last race.
	var won := 0
	var look := 0

var maps: Array[int] = []
var rules: Array[HouseRule.Kind] = []
## How many races are over.
var done := 0
## Seconds until the next race, or below 0 when nobody is looking at the
## standings. Alone it stays at 0.
var left := -1.0
## By id, like Race.points_so_far.
var points := {}
var standings: Array[Entry] = []


## A random order. With fewer than four maps open, some come round again.
static func draw(open_maps: Array) -> Cup:
	var cup := Cup.new()
	var races := open_maps.filter(Tracks.has_race)
	while cup.maps.size() < RACES:
		var more := races.duplicate()
		more.shuffle()
		if more.size() > 1 and cup.maps and more[0] == cup.maps[-1]:
			more.reverse()
		cup.maps.append_array(more)
	cup.maps.resize(RACES)
	var used: Array[HouseRule.Kind] = []
	for which in cup.maps:
		var has_one := Settings.house_rules and randf() < RULE_CHANCE and used.size() < RACES - 1
		cup.rules.append(HouseRule.one_for(which, used) if has_one else HouseRule.Kind.NONE)
		if cup.rules[-1] != HouseRule.Kind.NONE:
			used.append(cup.rules[-1])
	return cup


func is_over() -> bool:
	return done >= RACES


func is_between() -> bool:
	return left >= 0.0


## A race is over. Whoever isn't in it any more is out.
func count(race: Race) -> void:
	done += 1
	standings.clear()
	var racers := race.racers.duplicate()
	racers.sort_custom(func(a: Race.Racer, b: Race.Racer) -> bool: return a.points > b.points or a.points == b.points and a.place < b.place)
	for racer: Race.Racer in racers:
		var entry := Entry.new()
		entry.id = racer.id if racer.id > 0 else -1 - racer.slot
		entry.slot = racer.slot
		entry.points = racer.points
		entry.won = racer.points_won
		entry.look = racer.dummy.look if is_instance_valid(racer.dummy) else 0
		standings.append(entry)


func forget(id: int) -> void:
	points.erase(id)
	standings = standings.filter(func(entry: Entry) -> bool: return entry.id != id)


## What an AI racer in this slot wore in the last race, or -1.
func look_of_robot(slot: int) -> int:
	for entry in standings:
		if entry.id == -1 - slot:
			return entry.look
	return -1


## 1 for the winner, or 0 for someone who wasn't there.
func place_of(id: int) -> int:
	for i in standings.size():
		if standings[i].id == id:
			return i + 1
	return 0


func pack() -> PackedInt64Array:
	var packed := PackedInt64Array([done, roundi(left * 10.0)])
	for i in RACES:
		packed.append_array([maps[i], rules[i]])
	for entry in standings:
		packed.append_array([entry.id, entry.slot, entry.points, entry.won, entry.look])
	return packed


static func unpack(packed: PackedInt64Array) -> Cup:
	if packed.is_empty():
		return null
	var cup := Cup.new()
	cup.done = packed[0]
	cup.left = packed[1] / 10.0
	for i in RACES:
		cup.maps.append(packed[2 + i * 2])
		cup.rules.append(packed[3 + i * 2] as HouseRule.Kind)
	for at in range(2 + RACES * 2, packed.size(), 5):
		var entry := Entry.new()
		entry.id = packed[at]
		entry.slot = packed[at + 1]
		entry.points = packed[at + 2]
		entry.won = packed[at + 3]
		entry.look = packed[at + 4]
		cup.standings.append(entry)
	return cup
