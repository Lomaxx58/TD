extends Node
## Test automático: valida mapas y juega todos los niveles con un bot.

const UNLOCKS := [["archer"], ["archer", "cannon", "frost"], ["archer", "cannon", "frost", "poison"],
	["archer", "cannon", "frost", "poison", "barracks", "tesla"],
	["archer", "cannon", "frost", "poison", "barracks", "tesla", "banner", "mortar"],
	["archer", "cannon", "frost", "poison", "barracks", "tesla", "banner", "mortar", "mine", "wind"],
	["archer", "cannon", "frost", "poison", "barracks", "tesla", "banner", "mortar", "mine", "wind", "sniper"],
	["archer", "cannon", "frost", "poison", "barracks", "tesla", "banner", "mortar", "mine", "wind", "sniper", "arcane"]]
const PERM := [0, 0, 1, 1, 2, 2, 3, 3]

var only := -1
var skill := 1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("level="):
			only = int(a.substr(6))
		if a.begins_with("skill="):
			skill = float(a.substr(6))
	_validate()
	var m = load("res://scripts/main.gd").new()
	add_child(m)
	await _frames(3)
	await _run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _validate() -> void:
	var errors := 0
	for li in Data.LEVELS.size():
		var L: Dictionary = Data.LEVELS[li]
		var lay := LevelLayout.build(L)
		var pads: Array = lay["pads"]
		if pads.size() < int(L["pads"]) - 2:
			print("AVISO nivel %d: solo %d/%d plataformas" % [li + 1, pads.size(), L["pads"]])
		for p in pads:
			for pd in lay["paths"]:
				if (pd as PathData).dist_to(p) < 50.0:
					print("ERR nivel %d: plataforma %s pisa el camino" % [li + 1, p])
					errors += 1
		var nsealed: int = lay["sealed"].size()
		var nobs: int = lay["obstacles"].size()
		print("nivel %d: plataformas=%d obst=%d sellos=%d cofres=%d altares=%d barriles=%d longitud=%s" % [li + 1, pads.size(), nobs, nsealed, lay["chests"].size(), lay["altars"].size(), lay["barrels"].size(), str(lay["paths"].map(func(x): return int(x.length)))])
	print("VALIDACION: %d errores" % errors)


func _run() -> void:
	Game.reset_progress()
	for scr in ["menu", "map", "shop", "options"]:
		Game.goto(scr)
		await _frames(30)
		print("pantalla %s OK" % scr)
	for li in Data.LEVELS.size():
		if only >= 0 and li != only:
			continue
		# progresión realista
		Game.stars = {}
		for k in li:
			Game.stars[str(k)] = 3
		Game.unlocked_towers = {}
		for id in UNLOCKS[li]:
			Game.unlocked_towers[id] = true
		Game.perm_levels = {}
		for id in Data.TOWER_ORDER:
			Game.perm_levels[id] = PERM[li]
		Game.loadout = []
		for pid in Data.POWER_ORDER:
			if Game.is_power_unlocked(pid):
				Game.loadout.append(pid)
		Game.loadout = Game.loadout.slice(max(0, Game.loadout.size() - 3))
		Game.goto("level", li)
		await _frames(40)
		var lv = Game.main.current
		var ticks := 0
		while not lv.finished and ticks < 40000:
			ticks += 1
			Engine.time_scale = 4.0
			await get_tree().process_frame
			if ticks % 12 != 0:
				continue
			for ch in lv.chests:
				if not ch["opened"]:
					ch["opened"] = true
					lv.gold += ch["gold"]
			if lv.wave == 0 or (lv.next_wave_timer > 0 and lv.next_wave_timer < 6 and lv._alive_count() < 4):
				lv.start_next_wave(lv.wave > 0)
			_bot(lv)
			var lg: Array = lv.get_meta("lives_log", [])
			if lg.size() < lv.wave and "debug" in OS.get_cmdline_user_args():
				var desc: Array = []
				for tw in lv.towers_node.get_children():
					desc.append("%s%d@%d,%d%s" % [tw.id, tw.lvl, tw.position.x, tw.position.y, "(X)" if tw.isolated() else ""])
				print("  oleada %d vidas %d oro %d estados %s torres %s" % [lv.wave, lv.lives, lv.gold, str(lv.path_state), str(desc)])
			if lg.size() < lv.wave:
				lg.append(lv.lives)
				lv.set_meta("lives_log", lg)
		print("   vidas por oleada: ", lv.get_meta("lives_log", []))
		print("nivel %d (%s): %s vidas=%d oleada=%d/%d oro=%d bajas=%d torres=%d t=%ds" % [li + 1, lv.L["name"], "GANA" if lv.lives > 0 else "PIERDE", lv.lives, lv.wave, lv.total_waves, lv.gold, lv.kills, lv.towers_node.get_child_count(), int(lv.clock)])
		await _frames(5)
	Engine.time_scale = 1.0
	Game.reset_progress()
	get_tree().quit()


