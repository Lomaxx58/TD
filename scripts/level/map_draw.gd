class_name MapDraw
extends Node2D
## Capas de dibujo del mapa. mode = "bg" (estático), "overlay" (dinámico bajo torres) o "top" (encima de todo).

var level: Node = null
var mode := "bg"
var t := 0.0
var weather: Array = []


func _ready() -> void:
	if mode == "top":
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 70:
			weather.append([Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf() * TAU, rng.randf_range(0.6, 1.4)])


func _process(delta: float) -> void:
	if mode != "bg":
		t += delta
		queue_redraw()


func _draw() -> void:
	match mode:
		"bg": _draw_bg()
		"overlay": _draw_overlay()
		"top": _draw_top()


# ===================================================================== fondo
func _draw_bg() -> void:
	var lay: Dictionary = level.lay
	var th: Dictionary = lay["theme"]
	var g1: Color = th["ground"]
	var g2: Color = th["ground2"]
	draw_rect(Rect2(0, 0, 1280, 720), g1)
	for b in lay["blots"]:
		var col := g2 if b[2] < 0.5 else g1.lightened(0.05)
		draw_circle(b[0], b[1], Color(col, 0.55))
	if level.L["theme"] == "castle":
		for y in range(56, 720, 40):
			draw_line(Vector2(0, y), Vector2(1280, y), Color(0, 0, 0, 0.08), 2)
			for x in range(0 if (y / 40) % 2 == 0 else 40, 1280, 80):
				draw_line(Vector2(x, y), Vector2(x, y + 40), Color(0, 0, 0, 0.08), 2)
	# agua
	var water: PathData = lay["water"]
	if water:
		var wp := water.pts
		draw_polyline(wp, Color("#2f5f7f"), 96.0)
		draw_polyline(wp, Color("#3f7fbf"), 84.0)
		draw_polyline(wp, Color("#5a9fd6"), 52.0)
		for i in range(0, wp.size(), 6):
			draw_circle(wp[i] + Vector2(sin(i) * 20, 0), 3, Color(1, 1, 1, 0.25))
	# caminos: primero los inactivos, luego los activos
	var order: Array = []
	for i in level.paths.size():
		if level.path_state[i] != "active":
			order.append(i)
	for i in level.paths.size():
		if level.path_state[i] == "active":
			order.append(i)
	var pc: Color = th["path"]
	var ec: Color = th["edge"]
	for i in order:
		var st: String = level.path_state[i]
		var a := 1.0 if st == "active" or st == "soon" else 0.45
		var pts: PackedVector2Array = level.paths[i].pts
		draw_polyline(pts, Color(ec, a), Data.PATH_WIDTH + 10.0)
		for k in range(0, pts.size(), 2):
			draw_circle(pts[k], (Data.PATH_WIDTH + 10.0) / 2.0, Color(ec, a))
	for i in order:
		var st2: String = level.path_state[i]
		var a2 := 1.0 if st2 == "active" or st2 == "soon" else 0.5
		var pts2: PackedVector2Array = level.paths[i].pts
		var fill := pc if a2 >= 1.0 else pc.lerp(g1, 0.45)
		draw_polyline(pts2, fill, Data.PATH_WIDTH)
		for k in range(0, pts2.size(), 2):
			draw_circle(pts2[k], Data.PATH_WIDTH / 2.0, fill)
		for k in range(0, pts2.size(), 5):
			var n := (pts2[min(k + 1, pts2.size() - 1)] - pts2[k]).orthogonal().normalized()
			draw_circle(pts2[k] + n * ((k * 7) % 28 - 14), 2.0, fill.darkened(0.12))
			draw_circle(pts2[k] + n * ((k * 13) % 30 - 15), 1.3, fill.lightened(0.1))
		# puentes
		if water:
			for k in range(0, pts2.size(), 2):
				if water.dist_to(pts2[k]) < 44.0:
					var dirv := (pts2[min(k + 1, pts2.size() - 1)] - pts2[max(k - 1, 0)]).normalized()
					var n2 := dirv.orthogonal()
					var c := pts2[k]
					var plank := PackedVector2Array([c + n2 * 28 - dirv * 4, c + n2 * 28 + dirv * 4, c - n2 * 28 + dirv * 4, c - n2 * 28 - dirv * 4])
					draw_colored_polygon(plank, Color("#8a5a2b"))
					draw_line(c + n2 * 28 - dirv * 4, c - n2 * 28 - dirv * 4, Color("#5a3d22"), 1.5)
					draw_circle(c + n2 * 27, 3, Color("#5a3d22"))
					draw_circle(c - n2 * 27, 3, Color("#5a3d22"))
	# decoración
	for dd in lay["decor"]:
		_decor(dd)
	# puertas de salida
	var done := {}
	for i in level.paths.size():
		var pd: PathData = level.paths[i]
		var e := pd.pts[pd.pts.size() - 1]
		var key := str(Vector2i(e / 10))
		if done.has(key):
			continue
		done[key] = true
		var p := Vector2(clamp(e.x, 30, 1250), clamp(e.y, 86, 690))
		_gate(p)


