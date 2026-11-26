class_name UIKit
## Tema visual generado por código y ayudantes para construir interfaces.

const GOLD := Color("#f2c75c")
const GOLD_DARK := Color("#9a7230")
const CREAM := Color("#f6ead0")
const MUTED := Color("#c9b99a")


static func _rounded_box(w: int, h: int, radius: float, top: Color, bottom: Color, border: Color, bw: float, grain := 0.0, inner := Color(1, 1, 1, 0.0), border2 := Color(0, 0, 0, 0)) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	for y in h:
		for x in w:
			# distancia con signo a un rectángulo redondeado
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var qx: float = abs(px - w / 2.0) - (w / 2.0 - radius)
			var qy: float = abs(py - h / 2.0) - (h / 2.0 - radius)
			var outside := Vector2(max(qx, 0.0), max(qy, 0.0)).length()
			var sd: float = outside + min(max(qx, qy), 0.0) - radius
			var a: float = clamp(0.5 - sd, 0.0, 1.0)
			if a <= 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var k := py / h
			var col := top.lerp(bottom, k)
			if grain > 0.0:
				col = col.lightened(noise.get_noise_2d(x, y * 3.0) * grain)
			if sd > -bw:
				col = border.lerp(border.darkened(0.35), k)
			elif sd > -bw - 1.5 and inner.a > 0.0:
				col = col.lerp(inner, inner.a)
			elif border2.a > 0.0 and sd > -bw - 5.0 and sd < -bw - 3.5:
				col = col.lerp(border2, border2.a)
			col.a *= a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _tex_box(tex: Texture2D, margin: int, pad_x: int, pad_y: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = margin
	s.texture_margin_right = margin
	s.texture_margin_top = margin
	s.texture_margin_bottom = margin
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	var bw := 2.5
	var b_normal := _rounded_box(64, 52, 12, Color("#6b4a2b"), Color("#3a2716"), Color("#d9b062"), bw, 0.06, Color(1, 0.9, 0.6, 0.35))
	var b_hover := _rounded_box(64, 52, 12, Color("#8a6136"), Color("#4d331d"), Color("#ffe08a"), bw, 0.06, Color(1, 0.95, 0.7, 0.5))
	var b_press := _rounded_box(64, 52, 12, Color("#3a2716"), Color("#5a3e22"), Color("#ffe08a"), bw, 0.06)
	var b_dis := _rounded_box(64, 52, 12, Color("#3d3833"), Color("#2c2825"), Color("#6c6253"), bw, 0.03)
	t.set_stylebox("normal", "Button", _tex_box(b_normal, 16, 16, 8))
	t.set_stylebox("hover", "Button", _tex_box(b_hover, 16, 16, 8))
	t.set_stylebox("pressed", "Button", _tex_box(b_press, 16, 16, 9))
	t.set_stylebox("hover_pressed", "Button", _tex_box(b_press, 16, 16, 9))
	t.set_stylebox("disabled", "Button", _tex_box(b_dis, 16, 16, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color("#fff6dc"))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_hover_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color("#8a7f6c"))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.7))
	t.set_constant("outline_size", "Button", 4)

	var panel := _rounded_box(96, 96, 18, Color("#2e2117"), Color("#1c140d"), Color("#d9b062"), 3.0, 0.08, Color(0, 0, 0, 0), Color("#d9b062", 0.45))
	var ps := _tex_box(panel, 26, 22, 18)
	t.set_stylebox("panel", "PanelContainer", ps)
	t.set_stylebox("panel", "Panel", ps)
	var tip := _rounded_box(32, 32, 6, Color("#2a1f16"), Color("#1a130d"), Color("#d9b062"), 1.5)
	t.set_stylebox("panel", "TooltipPanel", _tex_box(tip, 8, 10, 6))
	t.set_color("font_color", "TooltipLabel", CREAM)

	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 4)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)

	var sl := StyleBoxFlat.new()
	sl.bg_color = Color("#1c140d")
	sl.set_corner_radius_all(6)
	sl.border_color = GOLD_DARK
	sl.set_border_width_all(2)
	sl.content_margin_top = 6
	sl.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", sl)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", CREAM)
	t.set_color("font_hover_pressed_color", "CheckBox", Color.WHITE)
	return t


# ---------------------------------------------------------------- widgets
static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 52), font_size: int = 22, icon_fn: Callable = Callable()) -> Button:
	var b := IconButton.new()
	b.text = text
	b.icon_fn = icon_fn
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(cb)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


static func label(text: String, size: int = 20, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l


static func title(text: String, size: int = 48) -> Label:
	var l := label(text, size, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color("#2a1a0a"))
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	return l


static func wrap_label(text: String, size: int, width: float, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, color, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func center_in(parent: Control, child: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	cc.add_child(child)
	return cc


static func icon(size: Vector2, fn: Callable) -> DrawBox:
	return DrawBox.make(size, fn)


static func counter(icon_fn: Callable, text: String, size: int = 22, color: Color = CREAM) -> HBoxContainer:
	var h := hbox(6)
	h.add_child(DrawBox.make(Vector2(30, 30), icon_fn))
	var l := label(text, size, color)
	l.name = "Value"
	h.add_child(l)
	return h


static func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size / 2
	c.modulate.a = 0.0
	c.scale = Vector2(0.92, 0.92)
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.28).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
