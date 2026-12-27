extends Node
## Autoload: settings, input map, progress and save files.

signal settings_changed

const SAVE_VERSION := 1
var SETTINGS_PATH_OVERRIDE := "user://settings.cfg"
const RESOLUTIONS := {
	"320x240": Vector2i(320, 240),
	"384x288": Vector2i(384, 288),
	"512x384": Vector2i(512, 384),
	"Wide 512x288": Vector2i(512, 288),
	"High 960x720": Vector2i(960, 720),
}
const DIFFICULTY := ["Seeker", "Disciple", "Prophet"]
const COSTUMES := [
	{"id": "suit", "name": "Ganja Man", "need": 0, "how": "Default"},
	{"id": "unmasked", "name": "Unmasked Moshe", "need": 1, "how": "Finish mission 1"},
	{"id": "suit_classic", "name": "Old Grower", "need": 2, "how": "Finish mission 2"},
	{"id": "suit_emerald", "name": "Sativa Guardian", "need": 3, "how": "Finish mission 3"},
	{"id": "suit_obsidian", "name": "Purple Kush Phantom", "scrolls": 8, "how": "Find 8 scrolls"},
	{"id": "suit_kemetic", "name": "Hemp Linen Vestments", "scrolls": 16, "how": "Find 16 scrolls"},
	{"id": "suit_pleiadian", "name": "Pleiadian Grow Armor", "trial": true, "how": "Beat the time trial target"},
]

var settings := {
	"resolution": "512x384", "jitter": 1.0, "affine": 0.75, "dither": 1.0,
	"music": 0.7, "sfx": 0.9, "mouse": 1.0, "invert_y": false,
	"assisted_swing": true, "fullscreen": false, "subtitles": true,
}
var progress := {}
var slot := 0

## action: [keys, mouse buttons, pad buttons, pad axes [axis, sign]]
const ACTIONS := {
	"move_forward": [[KEY_W, KEY_UP], [], [], [[JOY_AXIS_LEFT_Y, -1]]],
	"move_back": [[KEY_S, KEY_DOWN], [], [], [[JOY_AXIS_LEFT_Y, 1]]],
	"move_left": [[KEY_A, KEY_LEFT], [], [], [[JOY_AXIS_LEFT_X, -1]]],
	"move_right": [[KEY_D, KEY_RIGHT], [], [], [[JOY_AXIS_LEFT_X, 1]]],
	"cam_left": [[], [], [], [[JOY_AXIS_RIGHT_X, -1]]],
	"cam_right": [[], [], [], [[JOY_AXIS_RIGHT_X, 1]]],
	"cam_up": [[], [], [], [[JOY_AXIS_RIGHT_Y, -1]]],
	"cam_down": [[], [], [], [[JOY_AXIS_RIGHT_Y, 1]]],
	"jump": [[KEY_SPACE], [], [JOY_BUTTON_A], []],
	"light": [[KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_X], []],
	"heavy": [[KEY_K], [MOUSE_BUTTON_RIGHT], [JOY_BUTTON_Y], []],
	"dodge": [[KEY_Q], [], [JOY_BUTTON_B], []],
	"sprint": [[KEY_SHIFT], [], [JOY_BUTTON_LEFT_STICK], []],
	"swing": [[KEY_E], [], [], [[JOY_AXIS_TRIGGER_RIGHT, 1]]],
	"zip": [[KEY_F], [], [], [[JOY_AXIS_TRIGGER_LEFT, 1]]],
	"shot": [[KEY_R], [], [JOY_BUTTON_RIGHT_SHOULDER], []],
	"yank": [[KEY_T], [MOUSE_BUTTON_MIDDLE], [JOY_BUTTON_LEFT_SHOULDER], []],
	"barrier": [[KEY_G], [], [JOY_BUTTON_DPAD_DOWN], []],
	"interact": [[KEY_C], [], [JOY_BUTTON_DPAD_UP], []],
	"lock": [[KEY_TAB], [], [JOY_BUTTON_RIGHT_STICK], []],
	"special": [[KEY_V], [], [JOY_BUTTON_DPAD_LEFT], []],
	"pause": [[KEY_ESCAPE], [], [JOY_BUTTON_START], []],
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in ACTIONS:
		InputMap.add_action(a, 0.25)
		var d: Array = ACTIONS[a]
		for k in d[0]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in d[1]:
			var e := InputEventMouseButton.new()
			e.button_index = b
			InputMap.action_add_event(a, e)
		for b in d[2]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(a, e)
		for ax in d[3]:
			var e := InputEventJoypadMotion.new()
			e.axis = ax[0]
			e.axis_value = ax[1]
			InputMap.action_add_event(a, e)
	load_settings()
	new_progress()

## Replaces the keyboard or pad binding of an action, keeping the other devices.
func rebind(action: String, ev: InputEvent) -> void:
	var pad := ev is InputEventJoypadButton or ev is InputEventJoypadMotion
	for old in InputMap.action_get_events(action):
		var old_pad := old is InputEventJoypadButton or old is InputEventJoypadMotion
		if old_pad == pad:
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, ev)
	save_settings()

