extends Node2D
## Escena de un nivel: oleadas, rutas cambiantes, torres, poderes, interacción y HUD.

const ALTAR_RADIUS := 170.0
const ALTAR_BOOST := 1.3
const BARREL_CD := 45.0
const BARREL_DMG := 260.0
const BARREL_R := 95.0

var level_index := 0
var L: Dictionary
var lay: Dictionary
var paths: Array = []
var path_state: Array = []
var _div_cache := {}
var _entries: Array = []

var gold := 0
var lives := Data.START_LIVES
var kills := 0
var wave := 0
var total_waves := 0
var spawn_queue: Array = []
var clock := 0.0
var next_wave_timer := -1.0
var finished := false
var speed := 1
var t := 0.0
var fury_timer := 0.0

var pads: Array = []
var chests: Array = []
var altars: Array = []
var barrels: Array = []
var powers: Array = []
var casting := -1
var effects: Array = []

var map_bg: MapDraw
var map_overlay: MapDraw
var top_layer: MapDraw
var towers_node: Node2D
var soldiers_node: Node2D
var enemies_node: Node2D
var proj_node: Node2D
var fx_node: Node2D

var hover_target := {}
var range_preview := {}
var selected_tower: Tower = null

# HUD
var hud: CanvasLayer
var hud_root: Control
var lbl_lives: Label
var lbl_gold: Label
var lbl_wave: Label
var wave_bar: DrawBox
var next_preview: DrawBox
var btn_wave: Button
var btn_speed: Button
var msg_label: Label
var msg_time := 0.0
var banner: Label
var popup: PanelContainer = null
var popup_buttons: Array = []
var overlay_ui: Control = null


# ===================================================================== inicio
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	L = Data.LEVELS[level_index]
	lay = LevelLayout.build(L)
	paths = lay["paths"]
	gold = L["gold"]
	total_waves = L["waves"].size()
	for i in lay["pads"].size():
		pads.append({"pos": lay["pads"][i], "obstacle": lay["obstacles"].get(i), "sealed": int(lay["sealed"].get(i, 0)), "tower": null})
	for p in lay["chests"]:
		chests.append({"pos": p, "gold": 40 + level_index * 10, "opened": false})
	for p in lay["altars"]:
		altars.append({"pos": p, "cost": 110 + level_index * 5, "active": false})
	for p in lay["barrels"]:
		barrels.append({"pos": p, "cd": 0.0})
	for pid in Game.valid_loadout():
		var pv := Data.power_value(pid, Game.power_level(pid))
		powers.append({"id": pid, "cd_left": 0.0, "cd_total": pv["cd"], "lvl": Game.power_level(pid)})

	map_bg = MapDraw.new()
	map_bg.level = self
	map_bg.mode = "bg"
	map_overlay = MapDraw.new()
	map_overlay.level = self
	map_overlay.mode = "overlay"
	towers_node = Node2D.new()
	soldiers_node = Node2D.new()
	enemies_node = Node2D.new()
	enemies_node.y_sort_enabled = true
	proj_node = Node2D.new()
	fx_node = Node2D.new()
	top_layer = MapDraw.new()
	top_layer.level = self
	top_layer.mode = "top"
	update_path_states()
	for n in [map_bg, map_overlay, towers_node, soldiers_node, enemies_node, proj_node, fx_node, top_layer]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(n)
	_build_hud()
	Audio.play_music(L["music"], 1.2)
	_show_banner(L["name"], "%d oleadas" % total_waves)
	show_message(L["desc"], 8.0)
	if level_index == 0 and not Game.seen_intro.has("tuto"):
		show_message("Haz clic en una plataforma de piedra para construir. Pulsa «¡Empezar!» (o Espacio) cuando estés listo.", 12.0)
		Game.seen_intro["tuto"] = true


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ===================================================================== rutas
func path_for_route(r: int, w: int) -> int:
	var routes: Array = L["routes"]
	if r >= routes.size():
		r = 0
	var res := -1
	for e in routes[r]:
		if w >= int(e[0]):
			res = int(e[1])
	return res


func update_path_states() -> void:
	var w: int = max(wave, 1)
	var old := path_state.duplicate()
	path_state.clear()
	for i in paths.size():
		path_state.append("closed")
	for r in L["routes"].size():
		var p := path_for_route(r, w)
		if p >= 0:
			path_state[p] = "active"
	if wave < total_waves:
		for r in L["routes"].size():
			var p2 := path_for_route(r, w + (1 if wave > 0 else 0))
			if p2 >= 0 and path_state[p2] != "active":
				path_state[p2] = "soon"
	for r in L["routes"].size():
		for e in L["routes"][r]:
			if int(e[0]) > w + 1 and path_state[int(e[1])] == "closed":
				path_state[int(e[1])] = "future"
	# entradas de la próxima oleada
	_entries.clear()
	if wave < total_waves:
		var seen := {}
		for gdef in L["waves"][wave]:
			var p3 := path_for_route(int(gdef[3]), wave + 1)
			if p3 < 0 or seen.has(p3):
				continue
			seen[p3] = true
			var pd: PathData = paths[p3]
			var d := 0.0
			while d < pd.length and not Data.MAP_RECT.grow(-20).has_point(pd.sample(d)):
				d += 10.0
			var key := str(Vector2i(pd.sample(d) / 20))
			if seen.has(key):
				continue
			seen[key] = true
			_entries.append([pd.sample(d + 8), pd.dir_at(d + 8)])
	_div_cache.clear()
	if old != path_state:
		if map_bg:
			map_bg.queue_redraw()
		if towers_node:
			for tw in towers_node.get_children():
				if (tw as Tower).id == "barracks":
					(tw as Tower).update_rally()


func next_wave_entries() -> Array:
	return _entries


