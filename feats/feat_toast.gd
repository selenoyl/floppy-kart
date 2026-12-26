class_name FeatToast
extends CanvasLayer
## Slides in from the top when an achievement is done.

const SECONDS := 4.2
const SIZE := Vector2(420, 84)
const TOP := 20.0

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
	var middle := (get_viewport().get_visible_rect().size.x - SIZE.x) / 2.0
	_card.position = Vector2(middle, -SIZE.y - 10.0)
	var slide := _card.create_tween()
	slide.tween_property(_card, "position:y", TOP, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_interval(SECONDS - 0.45 - 0.35)
	slide.tween_property(_card, "position:y", -SIZE.y - 10.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sound.play()
	# The coins are already paid. This only makes the counter say so.
	var coins := get_tree().get_first_node_in_group("coins") as Coins
	if coins:
		coins.changed.emit(feat[Feats.PAYS])
