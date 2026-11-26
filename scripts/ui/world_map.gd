extends Control
## Mapa del reino: selección de nivel, información y elección de poderes.

const NODES := [Vector2(110, 610), Vector2(265, 520), Vector2(165, 385), Vector2(330, 262), Vector2(525, 330), Vector2(610, 180), Vector2(705, 430), Vector2(640, 620)]
const MAP := Rect2(28, 86, 776, 618)

var selected := 0
var hover := -1
var map_box: DrawBox
var info: PanelContainer
var gems_lbl: Label
var t := 0.0
var trail := PackedVector2Array()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Game.theme
	Audio.play_music("menu")
	var bg := ColorRect.new()
	bg.color = Color("#1a120c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var wp := PackedVector2Array(NODES)
	trail = PathData.from_waypoints(wp).pts

	map_box = DrawBox.make(Vector2(1280, 720), _draw_map, true)
	map_box.mouse_filter = Control.MOUSE_FILTER_STOP
	map_box.gui_input.connect(_on_map_input)
	add_child(map_box)

	# barra superior
	var back := UIKit.button("Menú", func(): Game.goto("menu"), Vector2(150, 48), 20, func(ci, c, r): Art.ui_icon(ci, "back", c, r))
	back.position = Vector2(28, 22)
	add_child(back)
	var title := UIKit.title("Mapa del Reino", 40)
	title.position = Vector2(200, 18)
	title.size = Vector2(440, 60)
	add_child(title)
	var shop := UIKit.button("Torres y poderes", func(): Game.goto("shop"), Vector2(250, 48), 19, func(ci, c, r): Art.ui_icon(ci, "hammer", c, r))
	shop.position = Vector2(830, 22)
	add_child(shop)
	var gp := PanelContainer.new()
	gp.position = Vector2(1100, 20)
	var gc := UIKit.counter(func(ci): Art.gem(ci, Vector2(15, 15), 12), str(Game.gems), 22)
	gems_lbl = gc.get_node("Value")
	gp.add_child(gc)
	add_child(gp)

	selected = 0
	for i in Data.LEVELS.size():
		if Game.is_level_unlocked(i):
			selected = i
	if Game.selected_level >= 0 and Game.selected_level < Data.LEVELS.size() and Game.is_level_unlocked(Game.selected_level):
		selected = Game.selected_level
	_build_info()


func _process(delta: float) -> void:
	t += delta


func _node_at(p: Vector2) -> int:
	for i in NODES.size():
		if p.distance_to(NODES[i]) < 34:
			return i
	return -1


func _on_map_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h := _node_at(e.position)
		if h != hover:
			hover = h
			if h >= 0:
				Audio.sfx("hover", 0.6)
			map_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var n := _node_at(e.position)
		if n >= 0:
			Audio.sfx("click")
			if n == selected and Game.is_level_unlocked(n) and e.double_click:
				_play()
				return
			selected = n
			Game.selected_level = n
			_build_info()


func _play() -> void:
	if not Game.is_level_unlocked(selected):
		Audio.sfx("error")
		return
	Game.selected_level = selected
	Game.save_game()
	Game.goto("level", selected)


# ================================================================ panel de información
func _build_info() -> void:
	if info:
		info.queue_free()
	info = PanelContainer.new()
	info.position = Vector2(826, 86)
	info.custom_minimum_size = Vector2(428, 618)
	add_child(info)
	var v := UIKit.vbox(8)
	info.add_child(v)
	var L: Dictionary = Data.LEVELS[selected]
	var unlocked := Game.is_level_unlocked(selected)

	var head := UIKit.hbox(8)
	var name_l := UIKit.label("%d. %s" % [selected + 1, L["name"]], 26, UIKit.GOLD)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	var st := Game.get_stars(selected)
	head.add_child(DrawBox.make(Vector2(96, 34), func(ci): Art.stars_row(ci, Vector2(48, 18), 13, st)))
	v.add_child(head)

	var lay: Dictionary = LevelLayout.build(L)
	var prev := DrawBox.make(Vector2(380, 170), func(ci): _draw_preview(ci, L, lay), true)
	prev.clip_contents = true
	v.add_child(prev)
	v.add_child(UIKit.wrap_label(L["desc"], 15, 380, UIKit.CREAM))
	v.add_child(UIKit.label("%d oleadas  ·  Oro inicial: %d" % [L["waves"].size(), L["gold"]], 15, UIKit.MUTED))

	# enemigos
	v.add_child(UIKit.label("Enemigos", 17, UIKit.GOLD))
	var seen_before := {}
	for i in selected:
		for w in Data.LEVELS[i]["waves"]:
			for gdef in w:
				seen_before[gdef[0]] = true
	var kinds: Array = []
	for w in L["waves"]:
		for gdef in w:
			if not gdef[0] in kinds:
				kinds.append(gdef[0])
	var row := UIKit.hbox(2)
	for k in kinds:
		var is_new: bool = not seen_before.has(k)
		var kk: String = k
		var box := DrawBox.make(Vector2(44, 52), func(ci): _draw_enemy_icon(ci, kk, is_new), true)
		box.tooltip_text = Data.ENEMIES[k]["name"] + ("  (¡nuevo!)" if is_new else "")
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(box)
	v.add_child(row)

	# poderes
	var pw_title := UIKit.label("Poderes para la partida (máx. %d)" % Data.MAX_POWER_SLOTS, 17, UIKit.GOLD)
	v.add_child(pw_title)
	var prow := UIKit.hbox(6)
	for pid in Data.POWER_ORDER:
		prow.add_child(_power_toggle(pid))
	v.add_child(prow)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var play := UIKit.button("¡A la batalla!" if unlocked else "Bloqueado", _play, Vector2(380, 60), 26, func(ci, c, r): Art.ui_icon(ci, "swords", c, r))
	play.disabled = not unlocked
	if not unlocked:
		play.tooltip_text = "Consigue al menos 1 estrella en el nivel anterior"
	v.add_child(play)
	UIKit.pop_in(info)


func _power_toggle(pid: String) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(50, 50)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	var unl := Game.is_power_unlocked(pid)
	var p: Dictionary = Data.POWERS[pid]
	b.disabled = not unl
	b.button_pressed = pid in Game.valid_loadout()
	b.tooltip_text = "%s\n%s" % [p["name"], p["desc"]] if unl else "%s\nSe desbloquea al superar el nivel %d" % [p["name"], p["unlock_level"]]
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ic := DrawBox.make(Vector2(50, 50), func(ci):
		if b.button_pressed:
			ci.draw_rect(Rect2(3, 3, 44, 44), Color("#f2c75c", 0.25))
		Art.power_icon(ci, pid, Vector2(25, 25), 15, ci.t)
		if not unl:
			ci.draw_rect(Rect2(3, 3, 44, 44), Color(0, 0, 0, 0.55))
			Art.lock(ci, Vector2(25, 27), 0.8)
		elif b.button_pressed:
			ci.draw_rect(Rect2(2, 2, 46, 46), Color("#ffe08a"), false, 2.5), true)
	b.add_child(ic)
	b.toggled.connect(func(on: bool):
		Audio.sfx("click")
		var lo := Game.valid_loadout()
		if on and not pid in lo:
			if lo.size() >= Data.MAX_POWER_SLOTS:
				b.set_pressed_no_signal(false)
				Audio.sfx("error")
				return
			lo.append(pid)
		elif not on:
			lo.erase(pid)
		Game.loadout = lo
		Game.save_game())
	return b


func _draw_enemy_icon(ci: DrawBox, kind: String, is_new: bool) -> void:
	ci.draw_circle(Vector2(22, 26), 20, Color(0, 0, 0, 0.3))
	var sc := 0.85
	if kind in ["troll", "golem"]:
		sc = 0.5
	elif kind == "dragon":
		sc = 0.38
	EnemyArt.draw(ci, kind, Vector2(22, 42 if kind != "dragon" else 52), ci.t, Vector2.RIGHT, 0.0, sc)
	if is_new:
		ci.draw_string(ThemeDB.fallback_font, Vector2(0, 50), "¡nuevo!", HORIZONTAL_ALIGNMENT_CENTER, 44, 11, Color("#7dff9a"))


func _draw_preview(ci: DrawBox, L: Dictionary, lay: Dictionary) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	var th: Dictionary = lay["theme"]
	ci.draw_rect(r, th["ground"])
	var sc := Vector2(r.size.x / 1280.0, r.size.y / 664.0)
	var tf := func(p: Vector2) -> Vector2: return Vector2(p.x * sc.x, (p.y - 56) * sc.y)
	if lay["water"]:
		var wpts := PackedVector2Array()
		for p in lay["water"].pts:
			wpts.append(tf.call(p))
		ci.draw_polyline(wpts, Color("#3f7fbf"), 12)
	var k := 0
	for pd in lay["paths"]:
		var pts := PackedVector2Array()
		for p in pd.pts:
			pts.append(tf.call(p))
		ci.draw_polyline(pts, th["edge"], 9)
		ci.draw_polyline(pts, th["path"], 6)
		k += 1
	for p in lay["pads"]:
		ci.draw_circle(tf.call(p), 4, Color("#8d877c"))
	# enemigos animados recorriendo el primer camino
	var main_p: PathData = lay["paths"][0]
	for i in 3:
		var d := fmod(ci.t * 90.0 + i * main_p.length / 3.0, main_p.length)
		ci.draw_circle(tf.call(main_p.sample(d)), 3.5, Color("#e23b4e"))
	ci.draw_rect(r, Color("#d9b062"), false, 2)


# ================================================================ dibujo del mapa
func _draw_map(ci: DrawBox) -> void:
	t = ci.t
	var r := MAP
	# pergamino
	ci.draw_rect(r.grow(10), Color("#5a3d22"))
	ci.draw_rect(r.grow(6), Color("#c99a3c"))
	ci.draw_rect(r, Color("#e9d6a8"))
	for i in 24:
		var k := i / 24.0
		ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * k, r.size.x, r.size.y / 24 + 1), Color("#d8c08a", 0.15 * absf(sin(k * 7.0))))
	for i in 40:
		var p := r.position + Vector2(fmod(i * 173.0, r.size.x), fmod(i * 97.0, r.size.y))
		ci.draw_circle(p, 18 + (i % 5) * 6, Color("#c9ab72", 0.10))
	# mar al oeste/sur
	ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, 420), r.position + Vector2(40, 470), r.position + Vector2(20, 560), r.position + Vector2(0, 618)]), Color("#8fb6c9", 0.6))
	# regiones
	_region_grass(ci, NODES[0])
	_region_forest(ci, NODES[1])
	_region_river(ci)
	_region_canyon(ci, NODES[3])
	_region_ruins(ci, NODES[4])
	_region_snow(ci, NODES[5])
	_region_swamp(ci, NODES[6])
	_region_castle(ci, NODES[7])
	# sendero
	for i in range(0, trail.size() - 1, 3):
		var a := trail[i]
		ci.draw_circle(a, 3.2, Color("#7a4a22", 0.85))
	# rosa de los vientos
	var cr := r.position + Vector2(r.size.x - 70, r.size.y - 70)
	for i in 4:
		var a2 := TAU * i / 4.0 - PI / 2
		ci.draw_colored_polygon(PackedVector2Array([cr + Vector2.from_angle(a2) * 34, cr + Vector2.from_angle(a2 + 0.4) * 9, cr + Vector2.from_angle(a2 - 0.4) * 9]), Color("#7a4a22") if i == 0 else Color("#a07a4a"))
	ci.draw_arc(cr, 22, 0, TAU, 24, Color("#7a4a22"), 1.5)
	# nodos
	for i in NODES.size():
		_draw_node(ci, i)
	ci.draw_rect(r, Color("#5a3d22"), false, 3)