func divergence(i: int) -> float:
	if _div_cache.has(i):
		return _div_cache[i]
	var pd: PathData = paths[i]
	var d := 0.0
	var res := 0.0
	while d < pd.length:
		var p := pd.sample(d)
		var near := false
		for j in paths.size():
			if j != i and path_state[j] == "active" and (paths[j] as PathData).dist_to(p) < 30.0:
				near = true
				break
		if not near and Data.MAP_RECT.grow(-30).has_point(p):
			res = d
			break
		d += 12.0
	_div_cache[i] = res
	return res


func path_in_range(pos: Vector2, r: float) -> bool:
	for i in paths.size():
		if (path_state[i] == "active" or path_state[i] == "soon") and (paths[i] as PathData).dist_to(pos) <= r + 10.0:
			return true
	return false


func closest_path_point(pos: Vector2, max_r: float) -> Vector2:
	var best := pos + Vector2(0, 40)
	var bd := INF
	for i in paths.size():
		if path_state[i] != "active" and path_state[i] != "soon":
			continue
		var pd: PathData = paths[i]
		var c := pd.closest(pos)
		if c.x < bd:
			bd = c.x
			best = pd.sample(c.y)
	if bd > max_r:
		best = pos + (best - pos).normalized() * max_r * 0.9
	return best


# ===================================================================== bucle
func _process(delta: float) -> void:
	_update_hud(delta)
	if get_tree().paused:
		return
	t += delta
	clock += delta
	if fury_timer > 0.0:
		fury_timer -= delta
	for p in powers:
		if p["cd_left"] > 0.0:
			p["cd_left"] -= delta
			if p["cd_left"] <= 0.0:
				Audio.sfx("poder_listo", 0.7)
	for b in barrels:
		if b["cd"] > 0.0:
			b["cd"] -= delta
	var i := 0
	while i < spawn_queue.size():
		var e: Array = spawn_queue[i]
		if e[0] <= clock:
			_spawn(e[1], e[2], e[3])
			spawn_queue.remove_at(i)
		else:
			i += 1
	_process_effects(delta)
	if next_wave_timer > 0.0:
		next_wave_timer -= delta
		if next_wave_timer <= 0.0 and wave < total_waves:
			start_next_wave(false)
	if not finished and wave >= total_waves and spawn_queue.is_empty() and _alive_count() == 0:
		_finish(true)
	_update_hover()


func _alive_count() -> int:
	var n := 0
	for e in enemies_node.get_children():
		if not (e as Enemy).dead:
			n += 1
	return n


func start_next_wave(early: bool) -> void:
	if wave >= total_waves or finished:
		return
	if early and next_wave_timer > 0.0:
		var bonus := int(ceil(next_wave_timer * 1.2))
		if bonus > 0:
			add_gold(bonus, Vector2(640, 120))
			show_message("¡Oleada adelantada! +%d de oro" % bonus, 2.5)
	wave += 1
	var groups: Array = L["waves"][wave - 1]
	var duration := 0.0
	var has_boss := false
	for gdef in groups:
		var ga: Array = gdef
		var pidx := path_for_route(int(ga[3]), wave)
		for k in int(ga[1]):
			spawn_queue.append([clock + ga[4] + k * ga[2], ga[0], pidx, 0.0])
		duration = max(duration, float(ga[4]) + (int(ga[1]) - 1) * float(ga[2]))
		if Data.ENEMIES[ga[0]].get("boss", false):
			has_boss = true
	next_wave_timer = duration + 16.0 if wave < total_waves else -1.0
	for pd in pads:
		if pd["sealed"] > 0 and pd["sealed"] <= wave:
			pd["sealed"] = 0
			add_fx(Fx.ring(pd["pos"], 44, Color("#d58cff")))
			show_message("¡Una plataforma sellada se ha abierto!", 3.0)
			Audio.sfx("altar")
	var before := path_state.duplicate()
	update_path_states()
	Audio.sfx("cuerno", 0.8, 0.0, 0.5)
	_show_banner("Oleada %d" % wave if wave < total_waves else "¡Última oleada!", "")
	if path_state.has("soon"):
		show_message("¡Atención! En la próxima oleada los enemigos usarán un camino distinto. Las torres que se queden sin camino se pueden reubicar recuperando todo su coste.", 6.0)
		Audio.sfx("ruta")
	elif before != path_state:
		Audio.sfx("ruta")
	if has_boss:
		show_message("¡Se acerca un jefe!", 4.0)
		Audio.sfx("rugido")


func _spawn(type: String, pidx: int, start_d: float) -> void:
	if pidx < 0:
		pidx = 0
	var e := Enemy.new()
	var mult: float = L["hp_mult"] * (1.0 + 0.045 * (wave - 1))
	e.setup(self, type, paths[pidx], mult, start_d)
	enemies_node.add_child(e)


func enemy_killed(e: Enemy) -> void:
	var g: int = e.def["gold"]
	gold += g
	kills += 1
	add_fx(Fx.float_text(e.position + Vector2(0, -30), "+%d" % g, Color("#ffd34e"), 16))
	add_fx(Fx.burst(e.position + Vector2(0, -12), Color(0.9, 0.85, 0.7), 8))
	if e.boss:
		add_fx(Fx.explosion(e.position, 90, true))
		Audio.sfx("muerte_jefe")
		shake(10.0)
	else:
		Audio.sfx("muerte", 0.5, 0.2, 0.05)
	if e.def.has("brood"):
		var pidx := paths.find(e.path)
		for k in int(e.def["brood"]):
			spawn_queue.append([clock + 0.01, "spiderling", pidx, max(0.0, e.d - k * 10.0)])
	e.queue_free()


