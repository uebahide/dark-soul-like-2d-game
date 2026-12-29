class_name DungeonFlood
extends Node2D
## 溺れた獄長が水門を開けたときに、ボス部屋の床をおおう水。流れが左右へ入れかわり、主人公を少しずつ押す（ジャンプ中は押されない）

const TURN := 2.4          ## 流れの向きが変わる間隔（秒）
const TOP := 17.0          ## 水の深さ（見た目）

var left := 0.0
var right := 0.0
var life := 10.0
var push := 34.0
var flow := 1.0
var _t := 0.0


static func make(parent: Node, l: float, r: float, y: float, life_: float) -> DungeonFlood:
	var f := DungeonFlood.new()
	f.left = l
	f.right = r
	f.life = life_
	f.z_index = 6
	parent.add_child(f)
	f.global_position = Vector2(0, y)
	f.add_to_group("floods")
	return f


func depth() -> float:
	return clampf(_t / 1.2, 0.0, 1.0) * clampf((life - _t) / 1.0, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	flow = 1.0 if fmod(_t, TURN * 2.0) < TURN else -1.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and depth() > 0.6 and p.is_on_floor() and p.state != Player.State.DEAD and p.global_position.x > left and p.global_position.x < right and absf(p.global_position.y - global_position.y) < 12.0:
		p.move_and_collide(Vector2(flow * push * delta, 0.0))
	queue_redraw()


func _draw() -> void:
	var h := TOP * depth()
	if h < 0.5:
		return
	var x := left
	while x < right:
		var w := minf(4.0, right - x)
		var top := -maxf(0.5, h + sin(x * 0.05 - flow * _t * 3.0) * 1.6 + sin(x * 0.13 + _t * 5.0) * 0.7)
		draw_rect(Rect2(x, top, w, 1.0 - top), Color(0.12, 0.42, 0.48, 0.5))
		draw_rect(Rect2(x, top, w, 1.5), Color(0.75, 1.0, 0.98, 0.6))
		x += 4.0
	# 流れの すじ
	for i in int((right - left) / 46.0):
		var q := left + fposmod(i * 46.0 + (i % 3) * 13.0 + flow * _t * 70.0, right - left)
		draw_line(Vector2(q, -h * (0.3 + 0.2 * (i % 3))), Vector2(q - flow * 13.0, -h * (0.3 + 0.2 * (i % 3))), Color(0.8, 1.0, 1.0, 0.45), 1.0)
