class_name Hud
extends Control
## Meters, objective, danger sense, prompts and subtitles.

## Foes and the objective around Moshe; the top is where the camera looks.
func _radar(at: Vector2, r: float) -> void:
	var foes := get_tree().get_nodes_in_group("enemy")
	if foes.is_empty() and runner.target == Vector3.INF:
		return
	draw_circle(at, r, Color(0.02, 0.05, 0.03, 0.7))
	draw_arc(at, r, 0, TAU, 20, Menu.EMERALD, 1.0)
	var spot := func(p: Vector3, col: Color, size: float):
		var rel := p - player.global_position
		var v := Vector2(rel.x, rel.z).rotated(player.rig.yaw) * (r / 24.0)
		draw_rect(Rect2(at + v.limit_length(r - 2) - Vector2(size, size) * 0.5, Vector2(size, size)), col)
	for n in foes:
		spot.call((n as Node3D).global_position, Color(1.0, 0.3, 0.2), 3.0)
	if runner.target != Vector3.INF:
		spot.call(runner.target, Menu.GOLD, 4.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 3), at + Vector2(-3, 3)]), Color.WHITE)

## Held here: a texture loaded only inside _draw is freed before it is rendered.
const EMBLEM := preload("res://assets/tex/emblem.png")

var player: Player
var runner: Runner
var toast_text := ""
var toast_t := 0.0
var title_text := ""
var title_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func toast(t: String) -> void:
	toast_text = t
	toast_t = 2.5

func _process(delta: float) -> void:
	toast_t -= delta
	title_t -= delta
	queue_redraw()

func _text(p: Vector2, t: String, sz := 12, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := get_theme_default_font()
	draw_string(f, p + Vector2(1, 1), t, align, w, sz, Color.BLACK)
	draw_string(f, p, t, align, w, sz, col)

func _bar(p: Vector2, w: float, v: float, col: Color) -> void:
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, 11)), Color(0.02, 0.03, 0.03))
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, 11)), Menu.SILVER, false, 1.0)
	for i in int(w / 6.0 * clampf(v, 0.0, 1.0) + 0.99):
		draw_rect(Rect2(p + Vector2(i * 6, 0), Vector2(5, 7)), col)

