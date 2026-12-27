class_name Underground
extends Level
## The old subway under Ashfield, or the laboratory the Amphibinoids dug off it.
## North is -Z.

var lab := false
var safe := Vector3(0, 1.3, 30)

func build() -> void:
	rng.seed = 71
	has_sky = false
	kill_y = -8.0
	if lab:
		_laboratory()
	else:
		_subway()
	finish()

func _shell(half_w: float, z0: float, z1: float, height: float, wall: String, floor_tex: String, tint: Color) -> void:
	var mid := (z0 + z1) * 0.5
	var length := z0 - z1
	block(Vector3(0, -1, mid), Vector3(half_w * 2, 2, length), floor_tex, 4.0, tint, false)
	block(Vector3(0, height + 1, mid), Vector3(half_w * 2 + 4, 2, length + 4), "concrete", 4.0, tint.darkened(0.5), false)
	for x in [-half_w - 1, half_w + 1]:
		block(Vector3(x, height * 0.5, mid), Vector3(2, height, length + 4), wall, 4.0, tint, false)
	for z in [z0 + 1, z1 - 1]:
		block(Vector3(0, height * 0.5, z), Vector3(half_w * 2, height, 2), wall, 4.0, tint, false)

func _subway() -> void:
	music = "music_city"
	fog = [Color(0.07, 0.06, 0.08), 18.0, 80.0]
	ambient = Vector3(0.44, 0.4, 0.4)
	_shell(14.0, 44.0, -116.0, 11.0, "brick_plain", "concrete", Color.WHITE)
	# Platforms either side of two tracks.
	for x in [-10.5, 10.5]:
		block(Vector3(x, 0.6, -36), Vector3(7, 1.2, 160), "sidewalk", 4.0, Color.WHITE, false)
		block(Vector3(x - signf(x) * 3.4, 1.22, -36), Vector3(0.25, 0.05, 160), "crate", 2.0, Color(1.4, 1.2, 0.3), false, false)
	for z in range(30, -112, -14):
		for x in [-9.0, 9.0]:
			block(Vector3(x, 6.0, z), Vector3(1.0, 9.6, 1.0), "temple_green" if z < -80 else "concrete", 2.0, Color.WHITE, false)
		lights.append([Vector3(-12 if (z / 14) % 2 == 0 else 12, 6, z), Color(1.0, 0.72, 0.35), 15.0])
	for x in [-5.0, -2.0, 2.0, 5.0]:
		deco(Vector3(0.14, 0.14, 160), Vector3(x, 0.08, -36), Mats.color(Color(0.45, 0.4, 0.36)))
	for z in range(38, -112, -3):
		for x in [-3.5, 3.5]:
			deco(Vector3(2.4, 0.08, 0.6), Vector3(x, 0.04, z), Mats.color(Color(0.25, 0.17, 0.1)))
	sign_quad("bill_video", Vector3(-13.9, 4.0, -6), Vector2(6, 3), PI * 0.5)
	sign_quad("bill_phone", Vector3(13.9, 4.0, -34), Vector2(6, 3), -PI * 0.5)
	sign_quad("bill_herb", Vector3(-13.9, 4.0, -62), Vector2(6, 3), PI * 0.5)
	for i in 2:
		var train := Transit.Train.new()
		train.level = self
		train.x = -3.5 if i == 0 else 3.5
		train.heading = 1.0 if i == 0 else -1.0
		train.wait = 6.0 + i * 4.5
		add_child(train)
	for i in 3:
		scroll("s%d" % i, [Vector3(-12, 2.2, 20), Vector3(12, 2.2, -50), Vector3(0, 9.6, -90)][i])
	health(Vector3(12, 2.0, -20))
	health(Vector3(-12, 2.0, -76))
	spawn = Vector3(-10.5, 1.3, 36)
	points["platform"] = Vector3(-10.5, 1.2, -16)
	points["hatch"] = Vector3(10.5, 1.2, -108)

func _laboratory() -> void:
	music = "music_sanctuary"
	fog = [Color(0.03, 0.1, 0.08), 20.0, 80.0]
	ambient = Vector3(0.4, 0.52, 0.46)
	_shell(22.0, 36.0, -52.0, 13.0, "metal", "metal", Color(0.75, 0.95, 0.85))
	for z in [24.0, 2.0, -22.0, -42.0]:
		for x in [-20.0, 20.0]:
			lights.append([Vector3(x, 5, z), Color(0.2, 1.0, 0.55), 15.0])
			# Specimen tanks along the walls.
			deco(Vector3(2.2, 0.4, 2.2), Vector3(x, 0.2, z), Mats.get_mat("metal"))
			MeshKit.inst(MeshKit.loft([[4.2, 0.9, 0.9], [0.4, 0.9, 0.9]], 10), Mats.get_mat("white", false, Color(0.3, 1.0, 0.7, 0.4), 0.6), Vector3(x, 0, z), self)
			deco(Vector3(0.6, 2.2, 0.4), Vector3(x, 2.2, z), Mats.color(Color(0.1, 0.25, 0.2)))
	lights.append([Vector3(0, 9, -26), Color(0.7, 1.0, 0.8), 24.0])
	for x in [-12.0, 12.0]:
		for z in [10.0, -38.0]:
			block(Vector3(x, 4, z), Vector3(2, 8, 2), "temple_green", 2.0, Color.WHITE, false)
	for i in 3:
		scroll("l%d" % i, [Vector3(-20, 1.0, 32), Vector3(20, 1.0, -48), Vector3(0, 12.0, 10)][i])
	health(Vector3(-18, 0.8, -10))
	health(Vector3(18, 0.8, -30))
	spawn = Vector3(0, 0.1, 31)
	points["arena"] = Vector3(0, 0, -24)

func fell(p: Player) -> void:
	p.teleport(safe)
