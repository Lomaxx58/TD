class_name Tower
extends Node2D
## Torre colocada en una plataforma.

const PRIORITIES := ["first", "last", "strong", "close"]
const PRIORITY_NAMES := {"first": "Primero", "last": "Último", "strong": "Más fuerte", "close": "Más cercano"}

var level: Node = null
var id := ""
var lvl := 1
var pad := -1
var spent := 0
var stats: Dictionary
var cooldown := 0.0
var aim := -PI / 2
var selected := false
var t := 0.0
var build_anim := 0.0
var boost := 1.0          # altar
var buff_rate := 0.0      # estandarte
var buff_dmg := 0.0
var priority := "first"
var soldiers: Array = []
var rally := Vector2.ZERO
var beam_target: Enemy = null
var beam_time := 0.0
var mine_timer := 0.0
var shots := 0


func setup(l: Node, tower_id: String, pad_idx: int, pos: Vector2) -> void:
	level = l
	id = tower_id
	pad = pad_idx
	position = pos
	spent = Data.TOWERS[id]["cost"]
	stats = Game.tower_stats(id, lvl)
	build_anim = 0.3
	t = randf() * 5.0
	if id == "barracks":
		update_rally()
		for i in int(stats["soldiers"]):
			var s := Soldier.new()
			s.setup(level, self, position, _post(i), stats["soldier_hp"], stats["damage"], stats["rate"], stats["respawn"])
			level.soldiers_node.add_child(s)
			soldiers.append(s)


func _post(i: int) -> Vector2:
	var offs := [Vector2(0, 0), Vector2(-16, 12), Vector2(16, 12), Vector2(0, -14)]
	return rally + offs[i % offs.size()]


func update_rally() -> void:
	rally = level.closest_path_point(position, stats["range"])
	for i in soldiers.size():
		(soldiers[i] as Soldier).post = _post(i)


func refresh_stats() -> void:
	stats = Game.tower_stats(id, lvl)
	if id == "barracks":
		for s in soldiers:
			var so := s as Soldier
			so.max_hp = stats["soldier_hp"]
			so.hp = so.max_hp
			so.dmg = stats["damage"]
			so.knight = lvl >= 3


func on_removed() -> void:
	for s in soldiers:
		if is_instance_valid(s):
			var so := s as Soldier
			if so.target and is_instance_valid(so.target) and so.target.blocker == so:
				so.target.blocker = null
			so.queue_free()
	soldiers.clear()


func get_range() -> float:
	return stats["range"]


func isolated() -> bool:
	return id != "mine" and id != "banner" and not level.path_in_range(position, get_range())


func sell_value() -> int:
	return spent if isolated() else int(spent * 0.65)


func dmg_mult() -> float:
	return boost * (1.0 + buff_dmg)


func rate_mult() -> float:
	return (1.0 + buff_rate) * (1.6 if level.fury_timer > 0.0 else 1.0)


func _process(delta: float) -> void:
	t += delta
	if build_anim > 0.0:
		build_anim -= delta
	cooldown -= delta * rate_mult()
	match id:
		"banner", "barracks":
			pass
		"mine":
			mine_timer += delta
			if mine_timer >= stats["rate"]:
				mine_timer = 0.0
				level.add_gold(int(stats["gold"]), position + Vector2(0, -30))
				Audio.sfx("moneda", 0.5)
		"arcane":
			_beam(delta)
		"wind":
			if cooldown <= 0.0:
				var any := false
				for e in level.enemies_node.get_children():
					var en := e as Enemy
					if en and not en.dead and en.position.distance_to(position) <= get_range():
						any = true
						en.push_back(stats["push"])
						en.take_damage(stats["damage"] * dmg_mult(), "magic")
				if any:
					cooldown = stats["rate"]
					level.add_fx(Fx.gust(position, get_range()))
					Audio.sfx("viento", 0.7)
		_:
			var target := find_target()
			if target:
				aim = lerp_angle(aim, (target.position - position).angle(), clamp(delta * 14.0, 0.0, 1.0))
				if cooldown <= 0.0:
					_fire(target)
					cooldown = stats["rate"]
	queue_redraw()


