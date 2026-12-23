class_name LevelData
extends RefCounted

const GROUND_Y := 880.0
const LEVEL_WIDTH := 13800.0
const START_X := 220.0
const GOAL_X := 13480.0

static func build() -> Dictionary:
	var ground: Array[Vector2] = [
		Vector2(0, 1180),
		Vector2(1350, 2540),
		Vector2(2710, 4000),
		Vector2(4440, 5640),
		Vector2(6060, 7360),
		Vector2(7640, 8840),
		Vector2(9260, 10440),
		Vector2(10760, 11960),
		Vector2(12380, 13800),
	]

	var platforms: Array[Dictionary] = []
	_add_platform(platforms, 780.0, 790.0, 180.0)
	_add_platform(platforms, 2160.0, 750.0, 180.0)
	_add_platform(platforms, 2360.0, 690.0, 160.0)
	_add_platform(platforms, 3290.0, 760.0, 180.0)
	_add_platform(platforms, 3520.0, 690.0, 180.0)
	_add_platform(platforms, 4050.0, 780.0, 160.0)
	_add_platform(platforms, 4250.0, 705.0, 160.0)
	_add_platform(platforms, 5100.0, 745.0, 170.0)
	_add_platform(platforms, 6610.0, 760.0, 190.0)
	_add_platform(platforms, 6860.0, 690.0, 190.0)
	_add_platform(platforms, 7110.0, 760.0, 170.0)
	_add_platform(platforms, 8130.0, 750.0, 170.0)
	_add_platform(platforms, 8380.0, 680.0, 170.0)
	_add_platform(platforms, 9850.0, 750.0, 170.0)
	_add_platform(platforms, 10600.0, 790.0, 160.0)
	_add_platform(platforms, 11210.0, 765.0, 180.0)
	_add_platform(platforms, 11420.0, 690.0, 180.0)
	_add_platform(platforms, 11620.0, 760.0, 180.0)
	_add_platform(platforms, 12830.0, 760.0, 170.0)
	_add_platform(platforms, 13060.0, 690.0, 170.0)

	var movers: Array[Dictionary] = [
		{"x": 5740.0, "y": 820.0, "w": 190.0, "dx": 210.0, "dy": 0.0, "period": 3.6, "phase": 0.0},
		{"x": 8950.0, "y": 830.0, "w": 200.0, "dx": 0.0, "dy": -180.0, "period": 4.2, "phase": 0.0},
		{"x": 12050.0, "y": 810.0, "w": 190.0, "dx": 160.0, "dy": 0.0, "period": 3.4, "phase": 0.0},
	]

	var spikes: Array[Vector2] = [
		Vector2(1860.0, 130.0),
		Vector2(3690.0, 150.0),
		Vector2(4860.0, 150.0),
		Vector2(6640.0, 160.0),
		Vector2(8070.0, 150.0),
		Vector2(9780.0, 150.0),
		Vector2(11220.0, 170.0),
		Vector2(12850.0, 140.0),
	]

	var checkpoints: Array[Dictionary] = []
	_add_checkpoint(checkpoints, 140.0, 220.0)
	_add_checkpoint(checkpoints, 2860.0, 2880.0)
	_add_checkpoint(checkpoints, 5220.0, 5240.0)
	_add_checkpoint(checkpoints, 6260.0, 6280.0)
	_add_checkpoint(checkpoints, 7840.0, 7860.0)
	_add_checkpoint(checkpoints, 9460.0, 9480.0)
	_add_checkpoint(checkpoints, 10960.0, 10980.0)
	_add_checkpoint(checkpoints, 12500.0, 12520.0)

	var enemies: Array[Dictionary] = []
	_add_walker(enemies, 960.0, 880.0, 1110.0, 70.0, 1)
	_add_walker(enemies, 1560.0, 1490.0, 1760.0, 75.0, -1)
	_add_walker(enemies, 2300.0, 2270.0, 2470.0, 70.0, 1)
	_add_walker(enemies, 3060.0, 2980.0, 3260.0, 80.0, 1)
	_add_walker(enemies, 3500.0, 3370.0, 3600.0, 80.0, -1)
	_add_walker(enemies, 4600.0, 4520.0, 4780.0, 75.0, 1)
	_add_walker(enemies, 5460.0, 5330.0, 5580.0, 85.0, 1)
	_add_walker(enemies, 6400.0, 6360.0, 6570.0, 80.0, 1)
	_add_walker(enemies, 6960.0, 6900.0, 7090.0, 85.0, -1)
	_add_walker(enemies, 7960.0, 7925.0, 8010.0, 55.0, 1)
	_add_walker(enemies, 8420.0, 8290.0, 8600.0, 90.0, 1)
	_add_walker(enemies, 10100.0, 10010.0, 10210.0, 85.0, 1)
	_add_walker(enemies, 10300.0, 10270.0, 10420.0, 85.0, -1)
	_add_walker(enemies, 11110.0, 11050.0, 11180.0, 65.0, 1)
	_add_walker(enemies, 11600.0, 11550.0, 11830.0, 90.0, 1)
	_add_walker(enemies, 12700.0, 12620.0, 12780.0, 75.0, -1)
	_add_walker(enemies, 13160.0, 13100.0, 13240.0, 80.0, 1)
	_add_flyer(enemies, 8260.0, 640.0, 8110.0, 8530.0, 120.0, 28.0)
	_add_flyer(enemies, 10130.0, 615.0, 9880.0, 10360.0, 130.0, 24.0)
	_add_flyer(enemies, 11620.0, 605.0, 11440.0, 11840.0, 120.0, 30.0)
	_add_flyer(enemies, 13220.0, 620.0, 13000.0, 13360.0, 105.0, 26.0)

	var coins: Array[Vector2] = []

	# Section 1: start.
	_coin_row(coins, 430.0, 822.0, 6, 62.0)
	_coin_row(coins, 740.0, 735.0, 3, 55.0)
	_coin_arc(coins, 1200.0, 1335.0, 810.0, 105.0, 5)

	# Section 2: first enemy and first spikes.
	_coin_arc(coins, 1860.0, 1990.0, 800.0, 100.0, 5)
	_coin_row(coins, 2110.0, 695.0, 3, 56.0)
	_coin_row(coins, 2320.0, 635.0, 3, 50.0)
	_coin_arc(coins, 2560.0, 2700.0, 800.0, 100.0, 5)

	# Section 3: stairs of platforms and a stepped gap.
	_coin_row(coins, 3240.0, 705.0, 3, 50.0)
	_coin_row(coins, 3480.0, 635.0, 3, 50.0)
	_coin_arc(coins, 3690.0, 3840.0, 800.0, 100.0, 5)
	_coin_row(coins, 4010.0, 725.0, 3, 45.0)
	_coin_row(coins, 4200.0, 650.0, 3, 50.0)
	_coin_arc(coins, 4330.0, 4440.0, 790.0, 70.0, 3)

	# Section 4: checkpoint, brazier platform, first moving platform.
	_coin_row(coins, 4460.0, 822.0, 3, 56.0)
	_coin_arc(coins, 4860.0, 5010.0, 800.0, 100.0, 5)
	_coin_row(coins, 5060.0, 690.0, 3, 50.0)
	_coin_row(coins, 5270.0, 822.0, 3, 56.0)
	_coin_row(coins, 5700.0, 760.0, 6, 55.0)

	# Section 5: high coin route.
	_coin_row(coins, 6075.0, 822.0, 3, 56.0)
	_coin_row(coins, 6560.0, 705.0, 3, 50.0)
	_coin_row(coins, 6810.0, 635.0, 3, 50.0)
	_coin_row(coins, 7070.0, 705.0, 3, 50.0)
	_coin_arc(coins, 7380.0, 7625.0, 800.0, 100.0, 6)

	# Section 6: flyers, vertical lift.
	_coin_row(coins, 7660.0, 822.0, 2, 55.0)
	_coin_row(coins, 8085.0, 695.0, 3, 45.0)
	_coin_row(coins, 8335.0, 625.0, 3, 45.0)
	_coin_row(coins, 8640.0, 822.0, 3, 56.0)
	_coin_row(coins, 8900.0, 760.0, 5, 60.0)

	# Section 7: second checkpoint and long gap.
	_coin_row(coins, 9300.0, 822.0, 3, 56.0)
	_coin_row(coins, 9805.0, 695.0, 3, 45.0)
	_coin_arc(coins, 10470.0, 10730.0, 790.0, 95.0, 6)

	# Section 8: triple platform route.
	_coin_row(coins, 10790.0, 822.0, 2, 56.0)
	_coin_row(coins, 11165.0, 710.0, 3, 45.0)
	_coin_row(coins, 11375.0, 635.0, 3, 45.0)
	_coin_row(coins, 11580.0, 705.0, 3, 40.0)
	_coin_row(coins, 11830.0, 822.0, 2, 55.0)
	_coin_row(coins, 12020.0, 760.0, 5, 60.0)

	# Section 9: final stretch and the gate.
	_coin_row(coins, 12790.0, 705.0, 3, 45.0)
	_coin_row(coins, 13020.0, 635.0, 3, 45.0)
	_coin_row(coins, 13220.0, 822.0, 4, 62.0)

	return {
		"ground": ground,
		"platforms": platforms,
		"movers": movers,
		"spikes": spikes,
		"checkpoints": checkpoints,
		"enemies": enemies,
		"coins": coins,
	}