func binding_name(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var code: int = e.physical_keycode if e.physical_keycode else e.keycode
			return OS.get_keycode_string(code)
		if e is InputEventMouseButton:
			return "Mouse %d" % e.button_index
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return "Pad %d" % e.button_index
	return "Pad stick"

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in settings:
		c.set_value("settings", k, settings[k])
	for a in ACTIONS:
		c.set_value("input", a, InputMap.action_get_events(a))
	c.save(SETTINGS_PATH_OVERRIDE)

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH_OVERRIDE) != OK:
		return
	for k in settings:
		settings[k] = c.get_value("settings", k, settings[k])
	for a in ACTIONS:
		if c.has_section_key("input", a):
			InputMap.action_erase_events(a)
			for e in c.get_value("input", a):
				InputMap.action_add_event(a, e)

func apply_settings() -> void:
	settings_changed.emit()
	save_settings()

# --- progress -------------------------------------------------------------

func new_progress(difficulty := 1) -> void:
	progress = {
		"version": SAVE_VERSION, "difficulty": difficulty, "completed": 0, "costume": "suit",
		"scrolls": [], "mission": 0, "checkpoint": 0, "best_trial": 0.0, "trial_beaten": false,
		"arena_best": 0, "ng_plus": false, "ranks": {},
	}

func slot_path(i: int) -> String:
	return "user://save%d.json" % i

func save_game() -> bool:
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(progress))
	return true

func load_game(i: int) -> bool:
	var f := FileAccess.open(slot_path(i), FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or int(d.get("version", 0)) != SAVE_VERSION:
		return false
	new_progress()
	for k in progress:
		if d.has(k):
			progress[k] = d[k]
	for k in ["version", "difficulty", "completed", "mission", "checkpoint", "arena_best"]:
		progress[k] = int(progress[k])
	slot = i
	return true

func slot_summary(i: int) -> String:
	var f := FileAccess.open(slot_path(i), FileAccess.READ)
	if f == null:
		return "Empty"
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return "Damaged"
	return "%d missions, %d scrolls, %s" % [int(d.get("completed", 0)), (d.get("scrolls", []) as Array).size(),
		DIFFICULTY[clampi(int(d.get("difficulty", 1)), 0, 2)]]

func costume_unlocked(c: Dictionary) -> bool:
	if c.has("scrolls"):
		return progress.scrolls.size() >= c.scrolls
	if c.has("trial"):
		return progress.trial_beaten
	return progress.completed >= c.need

## Damage taken and enemy health multipliers.
func damage_scale() -> float:
	return [0.55, 1.0, 1.6][progress.difficulty] * (1.3 if progress.ng_plus else 1.0)

func health_scale() -> float:
	return [0.8, 1.0, 1.3][progress.difficulty] * (1.4 if progress.ng_plus else 1.0)
