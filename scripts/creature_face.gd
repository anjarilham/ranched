class_name CreatureFace
extends Node
## What a creature's face shows. It moves whichever of these parts the body has:
## lid, low (lower lid), brow, eye, pupil, lip and ear, each with _l and _r, and jaw
## or maw. Drawn faces (drawn_face.gd) have dot, shut and glee eyes, corner, chin
## and tongue instead, and a crab has its eyes on a stalk. Sculpted and simple creatures share it, so a feeling added here works
## on all of them.

## How each feeling looks:
##   lid    upper lids, 1 is shut and below 0 is wide open
##   low    lower lids pushed up, as by a smile or a squint
##   brow   brows up or down     slant  inner ends down (angry) or up (sad)
##   jaw    how far the mouth is open
##   smile  corners of the mouth up or down     pupil  size of the pupils
const FEELINGS := {
	"calm": {"lid": 0.06, "low": 0.0, "brow": 0.0, "slant": 0.0, "jaw": 0.05, "smile": 0.15, "pupil": 1.0},
	"happy": {"lid": -0.05, "low": 0.28, "brow": 0.5, "slant": -0.2, "jaw": 0.16, "smile": 1.0, "pupil": 1.15},
	"joyful": {"lid": 0.0, "low": 0.50, "brow": 0.9, "slant": -0.25, "jaw": 0.55, "smile": 1.0, "pupil": 1.25},
	"tired": {"lid": 0.33, "low": 0.05, "brow": -0.1, "slant": -0.55, "jaw": 0.10, "smile": -0.35, "pupil": 1.0},
	"asleep": {"lid": 1.0, "low": 0.25, "brow": -0.1, "slant": -0.2, "jaw": 0.06, "smile": 0.25, "pupil": 1.0},
	"worried": {"lid": -0.10, "low": 0.0, "brow": 0.6, "slant": -1.0, "jaw": 0.10, "smile": -0.8, "pupil": 0.75},
	"sulky": {"lid": 0.26, "low": 0.15, "brow": -0.6, "slant": 0.55, "jaw": 0.0, "smile": -0.9, "pupil": 0.9},
	"focused": {"lid": 0.18, "low": 0.25, "brow": -0.4, "slant": 0.55, "jaw": 0.03, "smile": 0.0, "pupil": 0.9},
	"straining": {"lid": 0.18, "low": 0.45, "brow": -0.5, "slant": 0.75, "jaw": 0.28, "smile": -0.5, "pupil": 0.8},
	"fierce": {"lid": 0.06, "low": 0.25, "brow": -0.7, "slant": 1.0, "jaw": 0.62, "smile": -0.3, "pupil": 0.65},
	"hurt": {"lid": 0.75, "low": 0.85, "brow": -0.3, "slant": -0.7, "jaw": 0.55, "smile": -1.0, "pupil": 0.7},
	"scared": {"lid": -0.35, "low": 0.0, "brow": 1.0, "slant": -0.9, "jaw": 0.35, "smile": -0.8, "pupil": 0.45},
	"curious": {"lid": -0.20, "low": 0.0, "brow": 0.9, "slant": -0.1, "jaw": 0.06, "smile": 0.3, "pupil": 1.25},
	"dizzy": {"lid": 0.25, "low": 0.10, "brow": 0.3, "slant": -0.4, "jaw": 0.38, "smile": -0.4, "pupil": 0.5},
	"weary": {"lid": 0.32, "low": 0.05, "brow": 0.2, "slant": -0.7, "jaw": 0.50, "smile": -0.3, "pupil": 1.0},
	"unimpressed": {"lid": 0.30, "low": 0.10, "brow": -0.2, "slant": 0.0, "jaw": 0.0, "smile": -0.35, "pupil": 1.0},
	"fainted": {"lid": 1.0, "low": 0.40, "brow": 0.1, "slant": -0.7, "jaw": 0.40, "smile": -0.5, "pupil": 1.0},
}

var feeling := "calm"
## Added to every feeling: a cheerful creature is cheerful even when it is tired.
var nature := {}

var _joints := {}
var _rest := {}
var _now: Dictionary = (FEELINGS["calm"] as Dictionary).duplicate()
var _brief := ""
var _brief_left := 0.0
var _clock := 0.0
var _blink := 2.0
var _gaze := Vector2.ZERO
var _size := 1.0


## `size` is how big the face is beside Bramble's: it scales how far brows travel.
func setup(joints: Dictionary, size: float, seed_text: String) -> CreatureFace:
	_joints = joints
	_size = size
	for k in joints:
		_rest[k] = (joints[k] as Node3D).position
	_clock = float(absi(hash(seed_text)) % 50) * 0.1
	_blink = 0.5 + fmod(_clock, 3.0)
	# After the poses, before a sculpted body copies everything to its bones.
	process_priority = 5
	return self


## What it feels from now on.
func feel(what: String) -> void:
	feeling = what if FEELINGS.has(what) else "calm"


## A short reaction; afterwards it goes back to what it felt.
func react(what: String, seconds: float) -> void:
	_brief = what
	_brief_left = seconds


func shown() -> String:
	return _brief if _brief_left > 0.0 else feeling


