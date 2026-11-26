class_name PowerSlot
extends Control
## Botón circular de poder con recarga visual.

var level: Node = null
var index := 0
var hover := false
var t := 0.0
var flash := 0.0


func _init(l: Node, i: int) -> void:
	level = l
	index = i
	custom_minimum_size = Vector2(76, 76)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): hover = true)
	mouse_exited.connect(func(): hover = false)
	var pid: String = level.powers[index]["id"]
	var p: Dictionary = Data.POWERS[pid]
	tooltip_text = "%s  [%d]\n%s" % [p["name"], index + 1, p["desc"]]


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		level.on_power_pressed(index)
		accept_event()


func _process(delta: float) -> void:
	t += delta
	if flash > 0.0:
		flash -= delta
	queue_redraw()


func _draw() -> void:
	var pw: Dictionary = level.powers[index]
	var c := size / 2
	var r := 32.0
	var ready: bool = pw["cd_left"] <= 0.0
	var casting: bool = level.casting == index
	draw_circle(c + Vector2(0, 3), r + 3, Color(0, 0, 0, 0.4))
	draw_circle(c, r + 3, Color("#d9b062") if ready else Color("#6c6253"))
	draw_circle(c, r, Color("#2a1f16"))
	if ready:
		draw_circle(c, r - 2, Color(1, 0.85, 0.4, 0.12 + 0.08 * sin(t * 4)))
	Art.power_icon(self, pw["id"], c, r * 0.62, t)
	if not ready:
		var frac: float = clamp(pw["cd_left"] / max(pw["cd_total"], 0.01), 0.0, 1.0)
		var pts := PackedVector2Array([c])
		var steps := 32
		for k in steps + 1:
			var a := -PI / 2 + TAU * (1.0 - frac) + TAU * frac * k / steps
			pts.append(c + Vector2.from_angle(a) * r)
		if frac > 0.01:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.62))
		var font := ThemeDB.fallback_font
		var txt := str(ceili(pw["cd_left"]))
		draw_string_outline(font, c + Vector2(-30, 8), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 22, 5, Color.BLACK)
		draw_string(font, c + Vector2(-30, 8), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 22, Color.WHITE)
	if casting:
		draw_arc(c, r + 5, t * 4, t * 4 + TAU * 0.75, 32, Color("#fff2b0"), 3, true)
	elif hover and ready:
		draw_arc(c, r + 4, 0, TAU, 40, Color.WHITE, 2, true)
	if flash > 0.0:
		draw_circle(c, r + 8 * (1.0 - flash), Color(1, 1, 0.8, flash))
	var key_c := c + Vector2(r * 0.72, r * 0.72)
	draw_circle(key_c, 10, Color("#1c140d"))
	draw_arc(key_c, 10, 0, TAU, 16, Color("#d9b062"), 1.5, true)
	draw_string(ThemeDB.fallback_font, key_c + Vector2(-10, 5), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color("#f6ead0"))
