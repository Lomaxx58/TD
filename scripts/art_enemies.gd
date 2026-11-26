class_name EnemyArt
## Dibujo detallado y animado de los enemigos. c = punto en el suelo.

const OUT := Color(0.07, 0.05, 0.04, 0.95)


static func _p(ci: CanvasItem, pts: Array, c: Vector2, s: float, col: Color, flip: float = 1.0, ow := 1.5) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p.x * flip, p.y) * s)
	ci.draw_colored_polygon(out, col)
	out.append(out[0])
	ci.draw_polyline(out, OUT, ow, true)


static func _o(ci: CanvasItem, c: Vector2, r: float, col: Color, ow := 1.5) -> void:
	ci.draw_circle(c, r + ow * 0.6, OUT)
	ci.draw_circle(c, r, col)


static func _rot(ci: CanvasItem, pts: Array, c: Vector2, s: float, ang: float, col: Color, ow := 1.5) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p as Vector2).rotated(ang) * s)
	ci.draw_colored_polygon(out, col)
	out.append(out[0])
	ci.draw_polyline(out, OUT, ow, true)


static func _legs(ci: CanvasItem, c: Vector2, s: float, t: float, col: Color, spread := 4.0, leg_len := 7.0, speed := 10.0) -> void:
	var sw := sin(t * speed) * 3.0
	for k in [-1.0, 1.0]:
		var hip := c + Vector2(spread * k * 0.6, -leg_len) * s
		var foot := c + Vector2(spread * k * 0.6 + sw * k, 0) * s
		ci.draw_line(hip, foot, OUT, 4.2 * s)
		ci.draw_line(hip, foot, col, 2.8 * s)


static func _eyes(ci: CanvasItem, c: Vector2, s: float, flip: float, col: Color, gap := 3.0, size := 1.6) -> void:
	for k in [-1.0, 1.0]:
		var p := c + Vector2((k * gap + flip * 1.5) * s, 0)
		ci.draw_circle(p, size * s, col)
		ci.draw_circle(p + Vector2(flip * 0.5, 0) * s, size * 0.45 * s, Color.BLACK)


