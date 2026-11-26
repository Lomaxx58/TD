extends Node
## Datos estáticos: torres, enemigos, poderes y niveles.

const START_LIVES := 20
const MAP_RECT := Rect2(0, 56, 1280, 664)
const PATH_WIDTH := 44.0

const TOWER_ORDER := ["archer", "cannon", "frost", "poison", "barracks", "tesla",
	"banner", "mortar", "mine", "wind", "sniper", "arcane"]

## type: phys (la armadura lo reduce) / magic (ignora armadura) / none
const TOWERS := {
	"archer": {"name": "Arqueros", "desc": "Disparo rápido a un objetivo. Alcanza a voladores.",
		"cost": 70, "damage": 14.0, "range": 150.0, "rate": 0.6, "air": true, "dtype": "phys",
		"proj_speed": 560.0, "color": Color("#7cc36a"), "unlock": 0, "sfx": "arco"},
	"cannon": {"name": "Cañón", "desc": "Proyectil explosivo con daño en área. No alcanza a voladores.",
		"cost": 110, "damage": 34.0, "range": 135.0, "rate": 1.7, "air": false, "dtype": "phys",
		"splash": 65.0, "proj_speed": 380.0, "color": Color("#e0884a"), "unlock": 20, "sfx": "canon"},
	"frost": {"name": "Mago de hielo", "desc": "Magia helada que ralentiza. Ignora la armadura.",
		"cost": 90, "damage": 8.0, "range": 135.0, "rate": 0.9, "air": true, "dtype": "magic",
		"slow": 0.5, "slow_time": 1.8, "proj_speed": 450.0, "color": Color("#6cc7f0"), "unlock": 30, "sfx": "hielo"},
	"poison": {"name": "Alquimista", "desc": "Frascos de veneno: daño continuo acumulable (x3). Ignora armadura.",
		"cost": 100, "damage": 4.0, "range": 140.0, "rate": 1.0, "air": true, "dtype": "magic",
		"dot": 9.0, "dot_time": 4.0, "proj_speed": 380.0, "color": Color("#9be15d"), "unlock": 40, "sfx": "veneno"},
	"barracks": {"name": "Cuartel", "desc": "Envía 3 soldados que bloquean y combaten a los enemigos de tierra.",
		"cost": 100, "damage": 9.0, "range": 130.0, "rate": 0.8, "air": false, "dtype": "phys",
		"soldiers": 3, "soldier_hp": 130.0, "respawn": 10.0, "color": Color("#d9534f"), "unlock": 50, "sfx": "espada"},
	"tesla": {"name": "Torre de rayos", "desc": "El rayo salta entre varios enemigos. Ignora armadura.",
		"cost": 140, "damage": 24.0, "range": 140.0, "rate": 1.3, "air": true, "dtype": "magic",
		"chain": 3, "chain_range": 110.0, "color": Color("#f4d35e"), "unlock": 60, "sfx": "rayo"},
	"banner": {"name": "Estandarte", "desc": "No ataca: las torres cercanas disparan más rápido y hacen más daño.",
		"cost": 120, "damage": 0.0, "range": 140.0, "rate": 1.0, "air": false, "dtype": "none",
		"buff_rate": 0.2, "buff_dmg": 0.15, "color": Color("#e8b04a"), "unlock": 70, "sfx": "mejorar"},
	"mortar": {"name": "Mortero", "desc": "Alcance enorme y gran explosión, pero lento y no dispara de cerca.",
		"cost": 150, "damage": 70.0, "range": 320.0, "rate": 3.3, "air": false, "dtype": "phys",
		"splash": 85.0, "min_range": 100.0, "proj_speed": 300.0, "color": Color("#b08968"), "unlock": 80, "sfx": "mortero"},
	"mine": {"name": "Mina de oro", "desc": "No ataca: produce oro cada pocos segundos.",
		"cost": 130, "damage": 0.0, "range": 0.0, "rate": 10.0, "air": false, "dtype": "none",
		"gold": 14, "color": Color("#ffd34e"), "unlock": 90, "sfx": "moneda"},
	"wind": {"name": "Torre de viento", "desc": "Ráfagas que empujan a todos los enemigos cercanos hacia atrás.",
		"cost": 130, "damage": 6.0, "range": 125.0, "rate": 2.4, "air": true, "dtype": "magic",
		"push": 50.0, "color": Color("#a8e6cf"), "unlock": 100, "sfx": "viento"},
	"sniper": {"name": "Ballesta pesada", "desc": "Mucho alcance y daño. Atraviesa la mitad de la armadura.",
		"cost": 150, "damage": 110.0, "range": 280.0, "rate": 2.6, "air": true, "dtype": "pierce",
		"proj_speed": 900.0, "color": Color("#c084fc"), "unlock": 110, "sfx": "ballesta"},
	"arcane": {"name": "Ojo arcano", "desc": "Rayo continuo cuyo daño se triplica si mantiene el mismo objetivo.",
		"cost": 170, "damage": 28.0, "range": 150.0, "rate": 0.1, "air": true, "dtype": "magic",
		"ramp": 3.0, "color": Color("#ff6ad5"), "unlock": 130, "sfx": "arcano"},
}

