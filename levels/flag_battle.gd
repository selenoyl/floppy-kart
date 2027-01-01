class_name FlagBattle
extends Battle
## Two teams and five flags: what every map with those has in common.

const PRIZE_WIN := 60
const PRIZE_DRAW := 35
const PRIZE_LOSS := 20
const PRIZE_CAPTURE := 10
const PRIZE_HIT := 2

## What Feats counts when it is over, and when it is won. See Tracks.MATCHES.
var counts_as := "island_matches"
var wins_as := "island_wins"


func _ready() -> void:
	super()
	for post in game.posts:
		add_child(TeamFlag.new(post))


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


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var prize := PRIZE_DRAW if won < 0 else PRIZE_WIN if won == mine.team else PRIZE_LOSS
	coins.win(prize + PRIZE_CAPTURE * mine.captures + PRIZE_HIT * mine.hits)
	Feats.add(counts_as)
	if won == mine.team:
		Feats.add(wins_as)
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	# That button shows the scores here.
	super(dummy, presses & ~PlayerInput.NEXT_KART)
