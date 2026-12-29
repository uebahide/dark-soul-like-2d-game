class_name FirePatch
extends Node2D
## 床で燃える火（鍛冶場の敵が のこす）。中にいると少しずつ焼ける。とびこえるか、消えるのを待つ。
## vel を入れると、火の玉として飛び、床に落ちてから燃えはじめる
## 使い方：FirePatch.make(親, 場所, ダメージ, {"width": 20.0, "life": 2.4, "vel": Vector2(…)})

var damage := 8.0
var width := 20.0           ## 中心から左右への広さ
var life := 2.4
var vel := Vector2.ZERO
var warn := 0.25            ## 床についてから、熱くなるまで
var _t := 0.0
var _air := false
var _tick := 0.0


static func make(parent: Node, pos: Vector2, damage_: float, opts := {}) -> FirePatch:
	var f := FirePatch.new()
	f.damage = damage_
	for k in opts:
		f.set(k, opts[k])
	f._air = f.vel != Vector2.ZERO
	f.z_index = 3
	parent.add_child(f)
	f.global_position = pos
	f.add_to_group("fire_patches")
	return f


func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as Player
	if _air:
		vel.y = minf(vel.y + 520.0 * delta, 330.0)
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + vel * delta + Vector2(0, 3), 9))
		if not hit.is_empty():
			global_position = hit.position
			_air = false
			_t = 0.0
			Game.sfx("bonfire", -14.0)
		else:
			global_position += vel * delta
			if p != null and _tick <= 0.0 and (p.global_position + Vector2(0, -16) - global_position).length() < 14.0:
				_tick = 0.6
				p.take_hit(damage, global_position.x, 50.0)
			if _t > 5.0:
				queue_free()
		return
	if _t > life:
		queue_free()
		return
	if p == null or _tick > 0.0 or _t < warn or _t > life - 0.3:
		return
	var to := p.global_position - global_position
	if absf(to.x) < width and to.y > -16.0 and to.y < 10.0:
		_tick = 0.6
		p.take_hit(damage, global_position.x, 20.0, true)


func _draw() -> void:
	if _air:
		for i in 4:
			var b := -vel * 0.014 * i
			draw_circle(b, 5.5 - i * 1.2, [Color(1.0, 0.95, 0.7), Color(1.0, 0.7, 0.25), Color(0.95, 0.35, 0.1, 0.8), Color(0.6, 0.12, 0.06, 0.6)][i])
		return
	var k := minf(1.0, _t / maxf(warn, 0.05)) * clampf((life - _t) / 0.35, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, width + 4.0, Color(0.7, 0.16, 0.04, 0.5 * k))
	draw_circle(Vector2.ZERO, width * 0.7, Color(1.0, 0.6, 0.2, 0.6 * k))
	draw_set_transform(Vector2.ZERO)
	var n := int(width / 3.6) * 2
	for layer in 3:
		for i in n:
			var x := lerpf(-width, width, (i + 0.5) / n)
			var h: float = (9.0 + 8.0 * absf(sin(_t * 9.0 + i * 1.9))) * (1.15 - absf(x) / width * 0.6) * k * [1.0, 0.7, 0.38][layer]
			var w: float = [3.6, 2.6, 1.6][layer]
			draw_colored_polygon(PackedVector2Array([Vector2(x - w, 1), Vector2(x + sin(_t * 12.0 + i) * 2.0, -h - 1.0), Vector2(x + w, 1)]), [Color(0.75, 0.16, 0.05, 0.75), Color(1.0, 0.5, 0.12, 0.9), Color(1.0, 0.92, 0.55)][layer])
