class_name ArenaCamera
extends Node
## Films the fight. It opens high over the whole ring and then works the side
## of the duel: following rushes, circling clashes and never standing still.
## The camera keeps to the near side of the fighters, so left stays left.

const RING_EDGE := 9.1

var camera: Camera3D
var mine: Node3D
var rival: Node3D
var shot := "ring"
## Who the shot is about, for the shots that follow one fighter.
var star: Node3D

var _clock := 0.0
var _shot_time := 0.0
var _yaw := -0.9
var _pitch := 0.78
var _away := 52.0
var _roll := 0.0
var _fov := 38.0
var _look := Vector3.ZERO
var _shake := 0.0
var _swing := 1.0


func cut_to(name: String, who: Node3D = null) -> void:
	if name != shot:
		_shot_time = 0.0
		_swing = -_swing
	shot = name
	star = who


## Jumps straight to the current shot without easing.
func settle() -> void:
	_move(1000.0)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func step(delta: float) -> void:
	_clock += delta
	_shot_time += delta
	_shake = maxf(0.0, _shake - delta * 1.9)
	_move(delta)


func _move(delta: float) -> void:
	var middle := (mine.global_position + rival.global_position) * 0.5
	var gap := Vector2(mine.global_position.x - rival.global_position.x, mine.global_position.z - rival.global_position.z).length()
	var t := _shot_time
	# What each shot wants: turn, tilt, distance, width of view, roll, point, pace.
	var yaw := 0.0
	var pitch := 0.16
	var away := maxf(6.6, gap * 1.25 + 3.2)
	var fov := 38.0
	var roll := 0.0
	var point := middle + Vector3(0, 0.85, 0)
	var pace := 3.0
	match shot:
		"ring":
			yaw = -0.9 + t * 0.20
			pitch = 0.78 - t * 0.02
			away = 50.0 - t * 2.4
			point = Vector3(0, 0.5, 0)
			pace = 2.2
		"swoop":
			# The long way down from the whole ring to the side of the duel.
			var k := smoothstep(0.0, 2.6, t)
			yaw = lerpf(-0.75, 0.16, k)
			pitch = lerpf(0.72, 0.15, k)
			away = lerpf(42.0, 7.8, k)
			pace = 5.0
		"duel":
			yaw = sin(t * 0.55) * 0.34 * _swing
			pitch = 0.17 + sin(t * 0.42 + 1.0) * 0.06
			away += sin(t * 0.7) * 0.9
			roll = sin(t * 0.5) * 0.015
		"crane":
			# A breath between blows: up and round, then back down.
			yaw = (0.42 - t * 0.24) * _swing
			pitch = 0.20 + sin(minf(t * 0.95, PI)) * 0.42
			away += 2.4 + sin(minf(t * 0.95, PI)) * 3.2
		"chase":
			# Low, slung behind the shoulder of whoever is rushing in.
			var behind := signf(middle.x - star.global_position.x)
			yaw = -0.62 * (behind if behind != 0.0 else 1.0)
			pitch = 0.09
			away = maxf(5.0, gap * 0.9 + 3.0) - minf(t, 0.8) * 1.2
			point = star.global_position.lerp(middle, 0.6) + Vector3(0, 0.8, 0)
			fov = 46.0
			roll = 0.035 * behind
			pace = 5.5
		"impact":
			yaw = (0.10 + t * 0.35) * _swing
			pitch = 0.11
			away = 5.3 + t * 0.9
			fov = 33.0
			roll = 0.05 * _swing
			pace = 9.0
		"circle":
			yaw = lerpf(-0.80, 0.80, smoothstep(0.0, 2.8, t)) * _swing
			pitch = 0.10 + sin(t * 1.1) * 0.05
			away = 5.6 - sin(minf(t, 2.8) / 2.8 * PI) * 1.0
			pace = 5.0
		"close":
			yaw = (0.34 - t * 0.14) * _swing
			pitch = 0.10
			away = 4.6 - minf(t, 2.5) * 0.35
			point = star.global_position + Vector3(0, 0.95, 0)
			fov = 34.0
			pace = 4.5
		"leap":
			yaw = -0.30 * _swing + t * 0.25 * _swing
			pitch = 0.02
			away = maxf(7.0, gap * 1.1 + 4.0)
			point = star.global_position.lerp(middle, 0.5) + Vector3(0, 0.9, 0)
			fov = 42.0
			roll = -0.04 * _swing
			pace = 6.0
		"hero":
			yaw = -0.45 + t * 0.20
			pitch = 0.07 + minf(t, 6.0) * 0.025
			away = 5.0 + minf(t, 9.0) * 0.55
			point = star.global_position + Vector3(0, 1.0, 0)
			pace = 2.4
	var ease_in := 1.0 - exp(-delta * pace)
	_yaw = lerpf(_yaw, yaw, ease_in)
	_pitch = lerpf(_pitch, pitch, ease_in)
	_away = lerpf(_away, away, ease_in)
	_fov = lerpf(_fov, fov, ease_in)
	_roll = lerpf(_roll, roll, ease_in)
	_look = _look.lerp(point, 1.0 - exp(-delta * (pace + 2.0)))

	# A hand-held breath on top, stronger when close.
	var breath := Vector3(sin(_clock * 1.7) + sin(_clock * 2.9) * 0.4, sin(_clock * 2.2 + 1.0), 0) * 0.035
	var spot := _look + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _away + breath
	# Stay off the boards and the sand.
	var flat := Vector2(spot.x, spot.z)
	var inside := 1.0 - smoothstep(4.5, 9.0, spot.y)
	if flat.length() > RING_EDGE:
		flat = flat.lerp(flat.normalized() * RING_EDGE, inside)
	spot = Vector3(flat.x, maxf(spot.y, 0.55), flat.y)
	var jolt := Vector3(sin(_clock * 71.0), sin(_clock * 83.0 + 2.0), 0) * _shake * _shake * 0.45
	camera.position = spot
	camera.look_at(_look + jolt, Vector3.UP.rotated((_look - spot).normalized(), _roll))
	camera.fov = _fov