func _draw_node(ci: DrawBox, i: int) -> void:
	var p: Vector2 = NODES[i]
	var unl := Game.is_level_unlocked(i)
	var st := Game.get_stars(i)
	var is_sel := i == selected
	var is_next := unl and st == 0
	if is_sel:
		ci.draw_circle(p, 42 + sin(t * 4) * 2, Color("#fff2b0", 0.35))
	if is_next:
		var fl := p + Vector2(18, -54)
		ci.draw_line(fl, fl + Vector2(0, 30), Color("#4a3520"), 3)
		var w := sin(t * 5) * 3
		ci.draw_colored_polygon(PackedVector2Array([fl, fl + Vector2(22, 6 + w), fl + Vector2(0, 14)]), Color("#e23b4e"))
	ci.draw_circle(p + Vector2(0, 4), 30, Color(0, 0, 0, 0.3))
	var base: Color = LevelLayout.THEMES[Data.LEVELS[i]["theme"]]["ground"] if unl else Color("#7a7468")
	ci.draw_circle(p, 30, Color("#5a3d22"))
	ci.draw_circle(p, 27, Color("#d9b062") if unl else Color("#8a8070"))
	ci.draw_circle(p, 22, base.darkened(0.1))
	if unl:
		var font := ThemeDB.fallback_font
		var s := str(i + 1)
		ci.draw_string_outline(font, p + Vector2(-20, 9), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 26, 6, Color("#2a1a0a"))
		ci.draw_string(font, p + Vector2(-20, 9), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 26, Color("#fff6dc"))
		Art.stars_row(ci, p + Vector2(0, 40), 9, st)
	else:
		Art.lock(ci, p + Vector2(0, 2), 1.0)
	if i == hover:
		ci.draw_arc(p, 33, 0, TAU, 32, Color.WHITE, 2.5, true)