func can_hit(e: Enemy) -> bool:
	if e.dead or (e.flying and not stats["air"]):
		return false
	var dd := e.position.distance_to(position)
	if dd > get_range():
		return false
	if stats.has("min_range") and dd < stats["min_range"]:
		return false
	return true


func find_target() -> Enemy:
	var best: Enemy = null
	var best_v := INF
	for e in level.enemies_node.get_children():
		var en := e as Enemy
		if en == null or not can_hit(en):
			continue
		var v := 0.0
		match priority:
			"first": v = en.remaining()
			"last": v = -en.remaining()
			"strong": v = -en.hp
			"close": v = en.position.distance_to(position)
		if v < best_v:
			best_v = v
			best = en
	return best


func _fire(target: Enemy) -> void:
	var dmg: float = stats["damage"] * dmg_mult()
	shots += 1
	Audio.sfx(Data.TOWERS[id]["sfx"], 0.55 if id == "archer" else 0.8, 0.1, 0.06)
	if id == "tesla":
		var hit: Array = [target]
		var pts := PackedVector2Array([position + Vector2(0, -14)])
		var cur := target
		pts.append(cur.position + Vector2(0, -12))
		for i in int(stats["chain"]) - 1:
			var nxt: Enemy = null
			var nd := float(stats["chain_range"])
			for e in level.enemies_node.get_children():
				var en := e as Enemy
				if en == null or en in hit or en.dead:
					continue
				var dd := en.position.distance_to(cur.position)
				if dd < nd:
					nd = dd
					nxt = en
			if nxt == null:
				break
			hit.append(nxt)
			pts.append(nxt.position + Vector2(0, -12))
			cur = nxt
		level.add_fx(Fx.lightning(pts, Data.TOWERS[id]["color"]))
		var k := 1.0
		for en in hit:
			(en as Enemy).take_damage(dmg * k, "magic")
			k *= 0.85
		return
	var from := position + Vector2.RIGHT.rotated(aim) * 18 + Vector2(0, -10)
	if id == "cannon" or id == "mortar":
		level.add_fx(Fx.burst(from, Color(0.8, 0.8, 0.8), 6))
	var p := Projectile.new()
	var st := stats.duplicate()
	st["dtype"] = Data.TOWERS[id]["dtype"]
	p.setup(level, id, from, target, dmg, st)
	level.proj_node.add_child(p)


func _beam(delta: float) -> void:
	var tgt := beam_target
	if tgt == null or not is_instance_valid(tgt) or not can_hit(tgt):
		tgt = find_target()
		if tgt != beam_target:
			beam_time = 0.0
		beam_target = tgt
	if beam_target:
		beam_time += delta
		aim = (beam_target.position - position).angle()
		var ramp: float = 1.0 + (stats["ramp"] - 1.0) * clamp(beam_time / 3.0, 0.0, 1.0)
		beam_target.take_damage(stats["damage"] * dmg_mult() * ramp * delta * rate_mult(), "magic", false)
		if fmod(beam_time, 0.6) < delta:
			Audio.sfx("arcano", 0.35, 0.2, 0.3)


func draw_beam(ci: CanvasItem) -> void:
	if id != "arcane" or beam_target == null or not is_instance_valid(beam_target) or beam_target.dead:
		return
	var a := position + Vector2(0, -12)
	var b := beam_target.position + Vector2(0, -14 if not beam_target.flying else -30)
	var k: float = clamp(beam_time / 3.0, 0.0, 1.0)
	var wid := 3.0 + k * 5.0
	var col: Color = Data.TOWERS[id]["color"]
	ci.draw_line(a, b, Color(col, 0.35), wid * 2.2, true)
	ci.draw_line(a, b, col, wid, true)
	ci.draw_line(a, b, Color(1, 1, 1, 0.9), wid * 0.35, true)
	ci.draw_circle(b, wid * 1.4, Color(col, 0.6))


func _draw() -> void:
	var s := 1.0
	if build_anim > 0.0:
		s = 1.0 + build_anim * 0.8
	Art.tower(self, id, Vector2.ZERO, s, lvl, aim if id not in ["tesla", "wind", "banner"] else t, t, boost > 1.0 or buff_dmg > 0.0)