func _gate(p: Vector2) -> void:
	var stone := Color("#5a5866")
	draw_rect(Rect2(p + Vector2(-26, -34), Vector2(52, 50)), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(p + Vector2(-24, -36), Vector2(48, 48)), stone)
	for k in 4:
		draw_rect(Rect2(p + Vector2(-24 + k * 13, -46), Vector2(9, 11)), stone)
	draw_rect(Rect2(p + Vector2(-24, -36), Vector2(48, 48)), Art.OUT, false, 1.5)
	draw_rect(Rect2(p + Vector2(-10, -14), Vector2(20, 26)), Color("#1c1b22"))
	draw_circle(p + Vector2(0, -14), 10, Color("#1c1b22"))
	draw_line(p + Vector2(0, -46), p + Vector2(0, -70), Color("#2a2a2a"), 2)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -70), p + Vector2(22, -63), p + Vector2(0, -56)]), Color("#3b82f6"))
	Art.heart(self, p + Vector2(0, -26), 6)


func _decor(dd: Dictionary) -> void:
	var p: Vector2 = dd["pos"]
	var s: float = dd["s"]
	var r: float = dd["r"]
	var th: Dictionary = level.lay["theme"]
	var g: Color = th["ground"]
	match String(dd["type"]):
		"flower":
			for k in 4:
				var q := p + Vector2(cos(k * 1.7 + r * 6) * 6, sin(k * 1.7 + r * 6) * 4) * s
				draw_line(q, q + Vector2(0, 5), g.darkened(0.3), 1)
				draw_circle(q, 2.4 * s, [Color("#fff2a8"), Color("#ffb3c6"), Color("#ffffff"), Color("#c9b3ff")][int(r * 4 + k) % 4])
		"bush":
			draw_circle(p + Vector2(0, 4), 10 * s, Color(0, 0, 0, 0.2))
			draw_circle(p + Vector2(-5, 0) * s, 8 * s, g.darkened(0.3))
			draw_circle(p + Vector2(5, -1) * s, 8 * s, g.darkened(0.25))
			draw_circle(p + Vector2(0, -5) * s, 8 * s, g.darkened(0.15))
		"stone", "stone_snow":
			draw_circle(p + Vector2(0, 2), 7 * s, Color(0, 0, 0, 0.2))
			draw_circle(p, 6 * s, Color("#8f8a80"))
			draw_circle(p + Vector2(-1.5, -1.5) * s, 3.5 * s, Color("#b5b0a6"))
			if dd["type"] == "stone_snow":
				draw_circle(p + Vector2(0, -3) * s, 4 * s, Color.WHITE)
		"grass":
			for k in 4:
				draw_line(p + Vector2(k * 3 - 4.5, 0), p + Vector2(k * 4 - 6, -9) * s, g.lightened(0.18), 1.6)
		"tree_s", "tree":
			var sz := s * (1.0 if dd["type"] == "tree_s" else 1.5)
			draw_circle(p + Vector2(4, 4) * sz, 14 * sz, Color(0, 0, 0, 0.22))
			draw_rect(Rect2(p + Vector2(-2.5, -4) * sz, Vector2(5, 10) * sz), Color("#5a3d22"))
			draw_circle(p + Vector2(0, -12) * sz, 12 * sz, g.darkened(0.35))
			draw_circle(p + Vector2(-5, -15) * sz, 8 * sz, g.darkened(0.2))
			draw_circle(p + Vector2(4, -17) * sz, 6 * sz, g.darkened(0.1))
		"pine", "pine_snow":
			var sn: bool = dd["type"] == "pine_snow"
			draw_circle(p + Vector2(4, 4) * s, 12 * s, Color(0, 0, 0, 0.2))
			draw_rect(Rect2(p + Vector2(-2, -2) * s, Vector2(4, 8) * s), Color("#5a3d22"))
			for k in 3:
				var w := (14 - k * 4) * s
				var y0 := -k * 9.0 * s
				var col := Color("#2f5d3a") if not sn else Color("#3d6b4a")
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w, y0), p + Vector2(w, y0), p + Vector2(0, y0 - 14 * s)]), col.darkened(k * 0.05))
				if sn:
					draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.5, y0 - 7 * s), p + Vector2(w * 0.5, y0 - 7 * s), p + Vector2(0, y0 - 14 * s)]), Color.WHITE)
		"mushroom":
			draw_rect(Rect2(p + Vector2(-1.5, -5) * s, Vector2(3, 6) * s), Color("#f0e8d8"))
			draw_circle(p + Vector2(0, -6) * s, 5 * s, Color("#c0392b"))
			draw_circle(p + Vector2(-2, -7) * s, 1.2 * s, Color.WHITE)
		"reed":
			for k in 4:
				var q2 := p + Vector2(k * 3 - 4, 0)
				draw_line(q2, q2 + Vector2(sin(k + r) * 3, -16 * s), Color("#6b8a3a"), 1.5)
				if k % 2 == 0:
					draw_line(q2 + Vector2(sin(k + r) * 3, -16 * s), q2 + Vector2(sin(k + r) * 3, -22 * s), Color("#6b4a2b"), 3)
		"cactus":
			draw_circle(p + Vector2(3, 3), 8 * s, Color(0, 0, 0, 0.2))
			draw_line(p, p + Vector2(0, -20) * s, Color("#4f8a3a"), 7 * s)
			draw_line(p + Vector2(0, -10) * s, p + Vector2(-7, -14) * s, Color("#4f8a3a"), 4 * s)
			draw_line(p + Vector2(-7, -14) * s, p + Vector2(-7, -19) * s, Color("#4f8a3a"), 4 * s)
		"rock":
			draw_circle(p + Vector2(3, 4), 14 * s, Color(0, 0, 0, 0.2))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 6) * s, p + Vector2(-10, -8) * s, p + Vector2(2, -14) * s, p + Vector2(13, -5) * s, p + Vector2(14, 6) * s]), Color("#9a5a3a"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -4) * s, p + Vector2(2, -11) * s, p + Vector2(8, -4) * s]), Color("#b8754a"))
		"bones":
			draw_line(p + Vector2(-6, 0), p + Vector2(6, 2), Color("#efe6d2"), 2)
			draw_circle(p + Vector2(8, -2), 4, Color("#efe6d2"))
		"pillar":
			draw_rect(Rect2(p + Vector2(-6, -26) * s, Vector2(12, 28) * s), Color("#b0a890"))
			draw_rect(Rect2(p + Vector2(-9, -30) * s, Vector2(18, 5) * s), Color("#9a9280"))
			draw_rect(Rect2(p + Vector2(-9, 0) * s, Vector2(18, 4) * s), Color("#9a9280"))
			draw_line(p + Vector2(-2, -24) * s, p + Vector2(-2, -2) * s, Color("#8a8270"), 1)
		"broken":
			draw_rect(Rect2(p + Vector2(-6, -10) * s, Vector2(12, 12) * s), Color("#a8a090"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -10) * s, p + Vector2(6, -10) * s, p + Vector2(2, -16) * s]), Color("#a8a090"))
			draw_rect(Rect2(p + Vector2(8, -3) * s, Vector2(10, 5) * s), Color("#9a9280"))
		"ice":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 2), p + Vector2(-4, -12) * s, p + Vector2(2, -6) * s, p + Vector2(6, -16) * s, p + Vector2(10, 2)]), Color("#bfe6ff"))
		"puddle":
			draw_circle(p, 16 * s, Color("#3f5f4a"))
			draw_circle(p + Vector2(-3, -2), 11 * s, Color("#4f7a5f"))
			draw_circle(p + Vector2(-6, -5), 2.5, Color(1, 1, 1, 0.3))
		"deadtree":
			draw_line(p, p + Vector2(2, -26) * s, Color("#3a2a1a"), 4 * s)
			draw_line(p + Vector2(1, -16) * s, p + Vector2(-9, -24) * s, Color("#3a2a1a"), 2.5 * s)
			draw_line(p + Vector2(2, -20) * s, p + Vector2(10, -28) * s, Color("#3a2a1a"), 2 * s)
		"torch":
			draw_line(p, p + Vector2(0, -18), Color("#4a3520"), 3)
			draw_circle(p + Vector2(0, -21), 4, Color("#ffb347"))
			draw_circle(p + Vector2(0, -21), 9, Color(1, 0.7, 0.3, 0.2))
		"crate":
			draw_rect(Rect2(p + Vector2(-9, -9) * s, Vector2(18, 18) * s), Color("#8a5a2b"))
			draw_rect(Rect2(p + Vector2(-9, -9) * s, Vector2(18, 18) * s), Art.OUT, false, 1.5)
			draw_line(p + Vector2(-9, -9) * s, p + Vector2(9, 9) * s, Color("#5a3d22"), 2)
		"banner":
			draw_line(p, p + Vector2(0, -30), Color("#4a3520"), 3)
			draw_colored_polygon(PackedVector2Array([p + Vector2(1, -30), p + Vector2(14, -30), p + Vector2(14, -12), p + Vector2(7, -16), p + Vector2(1, -12)]), Color("#8e1f2f"))