func _tree(ci: CanvasItem, p: Vector2, s: float, col := Color("#3d7536")) -> void:
	ci.draw_line(p, p + Vector2(0, 8) * s, Color("#5a3d22"), 3 * s)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -16) * s, p + Vector2(9, 2) * s, p + Vector2(-9, 2) * s]), col)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -24) * s, p + Vector2(7, -8) * s, p + Vector2(-7, -8) * s]), col.lightened(0.1))


func _mount(ci: CanvasItem, p: Vector2, s: float, col: Color, snow := false) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-26, 14) * s, p + Vector2(0, -22) * s, p + Vector2(26, 14) * s]), col)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -22) * s, p + Vector2(26, 14) * s, p + Vector2(6, 14) * s]), col.darkened(0.2))
	if snow:
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -9) * s, p + Vector2(0, -22) * s, p + Vector2(9, -9) * s, p + Vector2(3, -6) * s, p + Vector2(-3, -10) * s]), Color.WHITE)


func _region_grass(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p + Vector2(10, -10), 70, Color("#9cc46a", 0.35))
	for o in [Vector2(-50, -40), Vector2(60, -20), Vector2(40, 40)]:
		ci.draw_arc(p + o, 16, PI, TAU, 12, Color("#6a8f3a"), 2)


func _region_forest(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p + Vector2(20, -10), 80, Color("#5a8a3a", 0.3))
	for o in [Vector2(-60, -30), Vector2(-40, 30), Vector2(50, -50), Vector2(70, 10), Vector2(30, 50), Vector2(-10, -60), Vector2(90, -30)]:
		_tree(ci, p + o, 1.0)


