class_name CurseNail
extends Node2D
## のろいのくぎ：主人公の頭の上に うかんで ついてくる。at 秒たつと 打ちこまれる（その瞬間に ころがれば よけられる。盾では ふせげない）
## 使い方：CurseNail.make(出した敵, 主人公, 何秒後か, ダメージ)。敵が ひるんだら CurseNail.cancel(敵) で全部きえる

var witch: Enemy = null
var target: Player = null
var at := 0.7
var damage := 14.0
var _t := 0.0
var _done := -1.0
var _miss := false


static func make(witch_: Enemy, target_: Player, at_: float, damage_: float) -> CurseNail:
	var n := CurseNail.new()
	n.witch = witch_
	n.target = target_
	n.at = at_
	n.damage = damage_
	n.z_index = 8
	n.add_to_group("curse_nails")
	witch_.get_parent().add_child(n)
	n.global_position = target_.global_position
	return n


static func cancel(witch_: Enemy) -> void:
	if not witch_.is_inside_tree():
		return
	for n in witch_.get_tree().get_nodes_in_group("curse_nails"):
		if n.witch == witch_ and n._done < 0.0:
			n._done = 0.0
			n._miss = true


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not is_instance_valid(target) or not is_instance_valid(witch):
		queue_free()
		return
	if _done >= 0.0:
		_done += delta
		if _done > 0.3:
			queue_free()
		return
	global_position = target.global_position
	if _t >= at:
		_done = 0.0
		Game.sfx("clang", -5.0)
		if target.state == Player.State.DEAD or not target.take_hit(damage, witch.global_position.x, 30.0, true):
			_miss = true
		else:
			target.shake(3.0)


func _draw() -> void:
	var left := at - _t
	if _done >= 0.0:
		if _miss:
			for i in 5:
				draw_line(Vector2(sin(i * 2.4) * 8.0, -52.0 + _done * 60.0), Vector2(sin(i * 2.4) * 14.0, -46.0 + _done * 90.0), Color(0.7, 0.72, 0.8, 1.0 - _done * 3.0), 2.0)
		else:
			_nail(-22.0, 1.0 - _done * 3.0)
		return
	# 打たれる 0.45秒前から見える。輪が ちぢみきったときに ころがる
	if left > 0.6:
		return
	var k := clampf(1.0 - left / 0.6, 0.0, 1.0)
	draw_arc(Vector2(0, -18), lerpf(46.0, 13.0, k), 0.0, TAU, 28, Color(0.95, 0.25, 0.3, 0.35 + 0.6 * k), 2.0)
	_nail(-62.0 + (24.0 * maxf(0.0, k - 0.8) * 5.0), k)


func _nail(y: float, a: float) -> void:
	draw_rect(Rect2(-6, y - 17, 12, 4), Color(0.08, 0.07, 0.1, a))
	draw_colored_polygon(PackedVector2Array([Vector2(-3.4, y - 14), Vector2(3.4, y - 14), Vector2(0, y + 9)]), Color(0.08, 0.07, 0.1, a))
	draw_rect(Rect2(-5, y - 16, 10, 2), Color(0.8, 0.83, 0.92, a))
	draw_colored_polygon(PackedVector2Array([Vector2(-1.8, y - 13), Vector2(1.8, y - 13), Vector2(0, y + 5)]), Color(0.62, 0.65, 0.76, a))
