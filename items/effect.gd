extends Node3D
## A bang, a peck, a bonk, a punch, someone coming apart, a plunger landing or bubble wrap popping. Removes
## itself.

const SOUNDS: Array[AudioStream] = [
	preload("res://sounds/bang.wav"), null, preload("res://sounds/honk.wav"), preload("res://sounds/plunk.wav"),
	preload("res://sounds/pop.wav"), preload("res://sounds/bonk.wav"), preload("res://sounds/clang.wav"),
	preload("res://sounds/jab.wav"), preload("res://sounds/haymaker.wav"),
	preload("res://sounds/burst.wav"), preload("res://sounds/grumble.wav"),
	preload("res://sounds/wheel.wav"), null, preload("res://sounds/slip.wav"), preload("res://sounds/airbag.wav"),
	preload("res://sounds/thud.wav"), preload("res://sounds/strike.wav"), preload("res://sounds/haymaker.wav"),
	preload("res://sounds/splat.wav"), preload("res://sounds/boing.wav"), preload("res://sounds/fixed.wav"),
	preload("res://sounds/clang.wav"), preload("res://sounds/fore.wav"), preload("res://sounds/squawk.wav"),
	preload("res://sounds/blast.wav"), preload("res://sounds/plunk.wav"), preload("res://sounds/nope.wav"), preload("res://sounds/nope.wav"),
	preload("res://sounds/pop.wav"), preload("res://sounds/pop.wav"),
	preload("res://sounds/donk.wav"), preload("res://sounds/splat.wav"), preload("res://sounds/ignite.wav"), null,
	preload("res://sounds/strike.wav"), preload("res://sounds/splash.wav"), preload("res://sounds/plunk.wav"),
	preload("res://sounds/thwop.wav"), preload("res://sounds/clang.wav"), preload("res://sounds/squawk.wav"),
	preload("res://sounds/spur.wav"), preload("res://sounds/whistle.wav"), preload("res://sounds/boom.wav"), preload("res://sounds/burst.wav"),
	preload("res://sounds/crash.wav"), preload("res://sounds/spur.wav"), preload("res://sounds/bang.wav"), preload("res://sounds/nope.wav"), preload("res://sounds/goal_horn.wav"),
]
const BONKS: Array[String] = ["BONK!", "BOING!", "THWACK!", "OOF!", "FWUMP!", "SPROING!", "SPLAT!", "DOINK!", "WHEEE!", "BA-DUMP!"]
const JABS: Array[String] = ["BIFF!", "BAP!", "BOP!", "THWIP!", "SMACK!"]
const BURSTS: Array[String] = ["KABLOOEY!", "SOME ASSEMBLY REQUIRED", "WARRANTY VOID", "TO BITS!"]
const HAYMAKERS: Array[String] = ["POW!", "KAPOW!", "WALLOP!", "GOODNIGHT!", "KERBLAM!", "NAP TIME!"]
const SHOUTS: Array[String] = ["HEY!", "YOU BLINKED AT ME!", "SAY THAT AGAIN!", "THAT'S MY LANE!", "I SAW THAT!", "OUTSIDE. NOW.", "NICE HELMET, DOOFUS!", "YOU BUMPED MY COUSIN!"]
## What pops up for the rest, if anything.
const WORDS := {
	Items.Event.WHEEL: ["THERE GOES A WHEEL!", "PTOING!", "THREE'S PLENTY!", "THAT WAS LOAD-BEARING!"],
	Items.Event.SLIP: ["WHOOPS!", "SLICK!", "WHOA-OA-OA!"],
	Items.Event.AIRBAG: ["FWOOMP!", "SAFETY FIRST!"],
	Items.Event.STOMP: ["WHAM!", "SQUISH!"],
	Items.Event.BOWLED: ["STRIKE!", "GUTTERED!", "SPLIT!"],
	Items.Event.GLOVE: ["SOCKO!", "SPECIAL DELIVERY!", "PA-DOW!"],
	Items.Event.SPLAT: ["SPLAT!", "DESSERT!", "CREAMED!"],
	Items.Event.SPROING: ["SPROING!"],
	Items.Event.ARM: ["I NEED THAT!", "DISARMED!", "NEED A HAND?", "MY ARM!"],
	Items.Event.LEG: ["HOP TO IT!", "MY LEG!", "ONE LEFT!", "LEGLESS!"],
	Items.Event.POT: ["PLOP!", "SUNK!", "NICE SHOT!", "SHARK!"],
	Items.Event.SCRATCH: ["SCRATCH!", "WRONG BALL!"],
	Items.Event.TOO_SOON: ["TOO SOON!", "NOT THE BLACK ONE!"],
	Items.Event.CLANG: ["CLANG!", "DENIED!", "BLOCKED!", "TRY AGAIN!"],
	Items.Event.FORE: ["FORE!", "HOLE IN ONE!", "NICE DRIVE!", "INTO THE ROUGH!"],
	Items.Event.SQUAWK: ["SQUEAK!", "BAWK!", "HONK?"],
	Items.Event.GLUED: ["STUCK!", "BEST FRIENDS!", "BONDED FOR LIFE!", "THAT'S NOT COMING OFF!"],
	Items.Event.IGNITE: ["LIFTOFF!", "BAD IDEA!", "NO LICENSE!", "WHERE ARE THE BRAKES?"],
	Items.Event.SWATTED: ["SWATTED!", "MIND THE BLADES!", "RETURN TO SENDER!", "THWACK!"],
	Items.Event.SPLASH: ["SPLASH!", "WATER HAZARD!", "PLUS ONE STROKE!", "BLOOP!"],
	Items.Event.HOLED: ["PLUNK!", "HOLE IN ONE!", "SUNK IT!"],
	Items.Event.SPAT: ["PTOOEY!", "FOOMP!", "SPECIAL DELIVERY!"],
	Items.Event.TRAIN: ["CHOO!", "ALL ABOARD!", "RIGHT ON TIME!", "MIND THE TRAIN!", "EXPRESS DELIVERY!"],
	Items.Event.TRAFFIC: ["HONK!", "ROAD RAGE!", "MERGED!", "USE YOUR BLINKER!", "BEEP BEEP!", "FENDER BENDER!", "SPLAT!"],
	Items.Event.CLOSE_CALL: ["CLOSE ONE!", "WHEW!", "NYOOM!", "TOO CLOSE!"],
	Items.Event.TRAMPLED: ["TRAMPLED!", "BUKAWK!", "BIG BIRD!", "FOWL!"],
	Items.Event.OVERBOARD: ["OVERBOARD!", "AND STAY OUT!", "TAKING OUT THE TRASH!", "BON VOYAGE!"],
	Items.Event.WRECKED: ["TANKS FOR NOTHING!", "NO TANKS!", "TANKED!", "ABANDON SHIP!"],
	Items.Event.FIXED: ["GOOD AS NEW-ISH!", "NOT TO CODE!"],
}
## No point in showing the small stuff to people further away than this.
const SEEN_FROM := 110.0


