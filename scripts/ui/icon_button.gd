class_name IconButton
extends Button
## Botón con icono dibujado por código, sonido y pequeña animación al pasar el ratón.

var icon_fn: Callable = Callable()
var icon_size := 30.0
var _tw: Tween


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	if icon_fn.is_valid():
		var pad := icon_size + 14
		add_theme_constant_override("h_separation", 0)
		var sb: StyleBox = get_theme_stylebox("normal")
		if sb:
			for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				var s2: StyleBox = get_theme_stylebox(st).duplicate()
				s2.content_margin_left = s2.content_margin_left + pad
				add_theme_stylebox_override(st, s2)
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	pressed.connect(func(): Audio.sfx("click", 0.8, 0.05, 0.0))
	resized.connect(func(): pivot_offset = size / 2)


func _on_enter() -> void:
	if disabled:
		return
	Audio.sfx("hover", 0.6, 0.1, 0.03)
	_anim(1.04)


func _on_exit() -> void:
	_anim(1.0)


func _anim(s: float) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	if icon_fn.is_valid():
		var c := Vector2(14 + icon_size / 2, size.y / 2)
		icon_fn.call(self, c, icon_size / 2)
