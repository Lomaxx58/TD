class_name DrawBox
extends Control
## Control que delega su dibujo en una función: draw_fn.call(self). Si animated, se redibuja cada frame.

var draw_fn: Callable
var animated := false
var t := 0.0


static func make(size: Vector2, fn: Callable, anim := false) -> DrawBox:
	var d := DrawBox.new()
	d.custom_minimum_size = size
	d.draw_fn = fn
	d.animated = anim
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func _process(delta: float) -> void:
	if animated:
		t += delta
		queue_redraw()


func _draw() -> void:
	if draw_fn.is_valid():
		draw_fn.call(self)