static func _add_platform(platforms: Array[Dictionary], x: float, y: float, w: float) -> void:
	platforms.append({"x": x, "y": y, "w": w})

static func _add_checkpoint(checkpoints: Array[Dictionary], x: float, spawn: float) -> void:
	checkpoints.append({"x": x, "spawn": spawn})

static func _add_walker(enemies: Array[Dictionary], x: float, min_x: float, max_x: float, speed: float, dir: int) -> void:
	enemies.append({
		"type": "walker",
		"x": x,
		"y": GROUND_Y,
		"min_x": min_x,
		"max_x": max_x,
		"speed": speed,
		"dir": dir,
	})

static func _add_flyer(enemies: Array[Dictionary], x: float, y: float, min_x: float, max_x: float, speed: float, amp: float) -> void:
	enemies.append({
		"type": "flyer",
		"x0": x,
		"y0": y,
		"x": x,
		"y": y,
		"min_x": min_x,
		"max_x": max_x,
		"speed": speed,
		"amp": amp,
		"phase": fposmod(x * 0.011 + y * 0.007, TAU),
	})

static func _coin_row(coins: Array[Vector2], x0: float, y: float, count: int, step: float) -> void:
	for i in count:
		coins.append(Vector2(x0 + float(i) * step, y))

static func _coin_arc(coins: Array[Vector2], x0: float, x1: float, y0: float, height: float, count: int) -> void:
	for i in count:
		var t: float = (float(i) + 0.5) / float(count)
		coins.append(Vector2(lerpf(x0, x1, t), y0 - height * 4.0 * t * (1.0 - t)))
