class_name LavaPillar
extends Node2D
## 床の割れ目から ふき出す火（火床の巨人が槌を床につきさすと出る）。割れ目が光って知らせてから、ふき出す。防御できない

var damage := 18.0
var width := 22.0           ## 中心から左右への広さ
var height := 84.0
var warn := 0.8
var life := 0.5
var _t := 0.0
var _hit := false


static func make(parent: Node, pos: Vector2, damage_: float, opts := {}) -> LavaPillar:
	var f := LavaPillar.new()
	f.damage = damage_
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 3
	parent.add_child(f)
	f.global_position = pos
	f.add_to_group("lava_pillars")
	return f


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= warn and _t - delta < warn:
		Game.sfx("bonfire", -6.0)
	if _t > warn + life:
		queue_free()
		return
	if _t < warn or _hit or _t > warn + life - 0.15:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := p.global_position - global_position
		if absf(to.x) < width and to.y > -height and to.y < 12.0:
			_hit = p.take_hit(damage, global_position.x, 110.0, true)


func _draw() -> void:
	var k := clampf(_t / warn, 0.0, 1.0)
	# 割れ目
	var last := Vector2(-width, 0)
	for i in 7:
		var next := Vector2(lerpf(-width, width, (i + 1) / 7.0), 1.5 if i % 2 else -1.5)
		draw_line(last, next, Color(1.0, 0.35, 0.1, 0.3 + 0.7 * k), 2.0 + 2.5 * k)
		draw_line(last, next, Color(1.0, 0.92, 0.6, k), 1.2)
		last = next
	if _t < warn:
		draw_rect(Rect2(-width, -10.0 * k, width * 2.0, 10.0 * k), Color(1.0, 0.4, 0.1, 0.22 * k))
		return
	var u := (_t - warn) / life
	var h := height * minf(1.0, u * 5.0) * (1.0 - maxf(0.0, u - 0.6) * 1.8)
	for layer in 3:
		var n := 9
		for i in n:
			var x := lerpf(-width, width, (i + 0.5) / n)
			var tall: float = h * (0.75 + 0.25 * sin(_t * 30.0 + i * 2.1)) * [1.0, 0.8, 0.5][layer]
			var w: float = [6.0, 4.0, 2.2][layer]
			draw_colored_polygon(PackedVector2Array([Vector2(x - w, 1), Vector2(x - w * 0.6, -tall * 0.6), Vector2(x + sin(_t * 20.0 + i) * 3.0, -tall - 2.0), Vector2(x + w * 0.6, -tall * 0.6), Vector2(x + w, 1)]), [Color(0.78, 0.17, 0.05, 0.75), Color(1.0, 0.5, 0.12, 0.85), Color(1.0, 0.94, 0.65)][layer])
