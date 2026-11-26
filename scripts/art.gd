class_name Art
## Arte vectorial: torres (3 diseños por nivel), iconos de interfaz y de poderes.

const OUT := Color(0.08, 0.06, 0.05, 0.9)


static func xf(points: Array, c: Vector2, s: float, ang: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(c + (p as Vector2).rotated(ang) * s)
	return out


static func reg(n: int, r: float, off: float = 0.0) -> Array:
	var pts: Array = []
	for i in n:
		var a := TAU * i / n + off
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, outline := true, ow := 1.6) -> void:
	ci.draw_colored_polygon(pts, col)
	if outline:
		var o := pts.duplicate()
		o.append(pts[0])
		ci.draw_polyline(o, OUT, ow, true)


static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color, outline := true, ow := 1.6) -> void:
	ci.draw_circle(c, r, col)
	if outline:
		ci.draw_arc(c, r, 0, TAU, max(12, int(r * 1.5)), OUT, ow, true)


static func shade(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	# disco con luz arriba-izquierda
	ci.draw_circle(c, r, col.darkened(0.25))
	ci.draw_circle(c + Vector2(-r, -r) * 0.15, r * 0.82, col)
	ci.draw_circle(c + Vector2(-r, -r) * 0.35, r * 0.3, col.lightened(0.25))


# ================================================================ iconos básicos
static func star(ci: CanvasItem, c: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	if filled:
		ci.draw_colored_polygon(pts, Color("#ffcf3a"))
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.55 + Vector2(-r * 0.08, -r * 0.1))
		ci.draw_colored_polygon(inner, Color("#ffe98a"))
		var o := pts.duplicate()
		o.append(pts[0])
		ci.draw_polyline(o, Color("#8a5a10"), max(1.5, r * 0.12), true)
	else:
		ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.35))
		var o2 := pts.duplicate()
		o2.append(pts[0])
		ci.draw_polyline(o2, Color("#6b6250"), max(1.5, r * 0.1), true)


static func stars_row(ci: CanvasItem, c: Vector2, r: float, n: int, total: int = 3) -> void:
	var gap := r * 2.3
	var x0 := c.x - gap * (total - 1) / 2.0
	for i in total:
		var yy := c.y - (r * 0.25 if i == 1 and total == 3 else 0.0)
		star(ci, Vector2(x0 + gap * i, yy), r * (1.15 if i == 1 and total == 3 else 1.0), i < n)


static func gem(ci: CanvasItem, c: Vector2, r: float) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.25), c + Vector2(0, r), c + Vector2(-r * 0.85, -r * 0.25)])
	ci.draw_colored_polygon(pts, Color("#36c2b4"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.25), c + Vector2(0, -r * 0.05)]), Color("#b2f5ea"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.05), c + Vector2(r * 0.85, -r * 0.25), c + Vector2(0, r)]), Color("#1f8f84"))
	var o := pts.duplicate()
	o.append(pts[0])
	ci.draw_polyline(o, Color("#0f4f49"), max(1.5, r * 0.12), true)


static func coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c + Vector2(0, r * 0.12), r, Color("#8a5a10"))
	ci.draw_circle(c, r, Color("#e8a82a"))
	ci.draw_circle(c, r * 0.78, Color("#ffd34e"))
	ci.draw_arc(c, r * 0.55, PI * 0.9, PI * 1.6, 8, Color("#fff1b0"), max(1.0, r * 0.15), true)


static func heart(ci: CanvasItem, c: Vector2, r: float) -> void:
	var col := Color("#e23b4e")
	for k in 2:
		var cc := c + Vector2(0, 1.5 if k == 0 else 0)
		var cl := Color("#7a1422") if k == 0 else col
		ci.draw_circle(cc + Vector2(-r * 0.45, -r * 0.2), r * 0.52, cl)
		ci.draw_circle(cc + Vector2(r * 0.45, -r * 0.2), r * 0.52, cl)
		ci.draw_colored_polygon(PackedVector2Array([cc + Vector2(-r * 0.95, 0), cc + Vector2(r * 0.95, 0), cc + Vector2(0, r * 0.95)]), cl)
	ci.draw_circle(c + Vector2(-r * 0.5, -r * 0.35), r * 0.18, Color("#ff9aa5"))


