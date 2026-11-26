extends Control
## Opciones: volumen, pantalla completa y borrar progreso.

var music_s: HSlider
var sfx_s: HSlider
var fs_c: CheckBox
var music_l: Label
var sfx_l: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Game.theme
	Audio.play_music("menu")
	add_child(MenuBackground.new())
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.02, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(560, 0)
	var v := UIKit.vbox(18)
	p.add_child(v)
	UIKit.center_in(self, p)
	v.add_child(UIKit.title("Opciones", 44))

	music_s = _slider(v, "Música", Game.music_vol)
	music_l = v.get_child(v.get_child_count() - 1).get_node("Val")
	sfx_s = _slider(v, "Efectos", Game.sfx_vol)
	sfx_l = v.get_child(v.get_child_count() - 1).get_node("Val")
	music_s.value_changed.connect(func(_x): _apply())
	sfx_s.value_changed.connect(_on_sfx)

	fs_c = CheckBox.new()
	fs_c.text = "  Pantalla completa"
	fs_c.add_theme_font_size_override("font_size", 22)
	fs_c.button_pressed = Game.fullscreen
	fs_c.toggled.connect(func(_on): _apply())
	v.add_child(fs_c)

	v.add_child(UIKit.label("Controles en partida:  Espacio = oleada · F = velocidad · 1/2/3 = poderes · Esc = pausa", 15, UIKit.MUTED))
	var row := UIKit.hbox(12)
	row.add_child(UIKit.button("Borrar progreso", _ask_reset, Vector2(240, 50), 18))
	row.add_child(UIKit.button("Volver", func(): Game.goto("menu"), Vector2(240, 50), 20, func(ci, c, r): Art.ui_icon(ci, "back", c, r)))
	v.add_child(row)
	UIKit.pop_in(p)


func _slider(v: VBoxContainer, name: String, val: float) -> HSlider:
	var h := UIKit.hbox(14)
	var l := UIKit.label(name, 22)
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 1
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(300, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var vl := UIKit.label("%d%%" % roundi(val * 100), 20, UIKit.GOLD)
	vl.name = "Val"
	h.add_child(vl)
	v.add_child(h)
	return s


func _apply() -> void:
	music_l.text = "%d%%" % roundi(music_s.value * 100)
	sfx_l.text = "%d%%" % roundi(sfx_s.value * 100)
	Game.set_settings(music_s.value, sfx_s.value, fs_c.button_pressed)


func _ask_reset() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Borrar progreso"
	d.dialog_text = "¿Seguro que quieres borrar estrellas, gemas, torres y poderes?"
	d.ok_button_text = "Borrar"
	d.cancel_button_text = "Cancelar"
	add_child(d)
	d.confirmed.connect(func():
		Game.reset_progress()
		Game.goto("menu"))
	d.popup_centered()


func _on_sfx(_x: float) -> void:
	_apply()
	Audio.sfx("moneda")
