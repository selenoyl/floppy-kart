class_name Feats
## Achievements: what there is, what has been done, and how far along the rest
## are. Kept in user://feats.cfg.

const FILE := "user://feats.cfg"

## Each is: what to call it in files and on Steam, its name, what to do, what to
## count, how many it takes, and what it pays. "?" hides it until it is done.
const ALL := [
	["race_1", "Roadworthy", "Finish a race", "races", 1, 25],
	["race_10", "Frequent Crasher", "Finish 10 races", "races", 10, 100],
	["race_50", "High Mileage", "Finish 50 races", "races", 50, 300],
	["win_1", "Best in Test", "Win a race", "wins", 1, 50],
	["win_10", "Quality Assured", "Win 10 races", "wins", 10, 250],
	["podium_5", "Passed Inspection", "Finish in the top 3 five times", "podiums", 5, 75],
	["last", "Participation Sticker", "Finish last out of 8 or more", "lasts", 1, 50],
	["win_20", "Chaos Control", "Win a race of 20", "big_wins", 1, 300],
	["full_house", "Full House", "Finish a race of 20", "big_races", 1, 100],
	["belted", "Seat Belt Certified", "Finish a race without falling out", "clean_races", 1, 75],
	["rocket_5", "Lead Foot", "Boost off the line 5 times", "rocket_starts", 5, 50],
	["trick_25", "Show-off", "Do 25 tricks", "tricks", 25, 75],
	["stack_3", "Stack Overflow", "Run 3 boosts at once", "most_boosts", 3, 75],
	["fast", "Terminal Velocity", "Go 80 mph", "top_speed", 80, 100],
	["air", "Hang Time", "Stay in the air for 3 seconds in a kart", "longest_air", 3, 75],
	["drift", "Sideways Is Forwards", "Drift for 5 minutes in all", "drift_seconds", 300, 100],
	["miles", "Road Trip", "Drive 50 miles", "miles", 50, 300],
	["three", "Tricycle", "Drive 15 seconds with a wheel missing", "three_wheels", 15, 50],
	["bare", "Barely a Kart", "Lose 3 wheels at once", "most_wheels_lost", 3, 100],
	["trained", "Certified Dummy", "Finish training", "trained", 1, 50],
	["punch_1", "First Contact", "Punch someone", "punches", 1, 10],
	["punch_100", "Percussive Maintenance", "Land 100 punches", "punches", 100, 100],
	["knock_1", "Lights Out", "Knock someone out", "knockouts", 1, 25],
	["knock_50", "Night Shift", "Knock out 50", "knockouts", 50, 200],
	["pieces_1", "Some Disassembly Required", "Punch someone to pieces", "blowups", 1, 50],
	["pieces_25", "Disassembly Line", "Punch 25 to pieces", "blowups", 25, 250],
	["launch_1", "Right of Way", "Launch someone with your kart", "launches", 1, 25],
	["launch_100", "Pedestrian Problem", "Launch 100", "launches", 100, 200],
	["steal_1", "Grand Theft Kart", "Pull a driver out and take their kart", "steals", 1, 50],
	["steal_20", "Repo Man", "Take 20 karts", "steals", 20, 200],
	["chicken_1", "Why Did It Cross?", "Hit a chicken. It's fine.", "chickens", 1, 25],
	["chicken_50", "Poultry in Motion", "Hit 50 chickens. They're fine.", "chickens", 50, 150],
	["zero", "Immovable Object", "Punch Subject Zero", "zeros", 1, 50, "?"],
	["fall_1", "Crash Test", "Get knocked over", "falls", 1, 10],
	["fall_100", "It's a Living", "Get knocked over 100 times", "falls", 100, 100],
	["apart", "Spare Parts", "Come to pieces", "times_apart", 1, 25],
	["hop", "Hopalong", "Hop 50 yards on one leg", "hop_yards", 50, 75],
	["pie", "Just Desserts", "Take a pie in the face", "pies", 1, 25],
	["every_item", "One of Everything", "Hold all 14 powerups", "kinds_held", 14, 150],
	["gun", "Armed and Floppy", "Find a gun hidden on a track", "guns_found", 1, 50],
	["ball_100", "Drive-By", "Hit 100 karts with tennis balls", "kart_balls", 100, 100],
	["jet", "No License", "Light a jetpack", "jets", 1, 50],
	["high", "Test Pilot", "Climb 30 feet with a jetpack", "jet_feet", 30, 100],
	["glued", "Bonded", "Get superglued to someone", "glued", 1, 25],
	["broke_it", "Have You Tried Turning It Off", "Set off a malfunction", "malfunctions", 1, 75],
	["oops", "Out of Bounds", "Leave the building the wrong way", "falls_out", 1, 25, "?"],
	["hole_1", "Hole in One", "Drive into a hole", "holes", 1, 25],
	["hole_18", "Back Nine", "Go down 18 holes", "holes", 18, 150],
	["swat", "Gone With the Windmill", "Get swatted by the windmill", "swats", 1, 25],
	["fore", "Fore!", "Get flattened by a giant golf ball", "fores", 1, 25],
	["splash", "Water Hazard", "End up in the pond", "splashes", 1, 25],
	["golf_1", "Under Par", "Finish a race on the mini golf course", "golf_races", 1, 100],
	["west_1", "High Noonish", "Finish a race in Boomtown", "west_races", 1, 100],
	["army_1", "Honorable Discharge", "Finish a race at Camp Crumple", "army_races", 1, 100],
	["mine_1", "Fool's Gold", "Finish a race in Crumple Mine", "mine_races", 1, 100],
	["shaft_10", "Rock Bottom", "Fall down the shaft 10 times", "shafts", 10, 100],
	["rails", "Off the Rails", "Cross the shaft on the cart rails", "rail_rides", 1, 75],
	["ore_cart", "Cart Blanche", "Get hit by an ore cart", "ore_carts", 1, 50],
	["stamped", "Rubber Stamped", "Get flattened by the stamp mill", "stamped", 1, 50],
	["space_1", "Rock Bottom", "Finish a race on Nowhere Rock", "space_races", 1, 100],
	["space_drift_1", "Somebody Fetch Me", "Drive off Nowhere Rock's road into space", "space_drifts", 1, 100],
	["space_drift_25", "Free-Floating", "Drift away into space 25 times", "space_drifts", 25, 500],
	["space_launch_10", "Express Delivery", "Get thrown by the ore launcher 10 times", "ore_launches", 10, 250],
	["space_laser_1", "Medium Rare", "Get caught in a mining laser", "lasered", 1, 100],
	["space_drill_1", "Boring Accident", "Get hit by the big drill", "drilled", 1, 100],
	["house_1", "Home Sweet Home", "Finish a race in the Big House", "house_races", 1, 100],
	["bed_10", "No Jumping on the Bed", "Bounce off the bed 10 times", "bed_bounces", 10, 75],
	["toast", "Light Brown, Please", "Get launched by the toaster", "toasted", 1, 25],
	["vacuum", "This Sucks", "Get swallowed by the robot vacuum", "vacuumed", 1, 25],
	["paw", "Cat Toy", "Get swatted by the cat 5 times", "pawed", 5, 50],
	["tank", "Tank You", "Drive a tank", "tanks", 1, 25],
	["tank_flat", "Flat Out", "Knock 10 people down with a tank or a humvee", "flattened", 10, 75],
	["shot_25", "Friendly Fire", "Shoot down 25 racers", "shot_down", 25, 75],
	["shot_250", "Career Soldier", "Shoot down 250 racers", "shot_down", 250, 250],
	["snipe_10", "Scoped Out", "Hit 10 people with the long rifle", "sniped", 10, 100],
	["long_shot", "Long Shot", "Hit somebody from more than 100 meters away", "long_shots", 1, 150],
	["plane", "Frequent Flyer", "Drive through the cargo plane 10 times", "planes", 10, 75],
	["boom", "Burned Bridges", "Be the one who lights the fuse", "bridges", 1, 100],
	["boom_ride", "Blast Radius", "Be on the bridge when it blows", "bridge_blasts", 1, 100],
	["leap_10", "Leap of Faith", "Clear the giant jump 10 times", "giant_leaps", 10, 150],
	["train", "Loco Motion", "Get hit by the train", "trains", 1, 50],
	["saloon_10", "Last Call", "Drive through the saloon 10 times", "saloons", 10, 75],
	["tree_1", "Branch Manager", "Finish a race in the treehouse", "tree_races", 1, 100],
	["tree_fall_10", "Autumn", "Fall out of the tree 10 times", "tree_falls", 10, 75],
	["highway_1", "Merge", "Finish a race on the highway", "highway_races", 1, 100],
	["close_25", "Lane Splitter", "Squeeze past traffic 25 times", "close_calls", 25, 100],
	["close_200", "Defensive Driving", "Squeeze past traffic 200 times", "close_calls", 200, 250],
	["roadkill_1", "Oncoming", "Get hit by a car", "roadkills", 1, 25],
	["semi_10", "Bug on a Windshield", "Get hit by 10 trucks or buses", "semis", 10, 100],
	["toll_20", "Toll Evasion", "Smash through 20 toll gates", "tolls", 20, 75],
	["bay_1", "Out of Office", "Finish a race at Whiplash Bay", "bay_races", 1, 100],
	["wave_5", "Wipeout", "Get swept away by the big wave 5 times", "waves", 5, 75],
	["crab_10", "Pinch Hitter", "Get thrown by a crab 10 times", "crabs", 10, 75],
	["moon_1", "One Small Step", "Finish a race at Lunar Impact", "moon_races", 1, 100],
	["abduct_5", "Take Me to Your Leader", "Get abducted 5 times", "abductions", 5, 75],
	["mouse_10", "Pest Control", "Get thrown by a giant mouse 10 times", "mice", 10, 75],
	["fondue_5", "Dipped", "Fall into the fondue 5 times", "fondues", 5, 50],
	["geyser_10", "Thar She Blows", "Get launched by a geyser 10 times", "geysers", 10, 75],
	["fling_10", "Branching Out", "Get flung by the giant branch 10 times", "flings", 10, 100],
	["hive", "Buzz Off", "Upset the bees", "hives", 1, 25],
	["owl", "Who Did That?", "Get hit by the owl", "owls", 1, 50],
	["soccer_1", "Kickoff", "Finish a match in the Dummy Dome", "soccer_matches", 1, 100],
	["soccer_win_10", "Home Team", "Win 10 matches", "soccer_wins", 10, 150],
	["goal_1", "Top Corner", "Score a goal", "goals", 1, 25],
	["goal_50", "Golden Boot", "Score 50 goals", "goals", 50, 250],
	["hat_trick", "Hat Trick", "Score 3 goals in one match", "match_goals", 3, 100],
	["saves_10", "Human Airbag", "Make 10 saves", "saves", 10, 100],
	["own_goal", "Team Player", "Score for the other team", "own_goals", 1, 25],
	["island_1", "Beachhead", "Finish a battle on Crash Island", "island_matches", 1, 100],
	["island_win_10", "Island Time", "Win 10 battles", "island_wins", 10, 150],
	["flag_1", "Finders Keepers", "Take a flag in a battle", "flag_captures", 1, 50],
	["flag_25", "Flag Collector", "Take 25 flags", "flag_captures", 25, 250],
	["flag_guard_10", "Not On My Watch", "Take out 10 enemies at a flag you hold", "flag_defenses", 10, 100],
	["island_hits_100", "Recall Notice", "Take out 100 enemies in battles", "island_hits", 100, 200],
	["planes_5", "Clear Skies", "Shoot down 5 planes", "planes_downed", 5, 100],
	["bridges_5", "Bridge Club", "Blow up 5 bridges", "bridges_downed", 5, 100],
	["mines_3", "Watch Your Step", "Send 3 vehicles flying with landmines", "mined_rides", 3, 100],
	["snow_1", "Brain Freeze", "Finish a battle on Cold Snap", "snow_matches", 1, 100],
	["big_drop", "Look Out Below", "Fly off the ski jump on Cold Snap", "ski_jumps", 1, 50],
	["city_1", "House Hunting", "Finish a battle in Wreckingham", "city_matches", 1, 100],
	["city_win_5", "Key to the City", "Win 5 battles in Wreckingham", "city_wins", 5, 150],
	["floor_hits_10", "Room With a View", "Take out 10 enemies who are a floor below you", "floor_hits", 10, 100],
	["fort_1", "Scrappy", "Finish a defense of Fort Scrap", "fort_matches", 1, 100],
	["fort_win", "Irreplaceable", "Hold Fort Scrap to the last wave", "fort_wins", 1, 200],
	["fort_full", "Not a Drop", "Hold Fort Scrap without losing any oil", "full_tanks", 1, 250],
	["fort_wave_10", "Overtime", "Get past wave 10 at Fort Scrap", "best_wave", 10, 200],
	["replaced_250", "Return to Sender", "Take out 250 Replacements", "replaced", 250, 200],
	["giants_5", "The Bigger They Are", "Bring down 5 giants", "giants_felled", 5, 150],
	["mechs_5", "Heavy Recycling", "Scrap 5 mechs", "mechs_scrapped", 5, 150],
	["crushed_20", "Pressing Matters", "Flatten 20 Replacements with the crusher", "crushed", 20, 150],
	["bunker_10", "Arms Deal", "Buy 10 upgrades in the bunker at Fort Scrap", "bunker_buys", 10, 100],
	["boards_25", "Nailed It", "Nail up 25 boards", "boards_nailed", 25, 75],
	["armory_1", "Armed and Floppy", "Buy something at the armory", "armory_buys", 1, 25],
	["mines_owned", "Ground Rules", "Buy landmines", "mine_levels", 1, 50],
	["golden_gun", "Golden Gun", "Max out a gun at the armory", "golden_guns", 1, 300],
	["golden_guns_5", "Midas Crush", "Turn all 5 guns to gold", "golden_guns", 5, 1000],
	["raid_5", "Friends in High Places", "Call in 5 air raids", "air_raids", 5, 100],
	["rink_1", "Ice Breaker", "Finish a match at the roller rink", "rink_matches", 1, 100],
	["rink_win_10", "Disco Never Died", "Win 10 matches at the roller rink", "rink_wins", 10, 150],
	["rink_hits_50", "Couples Skate", "Knock out 50 people at the roller rink", "rink_hits", 50, 150],
	["rink_points", "Glide and Prejudice", "Score 25,000 points in one match at the roller rink", "rink_points", 25000, 150],
	["loop_1", "Lunch Optional", "Drive through a loop in the Stunt Bowl", "loops", 1, 25],
	["loop_50", "Fruit Loops", "Go upside down 50 times in the Stunt Bowl", "loops", 50, 150],
	["hoop_10", "Show Pony", "Jump through 10 hoops", "hoops", 10, 75],
	["drift_5", "Sideways Is a Direction", "Hold a drift for 5 seconds in the Stunt Bowl", "longest_drift", 5, 75],
	["bus_1", "Bus Pass", "Clear the buses in the Stunt Bowl", "bus_jumps", 1, 50],
	["strike_5", "Perfect Game", "Bowl 5 strikes with a kart", "strikes", 5, 100],
	["stunt_3000", "Crowd Pleaser", "Land a stunt combo worth 3,000 points", "best_stunt", 3000, 100],
	["stunt_10000", "Stunt Double", "Land a stunt combo worth 10,000 points", "best_stunt", 10000, 250],
	["golden_50", "Carpal Tunnel", "Fire 50 boosts from one golden wheel", "golden_sprees", 1, 150],
	["overboard", "Bon Voyage", "Get thrown off the track in a fight", "overboards", 1, 50],
	["mini_1", "Short Game", "Sink a golf ball behind the Break Room", "putts", 1, 25],
	["mini_ace", "Teacher's Pet", "Get a hole in one behind the Break Room", "aces", 1, 75],
	["mini_round", "Country Club Member", "Play all 12 holes behind the Break Room", "golf_rounds", 1, 100],
	["golfer", "Bad Etiquette", "Hit a golfer in the middle of their game", "golfers", 1, 25],
	["regular", "Regular", "Go to the Break Room 5 times", "visits", 5, 25],
	["pool_25", "Pool Shark", "Sink 25 balls", "balls_sunk", 25, 100],
	["blackjack_1", "Beat the House", "Win a hand of blackjack", "blackjack_wins", 1, 25],
	["blackjack_25", "Card Sharp", "Win 25 hands of blackjack", "blackjack_wins", 25, 100],
	["blackjack_21", "Natural", "Get dealt a blackjack", "blackjacks", 1, 50],
	["dealer", "Hit Me", "Punch the blackjack dealer", "dealers", 1, 25],
	["slots_50", "One-Armed Bandit", "Pull the lever of a slot machine 50 times", "pulls", 50, 50],
	["slots_jackpot", "Three Heads Are Better", "Hit the jackpot on a slot machine", "jackpots", 1, 250],
	["slots_shaken", "Exact Change", "Punch some coins out of a slot machine", "shaken", 1, 50],
	["poker_1", "Dealt In", "Win a hand of poker", "poker_wins", 1, 25],
	["poker_25", "Poker Face", "Win 25 hands of poker", "poker_wins", 25, 100],
	["poker_straight", "Straight Face", "Win at poker with a straight or better", "poker_straights", 1, 100],
	["poker_300", "High Roller", "Have 300 coins in front of you at the poker table", "poker_stacks", 1, 150],
	["pool_win", "Cleared the Table", "Win a game of pool", "pool_wins", 1, 150],
	["tune", "DJ Dummy", "Pick a tune on the jukebox", "tunes", 1, 10],
	["buy_1", "New Look", "Buy something to wear", "clothes", 1, 25],
	["buy_25", "Fashion Victim", "Own 25 things to wear", "clothes", 25, 250],
	["dressed", "Dressed to Kill", "Wear something in all 6 places at once", "worn_at_once", 6, 100],
	["painted", "Paint Job", "Change your color", "dyes", 1, 25],
	["wheels", "Reinvented", "Buy a set of wheels", "wheel_sets", 1, 25],
	["wheels_all", "Big Wheel", "Own every set of wheels", "wheel_sets", 12, 400],
	["showroom", "Brand Loyalty", "Buy a kart from a factory", "showroom_karts", 1, 150],
	["tuned", "Fully Tuned", "Max out a kart upgrade", "best_upgrade", 3, 150],
	["coins_100", "Pocket Change", "Collect 100 coins", "coins", 100, 25],
	["coins_5000", "Loaded", "Collect 5000 coins", "coins", 5000, 300],
	["friend", "Two Dummies", "Finish a race with a friend", "friend_races", 1, 50],
	["hosted", "Host With the Most", "Host a race for friends", "hosted_races", 1, 50],
	["fine_print", "The Fine Print", "Read the credits to the end", "credits_read", 1, 50, "?"],
]
enum { ID, NAME, WHAT, COUNTS, GOAL, PAYS, HIDDEN }

