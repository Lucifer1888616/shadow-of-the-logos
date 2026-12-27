class_name City
extends Level
## Downtown New Asterion: Central Asterion, Old Dominion (north-west) and Ashfield (south-east).

const PITCH := 34.0
const BLOCK := 22.0
const N := 3  # blocks from the centre to each edge

var quarter := false
## The quarter on the night the gardens burn.
var burning := false

func build() -> void:
	rng.seed = 2002 if not quarter else 7007
	if quarter:
		fog = [Color(0.34, 0.22, 0.24), 30.0, 110.0]
		ambient = Vector3(0.62, 0.52, 0.52)
		music = "music_sanctuary"
	if burning:
		fog = [Color(0.36, 0.14, 0.09), 26.0, 95.0]
		ambient = Vector3(0.66, 0.44, 0.38)
		music = "music_boss"
		for p in [Vector3(-20, 3, 30), Vector3(20, 3, 8), Vector3(-12, 3, -18), Vector3(18, 3, 40)]:
			lights.append([p, Color(1.0, 0.42, 0.08), 18.0])
	var edge := N * PITCH
	block(Vector3(0, -1, 0), Vector3(edge * 2 + 24, 2, edge * 2 + 24), "asphalt", 6.0, Color.WHITE, false)
	for i in range(-N, N):
		for j in range(-N, N):
			var c := Vector3((i + 0.5) * PITCH, 0, (j + 0.5) * PITCH)
			block(c + Vector3(0, -0.09, 0), Vector3(BLOCK + 3, 0.2, BLOCK + 3), "sidewalk", 4.0, Color.WHITE, false, false)
			if quarter and i >= -1 and i <= 0 and j >= -1 and j <= 0:
				continue
			_block(i, j, c)
	_boundary(edge)
	_street_life()
	if quarter:
		_temple()
		spawn = Vector3(0, 0.1, 90)
		spawn_yaw = 0.0
	else:
		_railway(edge)
		_clock_tower()
		spawn = Vector3(17, roofs_height_at(Vector3(17, 0, 17)) + 0.1, 17)
		spawn_yaw = PI * 0.25
	for i in 10 if not quarter else 5:
		var idx := (i * 7 + 3) % roofs.size()
		scroll("%s%d" % ["q" if quarter else "c", i], roofs[idx] + Vector3(3, 1.0, -3))
	for i in 6:
		health(roofs[(i * 11 + 5) % roofs.size()] + Vector3(-4, 0.8, 4))
	_gardens()
	finish()
	_living(edge)

## The sacred herb: rooftop gardens all over town, and the temple's own.
func _gardens() -> void:
	for k in range(0, roofs.size(), 3):
		var at := roofs[k]
		if at.y > 15.0 and quarter:
			continue
		for i in 4:
			Props.cannabis(decor(), at + Vector3(-5.5 + i * 1.2, 0, 6.0), rng.randf_range(1.0, 1.7))
	if not quarter:
		return
	for k in 16:
		var a := TAU * k / 16.0
		# Leave the four approaches to the courtyard open.
		if k % 4 != 0:
			Props.cannabis(decor(), Vector3(cos(a) * 21.5, 0, sin(a) * 21.5), rng.randf_range(1.6, 2.4))
	for x in [-9.0, -6.0, 6.0, 9.0]:
		Props.cannabis(decor(), Vector3(x, 0, -19.5), 2.6)
	# Harvest bundles on the market stalls.
	for k in 6:
		for i in 2:
			Props.cannabis(decor(), Vector3(-23.0 + k * 9.0 + i * 1.8, 0.95, 30.0), 0.55)