# ===================================================================== capa dinámica (bajo torres)
func _draw_overlay() -> void:
	var lv = level
	# avisos de rutas
	for i in lv.paths.size():
		var st: String = lv.path_state[i]
		if st == "active":
			continue
		var pd: PathData = lv.paths[i]
		var div: float = lv.divergence(i)
		var p := pd.sample(div + 10.0)
		if st == "soon":
			var pulse := 0.5 + 0.5 * sin(t * 6.0)
			var dd := div
			while dd < pd.length:
				var a2 := pd.sample(dd)
				var b2 := pd.sample(dd + 14.0)
				draw_line(a2, b2, Color(1, 0.25, 0.2, 0.5 + 0.4 * pulse), 5.0)
				dd += 30.0
			_label(p + Vector2(0, -34), "¡Nuevo camino!", 16, Color(1, 0.4, 0.35, 0.7 + 0.3 * pulse))
			_barricade(p, true)
		elif st == "closed" or st == "future":
			_barricade(p, false)
	# flechas de entrada de la próxima oleada
	for start in lv.next_wave_entries():
		var sp: Vector2 = start[0]
		var dirv: Vector2 = start[1]
		var vis := Vector2(clamp(sp.x, 30, 1250), clamp(sp.y, 90, 700))
		var pulse2 := 0.55 + 0.45 * sin(t * 6.0)
		draw_circle(vis, 22, Color(0.75, 0.1, 0.1, 0.75 * pulse2))
		draw_arc(vis, 22, 0, TAU, 24, Color(1, 0.8, 0.8, pulse2), 2.0, true)
		_arrow(vis, dirv, Color(1, 1, 1, pulse2))
	# plataformas
	for i in lv.pads.size():
		var pad: Dictionary = lv.pads[i]
		var c: Vector2 = pad["pos"]
		if pad["tower"] != null:
			continue
		draw_circle(c + Vector2(0, 4), 26, Color(0, 0, 0, 0.28))
		if pad["sealed"] > 0:
			draw_circle(c, 26, Color("#3a2a50"))
			draw_circle(c, 21, Color("#4a3560"))
			for k in 6:
				var a := TAU * k / 6.0 + t * 0.5
				draw_circle(c + Vector2.from_angle(a) * 17, 2.2, Color("#d58cff", 0.5 + 0.4 * sin(t * 3 + k)))
			Art.lock(self, c + Vector2(0, -2), 0.85)
			_label(c + Vector2(0, 40), "Oleada %d" % pad["sealed"], 13, Color("#e9c8ff"))
			continue
		Art.disc(self, c, 26, Color("#6f675b"))
		draw_circle(c, 22, Color("#8d877c"))
		draw_circle(c + Vector2(-3, -3), 17, Color("#9a9488"))
		for k in 4:
			var a3 := TAU * k / 4.0 + PI / 4
			draw_line(c + Vector2.from_angle(a3) * 10, c + Vector2.from_angle(a3) * 19, Color("#6f675b"), 2)
		if pad["obstacle"] != null:
			var o: Dictionary = pad["obstacle"]
			if o["type"] == "tree":
				draw_rect(Rect2(c + Vector2(-4, -2), Vector2(8, 16)), Color("#5a3d22"))
				Art.disc(self, c + Vector2(-9, -6), 12, Color("#2f6b35"), true, 1.2)
				Art.disc(self, c + Vector2(9, -6), 12, Color("#2f6b35"), true, 1.2)
				Art.disc(self, c + Vector2(0, -16), 14, Color("#3d8a44"), true, 1.2)
			else:
				Art.poly(self, PackedVector2Array([c + Vector2(-21, 12), c + Vector2(-17, -8), c + Vector2(-3, -19), c + Vector2(14, -13), c + Vector2(21, 10)]), Color("#6b6e75"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -4), c + Vector2(-2, -14), c + Vector2(10, -9), c + Vector2(2, 0)]), Color("#8e9299"))
			_price(c + Vector2(0, 38), int(o["cost"]))
		elif lv.gold >= lv.cheapest_tower() and lv.casting < 0:
			draw_arc(c, 24, t * 1.5, t * 1.5 + PI * 0.5, 10, Color(1, 1, 1, 0.25), 2.0, true)
	# cofres
	for ch in lv.chests:
		var cp: Vector2 = ch["pos"]
		draw_circle(cp + Vector2(0, 12), 18, Color(0, 0, 0, 0.22))
		if ch["opened"]:
			Art.poly(self, PackedVector2Array([cp + Vector2(-16, -4), cp + Vector2(16, -4), cp + Vector2(16, 14), cp + Vector2(-16, 14)]), Color("#5a3d22"))
			Art.poly(self, PackedVector2Array([cp + Vector2(-16, -4), cp + Vector2(-14, -20), cp + Vector2(14, -20), cp + Vector2(16, -4)]), Color("#7a5230"))
		else:
			var bob := sin(t * 3.0) * 2.0
			Art.power_icon(self, "treasure", cp + Vector2(0, bob), 18, t)
			var sp2 := cp + Vector2(14, -18) + Vector2(sin(t * 2), cos(t * 3)) * 3
			draw_line(sp2 + Vector2(-4, 0), sp2 + Vector2(4, 0), Color(1, 1, 0.8, 0.9), 2)
			draw_line(sp2 + Vector2(0, -4), sp2 + Vector2(0, 4), Color(1, 1, 0.8, 0.9), 2)
	# altares
	for al in lv.altars:
		var ap: Vector2 = al["pos"]
		if al["active"]:
			draw_circle(ap, lv.ALTAR_RADIUS, Color("#ff9cf3", 0.05))
			draw_arc(ap, lv.ALTAR_RADIUS, t * 0.3, t * 0.3 + TAU, 64, Color("#ff9cf3", 0.35), 2.0, true)
		Art.poly(self, PackedVector2Array([ap + Vector2(-18, 18), ap + Vector2(18, 18), ap + Vector2(14, 6), ap + Vector2(-14, 6)]), Color("#6f675b"))
		Art.poly(self, PackedVector2Array([ap + Vector2(-10, 6), ap + Vector2(10, 6), ap + Vector2(10, -8), ap + Vector2(-10, -8)]), Color("#8d877c"))
		var crystal := Color("#ff9cf3") if al["active"] else Color("#8a7f95")
		var fl := sin(t * 3.0) * 3.0 if al["active"] else 0.0
		if al["active"]:
			draw_circle(ap + Vector2(0, -20 + fl), 16, Color(1, 0.6, 0.95, 0.25))
		Art.poly(self, PackedVector2Array([ap + Vector2(0, -34 + fl), ap + Vector2(9, -20 + fl), ap + Vector2(0, -8 + fl), ap + Vector2(-9, -20 + fl)]), crystal)
		if not al["active"]:
			_price(ap + Vector2(0, 36), int(al["cost"]))
	# barriles
	for br in lv.barrels:
		var bp: Vector2 = br["pos"]
		if br["cd"] > 0.0:
			draw_arc(bp, 14, -PI / 2, -PI / 2 + TAU * (1.0 - br["cd"] / lv.BARREL_CD), 24, Color(1, 1, 1, 0.5), 3.0, true)
			draw_circle(bp, 6, Color(0, 0, 0, 0.3))
			continue
		draw_circle(bp + Vector2(0, 10), 13, Color(0, 0, 0, 0.25))
		Art.poly(self, PackedVector2Array([bp + Vector2(-11, -14), bp + Vector2(11, -14), bp + Vector2(13, 0), bp + Vector2(11, 14), bp + Vector2(-11, 14), bp + Vector2(-13, 0)]), Color("#a8402f"))
		draw_line(bp + Vector2(-12, -6), bp + Vector2(12, -6), Color("#3a2a1a"), 2.5)
		draw_line(bp + Vector2(-12, 7), bp + Vector2(12, 7), Color("#3a2a1a"), 2.5)
		Art.skull(self, bp + Vector2(0, 0), 4)
	# resaltado
	if lv.popup == null and lv.overlay_ui == null and lv.casting < 0:
		var h: Dictionary = lv.hover_target
		if not h.is_empty():
			draw_arc(h["pos"], h.get("r", 30), 0, TAU, 40, Color(1, 1, 1, 0.75), 2.5, true)


