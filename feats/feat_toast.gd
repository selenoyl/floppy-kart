class_name FeatToast
extends CanvasLayer
## Slides in from the right when an achievement is done. The middle of the top is
## where the clock and the titles are.

const SECONDS := 4.2
const SIZE := Vector2(420, 84)
const TOP := 20.0
const EDGE := 20.0
## Below whatever else is in that corner: the coins, the dares, or who hit whom.
const TOP_WHEN_BUSY := 160.0

var _left := 0.0
var _card: Control
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sound.stream = preload("res://sounds/lap.wav")
	_sound.volume_db = -6.0
	add_child(_sound)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	if _card:
		_card.queue_free()
		_card = null
	if not Feats.fresh.is_empty():
		_show(Feats.fresh.pop_front())


func _show(feat: Array) -> void:
	_left = SECONDS
	_card = FeatCard.new()
	_card.size = SIZE
	add_child(_card)
	_card.show_feat(feat, true)
	var width := get_viewport().get_visible_rect().size.x
	var level: Variant = get_parent().get("_level")
	_card.position = Vector2(width + 10.0, TOP if level is RaceTrack or level is RollerRink or level is SoccerArena else TOP_WHEN_BUSY)
	var slide := _card.create_tween()
	slide.tween_property(_card, "position:x", width - SIZE.x - EDGE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_interval(SECONDS - 0.45 - 0.35)
	slide.tween_property(_card, "position:x", width + 10.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sound.play()
	# The coins are already paid. This only makes the counter say so.
	var coins := get_tree().get_first_node_in_group("coins") as Coins
	if coins:
		coins.changed.emit(feat[Feats.PAYS])
