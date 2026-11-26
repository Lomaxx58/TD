class_name Projectile
extends Node2D
## Proyectil: recto y teledirigido, o en arco (cañón, mortero, frasco de veneno).

var level: Node = null
var kind := ""
var target: Enemy = null
var start := Vector2.ZERO
var end := Vector2.ZERO
var k := 0.0
var duration := 0.5
var arc := 0.0
var homing := true
var damage := 10.0
var dtype := "phys"
var stats: Dictionary
var prev := Vector2.ZERO


func setup(l: Node, tower_id: String, from: Vector2, t: Enemy, dmg: float, st: Dictionary) -> void:
	level = l
	kind = tower_id
	stats = st
	position = from
	start = from
	prev = from
	target = t
	end = t.position + Vector2(0, -10)
	damage = dmg
	dtype = st.get("dtype", "phys")
	var speed: float = st.get("proj_speed", 400.0)
	match kind:
		"cannon":
			arc = 30.0
		"mortar":
			arc = 130.0
			homing = false
			end = t.position + t.dir * t.speed * t.slow_mult * 1.0
			speed = max(260.0, from.distance_to(end) / 1.05)
		"poison":
			arc = 40.0
	duration = max(0.12, from.distance_to(end) / speed)


func _process(delta: float) -> void:
	if homing and is_instance_valid(target) and not target.dead:
		end = target.position + Vector2(0, -10 if not target.flying else -28)
	k += delta / duration
	if k >= 1.0:
		position = end
		_hit()
		return
	prev = position
	position = start.lerp(end, k) + Vector2(0, -arc * sin(k * PI))
	rotation = (position - prev).angle()
	queue_redraw()


func _hit() -> void:
	var splash: float = stats.get("splash", 0.0)
	if splash > 0.0:
		var ground := end
		for e in level.enemies_node.get_children():
			var en := e as Enemy
			if en and not en.dead and not en.flying and en.position.distance_to(ground) <= splash:
				en.take_damage(damage, dtype)
		level.add_fx(Fx.explosion(ground, splash, kind == "mortar"))
		Audio.sfx("explosion", 0.7 if kind == "cannon" else 1.0, 0.12, 0.07)
	elif is_instance_valid(target) and not target.dead:
		target.take_damage(damage, dtype)
		match kind:
			"frost":
				if is_instance_valid(target):
					target.apply_slow(stats["slow"], stats["slow_time"])
				level.add_fx(Fx.burst(end, Color("#cfefff"), 7))
			"poison":
				if is_instance_valid(target) and not target.dead:
					target.add_dot(stats["dot"], stats["dot_time"], "poison", 3)
				level.add_fx(Fx.burst(end, Color("#9be15d"), 9))
			"sniper":
				level.add_fx(Fx.burst(end, Color("#e9d5ff"), 6))
			_:
				level.add_fx(Fx.burst(end, Color("#f0e0c0"), 3))
	queue_free()


func _draw() -> void:
	match kind:
		"archer":
			draw_line(Vector2(-10, 0), Vector2(7, 0), Color("#5a3d22"), 2.5)
			draw_colored_polygon(PackedVector2Array([Vector2(7, -3.5), Vector2(13, 0), Vector2(7, 3.5)]), Color("#d8d8d8"))
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-14, -4), Vector2(-8, 0), Vector2(-14, 4)]), Color("#e8e0d0"))
		"cannon":
			draw_circle(Vector2.ZERO, 7, Color("#111"))
			draw_circle(Vector2(-2, -2), 2.5, Color("#777"))
		"mortar":
			var sc := 1.0 + sin(k * PI) * 0.6
			draw_circle(Vector2.ZERO, 9 * sc, Color("#151515"))
			draw_circle(Vector2(-3, -3) * sc, 3 * sc, Color("#888"))
			draw_circle(Vector2(-9, 0) * sc, 3, Color(1, 0.6, 0.2, 0.8))
		"frost":
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(0, -5), Vector2(10, 0), Vector2(0, 5)]), Color("#cfefff"))
			draw_circle(Vector2.ZERO, 3, Color.WHITE)
			draw_line(Vector2(-18, 0), Vector2(-10, 0), Color(0.8, 0.95, 1, 0.5), 3)
		"poison":
			rotation = k * 12.0
			draw_circle(Vector2(0, 2), 6, Color("#9be15d"))
			draw_rect(Rect2(-2, -8, 4, 6), Color("#c8c8c8"))
			draw_arc(Vector2(0, 2), 6, 0, TAU, 12, Color("#2a3a1a"), 1.5)
		"sniper":
			draw_line(Vector2(-20, 0), Vector2(10, 0), Color("#e9d5ff"), 3)
			draw_line(Vector2(-40, 0), Vector2(-20, 0), Color(0.8, 0.6, 1, 0.35), 4)
			draw_colored_polygon(PackedVector2Array([Vector2(10, -4.5), Vector2(18, 0), Vector2(10, 4.5)]), Color("#c084fc"))
