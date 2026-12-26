extends Area3D
## Gives any kart that drives over it a boost.

@export var seconds := 0.9


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var kart := body as Kart
	if kart and not kart.is_puppet:
		kart.boost_left = maxf(kart.boost_left, seconds)
