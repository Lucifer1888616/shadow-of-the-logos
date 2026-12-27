extends Control
## Shouting text, starbursts and full-screen cards.

var card := ""      # "", "bars", "end", "black"
var words: Array = []  # {text, pos, size, color, born, tilt, burst}
var fine := ""
var fine_x := 0.0
var t := 0.0

func _process(delta: float) -> void:
	t += delta
	fine_x -= delta * 150.0
	queue_redraw()

func clear() -> void:
	words.clear()
	card = ""
	fine = ""

func say(text: String, pos: Vector2, size := 80, color := Color(1.0, 0.86, 0.1), burst := false, tilt := -0.06) -> void:
	words.append({"text": text, "pos": pos, "size": size, "color": color, "born": t, "tilt": tilt, "burst": burst})

func small(text: String) -> void:
	fine = text
	fine_x = 1040.0

func _star(at: Vector2, r: float, points: int, spin: float, color: Color) -> void:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := spin + i * PI / points
		p.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.68))
	draw_colored_polygon(p, color)

func _centre(text: String, y: float, size: int, color: Color, x := 512.0) -> void:
	var f := get_theme_default_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(x - w * 0.5, y)
	draw_string_outline(f, at + Vector2(6, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, size / 5, Color(0, 0, 0, 0.6))
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, size / 6, Color(0.05, 0.1, 0.02))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	if card == "bars":
		var cols := [Color(0.75, 0.75, 0.75), Color(0.75, 0.75, 0), Color(0, 0.75, 0.75), Color(0, 0.75, 0), Color(0.75, 0, 0.75), Color(0.75, 0, 0), Color(0, 0, 0.75)]
		for i in 7:
			draw_rect(Rect2(i * 1024.0 / 7.0, 0, 1024.0 / 7.0 + 1, 768), cols[i])
		draw_rect(Rect2(0, 250, 1024, 270), Color(0, 0, 0, 0.85))
	elif card == "black":
		draw_rect(Rect2(0, 0, 1024, 768), Color.BLACK)
	elif card == "end":
		draw_rect(Rect2(0, 0, 1024, 768), Color(0.02, 0.09, 0.03))
		for i in 24:
			var a := t * 0.25 + i * TAU / 24.0
			draw_colored_polygon(PackedVector2Array([Vector2(512, 300), Vector2(512, 300) + Vector2(cos(a), sin(a)) * 900, Vector2(512, 300) + Vector2(cos(a + 0.13), sin(a + 0.13)) * 900]), Color(0.1, 0.3, 0.08))
		var pulse := 1.0 + sin(t * 7.0) * 0.04
		draw_texture_rect(load("res://assets/tex/emblem.png"), Rect2(Vector2(512, 190) - Vector2(150, 150) * pulse, Vector2(300, 300) * pulse), false)
	for w in words:
		var age: float = t - w.born
		# Slam in from large, then settle with a wobble.
		var k := 1.0 + maxf(0.0, 0.18 - age) * 9.0
		var wob := sin(age * 9.0) * 0.03 * maxf(0.0, 1.0 - age * 0.5)
		draw_set_transform(w.pos, w.tilt + wob, Vector2(k, k))
		if w.burst:
			var r: float = w.size * maf_len(w.text)
			_star(Vector2(0, -w.size * 0.32), r + 14.0, 18, t * 1.3, Color(0.05, 0.1, 0.02))
			_star(Vector2(0, -w.size * 0.32), r, 18, t * 1.3, Color(0.9, 0.15, 0.1))
		_centre(w.text, 0.0, w.size, w.color, 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if fine != "":
		draw_rect(Rect2(0, 732, 1024, 36), Color(0, 0, 0, 0.75))
		draw_string(get_theme_default_font(), Vector2(fine_x, 757), fine, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

func maf_len(text: String) -> float:
	return clampf(text.length() * 0.3, 1.4, 3.0)