func _ready() -> void:
	$Stars.mesh = StarMesh.small()


func show_event(what: Items.Event, which := -1) -> void:
	$Sound.stream = SOUNDS[what]
	# Tennis balls come too fast for the big bang.
	if what == Items.Event.SHOT and Items.shot_kind(which) == Weapon.Shot.BALL:
		$Sound.stream = preload("res://sounds/thwop.wav")
	$Sound.pitch_scale = randf_range(0.92, 1.1)
	$Sound.volume_db = 4.0 if what in [Items.Event.BANG, Items.Event.BURST, Items.Event.AIRBAG, Items.Event.KABOOM, Items.Event.WRECKED] else -4.0
	$Sound.play()
	if what == Items.Event.BANG:
		$Foam.emitting = true
		$Cans.emitting = true
	if what in [Items.Event.BANG, Items.Event.BURST, Items.Event.KABOOM, Items.Event.WRECKED, Items.Event.CRUMP]:
		$Flash.show()
		var tween := create_tween()
		tween.tween_property($Flash, "scale", Vector3.ONE * (4.0 if what in [Items.Event.BANG, Items.Event.KABOOM] else 2.4 if what == Items.Event.CRUMP else 1.6), 0.09).from(Vector3.ONE * 0.5)
		tween.tween_property($Flash, "scale", Vector3.ZERO, 0.12)
		tween.tween_callback($Flash.hide)
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(global_position) < SEEN_FROM:
		$Stars.emitting = what in [Items.Event.TRAFFIC, Items.Event.BONK, Items.Event.JAB, Items.Event.HAYMAKER, Items.Event.UNMOVED, Items.Event.BURST, Items.Event.BOWLED, Items.Event.GLOVE, Items.Event.STOMP, Items.Event.FORE, Items.Event.CLANG, Items.Event.SWATTED, Items.Event.TRAIN, Items.Event.GOLD]
		$Puffs.emitting = what in [Items.Event.TRAFFIC, Items.Event.BONK, Items.Event.JAB, Items.Event.HAYMAKER, Items.Event.BURST, Items.Event.BANG, Items.Event.PECK, Items.Event.AIRBAG, Items.Event.STOMP, Items.Event.SPROING, Items.Event.FORE, Items.Event.SPAT, Items.Event.TRAIN, Items.Event.TRAMPLED, Items.Event.KABOOM, Items.Event.WRECKED, Items.Event.CRUMP] or what == Items.Event.SHOT and Items.shot_kind(which) == Weapon.Shot.NUTS or what == Items.Event.IGNITE
		$Springs.emitting = what in [Items.Event.BONK, Items.Event.HAYMAKER, Items.Event.BURST, Items.Event.BANG, Items.Event.WHEEL, Items.Event.SPROING, Items.Event.FIXED]
		$Cream.emitting = what in [Items.Event.SPLAT, Items.Event.SPLASH]
		$Bolts.emitting = what in [Items.Event.TRAFFIC, Items.Event.KABOOM, Items.Event.WRECKED, Items.Event.WHEEL, Items.Event.FIXED, Items.Event.TRAIN]
		$Feathers.emitting = what == Items.Event.TRAMPLED
	if what == Items.Event.AIRBAG:
		_puff_up()
	if what == Items.Event.GOLD:
		$Stars.amount = 5
	if what == Items.Event.JAB:
		$Stars.amount = 5
		$Puffs.amount = 6
	if what in WORDS:
		_show_word(WORDS[what].pick_random())
	elif what == Items.Event.SHOUT:
		_show_word(SHOUTS.pick_random())
	elif what == Items.Event.BURST:
		$Bolts.emitting = true
		_show_word(BURSTS.pick_random())
	elif what == Items.Event.PECK:
		$Feathers.emitting = true
	elif what == Items.Event.BONK:
		_show_word(BONKS.pick_random())
	elif what == Items.Event.UNMOVED:
		_show_word("SHE'S FINE")
	elif what == Items.Event.JAB:
		_show_word(JABS.pick_random())
	elif what == Items.Event.HAYMAKER:
		_show_word(HAYMAKERS.pick_random())
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)


