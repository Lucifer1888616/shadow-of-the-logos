class_name Runner
extends Node
## Runs one mission (or a challenge) inside a level.

signal finished(success: bool)

var level: Level
var mode := "mission"  # mission, trial, arena
var index := 0
var data: Dictionary
var step := 0
var started_at := 0
var obj: Dictionary = {}
var dialogue: Array = []
var line_t := 0.0
var marker: Node3D
var target := Vector3.INF
var timer := -1.0
var clock := 0.0
var elapsed := 0.0
var group := ""
var civ: Civilian
var courier: Node3D
var boss: Enemy
var spots: Array = []
var escort: Transit.Escort
var visions: Visions
var held := 0.0
var stat_base := 0
var over := false
var fail_reason := ""
var outro := false
var trial_points: Array = []
var trial_i := 0
var wave := 0
var alarmed := false
var people: Array = []
var sapling: Hazards.Sapling
var waves_left: Array = []
const TRIAL_TARGET := 75.0

func start(from_step := 0) -> void:
	started_at = from_step
	level.runner = self
	level.player.died.connect(func(): _fail("Moshe has fallen"))
	marker = Node3D.new()
	level.add_child(marker)
	for y in [0.0, 1.4]:
		MeshKit.inst(MeshKit.prism(Vector2(0.02, 0.02), Vector2(0.45, 0.45), 0.7, 4, false),
			Mats.color(Color(1.0, 0.8, 0.2), 1.0), Vector3(0, 2.0 + y * 0.5, 0), marker)
	marker.visible = false
	match mode:
		"mission":
			data = Missions.get_mission(index)
			level.player.has_filament = data.filament
			step = from_step
			_begin_step()
		"trial":
			for i in [1, 4, 9, 13, 18, 22, 27, 31]:
				trial_points.append(level.roofs[i % level.roofs.size()] + Vector3(0, 0.1, 0))
			say([["Master Sean", "Eight gardens across the roofs. Check them all in seventy-five seconds and the Pleiadians will lend you armour."]])
			_set_target(trial_points[0])
		"arena":
			_next_wave()

