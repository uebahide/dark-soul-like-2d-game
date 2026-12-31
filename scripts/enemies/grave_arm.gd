class_name GraveArm
extends Node2D
## 地面からのびる死人のうで（墓守の大狼の かね の攻撃）。土がもり上がって知らせ、少したつと つき出る。防御できない

const ARM := preload("res://assets/sprites/grave_arm.png")
const WARN := 0.75         ## 土がもり上がってから、つき出るまでの秒数
const STAY := 0.55         ## 出ている秒数
const WIDTH := 15.0        ## 当たる幅（中心から左右へ）
const TALL := 50.0         ## 当たる高さ。これより高くジャンプしていれば当たらない

var damage := 16.0
var _t := 0.0
var _hit := false
var _out := false
var _side := 1.0


static func make(parent: Node, pos: Vector2, damage_: float) -> GraveArm:
	var a := GraveArm.new()
	a.damage = damage_
	a.z_index = 3
	a._side = -1.0 if randf() < 0.5 else 1.0
	parent.add_child(a)
	a.global_position = pos
	a.add_to_group("grave_arms")
	return a


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= WARN and not _out:
		_out = true
		Game.sfx("hit", -10.0)
	if _t >= WARN and _t < WARN + 0.25 and not _hit:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			var to := p.global_position - global_position
			if absf(to.x) < WIDTH and to.y < 10.0 and to.y > -TALL:
				_hit = true
				p.take_hit(damage, global_position.x - p.facing, 80.0, true)
	if _t >= WARN + STAY + 0.3:
		queue_free()


func _draw() -> void:
	var k := clampf(_t / WARN, 0.0, 1.0)
	var gone := clampf((WARN + STAY + 0.3 - _t) / 0.3, 0.0, 1.0)
	# もり上がる土
	for i in 7:
		var x := (i - 3) * 5.0
		var h := (6.0 - absf(i - 3) * 1.5) * k + (sin(_t * 40.0 + i * 2.0) * 1.2 if _t < WARN else 0.0)
		draw_rect(Rect2(x - 3.0, -h * gone, 6.0, h * gone + 1.0), Color(0.16, 0.11, 0.1))
		draw_rect(Rect2(x - 2.0, -h * gone, 3.0, 1.0), Color(0.36, 0.27, 0.22))
	if _t < WARN:
		draw_rect(Rect2(-WIDTH, -1.0, WIDTH * 2.0, 2.0), Color(1.0, 0.25, 0.2, 0.25 + 0.5 * k))
		return
	var up := minf(1.0, (_t - WARN) / 0.07) * gone
	var size := ARM.get_size() * 0.5      # 2倍細かい絵
	var h := size.y * up
	draw_set_transform(Vector2(sin(_t * 18.0) * 1.0, 0.0), 0.0, Vector2(_side, 1.0))
	draw_texture_rect_region(ARM, Rect2(-size.x * 0.5, -h, size.x, h), Rect2(0, 0, size.x * 2.0, h * 2.0), Color(0.72, 0.68, 0.64))