func enemy_escaped(e: Enemy) -> void:
	if e.dead:
		return
	e.dead = true
	var lost := int(e.def["lives"])
	lives = max(0, lives - lost)
	add_fx(Fx.float_text(e.position + Vector2(-20, -20), "-%d" % lost, Color("#ff5252"), 22))
	Audio.sfx("vida_perdida", 0.8, 0.05, 0.1)
	shake(4.0 + lost)
	e.queue_free()
	if lives <= 0 and not finished:
		_finish(false)


func shaman_heal(src: Enemy, amount: float) -> void:
	for e in enemies_node.get_children():
		var en := e as Enemy
		if en and not en.dead and en.position.distance_to(src.position) < 95.0 and en.hp < en.max_hp:
			en.heal(amount)
	add_fx(Fx.ring(src.position + Vector2(0, -10), 95, Color("#7dff9a"), 0.5))


func add_fx(f: Fx) -> void:
	fx_node.add_child(f)


func add_gold(amount: int, pos: Vector2) -> void:
	gold += amount
	add_fx(Fx.float_text(pos, "+%d" % amount, Color("#ffd34e"), 18))


func shake(amount: float) -> void:
	var tw := create_tween()
	for k in 5:
		tw.tween_property(self, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * (1.0 - k / 5.0), 0.04)
	tw.tween_property(self, "position", Vector2.ZERO, 0.04)


func cheapest_tower() -> int:
	var m := 9999
	for id in Data.TOWER_ORDER:
		if Game.is_tower_unlocked(id):
			m = min(m, int(Data.TOWERS[id]["cost"]))
	return m


func recompute_buffs() -> void:
	var tws := towers_node.get_children()
	for tw in tws:
		var tt := tw as Tower
		tt.boost = 1.0
		for al in altars:
			if al["active"] and (al["pos"] as Vector2).distance_to(tt.position) <= ALTAR_RADIUS:
				tt.boost = ALTAR_BOOST
		tt.buff_rate = 0.0
		tt.buff_dmg = 0.0
		for b in tws:
			var bb := b as Tower
			if bb != tt and bb.id == "banner" and bb.position.distance_to(tt.position) <= bb.get_range():
				tt.buff_rate = max(tt.buff_rate, bb.stats["buff_rate"])
				tt.buff_dmg = max(tt.buff_dmg, bb.stats["buff_dmg"])


# ===================================================================== poderes
func on_power_pressed(i: int) -> void:
	if finished or get_tree().paused or i >= powers.size():
		return
	var p: Dictionary = powers[i]
	if p["cd_left"] > 0.0:
		Audio.sfx("error")
		return
	_close_popup()
	if Data.POWERS[p["id"]]["target"]:
		casting = -1 if casting == i else i
		if casting >= 0:
			show_message("Elige dónde usar «%s» (clic derecho para cancelar)" % Data.POWERS[p["id"]]["name"], 3.0)
	else:
		_cast(i, Vector2.ZERO)


func _cast(i: int, pos: Vector2) -> void:
	var p: Dictionary = powers[i]
	var id: String = p["id"]
	var pv := Data.power_value(id, int(p["lvl"]))
	var rr: float = Data.POWERS[id]["radius"]
	match id:
		"rain":
			effects.append({"type": "rain", "pos": pos, "left": int(pv["hits"]), "next": 0.0, "dmg": pv["dmg"], "r": rr})
		"freeze":
			for e in enemies_node.get_children():
				var en := e as Enemy
				if en and not en.dead and en.position.distance_to(pos) <= rr:
					en.freeze(pv["time"])
			add_fx(Fx.area(pos, rr, Color("#bfe9ff"), 0.9))
			add_fx(Fx.burst(pos, Color("#e6f7ff"), 30))
		"reinforce":
			var c := closest_path_point(pos, 9999.0)
			for k in 3:
				var s := Soldier.new()
				var off := Vector2(-18 + k * 18, (k % 2) * 10)
				s.setup(self, null, c + off + Vector2(0, -60), c + off, pv["hp"], pv["dmg"], 0.7, 0.0, true, pv["time"])
				soldiers_node.add_child(s)
			add_fx(Fx.ring(c, 50, Color("#ffd34e")))
		"meteor":
			effects.append({"type": "meteor", "pos": pos, "delay": 0.6, "dmg": pv["dmg"], "burn": pv["burn"], "r": rr})
			add_fx(Fx.meteor(pos, rr, 0.6))
		"fury":
			fury_timer = pv["time"]
			for tw in towers_node.get_children():
				add_fx(Fx.ring((tw as Tower).position, 34, Color("#ff6b3d")))
			show_message("¡Furia de batalla!", 2.0)
		"treasure":
			add_gold(int(pv["gold"]), Vector2(640, 140))
		"smite":
			var list: Array = []
			for e in enemies_node.get_children():
				var en2 := e as Enemy
				if en2 and not en2.dead:
					list.append(en2)
			list.sort_custom(func(a, b): return a.hp > b.hp)
			for k in min(int(pv["n"]), list.size()):
				var en3: Enemy = list[k]
				add_fx(Fx.smite(en3.position))
				en3.take_damage(pv["dmg"], "magic")
			shake(6.0)
	Audio.sfx(Data.POWERS[id]["sfx"], 1.0, 0.0, 0.0)
	p["cd_left"] = pv["cd"]
	p["cd_total"] = pv["cd"]
	casting = -1