func resolve(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	var s: String = v
	if s.begins_with("roof:"):
		return level.roofs[int(s.substr(5)) % level.roofs.size()]
	return level.points[s]

## Where to put the player when starting at objective i.
func checkpoint_pos(i: int) -> Vector3:
	for k in range(i, -1, -1):
		var o: Dictionary = data.objectives[k]
		if o.has("cp"):
			return resolve(o.cp)
		# Otherwise, where the previous objective was.
		if k < i and o.has("at"):
			return resolve(o.at) + Vector3(0, 0.1, 0)
	return level.spawn

func say(lines: Array) -> void:
	dialogue.append_array(lines)
	if line_t <= 0.0 and not dialogue.is_empty():
		_line_start()

func _line_start() -> void:
	line_t = 2.2 + dialogue[0][1].length() * 0.045
	Sfx.play("blip")

func current_line() -> Array:
	return dialogue[0] if not dialogue.is_empty() else []

func advance_dialogue() -> void:
	if dialogue.is_empty():
		return
	dialogue.pop_front()
	line_t = 0.0
	if not dialogue.is_empty():
		_line_start()

func _set_target(p: Vector3) -> void:
	target = p
	marker.visible = p != Vector3.INF
	if marker.visible:
		marker.global_position = p

func objective_text() -> String:
	match mode:
		"trial":
			return "Time trial: marker %d/%d" % [mini(trial_i + 1, trial_points.size()), trial_points.size()]
		"arena":
			return "Arena: wave %d" % wave
	if obj.is_empty():
		return ""
	var t: String = obj.text
	if obj.type == "stat":
		t += "  %d/%d" % [mini(obj.count, level.player.stats.get(obj.stat, 0) - stat_base), obj.count]
	elif obj.type in ["defeat", "break", "stealth", "free"]:
		t += "  (%d left)" % get_tree().get_nodes_in_group(group).size()
	elif obj.type == "fire":
		t += "  (%d left)" % get_tree().get_nodes_in_group("fire").size()
	elif obj.type == "rescue_many":
		t += "  %d/%d" % [people.filter(func(c): return c.done).size(), people.size()]
	elif obj.type == "touch":
		t += "  %d/%d" % [obj.spots.size() - spots.size(), obj.spots.size()]
	elif obj.type == "escort" and is_instance_valid(escort):
		t += "  -  health %d%%" % ceili(maxf(0.0, escort.hp) / escort.max_hp * 100.0)
	elif obj.type == "protect" and is_instance_valid(sapling):
		t += "  -  wave %d/%d, plant %d%%" % [obj.waves.size() - waves_left.size(), obj.waves.size(), ceili(maxf(0.0, sapling.hp) / sapling.max_hp * 100.0)]
	return t

func _begin_step() -> void:
	_set_target(Vector3.INF)
	timer = -1.0
	if step >= data.objectives.size():
		obj = {}
		outro = true
		dialogue.clear()
		line_t = 0.0
		say(data.outro)
		return
	obj = data.objectives[step]
	group = "step%d" % step
	var p := level.player
	if obj.get("grant", false):
		p.has_filament = true
	say(obj.get("say", []))
	if obj.get("grant", false):
		_vision()
	match obj.type:
		"reach":
			_set_target(resolve(obj.at))
		"use":
			_set_target(resolve(obj.at))
			var pk := Pickup.new()
			pk.kind = obj.prop
			pk.position = resolve(obj.at) + Vector3(0, 0.8, 0)
			pk.name = "UseProp"
			level.add_child(pk)
		"stat":
			stat_base = p.stats.get(obj.stat, 0)
		"defeat", "break":
			var base := resolve(obj.at) if obj.has("at") else Vector3.ZERO
			for s in obj.get("spawns", []):
				var e := level.enemy(s[0], base + s[1] + Vector3(0, 0.9, 0), group if obj.type == "defeat" else "guards")
				e.facing = (p.global_position - e.position).slide(Vector3.UP).normalized() * (-1.0 if step == 3 and index == 0 else 1.0)
			for t in obj.get("targets", []):
				if t[0] is String:
					# On a rooftop, by name.
					t = [resolve(t[0]) + Vector3(0, (t[1] as Vector3).y * 0.5, 0) - base, t[1]]
				var b := Breakable.new()
				b.style = obj.get("style", "")
				b.position = base + t[0]
				b.size = t[1]
				b.add_to_group(group)
				level.add_child(b)
				_solid(b)
			if obj.has("at"):
				_set_target(base)
		"rescue":
			civ = Civilian.new()
			civ.level = level
			civ.time_left = obj.time
			# Just outside the outermost east face of that building.
			var level_of := resolve(obj.at) + Vector3(0, obj.drop, 0)
			var wall := p.ray(level_of + Vector3(16, 0, 0), level_of - Vector3(8, 0, 0))
			civ.position = (wall.position if wall else level_of) + Vector3(0.7, 0, 0)
			level.add_child(civ)
			# A ledge to hold on to.
			var ledge := civ.position + Vector3(0, -0.2, 0)
			level.deco(Vector3(2.4, 0.3, 1.6), ledge, Mats.get_mat("metal"))
			civ.saved.connect(func(): _advance())
			civ.lost.connect(func(): _fail("The window cleaner fell"))
			_set_target(civ.position)
		"chase":
			courier = Node3D.new()
			var e := level.enemy("drone", resolve(obj.from) + Vector3(0, 3, 0), group)
			e.set_physics_process(false)
			courier = e
			timer = courier.position.distance_to(resolve(obj.to) + Vector3(0, 6, 0)) / obj.speed + 8.0
		"touch":
			spots.clear()
			for at in obj.spots:
				var mark := MeshKit.inst(MeshKit.loft([[0.45, 0.02, 0.02], [0.0, 0.3, 0.3], [-0.45, 0.02, 0.02]], 6),
					Mats.color(Color(0.35, 0.95, 1.0), 1.0), resolve(at) + Vector3(0, 1.3, 0), level)
				spots.append(mark)
			for s in obj.get("spawns", []):
				var e := level.enemy(s[0], s[1] + Vector3(0, 0.9, 0), "guards")
				e.facing = (p.global_position - e.position).slide(Vector3.UP).normalized()
		"escort":
			escort = Transit.Escort.new()
			escort.level = level
			escort.position = obj.from
			escort.goal = obj.to
			escort.died.connect(func(): _fail("The scientist was killed"))
			level.add_child(escort)
			waves_left = obj.waves.duplicate()
		"discern":
			visions = Visions.new()
			visions.level = level
			level.add_child(visions)
			visions.setup(obj.spots, obj.arms)
			visions.chosen.connect(func():
				visions.queue_free()
				_advance())
			visions.deceived.connect(func(at: Vector3):
				p.toast("A false image")
				for off in [-3.0, 3.0]:
					var e := level.enemy("mantid", at + Vector3(off, 0.9, 4.0), "guards")
					e.call_deferred("alert"))
		"release":
			held = 0.0
			_set_target(resolve(obj.at))
		"stealth":
			alarmed = false
			for s in obj.lookouts:
				var beat: Array = s[1]
				var e := level.enemy(s[0], beat[0] + Vector3(0, 0.9, 0), group)
				e.keep_watch([beat[1] + Vector3(0, 0.9, 0), beat[0] + Vector3(0, 0.9, 0)])
		"free":
			for at in obj.cages:
				var captive := Hazards.Captive.new()
				captive.position = at
				level.add_child(captive)
				var cage := Breakable.new()
				cage.style = "cage"
				cage.color = Color(1.0, 0.8, 0.2)
				cage.size = Vector3(2.4, 2.6, 2.4)
				cage.position = at + Vector3(0, 1.3, 0)
				cage.add_to_group(group)
				level.add_child(cage)
				_solid(cage)
				cage.broke.connect(captive.release)
		"fire":
			for at in obj.fires:
				var f := Hazards.Fire.new()
				f.level = level
				f.position = at
				level.add_child(f)
		"rescue_many":
			people.clear()
			for at in obj.people:
				var c := Civilian.new()
				c.level = level
				c.time_left = obj.time
				c.position = at
				level.add_child(c)
				level.deco(Vector3(1.6, 0.25, 1.2), at + Vector3(0, -0.15, 0), Mats.get_mat("crate"))
				c.lost.connect(func(): _fail("An elder fell"))
				c.saved.connect(func(): p.toast("Safe!"))
				people.append(c)
		"protect":
			sapling = Hazards.Sapling.new()
			sapling.relay = obj.get("relay", false)
			sapling.level = level
			sapling.position = resolve(obj.at)
			sapling.died.connect(func(): _fail("The relay was destroyed" if sapling.relay else "The Mother Plant was lost"))
			level.add_child(sapling)
			waves_left = obj.waves.duplicate()
			_set_target(resolve(obj.at) + Vector3(0, 3.0, 0))
			_attack_wave()
		"boss":
			boss = level.enemy(obj.get("kind", "jackal"), resolve(obj.at) + Vector3(0, 0.9, -6), group)
			boss.connect("phase_changed", _boss_phase)
			Sfx.music("music_boss")

## Attackers come for the scientist at points along the walk.
func _escort_wave() -> void:
	for s in waves_left.pop_front().foes:
		var e := level.enemy(s[0], s[1] + Vector3(0, 0.9, 0), group)
		e.prey = escort
		e.call_deferred("alert")

## Sends the next band of burners at the Mother Plant.
func _attack_wave() -> void:
	for s in waves_left.pop_front():
		var e := level.enemy(s[0], s[1] + Vector3(0, 0.9, 0), group)
		e.prey = sapling
		e.call_deferred("alert")

## A lookout has shouted: the rest of the shift turns out.
func _raise_alarm() -> void:
	alarmed = true
	Sfx.play("danger")
	Sfx.play("machine", 1.3)
	level.player.toast("ALARM!")
	level.player.note("alarm")
	say([["Lookout", "IT'S THE LEAF GUY!"]])
	for n in get_tree().get_nodes_in_group(group):
		(n as Enemy).alert()
	for at in [Vector3(-24, 0.1, -20), Vector3(24, 0.1, -24), Vector3(0, 0.1, -24)]:
		var e := level.enemy("thug", at + Vector3(0, 0.9, 0), group)
		e.call_deferred("alert")

## Min-Hapi appears over the chasm while the green rope first grows.
func _vision() -> void:
	var goddess := MinHapi.new().appear()
	goddess.name = "Vision"
	goddess.scale = Vector3.ONE * 1.9
	goddess.rotation.y = PI
	goddess.position = Vector3(0, 11.2, -5.0)
	level.add_child(goddess)
	Fx.burst(level, goddess.position + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.35), 50, 3.0, 0.18, 1.4, -0.5)
	Sfx.play("alien", 0.7)