func _arrow(p: Vector2, dirv: Vector2, col: Color) -> void:
	var n := dirv.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + dirv * 12, p - dirv * 7 + n * 10, p - dirv * 2, p - dirv * 7 - n * 10]), col)


func _barricade(p: Vector2, warning: bool) -> void:
	var wood := Color("#7a5230")
	for k in [-1.0, 1.0]:
		draw_line(p + Vector2(-20, -10 * k), p + Vector2(20, 10 * k), Art.OUT, 7)
		draw_line(p + Vector2(-20, -10 * k), p + Vector2(20, 10 * k), wood, 5)
	draw_circle(p + Vector2(-14, 8), 7, Color("#8a857c"))
	draw_circle(p + Vector2(12, 10), 8, Color("#77716a"))
	if warning:
		draw_circle(p + Vector2(0, -2), 10, Color(1, 0.3, 0.2, 0.8))
		_label(p + Vector2(0, 5), "!", 18, Color.WHITE)


func _price(p: Vector2, cost: int) -> void:
	Art.coin(self, p + Vector2(-14, -5), 7)
	_label(p + Vector2(8, 0), str(cost), 15, Color("#ffd34e"))


func _label(pos: Vector2, s: String, size: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, pos + Vector2(-80, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 160, size, 4, Color(0, 0, 0, 0.85 * col.a))
	draw_string(font, pos + Vector2(-80, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 160, size, col)


# ===================================================================== capa superior
func _draw_top() -> void:
	var lv = level
	for tw in lv.towers_node.get_children():
		(tw as Tower).draw_beam(self)
	if fmod(t, 1.0) < 0.7:
		for tw in lv.towers_node.get_children():
			var tt := tw as Tower
			if tt.isolated():
				draw_circle(tt.position + Vector2(18, -22), 9, Color(0.9, 0.3, 0.2, 0.9))
				_label(tt.position + Vector2(18, -16), "!", 16, Color.WHITE)
	# alcance de la torre seleccionada o de la que se va a construir
	var rp: Dictionary = lv.range_preview
	if not rp.is_empty():
		var r: float = rp["r"]
		draw_circle(rp["pos"], r, Color(1, 1, 1, 0.08))
		draw_arc(rp["pos"], r, 0, TAU, 72, Color(1, 1, 1, 0.55), 2.0, true)
		if rp.has("min"):
			draw_arc(rp["pos"], rp["min"], 0, TAU, 40, Color(1, 0.4, 0.4, 0.55), 2.0, true)
		if rp.has("rally"):
			var rally: Vector2 = rp["rally"]
			draw_line(rp["pos"], rally, Color(1, 1, 1, 0.3), 2)
			Art.ui_icon(self, "flag", rally + Vector2(0, -12), 10)
	# lanzamiento de poder
	if lv.casting >= 0:
		var pid: String = lv.powers[lv.casting]["id"]
		var mp: Vector2 = lv.get_global_mouse_position()
		var rr: float = Data.POWERS[pid]["radius"]
		var col := Color(1, 0.6, 0.3) if pid == "meteor" else (Color(0.6, 0.9, 1) if pid == "freeze" else Color(1, 0.95, 0.7))
		draw_circle(mp, rr, Color(col, 0.15))
		draw_arc(mp, rr, t * 2.0, t * 2.0 + TAU, 64, Color(col, 0.85), 3.0, true)
		Art.power_icon(self, pid, mp, 16, t)
	# clima
	var theme: String = lv.L["theme"]
	for w in weather:
		var base: Vector2 = w[0]
		match theme:
			"snow":
				var p := Vector2(fposmod(base.x + sin(t * 0.8 + w[1]) * 30 + t * 20 * w[2], 1280), fposmod(base.y + t * 40 * w[2], 720))
				draw_circle(p, 1.6 * w[2] + 0.5, Color(1, 1, 1, 0.8))
			"swamp", "forest":
				var p2 := base + Vector2(sin(t * 0.5 * w[2] + w[1]) * 40, cos(t * 0.4 * w[2] + w[1]) * 30)
				var a := 0.3 + 0.5 * absf(sin(t * 2.0 * w[2] + w[1]))
				draw_circle(p2, 5, Color(0.8, 1, 0.4, a * 0.25))
				draw_circle(p2, 1.8, Color(0.9, 1, 0.5, a))
			"canyon":
				var p3 := Vector2(fposmod(base.x + t * 90 * w[2], 1280), base.y + sin(t + w[1]) * 10)
				draw_line(p3, p3 + Vector2(10 * w[2], 0), Color(1, 0.9, 0.7, 0.25), 1.5)
			"castle":
				var p4 := Vector2(fposmod(base.x + sin(t + w[1]) * 20, 1280), fposmod(base.y - t * 30 * w[2], 720))
				draw_circle(p4, 1.6, Color(1, 0.55, 0.2, 0.7))
			"grass", "river", "ruins":
				if int(w[1] * 10) % 3 == 0:
					var p5 := Vector2(fposmod(base.x + t * 25 * w[2], 1280), fposmod(base.y + t * 12 * w[2] + sin(t * 2 + w[1]) * 10, 720))
					draw_colored_polygon(PackedVector2Array([p5, p5 + Vector2(4, 2).rotated(t * 2 + w[1]), p5 + Vector2(1, 5).rotated(t * 2 + w[1])]), Color(1, 0.95, 0.8, 0.45))
