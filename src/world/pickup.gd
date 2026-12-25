class_name Pickup
extends Node3D
## Scrolls, health ankhs and quest objects; all can be retrieved by filament.

var kind := "health"
var id := ""
var pulled := false
var _t := 0.0

func _ready() -> void:
	add_to_group("pickup")
	match kind:
		"scroll":
			MeshKit.inst(MeshKit.prism(Vector2(0.09, 0.09), Vector2(0.09, 0.09), 0.5), Mats.color(Color(0.95, 0.85, 0.55), 0.7), Vector3(0, 0.25, 0), self)
			for y in [0.25, -0.25]:
				MeshKit.inst(MeshKit.box(Vector3(0.24, 0.07, 0.24)), Mats.color(Color(0.1, 0.8, 0.5), 0.8), Vector3(0, y, 0), self)
		"health":
			var m := Mats.color(Color(0.3, 1.0, 0.55), 0.8)
			MeshKit.inst(MeshKit.box(Vector3(0.1, 0.4, 0.1)), m, Vector3(0, -0.12, 0), self)
			MeshKit.inst(MeshKit.box(Vector3(0.34, 0.09, 0.09)), m, Vector3(0, 0.06, 0), self)
			MeshKit.inst(MeshKit.prism(Vector2(0.12, 0.05), Vector2(0.12, 0.05), 0.2), m, Vector3(0, 0.32, 0), self)
		"relic":
			MeshKit.inst(MeshKit.prism(Vector2(0.02, 0.02), Vector2(0.35, 0.35), 0.4, 4, false), Mats.color(Color(0.5, 1.0, 0.9), 0.9), Vector3(0, 0.4, 0), self)
			MeshKit.inst(MeshKit.prism(Vector2(0.35, 0.35), Vector2(0.02, 0.02), 0.4, 4, false), Mats.color(Color(0.2, 0.8, 0.7), 0.9), Vector3.ZERO, self)

func _process(delta: float) -> void:
	_t += delta
	rotate_y(delta * 2.5)
	$".".position.y += sin(_t * 3.0) * 0.004
	var lvl := get_parent() as Level
	if lvl == null or lvl.player == null:
		return
	var to := lvl.player.global_position - global_position
	if pulled:
		global_position += to.normalized() * minf(to.length(), 28.0 * delta)
	if to.length() < 1.1 and kind != "relic":
		collect(lvl)

func collect(lvl: Level) -> void:
	if kind == "scroll":
		if not id in Game.progress.scrolls:
			Game.progress.scrolls.append(id)
		lvl.player.toast("Scroll %d/%d  (see Archives)" % [Game.progress.scrolls.size(), Lore.SCROLLS.size()])
	elif kind == "health":
		if lvl.player.hp >= lvl.player.max_hp:
			return
		lvl.player.hp = minf(lvl.player.max_hp, lvl.player.hp + 35.0)
	Sfx.play("pickup")
	Fx.burst(lvl, global_position, Color(0.4, 1.0, 0.6))
	queue_free()