func _coverage(lv, p: Vector2, r: float) -> int:
	var n := 0
	for i in lv.paths.size():
		if lv.path_state[i] != "active" and lv.path_state[i] != "soon":
			continue
		var pd: PathData = lv.paths[i]
		var d := 0.0
		while d < pd.length:
			if pd.sample(d).distance_to(p) < r:
				n += 1
			d += 25.0
	return n


func _bot(lv) -> void:
	# poderes
	for i in lv.powers.size():
		var pw: Dictionary = lv.powers[i]
		if pw["cd_left"] > 0.0:
			continue
		var alive: Array = lv.enemies_node.get_children().filter(func(e): return not e.dead)
		if alive.size() < 5 and not alive.any(func(e): return e.boss):
			continue
		if Data.POWERS[pw["id"]]["target"]:
			var best: Vector2 = alive[0].position
			var bn := 0
			for e in alive:
				var n := 0
				for e2 in alive:
					if e.position.distance_to(e2.position) < 100:
						n += 1
				if n > bn:
					bn = n
					best = e.position
			lv._cast(i, best)
		else:
			lv._cast(i, Vector2.ZERO)
	# barriles
	for k in lv.barrels.size():
		if lv.barrels[k]["cd"] <= 0.0:
			var n2 := 0
			for e in lv.enemies_node.get_children():
				if not e.dead and not e.flying and e.position.distance_to(lv.barrels[k]["pos"]) < lv.BARREL_R:
					n2 += 1
			if n2 >= 3:
				lv._explode_barrel(k)
	# vender torres que se han quedado sin camino
	for tw in lv.towers_node.get_children():
		if tw.id != "mine" and tw.id != "banner" and _coverage(lv, tw.position, tw.get_range()) == 0:
			lv.sell_tower(tw)
			return
	# elegir tipo de torre según lo que viene
	var upcoming := {}
	for w in range(lv.wave, min(lv.wave + 2, lv.total_waves)):
		for gdef in lv.L["waves"][w]:
			upcoming[gdef[0]] = upcoming.get(gdef[0], 0) + int(gdef[1])
	var armored: int = upcoming.get("golem", 0) * 4 + upcoming.get("knight", 0) + upcoming.get("troll", 0) * 6 + upcoming.get("dragon", 0) * 8
	var air: int = upcoming.get("bat", 0) + upcoming.get("dragon", 0) * 10
	var magic := ["frost", "poison", "tesla", "arcane"].filter(func(x): return Game.is_tower_unlocked(x))
	var anti_air := ["archer", "tesla", "sniper", "frost", "arcane"].filter(func(x): return Game.is_tower_unlocked(x))
	var general := ["archer", "cannon", "barracks", "tesla", "mortar", "poison"].filter(func(x): return Game.is_tower_unlocked(x))
	var towers: Array = lv.towers_node.get_children()
	var useful := towers.filter(func(x): return _coverage(lv, x.position, x.get_range()) > 0)
	var free: Array = []
	for k in lv.pads.size():
		var pad: Dictionary = lv.pads[k]
		if pad["tower"] == null and pad["sealed"] == 0:
			free.append([k, _coverage(lv, pad["pos"], 150.0)])
	free.sort_custom(func(a, b): return a[1] > b[1])
	var want := 3 + int(lv.wave * 1.4 * skill) + (3 if lv.path_state.has("soon") else 0)
	if free.size() > 0 and free[0][1] >= 3 and (useful.size() < want or useful.size() < 4):
		var k: int = free[0][0]
		if lv.pads[k]["obstacle"] != null:
			lv.clear_obstacle(k)
			return
		var pool: Array = general
		var r := randf()
		if magic.size() > 0 and r < clamp(armored / 25.0, 0.0, 0.6):
			pool = magic
		elif air > 6 and r < 0.8:
			pool = anti_air
		var id: String = pool[randi() % pool.size()]
		if Game.is_tower_unlocked("mine") and towers.size() == 3 and not towers.any(func(x): return x.id == "mine"):
			id = "mine"
		if Game.is_tower_unlocked("banner") and towers.size() == 7 and not towers.any(func(x): return x.id == "banner"):
			id = "banner"
		lv.build_tower(k, id)
		return
	for al in range(lv.altars.size()):
		if not lv.altars[al]["active"] and lv.gold > lv.altars[al]["cost"] + 80:
			lv.activate_altar(al)
			return
	var best = null
	for tw in useful:
		if tw.lvl < 3 and (best == null or tw.lvl < best.lvl):
			best = tw
	if best:
		lv.upgrade_tower(best)
