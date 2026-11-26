class_name Soldier
extends Node2D
## Soldado que bloquea a un enemigo de tierra y combate con él.

var level: Node = null
var tower: Node = null
var post := Vector2.ZERO
var max_hp := 100.0
var hp := 100.0
var dmg := 10.0
var rate := 0.8
var cd := 0.0
var target: Enemy = null
var dead := false
var respawn := 10.0
var respawn_timer := 0.0
var life := -1.0
var knight := false
var t := 0.0
var facing := 1.0
var swing := 0.0


func setup(l: Node, tw: Node, at: Vector2, p: Vector2, hp_v: float, dmg_v: float, rate_v: float, respawn_v: float, is_knight := false, life_v := -1.0) -> void:
	level = l
	tower = tw
	position = at
	post = p
	max_hp = hp_v
	hp = hp_v
	dmg = dmg_v
	rate = rate_v
	respawn = respawn_v
	knight = is_knight
	life = life_v
	t = randf() * 5.0


func release(e: Enemy) -> void:
	if target == e:
		target = null


func take_damage(x: float) -> void:
	if dead:
		return
	hp -= x
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	if target and is_instance_valid(target) and target.blocker == self:
		target.blocker = null
	target = null
	if tower == null:
		level.add_fx(Fx.ring(position, 20, Color(1, 1, 1)))
		queue_free()
		return
	respawn_timer = respawn
	visible = false


func _process(delta: float) -> void:
	t += delta
	if dead:
		respawn_timer -= delta
		if respawn_timer <= 0.0 and tower and is_instance_valid(tower):
			dead = false
			hp = max_hp
			position = tower.position
			visible = true
		return
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			_die()
			return
	if swing > 0.0:
		swing -= delta
	# validar objetivo
	if target and (not is_instance_valid(target) or target.dead or target.position.distance_to(post) > 95.0):
		if target and is_instance_valid(target) and target.blocker == self:
			target.blocker = null
		target = null
	if target == null:
		var best: Enemy = null
		var bd := 75.0
		for e in level.enemies_node.get_children():
			var en := e as Enemy
			if en == null or en.dead or en.flying:
				continue
			if en.blocker != null and is_instance_valid(en.blocker) and not en.blocker.dead:
				continue
			var dd := en.position.distance_to(post)
			if dd < bd:
				bd = dd
				best = en
		if best:
			target = best
			best.blocker = self
	var goal := post
	if target:
		goal = target.position + Vector2(-18 * signf(target.dir.x if target.dir.x != 0 else 1.0), 0)
	var to := goal - position
	if to.length() > 3.0:
		position += to.normalized() * min(to.length(), 110.0 * delta)
		if absf(to.x) > 1.0:
			facing = signf(to.x)
	if target and position.distance_to(target.position) < 26.0:
		facing = signf(target.position.x - position.x) if target.position.x != position.x else facing
		cd -= delta
		if cd <= 0.0:
			cd = rate
			swing = 0.18
			target.take_damage(dmg, "phys")
			Audio.sfx("espada", 0.35, 0.15, 0.12)
	queue_redraw()


func _draw() -> void:
	if dead:
		return
	var s := 1.0
	var walk := sin(t * 10.0) * 2.0
	draw_circle(Vector2(0, 1), 8, Color(0, 0, 0, 0.25))
	for k in [-1.0, 1.0]:
		draw_line(Vector2(3 * k, -7), Vector2(3 * k + walk * k, 0), Color("#2a2a33"), 3)
	var body := Vector2(0, -13)
	var armor_c := Color("#c9ced6") if knight else Color("#8a6a4a")
	var cloth := Color("#2f5d9e") if knight else Color("#b03a3a")
	draw_circle(body, 7.5, EnemyArt.OUT)
	draw_circle(body, 6.5, armor_c)
	draw_rect(Rect2(body + Vector2(-5, -1), Vector2(10, 7)), cloth)
	var head := body + Vector2(0, -9)
	draw_circle(head, 5.5, EnemyArt.OUT)
	draw_circle(head, 4.6, Color("#c9ced6") if knight else Color("#e8c49a"))
	draw_rect(Rect2(head + Vector2(-4, -1), Vector2(8, 1.6)), Color("#222"))
	if knight:
		draw_line(head + Vector2(0, -5), head + Vector2(-facing * 6, -9), Color("#ffd34e"), 2.5)
	var sh := body + Vector2(-facing * 7, 1)
	draw_circle(sh, 5, EnemyArt.OUT)
	draw_circle(sh, 4.2, cloth)
	var ang := -1.2 if swing <= 0.0 else 0.4
	var hand := body + Vector2(facing * 7, 0)
	draw_line(hand, hand + Vector2(facing * 12, 0).rotated(ang * facing), Color("#e6ebf0"), 2.2)
	if hp < max_hp:
		var w := 20.0
		draw_rect(Rect2(-w / 2, -34, w, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2, -34, w * clamp(hp / max_hp, 0.0, 1.0), 4), Color("#6ab0ff"))
	if life > 0.0 and life < 3.0:
		modulate.a = 0.5 + 0.5 * sin(t * 12.0)
