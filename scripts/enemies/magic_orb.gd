class_name MagicOrb
extends Node2D
## 魔法の玉（三つ火の魔導師・門を背おう召喚士）。盾で ふせげる。かべに当たると はじけて消える
## kind：fire＝火の玉／ice＝氷の矢／soul＝緑の魂。turn を入れると、その速さ（1秒に何ラジアン）で はじめの chase 秒だけ追いかける

const COLORS := {"fire": Color(1.0, 0.55, 0.16), "ice": Color(0.55, 0.85, 1.0), "soul": Color(0.4, 1.0, 0.78)}

var kind := "fire"
var velocity := Vector2.ZERO
var damage := 8.0
var radius := 5.0
var turn := 0.0
var chase := 1.3
var wait := 0.0             ## 出てから飛ぶまでの時間
var life := 3.2
var _t := 0.0
var _end := -1.0
var _trail: Array[Vector2] = []


static func make(parent: Node, pos: Vector2, vel: Vector2, damage_: float, kind_: String, opts := {}) -> MagicOrb:
	var o := MagicOrb.new()
	o.kind = kind_
	o.velocity = vel
	o.damage = damage_
	for k in opts:
		o.set(k, opts[k])
	o.z_index = 5
	parent.add_child(o)
	o.global_position = pos
	o.add_to_group("magic_orbs")
	return o


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _end >= 0.0:
		_end += delta
		if _end > 0.25:
			queue_free()
		return
	if _t < wait:
		return
	if _t - delta < wait:
		Game.sfx("magic", -9.0)
	_trail.push_front(global_position)
	if _trail.size() > 9:
		_trail.pop_back()
	var from := global_position
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := p.global_position + Vector2(0, -16) - global_position
		if turn > 0.0 and _t < wait + chase:
			velocity = velocity.rotated(clampf(velocity.angle_to(to), -turn * delta, turn * delta))
		if absf(to.x) < radius + 6.0 and absf(to.y) < radius + 14.0 and p.take_hit(damage, global_position.x - signf(velocity.x) * 8.0, 110.0):
			_pop()
			return
	global_position += velocity * delta
	if _t > wait + life or not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, global_position, 1)).is_empty():
		_pop()


func _pop() -> void:
	_end = 0.0


func _draw() -> void:
	var c: Color = COLORS[kind]
	if _end >= 0.0:
		var k := _end / 0.25
		draw_circle(Vector2.ZERO, radius * (1.0 + k), Color(c, 0.35 * (1.0 - k)))
		for i in 7:
			draw_circle(Vector2.from_angle(i * 0.9 + 0.3) * radius * (0.6 + k * 2.6), 1.6 * (1.0 - k) + 0.4, Color(c.lightened(0.4), 1.0 - k))
		return
	var grow := clampf(_t / maxf(wait, 0.08), 0.2, 1.0)
	for i in _trail.size():
		var q := _trail[i] - global_position + Vector2(sin(_t * 40.0 + i * 2.0), cos(_t * 33.0 + i)) * i * 0.25
		draw_circle(q, radius * (1.0 - i / 9.0) * 0.9, Color(c.darkened(i * 0.06), 0.55 * (1.0 - i / 9.0)))
	draw_circle(Vector2.ZERO, radius * 2.3 * grow, Color(c, 0.18))
	if kind == "ice":
		var d := velocity.normalized() if velocity != Vector2.ZERO else Vector2.RIGHT
		var s := d.orthogonal() * radius * 0.62 * grow
		var l := d * radius * 2.0 * grow
		draw_colored_polygon(PackedVector2Array([l, s, -l * 0.7, -s]), c)
		draw_colored_polygon(PackedVector2Array([l, s * 0.45, -l * 0.5]), Color(0.95, 1.0, 1.0))
		return
	draw_circle(Vector2.ZERO, radius * grow, c)
	draw_circle(velocity.normalized() * radius * 0.2, radius * 0.6 * grow, c.lightened(0.6))
	if kind == "soul":
		draw_circle(Vector2(-1.6, -0.5), 1.1, Color(0.05, 0.2, 0.16))
		draw_circle(Vector2(1.8, -0.5), 1.1, Color(0.05, 0.2, 0.16))
