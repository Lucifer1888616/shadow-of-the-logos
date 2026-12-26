class_name CameraRig
extends Node3D
## Third-person orbit camera with wall avoidance.

var cam := Camera3D.new()
var yaw := 0.0
var pitch := -0.25
var dist := 4.6
var target: Player
var idle_look := 9.0
var shake := 0.0
var _focus := Vector3.ZERO
var _d := 4.6
var lift := 0.0
var sky: MeshInstance3D

func _ready() -> void:
	cam.fov = 68
	cam.near = 0.15
	cam.far = 300.0
	add_child(cam)
	cam.current = true

func _back(p: float) -> Vector3:
	return Vector3(sin(yaw) * cos(p), -sin(p), cos(yaw) * cos(p))

## How far the camera can sit from the focus at this pitch.
func _room(p: float, want: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(_focus, _focus + _back(p) * (want + 0.3), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(0.5, _focus.distance_to(hit.position) - 0.3) if hit else want

func snap() -> void:
	_focus = target.global_position + Vector3(0, 0.6, 0)
	_d = dist

func look(rel: Vector2) -> void:
	var s: float = Game.settings.mouse * 0.0032
	yaw -= rel.x * s
	pitch += rel.y * s * (1.0 if Game.settings.invert_y else -1.0)
	pitch = clampf(pitch, -1.35, 1.2)
	idle_look = 0.0

func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func aim_dir() -> Vector3:
	return -cam.global_transform.basis.z

func _physics_process(delta: float) -> void:
	if target == null:
		return
	idle_look += delta
	var stick := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if stick.length() > 0.05:
		look(stick * delta * 750.0)
	var lock := target.lock_target
	if is_instance_valid(lock):
		var d := lock.global_position - target.global_position
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), delta * 6.0)
		pitch = lerpf(pitch, -0.3, delta * 3.0)
	elif idle_look > 1.2:
		var v := target.velocity
		if Vector2(v.x, v.z).length() > 4.0 and target.state in [Player.S.SWING, Player.S.GROUND, Player.S.AIR, Player.S.ZIP, Player.S.MANTLE]:
			var want := atan2(-v.x, -v.z)
			if absf(angle_difference(yaw, want)) < 2.3:
				yaw = lerp_angle(yaw, want, delta * (1.8 if target.state == Player.S.SWING else 0.9))
		if target.state == Player.S.WALL:
			var n := target.normal
			yaw = lerp_angle(yaw, atan2(n.x, n.z), delta * 2.0)
			pitch = lerpf(pitch, -0.05, delta)
	var head := Vector3(0, 0.6, 0)
	if target.state == Player.S.CEILING:
		head = Vector3(0, -0.5, 0)
	var want_focus := target.global_position + head
	_focus = _focus.lerp(want_focus, minf(1.0, delta * 18.0))
	if _focus.distance_to(want_focus) > 3.0:
		_focus = want_focus
	var want := dist + (1.6 if target.state == Player.S.SWING else 0.0)
	# Cramped against something: tip the camera up and over instead of closing in.
	var lift_goal := 0.0
	var best := _room(pitch, want)
	if best < minf(2.6, want):
		for extra in [-0.35, -0.7, -1.05]:
			var room := _room(maxf(pitch + extra, -1.4), want)
			if room > best + 0.3:
				best = room
				lift_goal = extra
			if best >= 2.6:
				break
	lift = lerpf(lift, lift_goal, minf(1.0, delta * 7.0))
	var tilt := clampf(pitch + lift, -1.4, 1.2)
	var back := _back(tilt)
	var clear := _room(tilt, want)
	if clear < _d:
		_d = minf(lerpf(_d, clear, minf(1.0, delta * 20.0)), clear + 0.25)
	else:
		_d = lerpf(_d, clear, minf(1.0, delta * 3.0))
	# Too close to see past: hide the figure rather than fill the screen with it.
	if _d < 1.0:
		target.model.visible = false
	# The view widens with speed.
	var fast := clampf((target.velocity.length() - 10.0) / 20.0, 0.0, 1.0)
	cam.fov = lerpf(cam.fov, 68.0 + 14.0 * fast, minf(1.0, delta * 4.0))
	var pos := _focus + back * _d
	shake = maxf(0.0, shake - delta * 2.5)
	pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.12
	cam.global_position = pos
	cam.look_at(pos - back, Vector3.UP)
	if sky:
		sky.global_position = Vector3(pos.x, pos.y * 0.6 + 14.0, pos.z)
