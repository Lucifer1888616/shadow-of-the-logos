class_name Sheets
## What the model viewer draws.

static func figure(v, outfit: String, x: float, yaw: float, bulk := 1.0, anim := "idle", y := 0.0) -> Humanoid:
	var h := Humanoid.new().build(outfit, bulk)
	h.position = Vector3(x, y, 0)
	h.rotation.y = yaw
	v.stage.add_child(h)
	h.play(anim)
	return h

static func render(v) -> void:
	# The camera looks towards -Z, so a yaw of PI faces it.
	for i in 4:
		figure(v, "suit", -2.4 + i * 1.6, [PI, PI * 0.75, PI * 0.5, 0.0][i], 1.04)
	await v.shot("a_hero", Vector3(0, 1.2, 7.2), Vector3(0, 0.95, 0))
	v.clear()
	var cast := [["thug", 1.0], ["gunner", 0.95], ["brute", 1.45], ["jackal", 1.5], ["civ", 0.95]]
	for i in cast.size():
		figure(v, cast[i][0], -3.2 + i * 1.6, PI * 0.85, cast[i][1])
	await v.shot("b_cast", Vector3(0, 1.3, 9.0), Vector3(0, 1.0, 0))
	v.clear()
	var suits := ["unmasked", "suit_classic", "suit_emerald", "suit_pleiadian", "suit_kemetic", "suit_obsidian"]
	for i in suits.size():
		figure(v, suits[i], -3.75 + i * 1.5, PI * 0.88, 1.04)
	await v.shot("c_costumes", Vector3(0, 1.3, 9.4), Vector3(0, 1.0, 0))
	v.clear()
	for i in 4:
		figure(v, ["suit", "unmasked", "jackal", "gunner"][i], -1.2 + i * 0.8, [PI, PI * 0.8, PI * 0.75, PI * 1.2][i], 1.04 if i < 2 else 1.2)
	await v.shot("d_heads", Vector3(0, 1.66, 4.6), Vector3(0, 1.6, 0))
	v.clear()
	var poses := ["run", "jump", "swing", "crawl", "kick", "land", "punch1", "ready"]
	for i in poses.size():
		var h := figure(v, "suit", -4.2 + i * 1.2, PI * 0.5, 1.04, poses[i])
		if poses[i] in ["punch1", "kick", "land"]:
			h.anim_t = 0.12 if poses[i] != "land" else 0.03
			h.speed = 0.0
	await v.shot("e_poses", Vector3(0, 1.3, 10.5), Vector3(0, 1.0, 0), 0.5)
	v.clear()
	var i := 0
	for k in ["sedan", "taxi", "van", "pickup"]:
		var c := Props.car(v.stage, k, Color(0.55, 0.12, 0.12) if i != 2 else Color(0.6, 0.63, 0.66))
		c.position = Vector3(-7.5 + i * 5.0, 0, 0)
		c.rotation.y = PI * 0.3
		i += 1
	await v.shot("f_cars", Vector3(0, 5.0, 22.0), Vector3(0, 0.8, 0))
	v.clear()
	var drone := Node3D.new()
	drone.position = Vector3(-4.2, 1.2, 0)
	drone.rotation.y = PI * 0.8
	v.stage.add_child(drone)
	Props.drone(drone)
	Props.hydrant(v.stage, Vector3(-2.6, 0, 0))
	Props.bin(v.stage, Vector3(-1.6, 0, 0))
	Props.bench(v.stage, Vector3(-0.2, 0, 0))
	Props.lamp(v.stage, Vector3(1.0, -2.2, 0))
	var pylon := Breakable.new()
	pylon.position = Vector3(3.6, 1.5, 0)
	pylon.size = Vector3(1.0, 3.0, 1.0)
	v.stage.add_child(pylon)
	await v.shot("g_props", Vector3(0, 2.6, 12.0), Vector3(0, 1.2, 0))
	v.clear()
	var tower := Node3D.new()
	v.stage.add_child(tower)
	Props.water_tower(tower, Vector3(-3.4, 0, 0))
	var goddess := MinHapi.new().appear()
	goddess.position = Vector3(1.6, 0.4, 3.0)
	goddess.scale = Vector3.ONE * 2.0
	goddess.rotation.y = PI
	v.stage.add_child(goddess)
	await v.shot("h_goddess", Vector3(0, 3.4, 17.0), Vector3(0, 2.8, 0))
