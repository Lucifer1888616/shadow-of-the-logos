class_name Civilian
extends Node3D
## Someone in danger. Holds on until the timer runs out, then falls; can be caught mid-air.

signal saved
signal lost

var time_left := 30.0
var level: Level
var falling := false
var vy := 0.0
var done := false
var model: Humanoid
var strand := Fx.Strand.new()

func _ready() -> void:
	model = Humanoid.new().build("cloth_civ", "face_civ", "", Color(0.55, 0.38, 0.28), 0.95, Color(0.55, 0.38, 0.28))
	add_child(model)
	model.play("cower")
	var beacon := MeshKit.inst(MeshKit.box(Vector3(0.3, 0.3, 0.3)), Mats.color(Color(1.0, 0.8, 0.2), 1.0), Vector3(0, 3.0, 0), self)
	beacon.rotation = Vector3(0.8, 0.8, 0)
	add_child(strand)
	strand.visible = false

func _physics_process(delta: float) -> void:
	if done or level.player == null:
		return
	if not falling:
		time_left -= delta
		if time_left <= 0.0:
			falling = true
			model.play("fall")
			level.player.toast("They're falling!")
	else:
		vy -= 7.0 * delta
		var next := global_position + Vector3(0, vy * delta, 0)
		if level.player.ray(global_position + Vector3(0, 0.5, 0), next).size() > 0:
			done = true
			model.play("down")
			lost.emit()
			return
		global_position = next
	var p := level.player
	var d := p.global_position.distance_to(global_position + Vector3(0, 0.9, 0))
	var reeled := Input.is_action_just_pressed("yank") and p.has_filament and d < 16.0
	if d < 2.4 or reeled:
		done = true
		if reeled:
			global_position = p.global_position + p.facing * 1.0 + Vector3(0, -Player.HALF, 0)
			Sfx.play("web")
		model.play("idle")
		Sfx.play("pickup")
		p.note("rescue")
		saved.emit()
