class_name SeaBomb
extends Node2D
## 亡霊船の砲弾（錨を引く船長）。2通りの使い方がある
## ・lob：弧をえがいて飛び、床で はねてから 少しして はじける（fuse 秒）
## ・fall：床の輪で知らせてから、空から落ちてきて すぐ はじける
## 盾で受けられる

var damage := 16.0
var velocity := Vector2.ZERO
var fuse := 0.8
var radius := 34.0
var delay := 0.0            ## fall：落ちはじめるまでの秒数
var falling := false
var floor_y := 0.0
var _t := 0.0
var _landed := false
var _boom := -1.0

const DROP := 210.0
const DROP_TIME := 0.45


static func lob(parent: Node, pos: Vector2, speed: Vector2, damage_: float, fuse_ := 0.8) -> SeaBomb:
	var b := SeaBomb.new()
	b.damage = damage_
	b.velocity = speed
	b.fuse = fuse_
	return b._put(parent, pos)


static func fall(parent: Node, floor_pos: Vector2, damage_: float, delay_: float) -> SeaBomb:
	var b := SeaBomb.new()
	b.damage = damage_
	b.falling = true
	b.delay = delay_
	b.radius = 27.0
	b.floor_y = floor_pos.y
	return b._put(parent, floor_pos)


func _put(parent: Node, pos: Vector2) -> SeaBomb:
	z_index = 3
	parent.add_child(self)
	global_position = pos
	add_to_group("sea_bombs")
	return self


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _boom >= 0.0:
		_boom += delta
		if _boom > 0.3:
			queue_free()
		return
	if falling:
		if _t >= delay + DROP_TIME:
			_explode()
		return
	if _landed:
		velocity.x = move_toward(velocity.x, 0.0, 160.0 * delta)
		fuse -= delta
		if fuse <= 0.0:
			_explode()
			return
	velocity.y += 620.0 * delta
	var step := velocity * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step + step.normalized() * 5.0, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position += step
	else:
		var n: Vector2 = hit.normal
		if n.y < -0.5:
			if not _landed:
				Game.sfx("land", -10.0)
			_landed = true
		velocity = velocity.bounce(n) * Vector2(0.6, 0.35)
		if absf(velocity.y) < 30.0:
			velocity.y = 0.0
	if _t > 5.0:
		queue_free()


func _explode() -> void:
	_boom = 0.0
	Game.sfx("slam", -6.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var to := p.global_position + Vector2(0, -18) - global_position
	if absf(to.x) < radius + 5.0 and to.y > -radius - 16.0 and to.y < radius:
		p.take_hit(damage, global_position.x, 190.0, false)
	if absf(to.x) < 160.0:
		p.shake(2.5)


func _ball(at: Vector2) -> void:
	draw_circle(at, 6.4, Color(0.03, 0.06, 0.08))
	draw_circle(at, 5.4, Color(0.2, 0.25, 0.3))
	draw_circle(at + Vector2(-1.6, -1.8), 1.7, Color(0.6, 0.75, 0.75))


func _draw() -> void:
	if _boom >= 0.0:
		var k := _boom / 0.3
		for i in 9:
			var d := Vector2.from_angle(-PI * (0.05 + 0.9 * i / 8.0)) * radius * (0.45 + 0.6 * k)
			draw_circle(d, radius * 0.34 * (1.0 - k), Color(0.25, 0.75, 0.55, 0.7))
			draw_circle(d * 0.7, radius * 0.28 * (1.0 - k), Color(0.75, 1.0, 0.85, 0.9))
		draw_circle(Vector2.ZERO, radius * 0.6 * (1.0 - k), Color(0.95, 1.0, 0.95, 0.9))
		return
	if falling:
		# 床の輪は、落ちるのが近づくほど こくなる
		var near := clampf(_t / (delay + DROP_TIME), 0.0, 1.0)
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, radius * near, Color(0.3, 1.0, 0.7, 0.18 + 0.2 * near))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 28, Color(1.0, 0.85, 0.45, 0.35 + 0.6 * near), 3.0)
		draw_set_transform(Vector2.ZERO)
		if _t > delay:
			var y := -DROP * (1.0 - pow((_t - delay) / DROP_TIME, 1.4))
			draw_line(Vector2(0, y - 6), Vector2(0, y - 60), Color(0.5, 1.0, 0.8, 0.4), 5.0)
			_ball(Vector2(0, y - 5))
		return
	_ball(Vector2(0, -1))
	var lit := int(_t * (18.0 if _landed else 7.0)) % 2 == 0
	draw_circle(Vector2(2, -8), 2.6 if lit else 1.6, Color(1.0, 0.85, 0.45) if lit else Color(0.5, 1.0, 0.75))
	if _landed:
		draw_arc(Vector2(0, 2), radius, PI, TAU, 24, Color(1.0, 0.8, 0.4, 0.5 if lit else 0.2), 1.5)