const ENEMIES := {
	"goblin": {"name": "Goblin", "hp": 45.0, "speed": 62.0, "gold": 5, "lives": 1, "radius": 11.0, "atk": 6.0},
	"wolf": {"name": "Lobo", "hp": 34.0, "speed": 112.0, "gold": 5, "lives": 1, "radius": 11.0, "atk": 5.0},
	"orc": {"name": "Orco", "hp": 190.0, "speed": 42.0, "gold": 12, "lives": 2, "radius": 15.0, "atk": 14.0},
	"knight": {"name": "Caballero oscuro", "hp": 140.0, "speed": 50.0, "gold": 11, "lives": 1, "radius": 13.0, "armor": 8.0, "atk": 12.0},
	"bat": {"name": "Murciélago", "hp": 40.0, "speed": 88.0, "gold": 6, "lives": 1, "radius": 11.0, "flying": true, "atk": 0.0},
	"shaman": {"name": "Chamán", "hp": 110.0, "speed": 48.0, "gold": 14, "lives": 1, "radius": 12.0, "heal": 28.0, "atk": 6.0},
	"spider": {"name": "Araña madre", "hp": 120.0, "speed": 60.0, "gold": 10, "lives": 1, "radius": 14.0, "brood": 3, "atk": 9.0},
	"spiderling": {"name": "Arañita", "hp": 22.0, "speed": 95.0, "gold": 1, "lives": 1, "radius": 7.0, "atk": 3.0},
	"golem": {"name": "Gólem de piedra", "hp": 520.0, "speed": 32.0, "gold": 30, "lives": 3, "radius": 20.0, "armor": 14.0, "atk": 25.0},
	"troll": {"name": "Rey Troll", "hp": 2000.0, "speed": 28.0, "gold": 120, "lives": 6, "radius": 24.0, "armor": 6.0, "boss": true, "atk": 40.0},
	"dragon": {"name": "Dragón ancestral", "hp": 4400.0, "speed": 30.0, "gold": 300, "lives": 12, "radius": 30.0, "armor": 10.0, "boss": true, "flying": true, "atk": 0.0},
}

const POWER_ORDER := ["rain", "freeze", "reinforce", "meteor", "fury", "treasure", "smite"]
const POWERS := {
	"rain": {"name": "Lluvia de flechas", "desc": "Una lluvia de flechas castiga una zona durante 2 segundos.",
		"cd": 30.0, "target": true, "radius": 110.0, "unlock_level": 1, "sfx": "lluvia_flechas"},
	"freeze": {"name": "Ventisca", "desc": "Congela por completo a los enemigos de una gran zona durante 3 s.",
		"cd": 45.0, "target": true, "radius": 190.0, "unlock_level": 2, "sfx": "congelar"},
	"reinforce": {"name": "Refuerzos", "desc": "Tres caballeros bajan al camino y bloquean durante 18 s.",
		"cd": 35.0, "target": true, "radius": 60.0, "unlock_level": 3, "sfx": "refuerzos"},
	"meteor": {"name": "Meteorito", "desc": "Un meteorito arrasa una zona y deja el suelo ardiendo.",
		"cd": 60.0, "target": true, "radius": 100.0, "unlock_level": 4, "sfx": "meteorito"},
	"fury": {"name": "Furia de batalla", "desc": "Todas tus torres atacan un 60% más rápido durante 8 s.",
		"cd": 70.0, "target": false, "radius": 0.0, "unlock_level": 5, "sfx": "furia"},
	"treasure": {"name": "Tesoro real", "desc": "El rey te envía oro al instante.",
		"cd": 80.0, "target": false, "radius": 0.0, "unlock_level": 6, "sfx": "tesoro"},
	"smite": {"name": "Ira divina", "desc": "Rayos del cielo golpean a los 5 enemigos más fuertes.",
		"cd": 75.0, "target": false, "radius": 0.0, "unlock_level": 7, "sfx": "ira_divina"},
}
const MAX_POWER_SLOTS := 3
const MAX_PERM_LEVEL := 5
const MAX_POWER_LEVEL := 3