## Breakables that are doors or pylons must also block movement.
func _solid(b: Breakable) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = b.size
	cs.shape = shape
	body.add_child(cs)
	b.add_child(body)

func _boss_phase(n: int) -> void:
	if boss is Aion:
		if n == 2:
			say([["AION-7", "WARDENS. SHIELD THE BODY."], ["Master Sean", "Nothing gets through while they stand. Flank them - their plates face front."]])
			level.health(Vector3(-14, 0.8, 4))
		else:
			say([["AION-7", "This... is not... my function."], ["Moshe", "He's in there. Tie him while he strikes and let him think."]])
			level.health(Vector3(14, 0.8, 4))
		return
	if boss is CubeBoss:
		var face := (boss as CubeBoss).face_name()
		var lines := {
			"Hierarchy": [["The Cube", "EACH BENEATH ANOTHER."], ["Ssil'Veyra", "Watch the floor. It drops its order on your head."]],
			"Conquest": [["The Cube", "WHAT IS NOT MINE WILL BE."], ["Commander Vael Orion", "It fires. Keep moving, or raise your barrier."]],
			"Assimilation": [["The Cube", "THERE IS NO YOU."], ["Sir Jacob", "Then who is it pulling? Dash against it!"]],
			"Sacrifice": [["The Cube", "OTHERS WILL PAY."], ["AION-7", "Free its thralls first. It cannot sink while they serve."]],
			"Perpetuity": [["The Cube", "I HAVE ALWAYS BEEN."], ["Min-Hapi", "Nothing has. It is maintained, and you may stop maintaining it. Tie it while it rests."]],
		}
		say(lines.get(face, []))
		level.player.toast("THE FACE OF %s" % face.to_upper())
		level.player.gain(35.0)
		level.health(Vector3(-12 + n * 4, 0.8, 10))
		return
	if boss is Mantis:
		if n == 2:
			say([["Mantis Prime", "Which of me did you strike?"], ["Min-Hapi", "Only one of them asks. Listen for it."]])
			level.health(Vector3(-12, 0.8, -4))
		else:
			say([["Mantis Prime", "Then the floor will bring you to me."], ["Master Sean", "Dash or swing against the pull. Tie it mid-working to break it."]])
			level.health(Vector3(12, 0.8, -4))
		return
	if boss is Hollow:
		if n == 2:
			say([["The Hollow Prophet", "I do not doubt. That is why I will hold."], ["Master Sean", "A shroud of black rope. Slam it, or give it all seven leaves."]])
			level.player.gain(100.0)
		else:
			say([["The Hollow Prophet", "Seven."], ["Moshe", "It learned that from me. Get out of the ring."]])
			level.health(Vector3(10, 0.8, 6))
		return
	if boss is Serpent:
		_serpent_phase(boss as Serpent, n)
		return
	var jackal := boss as Jackal
	if n == 2:
		say([["Iron Jackal", "Enough. Shield up."], ["Master Sean", "Three pylons just lit around him. Break them."]])
		for off in [Vector3(-12, 1.2, 0), Vector3(12, 1.2, 0), Vector3(0, 1.2, 12)]:
			var b := Breakable.new()
			b.position = off
			b.size = Vector3(0.9, 2.4, 0.9)
			level.add_child(b)
			jackal.pylons.append(b)
		level.health(Vector3(0, 0.8, -12))
	elif n == 3:
		say([["Iron Jackal", "Suit's running hot. Good!"], ["Moshe", "Jump the shockwaves. Bind him while he winds up."]])
		level.health(Vector3(-10, 0.8, 8))

