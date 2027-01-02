class_name UiSkin
extends RefCounted
## The carved-wood look of the menus. Boards, parchment and the little icons are
## painted here when the game starts, so there are no picture files to keep.

const TEXT := Color(0.94, 0.89, 0.76)
const GOLD := Color(0.91, 0.75, 0.43)
const SOFT := Color(0.76, 0.66, 0.50)
const INK := Color(0.17, 0.10, 0.05)
const BRONZE := Color(0.62, 0.48, 0.27)
const WOOD := Color(0.19, 0.14, 0.10)
const PLAIN := Color(0.21, 0.15, 0.10)
const PICKED := Color(0.44, 0.31, 0.16)

static var SERIF: Font = _lining(preload("res://ui/fonts/EBGaramond12-Regular.otf"))
# The bold cut has no upright figures, so headings are the regular cut thickened.
static var BOLD: Font = _lining(preload("res://ui/fonts/EBGaramond12-Regular.otf"), 0.7)

static var _cache: Dictionary = {}


## EB Garamond draws old-style figures by default; stats read better upright.
static func _lining(font: Font, embolden: float = 0.0) -> Font:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.variation_embolden = embolden
	variation.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	return variation


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = SERIF
	t.default_font_size = 16
	return t


## A framed wooden board: dark edge, bronze inlay and a stud at each corner.
static func board(color: Color, margin: int = 12, lit: bool = false, framed: bool = true) -> StyleBoxTexture:
	var key := "board %s %s %s" % [color.to_html(), lit, framed]
	if not _cache.has(key):
		var size := 192 if framed else 96
		var img := Image.create(size, size if framed else 48, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.05
		var w := img.get_width()
		var h := img.get_height()
		for y in range(h):
			for x in range(w):
				var grain := noise.get_noise_2d(x * 0.35, y * 3.2) * 0.16 + noise.get_noise_2d(x * 2.0, y * 2.0) * 0.06
				var c := Color(color.r * (1.0 + grain), color.g * (1.0 + grain), color.b * (1.0 + grain))
				var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
				var corner := mini(x, w - 1 - x) + mini(y, h - 1 - y)
				var rim := BRONZE.lightened(0.35) if lit else BRONZE.darkened(0.15)
				if edge < 2:
					c = Color(0.06, 0.035, 0.015)
				elif edge < 4:
					c = rim if framed or lit else color.lightened(0.22)
				elif edge < 6:
					c = c.darkened(0.45)
				elif framed and edge == 9:
					c = c.lightened(0.12)
				if framed:
					var stud := absi(mini(x, w - 1 - x) - 9) + absi(mini(y, h - 1 - y) - 9)
					if stud <= 5:
						c = BRONZE.lightened(0.2) if stud <= 2 else BRONZE.darkened(0.35)
				if corner < 5:
					c.a = 0.0
				img.set_pixel(x, y, c)
		_cache[key] = ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = _cache[key]
	sb.set_texture_margin_all(16 if framed else 8)
	sb.set_content_margin_all(margin)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


## Dresses a button in wood of one colour.
static func dress(btn: Button, color: Color, lit: bool = false, margin: int = 6) -> void:
	var normal := board(color, margin, lit, false)
	var hover := board(color.lightened(0.12), margin, true, false)
	var pressed := board(color.darkened(0.15), margin, lit, false)
	for sb in [normal, hover, pressed]:
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", normal)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var words := Color(1.0, 0.95, 0.80) if lit else TEXT
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(state, words)


## Small painted picture for a button, from flat shapes on a 24 x 24 grid.
static func icon(kind: String) -> Texture2D:
	var key := "icon " + kind
	if _cache.has(key):
		return _cache[key]
	var shapes: Array = []
	match kind:
		"plain":
			shapes = [_oval(12, 14, 10, 7, Color(0.80, 0.60, 0.32)), _oval(12, 12, 8, 4.5, Color(0.93, 0.80, 0.52))]
		"meat":
			shapes = [_poly([16, 9, 21, 3, 23, 6, 18, 12], Color(0.93, 0.89, 0.78)), _oval(10, 14, 9, 7, Color(0.70, 0.30, 0.26)), _oval(9, 13, 4, 3, Color(0.90, 0.62, 0.55))]
		"berries":
			shapes = [_poly([12, 8, 19, 2, 20, 8], Color(0.40, 0.62, 0.28)), _oval(8, 13, 6, 6, Color(0.55, 0.18, 0.38)), _oval(16, 13, 6, 6, Color(0.66, 0.22, 0.34)), _oval(12, 18, 6, 5, Color(0.46, 0.16, 0.42)), _oval(7, 11, 1.6, 1.6, Color(1, 0.8, 0.85))]
		"camera":
			shapes = [_poly([3, 8, 8, 8, 10, 5, 15, 5, 17, 8, 21, 8, 21, 19, 3, 19], SOFT), _oval(12, 13, 4.5, 4.5, INK), _oval(12, 13, 2.2, 2.2, GOLD)]
		"trophy":
			shapes = [_oval(6, 8, 4, 4, INK), _oval(18, 8, 4, 4, INK), _poly([6, 3, 18, 3, 17, 11, 14, 14, 10, 14, 7, 11], INK), _poly([10, 14, 14, 14, 14, 18, 17, 21, 7, 21, 10, 18], INK)]
		"slowed":
			shapes = [_poly([12, 2, 18, 13, 6, 13], Color(0.45, 0.70, 0.84)), _oval(12, 15, 6.5, 6.5, Color(0.45, 0.70, 0.84)), _oval(10, 14, 1.8, 2.6, Color(0.86, 0.95, 0.98))]
		"rooted":
			shapes = [_poly([11, 22, 9, 12, 12, 4, 14, 12, 13, 22], Color(0.45, 0.33, 0.19)), _poly([12, 14, 3, 11, 2, 4, 9, 7], Color(0.46, 0.66, 0.28)), _poly([12, 10, 20, 9, 22, 2, 15, 4], Color(0.56, 0.74, 0.34)), _poly([12, 20, 21, 19, 22, 13, 15, 14], Color(0.46, 0.66, 0.28))]
		"stunned":
			shapes = [_poly([12, 1, 15, 9, 23, 9, 17, 14, 19, 22, 12, 17, 5, 22, 7, 14, 1, 9, 9, 9], Color(1.0, 0.82, 0.30))]
		"burning":
			shapes = [_poly([12, 1, 18, 9, 20, 16, 16, 22, 8, 22, 4, 16, 6, 10, 9, 12], Color(0.95, 0.45, 0.14)), _poly([12, 10, 16, 17, 14, 22, 10, 22, 8, 17], Color(1.0, 0.84, 0.40))]
		"rattled":
			shapes = [_poly([2, 9, 7, 9, 13, 3, 13, 21, 7, 15, 2, 15], Color(0.80, 0.66, 0.92)), _poly([16, 4, 19, 9, 16, 12, 20, 20, 23, 12, 20, 9, 22, 4], Color(0.94, 0.86, 0.98))]
		"bramble":
			shapes = [_poly([12, 0, 15, 4, 20, 3, 20, 8, 24, 11, 20, 14, 21, 20, 16, 20, 12, 24, 8, 20, 3, 20, 4, 14, 0, 11, 4, 8, 4, 3, 9, 4], Color(0.55, 0.66, 0.24)), _oval(12, 12, 6.5, 7, Color(0.38, 0.41, 0.50)), _oval(12, 16, 4.5, 3, Color(0.62, 0.64, 0.68)), _oval(9.5, 11, 1.5, 1.5, GOLD), _oval(14.5, 11, 1.5, 1.5, GOLD)]
		"cinder":
			shapes = [_poly([14, 20, 15, 9, 18, 0, 20, 6, 23, 3, 23, 13, 20, 21], Color(1.0, 0.58, 0.14)), _poly([17, 19, 18, 11, 20, 8, 21, 14, 19, 20], Color(1.0, 0.84, 0.34)), _poly([4, 11, 3, 1, 9, 7], Color(0.46, 0.16, 0.13)), _poly([16, 11, 17, 2, 11, 7], Color(0.46, 0.16, 0.13)), _oval(10, 14, 8, 7.5, Color(0.90, 0.33, 0.18)), _oval(10, 18, 4.6, 3.4, Color(1.0, 0.88, 0.66)), _oval(7, 13, 1.4, 1.7, INK), _oval(13, 13, 1.4, 1.7, INK), _oval(10, 15.8, 1.3, 1.0, INK), _poly([8.7, 18, 11.3, 18, 11.3, 20.6, 8.7, 20.6], Color(1.0, 0.98, 0.92))]
		"tidecoil":
			shapes = [_poly([8, 10, 3, 4, 4, 2, 6, 5, 7, 1, 10, 9], Color(0.92, 0.54, 0.45)), _poly([16, 10, 21, 4, 20, 2, 18, 5, 17, 1, 14, 9], Color(0.92, 0.54, 0.45)), _poly([1, 9, 9, 11, 2, 17], Color(0.30, 0.74, 0.72)), _poly([23, 9, 15, 11, 22, 17], Color(0.30, 0.74, 0.72)), _poly([7, 17, 17, 17, 12, 24], Color(0.86, 0.94, 0.91)), _oval(12, 13, 6.5, 6, Color(0.24, 0.48, 0.70)), _oval(12, 17, 4.6, 3.4, Color(0.34, 0.60, 0.80)), _oval(12, 3.5, 2.7, 2.7, Color(0.62, 0.90, 1.0)), _oval(9, 12.5, 1.4, 1.2, GOLD), _oval(15, 12.5, 1.4, 1.2, GOLD)]
		"juggler_octopus":
			shapes = [_oval(4, 20, 3.5, 2.5, Color(0.47, 0.30, 0.72)), _oval(12, 21, 3.5, 2.5, Color(0.47, 0.30, 0.72)), _oval(20, 20, 3.5, 2.5, Color(0.47, 0.30, 0.72)), _oval(12, 13, 8.5, 8.5, Color(0.62, 0.42, 0.88)), _oval(3, 5, 2.8, 2.8, Color(1.0, 0.78, 0.26)), _oval(12, 2.6, 2.4, 2.4, Color(0.30, 0.82, 0.74)), _oval(21, 5, 2.8, 2.8, Color(1.0, 0.42, 0.36)), _oval(9, 14, 1.4, 1.7, INK), _oval(15, 14, 1.4, 1.7, INK)]
		"cottage_crab":
			shapes = [_oval(3.5, 15, 3.5, 3.5, Color(0.84, 0.30, 0.22)), _oval(20.5, 15, 3.5, 3.5, Color(0.84, 0.30, 0.22)), _poly([6, 8, 18, 8, 18, 16, 6, 16], Color(1.0, 0.92, 0.76)), _poly([12, 0, 21, 9, 3, 9], Color(0.42, 0.62, 0.86)), _poly([10.5, 10, 13.5, 10, 13.5, 15, 10.5, 15], Color(0.50, 0.32, 0.22)), _oval(12, 18.5, 8.5, 5, Color(0.94, 0.42, 0.30)), _oval(9, 18, 1.4, 1.5, INK), _oval(15, 18, 1.4, 1.5, INK)]
		"grumble_cloud":
			shapes = [_oval(7, 22, 1.2, 2, Color(0.42, 0.68, 1.0)), _oval(12, 22, 1.2, 2, Color(0.42, 0.68, 1.0)), _oval(17, 22, 1.2, 2, Color(0.42, 0.68, 1.0)), _oval(6, 13, 6, 5.5, Color(0.86, 0.88, 0.96)), _oval(18, 13, 6, 5.5, Color(0.86, 0.88, 0.96)), _oval(12, 9, 7, 7, Color(0.95, 0.96, 1.0)), _oval(12, 15, 7, 4, Color(0.95, 0.96, 1.0)), _poly([6.5, 9, 11, 11, 10.5, 12.4, 6.5, 10.6], Color(0.40, 0.40, 0.64)), _poly([17.5, 9, 13, 11, 13.5, 12.4, 17.5, 10.6], Color(0.40, 0.40, 0.64)), _oval(9, 13.6, 1.4, 1.5, INK), _oval(15, 13.6, 1.4, 1.5, INK)]
		"dough_pup":
			shapes = [_oval(12, 12, 8.5, 8.5, Color(0.96, 0.79, 0.53)), _oval(3.5, 12, 3.2, 7, Color(0.84, 0.66, 0.42)), _oval(20.5, 12, 3.2, 7, Color(0.50, 0.28, 0.17)), _oval(12, 16.5, 5.2, 4, Color(1.0, 0.95, 0.84)), _oval(8.5, 11, 1.4, 1.7, INK), _oval(15.5, 11, 1.4, 1.7, INK), _oval(12, 14.6, 1.9, 1.3, INK), _poly([9.8, 17.4, 14.2, 17.4, 12, 20.4], Color(0.78, 0.22, 0.28))]
		"little_raptor":
			shapes = [_poly([2, 23, 3, 13, 9, 9, 13, 14, 10, 23], Color(0.84, 0.43, 0.20)), _oval(9, 8.5, 6.5, 6, Color(0.84, 0.43, 0.20)), _poly([9, 4, 21, 7, 23, 11, 9, 13], Color(0.84, 0.43, 0.20)), _poly([9, 13.4, 21, 12.4, 20, 15.4, 9, 16], Color(0.98, 0.86, 0.60)), _poly([17, 11, 19, 11, 18, 14], Color(1.0, 0.97, 0.88)), _poly([20, 10.8, 22, 10.8, 21, 13.6], Color(1.0, 0.97, 0.88)), _oval(11, 8, 1.5, 1.6, INK), _poly([7.5, 4.2, 13.6, 6.2, 13.2, 7.4, 7.3, 5.8], Color(0.38, 0.17, 0.17))]
		"barn_chick":
			shapes = [_poly([8, 20, 10, 20, 10, 24, 6, 24], Color(0.97, 0.50, 0.14)), _poly([14, 20, 16, 20, 18, 24, 14, 24], Color(0.97, 0.50, 0.14)), _oval(12, 12, 9, 10.5, Color(1.0, 0.82, 0.30)), _oval(12, 17, 6.5, 5, Color(1.0, 0.95, 0.76)), _oval(8, 9.5, 1.4, 1.7, INK), _oval(16, 9.5, 1.4, 1.7, INK), _poly([9, 11.5, 15, 11.5, 12, 16], Color(0.97, 0.50, 0.14))]
		"pond_frog":
			shapes = [_oval(6.5, 7, 4.2, 4.2, Color(0.44, 0.78, 0.36)), _oval(17.5, 7, 4.2, 4.2, Color(0.44, 0.78, 0.36)), _oval(12, 14, 10.5, 7.5, Color(0.44, 0.78, 0.36)), _oval(12, 19, 7, 3, Color(0.95, 0.95, 0.66)), _oval(6.5, 7, 1.7, 2.1, INK), _oval(17.5, 7, 1.7, 2.1, INK), _poly([3.5, 12.6, 8, 15, 16, 15, 20.5, 12.6, 16, 16.4, 8, 16.4], Color(0.14, 0.32, 0.20))]
		"boxing_hare":
			shapes = [_oval(8.6, 5.5, 2.3, 5.5, Color(0.56, 0.60, 0.70)), _oval(15.4, 5.5, 2.3, 5.5, Color(0.56, 0.60, 0.70)), _oval(8.6, 5.5, 1.1, 3.8, Color(0.97, 0.94, 0.88)), _oval(15.4, 5.5, 1.1, 3.8, Color(0.97, 0.94, 0.88)), _oval(12, 13, 6.6, 6, Color(0.56, 0.60, 0.70)), _oval(12, 15.4, 3.4, 2.5, Color(0.97, 0.94, 0.88)), _oval(9.4, 11.8, 1.1, 1.4, INK), _oval(14.6, 11.8, 1.1, 1.4, INK), _oval(12, 14.2, 1.1, 0.8, Color(0.96, 0.50, 0.52)), _oval(5, 19.2, 4.4, 4.2, Color(0.88, 0.17, 0.18)), _oval(19, 19.2, 4.4, 4.2, Color(0.88, 0.17, 0.18))]
		"blossom_tree":
			shapes = [_poly([8.4, 11, 15.6, 11, 16.4, 20, 19, 24, 5, 24, 7.6, 20], Color(0.78, 0.56, 0.38)), _oval(12, 7, 7, 6.6, Color(0.97, 0.60, 0.72)), _oval(5.6, 8.6, 4.8, 4.2, Color(0.97, 0.60, 0.72)), _oval(18.4, 8.6, 4.8, 4.2, Color(0.97, 0.60, 0.72)), _oval(10.2, 15.6, 1.0, 1.3, INK), _oval(13.8, 15.6, 1.0, 1.3, INK), _poly([9.8, 18.4, 14.2, 18.4, 12, 20.6], Color(0.66, 0.13, 0.22))]
		"story_book":
			shapes = [_poly([5, 4, 21, 2, 21, 20, 5, 22], Color(0.96, 0.90, 0.72)), _poly([3, 3.4, 18, 3.4, 18, 22.6, 3, 22.6], Color(0.10, 0.52, 0.54)), _poly([3, 6, 5.4, 6, 5.4, 8.4, 3, 8.4], Color(0.94, 0.68, 0.22)), _poly([3, 17.6, 5.4, 17.6, 5.4, 20, 3, 20], Color(0.94, 0.68, 0.22)), _oval(8.4, 10.6, 1.3, 1.7, INK), _oval(14, 10.6, 1.3, 1.7, INK), _poly([8, 14.4, 14.4, 14.4, 11.2, 18], Color(0.66, 0.13, 0.22))]
		"tea_pot":
			shapes = [_oval(4.4, 13, 4.2, 5, Color(0.95, 0.92, 0.84)), _oval(4.6, 13, 2.2, 3, Color(0.20, 0.17, 0.15)), _poly([16, 13, 20, 7, 24, 8, 19, 20], Color(0.56, 0.84, 0.78)), _oval(12, 14.5, 7.6, 7.4, Color(0.56, 0.84, 0.78)), _oval(12, 7.6, 5, 1.8, Color(0.95, 0.92, 0.84)), _oval(12, 6, 3.8, 2, Color(0.56, 0.84, 0.78)), _oval(12, 3.4, 1.7, 1.6, Color(0.94, 0.45, 0.38)), _oval(9.2, 13, 1.1, 1.5, INK), _oval(14.6, 13, 1.1, 1.5, INK), _poly([9.4, 16.4, 14.6, 16.4, 12, 19.4], Color(0.66, 0.13, 0.22))]
		"treasure_chest":
			shapes = [_poly([2, 13, 22, 13, 21, 22.6, 3, 22.6], Color(0.56, 0.32, 0.17)), _poly([2, 11, 3.4, 5, 7, 3, 17, 3, 20.6, 5, 22, 11], Color(0.56, 0.32, 0.17)), _poly([4, 11.2, 20, 11.2, 20, 13.6, 4, 13.6], Color(0.99, 0.79, 0.28)), _poly([4.4, 4.2, 7, 3, 7, 11, 4.4, 11], Color(0.36, 0.38, 0.46)), _poly([17, 3, 19.6, 4.2, 19.6, 11, 17, 11], Color(0.36, 0.38, 0.46)), _poly([4.4, 13.6, 7, 13.6, 7, 22.6, 4.4, 22.6], Color(0.36, 0.38, 0.46)), _poly([17, 13.6, 19.6, 13.6, 19.6, 22.6, 17, 22.6], Color(0.36, 0.38, 0.46)), _oval(9.6, 7.4, 1.1, 1.5, INK), _oval(14.4, 7.4, 1.1, 1.5, INK), _poly([10.8, 9.6, 13.2, 9.6, 13.2, 13.4, 10.8, 13.4], Color(0.99, 0.79, 0.28))]
		"grandfather_clock":
			shapes = [_poly([8, 1, 16, 1, 19, 3.4, 5, 3.4], Color(0.50, 0.20, 0.28)), _poly([5.4, 3.4, 18.6, 3.4, 18.6, 15, 5.4, 15], Color(0.50, 0.20, 0.28)), _poly([8, 15, 16, 15, 16, 21, 18, 21, 18, 24, 6, 24, 6, 21, 8, 21], Color(0.50, 0.20, 0.28)), _oval(12, 9.2, 5.6, 5.6, Color(0.90, 0.66, 0.26)), _oval(12, 9.2, 4.8, 4.8, Color(0.97, 0.91, 0.76)), _oval(10.2, 7.8, 0.8, 1.1, INK), _oval(13.8, 7.8, 0.8, 1.1, INK), _poly([12, 10, 16, 9.8, 14, 11.8, 12, 11, 10, 11.8, 8, 9.8], INK), _oval(12, 19.6, 1.9, 1.9, Color(0.90, 0.66, 0.26))]
		"fuse_ferret":
			shapes = [_poly([15, 10, 17.5, 3, 20, 10], Color(1.00, 0.94, 0.80)), _poly([15, 10, 20, 10, 20, 22, 15, 22], Color(0.86, 0.20, 0.17)), _oval(5.4, 7.4, 2.6, 2.6, Color(0.23, 0.32, 0.38)), _oval(13.4, 7.4, 2.6, 2.6, Color(0.52, 0.44, 0.50)), _oval(9.4, 12.6, 7, 6.6, Color(0.52, 0.44, 0.50)), _oval(6.6, 11.6, 2.9, 2.1, Color(0.46, 0.29, 0.26)), _oval(12.2, 11.6, 2.9, 2.1, Color(0.46, 0.29, 0.26)), _oval(6.8, 11.6, 1.0, 1.2, Color(1.00, 0.72, 0.18)), _oval(12, 11.6, 1.0, 1.2, Color(1.00, 0.72, 0.18)), _oval(9.4, 16, 3.6, 2.8, Color(1.00, 0.94, 0.80)), _oval(9.4, 14.6, 1.4, 1.0, INK), _poly([4, 18.6, 14.8, 18.6, 9.4, 24], Color(0.92, 0.20, 0.15))]
		"reef_hood":
			shapes = [_poly([12, 20, 1, 15, 0.6, 8, 4, 3, 12, 6, 20, 3, 23.4, 8, 23, 15], Color(0.96, 0.43, 0.28)), _poly([12, 19, 4.4, 13.6, 4.4, 8, 12, 7, 19.6, 8, 19.6, 13.6], Color(0.05, 0.43, 0.35)), _poly([9, 12, 15, 12, 15, 24, 9, 24], Color(0.95, 0.86, 0.64)), _poly([7.4, 7, 8.4, 2, 10.4, 5.4, 12, 1, 13.6, 5.4, 15.6, 2, 16.6, 7], Color(1.00, 0.62, 0.50)), _oval(12, 10.6, 4.8, 4.4, Color(0.05, 0.43, 0.35)), _oval(10, 10, 1.0, 1.1, Color(1.00, 0.72, 0.18)), _oval(14, 10, 1.0, 1.1, Color(1.00, 0.72, 0.18)), _poly([9.8, 13.6, 11, 13.6, 10.4, 17], Color.WHITE), _poly([13, 13.6, 14.2, 13.6, 13.6, 17], Color.WHITE)]
		"tub_noodle":
			shapes = [_poly([5, 9, 1.4, 6.4, 2.4, 12.4], Color(0.20, 0.44, 0.82)), _poly([19, 9, 22.6, 6.4, 21.6, 12.4], Color(0.20, 0.44, 0.82)), _poly([9, 12, 15, 12, 15, 18, 9, 18], Color(0.36, 0.70, 0.94)), _oval(12, 10.6, 6.6, 5.4, Color(0.36, 0.70, 0.94)), _oval(9.4, 5.4, 2.6, 2, Color(0.95, 0.98, 1.00)), _oval(14.6, 5.4, 2.6, 2, Color(0.95, 0.98, 1.00)), _oval(12, 4.8, 3, 2.2, Color(0.95, 0.98, 1.00)), _oval(11.6, 2.6, 2.2, 1.6, Color(1.00, 0.83, 0.20)), _oval(13.2, 1.6, 1.4, 1.3, Color(1.00, 0.83, 0.20)), _oval(9.6, 10, 1.0, 1.4, INK), _oval(14.4, 10, 1.0, 1.4, INK), _poly([9.8, 12.6, 14.2, 12.6, 12, 14.6], Color(0.66, 0.13, 0.22)), _poly([3, 16.4, 21, 16.4, 19.4, 23.6, 4.6, 23.6], Color(0.74, 0.49, 0.29)), _poly([3.4, 18, 20.6, 18, 20.2, 19.6, 3.8, 19.6], Color(0.90, 0.70, 0.30))]
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	for y in range(24):
		for x in range(24):
			var sum := Color(0, 0, 0, 0)
			var hits := 0
			for sy in range(3):
				for sx in range(3):
					var p := Vector2(x + (sx + 0.5) / 3.0, y + (sy + 0.5) / 3.0)
					for i in range(shapes.size() - 1, -1, -1):
						if Geometry2D.is_point_in_polygon(p, shapes[i][0]):
							var c: Color = shapes[i][1]
							sum += Color(c.r, c.g, c.b, 1.0)
							hits += 1
							break
			if hits > 0:
				img.set_pixel(x, y, Color(sum.r / hits, sum.g / hits, sum.b / hits, hits / 9.0))
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func _poly(coords: Array, color: Color) -> Array:
	var pts := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		pts.append(Vector2(coords[i], coords[i + 1]))
	return [pts, color]


static func _oval(x: float, y: float, rx: float, ry: float, color: Color) -> Array:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * i / 20.0
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return [pts, color]