static func lock(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_arc(c + Vector2(0, -6 * s), 8 * s, PI, TAU, 16, Color("#bfbfbf"), 4 * s, true)
	ci.draw_rect(Rect2(c + Vector2(-12, -6) * s, Vector2(24, 18) * s), Color("#c99a3c"))
	ci.draw_rect(Rect2(c + Vector2(-12, -6) * s, Vector2(24, 18) * s), OUT, false, 1.5)
	ci.draw_circle(c + Vector2(0, 2 * s), 3 * s, Color("#3b2f22"))


static func skull(ci: CanvasItem, c: Vector2, r: float, col := Color("#e8e0d0")) -> void:
	ci.draw_circle(c, r, col)
	ci.draw_rect(Rect2(c + Vector2(-r * 0.55, r * 0.5), Vector2(r * 1.1, r * 0.6)), col)
	ci.draw_circle(c + Vector2(-r * 0.4, 0), r * 0.28, Color(0.1, 0.05, 0.05))
	ci.draw_circle(c + Vector2(r * 0.4, 0), r * 0.28, Color(0.1, 0.05, 0.05))


## Iconos de interfaz: firma (ci, centro, radio)
static func ui_icon(ci: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	var col := Color("#f6ead0")
	match kind:
		"sword":
			ci.draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(r * 0.75, -r * 0.75), Color("#dfe6ee"), r * 0.28)
			ci.draw_line(c + Vector2(-r * 0.75, r * 0.2), c + Vector2(-r * 0.2, r * 0.75), Color("#c99a3c"), r * 0.22)
			ci.draw_line(c + Vector2(-r * 0.85, r * 0.85), c + Vector2(-r * 0.55, r * 0.55), Color("#6b4a2b"), r * 0.25)
		"swords":
			for sgn in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(-r * 0.75 * sgn, r * 0.75), c + Vector2(r * 0.75 * sgn, -r * 0.75), Color("#dfe6ee"), r * 0.22)
				ci.draw_line(c + Vector2(-r * 0.75 * sgn, r * 0.3), c + Vector2(-r * 0.3 * sgn, r * 0.75), Color("#c99a3c"), r * 0.18)
		"hammer":
			ci.draw_line(c + Vector2(-r * 0.6, r * 0.8), c + Vector2(r * 0.3, -r * 0.2), Color("#8a5a2b"), r * 0.25)
			poly(ci, xf([Vector2(-0.5, -0.25), Vector2(0.5, -0.25), Vector2(0.5, 0.25), Vector2(-0.5, 0.25)], c + Vector2(r * 0.35, -r * 0.35), r, -PI / 4), Color("#b8c0c8"))
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.95, col, r * 0.32)
			ci.draw_circle(c, r * 0.68, col)
			ci.draw_circle(c, r * 0.28, Color("#3a2716"))
		"door":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.8), Vector2(r * 1.1, r * 1.6)), Color("#8a5a2b"))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.8), Vector2(r * 1.1, r * 1.6)), OUT, false, 1.5)
			ci.draw_circle(c + Vector2(r * 0.3, 0), r * 0.12, Color("#ffd34e"))
		"pause":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.65), Vector2(r * 0.4, r * 1.3)), col)
			ci.draw_rect(Rect2(c + Vector2(r * 0.15, -r * 0.65), Vector2(r * 0.4, r * 1.3)), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.7), c + Vector2(r * 0.7, 0), c + Vector2(-r * 0.5, r * 0.7)]), col)
		"fast":
			for dx in [-0.45, 0.35]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2((dx - 0.4) * r, -r * 0.6), c + Vector2((dx + 0.4) * r, 0), c + Vector2((dx - 0.4) * r, r * 0.6)]), col)
		"back":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, 0), c + Vector2(0, -r * 0.7), c + Vector2(0, r * 0.7)]), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, -r * 0.28), Vector2(r * 0.85, r * 0.56)), col)
		"flag":
			ci.draw_line(c + Vector2(-r * 0.5, r * 0.85), c + Vector2(-r * 0.5, -r * 0.85), Color("#6b4a2b"), r * 0.18)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.45, -r * 0.85), c + Vector2(r * 0.8, -r * 0.5), c + Vector2(-r * 0.45, -r * 0.1)]), Color("#e23b4e"))
		"music":
			ci.draw_circle(c + Vector2(-r * 0.35, r * 0.5), r * 0.28, col)
			ci.draw_circle(c + Vector2(r * 0.45, r * 0.35), r * 0.28, col)
			ci.draw_line(c + Vector2(-r * 0.1, r * 0.5), c + Vector2(-r * 0.1, -r * 0.7), col, r * 0.14)
			ci.draw_line(c + Vector2(r * 0.7, r * 0.35), c + Vector2(r * 0.7, -r * 0.85), col, r * 0.14)
			ci.draw_line(c + Vector2(-r * 0.1, -r * 0.7), c + Vector2(r * 0.7, -r * 0.85), col, r * 0.22)
		"retry":
			ci.draw_arc(c, r * 0.6, 0.4, TAU - 0.6, 20, col, r * 0.22, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.6, -r * 0.05) + Vector2(-r * 0.35, -r * 0.4), c + Vector2(r * 1.0, -r * 0.45), c + Vector2(r * 0.95, r * 0.15)]), col)
		"map":
			poly(ci, PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.6), c + Vector2(-r * 0.3, -r * 0.8), c + Vector2(r * 0.3, -r * 0.6), c + Vector2(r * 0.85, -r * 0.8), c + Vector2(r * 0.85, r * 0.6), c + Vector2(r * 0.3, r * 0.8), c + Vector2(-r * 0.3, r * 0.6), c + Vector2(-r * 0.85, r * 0.8)]), Color("#e8d3a3"))
			ci.draw_line(c + Vector2(-r * 0.5, r * 0.3), c + Vector2(r * 0.4, -r * 0.3), Color("#c0392b"), 2)
		"shield":
			poly(ci, PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.8), c + Vector2(r * 0.75, -r * 0.8), c + Vector2(r * 0.7, r * 0.1), c + Vector2(0, r * 0.9), c + Vector2(-r * 0.7, r * 0.1)]), Color("#2f5d9e"))
			ci.draw_line(c + Vector2(0, -r * 0.7), c + Vector2(0, r * 0.75), Color("#ffd34e"), r * 0.18)
			ci.draw_line(c + Vector2(-r * 0.6, -r * 0.2), c + Vector2(r * 0.6, -r * 0.2), Color("#ffd34e"), r * 0.18)


