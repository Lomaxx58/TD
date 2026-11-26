extends Node
## Nodo raíz: cambia de pantalla con un fundido a negro.

var current: Node = null
var fade: ColorRect
var busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.main = self
	var cl := CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.015, 0.01, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)
	_switch("menu", null)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.6)


func goto(screen: String, arg = null) -> void:
	if busy:
		return
	busy = true
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade, "color:a", 1.0, 0.22)
	tw.tween_callback(_switch.bind(screen, arg))
	tw.tween_property(fade, "color:a", 0.0, 0.3)
	tw.tween_callback(_done)


func _done() -> void:
	busy = false
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _switch(screen: String, arg) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if current:
		current.queue_free()
		current = null
	match screen:
		"menu":
			current = load("res://scripts/ui/main_menu.gd").new()
		"map":
			current = load("res://scripts/ui/world_map.gd").new()
		"shop":
			current = load("res://scripts/ui/shop.gd").new()
		"options":
			current = load("res://scripts/ui/options.gd").new()
		"level":
			current = load("res://scripts/level/level.gd").new()
			current.level_index = int(arg)
	current.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(current)
