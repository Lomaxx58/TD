extends Node
## Capturas de pantalla para revisión visual.

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)
	print("captura ", name)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	var args := OS.get_cmdline_user_args()
	var m = load("res://scripts/main.gd").new()
	add_child(m)
	Game.gems = 140
	Game.stars = {"0": 3, "1": 2, "2": 3, "3": 1, "4": 2}
	Game.unlocked_towers = {}
	for id in Data.TOWER_ORDER:
		Game.unlocked_towers[id] = true
	Game.perm_levels = {"archer": 3, "cannon": 1}
	Game.power_levels = {"rain": 1}
	Game.loadout = ["rain", "freeze", "meteor"]
	await _frames(50)
	if "menus" in args:
		await _shot("01_menu")
		Game.selected_level = 2
		Game.goto("map"); await _frames(40); await _shot("02_mapa")
		Game.goto("shop"); await _frames(40); await _shot("03_tienda")
		Game.main.current._pick("t", "mortar"); await _frames(10); await _shot("03b_tienda_mortero")
		Game.main.current._set_tab("powers"); await _frames(10); await _shot("04_poderes")
		Game.goto("options"); await _frames(40); await _shot("05_opciones")
	if "levels" in args:
		for li in range(8):
			Game.goto("level", li); await _frames(40)
			var lv = Game.main.current
			lv.gold = 5000
			var k := 0
			for i in lv.pads.size():
				if lv.pads[i]["obstacle"] == null and lv.pads[i]["sealed"] == 0 and k < 12:
					lv.build_tower(i, Data.TOWER_ORDER[(k + li) % 12])
					k += 1
			var n := 0
			for tw in lv.towers_node.get_children():
				if n % 3 != 0:
					lv.upgrade_tower(tw)
				if n % 3 == 2:
					lv.upgrade_tower(tw)
				n += 1
			lv._close_popup()
			Engine.time_scale = 2.0
			for w in 3:
				lv.start_next_wave(w > 0)
			await _frames(240)
			Engine.time_scale = 1.0
			await _shot("1%d_nivel%d" % [li, li + 1])
	if "popups" in args:
		Game.goto("level", 2); await _frames(40)
		var lv2 = Game.main.current
		lv2._open_build_popup(3); await _frames(8); await _shot("20_construir")
		lv2.gold = 3000
		lv2.build_tower(5, "archer")
		lv2.upgrade_tower(lv2.pads[5]["tower"])
		await _frames(8); await _shot("21_torre")
		lv2._close_popup()
		lv2.start_next_wave(false)
		await _frames(200)
		lv2.on_power_pressed(0)
		lv2.casting = 0
		await _frames(5); await _shot("22_poder")
		lv2._cast(0, Vector2(400, 300))
		lv2.on_power_pressed(2)
		lv2._cast(2, Vector2(500, 300))
		await _frames(30); await _shot("23_meteorito")
		lv2.lives = 17
		lv2._finish(true)
		await _frames(90); await _shot("24_victoria")
	if "fx" in args:
		Game.goto("level", 0); await _frames(40)
		var lv3 = Game.main.current
		lv3.start_next_wave(false)
		await _frames(260)
		var es: Array = lv3.enemies_node.get_children()
		lv3._cast(2, es[0].position)
		lv3._cast(1, es[es.size() / 2].position)
		lv3._cast(0, es[es.size() - 1].position)
		await _frames(28); await _shot("30_fx_a")
		await _frames(30); await _shot("31_fx_b")
	Game.reset_progress()
	get_tree().quit()
