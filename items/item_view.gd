extends Node3D
## Shows what a dummy is carrying or using, on its shoulder and around its kart.

var _shown := Item.Kind.NONE
var _was_wrapped := false

@onready var _dummy: Dummy = owner


func _process(_delta: float) -> void:
	var kind := _dummy.item
	if _dummy.is_blowing:
		kind = Item.Kind.BLOWER
	elif _dummy.is_fizzing:
		kind = Item.Kind.SODA
	if kind != _shown:
		_shown = kind
		for old in $Hold.get_children():
			old.queue_free()
		if kind != Item.Kind.NONE:
			var model := Item.MODELS[kind].instantiate()
			model.scale = Vector3.ONE * 0.62
			$Hold.add_child(model)
	$Wind.emitting = _dummy.is_blowing
	$Fizz.emitting = _dummy.is_fizzing
	if _dummy.is_blowing != $Blower.playing:
		$Blower.playing = _dummy.is_blowing
	if _dummy.is_blowing or _dummy.is_fizzing:
		var way := Items.way_of(_dummy)
		var up := _dummy.kart.global_basis.y if _dummy.kart else Vector3.UP
		# These already turn with the body, which leans about, so point them
		# in the right direction instead.
		$Hold.global_basis = Basis.looking_at(way, up)
		$Wind.global_basis = $Hold.global_basis
		$Fizz.global_basis = $Hold.global_basis
	else:
		$Hold.basis = Basis.IDENTITY
	$Bubble.visible = _dummy.is_wrapped
	if _dummy.is_wrapped:
		$Bubble.global_position = _dummy.kart.get_global_transform_interpolated().origin + Vector3.UP * 0.55 if _dummy.kart else global_position
	if _dummy.is_wrapped != _was_wrapped:
		_was_wrapped = _dummy.is_wrapped
		$Pop.stream = preload("res://sounds/shield.wav") if _was_wrapped else preload("res://sounds/pop.wav")
		$Pop.play()