# ================================================================ poderes
static func power_icon(ci: CanvasItem, id: String, c: Vector2, r: float, t := 0.0) -> void:
	match id:
		"rain":
			for i in 5:
				var x := (i - 2) * r * 0.38
				var y := fmod(t * 2.0 + i * 0.37, 1.0) * r * 0.5 - r * 0.45
				var p := c + Vector2(x, y + (i % 2) * r * 0.25)
				ci.draw_line(p + Vector2(-r * 0.15, -r * 0.55), p + Vector2(r * 0.1, r * 0.25), Color("#d9c49a"), r * 0.09)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.18, r * 0.42), p + Vector2(0, r * 0.2), p + Vector2(r * 0.2, r * 0.15)]), Color("#e8e8e8"))
		"freeze":
			for i in 6:
				var a := TAU * i / 6.0 + t * 0.4
				var e := c + Vector2(cos(a), sin(a)) * r * 0.85
				ci.draw_line(c, e, Color("#e6f7ff"), r * 0.13)
				ci.draw_line(c.lerp(e, 0.6), c.lerp(e, 0.6) + Vector2(cos(a + 0.8), sin(a + 0.8)) * r * 0.25, Color("#e6f7ff"), r * 0.09)
				ci.draw_line(c.lerp(e, 0.6), c.lerp(e, 0.6) + Vector2(cos(a - 0.8), sin(a - 0.8)) * r * 0.25, Color("#e6f7ff"), r * 0.09)
			ci.draw_circle(c, r * 0.18, Color("#8fd8ff"))
		"reinforce":
			ui_icon(ci, "shield", c + Vector2(-r * 0.15, r * 0.05), r * 0.75)
			ci.draw_line(c + Vector2(-r * 0.2, r * 0.6), c + Vector2(r * 0.85, -r * 0.7), Color("#dfe6ee"), r * 0.16)
			ci.draw_line(c + Vector2(r * 0.1, r * 0.05), c + Vector2(r * 0.45, r * 0.4), Color("#c99a3c"), r * 0.14)
		"meteor":
			for i in 4:
				var k := i / 4.0
				ci.draw_circle(c + Vector2(r * (0.55 - k * 0.15), -r * (0.55 - k * 0.15)) * (1.0 + k), r * (0.18 + k * 0.05), Color(1, 0.5 + k * 0.3, 0.1, 0.35 + k * 0.1))
			shade(ci, c + Vector2(-r * 0.2, r * 0.2), r * 0.5, Color("#c2502a"))
			ci.draw_circle(c + Vector2(-r * 0.3, r * 0.3), r * 0.12, Color("#5a2a14"))
		"fury":
			var pulse := 1.0 + sin(t * 6.0) * 0.06
			ci.draw_colored_polygon(xf([Vector2(0, -0.95), Vector2(0.45, -0.1), Vector2(0.2, -0.1), Vector2(0.55, 0.9), Vector2(-0.1, 0.0), Vector2(0.15, 0.0), Vector2(-0.3, -0.95)], c, r * pulse), Color("#ff6b3d"))
			ci.draw_colored_polygon(xf([Vector2(0, -0.6), Vector2(0.25, -0.05), Vector2(0.1, -0.05), Vector2(0.3, 0.5), Vector2(-0.05, 0.0), Vector2(0.1, 0.0), Vector2(-0.15, -0.6)], c, r * pulse), Color("#ffd34e"))
		"treasure":
			poly(ci, xf([Vector2(-0.8, -0.1), Vector2(0.8, -0.1), Vector2(0.8, 0.7), Vector2(-0.8, 0.7)], c, r), Color("#8b5a2b"))
			poly(ci, xf([Vector2(-0.8, -0.1), Vector2(-0.6, -0.55), Vector2(0.6, -0.55), Vector2(0.8, -0.1)], c, r), Color("#a0682f"))
			ci.draw_rect(Rect2(c + Vector2(-0.8, 0.1) * r, Vector2(1.6, 0.14) * r), Color("#ffd34e"))
			coin(ci, c + Vector2(-0.3, -0.6) * r, r * 0.22)
			coin(ci, c + Vector2(0.15, -0.72) * r, r * 0.22)
			coin(ci, c + Vector2(0.45, -0.55) * r, r * 0.2)
		"smite":
			ci.draw_colored_polygon(xf([Vector2(0.2, -1.0), Vector2(-0.45, 0.1), Vector2(-0.02, 0.1), Vector2(-0.25, 1.0), Vector2(0.5, -0.2), Vector2(0.05, -0.2), Vector2(0.35, -1.0)], c, r), Color("#fff4a8"))
			var o := xf([Vector2(0.2, -1.0), Vector2(-0.45, 0.1), Vector2(-0.02, 0.1), Vector2(-0.25, 1.0), Vector2(0.5, -0.2), Vector2(0.05, -0.2), Vector2(0.35, -1.0)], c, r)
			o.append(o[0])
			ci.draw_polyline(o, Color("#c48a12"), 1.5, true)