func _process_effects(delta: float) -> void:
	var i := 0
	while i < effects.size():
		var ef: Dictionary = effects[i]
		var done := false
		match ef["type"]:
			"rain":
				ef["next"] -= delta
				while ef["next"] <= 0.0 and ef["left"] > 0:
					ef["next"] += 0.12
					ef["left"] -= 1
					var p: Vector2 = ef["pos"] + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * ef["r"]
					add_fx(Fx.rain_arrow(p))
					for e in enemies_node.get_children():
						var en := e as Enemy
						if en and not en.dead and en.position.distance_to(p) < 34.0:
							en.take_damage(ef["dmg"], "phys")
				done = ef["left"] <= 0
			"meteor":
				ef["delay"] -= delta
				if ef["delay"] <= 0.0:
					for e in enemies_node.get_children():
						var en2 := e as Enemy
						if en2 and not en2.dead and en2.position.distance_to(ef["pos"]) <= ef["r"]:
							en2.take_damage(ef["dmg"], "magic")
							if is_instance_valid(en2) and not en2.dead:
								en2.add_dot(ef["burn"], 3.0, "burn", 1)
					add_fx(Fx.explosion(ef["pos"], ef["r"], true))
					Audio.sfx("explosion")
					shake(12.0)
					done = true
		if done:
			effects.remove_at(i)
		else:
			i += 1


# ===================================================================== entrada
func _update_hover() -> void:
	var m := get_global_mouse_position()
	var h := {}
	if casting < 0 and popup == null and overlay_ui == null:
		for k in pads.size():
			if (pads[k]["pos"] as Vector2).distance_to(m) < 28:
				h = {"kind": "pad", "i": k, "pos": pads[k]["pos"], "r": 31}
		for k in chests.size():
			if not chests[k]["opened"] and (chests[k]["pos"] as Vector2).distance_to(m) < 24:
				h = {"kind": "chest", "i": k, "pos": chests[k]["pos"], "r": 26}
		for k in altars.size():
			if not altars[k]["active"] and (altars[k]["pos"] as Vector2).distance_to(m) < 26:
				h = {"kind": "altar", "i": k, "pos": altars[k]["pos"], "r": 28}
		for k in barrels.size():
			if barrels[k]["cd"] <= 0.0 and (barrels[k]["pos"] as Vector2).distance_to(m) < 18:
				h = {"kind": "barrel", "i": k, "pos": barrels[k]["pos"], "r": 20}
	if h.get("i", -1) != hover_target.get("i", -1) or h.get("kind", "") != hover_target.get("kind", ""):
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not h.is_empty() else Input.CURSOR_ARROW)
	hover_target = h
	if casting >= 0:
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	# alcance al pasar por encima de una torre
	if popup == null and casting < 0:
		range_preview = {}
		if h.get("kind", "") == "pad" and pads[h["i"]]["tower"] != null:
			_set_range_preview(pads[h["i"]]["tower"])


func _set_range_preview(tw: Tower) -> void:
	if tw.id == "mine":
		range_preview = {}
		return
	range_preview = {"pos": tw.position, "r": tw.get_range()}
	if tw.stats.has("min_range"):
		range_preview["min"] = tw.stats["min_range"]
	if tw.id == "barracks":
		range_preview["rally"] = tw.rally


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if casting >= 0:
					casting = -1
				elif popup:
					_close_popup()
				else:
					_toggle_pause()
			KEY_SPACE:
				_on_wave_button()
			KEY_F:
				if not get_tree().paused:
					_on_speed()
			KEY_1, KEY_2, KEY_3:
				on_power_pressed(event.keycode - KEY_1)
		return
	if get_tree().paused or not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		casting = -1
		_close_popup()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var m := get_global_mouse_position()
	if casting >= 0:
		if Data.MAP_RECT.has_point(m):
			_cast(casting, m)
		return
	_close_popup()
	_update_hover()
	var h := hover_target
	if h.is_empty():
		return
	var k: int = h["i"]
	match h["kind"]:
		"pad":
			var pad: Dictionary = pads[k]
			if pad["tower"] != null:
				_open_tower_popup(pad["tower"])
			elif pad["obstacle"] != null:
				_open_obstacle_popup(k)
			elif pad["sealed"] > 0:
				show_message("Plataforma sellada: se abrirá en la oleada %d." % pad["sealed"], 3.0)
				Audio.sfx("error")
			else:
				_open_build_popup(k)
		"chest":
			chests[k]["opened"] = true
			add_gold(int(chests[k]["gold"]), chests[k]["pos"])
			add_fx(Fx.ring(chests[k]["pos"], 40, Color("#ffd34e")))
			Audio.sfx("cofre")
			Audio.sfx("moneda", 0.8, 0.1, 0.0)
		"altar":
			_open_altar_popup(k)
		"barrel":
			_explode_barrel(k)


func _explode_barrel(k: int) -> void:
	var b: Dictionary = barrels[k]
	var p: Vector2 = b["pos"]
	b["cd"] = BARREL_CD
	for e in enemies_node.get_children():
		var en := e as Enemy
		if en and not en.dead and not en.flying and en.position.distance_to(p) <= BARREL_R:
			en.take_damage(BARREL_DMG * (1.0 + level_index * 0.15), "magic")
	add_fx(Fx.explosion(p, BARREL_R, true))
	Audio.sfx("explosion")
	shake(8.0)


# ===================================================================== acciones
func build_tower(k: int, id: String) -> void:
	var cost: int = Data.TOWERS[id]["cost"]
	if gold < cost or pads[k]["tower"] != null:
		Audio.sfx("error")
		return
	gold -= cost
	var tw := Tower.new()
	towers_node.add_child(tw)
	tw.setup(self, id, k, pads[k]["pos"])
	pads[k]["tower"] = tw
	recompute_buffs()
	add_fx(Fx.burst(tw.position, Color(0.8, 0.7, 0.5), 14))
	Audio.sfx("construir")
	_close_popup()


func upgrade_tower(tw: Tower) -> void:
	if tw.lvl >= 3:
		return
	var cost: int = Data.upgrade_cost(tw.id, tw.lvl)
	if gold < cost:
		Audio.sfx("error")
		return
	gold -= cost
	tw.spent += cost
	tw.lvl += 1
	tw.refresh_stats()
	recompute_buffs()
	tw.build_anim = 0.3
	add_fx(Fx.ring(tw.position, 40, Color("#ffd34e")))
	add_fx(Fx.burst(tw.position, Color("#ffe98a"), 16))
	Audio.sfx("mejorar")
	_open_tower_popup(tw)


