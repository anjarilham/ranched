class_name ArenaCamera
extends Node
## Films the fight. It opens high over the whole ring and then works the side
## of the duel, travelling round with the fighters as they wander and never
## standing still. Close together it sits low beside them; far apart it climbs
## until both fit. It stays on one side of the pair, so left stays left.

const RING_EDGE := 9.1
## Fastest it swings round after the pair, in radians a second.
const SWING_ROUND := 1.15

var camera: Camera3D
var mine: ArenaFighter
var rival: ArenaFighter
var shot := "ring"
## Who the shot is about, for the shots that follow one fighter.
var star: ArenaFighter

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
## The side it films from: square to the line between the two.
var _side := 0.0


func cut_to(name: String, who: ArenaFighter = null) -> void:
	if name != shot:
		_shot_time = 0.0
		_swing = -_swing
	shot = name
	star = who


## Jumps straight to the current shot without easing.
func settle() -> void:
	_move(1000.0)


## The level direction from the fighters towards the camera.
func near_side() -> Vector3:
	return Vector3(sin(_side), 0, cos(_side))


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
	var line := rival.global_position - mine.global_position
	var square := atan2(-line.z, line.x)
	var turn := clampf(wrapf(square - _side, -PI, PI) * 2.0, -SWING_ROUND, SWING_ROUND)
	_side = wrapf(square if delta > 1.0 else _side + turn * delta, -PI, PI)
	var wide := smoothstep(3.5, 11.0, gap)
	var yaw := 0.0
	var pitch := 0.16 + wide * 0.30
	# It comes nearer to small ones and stands back for big ones.
	var size := clampf((mine.rig.size() + rival.rig.size()) * 0.5, 0.8, 1.5)
	var big := clampf(star.rig.size(), 0.6, 1.6) if star else 1.0
	# A close look at one must not be blocked by a big one beside it.
	var clear := maxf(big, 0.95 * maxf(mine.rig.size(), rival.rig.size()))
	var away := maxf(7.0 * size, gap * 1.02 + 4.0 * size)
	var fov := 38.0
	var roll := 0.0
	var point := middle + Vector3(0, 0.85 * size, 0)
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
			pitch += sin(t * 0.42 + 1.0) * 0.06
			away += sin(t * 0.7) * 0.9
			roll = sin(t * 0.5) * 0.015
		"crane":
			# A breath between blows: up and round, then back down.
			yaw = sin(t * 0.9) * 0.45 * _swing
			pitch += sin(minf(t * 0.95, PI)) * 0.34
			away += 2.4 + sin(minf(t * 0.95, PI)) * 3.2
		"chase":
			# Low, slung behind the shoulder of whoever is rushing in.
			var behind := 1.0 if star == mine else -1.0
			yaw = -0.55 * behind
			pitch = 0.10 + wide * 0.16
			away = maxf(5.6, gap * 0.9 + 3.4) * size - minf(t, 0.8) * 1.0
			point = star.global_position.lerp(middle, 0.6) + Vector3(0, 0.8 * size, 0)
			fov = 46.0
			roll = 0.035 * behind
			pace = 5.5
		"impact":
			yaw = (0.10 + t * 0.35) * _swing
			pitch = 0.11
			away = 5.3 * size + t * 0.9
			fov = 33.0
			roll = 0.05 * _swing
			point = star.global_position.lerp(middle, 0.45 if gap < 5.0 else 0.0) + Vector3(0, 0.85 * size, 0)
			pace = 7.0
		"close":
			yaw = (0.34 - t * 0.14) * _swing
			pitch = 0.10
			away = 4.6 * clear - minf(t, 2.5) * 0.35
			point = star.global_position + Vector3(0, 0.95 * big, 0)
			fov = 34.0
			pace = 4.5
		"leap":
			yaw = -0.30 * _swing + t * 0.25 * _swing
			pitch = 0.05 + wide * 0.12
			away = maxf(7.0, gap * 1.1 + 4.0) * size
			point = star.global_position.lerp(middle, 0.5) + Vector3(0, 0.9, 0)
			fov = 42.0
			roll = -0.04 * _swing
			pace = 6.0
		"hero":
			# From the winner's own side, so the loser does not lie in the way.
			yaw = (0.75 - minf(t, 8.0) * 0.06) * (-1.0 if star == mine else 1.0)
			pitch = 0.07 + minf(t, 6.0) * 0.025
			away = 5.0 * big + maxf(0.0, big - 1.0) * 4.0 + minf(t, 9.0) * 0.55
			point = star.global_position + Vector3(0, big, 0)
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
	# Looking a little low leaves room for the boards along the bottom.
	var aim := _look - Vector3(0, _away * 0.055, 0)
	var around := _side + _yaw
	var spot := _look + Vector3(sin(around) * cos(_pitch), sin(_pitch), cos(around) * cos(_pitch)) * _away + breath
	# Over the stands it rises to clear the crowd and the roof.
	var out := maxf(0.0, Vector2(spot.x, spot.z).length() - RING_EDGE)
	spot.y = maxf(spot.y, 0.55 + smoothstep(0.0, 1.5, out) * 1.9 + out * 0.95)
	var jolt := Vector3(sin(_clock * 71.0), sin(_clock * 83.0 + 2.0), 0) * _shake * _shake * 0.45
	camera.position = spot
	camera.look_at(aim + jolt, Vector3.UP.rotated((aim - spot).normalized(), _roll))
	camera.fov = _fov