var LEVELS: Array = []


func _init() -> void:
	LEVELS = _build_levels()


func perm_upgrade_cost(id: String, lvl: int) -> int:
	return 15 * (lvl + 1) + int(TOWERS[id]["unlock"] / 6)


func power_upgrade_cost(lvl: int) -> int:
	return [30, 50, 80][clamp(lvl, 0, 2)]


func upgrade_cost(id: String, lvl: int) -> int:
	var base: int = TOWERS[id]["cost"]
	return int(base * (0.8 if lvl == 1 else 1.15))


func power_value(id: String, plvl: int) -> Dictionary:
	var m := 1.0 + 0.25 * plvl
	var cd: float = POWERS[id]["cd"] * (1.0 - 0.1 * plvl)
	match id:
		"rain": return {"cd": cd, "dmg": 26.0 * m, "hits": 16}
		"freeze": return {"cd": cd, "time": 3.0 * (1.0 + 0.15 * plvl)}
		"reinforce": return {"cd": cd, "hp": 220.0 * m, "dmg": 16.0 * m, "time": 18.0}
		"meteor": return {"cd": cd, "dmg": 420.0 * m, "burn": 25.0 * m}
		"fury": return {"cd": cd, "time": 8.0 * (1.0 + 0.15 * plvl), "rate": 0.6}
		"treasure": return {"cd": cd, "gold": int(100 * m)}
		"smite": return {"cd": cd, "dmg": 320.0 * m, "n": 5}
	return {"cd": cd}


# --- grupo de oleada: [tipo, cantidad, intervalo, ruta, retraso]
func g(type: String, count: int, interval: float = 1.0, route: int = 0, delay: float = 0.0) -> Array:
	return [type, count, interval, route, delay]


