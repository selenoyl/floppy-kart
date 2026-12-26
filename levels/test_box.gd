extends Level
## The grey box where we find out whether the game is fun.

const START := Vector3(0, 1, 40)


func _enter_tree() -> void:
	super()
	for i in MOTOR_POOL.size():
		var kart: Kart = KART.instantiate()
		kart.name = "Vehicle%d" % i
		kart.stats = MOTOR_POOL[i]
		kart.position = Vector3(-20 - i * 6, 1.2, 40)
		$ParkedKarts.add_child(kart)


## Online players start side by side, behind the karts.
func spot(slot: int) -> Vector3:
	var side := 1 if slot % 2 else -1
	return START + Vector3(side * ((slot + 1) / 2) * 1.5, -0.9, 8)


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.FLOOR


func coin_spots() -> Array:
	var found := []
	for i in 24:
		var angle := i * TAU / 24.0
		found.append([Vector3(cos(angle) * 24.0, 0.9, 4.0 + sin(angle) * 14.0), Coins.GOLD if i % 6 == 0 else Coins.SILVER])
	return found


func _add_karts_for_everyone() -> void:
	for i in 5:
		var kart: Kart = KART.instantiate()
		kart.name = "Extra%d" % i
		kart.stats = garage[i % garage.size()]
		kart.position = Vector3([-10, 10, -15, 15, 20][i], 1, 44)
		$ParkedKarts.add_child(kart)


func _rescue_kart(kart: Kart) -> void:
	kart.place_at(START, 0.0)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(START + Vector3(0, 0, 4), 0.0)