func _region_river(ci: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for i in 30:
		var y := MAP.position.y + i * (MAP.size.y / 29.0)
		pts.append(Vector2(215 + sin(i * 0.5) * 30 - i * 2, y))
	ci.draw_polyline(pts, Color("#6a9cc0", 0.75), 10, true)
	ci.draw_polyline(pts, Color("#a8cce0", 0.6), 3, true)


func _region_canyon(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p + Vector2(0, -10), 75, Color("#d08a5a", 0.3))
	for o in [Vector2(-55, -20), Vector2(60, -35), Vector2(45, 30), Vector2(-40, 40)]:
		_mount(ci, p + o, 0.9, Color("#b2643a"))


func _region_ruins(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p, 70, Color("#9aa07a", 0.3))
	for o in [Vector2(-50, -20), Vector2(55, -25), Vector2(40, 40), Vector2(-45, 35)]:
		ci.draw_rect(Rect2(p + o + Vector2(-5, -18), Vector2(10, 22)), Color("#a8a090"))
		ci.draw_rect(Rect2(p + o + Vector2(-8, -22), Vector2(16, 5)), Color("#8a8270"))


func _region_snow(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p, 80, Color("#ffffff", 0.35))
	for o in [Vector2(-70, -10), Vector2(-30, -40), Vector2(40, -30), Vector2(80, 0), Vector2(60, 50)]:
		_mount(ci, p + o, 1.2, Color("#8a9aaa"), true)


func _region_swamp(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p, 75, Color("#5a6a3a", 0.35))
	for o in [Vector2(-50, -20), Vector2(40, -40), Vector2(55, 30), Vector2(-30, 45)]:
		ci.draw_circle(p + o, 14, Color("#4a6a5a", 0.6))
		ci.draw_line(p + o + Vector2(14, 0), p + o + Vector2(18, -16), Color("#3a2a1a"), 2)


func _region_castle(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p, 70, Color("#7a6a6a", 0.25))
	var c := p + Vector2(70, -10)
	ci.draw_rect(Rect2(c + Vector2(-22, -14), Vector2(44, 26)), Color("#6a6070"))
	for k in 3:
		ci.draw_rect(Rect2(c + Vector2(-26 + k * 20, -30), Vector2(12, 42)), Color("#7a7080"))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-26 + k * 20, -30), c + Vector2(-20 + k * 20, -42), c + Vector2(-14 + k * 20, -30)]), Color("#7a1f2e"))
	# silueta del dragón
	var d := p + Vector2(-40 + sin(t * 0.8) * 20, -60)
	var f := sin(t * 5) * 6
	ci.draw_colored_polygon(PackedVector2Array([d, d + Vector2(-18, -10 - f), d + Vector2(-8, 2), d + Vector2(8, 2), d + Vector2(18, -10 - f)]), Color("#4a1010", 0.8))