func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(runner) or size.y < 8.0:
		return
	var s := size.y / 384.0
	var w := size.x / s
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	# Portrait emblem and meters.
	draw_circle(Vector2(24, 26), 17, Color(0.02, 0.05, 0.04))
	draw_texture_rect(EMBLEM, Rect2(8, 10, 32, 32), false)
	draw_arc(Vector2(24, 26), 17, 0, TAU, 16, Menu.GOLD, 2.0)
	var hp := player.hp / player.max_hp
	_bar(Vector2(48, 14), 120, hp, Menu.EMERALD if hp > 0.3 else Color(0.85, 0.2, 0.15))
	if player.has_filament:
		_bar(Vector2(48, 30), 96, player.energy / 100.0, Menu.SILVER)
	if player.has_filament:
		# The Seven Leaves charge: one pip per leaf.
		var full := player.bloom >= 100.0
		for i in 7:
			var on := player.bloom >= (i + 1) * 100.0 / 7.0
			var col := Color(0.5, 1.0, 0.3) if on else Color(0.12, 0.16, 0.12)
			if full and int(Time.get_ticks_msec() / 160) % 2 == 0:
				col = Menu.GOLD
			var c := Vector2(152 + i * 10, 33)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, 0), c + Vector2(0, 5), c + Vector2(-4, 0)]), col)
		if full:
			_text(Vector2(148, 52), "[%s] SEVEN LEAVES" % Game.binding_name("special"), 10, Menu.GOLD)
	if player.chain >= 2:
		_text(Vector2(w - 120, 112), "%d HITS" % player.chain, 18, Menu.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 108)
		draw_rect(Rect2(w - 72, 116, 60 * player.chain_t / 3.0, 2), Menu.GOLD)
	_radar(Vector2(w - 38, 56), 26.0)
	if player.level.focus_t > 0.0:
		# A green wash while time runs slow.
		draw_rect(Rect2(0, 0, w, 384), Color(0.2, 0.9, 0.3, 0.12 * minf(1.0, player.level.focus_t)))
	_text(Vector2(w - 110, 20), "SCROLLS %d/%d" % [Game.progress.scrolls.size(), Lore.SCROLLS.size()], 11, Menu.GOLD)
	var line := runner.current_line()
	var obj := runner.objective_text()
	if obj != "":
		_text(Vector2(12, 60), obj, 11, Color.WHITE)
	if runner.timer >= 0.0:
		_text(Vector2(0, 44), "%0.1f" % runner.timer, 20, Menu.GOLD if runner.timer > 8 else Color(1, 0.3, 0.2), HORIZONTAL_ALIGNMENT_CENTER, w)
	if runner.mode == "trial":
		_text(Vector2(0, 44), "%0.1f" % runner.clock, 20, Menu.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w)
	if is_instance_valid(runner.boss) and not runner.boss.is_dead():
		_text(Vector2(0, 30), runner.boss.get("title") + ("  -  " + (runner.boss as CubeBoss).face_name() if runner.boss is CubeBoss else ""), 11, Menu.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w)
		_bar(Vector2(w * 0.5 - 90, 36), 180, runner.boss.hp / runner.boss.max_hp, Color(0.9, 0.45, 0.1))
	# Markers, lock-on and danger, projected from the world.
	var cam := player.rig.cam
	if runner.target != Vector3.INF and runner.marker.visible:
		var t := runner.target + Vector3(0, 1.5, 0)
		var d := player.global_position.distance_to(t)
		var sp := cam.unproject_position(t) / s
		if cam.is_position_behind(t) or sp.x < 8 or sp.x > w - 8 or sp.y < 8 or sp.y > 376:
			var rel := cam.global_transform.basis.inverse() * (t - cam.global_position)
			var dir := Vector2(rel.x, -rel.y).normalized()
			sp = Vector2(w * 0.5, 192) + dir * Vector2(w * 0.5 - 24, 168)
			draw_colored_polygon(PackedVector2Array([sp + dir * 9, sp + dir.orthogonal() * 6, sp - dir.orthogonal() * 6]), Menu.GOLD)
		else:
			_text(sp + Vector2(-20, -14), "%dm" % d, 10, Menu.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 40)
	if player.reticle != Vector3.INF and not cam.is_position_behind(player.reticle):
		var sp := cam.unproject_position(player.reticle) / s
		var col := Color(1.0, 0.55, 0.2) if player.dash_target() else Color(0.6, 1.0, 0.4, 0.75)
		draw_arc(sp, 5.0, 0, TAU, 4, col, 1.0)
		draw_rect(Rect2(sp - Vector2(1, 1), Vector2(2, 2)), col)
	# Attacks being readied out of sight.
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e.state != Enemy.E.WINDUP:
			continue
		var sp := cam.unproject_position(e.global_position) / s
		if cam.is_position_behind(e.global_position) or not Rect2(0, 0, w, 384).has_point(sp):
			var rel := cam.global_transform.basis.inverse() * (e.global_position - cam.global_position)
			var dir := Vector2(rel.x, rel.z if rel.z > 0 else -rel.y).normalized()
			var at := Vector2(w * 0.5, 192) + dir * Vector2(w * 0.5 - 40, 150)
			draw_colored_polygon(PackedVector2Array([at + dir * 14, at + dir.orthogonal() * 9, at - dir.orthogonal() * 9]), Color(1.0, 0.25, 0.15))
	var lock := player.lock_target
	if is_instance_valid(lock) and not cam.is_position_behind(lock.global_position):
		var sp := cam.unproject_position(lock.global_position) / s
		draw_arc(sp, 14, 0, TAU, 8, Color(1, 0.3, 0.2), 2.0)
	if player.danger > 0.0:
		player.danger -= get_process_delta_time()
		var head := player.global_position + Vector3(0, 1.3, 0)
		if not cam.is_position_behind(head):
			var sp := cam.unproject_position(head) / s
			for i in 5:
				var a := -PI * 0.5 + (i - 2) * 0.45
				var d := Vector2(cos(a), sin(a))
				draw_line(sp + d * 10, sp + d * (18 + (i % 2) * 5), Menu.EMERALD, 2.0)
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e.is_boss() or e.hp >= e.max_hp or cam.is_position_behind(e.global_position):
			continue
		var sp := cam.unproject_position(e.global_position + Vector3(0, 1.3, 0)) / s
		draw_rect(Rect2(sp.x - 14, sp.y, 28, 3), Color.BLACK)
		draw_rect(Rect2(sp.x - 14, sp.y, 28 * e.hp / e.max_hp, 3), Color(0.9, 0.3, 0.2))
	var prompt := player.context_prompt()
	if prompt != "" and line.is_empty():
		_text(Vector2(0, 300), prompt, 12, Menu.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w)
	if toast_t > 0.0:
		_text(Vector2(0, 100), toast_text, 13, Menu.EMERALD, HORIZONTAL_ALIGNMENT_CENTER, w)
	if title_t > 0.0:
		draw_rect(Rect2(0, 130, w, 44), Color(0, 0, 0, 0.6))
		_text(Vector2(0, 158), title_text, 18, Menu.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w)
	if not line.is_empty() and (Game.settings.subtitles or runner.outro):
		draw_rect(Rect2(10, 312, w - 20, 62), Color(0.02, 0.03, 0.03, 0.85))
		draw_rect(Rect2(10, 312, w - 20, 62), Menu.EMERALD, false, 1.0)
		if line[0] != "":
			_text(Vector2(20, 328), line[0], 11, Menu.GOLD)
		var f := get_theme_default_font()
		draw_multiline_string(f, Vector2(20, 344), line[1], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 12, 2, Color.WHITE)
		_text(Vector2(w - 90, 370), "[%s] Next" % Game.binding_name("interact"), 9, Menu.SILVER)
