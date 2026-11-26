extends Control
## Menú inicial.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Game.theme
	Audio.play_music("menu")
	add_child(MenuBackground.new())

	var emblem := DrawBox.make(Vector2(1280, 200), _draw_title, true)
	emblem.position = Vector2(0, 14)
	add_child(emblem)

	var panel := PanelContainer.new()
	panel.position = Vector2(90, 262)
	var col := UIKit.vbox(14)
	panel.add_child(col)
	add_child(panel)
	var items := [
		["Jugar", "sword", func(): Game.goto("map")],
		["Torres y poderes", "hammer", func(): Game.goto("shop")],
		["Opciones", "gear", func(): Game.goto("options")],
		["Salir", "door", func(): get_tree().quit()],
	]
	for i in items.size():
		var it: Array = items[i]
		var kind: String = it[1]
		var b := UIKit.button(it[0], it[2], Vector2(330, 62), 26, func(ci, c, r): Art.ui_icon(ci, kind, c, r))
		col.add_child(b)
	UIKit.pop_in(panel, 0.15)

	var stats := PanelContainer.new()
	stats.position = Vector2(860, 650)
	var row := UIKit.hbox(18)
	stats.add_child(row)
	row.add_child(UIKit.counter(func(ci): Art.gem(ci, Vector2(15, 15), 12), "%d" % Game.gems, 20))
	row.add_child(UIKit.counter(func(ci): Art.star(ci, Vector2(15, 15), 13, true), "%d/%d" % [Game.total_stars(), Data.LEVELS.size() * 3], 20))
	row.add_child(UIKit.counter(func(ci): Art.ui_icon(ci, "flag", Vector2(15, 15), 12), "%d/%d niveles" % [Game.levels_completed(), Data.LEVELS.size()], 20))
	add_child(stats)
	stats.position = Vector2(1280 - 24, 720 - 24) - Vector2(400, 50)
	var ver := UIKit.label("v2.0", 14, UIKit.MUTED)
	ver.position = Vector2(14, 694)
	add_child(ver)


func _draw_title(ci: DrawBox) -> void:
	var c := Vector2(640, 52)
	var t := ci.t
	# escudo y espadas detrás del título
	for sgn in [-1.0, 1.0]:
		var a := Vector2(sgn * 120, 40)
		ci.draw_line(c + Vector2(-sgn * 70, -40), c + a, Color("#c8d0d8", 0.85), 6)
		ci.draw_line(c + a + Vector2(-sgn * 10, -16), c + a + Vector2(sgn * 14, 14), Color("#c99a3c"), 7)
	var sh := PackedVector2Array([c + Vector2(-44, -44), c + Vector2(44, -44), c + Vector2(41, 12), c + Vector2(0, 50), c + Vector2(-41, 12)])
	ci.draw_colored_polygon(sh, Color("#7a1f2e"))
	var o := sh.duplicate()
	o.append(sh[0])
	ci.draw_polyline(o, Color("#f2c75c"), 5, true)
	Art.tower(ci, "archer", c + Vector2(0, -4), 1.0, 3, -PI / 2, t)
	var font := ThemeDB.fallback_font
	var txt := "TORRES DEL REINO"
	var fs := 76
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(640 - w / 2, 172)
	ci.draw_string_outline(font, p + Vector2(0, 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color(0, 0, 0, 0.5))
	ci.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color("#3a1d08"))
	ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffd86a"))
	var shine := fmod(t * 0.35, 1.6) - 0.3
	ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, clamp(0.35 - absf(shine - 0.5) * 0.8, 0.0, 0.35)))
	var sub := "Defiende el reino de las hordas"
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	ci.draw_string_outline(font, Vector2(640 - sw / 2, 208), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.7))
	ci.draw_string(font, Vector2(640 - sw / 2, 208), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#f6ead0"))
