class_name Undercroft
extends Level
## The sanctuary vaults beneath the Emerald Quarter. North is -Z.

var safe := Vector3(0, 9.1, 7)

func build() -> void:
	music = "music_sanctuary"
	has_sky = false
	fog = [Color(0.05, 0.08, 0.07), 18.0, 75.0]
	ambient = Vector3(0.42, 0.42, 0.46)
	kill_y = -9.0
	for z in [24.0, 12.0, -28.0, -40.0]:
		for x in [-14.0, 14.0]:
			lights.append([Vector3(x, 5, z), Color(1.0, 0.55, 0.2), 14.0])
			deco(Vector3(0.3, 0.7, 0.3), Vector3(x + signf(x) * 0.8, 4.6, z), Mats.color(Color(1, 0.7, 0.25), 1.0))
	lights.append([Vector3(0, 12, 6), Color(0.3, 0.9, 0.35), 12.0])
	lights.append([Vector3(0, 6, -10), Color(0.25, 0.3, 0.9), 22.0])
	lights.append([Vector3(0, 15, -56), Color(0.9, 0.8, 0.6), 14.0])
	# Shell.
	for x in [-17.0, 17.0]:
		block(Vector3(x, 0, -14), Vector3(2, 40, 96), "sandstone", 4.0, Color.WHITE, false)
	block(Vector3(0, 0, 35), Vector3(32, 40, 2), "sandstone", 4.0, Color.WHITE, false)
	block(Vector3(0, 0, -63), Vector3(32, 40, 2), "sandstone", 4.0, Color.WHITE, false)
	block(Vector3(0, 19, -14), Vector3(32, 2, 96), "brick_dark", 4.0, Color.WHITE, false)
	# Entrance hall floor and the relic dais, nine metres up.
	block(Vector3(0, -1, 22), Vector3(32, 2, 24), "concrete", 4.0, Color.WHITE, false)
	block(Vector3(0, 4.5, 7), Vector3(32, 9, 6), "temple_green", 4.0, Color.WHITE, false)
	for x in [-9.0, 9.0]:
		for z in [27.0, 18.0]:
			block(Vector3(x, 9, z), Vector3(2.4, 18, 2.4), "temple_green", 2.4, Color.WHITE, false)
	# Across the chasm.
	block(Vector3(0, 4.5, -21), Vector3(32, 9, 6), "sandstone", 4.0, Color.WHITE, false)
	for x in [-7.0, 7.0]:
		for z in [-2.0, -12.0]:
			block(Vector3(x, 17.5, z), Vector3(1.4, 1.0, 1.4), "metal", 2.0, Color.WHITE, false)
	# Lower hall.
	block(Vector3(0, -1, -43), Vector3(32, 2, 38), "concrete", 4.0, Color.WHITE, false)
	for x in [-8.0, 8.0]:
		for z in [-31.0, -41.0]:
			block(Vector3(x, 3, z), Vector3(2, 6, 2), "sandstone", 2.0, Color.WHITE, false)
	for k in 5:
		block(Vector3(-13 + k * 1.3, 0.6, -46 + (k % 2) * 2), Vector3(1.2, 1.2, 1.2), "crate", 1.2, Color.WHITE, false)
	# Gate wall, with a doorway the gate fills.
	for x in [-9.5, 9.5]:
		block(Vector3(x, 9, -50), Vector3(13, 18, 2), "brick_dark", 4.0, Color.WHITE, false)
	block(Vector3(0, 12, -50), Vector3(6, 12, 2), "brick_dark", 4.0, Color.WHITE, false)
	# The way up.
	block(Vector3(0, 6, -59), Vector3(32, 12, 6), "brownstone", 4.0, Color.WHITE, false)
	sign_quad("emblem", Vector3(0, 6, 3.9), Vector2(5, 5), PI)
	sign_quad("emblem", Vector3(0, 14, -61.9), Vector2(3, 3), 0.0)
	scroll("u0", Vector3(13, 1.0, 30))
	scroll("u1", Vector3(-13, 10.0, -21))
	scroll("u2", Vector3(13, 1.0, -46))
	health(Vector3(-12, 0.8, -28))
	health(Vector3(12, 0.8, -44))
	# The temple's growing beds, under lamps that have burned for a long time.
	for x in [-14.0, -12.2, -10.4, 10.4, 12.2, 14.0]:
		for z in [31.0, 28.5, 24.0, 21.0, 15.0, 12.5]:
			Props.cannabis(decor(), Vector3(x, 0, z), 2.0 + fmod(absf(x * 3.0 + z), 0.8))
	for x in [-14.0, -12.0, 12.0, 14.0]:
		for z in [-27.0, -35.0, -45.0]:
			Props.cannabis(decor(), Vector3(x, 0, z), 1.8)
	for x in [-6.0, -3.0, 3.0, 6.0]:
		Props.cannabis(decor(), Vector3(x, 9.0, 4.8), 1.2)
	spawn = Vector3(0, 0.1, 30)
	spawn_yaw = 0.0
	points["relic"] = Vector3(0, 9.0, 6)
	points["far"] = Vector3(0, 9.0, -21)
	points["exit"] = Vector3(0, 12.0, -59)
	finish()

func fell(p: Player) -> void:
	p.teleport(safe)
	p.damage(12.0, p.global_position, true)
	p.toast("The dark below. Swing across.")

func _physics_process(delta: float) -> void:
	super(delta)
	if player and player.state == Player.S.GROUND and player.global_position.z < -19.0:
		safe = Vector3(0, 9.1, -21)
