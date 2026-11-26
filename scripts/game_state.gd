extends Node
## Estado persistente del jugador, ajustes y navegación.

const SAVE_PATH := "user://partida.json"

var gems: int = 0
var stars: Dictionary = {}
var unlocked_towers: Dictionary = {"archer": true}
var perm_levels: Dictionary = {}
var power_levels: Dictionary = {}
var loadout: Array = []
var music_vol := 0.7
var sfx_vol := 0.8
var fullscreen := false
var seen_intro := {}

var theme: Theme
var main: Node = null
var selected_level := 0


func _ready() -> void:
	load_game()
	theme = UIKit.make_theme()
	Audio.set_volumes(music_vol, sfx_vol)
	_apply_window()


# ---------------------------------------------------------------- progreso
func get_stars(i: int) -> int:
	return int(stars.get(str(i), 0))


func total_stars() -> int:
	var t := 0
	for k in stars:
		t += int(stars[k])
	return t


func is_level_unlocked(i: int) -> bool:
	return i == 0 or get_stars(i - 1) > 0


func levels_completed() -> int:
	var n := 0
	for i in Data.LEVELS.size():
		if get_stars(i) > 0:
			n += 1
	return n


func is_tower_unlocked(id: String) -> bool:
	return unlocked_towers.get(id, false)


func is_power_unlocked(id: String) -> bool:
	var lvl: int = Data.POWERS[id]["unlock_level"]
	return get_stars(lvl - 1) > 0


func perm_level(id: String) -> int:
	return int(perm_levels.get(id, 0))


func power_level(id: String) -> int:
	return int(power_levels.get(id, 0))


func stars_for_lives(lives: int) -> int:
	if lives >= Data.START_LIVES - 2:
		return 3
	if lives >= Data.START_LIVES / 2:
		return 2
	return 1 if lives > 0 else 0


func record_result(level: int, won: bool, lives: int, kills: int) -> Dictionary:
	var s := stars_for_lives(lives) if won else 0
	var prev := get_stars(level)
	var new_stars: int = max(0, s - prev)
	var kill_gems := int(kills / (3 if won else 5))
	var star_gems := new_stars * 15
	if s > prev:
		stars[str(level)] = s
	gems += kill_gems + star_gems
	var new_power := ""
	if won and prev == 0:
		for pid in Data.POWER_ORDER:
			if int(Data.POWERS[pid]["unlock_level"]) == level + 1:
				new_power = pid
				if loadout.size() < Data.MAX_POWER_SLOTS:
					loadout.append(pid)
	save_game()
	return {"stars": s, "first_clear": won and prev == 0, "new_stars": new_stars,
		"kill_gems": kill_gems, "star_gems": star_gems, "new_power": new_power}


func try_unlock_tower(id: String) -> bool:
	var cost: int = Data.TOWERS[id]["unlock"]
	if is_tower_unlocked(id) or gems < cost:
		return false
	gems -= cost
	unlocked_towers[id] = true
	save_game()
	return true


func try_perm_upgrade(id: String) -> bool:
	var lvl := perm_level(id)
	if not is_tower_unlocked(id) or lvl >= Data.MAX_PERM_LEVEL:
		return false
	var cost: int = Data.perm_upgrade_cost(id, lvl)
	if gems < cost:
		return false
	gems -= cost
	perm_levels[id] = lvl + 1
	save_game()
	return true


func try_power_upgrade(id: String) -> bool:
	var lvl := power_level(id)
	if not is_power_unlocked(id) or lvl >= Data.MAX_POWER_LEVEL:
		return false
	var cost: int = Data.power_upgrade_cost(lvl)
	if gems < cost:
		return false
	gems -= cost
	power_levels[id] = lvl + 1
	save_game()
	return true


func valid_loadout() -> Array:
	var out: Array = []
	for p in loadout:
		if Data.POWERS.has(p) and is_power_unlocked(p) and not p in out and out.size() < Data.MAX_POWER_SLOTS:
			out.append(p)
	return out


## Estadísticas de una torre con mejoras permanentes (p) y nivel en partida (lvl).
func tower_stats(id: String, lvl: int = 1) -> Dictionary:
	var d: Dictionary = Data.TOWERS[id].duplicate()
	var p := perm_level(id)
	var lvl_mult: float = [1.0, 1.0, 1.6, 2.4][lvl]
	var dm: float = (1.0 + 0.12 * p) * lvl_mult
	d["damage"] = d["damage"] * dm
	d["range"] = d["range"] * (1.0 + 0.03 * p) * (1.0 + 0.12 * (lvl - 1))
	if id != "mine" and id != "arcane":
		d["rate"] = d["rate"] * pow(0.9, lvl - 1)
	if d.has("chain"):
		d["chain"] = int(d["chain"]) + (lvl - 1)
	if d.has("splash"):
		d["splash"] = d["splash"] * (1.0 + 0.1 * (lvl - 1))
	if d.has("slow_time"):
		d["slow_time"] = d["slow_time"] + 0.3 * (lvl - 1)
		d["slow"] = d["slow"] - 0.05 * (lvl - 1)
	if d.has("dot"):
		d["dot"] = d["dot"] * dm
	if d.has("soldier_hp"):
		d["soldier_hp"] = d["soldier_hp"] * (1.0 + 0.45 * (lvl - 1)) * (1.0 + 0.12 * p)
	if d.has("buff_rate"):
		d["buff_rate"] = [0.0, 0.2, 0.3, 0.4][lvl] + 0.02 * p
		d["buff_dmg"] = [0.0, 0.15, 0.22, 0.3][lvl] + 0.02 * p
	if d.has("gold"):
		d["gold"] = int([0, 14, 24, 36][lvl] * (1.0 + 0.1 * p))
	if d.has("push"):
		d["push"] = 50.0 + 15.0 * (lvl - 1) + 3.0 * p
	return d


# ---------------------------------------------------------------- ajustes
func set_settings(music: float, sfx_v: float, fs: bool) -> void:
	music_vol = music
	sfx_vol = sfx_v
	fullscreen = fs
	Audio.set_volumes(music_vol, sfx_vol)
	_apply_window()
	save_game()


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


# ---------------------------------------------------------------- guardado
func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": 2, "gems": gems, "stars": stars, "unlocked_towers": unlocked_towers,
		"perm_levels": perm_levels, "power_levels": power_levels, "loadout": loadout,
		"music_vol": music_vol, "sfx_vol": sfx_vol, "fullscreen": fullscreen, "seen_intro": seen_intro,
	}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	gems = int(d.get("gems", 0))
	stars = d.get("stars", {})
	unlocked_towers = d.get("unlocked_towers", {"archer": true})
	unlocked_towers["archer"] = true
	perm_levels = d.get("perm_levels", {})
	power_levels = d.get("power_levels", {})
	loadout = d.get("loadout", [])
	music_vol = float(d.get("music_vol", 0.7))
	sfx_vol = float(d.get("sfx_vol", 0.8))
	fullscreen = bool(d.get("fullscreen", false))
	seen_intro = d.get("seen_intro", {})
	# las partidas de la versión 1 tenían 6 niveles con otro diseño: se conservan estrellas y gemas


func reset_progress() -> void:
	gems = 0
	stars = {}
	unlocked_towers = {"archer": true}
	perm_levels = {}
	power_levels = {}
	loadout = []
	seen_intro = {}
	save_game()


# ---------------------------------------------------------------- navegación
func goto(screen: String, arg = null) -> void:
	if main:
		main.call_deferred("goto", screen, arg)
