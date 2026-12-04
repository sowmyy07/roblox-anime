@tool
class_name FaceCanvas
extends Node2D
# Flat line-art face drawn into a small SubViewport; coordinates are on a 512x460 canvas scaled by 0.5.

const INK := Color(0.08, 0.08, 0.08)
const EX := {
	"neutral": ["dot", "none", "smile"], "happy": ["dot", "up", "bigsmile"], "grin": ["arc", "up", "teeth"],
	"shock": ["wide", "high", "o"], "tired": ["half", "flat", "flat"], "smug": ["sly", "raise", "smirk"],
	"annoyed": ["half", "angry", "frown"], "worried": ["wide", "sad", "wavy"], "curious": ["big", "high", "small"],
	"closed": ["closed", "none", "smile"],
	"bro": ["ring", "flat", "smile"], "simple": ["tiny", "none", "widesmile"], "deadpan": ["lash", "low", "mfrown"],
	"laugh": ["arc", "up", "open"], "angry": ["angryeye", "angry", "grit"], "sus": ["side", "flat", "flat"], "sparkle": ["star", "high", "bigsmile"], "dead": ["blank", "flat", "flat"],
	"prim": ["lash", "none", "mfrown"], "dadsmirk": ["ring", "raise", "smirk"], "momshock": ["ring", "sad", "flat"],
	# added for the comedy animation library
	"sad": ["half", "sad", "frown"], "confused": ["big", "raise", "wavy"], "evil_grin": ["sly", "angry", "teeth"],
	# added for the blocky character factory
	"smart": ["big", "raise", "smile"],
	"cheer": ["ring", "up", "bigsmile"],
}
var key := ""
var expr := "neutral"
var mouth := ""
var blink := false
var o := {}
# open amount, iris size, lid slant (+ outer down, - inner down), forced sideways look
const PRETTY := {"dot": [0.95, 1.0, 0.0, 0.0], "big": [1.0, 1.0, 0.0, 0.0], "ring": [1.0, 0.95, 0.0, 0.0], "wide": [1.22, 0.58, 0.0, 0.0], "tiny": [0.92, 1.0, 0.0, 0.0],
	"half": [0.52, 1.0, 0.0, 0.0], "sly": [0.6, 1.0, 0.3, 0.0], "angryeye": [0.74, 0.9, -0.45, 0.0], "side": [0.78, 1.0, 0.0, 1.0], "star": [1.08, 1.12, 0.0, 0.0]}
static var sheet: ImageTexture

func set_state(e: String, m: String, b: bool, extra: Dictionary) -> void:
	var k := e + m + str(b) + str(extra)
	if k == key: return
	key = k; expr = e; mouth = m; blink = b; o = extra
	queue_redraw()