## People and traffic are added after the static city is baked.
func _living(edge: float) -> void:
	if burning:
		# Rooftop blazes out of reach, for the skyline.
		for k in range(1, roofs.size(), 4):
			var f := Hazards.Fire.new()
			f.level = self
			f.life = 100000.0
			f.radius = 2.2
			f.position = roofs[k] + Vector3(4, 0, -4)
			f.scale = Vector3.ONE * 2.2
			add_child(f)
		return
	if quarter:
		# Families at the market.
		for k in 9:
			var x := -24.0 + k * 6.0
			_walker([Vector3(x, 0.02, 33.0 + (k % 3)), Vector3(x + 9.0, 0.02, 34.0), Vector3(x + 7.0, 0.02, 41.0), Vector3(x - 2.0, 0.02, 40.0)], k)
		return
	var half := BLOCK * 0.5 + 0.9
	var k := 0
	for i in range(-2, 2):
		for j in range(-2, 2):
			var c := Vector3((i + 0.5) * PITCH, 0.02, (j + 0.5) * PITCH)
			var loop := [c + Vector3(-half, 0, -half), c + Vector3(half, 0, -half), c + Vector3(half, 0, half), c + Vector3(-half, 0, half)]
			if k % 2 == 0:
				loop.reverse()
			_walker(loop, k)
			k += 1
	# Traffic on the north-south streets only, so that lanes never cross.
	for street in [-PITCH, 0.0, PITCH]:
		for lane in [[-2.2, -1.0], [1.6, 1.0]]:
			var car := Traffic.Car.new()
			car.level = self
			car.heading = lane[1]
			car.edge = edge - 4.0
			car.speed = rng.randf_range(8.0, 11.0)
			car.position = Vector3(street + lane[0], 0.0, rng.randf_range(-80, 80))
			add_child(car)

func _walker(loop: Array, k: int) -> void:
	var walker := Traffic.Pedestrian.new()
	walker.level = self
	walker.path = loop
	walker.at = (k + 1) % loop.size()
	walker.position = loop[k % loop.size()]
	add_child(walker)

func roofs_height_at(p: Vector3) -> float:
	for r in roofs:
		if absf(r.x - p.x) < BLOCK * 0.5 and absf(r.z - p.z) < BLOCK * 0.5:
			return r.y
	return 0.0

func _block(i: int, j: int, c: Vector3) -> void:
	var tex: String
	var h: float
	if quarter:
		tex = ["sandstone", "brick_red", "brownstone", "sandstone"][rng.randi() % 4]
		h = rng.randf_range(8, 18)
	elif i < 0 and j < 0:
		tex = ["brownstone", "brick_dark", "brownstone"][rng.randi() % 3]
		h = rng.randf_range(10, 20)
	elif i >= 0 and j >= 0 and i + j >= 2:
		tex = ["brick_red", "brick_plain", "brick_dark"][rng.randi() % 3]
		h = rng.randf_range(7, 15)
	else:
		tex = ["office_blue", "office_tan", "office_green"][rng.randi() % 3]
		h = rng.randf_range(16, 36)
	h = roundf(h / 4.0) * 4.0
	var w := BLOCK - rng.randf_range(0.0, 3.0)
	var d := BLOCK - rng.randf_range(0.0, 3.0)
	if rng.randf() < 0.25:
		# Two towers with an alley between them.
		var h2 := maxf(8.0, h - 8.0)
		_building(c + Vector3(-6.5, 0, 0), Vector3(9, h, d), tex)
		_building(c + Vector3(6.5, 0, 0), Vector3(9, h2, d), tex)
		roofs.append(c + Vector3(-6.5, h, 0))
	else:
		_building(c, Vector3(w, h, d), tex)
		roofs.append(c + Vector3(0, h, 0))
		_roof_props(c + Vector3(0, h, 0), Vector2(w, d))

func _building(c: Vector3, s: Vector3, tex: String) -> void:
	block(c + Vector3(0, s.y * 0.5, 0), s, tex, 4.0)
	# Cornice.
	for side in [-1.0, 1.0]:
		block(c + Vector3(0, s.y + 0.15, side * (s.z * 0.5 - 0.25)), Vector3(s.x, 0.3, 0.5), "concrete", 4.0, Color.WHITE, false)
		block(c + Vector3(side * (s.x * 0.5 - 0.25), s.y + 0.15, 0), Vector3(0.5, 0.3, s.z - 1.0), "concrete", 4.0, Color.WHITE, false)
	block(c + Vector3(0, s.y + 0.02, 0), Vector3(s.x - 1.0, 0.04, s.z - 1.0), "roof", 4.0, Color.WHITE, false, false)

