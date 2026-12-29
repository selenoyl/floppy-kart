class_name GhostOpening
extends GhostStart
## While the players watch the film, the robots are out driving already. Nobody
## gets shoved off their place meanwhile, or in the first few seconds after.

var level: StuntBowl

var _left := SECONDS


func _physics_process(delta: float) -> void:
	if not level.is_opening():
		_left -= delta
	super(delta)


func _is_running() -> bool:
	return true


func _is_early() -> bool:
	return _left > 0.0


func _let_through() -> void:
	var played := level.played_karts()
	var karts := level.all_karts()
	for i in karts.size():
		for j in i:
			if karts[i] in played or karts[j] in played:
				_let_pair_through(karts[i], karts[j])