func sell_tower(tw: Tower) -> void:
	var v := tw.sell_value()
	gold += v
	pads[tw.pad]["tower"] = null
	add_fx(Fx.float_text(tw.position, "+%d" % v, Color("#ffd34e")))
	add_fx(Fx.burst(tw.position, Color(0.7, 0.6, 0.5), 12))
	tw.on_removed()
	tw.queue_free()
	Audio.sfx("vender")
	_close_popup()
	call_deferred("recompute_buffs")


func clear_obstacle(k: int) -> void:
	var o: Dictionary = pads[k]["obstacle"]
	if gold < int(o["cost"]):
		Audio.sfx("error")
		return
	gold -= int(o["cost"])
	pads[k]["obstacle"] = null
	add_fx(Fx.burst(pads[k]["pos"], Color("#8a7a5a"), 18))
	Audio.sfx("romper")
	_close_popup()


func activate_altar(k: int) -> void:
	var al: Dictionary = altars[k]
	if gold < int(al["cost"]) or al["active"]:
		Audio.sfx("error")
		return
	gold -= int(al["cost"])
	al["active"] = true
	add_fx(Fx.ring(al["pos"], ALTAR_RADIUS, Color("#ff9cf3"), 0.8))
	recompute_buffs()
	Audio.sfx("altar")
	_close_popup()


# ===================================================================== popups
func _new_popup(title: String, at: Vector2) -> VBoxContainer:
	_close_popup()
	popup = PanelContainer.new()
	var v := UIKit.vbox(8)
	popup.add_child(v)
	if title != "":
		v.add_child(UIKit.label(title, 22, UIKit.GOLD))
	hud_root.add_child(popup)
	popup.set_meta("anchor", at)
	popup.modulate.a = 0.0
	popup.create_tween().tween_property(popup, "modulate:a", 1.0, 0.12)
	popup_buttons.clear()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	return v


func _place_popup() -> void:
	if popup == null:
		return
	var at: Vector2 = popup.get_meta("anchor")
	var sz := popup.size
	var pos := at + Vector2(44, -sz.y / 2)
	if pos.x + sz.x > 1270:
		pos.x = at.x - 44 - sz.x
	pos.y = clamp(pos.y, 60, 712 - sz.y)
	popup.position = pos


func _close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null
	popup_buttons.clear()
	if selected_tower and is_instance_valid(selected_tower):
		selected_tower.selected = false
	selected_tower = null
	range_preview = {}


func _cost_button(text: String, cost: int, cb: Callable, w := 270.0, icon_fn := Callable()) -> Button:
	var b := UIKit.button(text, cb, Vector2(w, 44), 17, icon_fn)
	popup_buttons.append([b, cost])
	b.disabled = gold < cost
	return b


