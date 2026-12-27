class_name Harbor
extends Level
## Iron Harbor at night: the quay, a container yard, a warehouse and cranes.
## North is -Z; the water is to the east.

const WATER_X := 36.0

func build() -> void:
	rng.seed = 1888
	music = "music_city"
	fog = [Color(0.08, 0.15, 0.19), 28.0, 100.0]
	ambient = Vector3(0.46, 0.5, 0.62)
	kill_y = -3.0
	for p in [Vector3(0, 6, 40), Vector3(-18, 6, 12), Vector3(18, 6, -4), Vector3(-6, 7, -40), Vector3(12, 7, -48), Vector3(20, 6, 22)]:
		lights.append([p, Color(1.0, 0.62, 0.22), 17.0])
		Props.lamp(decor(), Vector3(p.x, 0, p.z))
	# Quay, with a lip over the water.
	block(Vector3((WATER_X - 46.0) * 0.5, -1, -8), Vector3(WATER_X + 46.0, 2, 156), "concrete", 6.0, Color(0.8, 0.82, 0.86), false)
	block(Vector3(WATER_X - 0.4, 0.15, -8), Vector3(0.8, 0.3, 156), "metal", 3.0, Color.WHITE, false)
	# The black water.
	block(Vector3(WATER_X + 30, -2.6, -8), Vector3(60, 0.2, 156), "metal", 9.0, Color(0.18, 0.34, 0.45), false, false)
	# Town side and ends.
	for z in range(-72, 70, 24):
		block(Vector3(-50, 12, z), Vector3(10, 24 + (z % 5), 24), "brick_dark" if z % 48 == 0 else "brick_plain", 6.0, Color(0.7, 0.7, 0.8), false)
	for z in [72.0, -88.0]:
		block(Vector3(-5, 10, z), Vector3(82, 20, 4), "brick_dark", 6.0, Color(0.6, 0.62, 0.72), false)
	# Gate fence, with the way in left open.
	for x in [-27.0, 21.0]:
		block(Vector3(x, 1.8, 32), Vector3(36 if x < 0 else 30, 3.6, 0.4), "metal", 2.0)
	sign_quad("bill_meridian", Vector3(-12, 5.2, 32.3), Vector2(7, 3.5), 0.0)
	# Container stacks: cover for sneaking, and steps to the sky.
	var paints := [Color(0.75, 0.25, 0.2), Color(0.2, 0.45, 0.7), Color(0.25, 0.55, 0.3), Color(0.8, 0.65, 0.2)]
	for spot in [[-18, 20, 1], [-6, 16, 2], [8, 20, 1], [20, 14, 2], [-16, 4, 2], [2, 2, 1], [14, 0, 1], [26, 4, 1], [-22, -12, 1], [-6, -10, 2], [10, -12, 2], [24, -16, 1]]:
		for h in spot[2]:
			block(Vector3(spot[0], 1.3 + h * 2.6, spot[1]), Vector3(6.5, 2.6, 2.8), "metal", 2.0, paints[rng.randi() % 4])
		roofs.append(Vector3(spot[0], spot[2] * 2.6, spot[1]))
	# The warehouse: open-fronted, with a roof to crawl on from either side.
	for x in [-20.0, 20.0]:
		block(Vector3(x, 6, -42), Vector3(1, 12, 30), "brick_red", 4.0)
	block(Vector3(0, 6, -57), Vector3(41, 12, 1), "brick_red", 4.0)
	for x in [-14.5, 14.5]:
		block(Vector3(x, 6, -27), Vector3(10, 12, 1), "brick_red", 4.0)
	block(Vector3(0, 10, -27), Vector3(19, 4, 1), "brick_red", 4.0, Color.WHITE, false)
	block(Vector3(0, 12.4, -42), Vector3(41, 0.8, 31), "roof", 4.0, Color.WHITE, false)
	sign_quad("bill_herb", Vector3(0, 10, -26.4), Vector2(8, 4), 0.0)
	for x in [-16.0, 16.0]:
		for k in 3:
			block(Vector3(x, 0.75, -36 - k * 5), Vector3(2.4, 1.5, 2.4), "crate", 1.5)
	# Cranes over the yard and the dock.
	for c in [Vector3(30, 0, 22), Vector3(-30, 0, -2), Vector3(30, 0, -34)]:
		block(c + Vector3(0, 11, 0), Vector3(1.4, 22, 1.4), "metal", 2.0, Color(1.0, 0.75, 0.2))
		block(c + Vector3(-signf(c.x) * 9.0, 21.5, 0), Vector3(20, 1.0, 1.0), "metal", 2.0, Color(1.0, 0.75, 0.2))
	# A freighter riding alongside.
	block(Vector3(WATER_X + 9, 1.0, -14), Vector3(12, 7, 46), "metal", 4.0, Color(0.35, 0.22, 0.22))
	block(Vector3(WATER_X + 9, 7.0, 0), Vector3(8, 5, 10), "office_tan", 4.0)
	block(Vector3(WATER_X + 9, 11.0, -1), Vector3(3, 3, 3), "brick_red", 3.0)
	for i in 3:
		scroll("h%d" % i, [Vector3(-6, 6.2, 16), Vector3(0, 13.8, -46), Vector3(30, 23.0, 22)][i])
	health(Vector3(-28, 0.8, 8))
	health(Vector3(26, 0.8, -46))
	spawn = Vector3(0, 0.1, 58)
	spawn_yaw = 0.0
	points["gate"] = Vector3(0, 0, 36)
	points["yard"] = Vector3(0, 0, 8)
	points["warehouse"] = Vector3(0, 0, -40)
	points["dock"] = Vector3(4, 0, -20)
	finish()

func fell(p: Player) -> void:
	p.teleport(Vector3(WATER_X - 6.0, 0.1, clampf(p.global_position.z, -60.0, 60.0)))
	p.damage(12.0, p.global_position, true)
	p.toast("Cold water. Back on the quay.")
