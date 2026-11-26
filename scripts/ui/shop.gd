extends Control
## Tienda: desbloquear y mejorar torres y poderes con gemas.

var tab := "towers"
var sel_tower := "archer"
var sel_power := "rain"
var gems_lbl: Label
var grid_holder: Control
var detail_holder: Control
var tab_btns := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Game.theme
	Audio.play_music("menu")
	add_child(MenuBackground.new())
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.02, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var back := UIKit.button("Volver", func(): Game.goto("map" if Game.levels_completed() > 0 or Game.selected_level > 0 else "menu"), Vector2(150, 48), 20, func(ci, c, r): Art.ui_icon(ci, "back", c, r))
	back.position = Vector2(28, 22)
	add_child(back)
	var title := UIKit.title("Torres y poderes", 40)
	title.position = Vector2(340, 16)
	title.size = Vector2(600, 60)
	add_child(title)
	var gp := PanelContainer.new()
	gp.position = Vector2(1090, 20)
	var gc := UIKit.counter(func(ci): Art.gem(ci, Vector2(15, 15), 12), str(Game.gems), 22)
	gems_lbl = gc.get_node("Value")
	gp.add_child(gc)
	add_child(gp)

	var tabs := UIKit.hbox(8)
	tabs.position = Vector2(40, 92)
	for it in [["towers", "Torres", "hammer"], ["powers", "Poderes", "swords"]]:
		var key: String = it[0]
		var kind: String = it[2]
		var b := UIKit.button(it[1], func(): _set_tab(key), Vector2(180, 46), 20, func(ci, c, r): Art.ui_icon(ci, kind, c, r))
		tab_btns[key] = b
		tabs.add_child(b)
	add_child(tabs)
	var hint := UIKit.label("Gana gemas eliminando enemigos y consiguiendo estrellas nuevas.", 16, UIKit.MUTED)
	hint.position = Vector2(440, 104)
	add_child(hint)

	grid_holder = Control.new()
	grid_holder.position = Vector2(40, 150)
	add_child(grid_holder)
	detail_holder = Control.new()
	detail_holder.position = Vector2(764, 150)
	add_child(detail_holder)
	_set_tab("towers")


func _set_tab(k: String) -> void:
	tab = k
	for key in tab_btns:
		(tab_btns[key] as Button).modulate = Color.WHITE if key == k else Color(0.6, 0.6, 0.6)
	_rebuild()


func _rebuild() -> void:
	gems_lbl.text = str(Game.gems)
	for c in grid_holder.get_children():
		c.queue_free()
	for c in detail_holder.get_children():
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid_holder.add_child(grid)
	if tab == "towers":
		for id in Data.TOWER_ORDER:
			grid.add_child(_tower_card(id))
		detail_holder.add_child(_tower_detail(sel_tower))
	else:
		for id in Data.POWER_ORDER:
			grid.add_child(_power_card(id))
		detail_holder.add_child(_power_detail(sel_power))