func _ell(c: Vector2, rx: float, ry: float, col: Color, a0 := 0.0, a1 := TAU) -> void:
	var pts := PackedVector2Array()
	for i in 29:
		var a: float = lerp(a0, a1, i / 28.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func _ring(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)

func _q(p0: Vector2, c: Vector2, p1: Vector2, n := 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(p0.lerp(c, t).lerp(c.lerp(p1, t), t))
	return pts

func _eye(c: Vector2, s: float, open: float, iris_k: float, slant: float, lx: float, ly: float, star := false) -> void:
	var rx := 34.0; var ry := 37.0 * minf(open, 1.25)
	var full := 37.0 * maxf(open, 1.0)
	_ell(c, rx, full, Color.WHITE)
	var ic: Color = o.iris; var ir := 22.0 * iris_k
	var p := c + Vector2(clampf(lx, -1.0, 1.0) * (rx - ir) * 0.85, clampf(ly, -1.0, 1.0) * 8.0 + 3.0)
	_ell(p, ir, ir * 1.1, ic.darkened(0.45)); _ell(p + Vector2(0, 3), ir * 0.84, ir * 0.92, ic); _ell(p + Vector2(0, 6), ir * 0.6, ir * 0.5, ic.lightened(0.25))
	_ell(p, ir * 0.42, ir * 0.48, Color(0.04, 0.04, 0.06))
	_ell(p + Vector2(-ir * 0.36, -ir * 0.42), ir * 0.3, ir * 0.3, Color.WHITE); _ell(p + Vector2(ir * 0.36, ir * 0.38), ir * 0.15, ir * 0.15, Color(1, 1, 1, 0.9))
	if star: _ell(p + Vector2(ir * 0.1, -ir * 0.1), ir * 0.2, ir * 0.2, Color(1, 1, 1, 0.95))
	var top := PackedVector2Array(); var bot := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		top.append(c + Vector2(cos(a) * rx, sin(a) * full)); bot.append(c + Vector2(cos(a) * rx, -sin(a) * full))
	if open < 1.0:
		var sk: Color = o.get("skin", Color("#eec089"))
		var lid := c.y - full + (1.0 - open) * full * 2.0; var d := slant * 16.0
		var yl := lid - s * d; var yr := lid + s * d
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - rx - 8, c.y - full - 10), Vector2(c.x + rx + 8, c.y - full - 10), Vector2(c.x + rx + 8, yr), Vector2(c.x - rx - 8, yl)]), sk)
		_line(Vector2(c.x - rx - 3, yl), Vector2(c.x + rx + 3, yr), 10)
	else:
		draw_polyline(top, INK, 10, true)
	draw_polyline(bot, Color(0.1, 0.1, 0.1, 0.55), 4, true)
	if o.get("lash", false):
		_line(c + Vector2(s * (rx + 1), -6), c + Vector2(s * (rx + 15), -20), 6); _line(c + Vector2(s * (rx - 6), -18), c + Vector2(s * (rx + 6), -34), 5)

func _line(a: Vector2, b: Vector2, w := 9.0, col := INK) -> void:
	draw_line(a, b, col, w, true)
	draw_circle(a, w * 0.5, col); draw_circle(b, w * 0.5, col)

