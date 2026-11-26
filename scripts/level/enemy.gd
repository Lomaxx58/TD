class_name Enemy
extends Node2D
## Enemigo que recorre un PathData. Admite ralentización, congelación, veneno, empuje y bloqueo.

const BAR_Y := {"goblin": 36.0, "wolf": 24.0, "orc": 50.0, "knight": 44.0, "bat": 46.0, "shaman": 44.0,
	"spider": 22.0, "spiderling": 14.0, "golem": 66.0, "troll": 84.0, "dragon": 96.0}

var level: Node = null
var id := ""
var def: Dictionary
var path: PathData
var d := 0.0
var lane := 0.0
var max_hp := 1.0
var hp := 1.0
var speed := 50.0
var armor := 0.0
var flying := false
var boss := false
var radius := 10.0
var atk := 0.0
var slow_mult := 1.0
var slow_timer := 0.0
var freeze_timer := 0.0
var dots: Array = []          # [dps, tiempo, tipo]
var blocker: Node = null
var dead := false
var t := 0.0
var dir := Vector2.RIGHT
var hit_flash := 0.0
var heal_cd := 2.0
var hp_mult := 1.0


func setup(lvl: Node, enemy_id: String, p: PathData, mult: float, start_d := 0.0) -> void:
	level = lvl
	id = enemy_id
	def = Data.ENEMIES[id]
	path = p
	hp_mult = mult
	max_hp = def["hp"] * mult
	hp = max_hp
	speed = def["speed"] * randf_range(0.94, 1.06)
	armor = def.get("armor", 0.0)
	flying = def.get("flying", false)
	boss = def.get("boss", false)
	radius = def["radius"]
	atk = def["atk"] * (0.6 + 0.4 * mult)
	lane = randf_range(-8.0, 8.0) if not boss else 0.0
	d = start_d
	t = randf() * 10.0
	_place()


func _place() -> void:
	dir = path.dir_at(d)
	position = path.sample(d) + dir.orthogonal() * lane


func remaining() -> float:
	return path.length - d


func is_blocked() -> bool:
	return blocker != null and is_instance_valid(blocker) and not blocker.dead


func _process(delta: float) -> void:
	if dead:
		return
	if hit_flash > 0.0:
		hit_flash -= delta
		self_modulate = Color(2.2, 2.2, 2.2) if hit_flash > 0.0 else Color.WHITE
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_mult = 1.0
	# daño continuo (veneno / fuego)
	var i := 0
	while i < dots.size():
		var dt: Array = dots[i]
		take_damage(dt[0] * delta, "magic", false)
		dt[1] -= delta
		if dt[1] <= 0.0:
			dots.remove_at(i)
		else:
			i += 1
	if dead:
		return
	if def.has("heal"):
		heal_cd -= delta
		if heal_cd <= 0.0:
			heal_cd = 2.5
			level.shaman_heal(self, def["heal"] * (0.7 + 0.3 * hp_mult))
	if freeze_timer > 0.0:
		freeze_timer -= delta
		queue_redraw()
		return
	t += delta * slow_mult
	if not flying and is_blocked():
		dir = (blocker.position - position).normalized()
		blocker.take_damage(atk * delta)
	else:
		if blocker != null and not is_blocked():
			blocker = null
		d += speed * slow_mult * delta
		_place()
		if d >= path.length:
			level.enemy_escaped(self)
			return
	queue_redraw()


func take_damage(amount: float, dtype := "phys", flash := true) -> void:
	if dead or amount <= 0.0:
		return
	var dmg := amount
	if dtype == "phys":
		dmg = max(amount - armor, amount * 0.25)
	elif dtype == "pierce":
		dmg = max(amount - armor * 0.5, amount * 0.4)
	hp -= dmg
	if flash:
		hit_flash = 0.07
	if hp <= 0.0:
		dead = true
		if blocker and is_instance_valid(blocker):
			blocker.release(self)
		level.enemy_killed(self)


func heal(amount: float) -> void:
	if not dead:
		hp = min(max_hp, hp + amount)


func apply_slow(mult: float, time: float) -> void:
	if boss:
		mult = lerp(mult, 1.0, 0.5)
		time *= 0.5
	slow_mult = min(slow_mult, mult)
	slow_timer = max(slow_timer, time)


func freeze(time: float) -> void:
	freeze_timer = max(freeze_timer, time * (0.4 if boss else 1.0))


func add_dot(dps: float, time: float, kind: String, max_stacks := 3) -> void:
	var n := 0
	var oldest := -1
	for k in dots.size():
		if dots[k][2] == kind:
			n += 1
			if oldest < 0:
				oldest = k
	if n >= max_stacks and oldest >= 0:
		dots[oldest] = [dps, time, kind]
	else:
		dots.append([dps, time, kind])


func push_back(dist: float) -> void:
	if boss:
		dist *= 0.3
	d = max(0.0, d - dist)
	if not is_blocked():
		_place()


func _draw() -> void:
	var s := 1.0
	EnemyArt.draw(self, id, Vector2.ZERO, t, dir, 0.0, s)
	var top: float = BAR_Y.get(id, 36.0)
	if freeze_timer > 0.0:
		var h2 := top * 0.85
		draw_rect(Rect2(-radius - 4, -h2, radius * 2 + 8, h2 + 4), Color(0.7, 0.9, 1.0, 0.45))
		draw_rect(Rect2(-radius - 4, -h2, radius * 2 + 8, h2 + 4), Color(0.9, 0.97, 1.0, 0.9), false, 1.5)
	elif slow_mult < 1.0:
		draw_arc(Vector2(0, 0), radius + 3, 0, TAU, 20, Color("#9be7ff", 0.9), 2.5, true)
		for k in 3:
			var a := t * 3.0 + TAU * k / 3.0
			draw_circle(Vector2(cos(a) * (radius + 3), sin(a) * (radius + 3) * 0.5 - 4), 1.8, Color("#e6f7ff"))
	var poisoned := false
	for dt in dots:
		if dt[2] == "poison":
			poisoned = true
	if poisoned:
		for k in 3:
			var ph := fmod(t * 1.3 + k * 0.33, 1.0)
			draw_circle(Vector2((k - 1) * 6, -top * 0.5 - ph * 14), 2.5 * (1.0 - ph) + 0.5, Color(0.55, 1, 0.3, 0.8 * (1.0 - ph)))
	for dt in dots:
		if dt[2] == "burn":
			draw_circle(Vector2(sin(t * 20) * 3, -top * 0.4), 5, Color(1, 0.5, 0.1, 0.6))
			break
	if hp < max_hp or boss:
		var w: float = clamp(radius * 2.4 + 6.0, 22.0, 70.0)
		var y := -top - 6.0
		draw_rect(Rect2(-w / 2 - 1.5, y - 1.5, w + 3, 7), Color(0, 0, 0, 0.75))
		var frac: float = clamp(hp / max_hp, 0.0, 1.0)
		var hc := Color("#5bd65b").lerp(Color("#ff4d4d"), 1.0 - frac)
		draw_rect(Rect2(-w / 2, y, w * frac, 4), hc)
		if armor > 0.0:
			Art.ui_icon(self, "shield", Vector2(-w / 2 - 7, y + 2), 5)