func _serpent_phase(serpent: Serpent, n: int) -> void:
	if n == 2:
		say([["The Pale Serpent", "I have grown back from worse, gardener."], ["Master Sean", "Three tanks just lit. It's drinking from them. Break them!"]])
		for off in [Vector3(-13, 1.6, -24), Vector3(13, 1.6, -24), Vector3(0, 1.6, -44)]:
			var b := Breakable.new()
			b.style = "vat"
			b.size = Vector3(2.0, 3.2, 2.0)
			b.hp = 50.0
			b.position = off
			level.add_child(b)
			_solid(b)
			serpent.tanks.append(b)
		level.health(Vector3(-10, 0.8, -6))
	elif n == 3:
		say([["The Pale Serpent", "You cannot tie what you cannot see."], ["Moshe", "A slam or the Seven Leaves will shake it into sight."]])
		level.player.gain(100.0)
		level.health(Vector3(10, 0.8, -6))

func _advance() -> void:
	if over:
		return
	Sfx.play("select")
	step += 1
	Game.progress.mission = index
	Game.progress.checkpoint = step if step < data.objectives.size() else 0
	Game.save_game()
	_begin_step()

func _fail(reason: String) -> void:
	if over:
		return
	over = true
	fail_reason = reason
	finished.emit(false)

