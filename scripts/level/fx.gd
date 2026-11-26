class_name Fx
extends Node2D
## Efectos visuales de corta duración.

var kind := ""
var life := 0.4
var max_life := 0.4
var color := Color.WHITE
var radius := 20.0
var points := PackedVector2Array()
var parts: Array = []
var text := ""
var big := false


static func _make(k: String, pos: Vector2, l: float) -> Fx:
	var f := Fx.new()
	f.kind = k
	f.position = pos
	f.life = l
	f.max_life = l
	return f


static func ring(pos: Vector2, r: float, col: Color, l := 0.35) -> Fx:
	var f := _make("ring", pos, l)
	f.radius = r
	f.color = col
	return f


static func burst(pos: Vector2, col: Color, n: int) -> Fx:
	var f := _make("burst", pos, 0.35)
	f.color = col
	for i in n:
		f.parts.append([Vector2.from_angle(randf() * TAU) * randf_range(40, 120), randf_range(1.5, 3.5)])
	return f


static func explosion(pos: Vector2, r: float, is_big := false) -> Fx:
	var f := _make("explosion", pos, 0.7 if is_big else 0.5)
	f.radius = r
	f.big = is_big
	for i in (16 if is_big else 10):
		f.parts.append([Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0), randf_range(0.5, 1.0)])
	return f


static func lightning(pts: PackedVector2Array, col: Color, l := 0.2, wid := 4.0) -> Fx:
	var f := _make("bolt", Vector2.ZERO, l)
	f.color = col
	f.radius = wid
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		out.append(a)
		var n := (b - a).orthogonal().normalized()
		var segs: int = max(2, int(a.distance_to(b) / 18.0))
		for k in range(1, segs):
			out.append(a.lerp(b, float(k) / segs) + n * randf_range(-9, 9))
	out.append(pts[pts.size() - 1])
	f.points = out
	return f


static func float_text(pos: Vector2, txt: String, col: Color, size := 20) -> Fx:
	var f := _make("text", pos, 1.0)
	f.text = txt
	f.color = col
	f.radius = size
	return f


static func gust(pos: Vector2, r: float) -> Fx:
	var f := _make("gust", pos, 0.5)
	f.radius = r
	return f


static func smite(pos: Vector2) -> Fx:
	var f := _make("smite", pos, 0.6)
	return f


static func meteor(pos: Vector2, r: float, delay: float) -> Fx:
	var f := _make("meteor", pos, delay + 0.7)
	f.radius = r
	f.parts = [delay]
	return f


static func area(pos: Vector2, r: float, col: Color, l: float) -> Fx:
	var f := _make("area", pos, l)
	f.radius = r
	f.color = col
	return f


static func rain_arrow(pos: Vector2) -> Fx:
	return _make("rain_arrow", pos, 0.25)


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if kind == "text":
		position.y -= 38 * delta
	queue_redraw()


func _draw() -> void:
	var k := life / max_life
	var e := 1.0 - k
	match kind:
		"ring":
			var r := radius * (0.4 + e * 0.6)
			draw_circle(Vector2.ZERO, r, Color(color, 0.22 * k))
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(color, k), 3.0, true)
		"burst":
			for p in parts:
				var v: Vector2 = p[0]
				draw_circle(v * e * 0.35, p[1] * k + 0.5, Color(color, k))
		"explosion":
			var r2 := radius * (0.3 + 0.7 * sqrt(e))
			draw_circle(Vector2.ZERO, r2, Color(1, 0.55, 0.15, 0.35 * k))
			draw_circle(Vector2.ZERO, r2 * 0.6 * k + 2, Color(1, 0.9, 0.5, 0.8 * k))
			for p in parts:
				var dir: Vector2 = p[0]
				var pp := dir * radius * (0.2 + e * 0.9)
				draw_circle(pp + Vector2(0, -e * 20), (8.0 if big else 5.0) * p[1] * (0.5 + e), Color(0.25, 0.22, 0.2, 0.55 * k))
				draw_circle(pp * 0.7, 3.0 * p[1] * k, Color(1, 0.7, 0.2, k))
			draw_arc(Vector2.ZERO, r2, 0, TAU, 32, Color(1, 0.85, 0.5, 0.6 * k), 2.0, true)
		"bolt":
			draw_polyline(points, Color(color, k * 0.5), radius * 2.0, true)
			draw_polyline(points, Color(color, k), radius, true)
			draw_polyline(points, Color(1, 1, 1, k), radius * 0.35, true)
		"text":
			var font := ThemeDB.fallback_font
			var fs := int(radius)
			draw_string_outline(font, Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, fs, 5, Color(0, 0, 0, min(1.0, k * 2)))
			draw_string(font, Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, fs, Color(color, min(1.0, k * 2)))
		"gust":
			for i in 3:
				var r3 := radius * (0.3 + e * 0.9) - i * 10
				if r3 > 0:
					draw_arc(Vector2.ZERO, r3, e * 4.0 + i, e * 4.0 + i + PI * 1.3, 24, Color(0.75, 1, 0.9, 0.7 * k), 3.0, true)
		"smite":
			var w := 26.0 * k
			draw_rect(Rect2(-w / 2, -720, w, 720), Color(1, 1, 0.75, 0.55 * k))
			draw_rect(Rect2(-w / 4, -720, w / 2, 720), Color(1, 1, 1, 0.9 * k))
			draw_circle(Vector2.ZERO, 40 * e + 10, Color(1, 1, 0.7, 0.5 * k))
		"meteor":
			var delay: float = parts[0]
			var elapsed := max_life - life
			if elapsed < delay:
				var q := elapsed / delay
				var from := Vector2(-260, -520)
				var p2 := from.lerp(Vector2.ZERO, q)
				draw_circle(Vector2.ZERO, radius, Color(1, 0.3, 0.1, 0.15 + 0.15 * q))
				draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(1, 0.4, 0.1, 0.6), 2.0, true)
				for i in 6:
					draw_circle(p2 - Vector2(-260, -520).normalized() * i * 14 * -1, 22 - i * 3, Color(1, 0.5 + i * 0.07, 0.1, 0.7 - i * 0.1))
				draw_circle(p2, 18, Color("#6a2a14"))
				draw_circle(p2 + Vector2(-5, -5), 7, Color("#a84a24"))
			else:
				var q2 := (elapsed - delay) / (max_life - delay)
				draw_circle(Vector2.ZERO, radius * (0.5 + q2), Color(1, 0.5, 0.1, 0.5 * (1.0 - q2)))
				draw_circle(Vector2.ZERO, radius * 0.6 * (1.0 - q2), Color(1, 0.9, 0.5, 0.9 * (1.0 - q2)))
		"area":
			draw_circle(Vector2.ZERO, radius, Color(color, 0.18 * min(1.0, k * 3)))
			draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(color, 0.6 * min(1.0, k * 3)), 2.5, true)
		"rain_arrow":
			var y := -120.0 * k
			draw_line(Vector2(-6, y - 18), Vector2(0, y), Color("#5a3d22"), 2)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, y - 4), Vector2(2, y - 4), Vector2(1, y + 3)]), Color("#ddd"))
			if k < 0.25:
				draw_circle(Vector2.ZERO, 6 * (1.0 - k * 4), Color(0.8, 0.7, 0.5, 0.6))