func _draw() -> void:
	draw_set_transform(Vector2(-33.0, -24.0), 0.0, Vector2(0.63, 0.63))
	if o.has("sheet"): # ready-made face from the imported 3x3 face sheet
		if sheet == null: sheet = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/kit/faces.png")))
		var cw := sheet.get_width() / 3.0; var ch := sheet.get_height() / 3.0; var i: int = o.sheet
		draw_texture_rect_region(sheet, Rect2(70, 46, 372, 365), Rect2((i % 3) * cw, (i / 3) * ch, cw, ch))
		if o.get("glasses", "") is String and o.get("glasses", "") == "rect":
			for gx in [178.0, 334.0]: draw_rect(Rect2(gx - 62, 152, 124, 92), INK, false, 14)
			_line(Vector2(240, 190), Vector2(272, 190), 12)
		return
	var ex: Array = EX[expr]
	var eyes: String = ex[0]
	if blink and eyes in ["dot", "big", "wide"]: eyes = "blink"
	var lx: float = o.get("lx", 0.0); var ly: float = o.get("ly", 0.0)
	if o.get("blush", false):
		_ell(Vector2(128, 290), 40, 20, Color(1, 0.43, 0.51, 0.32)); _ell(Vector2(384, 290), 40, 20, Color(1, 0.43, 0.51, 0.32))
	if o.has("beard"):
		var bc: Color = o.beard
		var pts := _q(Vector2(70, 250), Vector2(80, 452), Vector2(256, 458)); pts.append_array(_q(Vector2(256, 458), Vector2(432, 452), Vector2(442, 250)))
		pts.append(Vector2(400, 250)); pts.append_array(_q(Vector2(400, 250), Vector2(390, 372), Vector2(256, 374))); pts.append_array(_q(Vector2(256, 374), Vector2(122, 372), Vector2(112, 250)))
		draw_polyline(pts, bc, 4.0, true)
		for i in range(0, 15): # fill the chin strap as fans of quads
			var a := pts[i]; var b := pts[i + 1]; var c := pts[pts.size() - 1 - i]; var d := pts[pts.size() - 2 - i]
			draw_colored_polygon(PackedVector2Array([a, b, d, c]), bc)
		for i in range(15, 30):
			var a2 := pts[i]; var b2 := pts[i + 1]; var c2 := pts[pts.size() - 1 - i]; var d2 := pts[pts.size() - 2 - i]
			if (a2 - c2).length() > 2.0: draw_colored_polygon(PackedVector2Array([a2, b2, d2, c2]), bc)
		var mu := _q(Vector2(180, 300), Vector2(256, 262), Vector2(332, 300)); mu.append_array(_q(Vector2(332, 300), Vector2(256, 288), Vector2(180, 300)))
		draw_colored_polygon(mu, bc)
	for e in [[178.0, 200.0, -1.0], [334.0, 200.0, 1.0]]:
		var c := Vector2(e[0], e[1]); var s: float = e[2]
		var pretty: bool = o.has("iris") and PRETTY.has(eyes)
		if pretty:
			var pe: Array = PRETTY[eyes]
			_eye(c, s, pe[0], pe[1], pe[2], lx + pe[3] * o.get("side_dir", 1.0), ly, eyes == "star")
		match (eyes if not pretty else "_"):
			"blank": _ell(c, 30, 30, Color.WHITE); _ring(c, 30, 30, INK, 7)
			"ring":
				_ell(c, 30, 28, Color.WHITE); _ring(c, 30, 28, INK, 8); _ell(c + Vector2(lx * 12 + 6 * s * -1.0, ly * 8), 7, 7, INK)
			"tiny": _ell(c + Vector2(-s * 26, 6), 8, 15, INK)
			"lash":
				draw_arc(c + Vector2(0, -6), 27, PI * 0.12, PI * 0.88, 16, INK, 8, true); _line(c + Vector2(-27, 4), c + Vector2(-36, 12), 6); _line(c + Vector2(27, 4), c + Vector2(36, 12), 6)
			"dot":
				_ell(c, 15, 22, INK); _ell(c + Vector2(4, -8), 4, 5, Color.WHITE)
			"big":
				_ell(c, 31, 37, Color.WHITE); _ring(c, 31, 37, INK, 7); _ell(c + Vector2(lx * 10, 5 + ly * 9), 16, 19, INK); _ell(c + Vector2(6, -2), 5, 6, Color.WHITE)
			"wide":
				_ell(c, 42, 42, Color.WHITE); _ring(c, 42, 42, INK, 7); _ell(c + Vector2(lx * 12, ly * 10), 8, 8, INK)
			"arc": draw_arc(c + Vector2(0, 14), 25, PI * 1.12, PI * 1.88, 16, INK, 9, true)
			"closed": draw_arc(c + Vector2(0, -10), 25, PI * 0.15, PI * 0.85, 16, INK, 9, true)
			"blink": draw_polyline(_q(c + Vector2(-24, 4), c + Vector2(0, 12), c + Vector2(24, 4)), INK, 9, true)
			"half":
				_ell(c + Vector2(0, 2), 18, 17, INK, 0.0, PI); _line(c + Vector2(-28, 1), c + Vector2(28, 1), 8)
			"sly":
				_ell(c + Vector2(4, 4), 18, 15, INK, 0.0, PI); _line(c + Vector2(-28, 4 + s * 4), c + Vector2(28, 4 - s * 4), 8)
		var b := Vector2(e[0], 138)
		var bw: float = 9.0 * o.get("brow_w", 1.0) # brow thickness (character option)
		match ex[1]:
			"up": draw_arc(b + Vector2(0, 30), 34, PI * 1.25, PI * 1.75, 12, INK, bw, true)
			"high": draw_arc(b + Vector2(0, 18), 36, PI * 1.22, PI * 1.78, 12, INK, bw, true)
			"flat": _line(b + Vector2(-30, 10), b + Vector2(30, 10), bw)
			"low": _line(b + Vector2(-30 , 30 - s * 4), b + Vector2(30, 30 + s * 4), bw * 0.9)
			"angry": _line(b + Vector2(32 * s, -2), b + Vector2(-30 * s, 18), bw)
			"sad": _line(b + Vector2(32 * s, 18), b + Vector2(-30 * s, -4), bw)
			"raise":
				if s > 0: draw_arc(b + Vector2(0, 8), 36, PI * 1.2, PI * 1.8, 12, INK, bw, true)
				else: _line(b + Vector2(-30, 16), b + Vector2(30, 12), bw)
		if expr == "tired": draw_arc(c + Vector2(0, 8), 28, PI * 0.2, PI * 0.8, 12, Color(0.35, 0.24, 0.35, 0.6), 4, true)
	if o.get("stubble", false):
		for i in 26:
			var a := 0.25 + i * 0.105
			draw_circle(Vector2(256 + cos(a) * (150 - (i % 3) * 22), 250 + sin(a) * (150 - (i % 3) * 22)), 3.5, Color(0.25, 0.12, 0.06, 0.7))
	if o.get("glasses", "") is String and o.get("glasses", "") == "rect":
		for gx in [178.0, 334.0]: draw_rect(Rect2(gx - 62, 152, 124, 92), INK, false, 16)
		_line(Vector2(240, 190), Vector2(272, 190), 14); _line(Vector2(116, 180), Vector2(50, 170), 14); _line(Vector2(396, 180), Vector2(462, 170), 14)
	elif o.get("glasses", false):
		for gx in [178.0, 334.0]: _ring(Vector2(gx, 200), 56, 46, INK, 10)
		draw_polyline(_q(Vector2(234, 196), Vector2(256, 184), Vector2(278, 196)), INK, 10, true)
		_line(Vector2(122, 190), Vector2(60, 180), 10); _line(Vector2(390, 190), Vector2(452, 180), 10)
	_makeup()
	var m := Vector2(256, 318)
	var mt: String = mouth if mouth != "" else ex[2]
	match mt:
		"widesmile": draw_arc(m + Vector2(-10, -64), 86, PI * 0.2, PI * 0.72, 20, INK, 8, true)
		"mfrown":
			draw_polyline(_q(m + Vector2(-30, 8), m + Vector2(-14, -12), m + Vector2(0, 0)), INK, 8, true); draw_polyline(_q(m + Vector2(0, 0), m + Vector2(14, -12), m + Vector2(30, 8)), INK, 8, true)
		"grit":
			draw_rect(Rect2(m.x - 58, m.y - 20, 116, 44), Color.WHITE); draw_rect(Rect2(m.x - 58, m.y - 20, 116, 44), INK, false, 8)
			for i in range(-2, 3): draw_line(m + Vector2(i * 23, -20), m + Vector2(i * 23, 24), INK, 4)
			draw_line(m + Vector2(-58, 2), m + Vector2(58, 2), INK, 4)
		"smile": draw_arc(m + Vector2(0, -30), 42, PI * 0.2, PI * 0.8, 16, INK, 9, true)
		"bigsmile":
			var p := _q(m + Vector2(-62, -14), m + Vector2(0, 78), m + Vector2(62, -14)); draw_colored_polygon(p, INK)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-50, -8), m + Vector2(50, -8), m + Vector2(40, 8), m + Vector2(-40, 8)]), Color.WHITE)
		"teeth":
			var top := _q(m + Vector2(-90, -24), m + Vector2(0, 8), m + Vector2(90, -24)); var bot := _q(m + Vector2(90, -24), m + Vector2(0, 70), m + Vector2(-90, -24))
			for i in 14:
				draw_colored_polygon(PackedVector2Array([top[i], top[i + 1], bot[13 - i], bot[14 - i]]), Color.WHITE)
			var outl := top.duplicate(); outl.append_array(bot); draw_polyline(outl, INK, 7, true)
			for i in range(-3, 4): draw_line(m + Vector2(i * 22, -10 - absf(i) * 2), m + Vector2(i * 22, 26 - absf(i) * 6), INK, 4, true)
		"o":
			_ell(m + Vector2(0, 6), 24, 32, INK); _ell(m + Vector2(0, 18), 14, 12, Color(0.54, 0.17, 0.17))
		"flat": _line(m + Vector2(-34, 0), m + Vector2(34, 0))
		"frown": draw_arc(m + Vector2(0, 34), 40, PI * 1.25, PI * 1.75, 16, INK, 9, true)
		"smirk": draw_polyline(_q(m + Vector2(-40, 4), m + Vector2(10, 14), m + Vector2(48, -16)), INK, 9, true)
		"wavy":
			var wv := PackedVector2Array()
			for i in 9: wv.append(m + Vector2(-48 + i * 12, -8 if i % 2 == 1 else 8))
			draw_polyline(wv, INK, 9, true)
		"small": _ell(m, 13, 15, INK)
		"open":
			var p2 := _q(m + Vector2(-44, -10), m + Vector2(0, 62), m + Vector2(44, -10)); draw_colored_polygon(p2, INK)
			_ell(m + Vector2(0, 20), 20, 10, Color(0.84, 0.35, 0.42))
	if o.get("vein", false) or expr == "angry":
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			draw_arc(Vector2(424 + q[0] * 17, 96 + q[1] * 17), 13, atan2(-q[1], -q[0]) - 0.9, atan2(-q[1], -q[0]) + 0.9, 8, Color(0.9, 0.12, 0.1), 7, true)
	if o.get("gloom", false) or expr == "dead":
		for i in 5: draw_line(Vector2(300 + i * 24, 96), Vector2(300 + i * 24, 150 - absf(i - 2) * 10), Color(0.25, 0.35, 0.7, 0.75), 6, true)
	if o.get("tears", false):
		for gx in [178.0, 334.0]: draw_polyline(_q(Vector2(gx, 236), Vector2(gx - 6, 300), Vector2(gx + 4, 372)), Color(0.45, 0.78, 1.0, 0.9), 12, true)
	if expr == "worried" or o.get("sweat", false):
		_ell(Vector2(440, 150), 17, 17, Color(0.5, 0.82, 1.0))
		draw_colored_polygon(PackedVector2Array([Vector2(424, 146), Vector2(440, 92), Vector2(456, 146)]), Color(0.5, 0.82, 1.0))