## S, A, B or C from speed, injuries and the longest chain.
func rank() -> String:
	var p := level.player
	var par: float = [200.0, 210.0, 240.0, 300.0, 300.0, 280.0, 300.0, 280.0, 320.0, 330.0, 300.0, 320.0, 320.0, 340.0, 420.0, 340.0, 360.0, 300.0, 300.0, 480.0][index]
	var score := 0.0
	score += clampf(2.0 - elapsed / par, 0.0, 1.0) * 40.0
	score += clampf(1.0 - p.hurt_total / 150.0, 0.0, 1.0) * 40.0
	score += clampf(p.best_chain / 10.0, 0.0, 1.0) * 20.0
	return "S" if score >= 85.0 else ("A" if score >= 68.0 else ("B" if score >= 45.0 else "C"))

func results() -> String:
	return "Grade %s  -  %d:%02d, best chain %d, damage taken %d" % [
		rank(), int(elapsed) / 60, int(elapsed) % 60, level.player.best_chain, roundi(level.player.hurt_total)]

func _win() -> void:
	over = true
	finished.emit(true)

func _next_wave() -> void:
	wave += 1
	var kinds := ["thug", "thug", "gunner", "brute", "drone"]
	for i in mini(2 + wave, 8):
		var a := TAU * i / mini(2 + wave, 8)
		var k: String = kinds[(i + wave) % kinds.size()] if wave > 1 else "thug"
		var e := level.enemy(k, Vector3(cos(a) * 11.0, 0.9 if k != "drone" else 4.0, sin(a) * 11.0), "wave")
		e.call_deferred("alert")