# ================================================================ torres
static func _base(ci: CanvasItem, c: Vector2, s: float, lvl: int) -> void:
	ci.draw_circle(c + Vector2(0, 4) * s, 27 * s, Color(0, 0, 0, 0.28))
	match lvl:
		1:
			disc(ci, c, 26 * s, Color("#6e5032"))
			ci.draw_circle(c, 21 * s, Color("#8f6a43"))
			for i in 6:
				var a := TAU * i / 6.0 + 0.3
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 21 * s, c + Vector2(cos(a), sin(a)) * 26 * s, Color("#4e3822"), 1.5)
		2:
			disc(ci, c, 27 * s, Color("#6f6a62"))
			ci.draw_circle(c, 22 * s, Color("#8d877c"))
			for i in 10:
				var a := TAU * i / 10.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 22 * s, c + Vector2(cos(a), sin(a)) * 27 * s, Color("#55504a"), 1.5)
		_:
			disc(ci, c, 28 * s, Color("#5d5a66"))
			ci.draw_circle(c, 23 * s, Color("#7c7888"))
			ci.draw_arc(c, 25.5 * s, 0, TAU, 40, Color("#e6b84a"), 2.5 * s, true)
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4
				disc(ci, c + Vector2(cos(a), sin(a)) * 25.5 * s, 3.2 * s, Color("#ffd34e"), true, 1.0)


static func _archer_fig(ci: CanvasItem, c: Vector2, s: float, aim: float, gold: bool) -> void:
	var tunic := Color("#3f8f3a") if not gold else Color("#2f5d9e")
	ci.draw_circle(c, 6.2 * s, OUT)
	ci.draw_circle(c, 5.2 * s, tunic)
	ci.draw_circle(c + Vector2(-1, -1) * s, 3.2 * s, Color("#e8c49a"))
	ci.draw_arc(c + Vector2(-1, -1) * s, 3.2 * s, PI, TAU, 8, Color("#6b4a2b") if not gold else Color("#c99a3c"), 2.0 * s)
	var bow_c := c + Vector2.RIGHT.rotated(aim) * 6 * s
	ci.draw_arc(bow_c, 7 * s, aim - 1.3, aim + 1.3, 12, Color("#ffd34e") if gold else Color("#8a5a2b"), 2.2 * s, true)
	ci.draw_line(bow_c + Vector2.from_angle(aim - 1.3) * 7 * s, bow_c + Vector2.from_angle(aim + 1.3) * 7 * s, Color("#eeeeee", 0.8), 1.0)


static func _crenels(ci: CanvasItem, c: Vector2, r: float, n: int, col: Color, s: float) -> void:
	for i in n:
		var a := TAU * i / n
		var p := c + Vector2(cos(a), sin(a)) * r * s
		poly(ci, xf([Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)], p, s, a), col, true, 1.0)


