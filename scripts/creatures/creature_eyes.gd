class_name CreatureEyes
extends RefCounted
## The four kinds of eyes in the game. All are small, set into the head and
## without white. Pick one that suits the creature's character; a creature may
## also have none: then leave out its eyes and let brows, mouth and posture speak.
##   brown  like a gorilla's: gentle, wise     ember  glowing, no pupil: fire, spirits, bosses
##   amber  a wild animal's: the usual choice  dark   black with one light: small or shy ones

const STYLES := {
	# iris, its rim, size of the pupil beside the eye, opening [half width, half height, slant]
	"brown": {"iris": Color(0.62, 0.32, 0.11), "rim": Color(0.09, 0.05, 0.04), "pupil": 0.31, "open": [1.08, 0.81, 6.0]},
	"ember": {"iris": Color(1.0, 0.66, 0.20), "rim": Color(0.80, 0.22, 0.03), "pupil": 0.0, "open": [1.15, 0.50, 14.0]},
	"amber": {"iris": Color(1.0, 0.70, 0.16), "rim": Color(0.30, 0.13, 0.05), "pupil": 0.21, "open": [1.15, 0.77, 12.0]},
	"dark": {"iris": Color(0.05, 0.045, 0.055), "rim": Color(0.05, 0.045, 0.055), "pupil": 0.0, "open": [0.96, 0.77, 6.0]},
}
const LIGHT := Color(0.95, 0.93, 0.85)


## Adds the bones of a face to `b`. `eye` and `brow` are those on the right,
## `mouth` is the middle of the mouth.
static func add_bones(b: Array, head: int, eye: Vector3, yaw: float, brow: Vector3, mouth: Vector3) -> void:
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		var at := Vector3(s * eye.x, eye.y, eye.z)
		for part in ["lid", "low", "eye"]:
			b.append([part + side, head, at])
		b.append(["pupil" + side, b.size() - 1, at + Vector3(s * yaw, 0, 1).normalized() * 0.04])
		b.append(["brow" + side, head, Vector3(s * brow.x, brow.y, brow.z)])
		b.append(["lip" + side, head, mouth])


## Sets one eye into a sculpted head. `s` is -1 for the left and 1 for the right,
## `at` its middle, `r` its radius and `yaw` how far it looks outwards. Without
## `moves`, all of it belongs to the head: for sketches that have no face bones.
## `glow` gives ember eyes another colour.
static func sculpted(c: Sculpt, style: String, head: String, s: float, at: Vector3, r: float, skin: Color, yaw: float = 0.30, moves: bool = true, glow: Color = Color.BLACK) -> void:
	var look: Dictionary = STYLES[style]
	var iris: Color = look["iris"] if glow == Color.BLACK else glow
	var rim: Color = look["rim"] if glow == Color.BLACK else glow.darkened(0.55)
	var side := "_l" if s < 0.0 else "_r"
	var on := func(part: String) -> String: return part + side if moves else head
	var ahead := Vector3(s * yaw, 0, 1).normalized()
	var turn := rad_to_deg(atan(yaw)) * s
	var open: Array = look["open"]
	var socket := c.ball(head, at + ahead * r * 0.96, Vector3(r * open[0], r * open[1], r * 1.06), skin.darkened(0.45), r * 0.27, Vector3(0, turn, s * open[2]))
	socket.cut = true
	# Lids wear the skin's colour slot; the eye itself is the same on every mix.
	var skin_slot := c._slot
	c.paint_as(0)
	c.orb(on.call("eye"), at, Vector3.ONE * r, iris, Sculpt.GLOW if style == "ember" else Sculpt.WET, 1.0, Vector3.ZERO, rim, ahead)
	if look["pupil"] > 0.0:
		var p: float = r * look["pupil"]
		c.orb(on.call("pupil"), at + ahead * r * 0.82, Vector3(p, p, r * 0.22), Color(0.05, 0.03, 0.03), Sculpt.WET, 1.0, Vector3(0, turn, 0))
	if style != "ember":
		# One small catch of light, always from the same side.
		c.orb(head, at + (ahead + Vector3(-0.22, 0.20, 0)).normalized() * r * 0.97, Vector3.ONE * r * 0.12, LIGHT, Sculpt.GLOW)
	c.paint_as(skin_slot)
	c.orb(on.call("lid"), at, Vector3.ONE * r * 1.15, skin.darkened(0.10), Sculpt.HIDE, 0.52, Vector3(-25, turn, 0))
	c.orb(on.call("low"), at, Vector3.ONE * r * 1.13, skin, Sculpt.HIDE, 0.52, Vector3(210, turn, 0))