## Makeup decals (character options): freckles, a cheek sticker, cheek-stripe face paint.
func _makeup() -> void:
	if o.get("freckles", false):
		for sx in [128.0, 384.0]:
			for q in [[-22, -6], [0, -14], [20, -4], [-10, 10], [12, 12], [30, 8]]:
				draw_circle(Vector2(sx + q[0], 292 + q[1]), 4.5, Color(0.55, 0.3, 0.16, 0.75))
	var paint: Color = o.get("paint", Color(0, 0, 0, 0))
	if paint.a > 0.0:
		for sx in [-1.0, 1.0]:
			for i in 3:
				var y := 268.0 + i * 22.0
				_line(Vector2(256 + sx * 108, y), Vector2(256 + sx * 160, y + 6), 11, paint)
	match o.get("sticker", ""):
		"star":
			var c := Vector2(392, 300); var pts := PackedVector2Array()
			for i in 11:
				var r := 30.0 if i % 2 == 0 else 13.0; var a := -PI / 2 + i * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color("ffd21f")); draw_polyline(pts, INK, 4, true)
		"heart":
			var c2 := Vector2(392, 300); var hp := PackedVector2Array()
			for i in 33:
				var t := TAU * i / 32.0
				hp.append(c2 + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * 1.6)
			draw_colored_polygon(hp, Color("ff4f8b")); draw_polyline(hp, INK, 4, true)
		"smile":
			var c3 := Vector2(392, 300)
			_ell(c3, 26, 26, Color("ffd21f")); _ring(c3, 26, 26, INK, 4)
			_ell(c3 + Vector2(-9, -7), 3.5, 5, INK); _ell(c3 + Vector2(9, -7), 3.5, 5, INK)
			draw_arc(c3 + Vector2(0, 2), 13, PI * 0.15, PI * 0.85, 10, INK, 4, true)