## Only for show: a kart met a chicken.
func show_chicken() -> void:
	$Sound.stream = preload("res://sounds/cluck.wav")
	$Sound.pitch_scale = randf_range(0.85, 1.25)
	$Sound.play()
	$Feathers.emitting = true
	_show_word(["BAWK!", "BUKAWK!", "FOWL PLAY!", "WHY DID IT CROSS?", "CLUCK!"].pick_random())
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)


## The airbag itself, there and gone.
func _puff_up() -> void:
	$Bag.show()
	var tween := create_tween()
	tween.tween_property($Bag, "scale", Vector3.ONE * 3.4, 0.1).from(Vector3.ONE * 0.3)
	tween.tween_property($Bag, "scale", Vector3.ONE * 3.0, 0.25).set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property($Bag, "scale", Vector3(0.6, 0.05, 0.6), 0.35)
	tween.tween_callback($Bag.hide)


## A comic book word that pops up and floats off.
func _show_word(word: String) -> void:
	$Word.text = word
	# Off to one side, so two at once can both be read.
	$Word.position = Vector3(randf_range(-1.2, 1.2), 0.3, 0.0)
	$Word.show()
	$Word.modulate = Color.from_hsv(randf_range(0.04, 0.15), 0.85, 1.0)
	var tween := create_tween()
	tween.tween_property($Word, "scale", Vector3.ONE, 0.16).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property($Word, "position:y", 1.6, 1.0).set_ease(Tween.EASE_OUT)
	tween.tween_property($Word, "scale", Vector3.ONE * 0.01, 0.15)
	tween.tween_callback($Word.hide)