func _roof_props(at: Vector3, size: Vector2) -> void:
	var pick := rng.randi() % 5
	var corner := Vector3(size.x * 0.5 - 4.0, 0, size.y * 0.5 - 4.0)
	match pick:
		0:  # water tower
			var p := at + corner * Vector3(-1, 0, -1)
			Props.water_tower(decor(), p)
			_solid_box(p + Vector3(0, 4.2, 0), Vector3(3.3, 3.6, 3.3))
		1:  # billboard
			var tex: String = ["bill_video", "bill_phone", "bill_cafe", "bill_meridian", "bill_news", "bill_herb"][rng.randi() % 6]
			var p := at + Vector3(0, 0, -size.y * 0.5 + 2.0)
			block(p + Vector3(0, 4.0, 0), Vector3(10, 5, 0.5), "metal", 4.0)
			for x in [-4.0, 4.0]:
				deco(Vector3(0.3, 1.6, 0.3), p + Vector3(x, 0.8, 0), Mats.get_mat("metal"))
			sign_quad(tex, p + Vector3(0, 4.0, 0.3), Vector2(9.8, 4.8), 0.0)
			sign_quad(tex, p + Vector3(0, 4.0, -0.3), Vector2(9.8, 4.8), PI)
		2:  # stairwell
			block(at + corner * Vector3(1, 0, -1) + Vector3(0, 1.5, 0), Vector3(4, 3, 4), "brick_plain")
		_:
			for k in 2:
				block(at + Vector3(rng.randf_range(-6, 6), 0.6, rng.randf_range(-6, 6)), Vector3(2.2, 1.2, 1.6), "metal", 2.0)