## How many of each thing so far.
static var counts := {}
## Ids of the ones that are done.
static var done := {}
## Done but not shown on screen yet, oldest first.
static var fresh: Array = []

static var _is_changed := false
## The ones that go with each count.
static var _by_count := {}


static func load_saved() -> void:
	var file := ConfigFile.new()
	if not Settings.keeps_changes or file.load(FILE) != OK:
		return
	counts = file.get_value("feats", "counts", {})
	done.clear()
	for id: String in file.get_value("feats", "done", []):
		done[id] = true


static func save() -> void:
	Dares.save()
	if not _is_changed or not Settings.keeps_changes:
		return
	var file := ConfigFile.new()
	file.set_value("feats", "counts", counts)
	file.set_value("feats", "done", done.keys())
	if Watchdog.save(file, FILE) == OK:
		_is_changed = false


## This many more of something.
static func add(what: String, amount := 1.0) -> void:
	Dares.note(what, amount, false)
	_set_count(what, counts.get(what, 0.0) + amount)


## Remembers the most of something at one time.
static func reach(what: String, amount: float) -> void:
	Dares.note(what, amount, true)
	if amount > counts.get(what, 0.0):
		_set_count(what, amount)


static func _set_count(what: String, amount: float) -> void:
	counts[what] = amount
	_is_changed = true
	if _by_count.is_empty():
		for feat: Array in ALL:
			_by_count.get_or_add(feat[COUNTS], []).append(feat)
	for feat: Array in _by_count.get(what, []):
		if amount >= feat[GOAL] and feat[ID] not in done:
			done[feat[ID]] = true
			fresh.append(feat)
			Wallet.add(feat[PAYS])
			Wallet.save()
			save()


## Shows a notice the way achievements are shown.
static func announce(title: String, text: String) -> void:
	fresh.append(["", title, text, "", 1, 0])


## From 0 to 1.
static func progress(feat: Array) -> float:
	return 1.0 if feat[ID] in done else clampf(counts.get(feat[COUNTS], 0.0) / feat[GOAL], 0.0, 1.0)
