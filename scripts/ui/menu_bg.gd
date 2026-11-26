class_name MenuBackground
extends Control
## Fondo animado de los menús: atardecer, montañas, castillo y una pequeña batalla en el camino.

var t := 0.0
var marchers: Array = []
var arrows: Array = []
var motes: Array = []
var battle := true
var rng := RandomNumberGenerator.new()
const KINDS := ["goblin", "wolf", "orc", "knight", "goblin", "shaman", "bat"]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.seed = 5
	for i in 7:
		marchers.append({"x": -60.0 - i * 150.0, "kind": KINDS[i % KINDS.size()], "hp": 1.0, "dead": 0.0})
	for i in 40:
		motes.append([Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf() * TAU, rng.randf_range(0.5, 1.5)])


func _process(delta: float) -> void:
	t += delta
	if battle:
		for m in marchers:
			if m["dead"] > 0.0:
				m["dead"] += delta
				if m["dead"] > 0.8:
					m["dead"] = 0.0
					m["hp"] = 1.0
					m["x"] = -80.0
					m["kind"] = KINDS[rng.randi_range(0, KINDS.size() - 1)]
				continue
			m["x"] += delta * (70.0 if m["kind"] == "wolf" else 42.0)
			if m["x"] > 1340:
				m["x"] = -80.0
		# las torres disparan
		if fmod(t, 0.9) < delta:
			for tx in [520.0, 860.0]:
				var best = null
				for m in marchers:
					if m["dead"] == 0.0 and abs(m["x"] - tx) < 260:
						best = m
						break
				if best:
					arrows.append({"from": Vector2(tx, 560), "m": best, "k": 0.0})
		for a in arrows:
			a["k"] += delta * 1.8
			if a["k"] >= 1.0 and a["m"]["dead"] == 0.0:
				a["m"]["hp"] -= 0.34
				if a["m"]["hp"] <= 0.0:
					a["m"]["dead"] = 0.01
		arrows = arrows.filter(func(a): return a["k"] < 1.0)
	queue_redraw()


func _draw() -> void:
	var w := 1280.0
	var h := 720.0
	var steps := 90
	for i in steps:
		var k := i / float(steps - 1)
		var col := Color("#141d3a").lerp(Color("#5b3a6a"), clamp(k * 1.6, 0, 1)).lerp(Color("#f0a35e"), clamp((k - 0.55) * 2.2, 0, 1))
		draw_rect(Rect2(0, h * 0.75 * k, w, h * 0.75 / steps + 1), col)
	for i in 60:
		var sp := Vector2(fmod(i * 197.3, w), fmod(i * 83.7, 260))
		draw_circle(sp, 1.0 + (i % 3) * 0.4, Color(1, 1, 1, (0.3 + 0.3 * sin(t * 2 + i)) * (1.0 - sp.y / 300.0)))
	draw_circle(Vector2(1000, 400), 120, Color("#ffcf8a", 0.15))
	draw_circle(Vector2(1000, 400), 75, Color("#ffd8a0", 0.9))
	for i in 4:
		var x := fmod(t * (10 + i * 4) + i * 380, w + 400) - 200
		var y := 120 + i * 50
		for j in 4:
			draw_circle(Vector2(x + j * 34, y - (8 if j % 2 == 1 else 0)), 26 - j * 2, Color(1, 0.85, 0.8, 0.10))
	_mountains(Color("#3b2f5a"), 430, 120, 0.006, 1.0)
	_mountains(Color("#2e3b4e"), 480, 80, 0.009, 3.0)
	_hill(Color("#2c4a30"), 545, 30, 0.004, 0.0)
	_castle(Vector2(1110, 470))
	# camino
	draw_rect(Rect2(0, 600, w, 46), Color("#8a6d40"))
	draw_rect(Rect2(0, 604, w, 38), Color("#c9a66b"))
	for i in 40:
		draw_circle(Vector2(fmod(i * 61.0, w), 612 + (i * 7) % 24), 2, Color("#a88a55"))
	_hill(Color("#1f3a24"), 660, 14, 0.012, 2.0)
	draw_rect(Rect2(0, 670, w, 60), Color("#1a3220"))
	# torres del decorado
	for tx in [520.0, 860.0]:
		Art.tower(self, "archer" if tx < 600 else "cannon", Vector2(tx, 565), 1.0, 2, -0.3, t)
	for a in arrows:
		var m = a["m"]
		var to := Vector2(m["x"], 620)
		var p: Vector2 = a["from"].lerp(to, a["k"]) + Vector2(0, -sin(a["k"] * PI) * 60)
		draw_line(p, p + (to - a["from"]).normalized() * 10, Color("#3a2a1a"), 2)
	for m in marchers:
		var pos := Vector2(m["x"], 626)
		if m["dead"] > 0.0:
			var a2: float = 1.0 - m["dead"] / 0.8
			draw_circle(pos + Vector2(0, -10), 14 * (1.0 + m["dead"]), Color(1, 1, 1, 0.3 * a2))
			continue
		EnemyArt.draw(self, m["kind"], pos, t + m["x"] * 0.01, Vector2.RIGHT, 0.0, 1.0)
	for mo in motes:
		var p2: Vector2 = mo[0] + Vector2(sin(t * 0.5 * mo[2] + mo[1]) * 30, -fmod(t * 12 * mo[2], 720))
		p2.y = fposmod(p2.y, 720)
		draw_circle(p2, 1.8, Color(1, 0.85, 0.4, 0.5 + 0.4 * sin(t * 3 + mo[1])))
	# viñeta
	for i in 10:
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.0), false)
	draw_rect(Rect2(0, 0, w, 6), Color(0, 0, 0, 0.3))


