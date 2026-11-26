class_name LevelLayout
## Genera de forma determinista la disposición de un nivel a partir de sus datos.

const THEMES := {
	"grass": {"ground": Color("#5f9e48"), "ground2": Color("#548d40"), "path": Color("#d8b77a"), "edge": Color("#8a6d40"), "decor": ["flower", "bush", "stone", "grass", "tree_s"]},
	"forest": {"ground": Color("#3d7536"), "ground2": Color("#33662e"), "path": Color("#b8925a"), "edge": Color("#5e4526"), "decor": ["tree", "tree", "pine", "bush", "mushroom", "grass"]},
	"river": {"ground": Color("#55935a"), "ground2": Color("#4a8450"), "path": Color("#cfae73"), "edge": Color("#7d6240"), "decor": ["reed", "flower", "bush", "stone", "tree_s"]},
	"canyon": {"ground": Color("#c47a4a"), "ground2": Color("#b26b3e"), "path": Color("#e8c58f"), "edge": Color("#8c5230"), "decor": ["cactus", "rock", "rock", "bones", "stone"]},
	"ruins": {"ground": Color("#6f7d5a"), "ground2": Color("#63704f"), "path": Color("#c9b48a"), "edge": Color("#6e5f45"), "decor": ["pillar", "broken", "bush", "stone", "grass"]},
	"snow": {"ground": Color("#dfe9f2"), "ground2": Color("#cfdde9"), "path": Color("#a3b4c4"), "edge": Color("#6f8396"), "decor": ["pine_snow", "pine_snow", "ice", "stone_snow"]},
	"swamp": {"ground": Color("#4f5e3a"), "ground2": Color("#455331"), "path": Color("#8a7a55"), "edge": Color("#4f4330"), "decor": ["puddle", "deadtree", "reed", "mushroom", "puddle"]},
	"castle": {"ground": Color("#6b6b70"), "ground2": Color("#5f5f64"), "path": Color("#b9a27a"), "edge": Color("#4a4035"), "decor": ["torch", "crate", "banner", "stone", "broken"]},
}

const RESERVED := [Rect2(0, 620, 300, 100)]   # zona de los botones de poderes


static func _ok_pos(p: Vector2, margin := 34.0) -> bool:
	if p.x < margin or p.x > 1280 - margin or p.y < 56 + margin or p.y > 720 - margin:
		return false
	for r in RESERVED:
		if (r as Rect2).grow(28).has_point(p):
			return false
	return true


static func build(L: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(L["seed"])
	var paths: Array = []
	for wp in L["paths"]:
		paths.append(PathData.from_waypoints(wp))
	var water: PathData = null
	if L.has("water"):
		water = PathData.from_waypoints(L["water"])

	var min_path_dist := func(p: Vector2) -> float:
		var m := INF
		for pd in paths:
			m = min(m, (pd as PathData).dist_to(p))
		return m

	# ---- plataformas: candidatos a ambos lados de cada camino
	var cands: Array = []
	for pd in paths:
		var d := 30.0
		while d < pd.length:
			var pos: Vector2 = pd.sample(d)
			var n: Vector2 = pd.dir_at(d).orthogonal()
			for side in [-1.0, 1.0]:
				for off in [62.0, 78.0]:
					var c: Vector2 = pos + n * side * off
					if _ok_pos(c, 36.0):
						cands.append(c)
			d += 26.0
	var good: Array = []
	for c in cands:
		var md: float = min_path_dist.call(c)
		if md < 57.0:
			continue
		if water and water.dist_to(c) < 56.0:
			continue
		# cobertura: cuántos tramos de camino quedan a 150 px
		var cov := 0
		for pd in paths:
			var dd := 0.0
			while dd < pd.length:
				if pd.sample(dd).distance_to(c) < 150.0:
					cov += 1
				dd += 24.0
		good.append([c, cov + rng.randf() * 4.0])
	good.sort_custom(func(a, b): return a[1] > b[1])
	var pads: Array = []
	var want: int = L["pads"]
	for it in good:
		var c: Vector2 = it[0]
		var ok := true
		for q in pads:
			if c.distance_to(q) < 76.0:
				ok = false
				break
		if ok:
			pads.append(c)
			if pads.size() >= want:
				break

	# ---- obstáculos y sellos sobre plataformas aleatorias
	var idx: Array = range(pads.size())
	for i in range(idx.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = idx[i]
		idx[i] = idx[j]
		idx[j] = tmp
	var obstacles := {}
	var sealed := {}
	var k := 0
	var ob: Dictionary = L["obstacles"]
	for i in int(ob["n"]):
		if k < idx.size():
			obstacles[idx[k]] = {"type": ob["type"], "cost": ob["cost"] + rng.randi_range(0, 2) * 5}
			k += 1
	for s in L["sealed"]:
		for i in int(s["n"]):
			if k < idx.size():
				sealed[idx[k]] = int(s["wave"])
				k += 1

	# ---- elementos especiales en huecos libres
	var taken: Array = pads.duplicate()
	var place := func(count: int, dmin: float, dmax: float, near_pads: bool) -> Array:
		var out: Array = []
		var tries := 0
		while out.size() < count and tries < 4000:
			tries += 1
			var p := Vector2(rng.randf_range(60, 1220), rng.randf_range(110, 680))
			if not _ok_pos(p, 40.0):
				continue
			var md: float = min_path_dist.call(p)
			if md < dmin or md > dmax:
				continue
			if water and water.dist_to(p) < 50.0:
				continue
			var free := true
			for q in taken:
				if p.distance_to(q) < 64.0:
					free = false
					break
			if not free:
				continue
			if near_pads:
				var near := 0
				for q in pads:
					if p.distance_to(q) < 170.0:
						near += 1
				if near < 3:
					continue
			out.append(p)
			taken.append(p)
		return out
	var chests: Array = place.call(int(L["chests"]), 70.0, 400.0, false)
	var altars: Array = place.call(int(L["altars"]), 60.0, 200.0, true)
	var barrels: Array = place.call(int(L["barrels"]), 40.0, 48.0, false)

	# ---- decoración
	var theme: Dictionary = THEMES[L["theme"]]
	var decor: Array = []
	var tries := 0
	while decor.size() < 110 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(0, 1280), rng.randf_range(60, 720))
		if min_path_dist.call(p) < 40.0:
			continue
		if water and water.dist_to(p) < 45.0:
			continue
		var free := true
		for q in taken:
			if p.distance_to(q) < 42.0:
				free = false
				break
		if not free:
			continue
		var types: Array = theme["decor"]
		decor.append({"pos": p, "type": types[rng.randi_range(0, types.size() - 1)], "s": rng.randf_range(0.75, 1.25), "r": rng.randf()})
	decor.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)

	# manchas del suelo
	var blots: Array = []
	for i in 160:
		blots.append([Vector2(rng.randf_range(-20, 1300), rng.randf_range(40, 740)), rng.randf_range(20, 70), rng.randf()])

	return {"paths": paths, "water": water, "pads": pads, "obstacles": obstacles, "sealed": sealed,
		"chests": chests, "altars": altars, "barrels": barrels, "decor": decor, "blots": blots, "theme": theme}
