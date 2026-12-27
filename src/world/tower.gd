class_name Tower
extends Level
## Meridian Tower: three setbacks to climb, each with a terrace to fight on.

const TIERS := [[24.0, 24.0], [18.0, 48.0], [12.0, 72.0]]  # width, top

func build() -> void:
	rng.seed = 404
	music = "music_city"
	fog = [Color(0.14, 0.13, 0.24), 45.0, 150.0]
	ambient = Vector3(0.52, 0.52, 0.68)
	block(Vector3(0, -1, 0), Vector3(150, 2, 150), "sidewalk", 6.0, Color(0.8, 0.82, 0.9), false)
	var base := 0.0
	for tier in TIERS:
		var w: float = tier[0]
		var top: float = tier[1]
		block(Vector3(0, (base + top) * 0.5, 0), Vector3(w, top - base, w), "office_blue", 4.0, Color(0.9, 0.92, 1.05))
		block(Vector3(0, top + 0.02, 0), Vector3(w - 0.6, 0.04, w - 0.6), "roof", 4.0, Color.WHITE, false, false)
		for s in [-1.0, 1.0]:
			deco(Vector3(w, 0.25, 0.25), Vector3(0, top + 0.12, s * w * 0.5), Mats.color(Color(0.75, 0.66, 0.32), 0.4))
			deco(Vector3(0.25, 0.25, w), Vector3(s * w * 0.5, top + 0.12, 0), Mats.color(Color(0.75, 0.66, 0.32), 0.4))
		base = top
	sign_quad("bill_meridian", Vector3(0, 66, 6.06), Vector2(10, 5), 0.0)
	sign_quad("bill_meridian", Vector3(0, 66, -6.06), Vector2(10, 5), PI)
	# The offices around it, for swinging.
	for spot in [[-42, -36], [42, -34], [-44, 6], [44, 10], [-38, 44], [40, 42], [0, -50]]:
		var h := roundf(rng.randf_range(22.0, 46.0) / 4.0) * 4.0
		block(Vector3(spot[0], h * 0.5, spot[1]), Vector3(18, h, 18), "office_tan" if rng.randf() < 0.5 else "office_green", 4.0)
		roofs.append(Vector3(spot[0], h, spot[1]))
	for z in [-70.0, 70.0]:
		block(Vector3(0, 20, z), Vector3(150, 40, 6), "brick_dark", 8.0, Color(0.6, 0.62, 0.8), false)
		block(Vector3(z, 20, 0), Vector3(6, 40, 150), "brick_dark", 8.0, Color(0.6, 0.62, 0.8), false)
	for x in [-18.0, 18.0]:
		for k in 4:
			Props.lamp(decor(), Vector3(x, 0, 18.0 + k * 8.0))
	scroll("m0", Vector3(10.5, 25.0, -10.5))
	scroll("m1", Vector3(-7.5, 49.0, -7.5))
	scroll("m2", Vector3(0, 46.5, -50))
	health(Vector3(-10.5, 24.8, 0))
	health(Vector3(7.5, 48.8, 0))
	spawn = Vector3(0, 0.1, 52)
	points["plaza"] = Vector3(0, 0, 24)
	points["first"] = Vector3(0, 24.0, 10.5)
	points["second"] = Vector3(0, 48.0, 7.5)
	points["crown"] = Vector3(0, 72.0, 3.5)
	finish()