func _mountains(col: Color, base: float, amp: float, freq: float, phase: float) -> void:
	var pts := PackedVector2Array([Vector2(0, 720)])
	var x := 0.0
	while x <= 1280.0:
		var y := base - absf(sin(x * freq + phase)) * amp - absf(sin(x * freq * 2.3 + phase * 2.0)) * amp * 0.4
		pts.append(Vector2(x, y))
		x += 16.0
	pts.append(Vector2(1280, 720))
	draw_colored_polygon(pts, col)


func _hill(col: Color, base: float, amp: float, freq: float, phase: float) -> void:
	var pts := PackedVector2Array([Vector2(0, 720)])
	var x := 0.0
	while x <= 1280.0:
		pts.append(Vector2(x, base + sin(x * freq + phase) * amp))
		x += 20.0
	pts.append(Vector2(1280, 720))
	draw_colored_polygon(pts, col)


func _castle(p: Vector2) -> void:
	var stone := Color("#2b2a3a")
	var light := Color("#3a3950")
	draw_rect(Rect2(p.x - 110, p.y - 70, 220, 140), stone)
	for k in 4:
		var x := p.x - 140 + k * 86
		draw_rect(Rect2(x, p.y - 150, 44, 220), light if k % 2 == 0 else stone)
		for m in 3:
			draw_rect(Rect2(x + m * 16, p.y - 162, 12, 14), light)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 22, p.y - 215), Vector2(x - 4, p.y - 150), Vector2(x + 48, p.y - 150)]), Color("#6a1f2e"))
		var wv := sin(t * 4 + k) * 4
		draw_line(Vector2(x + 22, p.y - 215), Vector2(x + 22, p.y - 245), Color("#1a1a1a"), 2)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 22, p.y - 245), Vector2(x + 50, p.y - 238 + wv), Vector2(x + 22, p.y - 230)]), Color("#f2c75c"))
		draw_rect(Rect2(x + 16, p.y - 110, 12, 20), Color("#ffcf6a", 0.6 + 0.3 * sin(t * 2.5 + k)))
	draw_rect(Rect2(p.x - 24, p.y + 10, 48, 60), Color("#120f14"))
	draw_circle(Vector2(p.x, p.y + 10), 24, Color("#120f14"))
