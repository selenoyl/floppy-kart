class_name WeaponSpot
extends Marker3D
## A place where a weapon lies. It comes back a while after someone loses it.

@export var kind := Item.Kind.CLUB
## Stands up in a rack instead of lying on the floor.
@export var is_rack := false

## Puts out another however many are in people's hands already.
@export var is_endless := false

## Until it is back.
@export var seconds := 5.0

var away_for := 0.0


func _ready() -> void:
	add_to_group("weapon_spots")