## Takes on the feeling at once.
func settle() -> void:
	_now = (FEELINGS[shown()] as Dictionary).duplicate()
	for k in nature:
		_now[k] += nature[k]
	_blink = 2.0
	_apply(0.0)


func _process(delta: float) -> void:
	_clock += delta
	_brief_left = maxf(0.0, _brief_left - delta)
	_blink -= delta
	if _blink < -0.16:
		_blink = 1.6 + fmod(_clock * 7.3, 3.4)
	var want: Dictionary = FEELINGS[shown()]
	# Pain and fright come quickly, moods slowly.
	var quick := 20.0 if shown() in ["hurt", "fierce", "scared"] else 8.0
	for k in _now:
		_now[k] = lerpf(_now[k], want[k] + nature.get(k, 0.0), minf(1.0, delta * quick))
	_apply(delta)


func _apply(delta: float) -> void:
	var shut := 1.0 - absf(_blink + 0.08) / 0.08 if _blink < 0.0 else 0.0
	var look := Vector2(signf(sin(_clock * 0.83)) * maxf(0.0, absf(sin(_clock * 0.83)) - 0.55) * 0.9, 0.0)
	if shown() == "dizzy":
		look = Vector2(cos(_clock * 7.0), sin(_clock * 7.0)) * 0.34
	elif shown() in ["fierce", "focused", "straining", "unimpressed"]:
		look = Vector2.ZERO
	_gaze = _gaze.lerp(look, minf(1.0, delta * 14.0))
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		_turn("lid_" + side, Vector3(maxf(_now["lid"], shut) * 1.25, 0, 0))
		_turn("low_" + side, Vector3(_now["low"] * -0.95, 0, 0))
		_turn("eye_" + side, Vector3(_gaze.y, _gaze.x, 0))
		_turn("brow_" + side, Vector3(0, 0, s * _now["slant"] * 0.26))
		_turn("lip_" + side, Vector3(0, 0, s * _now["smile"] * 0.30))
		# Ears lie back when it is angry or unhappy.
		var back := clampf(_now["smile"] * -0.5 + maxf(_now["slant"], 0.0) * 0.4, -0.10, 0.8)
		_turn("ear_" + side, Vector3(-back, 0, -s * back * 0.5))
		if _joints.has("brow_" + side):
			_joints["brow_" + side].position = _rest["brow_" + side] + Vector3(0, _now["brow"] * 0.026 * _size, 0)
			if _joints.has("dot_" + side):
				# A drawn brow slides down over a round forehead, not into it.
				_joints["brow_" + side].position.z += maxf(0.0, -float(_now["brow"])) * 0.030 * _size + absf(_now["slant"]) * 0.006
		if _joints.has("pupil_" + side):
			_joints["pupil_" + side].scale = Vector3(_now["pupil"], _now["pupil"], 1.0)
	var open: float = _now["jaw"]
	_turn("jaw", Vector3(open + sin(_clock * 2.2) * 0.025, 0, 0))
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		if _joints.has("dot_" + side):
			_draw_eye(side, maxf(_now["lid"], shut))
		if _joints.has("corner_" + side):
			_joints["corner_" + side].position = _rest["corner_" + side] + Vector3(0, clampf(_now["smile"], -1.1, 1.2) * (0.045 if _now["smile"] > 0.0 else 0.062), 0)
		# Stalks droop when it is unhappy and lean in when it is angry.
		_turn("stalk_" + side, Vector3(maxf(0.0, -float(_now["smile"])) * 0.30 + sin(_clock * 1.9 + s) * 0.04, 0, s * (_now["slant"] * 0.16 + sin(_clock * 1.3 + s) * 0.05)))
	if _joints.has("chin"):
		var gape := clampf(open * 1.45, 0.0, 1.15)
		_joints["chin"].position = (_rest["mouth"] as Vector3).lerp(_rest["chin"], gape)
		_joints["tongue"].scale = Vector3(clampf(gape * 1.6, 0.02, 1.0), maxf(gape, 0.02), clampf(gape * 1.6, 0.02, 1.0))
	if _joints.has("maw"):
		_joints["maw"].scale = Vector3(1.0 - open * 0.20, 0.10 + open * 0.95, 1.0)


## A drawn eye: a dark dot that narrows, or a curved line when it is shut.
func _draw_eye(side: String, lid: float) -> void:
	var gleeful: bool = _now["low"] > 0.42 and _now["smile"] > 0.25
	var closed := lid > 0.62 and not gleeful
	var open := clampf(1.0 - lid * 1.15, 0.25, 1.25)
	var wide: float = lerpf(1.0, _now["pupil"], 0.45)
	(_joints["dot_" + side] as Node3D).scale = Vector3.ONE * 0.02 if gleeful or closed else Vector3(wide, open, 1.0)
	(_joints["shut_" + side] as Node3D).scale = Vector3.ONE * (1.0 if closed else 0.02)
	(_joints["glee_" + side] as Node3D).scale = Vector3.ONE * (1.0 if gleeful else 0.02)


func _turn(part: String, to: Vector3) -> void:
	if _joints.has(part):
		(_joints[part] as Node3D).rotation = to