func _process(delta: float) -> void:
	if line_t > 0.0:
		line_t -= delta
		if line_t <= 0.0:
			advance_dialogue()
	if over or level.player == null:
		return
	var p := level.player
	if mode == "mission" and not outro:
		elapsed += delta
	if target != Vector3.INF:
		marker.rotate_y(delta * 3.0)
		# Out of the way once a fight is joined; the radar still shows it.
		marker.visible = not (obj.get("type", "") in ["defeat", "boss"] and p.global_position.distance_to(target) < 16.0)
	if outro:
		if dialogue.is_empty():
			_win()
		return
	match mode:
		"trial":
			clock += delta
			if p.global_position.distance_to(trial_points[trial_i] + Vector3(0, 1, 0)) < 4.5:
				trial_i += 1
				Sfx.play("pickup")
				if trial_i >= trial_points.size():
					_win()
				else:
					_set_target(trial_points[trial_i])
			return
		"arena":
			if get_tree().get_nodes_in_group("wave").is_empty():
				Game.progress.arena_best = maxi(Game.progress.arena_best, wave)
				p.hp = minf(p.max_hp, p.hp + 25.0)
				_next_wave()
			return
	if obj.is_empty():
		return
	match obj.type:
		"reach":
			var d := p.global_position - target
			if obj.has("beyond"):
				# Landing anywhere on the far side counts.
				if p.global_position.z < obj.beyond and p.state in [Player.S.GROUND, Player.S.ACT, Player.S.WALL]:
					_advance()
			elif Vector2(d.x, d.z).length() < obj.radius and d.y > -0.2 and d.y < 9.0 and p.state in [Player.S.GROUND, Player.S.ACT]:
				_advance()
		"use":
			if p.global_position.distance_to(target + Vector3(0, 0.9, 0)) < 2.4:
				p.prompt = "[%s] Touch the First Seed" % Game.binding_name("interact")
				if p.pressed("interact"):
					p.prompt = ""
					var prop := level.get_node_or_null("UseProp")
					if prop:
						Fx.burst(level, prop.global_position, Color(0.5, 1.0, 0.3), 40, 7.0, 0.25, 1.0, 0.0)
						prop.queue_free()
					Sfx.play("alien")
					_advance()
			else:
				p.prompt = ""
		"stat":
			if p.stats.get(obj.stat, 0) - stat_base >= obj.count:
				_advance()
		"defeat", "break":
			var left := get_tree().get_nodes_in_group(group)
			if left.is_empty():
				_advance()
			elif not obj.has("at") and obj.type == "break":
				_set_target((left[0] as Node3D).global_position + Vector3(0, 0.5, 0))
			elif left.size() == 1:
				_set_target((left[0] as Node3D).global_position)
		"rescue":
			if is_instance_valid(civ):
				timer = maxf(0.0, civ.time_left)
				_set_target(civ.global_position)
		"chase":
			if not is_instance_valid(courier) or (courier as Enemy).is_dead():
				_advance()
				return
			var goal := resolve(obj.to) + Vector3(0, 6, 0)
			var e := courier as Enemy
			if e.state != Enemy.E.BOUND:
				e.global_position = e.global_position.move_toward(goal, obj.speed * delta)
			e.strand.visible = e.state == Enemy.E.BOUND
			if e.state == Enemy.E.BOUND:
				e.timer -= delta
				if e.timer <= 0.0:
					e.state = Enemy.E.IDLE
			timer -= delta
			_set_target(e.global_position)
			if timer <= 0.0:
				_fail("The courier escaped")
		"touch":
			var use: bool = obj.get("use", false)
			var near: Node3D = null
			for m in spots.duplicate():
				var d: float = p.global_position.distance_to((m as Node3D).global_position)
				(m as Node3D).rotate_y(delta * 3.0)
				if near == null or d < p.global_position.distance_to(near.global_position):
					near = m
				if d < 2.8 and (not use or p.pressed("interact")):
					spots.erase(m)
					Fx.burst(level, (m as Node3D).global_position, Color(0.35, 0.95, 1.0), 24, 5.0)
					Sfx.play("pickup")
					m.queue_free()
					var note: int = obj.spots.size() - spots.size() - 1
					if obj.has("notes"):
						say([obj.notes[note]])
			p.prompt = "[%s] Throw the switch" % Game.binding_name("interact") if use and near and p.global_position.distance_to(near.global_position) < 2.8 else ""
			if spots.is_empty():
				p.prompt = ""
				if obj.get("halt", false):
					for train in get_tree().get_nodes_in_group("train"):
						(train as Transit.Train).halted = true
				_advance()
			elif near:
				_set_target(near.global_position - Vector3(0, 1.3, 0))
		"escort":
			if not is_instance_valid(escort):
				return
			_set_target(escort.goal)
			var walked: float = 1.0 - escort.position.distance_to(obj.to) / (obj.from as Vector3).distance_to(obj.to)
			if not waves_left.is_empty() and walked >= waves_left[0].at:
				p.toast("They've found you!")
				_escort_wave()
			if escort.arrived and get_tree().get_nodes_in_group(group).is_empty():
				escort.queue_free()
				_advance()
		"discern":
			if is_instance_valid(visions):
				var f := visions.near(p.global_position)
				p.prompt = "[%s] Reach out to her" % Game.binding_name("interact") if f else ""
				if f and p.pressed("interact"):
					p.prompt = ""
					visions.touch(f)
		"release":
			var close: bool = p.global_position.distance_to(target + Vector3(0, 0.9, 0)) < 4.0 and p.state == Player.S.GROUND
			if close and p.held("interact"):
				held += delta
			else:
				held = maxf(0.0, held - delta * 2.0)
			p.prompt = "Hold [%s]: let go   %d%%" % [Game.binding_name("interact"), int(held / 3.0 * 100.0)] if close else ""
			if held >= 3.0:
				p.prompt = ""
				p.has_filament = false
				Fx.burst(level, p.global_position, Color(0.5, 1.0, 0.3), 70, 6.0, 0.14, 2.0, -1.0)
				Sfx.play("alien", 0.6)
				_advance()
		"stealth":
			var watch := get_tree().get_nodes_in_group(group)
			if watch.is_empty():
				if not alarmed:
					p.gain(50.0)
					p.toast("Nobody heard a thing")
				_advance()
			elif not alarmed and watch.any(func(e): return (e as Enemy).aware):
				_raise_alarm()
			elif watch.size() == 1:
				_set_target((watch[0] as Node3D).global_position)
		"free":
			var cages := get_tree().get_nodes_in_group(group)
			if cages.is_empty():
				_advance()
			else:
				_set_target((cages[0] as Node3D).global_position)
		"fire":
			var fires := get_tree().get_nodes_in_group("fire")
			if fires.is_empty():
				_advance()
			else:
				var near: Node3D = fires[0]
				for f in fires:
					if (f as Node3D).global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
						near = f
				_set_target(near.global_position + Vector3(0, 0.5, 0))
		"rescue_many":
			var waiting := people.filter(func(c): return not c.done)
			if waiting.is_empty():
				_advance()
			else:
				timer = maxf(0.0, (waiting[0] as Civilian).time_left)
				_set_target((waiting[0] as Node3D).global_position)
		"protect":
			if get_tree().get_nodes_in_group(group).is_empty():
				if waves_left.is_empty():
					_advance()
				else:
					p.toast("Here come more")
					_attack_wave()
		"boss":
			if not is_instance_valid(boss) or boss.is_dead():
				Sfx.music(level.music)
				_advance()