# ================================================================ torres
func _card_base(selected: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(170, 172)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	b.pressed.connect(func(): Audio.sfx("click"))
	if selected:
		var sb: StyleBox = Game.theme.get_stylebox("hover", "Button").duplicate()
		b.add_theme_stylebox_override("normal", sb)
	return b


func _tower_card(id: String) -> Button:
	var d: Dictionary = Data.TOWERS[id]
	var unl := Game.is_tower_unlocked(id)
	var plvl := Game.perm_level(id)
	var b := _card_base(id == sel_tower, _pick.bind("t", id))
	var box := DrawBox.make(Vector2(170, 172), func(ci):
		var lv: int = 1 + min(plvl, 4) / 2
		Art.tower(ci, id, Vector2(85, 66), 1.35, lv, -PI / 4, ci.t)
		if not unl:
			ci.draw_rect(Rect2(10, 10, 150, 112), Color(0, 0, 0, 0.55))
			Art.lock(ci, Vector2(85, 64), 1.4)
		var font := ThemeDB.fallback_font
		ci.draw_string_outline(font, Vector2(0, 128), d["name"], HORIZONTAL_ALIGNMENT_CENTER, 170, 16, 4, Color(0, 0, 0, 0.8))
		ci.draw_string(font, Vector2(0, 128), d["name"], HORIZONTAL_ALIGNMENT_CENTER, 170, 16, UIKit.GOLD if unl else UIKit.MUTED)
		if unl:
			for i in Data.MAX_PERM_LEVEL:
				var pc := Vector2(85 + (i - 2) * 16, 150)
				ci.draw_circle(pc, 5.5, Color("#1c140d"))
				if i < plvl:
					ci.draw_circle(pc, 4.2, Color("#ffd34e"))
		else:
			Art.gem(ci, Vector2(66, 150), 8)
			ci.draw_string(font, Vector2(78, 157), str(d["unlock"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#7ff0e0") if Game.gems >= int(d["unlock"]) else Color("#e07a7a")), true)
	b.add_child(box)
	return b


func _stat_row(v: VBoxContainer, k: String, val: String, col := UIKit.CREAM) -> void:
	var h := UIKit.hbox(8)
	var kl := UIKit.label(k, 16, UIKit.MUTED)
	kl.custom_minimum_size = Vector2(140, 0)
	h.add_child(kl)
	h.add_child(UIKit.wrap_label(val, 16, 296, col))
	v.add_child(h)


func _tower_detail(id: String) -> PanelContainer:
	var d: Dictionary = Data.TOWERS[id]
	var unl := Game.is_tower_unlocked(id)
	var plvl := Game.perm_level(id)
	var st := Game.tower_stats(id, 1)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(490, 550)
	var v := UIKit.vbox(6)
	p.add_child(v)
	v.add_child(UIKit.label(d["name"], 30, UIKit.GOLD))
	var prev := DrawBox.make(Vector2(440, 120), func(ci):
		for lv in 3:
			var c := Vector2(70 + lv * 140, 54)
			ci.draw_circle(c, 46, Color(0, 0, 0, 0.25))
			Art.tower(ci, id, c, 1.45, lv + 1, -PI / 5, ci.t + lv)
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-50, 62), "Nivel %d" % (lv + 1), HORIZONTAL_ALIGNMENT_CENTER, 100, 15, UIKit.MUTED), true)
	v.add_child(prev)
	v.add_child(UIKit.wrap_label(d["desc"], 17, 440))
	_stat_row(v, "Coste", "%d oro" % d["cost"], UIKit.GOLD)
	var tipo := {"phys": "Físico (la armadura lo reduce)", "magic": "Mágico (ignora armadura)", "pierce": "Perforante (½ armadura)", "none": "—"}
	if id == "barracks":
		_stat_row(v, "Soldados", "%d  ·  vida %d  ·  daño %d" % [d["soldiers"], roundi(st["soldier_hp"]), roundi(st["damage"])])
		_stat_row(v, "Reaparición", "%d s" % d["respawn"])
	elif id == "banner":
		_stat_row(v, "Bonificación", "+%d%% cadencia · +%d%% daño" % [roundi(st["buff_rate"] * 100), roundi(st["buff_dmg"] * 100)])
		_stat_row(v, "Radio", "%d" % roundi(st["range"]))
	elif id == "mine":
		_stat_row(v, "Producción", "%d oro cada %d s" % [st["gold"], roundi(st["rate"])])
	else:
		_stat_row(v, "Daño", ("%d por segundo" % roundi(st["damage"])) if id == "arcane" else "%d" % roundi(st["damage"]))
		_stat_row(v, "Alcance", "%d" % roundi(st["range"]))
		if id != "arcane":
			_stat_row(v, "Cadencia", "%.1f s" % st["rate"])
		_stat_row(v, "Tipo de daño", tipo[d["dtype"]])
		_stat_row(v, "Voladores", "Sí" if d["air"] else "No", Color("#9be7a0") if d["air"] else Color("#e07a7a"))
		var extra := ""
		if d.has("splash"): extra = "Explosión de radio %d" % roundi(st["splash"])
		if d.has("slow"): extra = "Ralentiza un %d%% durante %.1f s" % [roundi((1.0 - st["slow"]) * 100), st["slow_time"]]
		if d.has("dot"): extra = "Veneno: %d/s durante %d s" % [roundi(st["dot"]), roundi(d["dot_time"])]
		if d.has("chain"): extra = "Salta a %d enemigos" % st["chain"]
		if d.has("push"): extra = "Empuja %d px hacia atrás" % roundi(st["push"])
		if d.has("min_range"): extra += " · alcance mínimo %d" % roundi(d["min_range"])
		if d.has("ramp"): extra = "Hasta x%d de daño sobre el mismo objetivo" % roundi(d["ramp"])
		if extra != "":
			_stat_row(v, "Especial", extra)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if unl:
		var pips := DrawBox.make(Vector2(440, 26), func(ci):
			ci.draw_string(ThemeDB.fallback_font, Vector2(0, 19), "Mejora permanente", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UIKit.MUTED)
			for i in Data.MAX_PERM_LEVEL:
				var pc := Vector2(200 + i * 28, 13)
				ci.draw_circle(pc, 10, Color("#1c140d"))
				ci.draw_arc(pc, 10, 0, TAU, 20, UIKit.GOLD_DARK, 1.5)
				if i < plvl:
					Art.star(ci, pc, 8, true))
		v.add_child(pips)
		v.add_child(UIKit.label("Cada mejora: +12% daño y +3% alcance", 14, UIKit.MUTED))
		if plvl >= Data.MAX_PERM_LEVEL:
			var bm := UIKit.button("Mejora máxima", func(): pass, Vector2(440, 54), 20)
			bm.disabled = true
			v.add_child(bm)
		else:
			var cost: int = Data.perm_upgrade_cost(id, plvl)
			var b := UIKit.button("Mejorar  (%d gemas)" % cost, func(): _buy(Game.try_perm_upgrade(id)), Vector2(440, 54), 20, func(ci, c, r): Art.gem(ci, c, r * 0.8))
			b.disabled = Game.gems < cost
			v.add_child(b)
	else:
		var cost2: int = d["unlock"]
		var b2 := UIKit.button("Desbloquear  (%d gemas)" % cost2, func(): _buy(Game.try_unlock_tower(id)), Vector2(440, 54), 20, func(ci, c, r): Art.gem(ci, c, r * 0.8))
		b2.disabled = Game.gems < cost2
		v.add_child(b2)
	return p


func _pick(kind: String, id: String) -> void:
	if kind == "t":
		sel_tower = id
	else:
		sel_power = id
	_rebuild()


func _buy(ok: bool) -> void:
	if ok:
		Audio.sfx("mejorar")
		_rebuild()
	else:
		Audio.sfx("error")


# ================================================================ poderes
func _power_card(id: String) -> Button:
	var d: Dictionary = Data.POWERS[id]
	var unl := Game.is_power_unlocked(id)
	var plvl := Game.power_level(id)
	var b := _card_base(id == sel_power, _pick.bind("p", id))
	var box := DrawBox.make(Vector2(170, 172), func(ci):
		ci.draw_circle(Vector2(85, 62), 44, Color("#1c140d"))
		ci.draw_arc(Vector2(85, 62), 44, 0, TAU, 40, UIKit.GOLD if unl else Color("#6c6253"), 3, true)
		Art.power_icon(ci, id, Vector2(85, 62), 30, ci.t)
		if not unl:
			ci.draw_circle(Vector2(85, 62), 44, Color(0, 0, 0, 0.55))
			Art.lock(ci, Vector2(85, 64), 1.4)
		var font := ThemeDB.fallback_font
		ci.draw_string_outline(font, Vector2(0, 130), d["name"], HORIZONTAL_ALIGNMENT_CENTER, 170, 16, 4, Color(0, 0, 0, 0.8))
		ci.draw_string(font, Vector2(0, 130), d["name"], HORIZONTAL_ALIGNMENT_CENTER, 170, 16, UIKit.GOLD if unl else UIKit.MUTED)
		if unl:
			for i in Data.MAX_POWER_LEVEL:
				var pc := Vector2(85 + (i - 1) * 18, 152)
				ci.draw_circle(pc, 6, Color("#1c140d"))
				if i < plvl:
					ci.draw_circle(pc, 4.5, Color("#ffd34e"))
		else:
			ci.draw_string(font, Vector2(0, 156), "Nivel %d" % d["unlock_level"], HORIZONTAL_ALIGNMENT_CENTER, 170, 14, UIKit.MUTED), true)
	b.add_child(box)
	return b


func _power_detail(id: String) -> PanelContainer:
	var d: Dictionary = Data.POWERS[id]
	var unl := Game.is_power_unlocked(id)
	var plvl := Game.power_level(id)
	var pv: Dictionary = Data.power_value(id, plvl)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(490, 550)
	var v := UIKit.vbox(8)
	p.add_child(v)
	v.add_child(UIKit.label(d["name"], 30, UIKit.GOLD))
	var big := DrawBox.make(Vector2(440, 150), func(ci):
		ci.draw_circle(Vector2(210, 75), 66, Color("#1c140d"))
		ci.draw_circle(Vector2(210, 75), 60 + sin(ci.t * 3) * 3, Color(1, 0.85, 0.4, 0.12))
		ci.draw_arc(Vector2(210, 75), 66, 0, TAU, 48, UIKit.GOLD, 3, true)
		Art.power_icon(ci, id, Vector2(210, 75), 46, ci.t), true)
	v.add_child(big)
	v.add_child(UIKit.wrap_label(d["desc"], 17, 440))
	_stat_row(v, "Recarga", "%d s" % roundi(pv["cd"]))
	match id:
		"rain": _stat_row(v, "Efecto", "%d flechas de %d de daño" % [pv["hits"], roundi(pv["dmg"])])
		"freeze": _stat_row(v, "Efecto", "Congela %.1f s" % pv["time"])
		"reinforce": _stat_row(v, "Efecto", "3 caballeros · vida %d · daño %d" % [roundi(pv["hp"]), roundi(pv["dmg"])])
		"meteor": _stat_row(v, "Efecto", "%d de daño + quemadura" % roundi(pv["dmg"]))
		"fury": _stat_row(v, "Efecto", "+60%% de cadencia durante %.1f s" % pv["time"])
		"treasure": _stat_row(v, "Efecto", "+%d de oro" % pv["gold"])
		"smite": _stat_row(v, "Efecto", "%d de daño a %d enemigos" % [roundi(pv["dmg"]), pv["n"]])
	_stat_row(v, "Uso", "Elige hasta %d antes de cada nivel" % Data.MAX_POWER_SLOTS)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if not unl:
		v.add_child(UIKit.label("Se desbloquea al superar el nivel %d" % d["unlock_level"], 18, Color("#e07a7a")))
	else:
		v.add_child(UIKit.label("Mejora: +25%% efecto y -10%% recarga por nivel (%d/%d)" % [plvl, Data.MAX_POWER_LEVEL], 14, UIKit.MUTED))
		if plvl >= Data.MAX_POWER_LEVEL:
			var bm := UIKit.button("Mejora máxima", func(): pass, Vector2(440, 54), 20)
			bm.disabled = true
			v.add_child(bm)
		else:
			var cost: int = Data.power_upgrade_cost(plvl)
			var b := UIKit.button("Mejorar  (%d gemas)" % cost, func(): _buy(Game.try_power_upgrade(id)), Vector2(440, 54), 20, func(ci, c, r): Art.gem(ci, c, r * 0.8))
			b.disabled = Game.gems < cost
			v.add_child(b)
	return p