## Dibuja una torre centrada en c. lvl 1..3 cambia su aspecto. t = tiempo (animación).
static func tower(ci: CanvasItem, id: String, c: Vector2, s: float, lvl: int, aim: float, t: float = 0.0, boosted: bool = false) -> void:
	_base(ci, c, s, lvl)
	if boosted:
		ci.draw_arc(c, 30 * s, t * 2.0, t * 2.0 + TAU * 0.8, 32, Color("#ff9cf3", 0.8), 2.5 * s, true)
	var col: Color = Data.TOWERS[id]["color"]
	match id:
		"archer":
			if lvl == 1:
				poly(ci, xf(reg(8, 17, PI / 8), c, s), Color("#7a5230"))
				poly(ci, xf(reg(8, 12, PI / 8), c, s), Color("#9c6b3f"), false)
				for i in 4:
					var a := PI / 4 * i * 2 + PI / 8
					ci.draw_line(c + Vector2.from_angle(a) * 12 * s, c + Vector2.from_angle(a + PI) * 12 * s, Color("#6b4527"), 1)
				_archer_fig(ci, c, s, aim, false)
			elif lvl == 2:
				disc(ci, c, 19 * s, Color("#8d877c"))
				ci.draw_circle(c, 14 * s, Color("#a8a195"))
				_crenels(ci, c, 17, 8, Color("#77716a"), s)
				var side := Vector2.RIGHT.rotated(aim).orthogonal() * 5 * s
				_archer_fig(ci, c + side, s * 0.9, aim, false)
				_archer_fig(ci, c - side, s * 0.9, aim, false)
			else:
				disc(ci, c, 21 * s, Color("#6d6a80"))
				ci.draw_circle(c, 16 * s, Color("#3a5d9e"))
				ci.draw_arc(c, 16 * s, 0, TAU, 32, Color("#ffd34e"), 2 * s, true)
				_crenels(ci, c, 19, 10, Color("#8c88a0"), s)
				var flag_base := c + Vector2(-14, -14) * s
				ci.draw_line(flag_base, flag_base + Vector2(0, -16) * s, Color("#4a3520"), 2 * s)
				var w := sin(t * 5.0) * 2.5
				ci.draw_colored_polygon(PackedVector2Array([flag_base + Vector2(0, -16) * s, flag_base + Vector2(12, -13 + w) * s, flag_base + Vector2(0, -9) * s]), Color("#e23b4e"))
				var side2 := Vector2.RIGHT.rotated(aim).orthogonal() * 6 * s
				_archer_fig(ci, c + side2, s, aim, true)
				_archer_fig(ci, c - side2, s, aim, true)
		"cannon":
			if lvl == 1:
				poly(ci, xf([Vector2(-14, -12), Vector2(14, -12), Vector2(14, 12), Vector2(-14, 12)], c, s), Color("#7a5230"))
				disc(ci, c + Vector2(-9, 0).rotated(aim) * s, 5 * s, Color("#5a3d22"))
				poly(ci, xf([Vector2(-4, -6), Vector2(20, -5), Vector2(20, 5), Vector2(-4, 6)], c, s, aim), Color("#b5863a"))
				disc(ci, c, 8 * s, Color("#c99a3c"))
			elif lvl == 2:
				poly(ci, xf(reg(8, 18, PI / 8), c, s), Color("#77716a"))
				poly(ci, xf([Vector2(-4, -7), Vector2(25, -6), Vector2(25, 6), Vector2(-4, 7)], c, s, aim), Color("#40444a"))
				for k in [6.0, 14.0, 22.0]:
					ci.draw_line(c + Vector2(k, -6.5).rotated(aim) * s, c + Vector2(k, 6.5).rotated(aim) * s, Color("#1e2023"), 2 * s)
				disc(ci, c, 10 * s, Color("#55595f"))
				ci.draw_circle(c, 4 * s, col)
			else:
				poly(ci, xf(reg(8, 20, PI / 8), c, s), Color("#5d5a66"))
				for sgn in [-1.0, 1.0]:
					var off := Vector2(0, 6 * sgn)
					poly(ci, xf([Vector2(-4, -5) + off, Vector2(27, -4.5) + off, Vector2(27, 4.5) + off, Vector2(-4, 5) + off], c, s, aim), Color("#2e3136"))
					ci.draw_line(c + (Vector2(24, -4.5) + off).rotated(aim) * s, c + (Vector2(24, 4.5) + off).rotated(aim) * s, Color("#ffd34e"), 2.5 * s)
				disc(ci, c, 11 * s, Color("#3a3d42"))
				ci.draw_circle(c, 6 * s, Color("#ffd34e"))
				ci.draw_circle(c, 3 * s, col)
		"frost":
			var bob := sin(t * 2.5) * 2.0
			if lvl == 1:
				disc(ci, c, 12 * s, Color("#7c8d9e"))
				poly(ci, xf([Vector2(0, -14), Vector2(7, -2), Vector2(0, 8), Vector2(-7, -2)], c + Vector2(0, bob - 4) * s, s), Color("#9fe0ff"))
				ci.draw_colored_polygon(xf([Vector2(0, -14), Vector2(7, -2), Vector2(0, -2)], c + Vector2(0, bob - 4) * s, s), Color("#e6f7ff"))
			elif lvl == 2:
				poly(ci, xf(reg(6, 19), c, s), Color("#3e6f9e"))
				ci.draw_colored_polygon(xf(reg(6, 14), c, s), Color("#5d93c8"))
				poly(ci, xf([Vector2(0, -18), Vector2(9, -3), Vector2(0, 10), Vector2(-9, -3)], c + Vector2(0, bob - 4) * s, s), Color("#9fe0ff"))
				ci.draw_colored_polygon(xf([Vector2(0, -18), Vector2(9, -3), Vector2(0, -3)], c + Vector2(0, bob - 4) * s, s), Color("#e6f7ff"))
				var o := c + Vector2.from_angle(t * 1.8) * 18 * s
				disc(ci, o, 3.5 * s, Color("#e6f7ff"), true, 1.0)
			else:
				ci.draw_circle(c, 24 * s, Color("#9fe0ff", 0.12 + 0.06 * sin(t * 3)))
				poly(ci, xf([Vector2(0, -21), Vector2(6, -6), Vector2(21, 0), Vector2(6, 6), Vector2(0, 21), Vector2(-6, 6), Vector2(-21, 0), Vector2(-6, -6)], c, s), Color("#2f5d8a"))
				poly(ci, xf([Vector2(0, -24), Vector2(11, -4), Vector2(0, 13), Vector2(-11, -4)], c + Vector2(0, bob - 5) * s, s), Color("#b8ecff"))
				ci.draw_colored_polygon(xf([Vector2(0, -24), Vector2(11, -4), Vector2(0, -4)], c + Vector2(0, bob - 5) * s, s), Color.WHITE)
				for i in 3:
					var a := t * 1.6 + TAU * i / 3.0
					var p := c + Vector2.from_angle(a) * 21 * s
					poly(ci, xf([Vector2(0, -5), Vector2(3, 0), Vector2(0, 5), Vector2(-3, 0)], p, s, a), Color("#e6f7ff"), true, 1.0)
		"poison":
			var bub := fmod(t * 1.5, 1.0)
			if lvl == 1:
				disc(ci, c, 15 * s, Color("#2b2b2b"))
				ci.draw_circle(c, 11 * s, Color("#6ccf3a"))
				ci.draw_circle(c + Vector2(-4, -2) * s, (2 + bub * 2) * s, Color("#b7f27a", 1.0 - bub))
				ci.draw_circle(c + Vector2(4, 3) * s, 2.5 * s, Color("#b7f27a"))
			elif lvl == 2:
				poly(ci, xf([Vector2(-19, -15), Vector2(19, -15), Vector2(19, 15), Vector2(-19, 15)], c, s), Color("#8a5a3a"))
				for yy in [-7.0, 1.0, 9.0]:
					ci.draw_line(c + Vector2(-19, yy) * s, c + Vector2(19, yy) * s, Color("#6b4527"), 1)
				disc(ci, c, 13 * s, Color("#2b2b2b"))
				ci.draw_circle(c, 10 * s, Color("#7be04a"))
				ci.draw_circle(c + Vector2(-3, -3) * s, (2 + bub * 3) * s, Color("#c8ff8a", 1.0 - bub))
				poly(ci, xf([Vector2(-3, -6), Vector2(3, -6), Vector2(5, 4), Vector2(-5, 4)], c + Vector2(14, -12) * s, s), Color("#c084fc"), true, 1.0)
			else:
				poly(ci, xf(reg(8, 21, PI / 8), c, s), Color("#4b3a5e"))
				ci.draw_arc(c, 18 * s, 0, TAU, 32, Color("#9be15d"), 2 * s, true)
				disc(ci, c, 13 * s, Color("#1e1e1e"))
				ci.draw_circle(c, 10 * s, Color("#9be15d"))
				ci.draw_circle(c + Vector2(2, -2) * s, (2 + bub * 3) * s, Color("#e0ffb0", 1.0 - bub))
				ci.draw_circle(c, 17 * s + bub * 6 * s, Color(0.6, 1, 0.3, 0.12 * (1.0 - bub)))
				skull(ci, c + Vector2(0, 1) * s, 4 * s, Color("#f0f0e0"))
				for a in [0.6, 2.2, 3.8, 5.4]:
					ci.draw_line(c + Vector2.from_angle(a) * 13 * s, c + Vector2.from_angle(a) * 20 * s, Color("#c0c0c0"), 2 * s)
		"barracks":
			if lvl == 1:
				poly(ci, xf([Vector2(0, -18), Vector2(17, 10), Vector2(-17, 10)], c, s), Color("#d9c49a"))
				ci.draw_line(c + Vector2(0, -18) * s, c + Vector2(0, 10) * s, Color("#b04040"), 3 * s)
				ci.draw_colored_polygon(xf([Vector2(-4, 10), Vector2(4, 10), Vector2(0, 2)], c, s), Color("#3a2716"))
			elif lvl == 2:
				poly(ci, xf([Vector2(-17, -13), Vector2(17, -13), Vector2(17, 13), Vector2(-17, 13)], c, s), Color("#9c6b3f"))
				poly(ci, xf([Vector2(-19, -4), Vector2(0, -18), Vector2(19, -4)], c, s), Color("#b04040"))
				ci.draw_rect(Rect2(c + Vector2(-4, 3) * s, Vector2(8, 10) * s), Color("#3a2716"))
				ci.draw_line(c + Vector2(-14, 0) * s, c + Vector2(-8, 0) * s, Color("#f6ead0"), 2)
			else:
				poly(ci, xf([Vector2(-19, -15), Vector2(19, -15), Vector2(19, 15), Vector2(-19, 15)], c, s), Color("#7c7888"))
				_crenels(ci, c, 20, 12, Color("#8c88a0"), s)
				ci.draw_rect(Rect2(c + Vector2(-5, 3) * s, Vector2(10, 12) * s), Color("#2a1f16"))
				ci.draw_line(c + Vector2(10, -6) * s, c + Vector2(10, -26) * s, Color("#4a3520"), 2 * s)
				var w2 := sin(t * 5.0) * 2.0
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(10, -26) * s, c + Vector2(24, -22 + w2) * s, c + Vector2(10, -17) * s]), Color("#d9534f"))
				ui_icon(ci, "shield", c + Vector2(-6, -4) * s, 6 * s)
		"tesla":
			var spark := 0.5 + 0.5 * sin(t * 13.0)
			if lvl == 1:
				disc(ci, c, 13 * s, Color("#4a4458"))
				ci.draw_arc(c, 9 * s, 0, TAU, 20, Color("#c8792e"), 3 * s, true)
				ci.draw_arc(c, 5 * s, 0, TAU, 16, Color("#c8792e"), 2.5 * s, true)
				ci.draw_circle(c, 3 * s, Color("#fff4b8"))
			elif lvl == 2:
				disc(ci, c, 17 * s, Color("#3b3550"))
				for rr in [14.0, 10.0, 6.0]:
					ci.draw_arc(c, rr * s, 0, TAU, 24, Color("#d98a3a"), 2.5 * s, true)
				ci.draw_circle(c, 4 * s, Color("#fff4b8"))
				for i in 3:
					var a := t * 3.0 + TAU * i / 3.0
					ci.draw_line(c + Vector2.from_angle(a) * 5 * s, c + Vector2.from_angle(a + 0.3) * 17 * s, Color(1, 0.95, 0.5, spark), 1.5)
			else:
				disc(ci, c, 21 * s, Color("#2e2940"))
				var tips: Array = []
				for i in 3:
					var a := TAU * i / 3.0 - PI / 2
					var p := c + Vector2.from_angle(a) * 12 * s
					disc(ci, p, 6 * s, Color("#d98a3a"), true, 1.0)
					ci.draw_circle(p, 2.5 * s, Color("#fff4b8"))
					tips.append(p)
				for i in 3:
					ci.draw_line(tips[i], c, Color(1, 0.95, 0.6, spark), 2)
				ci.draw_circle(c, 5 * s, Color("#fff4b8"))
				ci.draw_circle(c, 9 * s, Color(1, 0.95, 0.5, 0.25 * spark))
		"banner":
			var w3 := sin(t * 4.0)
			if lvl == 1:
				ci.draw_line(c + Vector2(0, 10) * s, c + Vector2(0, -24) * s, Color("#4a3520"), 3 * s)
				poly(ci, PackedVector2Array([c + Vector2(1, -24) * s, c + Vector2(18, -20 + w3 * 2) * s, c + Vector2(16, -12 + w3 * 2) * s, c + Vector2(1, -10) * s]), Color("#d9534f"))
			elif lvl == 2:
				disc(ci, c + Vector2(6, 6) * s, 7 * s, Color("#8a5a2b"))
				ci.draw_circle(c + Vector2(6, 6) * s, 5 * s, Color("#e8d3a3"))
				for sx in [-8.0, 6.0]:
					ci.draw_line(c + Vector2(sx, 8) * s, c + Vector2(sx, -24) * s, Color("#4a3520"), 2.5 * s)
					poly(ci, PackedVector2Array([c + Vector2(sx + 1, -24) * s, c + Vector2(sx + 15, -21 + w3 * 2) * s, c + Vector2(sx + 13, -13 + w3 * 2) * s, c + Vector2(sx + 1, -11) * s]), Color("#d9534f") if sx < 0 else Color("#2f5d9e"))
			else:
				ci.draw_circle(c, 26 * s, Color(1, 0.85, 0.3, 0.1 + 0.05 * w3))
				ci.draw_line(c + Vector2(0, 12) * s, c + Vector2(0, -28) * s, Color("#c99a3c"), 3.5 * s)
				poly(ci, PackedVector2Array([c + Vector2(-14, -22) * s, c + Vector2(14, -22) * s, c + Vector2(14 + w3, -4) * s, c + Vector2(0, 2) * s, c + Vector2(-14 + w3, -4) * s]), Color("#8e1f2f"))
				ci.draw_line(c + Vector2(-14, -22) * s, c + Vector2(14, -22) * s, Color("#ffd34e"), 2.5 * s)
				poly(ci, PackedVector2Array([c + Vector2(0, -34) * s, c + Vector2(9, -28) * s, c + Vector2(0, -30) * s, c + Vector2(-9, -28) * s]), Color("#ffd34e"), true, 1.0)
				ui_icon(ci, "swords", c + Vector2(0, -11) * s, 6 * s)
		"mortar":
			var mouth := c + Vector2.RIGHT.rotated(aim) * 4 * s
			if lvl == 1:
				poly(ci, xf([Vector2(-14, -14), Vector2(14, -14), Vector2(14, 14), Vector2(-14, 14)], c, s), Color("#7a5230"))
				disc(ci, mouth, 11 * s, Color("#a77b3a"))
				ci.draw_circle(mouth, 7 * s, Color("#1a1a1a"))
			elif lvl == 2:
				for i in 8:
					var a := TAU * i / 8.0
					disc(ci, c + Vector2.from_angle(a) * 18 * s, 6 * s, Color("#c2ab7a"), true, 1.0)
				disc(ci, mouth, 13 * s, Color("#5a5f66"))
				ci.draw_arc(mouth, 11 * s, 0, TAU, 24, Color("#30343a"), 2.5 * s, true)
				ci.draw_circle(mouth, 8 * s, Color("#121212"))
			else:
				for i in 10:
					var a := TAU * i / 10.0
					disc(ci, c + Vector2.from_angle(a) * 20 * s, 6 * s, Color("#c2ab7a"), true, 1.0)
				for k in 3:
					disc(ci, c + Vector2(-16 + k * 5, 15) * s, 3.5 * s, Color("#2a2a2a"), true, 1.0)
				disc(ci, mouth, 15 * s, Color("#3c3f46"))
				ci.draw_arc(mouth, 13 * s, 0, TAU, 28, Color("#ffd34e"), 2.5 * s, true)
				ci.draw_circle(mouth, 9.5 * s, Color("#0f0f0f"))
		"mine":
			var glint := 0.5 + 0.5 * sin(t * 4.0)
			if lvl == 1:
				poly(ci, xf([Vector2(-16, 8), Vector2(-16, -6), Vector2(-8, -16), Vector2(8, -16), Vector2(16, -6), Vector2(16, 8)], c, s), Color("#6b5a48"))
				poly(ci, xf([Vector2(-8, 8), Vector2(-8, -4), Vector2(0, -10), Vector2(8, -4), Vector2(8, 8)], c, s), Color("#1a1410"), false)
				poly(ci, xf([Vector2(-10, 10), Vector2(10, 10), Vector2(8, 17), Vector2(-8, 17)], c, s), Color("#5a4a3a"), true, 1.0)
				coin(ci, c + Vector2(-3, 9) * s, 3 * s)
				coin(ci, c + Vector2(3, 8) * s, 3 * s)
			elif lvl == 2:
				poly(ci, xf([Vector2(-18, 8), Vector2(-18, -6), Vector2(-9, -17), Vector2(9, -17), Vector2(18, -6), Vector2(18, 8)], c, s), Color("#6b5a48"))
				poly(ci, xf([Vector2(-8, 8), Vector2(-8, -4), Vector2(0, -10), Vector2(8, -4), Vector2(8, 8)], c, s), Color("#1a1410"), false)
				ci.draw_line(c + Vector2(14, 10) * s, c + Vector2(14, -22) * s, Color("#7a5230"), 3 * s)
				ci.draw_line(c + Vector2(14, -22) * s, c + Vector2(2, -22) * s, Color("#7a5230"), 3 * s)
				ci.draw_line(c + Vector2(4, -22) * s, c + Vector2(4, -14) * s, Color("#cccccc"), 1)
				for k in 3:
					coin(ci, c + Vector2(-8 + k * 6, 13) * s, 3.2 * s)
			else:
				poly(ci, xf([Vector2(-19, -17), Vector2(19, -17), Vector2(19, 15), Vector2(-19, 15)], c, s), Color("#8c7a5a"))
				poly(ci, xf([Vector2(-21, -17), Vector2(0, -27), Vector2(21, -17)], c, s), Color("#c99a3c"))
				ci.draw_rect(Rect2(c + Vector2(-7, -4) * s, Vector2(14, 19) * s), Color("#4a3a20"))
				ci.draw_circle(c + Vector2(0, 4) * s, 4 * s, Color("#ffd34e"))
				for k in 4:
					coin(ci, c + Vector2(-16 + k * 4, 13 - (k % 2) * 3) * s, 3.4 * s)
				var sp := c + Vector2(13, -8) * s
				ci.draw_line(sp + Vector2(-4, 0) * s, sp + Vector2(4, 0) * s, Color(1, 1, 0.8, glint), 1.5)
				ci.draw_line(sp + Vector2(0, -4) * s, sp + Vector2(0, 4) * s, Color(1, 1, 0.8, glint), 1.5)
		"wind":
			var nb: int = [4, 6, 3][lvl - 1]
			var blade: float = [16.0, 20.0, 22.0][lvl - 1]
			if lvl == 3:
				for i in 3:
					ci.draw_arc(c, (10 + i * 6) * s, t * (2 + i) , t * (2 + i) + PI * 1.2, 16, Color("#a8e6cf", 0.7 - i * 0.15), 2.5 * s, true)
			else:
				disc(ci, c, 10 * s, Color("#9c6b3f") if lvl == 1 else Color("#8d877c"))
			for i in nb:
				var a := t * 4.0 + TAU * i / nb
				poly(ci, xf([Vector2(2, -2.5), Vector2(blade, -5), Vector2(blade, 1), Vector2(2, 2.5)], c, s, a), Color("#f0ead8") if lvl < 3 else Color("#c8f7e0"), true, 1.0)
			disc(ci, c, 4 * s, Color("#5a3d22") if lvl < 3 else Color("#4fd1c5"), true, 1.0)
		"sniper":
			var rune := 0.5 + 0.5 * sin(t * 3)
			var n_bows := 2 if lvl == 3 else 1
			if lvl == 1:
				poly(ci, xf([Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)], c, s), Color("#7a5230"))
			elif lvl == 2:
				poly(ci, xf(reg(5, 18, -PI / 2), c, s), Color("#5a3d7a"))
			else:
				poly(ci, xf(reg(5, 20, -PI / 2), c, s), Color("#3e2a5a"))
				for i in 5:
					var a := TAU * i / 5.0 - PI / 2
					ci.draw_circle(c + Vector2.from_angle(a) * 15 * s, 2 * s, Color(0.85, 0.6, 1, rune))
			for k in n_bows:
				var off := Vector2(0, (k - (n_bows - 1) / 2.0) * 10)
				var bc := c + off.rotated(aim) * s
				ci.draw_line(bc + Vector2(-8, 0).rotated(aim) * s, bc + Vector2(24, 0).rotated(aim) * s, Color("#4a3520"), 3 * s)
				ci.draw_arc(bc + Vector2(10, 0).rotated(aim) * s, 11 * s, aim + PI / 2 - 1.2, aim + PI / 2 + 1.2, 12, Color("#d9c2ff") if lvl > 1 else Color("#8a5a2b"), 3 * s, true)
				ci.draw_arc(bc + Vector2(10, 0).rotated(aim) * s, 11 * s, aim - PI / 2 - 1.2, aim - PI / 2 + 1.2, 12, Color("#d9c2ff") if lvl > 1 else Color("#8a5a2b"), 3 * s, true)
				ci.draw_colored_polygon(xf([Vector2(24, -3), Vector2(30, 0), Vector2(24, 3)], bc, s, aim), Color("#c084fc") if lvl > 1 else Color("#cccccc"))
		"arcane":
			var glow := 0.5 + 0.5 * sin(t * 3.0)
			if lvl == 1:
				disc(ci, c, 11 * s, Color("#5a4a6e"))
				ci.draw_circle(c + Vector2(0, -6 + sin(t * 2) * 2) * s, 9 * s, Color(1, 0.4, 0.85, 0.25))
				shade(ci, c + Vector2(0, -6 + sin(t * 2) * 2) * s, 6 * s, col)
			elif lvl == 2:
				poly(ci, xf(reg(6, 17, PI / 6), c, s), Color("#4a3a5e"))
				ci.draw_arc(c, 14 * s, t, t + PI * 1.4, 20, Color("#ff9cf3"), 2 * s, true)
				ci.draw_circle(c, 11 * s, Color(1, 0.4, 0.85, 0.2 + glow * 0.15))
				shade(ci, c, 7.5 * s, col)
			else:
				poly(ci, xf(reg(8, 21, PI / 8), c, s), Color("#33264a"))
				ci.draw_circle(c, 18 * s, Color(1, 0.4, 0.85, 0.15 + glow * 0.1))
				var eye := xf([Vector2(-15, 0), Vector2(-7, -8), Vector2(7, -8), Vector2(15, 0), Vector2(7, 8), Vector2(-7, 8)], c, s)
				poly(ci, eye, Color("#fbe9ff"))
				var iris := c + Vector2.RIGHT.rotated(aim) * 4 * s
				ci.draw_circle(iris, 6 * s, col)
				ci.draw_circle(iris, 2.8 * s, Color("#1a0a20"))
				for i in 3:
					var a := t * 1.4 + TAU * i / 3.0
					var p := c + Vector2.from_angle(a) * 24 * s
					poly(ci, xf([Vector2(0, -4), Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0)], p, s), Color("#ff6ad5"), true, 1.0)
