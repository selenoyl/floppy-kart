class_name FeatsPage
extends VBoxContainer
## Every achievement, done ones first.

signal closed

const CARD := Vector2(452, 74)
const SCROLL_SPEED := 900.0


func _ready() -> void:
	$Back.pressed.connect(_close)


func open() -> void:
	show()
	for card in $Scroll/Grid.get_children():
		card.free()
	var done := Feats.ALL.filter(func(feat: Array) -> bool: return feat[Feats.ID] in Feats.done)
	var left := Feats.ALL.filter(func(feat: Array) -> bool: return feat[Feats.ID] not in Feats.done)
	for feat: Array in done + left:
		var card := FeatCard.new()
		card.custom_minimum_size = CARD
		$Scroll/Grid.add_child(card)
		card.show_feat(feat, feat in done)
	$Heading.text = "Achievements   %d / %d" % [done.size(), Feats.ALL.size()]
	$Scroll.scroll_vertical = 0
	$Back.grab_focus()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		$Scroll.scroll_vertical += roundi(Input.get_axis("ui_up", "ui_down") * SCROLL_SPEED * delta)


func _close() -> void:
	hide()
	closed.emit()