func _open_build_popup(k: int) -> void:
	var v := _new_popup("Construir torre", pads[k]["pos"])
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var n := 0
	for id in Data.TOWER_ORDER:
		if not Game.is_tower_unlocked(id):
			continue
		n += 1
		var d: Dictionary = Data.TOWERS[id]
		var st := Game.tower_stats(id, 1)
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 92)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "%s  (%d oro)\n%s" % [d["name"], d["cost"], d["desc"]]
		b.pressed.connect(build_tower.bind(k, id))
		var cost: int = d["cost"]
		var tid: String = id
		var ic := DrawBox.make(Vector2(80, 92), func(ci):
			Art.tower(ci, tid, Vector2(40, 38), 0.95, 1, -PI / 4, ci.t)
			var afford: bool = gold >= cost
			Art.coin(ci, Vector2(22, 78), 7)
			ci.draw_string(ThemeDB.fallback_font, Vector2(31, 84), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffd34e") if afford else Color("#e07a7a")), true)
		b.add_child(ic)
		b.mouse_entered.connect(_build_hover.bind(pads[k]["pos"], st, tid))
		popup_buttons.append([b, cost])
		b.disabled = gold < cost
		grid.add_child(b)
	v.add_child(grid)
	var locked := Data.TOWER_ORDER.size() - n
	if locked > 0:
		v.add_child(UIKit.label("%d torres más en «Torres y poderes»" % locked, 14, UIKit.MUTED))


func _build_hover(pos: Vector2, st: Dictionary, tid: String) -> void:
	Audio.sfx("hover", 0.5)
	if tid == "mine":
		range_preview = {}
		return
	range_preview = {"pos": pos, "r": st["range"]}
	if st.has("min_range"):
		range_preview["min"] = st["min_range"]


func _next_level() -> void:
	Game.selected_level = level_index + 1
	Game.goto("map")


func _open_tower_popup(tw: Tower) -> void:
	var d: Dictionary = Data.TOWERS[tw.id]
	var v := _new_popup("", tw.position)
	selected_tower = tw
	tw.selected = true
	_set_range_preview(tw)
	var head := UIKit.hbox(10)
	var tid := tw.id
	var tl := tw.lvl
	head.add_child(DrawBox.make(Vector2(64, 64), func(ci): Art.tower(ci, tid, Vector2(32, 32), 1.05, tl, -PI / 4, ci.t), true))
	var hv := UIKit.vbox(2)
	hv.add_child(UIKit.label(d["name"], 22, UIKit.GOLD))
	hv.add_child(DrawBox.make(Vector2(120, 20), func(ci):
		for i in 3:
			Art.star(ci, Vector2(10 + i * 22, 10), 8, i < tl)))
	head.add_child(hv)
	v.add_child(head)
	var st := tw.stats
	var info := ""
	match tw.id:
		"barracks":
			info = "Soldados: vida %d · daño %d" % [roundi(st["soldier_hp"]), roundi(st["damage"] * tw.dmg_mult())]
		"banner":
			info = "+%d%% cadencia · +%d%% daño en radio %d" % [roundi(st["buff_rate"] * 100), roundi(st["buff_dmg"] * 100), roundi(st["range"])]
		"mine":
			info = "+%d de oro cada %d s" % [st["gold"], roundi(st["rate"])]
		"arcane":
			info = "Rayo: %d/s (hasta x3) · Alcance %d" % [roundi(st["damage"] * tw.dmg_mult()), roundi(st["range"])]
		_:
			info = "Daño %d · Alcance %d · Cadencia %.1fs" % [roundi(st["damage"] * tw.dmg_mult()), roundi(st["range"]), st["rate"] / tw.rate_mult()]
	if tw.boost > 1.0:
		info += "\nAltar: +30% de daño"
	if tw.buff_dmg > 0.0:
		info += "\nEstandarte: +%d%% daño, +%d%% cadencia" % [roundi(tw.buff_dmg * 100), roundi(tw.buff_rate * 100)]
	v.add_child(UIKit.label(info, 15, UIKit.CREAM))
	if tw.lvl < 3:
		var cost: int = Data.upgrade_cost(tw.id, tw.lvl)
		var row := UIKit.hbox(6)
		var nl := tw.lvl + 1
		row.add_child(DrawBox.make(Vector2(50, 50), func(ci): Art.tower(ci, tid, Vector2(25, 25), 0.8, nl, -PI / 4, ci.t), true))
		row.add_child(_cost_button("Mejorar a nivel %d · %d" % [nl, cost], cost, upgrade_tower.bind(tw), 230, func(ci, c, r): Art.coin(ci, c, r * 0.7)))
		v.add_child(row)
	else:
		var bm := UIKit.button("Nivel máximo", func(): pass, Vector2(286, 44), 17)
		bm.disabled = true
		v.add_child(bm)
	if tw.id not in ["banner", "mine", "barracks", "wind"]:
		var pb := UIKit.button("Objetivo: %s" % Tower.PRIORITY_NAMES[tw.priority], func(): _cycle_priority(tw), Vector2(286, 40), 16, func(ci, c, r): Art.ui_icon(ci, "flag", c, r * 0.8))
		pb.tooltip_text = "Cambia a qué enemigo dispara la torre"
		v.add_child(pb)
	var sb := UIKit.button("Vender  +%d" % tw.sell_value(), sell_tower.bind(tw), Vector2(286, 42), 17, func(ci, c, r): Art.coin(ci, c, r * 0.7))
	if tw.isolated():
		sb.text = "Reubicar  +%d (todo)" % tw.sell_value()
		sb.tooltip_text = "Esta torre ya no alcanza ningún camino: recuperas todo lo invertido."
		v.add_child(UIKit.label("Sin caminos a su alcance", 14, Color("#ff9a7a")))
	v.add_child(sb)


func _cycle_priority(tw: Tower) -> void:
	var i := Tower.PRIORITIES.find(tw.priority)
	tw.priority = Tower.PRIORITIES[(i + 1) % Tower.PRIORITIES.size()]
	_open_tower_popup(tw)


func _open_obstacle_popup(k: int) -> void:
	var o: Dictionary = pads[k]["obstacle"]
	var v := _new_popup("Árbol" if o["type"] == "tree" else "Roca", pads[k]["pos"])
	v.add_child(UIKit.label("Bloquea esta plataforma.", 15, UIKit.CREAM))
	v.add_child(_cost_button("%s · %d" % ["Talar" if o["type"] == "tree" else "Romper", o["cost"]], int(o["cost"]), clear_obstacle.bind(k), 240, func(ci, c, r): Art.coin(ci, c, r * 0.7)))


func _open_altar_popup(k: int) -> void:
	var al: Dictionary = altars[k]
	var v := _new_popup("Altar de poder", al["pos"])
	v.add_child(UIKit.wrap_label("Las torres a su alrededor hacen +30% de daño para el resto de la partida.", 15, 250))
	v.add_child(_cost_button("Activar · %d" % al["cost"], int(al["cost"]), activate_altar.bind(k), 250, func(ci, c, r): Art.coin(ci, c, r * 0.7)))


# ===================================================================== fin de partida
func _finish(won: bool) -> void:
	finished = true
	_close_popup()
	casting = -1
	var res := Game.record_result(level_index, won, lives, kills)
	get_tree().paused = true
	Engine.time_scale = 1.0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Audio.play_music("victoria" if won else "derrota", 0.3, false)

	overlay_ui = ColorRect.new()
	(overlay_ui as ColorRect).color = Color(0, 0, 0, 0.0)
	overlay_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.add_child(overlay_ui)
	overlay_ui.create_tween().tween_property(overlay_ui, "color:a", 0.6, 0.5)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(520, 0)
	var v := UIKit.vbox(10)
	p.add_child(v)
	UIKit.center_in(overlay_ui, p)

	v.add_child(UIKit.title("¡Victoria!" if won else "Derrota", 56))
	var stars_n: int = res["stars"]
	var star_box := DrawBox.make(Vector2(480, 86), func(ci):
		for i in 3:
			var appear: float = clamp((ci.t - 0.4 - i * 0.35) / 0.25, 0.0, 1.0)
			var c := Vector2(240 + (i - 1) * 84, 46 - (8 if i == 1 else 0))
			Art.star(ci, c, 32 if i == 1 else 28, false)
			if i < stars_n and appear > 0.0:
				var sc := 1.0 + (1.0 - appear) * 0.8
				Art.star(ci, c, (32 if i == 1 else 28) * sc, true), true)
	v.add_child(star_box)
	for i in stars_n:
		get_tree().create_timer(0.45 + i * 0.35, true).timeout.connect(func(): Audio.sfx("mejorar", 0.7, 0.0, 0.0))
	if won:
		v.add_child(UIKit.label("Vidas restantes: %d / %d" % [lives, Data.START_LIVES], 20, UIKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		v.add_child(UIKit.label("Llegaste a la oleada %d de %d" % [wave, total_waves], 20, UIKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.label("Enemigos eliminados: %d" % kills, 18, UIKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var gem_row := UIKit.hbox(8)
	gem_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gem_row.add_child(DrawBox.make(Vector2(30, 30), func(ci): Art.gem(ci, Vector2(15, 15), 13)))
	var gtxt := "+%d gemas" % (res["kill_gems"] + res["star_gems"])
	if res["star_gems"] > 0:
		gtxt += "  (%d por estrellas nuevas)" % res["star_gems"]
	gem_row.add_child(UIKit.label(gtxt, 21, Color("#5fe0d0")))
	v.add_child(gem_row)
	if res["first_clear"] and level_index + 1 < Data.LEVELS.size():
		v.add_child(UIKit.label("¡Nuevo nivel desbloqueado: %s!" % Data.LEVELS[level_index + 1]["name"], 18, Color("#9be7a0"), HORIZONTAL_ALIGNMENT_CENTER))
	if res["new_power"] != "":
		var np: String = res["new_power"]
		var prow := UIKit.hbox(10)
		prow.alignment = BoxContainer.ALIGNMENT_CENTER
		prow.add_child(DrawBox.make(Vector2(48, 48), func(ci):
			ci.draw_circle(Vector2(24, 24), 23, Color("#1c140d"))
			ci.draw_arc(Vector2(24, 24), 23, 0, TAU, 32, UIKit.GOLD, 2)
			Art.power_icon(ci, np, Vector2(24, 24), 15, ci.t), true))
		prow.add_child(UIKit.label("¡Nuevo poder: %s!" % Data.POWERS[np]["name"], 20, UIKit.GOLD))
		v.add_child(prow)
	var row := UIKit.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if won and level_index + 1 < Data.LEVELS.size():
		row.add_child(UIKit.button("Siguiente", _next_level, Vector2(150, 52), 20, func(ci, c, r): Art.ui_icon(ci, "play", c, r)))
	row.add_child(UIKit.button("Repetir" if won else "Reintentar", func(): Game.goto("level", level_index), Vector2(160, 52), 20, func(ci, c, r): Art.ui_icon(ci, "retry", c, r)))
	row.add_child(UIKit.button("Mapa", func(): Game.goto("map"), Vector2(140, 52), 20, func(ci, c, r): Art.ui_icon(ci, "map", c, r)))
	v.add_child(row)
	if not won:
		v.add_child(UIKit.wrap_label("Consejo: gasta tus gemas en «Torres y poderes» y prueba otra combinación de torres.", 15, 480, UIKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	elif level_index + 1 >= Data.LEVELS.size():
		v.add_child(UIKit.wrap_label("¡Has derrotado al Dragón y salvado el reino! Intenta conseguir las 3 estrellas en todos los niveles.", 16, 480, UIKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	UIKit.pop_in(p, 0.2)


func _toggle_pause() -> void:
	if finished:
		return
	if overlay_ui:
		overlay_ui.queue_free()
		overlay_ui = null
		get_tree().paused = false
		return
	_close_popup()
	casting = -1
	get_tree().paused = true
	overlay_ui = ColorRect.new()
	(overlay_ui as ColorRect).color = Color(0, 0, 0, 0.55)
	overlay_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.add_child(overlay_ui)
	var p := PanelContainer.new()
	var v := UIKit.vbox(12)
	p.add_child(v)
	UIKit.center_in(overlay_ui, p)
	v.add_child(UIKit.title("Pausa", 48))
	v.add_child(UIKit.button("Continuar", _toggle_pause, Vector2(300, 54), 22, func(ci, c, r): Art.ui_icon(ci, "play", c, r)))
	v.add_child(UIKit.button("Reiniciar nivel", func(): Game.goto("level", level_index), Vector2(300, 54), 22, func(ci, c, r): Art.ui_icon(ci, "retry", c, r)))
	v.add_child(UIKit.button("Salir al mapa", func(): Game.goto("map"), Vector2(300, 54), 22, func(ci, c, r): Art.ui_icon(ci, "map", c, r)))
	UIKit.pop_in(p)


# ===================================================================== HUD
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.theme = Game.theme
	hud.add_child(hud_root)

	var bar := DrawBox.make(Vector2(1280, 56), func(ci):
		ci.draw_rect(Rect2(0, 0, 1280, 54), Color("#2a1d12"))
		ci.draw_rect(Rect2(0, 0, 1280, 27), Color(1, 1, 1, 0.04))
		ci.draw_line(Vector2(0, 54), Vector2(1280, 54), Color("#d9b062"), 3)
		ci.draw_line(Vector2(0, 50), Vector2(1280, 50), Color("#d9b062", 0.35), 1))
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(bar)

	var left := UIKit.hbox(6)
	left.position = Vector2(12, 10)
	left.add_child(DrawBox.make(Vector2(32, 34), func(ci): Art.heart(ci, Vector2(16, 18), 13)))
	lbl_lives = UIKit.label("", 22)
	lbl_lives.custom_minimum_size = Vector2(44, 0)
	left.add_child(lbl_lives)
	left.add_child(DrawBox.make(Vector2(32, 34), func(ci): Art.coin(ci, Vector2(16, 17), 12)))
	lbl_gold = UIKit.label("", 22, Color("#ffd34e"))
	lbl_gold.custom_minimum_size = Vector2(70, 0)
	left.add_child(lbl_gold)
	var wv := UIKit.vbox(0)
	lbl_wave = UIKit.label("", 17)
	wv.add_child(lbl_wave)
	wave_bar = DrawBox.make(Vector2(120, 8), func(ci):
		ci.draw_rect(Rect2(0, 0, 120, 7), Color(0, 0, 0, 0.6))
		ci.draw_rect(Rect2(0, 0, 120 * float(wave) / max(1, total_waves), 7), Color("#e23b4e"))
		ci.draw_rect(Rect2(0, 0, 120, 7), Color("#d9b062", 0.6), false, 1))
	wv.add_child(wave_bar)
	left.add_child(wv)
	hud_root.add_child(left)

	next_preview = DrawBox.make(Vector2(330, 50), _draw_next_preview, true)
	next_preview.position = Vector2(372, 3)
	next_preview.mouse_filter = Control.MOUSE_FILTER_PASS
	next_preview.tooltip_text = "Enemigos de la próxima oleada"
	hud_root.add_child(next_preview)

	var right := UIKit.hbox(6)
	right.position = Vector2(708, 5)
	btn_wave = UIKit.button("¡Empezar!", _on_wave_button, Vector2(270, 44), 17, func(ci, c, r): Art.ui_icon(ci, "swords", c, r * 0.85))
	btn_wave.tooltip_text = "Llama a la siguiente oleada (Espacio). Si la adelantas ganas oro extra."
	right.add_child(btn_wave)
	btn_speed = UIKit.button("x1", _on_speed, Vector2(84, 44), 18, func(ci, c, r): Art.ui_icon(ci, "fast", c, r * 0.7))
	btn_speed.tooltip_text = "Velocidad del juego (F)"
	right.add_child(btn_speed)
	right.add_child(UIKit.button("", _toggle_pause, Vector2(56, 44), 18, func(ci, c, r): Art.ui_icon(ci, "pause", c, r * 0.8)))
	right.add_child(UIKit.button("", func(): Game.goto("map"), Vector2(56, 44), 18, func(ci, c, r): Art.ui_icon(ci, "map", c, r * 0.8)))
	hud_root.add_child(right)

	# poderes
	if powers.size() > 0:
		var pr := UIKit.hbox(8)
		pr.position = Vector2(14, 632)
		for i in powers.size():
			pr.add_child(PowerSlot.new(self, i))
		hud_root.add_child(pr)

	msg_label = UIKit.label("", 19, Color("#fff6dc"), HORIZONTAL_ALIGNMENT_CENTER)
	msg_label.position = Vector2(300, 620)
	msg_label.size = Vector2(700, 80)
	msg_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	msg_label.add_theme_constant_override("outline_size", 7)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(msg_label)

	banner = UIKit.title("", 54)
	banner.position = Vector2(0, 250)
	banner.size = Vector2(1280, 120)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	hud_root.add_child(banner)


func _draw_next_preview(ci: DrawBox) -> void:
	if wave >= total_waves:
		return
	var counts := {}
	var order: Array = []
	for gdef in L["waves"][wave]:
		if not counts.has(gdef[0]):
			order.append(gdef[0])
			counts[gdef[0]] = 0
		counts[gdef[0]] += int(gdef[1])
	var font := ThemeDB.fallback_font
	ci.draw_string(font, Vector2(0, 32), "Próxima:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIKit.MUTED)
	var x := 74.0
	for kind in order:
		var sc := 0.62
		if kind in ["troll", "golem"]:
			sc = 0.38
		elif kind == "dragon":
			sc = 0.3
		EnemyArt.draw(ci, kind, Vector2(x + 12, 44 if kind not in ["bat", "dragon"] else 54), ci.t, Vector2.RIGHT, 0.0, sc)
		ci.draw_string_outline(font, Vector2(x + 22, 46), "x%d" % counts[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
		ci.draw_string(font, Vector2(x + 22, 46), "x%d" % counts[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		x += 58.0
		if x > 300:
			break


func _show_banner(text: String, sub: String) -> void:
	if banner == null:
		return
	banner.text = text + ("\n" + sub if sub != "" else "")
	var tw := banner.create_tween()
	banner.modulate.a = 0.0
	banner.position.y = 230
	tw.tween_property(banner, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(banner, "position:y", 250.0, 0.3).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


func show_message(text: String, time: float) -> void:
	if msg_label:
		msg_label.text = text
	msg_time = time


func _on_wave_button() -> void:
	if finished or get_tree().paused:
		return
	start_next_wave(wave > 0)


func _on_speed() -> void:
	speed = 2 if speed == 1 else (3 if speed == 2 else 1)
	Engine.time_scale = speed
	btn_speed.text = "x%d" % speed


func _update_hud(delta: float) -> void:
	lbl_lives.text = str(lives)
	lbl_gold.text = str(gold)
	lbl_wave.text = "Oleada %d/%d" % [wave, total_waves]
	wave_bar.queue_redraw()
	if wave == 0:
		btn_wave.text = "¡Empezar!"
		btn_wave.disabled = false
	elif wave >= total_waves:
		btn_wave.text = "Última oleada"
		btn_wave.disabled = true
	else:
		var s: int = max(0, ceili(next_wave_timer))
		btn_wave.text = "Oleada en %ds  (+%d)" % [s, int(ceil(max(0.0, next_wave_timer) * 1.2))]
		btn_wave.disabled = false
	for pb in popup_buttons:
		if is_instance_valid(pb[0]):
			(pb[0] as Button).disabled = gold < int(pb[1])
	_place_popup()
	var real: float = delta / maxf(Engine.time_scale, 0.001)
	if msg_time > 0.0:
		msg_time -= real
		msg_label.modulate.a = clamp(msg_time, 0.0, 1.0)
	else:
		msg_label.modulate.a = 0.0
