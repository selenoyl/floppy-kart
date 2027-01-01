class_name KartStats
extends Resource
## Everything that makes one kart handle differently from another.
## Make a new kart by duplicating a file in karts/stats and changing the numbers.

enum Gun { NONE, MACHINE_GUN, CANNON, FLAK }

@export var display_name := "Kart"
@export var body_scene: PackedScene

@export_group("Driver")
## Where the driver's hips go, from the middle of the kart.
@export var seat := Vector3(0, 0.46, -0.06)
## How far the driver's knees bend, in radians. 0 is legs straight out.
@export_range(0.0, 2.0) var knee_bend := 1.3

## How far the driver can tip before the seat or sides stop them, in radians.
@export_range(0.0, 0.8) var most_lean_back := 0.13
@export_range(0.0, 0.8) var most_lean_sideways := 0.6

## Where passengers stand, from the middle of the kart. Where there is a gun on
## top, the first one mans it.
@export var riders: Array[Vector3] = []
## The passenger who sits on the back edge with their back to the driver, counted
## from 1. Their place in riders is what they sit on, not what they stand on.
@export var back_rider := 0
## What they hold on to, with their left and right hand.
@export var back_holds: Array[Vector3] = []
## Stands this much higher than a kart, before it is made bigger.
@export var legs := 0.0
## How much further out every set of wheels sits to stay clear of the body, for
## the front and then for the back. See tools/fit_wheels.gd.
@export var wheel_room := PackedFloat32Array()
## How big each set of wheels is here, from 1 for as big as anywhere else. Less
## where they would have to sit too far out.
@export var wheel_sizes := PackedFloat32Array()

@export_group("Speed")
## Metres per second.
@export var top_speed := 24.0
@export var reverse_speed := 9.0
## Metres per second, gained each second.
@export var acceleration := 14.0
@export var braking := 30.0
## How quickly the kart slows down when you let go of everything.
@export var coasting := 5.0

@export_group("Handling")
## Radians per second at low speed.
@export var turn_rate := 2.4
## Share of turn_rate left at top speed.
@export_range(0.1, 1.0) var high_speed_turn := 0.6
## How sharply the kart answers the steering.
@export var steer_response := 9.0
## Most sideways push the tires can give. Lower slides more.
@export var grip := 33.0

@export_group("Drift")
## How far the kart points into the corner while sliding, in radians.
@export_range(0.1, 1.2) var drift_angle := 0.55
## How much sharper the kart turns while drifting.
@export var drift_turn := 1.35
## How quickly steering tightens, widens or swaps a drift. 1 goes from straight
## to hard over in a second.
@export_range(0.5, 6.0) var drift_response := 2.4
## How quickly a drift straightens by itself when not steering.
@export_range(0.0, 3.0) var drift_ease := 0.8
## Top speed multiplier while boosting.
@export var boost_power := 1.35
## Upward speed of the little hop that starts a drift.
@export var hop := 2.6

@export_group("Vehicle")
## 1 is a kart. The wheels, the springs and the room it takes grow along.
@export_range(0.5, 3.0) var size := 1.0
## What its turret shoots. The body scene needs a Turret with a Barrel.
@export var gun := Gun.NONE
## Radians per second.
@export var turret_speed := 6.0
## How far up the gun goes, in radians.
@export var barrel_up := 0.75
## Whoever drives can't reach the gun.
@export var gun_needs_gunner := false
## How far behind the gun its gunner walks around it. 0 stays in one place.
@export var gunner_walks := 0.0
## Bolted to the ground. Only its gun turns, and whoever sits there with it.
@export var is_fixed := false
## The share of a bang or a shove that it shrugs off.
@export_range(0.0, 1.0) var armor := 0.0
## Treads can't be knocked off. Enough dents throw the driver out instead.
@export var has_treads := false
## Takes off when it is fast enough, and then goes where the driver looks.
@export var flies := false
## Drives on the sea, and only crawls on land.
@export var floats := false

## How hard it sends a soccer ball off.
@export_range(0.5, 2.0) var kick := 1.0

@export_group("Sound")
## Higher sounds smaller and angrier.
@export_range(0.4, 2.0) var engine_pitch := 1.0
## Hums and whines instead, and makes no noise while standing still.
@export var is_electric := false

@export_group("Weight and springs")
@export var mass := 180.0
## Bounces per second. Lower is softer.
@export var spring_frequency := 2.2
## 0 bounces forever, 1 does not bounce.
@export_range(0.0, 1.0) var spring_damping := 0.45
## How far the body leans in corners and under braking.
@export var lean := 0.12
