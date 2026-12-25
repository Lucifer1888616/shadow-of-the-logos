class_name Menu
extends Control
## A list menu drawn at the internal resolution. Items are [label, callable, description].

const BLACK := Color(0.02, 0.03, 0.03, 0.88)
const EMERALD := Color(0.1, 0.72, 0.45)
const GOLD := Color(0.93, 0.74, 0.28)
const SILVER := Color(0.68, 0.72, 0.74)

var title := ""
var subtitle := ""
var items: Array = []
var index := 0
var back: Callable
var opaque := false
var capture: Callable
var _scroll := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP

func open(t: String, list: Array, on_back := Callable(), sub := "") -> void:
	if t != title:
		index = 0
		_scroll = 0
	title = t
	subtitle = sub
	items = list
	back = on_back
	index = clampi(index, 0, maxi(0, items.size() - 1))
	show()
	queue_redraw()

func _scale() -> float:
	return size.y / 384.0

func _row_h() -> float:
	return 20.0

func _visible_rows() -> int:
	return 11

func _move(d: int) -> void:
	if items.is_empty():
		return
	index = posmod(index + d, items.size())
	Sfx.play("move")
	queue_redraw()

func _choose() -> void:
	if index < items.size() and (items[index][1] as Callable).is_valid():
		Sfx.play("select")
		(items[index][1] as Callable).call()
		queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if capture.is_valid():
		var ok: bool = (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed()
		if ok:
			var c := capture
			capture = Callable()
			c.call(e)
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_down", true) or e.is_action_pressed("move_back", true):
		_move(1)
	elif e.is_action_pressed("ui_up", true) or e.is_action_pressed("move_forward", true):
		_move(-1)
	elif e.is_action_pressed("ui_accept") or e.is_action_pressed("jump"):
		_choose()
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("dodge"):
		if back.is_valid():
			Sfx.play("move")
			back.call()
	elif e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move(1)
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move(-1)
		else:
			var y: float = e.position.y / _scale()
			var row := int((y - 96.0) / _row_h()) + _scroll
			if y >= 96.0 and row < items.size() and row < _scroll + _visible_rows():
				index = row
				queue_redraw()
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
					_choose()
	else:
		return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var s := _scale()
	var w := size.x / s
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var font := get_theme_default_font()
	draw_rect(Rect2(0, 0, w, 384), BLACK if opaque else Color(BLACK, 0.7))
	draw_rect(Rect2(0, 20, w, 2), GOLD)
	draw_string(font, Vector2(0, 50), title, HORIZONTAL_ALIGNMENT_CENTER, w, 24, GOLD)
	if subtitle != "":
		draw_multiline_string(font, Vector2(20, 68), subtitle, HORIZONTAL_ALIGNMENT_CENTER, w - 40, 11, 2, SILVER)
	_scroll = clampi(_scroll, maxi(0, index - _visible_rows() + 1), index)
	for i in range(_scroll, mini(items.size(), _scroll + _visible_rows())):
		var y := 96.0 + (i - _scroll) * _row_h()
		if i == index:
			draw_rect(Rect2(w * 0.5 - 150, y, 300, 18), Color(EMERALD, 0.35))
			draw_rect(Rect2(w * 0.5 - 150, y, 3, 18), GOLD)
		draw_string(font, Vector2(0, y + 14), items[i][0], HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color.WHITE if i == index else SILVER)
	if index < items.size() and items[index].size() > 2:
		draw_rect(Rect2(16, 320, w - 32, 56), Color(0, 0, 0, 0.7))
		draw_multiline_string(font, Vector2(24, 334), items[index][2], HORIZONTAL_ALIGNMENT_CENTER, w - 48, 11, 4, Color.WHITE)