func _p(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in arr:
		out.append(Vector2(q[0], q[1]))
	return out


func _build_levels() -> Array:
	var L: Array = []

	L.append({
		"name": "Pradera Verde", "theme": "grass", "music": "nivel1", "seed": 11,
		"desc": "Un camino serpenteante entre colinas. Aprende a colocar y mejorar tus torres.",
		"gold": 200, "hp_mult": 1.0, "pads": 16,
		"paths": [_p([[-40, 180], [200, 170], [330, 260], [300, 420], [420, 570], [640, 570], [730, 420], [640, 300], [760, 170], [980, 190], [1060, 360], [1000, 520], [1120, 610], [1330, 590]])],
		"routes": [[[1, 0]]],
		"obstacles": {"n": 2, "type": "tree", "cost": 25}, "sealed": [], "chests": 1, "altars": 0, "barrels": 1,
		"waves": [
			[g("goblin", 8, 1.2)],
			[g("goblin", 10, 1.0), g("wolf", 5, 0.7, 0, 6)],
			[g("wolf", 12, 0.6), g("goblin", 8, 0.9, 0, 3)],
			[g("orc", 4, 2.5), g("goblin", 12, 0.7, 0, 2)],
			[g("goblin", 18, 0.5), g("orc", 4, 2.0, 0, 4), g("wolf", 8, 0.5, 0, 10)],
			[g("orc", 8, 1.6), g("wolf", 14, 0.4, 0, 5), g("goblin", 15, 0.4, 0, 10)],
		],
	})

	L.append({
		"name": "Bosque Sombrío", "theme": "forest", "music": "nivel2", "seed": 22,
		"desc": "En la oleada 4 se abrirá una segunda entrada por el norte. ¡Prepárate para reorganizar tus defensas!",
		"gold": 220, "hp_mult": 1.1, "pads": 18,
		"paths": [
			_p([[-40, 560], [180, 590], [320, 480], [300, 300], [420, 170], [620, 190], [700, 360], [620, 510], [760, 610], [960, 570], [1040, 400], [1180, 320], [1330, 330]]),
			_p([[870, -40], [870, 110], [800, 250], [700, 360], [620, 510], [760, 610], [960, 570], [1040, 400], [1180, 320], [1330, 330]]),
		],
		"routes": [[[1, 0]], [[4, 1]]],
		"obstacles": {"n": 5, "type": "tree", "cost": 35}, "sealed": [], "chests": 1, "altars": 0, "barrels": 1,
		"waves": [
			[g("goblin", 12, 0.9)],
			[g("wolf", 10, 0.6), g("goblin", 8, 0.8, 0, 4)],
			[g("orc", 5, 2.0), g("goblin", 10, 0.6, 0, 3)],
			[g("goblin", 12, 0.7, 1), g("wolf", 10, 0.6, 0, 2)],
			[g("knight", 6, 1.6, 0), g("goblin", 14, 0.5, 1)],
			[g("orc", 6, 1.8, 1), g("wolf", 16, 0.4, 0, 3)],
			[g("knight", 8, 1.3, 0), g("orc", 6, 1.6, 1, 2), g("goblin", 20, 0.35, 0, 8)],
			[g("troll", 1, 1.0, 0), g("wolf", 20, 0.35, 1, 2), g("orc", 8, 1.3, 0, 6)],
		],
	})

	L.append({
		"name": "Vado del Río", "theme": "river", "music": "nivel3", "seed": 33,
		"desc": "Dos caminos cruzan el río por puentes. Los murciélagos vuelan y las arañas se dividen al morir.",
		"gold": 240, "hp_mult": 1.12, "pads": 20,
		"water": _p([[580, -40], [610, 180], [540, 400], [630, 560], [590, 760]]),
		"paths": [
			_p([[-40, 200], [250, 160], [420, 240], [700, 220], [860, 140], [1040, 200], [1100, 380], [1330, 420]]),
			_p([[-40, 570], [260, 610], [420, 500], [720, 520], [880, 630], [1040, 570], [1100, 380], [1330, 420]]),
		],
		"routes": [[[1, 0]], [[1, 1]]],
		"obstacles": {"n": 4, "type": "rock", "cost": 40}, "sealed": [], "chests": 2, "altars": 0, "barrels": 3,
		"waves": [
			[g("goblin", 10, 0.9, 0), g("goblin", 10, 0.9, 1, 3)],
			[g("bat", 8, 0.9, 0), g("wolf", 10, 0.6, 1)],
			[g("spider", 4, 2.0, 0), g("goblin", 12, 0.6, 1)],
			[g("orc", 5, 2.0, 1), g("bat", 10, 0.7, 0, 2)],
			[g("knight", 6, 1.5, 0), g("spider", 5, 1.6, 1)],
			[g("bat", 14, 0.5, 1), g("wolf", 16, 0.4, 0)],
			[g("orc", 8, 1.4, 0), g("knight", 8, 1.3, 1), g("spider", 4, 2.0, 0, 8)],
			[g("troll", 1, 1.0, 1), g("bat", 16, 0.45, 0), g("spider", 6, 1.2, 1, 5)],
		],
	})

	L.append({
		"name": "Desfiladero Rojo", "theme": "canyon", "music": "nivel4", "seed": 44,
		"desc": "Los derrumbes cambian el camino: norte en las oleadas 1-3, sur en las 4-6 y otra vez norte al final.",
		"gold": 320, "hp_mult": 1.15, "pads": 20,
		"paths": [
			_p([[-40, 380], [160, 380], [270, 240], [460, 150], [700, 170], [860, 260], [1020, 200], [1160, 300], [1330, 380]]),
			_p([[-40, 380], [160, 380], [280, 530], [480, 630], [720, 610], [860, 500], [1020, 580], [1160, 470], [1330, 380]]),
		],
		"routes": [[[1, 0], [4, 1], [7, 0]]],
		"obstacles": {"n": 4, "type": "rock", "cost": 45}, "sealed": [], "chests": 1, "altars": 0, "barrels": 3,
		"waves": [
			[g("goblin", 14, 0.8)],
			[g("wolf", 14, 0.5), g("knight", 3, 2.0, 0, 4)],
			[g("orc", 6, 1.6), g("shaman", 2, 4.0, 0, 2)],
			[g("goblin", 16, 0.5), g("knight", 4, 1.6, 0, 5)],
			[g("bat", 12, 0.6), g("shaman", 3, 3.0, 0, 2), g("orc", 5, 1.8, 0, 4)],
			[g("knight", 10, 1.1), g("wolf", 14, 0.4, 0, 6)],
			[g("orc", 10, 1.2), g("shaman", 4, 2.5, 0, 1), g("spider", 4, 2.0, 0, 8)],
			[g("bat", 18, 0.4), g("knight", 10, 1.0, 0, 4)],
			[g("troll", 2, 6.0), g("orc", 10, 1.0, 0, 2), g("shaman", 4, 2.5, 0, 4)],
		],
	})

	L.append({
		"name": "Ruinas Antiguas", "theme": "ruins", "music": "nivel5", "seed": 55,
		"desc": "Una espiral hacia el santuario. Activa los altares y aprovecha las plataformas selladas. ¡Llegan gólems!",
		"gold": 260, "hp_mult": 1.65, "pads": 22,
		"paths": [_p([[-40, 120], [400, 110], [900, 120], [1160, 220], [1180, 450], [1000, 625], [600, 645], [260, 585], [190, 400], [320, 260], [640, 250], [880, 330], [860, 470], [640, 480]])],
		"routes": [[[1, 0]]],
		"obstacles": {"n": 3, "type": "rock", "cost": 45}, "sealed": [{"wave": 3, "n": 2}, {"wave": 6, "n": 2}],
		"chests": 1, "altars": 2, "barrels": 2,
		"waves": [
			[g("goblin", 16, 0.7)],
			[g("knight", 6, 1.4), g("wolf", 10, 0.5, 0, 4)],
			[g("golem", 1, 1.0), g("goblin", 14, 0.5, 0, 2)],
			[g("shaman", 4, 2.5), g("orc", 6, 1.6, 0, 1)],
			[g("bat", 16, 0.5), g("spider", 5, 1.5, 0, 4)],
			[g("golem", 2, 5.0), g("knight", 10, 1.0, 0, 2)],
			[g("orc", 12, 1.0), g("shaman", 5, 2.0, 0, 2)],
			[g("spider", 8, 1.2), g("bat", 16, 0.45, 0, 4)],
			[g("golem", 3, 4.0), g("knight", 12, 0.9, 0, 3), g("shaman", 4, 2.0, 0, 5)],
			[g("troll", 2, 8.0), g("golem", 2, 6.0, 0, 4), g("orc", 12, 0.9, 0, 2)],
		],
	})

	L.append({
		"name": "Cumbres Heladas", "theme": "snow", "music": "nivel6", "seed": 66,
		"desc": "Las avalanchas alternan el camino cada dos oleadas. Construye a ambos lados o adapta tus torres a tiempo.",
		"gold": 290, "hp_mult": 1.5, "pads": 22,
		"paths": [
			_p([[300, -40], [300, 140], [180, 280], [260, 430], [480, 470], [620, 610], [820, 650], [1000, 570], [1100, 400], [1330, 380]]),
			_p([[300, -40], [300, 140], [460, 220], [700, 200], [880, 290], [770, 430], [900, 500], [1000, 570], [1100, 400], [1330, 380]]),
		],
		"routes": [[[1, 0], [3, 1], [5, 0], [7, 1], [9, 0]]],
		"obstacles": {"n": 4, "type": "rock", "cost": 50}, "sealed": [], "chests": 2, "altars": 1, "barrels": 2,
		"waves": [
			[g("wolf", 16, 0.5)],
			[g("goblin", 18, 0.5), g("knight", 4, 1.5, 0, 4)],
			[g("orc", 8, 1.3), g("bat", 10, 0.6, 0, 3)],
			[g("knight", 10, 1.0), g("shaman", 3, 2.5, 0, 3)],
			[g("golem", 2, 5.0), g("wolf", 20, 0.35, 0, 2)],
			[g("bat", 20, 0.4), g("spider", 6, 1.2, 0, 3)],
			[g("orc", 12, 0.9), g("shaman", 5, 2.0, 0, 2), g("knight", 8, 1.0, 0, 6)],
			[g("golem", 3, 4.0), g("wolf", 24, 0.3, 0, 4)],
			[g("troll", 1, 1.0), g("knight", 14, 0.8, 0, 2), g("bat", 16, 0.4, 0, 6)],
			[g("troll", 2, 6.0), g("golem", 3, 4.0, 0, 3), g("orc", 14, 0.8, 0, 5)],
		],
	})

	L.append({
		"name": "Pantano Maldito", "theme": "swamp", "music": "nivel7", "seed": 77,
		"desc": "Tres entradas se abren poco a poco: oeste desde el inicio, sur en la oleada 3 y norte en la 6.",
		"gold": 300, "hp_mult": 1.75, "pads": 22,
		"paths": [
			_p([[-40, 300], [200, 340], [380, 260], [560, 320], [700, 420], [900, 400], [1080, 300], [1330, 280]]),
			_p([[420, 760], [440, 600], [560, 520], [700, 420], [900, 400], [1080, 300], [1330, 280]]),
			_p([[990, -40], [960, 120], [800, 200], [640, 170], [560, 320], [700, 420], [900, 400], [1080, 300], [1330, 280]]),
		],
		"routes": [[[1, 0]], [[3, 1]], [[6, 2]]],
		"obstacles": {"n": 5, "type": "tree", "cost": 45}, "sealed": [{"wave": 4, "n": 2}], "chests": 2, "altars": 1, "barrels": 3,
		"waves": [
			[g("spider", 4, 1.6, 0), g("goblin", 12, 0.6, 0, 3)],
			[g("wolf", 16, 0.45, 0), g("bat", 8, 0.7, 0, 4)],
			[g("spider", 6, 1.3, 1), g("orc", 6, 1.5, 0)],
			[g("shaman", 4, 2.2, 0), g("knight", 8, 1.2, 1)],
			[g("golem", 2, 5.0, 0), g("spider", 8, 1.0, 1, 2)],
			[g("bat", 18, 0.45, 2), g("orc", 10, 1.1, 0, 2)],
			[g("knight", 12, 0.9, 1), g("shaman", 5, 2.0, 2), g("spider", 8, 1.0, 0, 4)],
			[g("golem", 3, 4.0, 2), g("wolf", 24, 0.3, 1, 2)],
			[g("troll", 2, 8.0, 0), g("spider", 10, 0.9, 1, 2), g("bat", 16, 0.4, 2, 4)],
			[g("golem", 4, 3.5, 1), g("troll", 2, 6.0, 2, 4), g("shaman", 6, 1.8, 0, 2), g("knight", 14, 0.8, 0, 8)],
		],
	})

	L.append({
		"name": "Fortaleza del Dragón", "theme": "castle", "music": "nivel8", "seed": 88,
		"desc": "La batalla final. Dos entradas cuyas salidas cambian durante el asedio... y el Dragón ancestral.",
		"gold": 360, "hp_mult": 1.6, "pads": 24,
		"paths": [
			_p([[-40, 160], [220, 180], [400, 300], [640, 360], [820, 240], [1000, 270], [1110, 160], [1330, 150]]),
			_p([[-40, 160], [220, 180], [400, 300], [640, 360], [820, 480], [1000, 460], [1110, 580], [1330, 590]]),
			_p([[-40, 590], [220, 560], [400, 440], [640, 360], [820, 240], [1000, 270], [1110, 160], [1330, 150]]),
			_p([[-40, 590], [220, 560], [400, 440], [640, 360], [820, 480], [1000, 460], [1110, 580], [1330, 590]]),
		],
		"routes": [[[1, 0], [5, 1], [9, 0]], [[3, 2], [7, 3], [11, 2]]],
		"obstacles": {"n": 4, "type": "rock", "cost": 50}, "sealed": [{"wave": 5, "n": 2}], "chests": 2, "altars": 2, "barrels": 3,
		"waves": [
			[g("goblin", 14, 0.6, 0), g("wolf", 10, 0.5, 0, 5)],
			[g("knight", 8, 1.2, 0), g("bat", 10, 0.6, 0, 3)],
			[g("orc", 8, 1.3, 1), g("goblin", 18, 0.4, 0)],
			[g("shaman", 4, 2.0, 0), g("knight", 8, 1.1, 1, 2)],
			[g("golem", 2, 5.0, 0), g("spider", 6, 1.3, 1)],
			[g("bat", 20, 0.4, 1), g("wolf", 20, 0.35, 0)],
			[g("troll", 1, 1.0, 0), g("orc", 10, 1.0, 1, 2)],
			[g("golem", 3, 4.0, 1), g("shaman", 6, 1.8, 0), g("knight", 12, 0.9, 0, 4)],
			[g("spider", 10, 0.9, 0), g("bat", 20, 0.35, 1, 2)],
			[g("troll", 2, 6.0, 1), g("golem", 3, 4.0, 0, 2)],
			[g("knight", 16, 0.7, 0), g("orc", 14, 0.8, 1), g("shaman", 6, 1.6, 1, 4)],
			[g("dragon", 1, 1.0, 0), g("troll", 2, 8.0, 1, 6), g("golem", 3, 4.0, 0, 10), g("bat", 20, 0.4, 1, 14)],
		],
	})
	return L