static func draw(ci: CanvasItem, id: String, c: Vector2, t: float, dir: Vector2, flash: float = 0.0, s: float = 1.0, status := {}) -> void:
	var flip := 1.0 if dir.x >= 0 else -1.0
	var bob: float = absf(sin(t * 10.0)) * 1.2 * s
	match id:
		"goblin":
			ci.draw_circle(c + Vector2(0, 1), 9 * s, Color(0, 0, 0, 0.25))
			_legs(ci, c, s, t, Color("#3d2a1a"), 5, 7, 12)
			var body := c + Vector2(0, -12 * s - bob)
			_p(ci, [Vector2(-6, -5), Vector2(6, -5), Vector2(7, 6), Vector2(-7, 6)], body, s, Color("#7a5230"), flip)
			ci.draw_line(body + Vector2(-6, 1) * s, body + Vector2(6, 1) * s, Color("#3d2a1a"), 1.5 * s)
			var head := body + Vector2(flip * 1, -10) * s
			_p(ci, [Vector2(-5, -1), Vector2(-14, -6), Vector2(-5, -4)], head, s, Color("#5e9e3c"), 1.0)
			_p(ci, [Vector2(5, -1), Vector2(14, -6), Vector2(5, -4)], head, s, Color("#5e9e3c"), 1.0)
			_o(ci, head, 6.5 * s, Color("#6ab04c"))
			ci.draw_circle(head + Vector2(-2, -2) * s, 2.5 * s, Color("#8fd06a"))
			_eyes(ci, head + Vector2(0, -1) * s, s, flip, Color("#ffe14d"), 2.5, 1.5)
			ci.draw_line(head + Vector2(-2 + flip, 3) * s, head + Vector2(2 + flip, 3) * s, OUT, 1.0)
			var hand := body + Vector2(flip * 8, 2) * s
			ci.draw_line(hand, hand + Vector2(flip * 7, -6) * s, Color("#c8c8c8"), 2 * s)
			ci.draw_circle(hand, 2 * s, Color("#6ab04c"))
		"wolf":
			ci.draw_circle(c + Vector2(0, 1), 13 * s, Color(0, 0, 0, 0.22))
			var run := t * 15.0
			var body := c + Vector2(0, -12 * s - absf(sin(run)) * 2.0 * s)
			for i in 4:
				var lx := (-9.0 + (i % 2) * 4.0) if i < 2 else (6.0 + (i % 2) * 4.0)
				var sw := sin(run + i * 1.7) * 4.0
				var hip := body + Vector2(lx * flip, 4) * s
				var foot := c + Vector2((lx + sw) * flip, 0) * s
				ci.draw_line(hip, foot, OUT, 4.2 * s)
				ci.draw_line(hip, foot, Color("#6b7680") if i % 2 == 0 else Color("#8e99a4"), 2.8 * s)
			var wag := sin(t * 8.0) * 3.0
			_p(ci, [Vector2(-11, -3), Vector2(-22, -10 + wag), Vector2(-24, -4 + wag), Vector2(-12, 2)], body, s, Color("#7c8792"), flip)
			_p(ci, [Vector2(-13, -2), Vector2(-7, -8), Vector2(6, -8), Vector2(12, -3), Vector2(10, 6), Vector2(-11, 6)], body, s, Color("#a4b0be"), flip, 1.8)
			_p(ci, [Vector2(-10, -6), Vector2(-4, -9), Vector2(6, -9), Vector2(10, -5), Vector2(-2, -4)], body, s, Color("#6b7680"), flip, 1.0)
			ci.draw_line(body + Vector2(-8 * flip, 4) * s, body + Vector2(6 * flip, 4) * s, Color("#d5dde5"), 2 * s)
			var head := body + Vector2(13 * flip, -7) * s
			_p(ci, [Vector2(-1, -3), Vector2(4, -10), Vector2(6, -3)], head, s, Color("#6b7680"), flip, 1.2)
			_p(ci, [Vector2(-6, -3), Vector2(-3, -10), Vector2(0, -3)], head, s, Color("#7c8792"), flip, 1.2)
			_p(ci, [Vector2(-6, -4), Vector2(4, -6), Vector2(13, -1), Vector2(13, 3), Vector2(3, 5), Vector2(-6, 3)], head, s, Color("#b5c0cc"), flip, 1.6)
			ci.draw_circle(head + Vector2(13 * flip, 0) * s, 1.8 * s, OUT)
			ci.draw_circle(head + Vector2(3 * flip, -2) * s, 1.6 * s, Color("#ff3b3b"))
			ci.draw_line(head + Vector2(7 * flip, 3) * s, head + Vector2(12 * flip, 2.5) * s, Color.WHITE, 1.0)
		"orc":
			ci.draw_circle(c + Vector2(0, 1), 13 * s, Color(0, 0, 0, 0.25))
			_legs(ci, c, s, t, Color("#3a3226"), 7, 8, 8)
			var body := c + Vector2(0, -17 * s - bob)
			_p(ci, [Vector2(-11, -8), Vector2(11, -8), Vector2(12, 8), Vector2(-12, 8)], body, s, Color("#2d6a4f"), flip)
			_p(ci, [Vector2(-11, -1), Vector2(11, -1), Vector2(11, 8), Vector2(-11, 8)], body, s, Color("#5a4632"), flip)
			ci.draw_line(body + Vector2(-11, 3) * s, body + Vector2(11, 3) * s, Color("#8a7a5a"), 2 * s)
			for k in [-1.0, 1.0]:
				_o(ci, body + Vector2(12 * k, -7) * s, 5 * s, Color("#6b6b70"))
				ci.draw_circle(body + Vector2(12 * k, -9) * s, 1.3 * s, Color("#c8c8c8"))
			var head := body + Vector2(flip * 2, -13) * s
			_o(ci, head, 8.5 * s, Color("#3f8a5f"))
			ci.draw_rect(Rect2(head + Vector2(-7, -6) * s, Vector2(14, 3) * s), Color("#2a4a38"))
			_eyes(ci, head + Vector2(0, -2) * s, s, flip, Color("#ff6a3d"), 3, 1.6)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(0, 0), Vector2(1.5, -5), Vector2(3, 0)], head + Vector2((k * 4 - 1.5), 5) * s, s, Color("#f6ead0"), 1.0, 1.0)
			var axe := body + Vector2(flip * 14, -2) * s
			ci.draw_line(axe + Vector2(0, 10) * s, axe + Vector2(0, -12) * s, Color("#5a3d22"), 3 * s)
			_p(ci, [Vector2(0, -12), Vector2(8, -16), Vector2(9, -5), Vector2(0, -7)], axe, s, Color("#b8c0c8"), flip)
		"knight":
			ci.draw_circle(c + Vector2(0, 1), 11 * s, Color(0, 0, 0, 0.25))
			_legs(ci, c, s, t, Color("#3a4250"), 6, 8, 9)
			var body := c + Vector2(0, -16 * s - bob * 0.6)
			_p(ci, [Vector2(-8, -7), Vector2(8, -7), Vector2(9, 8), Vector2(-9, 8)], body, s, Color("#5a6577"), flip)
			_p(ci, [Vector2(-8, -7), Vector2(8, -7), Vector2(6, 2), Vector2(-6, 2)], body, s, Color("#7f8fa6"), flip)
			ci.draw_line(body + Vector2(0, -7) * s, body + Vector2(0, 8) * s, Color("#8e1f2f"), 3 * s)
			var head := body + Vector2(0, -12) * s
			_o(ci, head, 7.5 * s, Color("#8a97ab"))
			ci.draw_rect(Rect2(head + Vector2(-6, -1) * s, Vector2(12, 2.5) * s), Color("#111418"))
			ci.draw_circle(head + Vector2(flip * 2, 0) * s, 1.2 * s, Color("#ff3030"))
			var plume_w := sin(t * 6.0) * 1.5
			_p(ci, [Vector2(0, -7), Vector2(-flip * 9, -12 + plume_w), Vector2(-flip * 7, -6), Vector2(0, -4)], head, s, Color("#c0392b"), 1.0, 1.0)
			var sh := body + Vector2(-flip * 10, 1) * s
			_p(ci, [Vector2(-5, -7), Vector2(5, -7), Vector2(5, 3), Vector2(0, 9), Vector2(-5, 3)], sh, s, Color("#2c3e66"), 1.0)
			ci.draw_line(sh + Vector2(0, -6) * s, sh + Vector2(0, 7) * s, Color("#c99a3c"), 1.5 * s)
			var sw := body + Vector2(flip * 10, 0) * s
			ci.draw_line(sw, sw + Vector2(flip * 4, -16) * s, Color("#dfe6ee"), 2.5 * s)
			ci.draw_line(sw + Vector2(-3, 0) * s, sw + Vector2(3, 0) * s, Color("#c99a3c"), 2 * s)
		"bat":
			var fly := c + Vector2(0, -26 * s + sin(t * 5.0) * 3 * s)
			ci.draw_circle(c, 8 * s, Color(0, 0, 0, 0.18))
			var flap := sin(t * 18.0)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(3, -2), Vector2(14, -9 - flap * 7), Vector2(20, -2 - flap * 6), Vector2(16, 2), Vector2(12, 0), Vector2(9, 4), Vector2(4, 3)], fly, s, Color("#5b2c82"), k)
			_o(ci, fly, 6.5 * s, Color("#8e44ad"))
			_p(ci, [Vector2(-4, -4), Vector2(-5, -11), Vector2(-1, -6)], fly, s, Color("#8e44ad"), 1.0, 1.0)
			_p(ci, [Vector2(4, -4), Vector2(5, -11), Vector2(1, -6)], fly, s, Color("#8e44ad"), 1.0, 1.0)
			_eyes(ci, fly + Vector2(0, -1) * s, s, 0.0, Color("#ffe14d"), 2.4, 1.4)
			ci.draw_line(fly + Vector2(-1.5, 3) * s, fly + Vector2(-1, 5) * s, Color.WHITE, 1)
			ci.draw_line(fly + Vector2(1.5, 3) * s, fly + Vector2(1, 5) * s, Color.WHITE, 1)
		"shaman":
			ci.draw_circle(c + Vector2(0, 1), 11 * s, Color(0, 0, 0, 0.25))
			var sway := sin(t * 5.0) * 1.5
			var body := c + Vector2(0, -13 * s - bob * 0.5)
			_p(ci, [Vector2(-6, -9), Vector2(6, -9), Vector2(10 + sway, 12), Vector2(-10 + sway, 12)], body, s, Color("#5b3a6e"), flip)
			_p(ci, [Vector2(-3, -9), Vector2(3, -9), Vector2(4, 12), Vector2(-4, 12)], body, s, Color("#3f8a5f"), flip, 1.0)
			var head := body + Vector2(0, -13) * s
			for i in 5:
				var a := -PI / 2 + (i - 2) * 0.35
				ci.draw_line(head, head + Vector2.from_angle(a) * 13 * s, [Color("#e23b4e"), Color("#ffd34e"), Color("#4fd1c5")][i % 3], 2.5 * s)
			_o(ci, head, 6.5 * s, Color("#d9c49a"))
			ci.draw_rect(Rect2(head + Vector2(-5, -2) * s, Vector2(10, 2) * s), Color("#3f8a5f"))
			_eyes(ci, head + Vector2(0, -1) * s, s, flip, Color("#7dff9a"), 2.5, 1.3)
			var staff := body + Vector2(flip * 11, 0) * s
			ci.draw_line(staff + Vector2(0, 12) * s, staff + Vector2(0, -20) * s, Color("#6b4a2b"), 2.5 * s)
			var glow := 0.6 + 0.4 * sin(t * 4.0)
			ci.draw_circle(staff + Vector2(0, -22) * s, 7 * s, Color(0.4, 1, 0.5, 0.25 * glow))
			_o(ci, staff + Vector2(0, -22) * s, 3.5 * s, Color("#7dff9a"), 1.0)
		"spider", "spiderling":
			var big := id == "spider"
			var ss := s * (1.0 if big else 0.55)
			var ang2 := dir.angle()
			ci.draw_set_transform(c, ang2, Vector2.ONE)
			ci.draw_circle(Vector2(0, 2), 13 * ss, Color(0, 0, 0, 0.22))
			for i in 4:
				for k in [-1.0, 1.0]:
					var base := Vector2(-2 + i * 3.5, 0) * ss
					var ph := t * 18.0 + i * 1.3 + (0.0 if k > 0 else PI)
					var knee := base + Vector2(-2 + i * 2 + sin(ph) * 2, 9 * k) * ss
					var foot := knee + Vector2(-3 + i * 3, 6 * k) * ss
					ci.draw_polyline(PackedVector2Array([base, knee, foot]), Color("#1e1a24"), 2.2 * ss)
			_rot(ci, [Vector2(-18, 0), Vector2(-13, -9), Vector2(-4, -9), Vector2(1, 0), Vector2(-4, 9), Vector2(-13, 9)], Vector2.ZERO, ss, 0.0, Color("#3b2f4a"))
			if big:
				_rot(ci, [Vector2(-14, 0), Vector2(-10, -4), Vector2(-6, 0), Vector2(-10, 4)], Vector2.ZERO, ss, 0.0, Color("#c0392b"), 1.0)
			_o(ci, Vector2(6, 0) * ss, 6 * ss, Color("#4a3d5a"))
			for k in [-1.0, 1.0]:
				ci.draw_circle(Vector2(9, 2 * k) * ss, 1.3 * ss, Color("#ff3030"))
				ci.draw_circle(Vector2(8, 4 * k) * ss, 0.9 * ss, Color("#ff3030"))
			ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"golem":
			ci.draw_circle(c + Vector2(0, 2), 19 * s, Color(0, 0, 0, 0.3))
			var step := sin(t * 6.0)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(-4, -12), Vector2(4, -12), Vector2(5, 0), Vector2(-5, 0)], c + Vector2(k * 8 + step * k * 2, 0) * s, s, Color("#6e6a64"), 1.0)
			var body := c + Vector2(0, -26 * s - abs(step) * 1.5 * s)
			_p(ci, [Vector2(-16, -12), Vector2(-6, -17), Vector2(10, -15), Vector2(17, -4), Vector2(14, 12), Vector2(-14, 13), Vector2(-18, 0)], body, s, Color("#8a857c"), flip, 2.0)
			_p(ci, [Vector2(-6, -8), Vector2(6, -10), Vector2(9, 2), Vector2(-4, 6)], body, s, Color("#a29c90"), flip, 1.0)
			ci.draw_circle(body + Vector2(-10 * flip, -12) * s, 4 * s, Color("#4f7a3a"))
			var rune := 0.6 + 0.4 * sin(t * 3.0)
			ci.draw_line(body + Vector2(-2, -4) * s, body + Vector2(4, 4) * s, Color(0.3, 0.9, 1, rune), 2 * s)
			ci.draw_line(body + Vector2(4, -4) * s, body + Vector2(-2, 4) * s, Color(0.3, 0.9, 1, rune), 2 * s)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(-5, -6), Vector2(5, -6), Vector2(6, 12), Vector2(-6, 12)], body + Vector2(k * 21, -2 + step * k * 2) * s, s, Color("#76716a"), 1.0)
			var head := body + Vector2(flip * 2, -20) * s
			_p(ci, [Vector2(-7, -6), Vector2(7, -6), Vector2(8, 5), Vector2(-8, 5)], head, s, Color("#9a958a"), 1.0)
			ci.draw_rect(Rect2(head + Vector2(-5, -1) * s, Vector2(4, 2.5) * s), Color(0.3, 0.9, 1, rune))
			ci.draw_rect(Rect2(head + Vector2(1, -1) * s, Vector2(4, 2.5) * s), Color(0.3, 0.9, 1, rune))
		"troll":
			ci.draw_circle(c + Vector2(0, 2), 24 * s, Color(0, 0, 0, 0.3))
			_legs(ci, c, s * 1.6, t, Color("#5a4232"), 7, 8, 6)
			var body := c + Vector2(0, -30 * s - bob)
			_o(ci, body, 18 * s, Color("#7d6450"), 2.0)
			ci.draw_circle(body + Vector2(0, 5) * s, 11 * s, Color("#a08670"))
			_p(ci, [Vector2(-17, 4), Vector2(17, 4), Vector2(16, 12), Vector2(-16, 12)], body, s, Color("#5a3d22"), 1.0)
			var head := body + Vector2(flip * 3, -21) * s
			_o(ci, head, 10 * s, Color("#8d6e63"), 2.0)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(0, 0), Vector2(3, -10), Vector2(6, 0)], head + Vector2(k * 6 - 3, -6) * s, s, Color("#e8dcc0"), 1.0, 1.2)
			_p(ci, [Vector2(-9, -9), Vector2(-9, -17), Vector2(-4, -13), Vector2(0, -19), Vector2(4, -13), Vector2(9, -17), Vector2(9, -9)], head, s, Color("#ffd34e"), 1.0, 1.2)
			ci.draw_circle(head + Vector2(0, -14) * s, 1.8 * s, Color("#e23b4e"))
			_eyes(ci, head + Vector2(0, -1) * s, s, flip, Color("#ff1744"), 4, 2.0)
			ci.draw_line(head + Vector2(-4, 5) * s, head + Vector2(4, 5) * s, OUT, 2)
			var club := body + Vector2(flip * 20, 0) * s
			ci.draw_line(club + Vector2(0, 10) * s, club + Vector2(flip * 6, -22) * s, Color("#6b4a2b"), 7 * s)
			_o(ci, club + Vector2(flip * 6, -22) * s, 7 * s, Color("#6b4a2b"))
			for k in 3:
				ci.draw_circle(club + Vector2(flip * (2 + k * 3), -26 + k * 3) * s, 1.5 * s, Color("#c8c8c8"))
		"dragon":
			var air := c + Vector2(0, -44 * s + sin(t * 3.0) * 4 * s)
			ci.draw_circle(c, 30 * s, Color(0, 0, 0, 0.2))
			var flap2 := sin(t * 6.0)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(6, -6), Vector2(30, -34 - flap2 * 12), Vector2(52, -18 - flap2 * 10), Vector2(46, -6), Vector2(36, -8), Vector2(30, 2), Vector2(18, -2), Vector2(10, 8)], air, s, Color("#7a1f1f"), k, 2.0)
				for j in 3:
					ci.draw_line(air + Vector2(8 * k, -4) * s, air + Vector2((30 + j * 8) * k, -30 + j * 9 - flap2 * (12 - j * 2)) * s, Color("#4a0f0f"), 1.5)
			var tail := PackedVector2Array()
			for i in 8:
				tail.append(air + Vector2(-flip * (14 + i * 5), 10 + sin(t * 4 + i * 0.6) * 3) * s)
			ci.draw_polyline(tail, OUT, 7 * s)
			ci.draw_polyline(tail, Color("#b02a2a"), 5 * s)
			_p(ci, [Vector2(-2, -4), Vector2(6, -2), Vector2(2, 4)], tail[tail.size() - 1], s, Color("#ffd34e"), -flip, 1.0)
			_p(ci, [Vector2(-18, -6), Vector2(-6, -14), Vector2(14, -12), Vector2(22, 0), Vector2(14, 12), Vector2(-14, 12)], air, s, Color("#b02a2a"), flip, 2.0)
			_p(ci, [Vector2(-10, 2), Vector2(14, 0), Vector2(10, 11), Vector2(-10, 11)], air, s, Color("#e8b04a"), flip, 1.0)
			var neck := air + Vector2(flip * 18, -10) * s
			ci.draw_line(air + Vector2(flip * 10, -6) * s, neck, OUT, 10 * s)
			ci.draw_line(air + Vector2(flip * 10, -6) * s, neck, Color("#b02a2a"), 8 * s)
			var head := neck + Vector2(flip * 8, -6) * s
			_p(ci, [Vector2(-8, -6), Vector2(4, -7), Vector2(14, -2), Vector2(14, 3), Vector2(-6, 6)], head, s, Color("#c0392b"), flip, 1.5)
			for k in [-1.0, 1.0]:
				_p(ci, [Vector2(-6, -5), Vector2(-14, -14 + k * 2), Vector2(-2, -6)], head, s, Color("#e8dcc0"), flip, 1.0)
			ci.draw_circle(head + Vector2(flip * 3, -2) * s, 2 * s, Color("#ffe14d"))
			if fmod(t, 3.0) < 0.6:
				for i in 5:
					ci.draw_circle(head + Vector2(flip * (18 + i * 6), 2 + sin(t * 30 + i) * 2) * s, (5 - i * 0.6) * s, Color(1, 0.5 + i * 0.08, 0.1, 0.8 - i * 0.12))