## Collision with no visible box of its own.
func _solid_box(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	add_child(body)

func _boundary(edge: float) -> void:
	for s in [-1.0, 1.0]:
		var x := -edge
		while x < edge:
			for axis in 2:
				var h := rng.randf_range(30, 46)
				var p := Vector3(x + 17, h * 0.5, s * (edge + 16))
				var sz := Vector3(34, h, 14)
				if axis == 1:
					p = Vector3(p.z, p.y, p.x)
					sz = Vector3(14, h, 34)
				block(p, sz, "office_blue" if rng.randf() < 0.5 else "brick_dark", 6.0, Color(0.7, 0.7, 0.8), false)
			x += 34.0

func _car(p: Vector3, along_x: bool, col: Color) -> void:
	var kind: String = ["sedan", "sedan", "taxi", "van", "pickup"][rng.randi() % 5]
	var c := Props.car(decor(), kind, col)
	c.position = p
	c.rotation.y = (PI * 0.5 if along_x else 0.0) + (PI if rng.randf() < 0.5 else 0.0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.5, 4.3)
	cs.shape = box
	cs.position.y = 0.75
	body.add_child(cs)
	body.position = p
	body.rotation.y = c.rotation.y
	add_child(body)

func _street_life() -> void:
	var cols := [Color(0.55, 0.1, 0.1), Color(0.9, 0.7, 0.1), Color(0.15, 0.25, 0.5), Color(0.6, 0.62, 0.65), Color(0.1, 0.35, 0.25)]
	for i in range(-N + 1, N):
		for j in range(-N, N):
			if quarter and i == 0 and (j == -1 or j == 0):
				continue
			if rng.randf() < 0.55:
				_car(Vector3(i * PITCH + 4.0, 0, (j + 0.5) * PITCH + rng.randf_range(-8, 8)), false, cols[rng.randi() % 5])
			if rng.randf() < 0.35:
				_car(Vector3((j + 0.5) * PITCH + rng.randf_range(-8, 8), 0, i * PITCH - 4.0), true, cols[rng.randi() % 5])
	for i in range(-N + 1, N):
		for j in range(-N, N):
			var p := Vector3(i * PITCH - 5.4, 0, (j + 0.5) * PITCH + 6.0)
			Props.lamp(decor(), p)
			if (i * 3 + j) % 3 == 0:
				Props.hydrant(decor(), p + Vector3(0, 0, -11))
			if (i + j * 2) % 3 == 0:
				Props.bin(decor(), p + Vector3(-0.2, 0, -2))
			if (i - j) % 4 == 0:
				Props.bench(decor(), p + Vector3(-0.3, 0, 7))
			if (i + j) % 2 == 0:  # payphone
				var q := p + Vector3(0, 0, -5)
				deco(Vector3(0.8, 2.2, 0.15), q + Vector3(0, 1.1, -0.3), Mats.color(Color(0.1, 0.2, 0.5)))
				deco(Vector3(0.45, 0.6, 0.2), q + Vector3(0, 1.3, -0.15), Mats.color(Color(0.2, 0.2, 0.22)))
				deco(Vector3(0.9, 0.3, 0.7), q + Vector3(0, 2.3, 0), Mats.color(Color(0.15, 0.3, 0.7), 0.4))
			elif (i + j) % 3 == 0:  # newspaper box
				deco(Vector3(0.6, 1.1, 0.5), p + Vector3(0, 0.55, 3), Mats.color(Color(0.65, 0.12, 0.1)))
	# Shop fronts.
	var shops := ["bill_cafe", "bill_video", "bill_herb", "bill_phone", "bill_news"]
	for k in 14:
		var r := roofs[(k * 5 + 1) % roofs.size()]
		var side := 1.0 if k % 2 == 0 else -1.0
		sign_quad(shops[k % 5], Vector3(r.x, 3.2, r.z + side * (BLOCK * 0.5 + 0.06)), Vector2(6, 3), 0.0 if side > 0 else PI)

func _railway(edge: float) -> void:
	block(Vector3(0, 8.0, 0), Vector3(edge * 2, 0.8, 5.0), "metal", 4.0)
	for side in [-2.0, 2.0]:
		deco(Vector3(edge * 2, 0.15, 0.2), Vector3(0, 8.5, side * 0.5), Mats.color(Color(0.5, 0.45, 0.4)))
	var x := -edge + 8.0
	while x < edge:
		block(Vector3(x, 3.8, 0), Vector3(0.8, 7.6, 0.8), "metal", 2.0)
		x += 17.0
	for k in 3:
		block(Vector3(-20.0 + k * 11.5, 10.0, 0), Vector3(11, 3.0, 3.2), "office_tan", 4.0, Color(0.8, 0.9, 1.0))

func _clock_tower() -> void:
	# Old Dominion's clock tower, built in the street crossing so it can be seen from afar.
	var c := Vector3(-PITCH * 2.0, 0, -PITCH * 2.0)
	block(c + Vector3(0, 22, 0), Vector3(10, 44, 10), "brownstone", 4.0)
	block(c + Vector3(0, 45, 0), Vector3(10, 2, 10), "concrete")
	block(c + Vector3(0, 48, 0), Vector3(5, 4, 5), "brick_dark")
	deco(Vector3(0.5, 6, 0.5), c + Vector3(0, 53, 0), Mats.color(Color(0.85, 0.7, 0.25), 0.5))
	for k in 4:
		var yaw := k * PI * 0.5
		var out := Vector3(sin(yaw), 0, cos(yaw)) * 5.06
		var face := MeshKit.inst(MeshKit.prism(Vector2(2.4, 2.4), Vector2(2.4, 2.4), 0.08, 12), Mats.color(Color(0.92, 0.88, 0.7), 0.8), c + out + Vector3(0, 39, 0), self)
		face.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	points["tower"] = c + Vector3(3.5, 46.0, 3.5)
	points["tower_base"] = c

func _temple() -> void:
	# The courtyard: a ring of pillars around the fountain, the temple to the north.
	block(Vector3(0, -0.07, 0), Vector3(54, 0.18, 54), "sidewalk", 4.0, Color(1.15, 0.95, 0.72), false, false)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		var p := Vector3(cos(a) * 16.0, 0, sin(a) * 16.0)
		block(p + Vector3(0, 4, 0), Vector3(2.4, 8, 2.4), "temple_green", 2.4)
		block(p + Vector3(0, 8.3, 0), Vector3(3.2, 0.6, 3.2), "sandstone", 3.2)
	block(Vector3(0, 7, -25), Vector3(30, 14, 5), "temple_green", 4.0)
	block(Vector3(0, 14.6, -24), Vector3(34, 1.2, 8), "sandstone", 4.0)
	for x in [-12.0, -6.0, 6.0, 12.0]:
		block(Vector3(x, 7, -21), Vector3(1.6, 14, 1.6), "sandstone", 2.0)
	sign_quad("emblem", Vector3(0, 9, -22.4), Vector2(7, 7), 0.0)
	lights.append([Vector3(0, 5, -20), Color(0.9, 0.6, 0.2), 16.0])
	roofs.append(Vector3(0, 15.2, -24))
	# Market stalls.
	for k in 6:
		var p := Vector3(-22.0 + k * 9.0, 0, 30.0)
		block(p + Vector3(0, 0.5, 0), Vector3(3.6, 1.0, 1.6), "crate", 1.6)
		for x in [-1.7, 1.7]:
			deco(Vector3(0.14, 2.6, 0.14), p + Vector3(x, 1.3, -0.7), Mats.get_mat("crate"))
		deco(Vector3(4.0, 0.15, 2.4), p + Vector3(0, 2.7, 0), Mats.color([Color(0.6, 0.15, 0.12), Color(0.1, 0.45, 0.3), Color(0.75, 0.55, 0.15)][k % 3]))
	points["court"] = Vector3.ZERO
	points["market"] = Vector3(0, 0, 36)
