class_name KillFx
extends Node2D
## とどめの光：敵を倒した瞬間に、白い輪・四方へ走る光のすじ・主人公へ吸いこまれる経験値の粒を出す。
## Enemy の _finish_death が KillFx.burst(敵, 向き) で出す。数字を変えたいとき：下の LIFE・RING・RAYS

const LIFE := 0.55              ## 消えるまでの秒
const RING := 30.0              ## 輪の大きさ（ドット）
const RAYS := 9                 ## 光のすじの本数
const MOTES := 8                ## 主人公へ飛ぶ経験値の粒

var dir := 1.0
var big := 1.0                  ## 強い敵・ボスは大きく
var _t := 0.0
var _seed := 0.0
var _motes: Array = []          # [出た場所のずれ, はじめの速さ]
var _target: Node2D


static func burst(foe: Node2D, dir_: float, big_ := 1.0) -> void:
	var f := KillFx.new()
	f.dir = dir_
	f.big = big_
	f.z_index = 7
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	f.material = m
	foe.get_parent().add_child(f)
	f.global_position = WeaponTraits.center(foe) if foe is Enemy else foe.global_position
	f._target = foe.get_tree().get_first_node_in_group("player") as Node2D


func _ready() -> void:
	_seed = randf() * 6.28
	for i in MOTES:
		_motes.append([Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(60.0, 150.0) + Vector2(dir * 60.0, -50.0)])


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE + 0.45:
		queue_free()
		return
	for m in _motes:               # はじめは飛びちり、すぐ主人公へ吸いこまれる
		var pull := clampf((_t - 0.12) / 0.5, 0.0, 1.0)
		if _target != null and is_instance_valid(_target):
			var to: Vector2 = _target.global_position + Vector2(0, -22) - (global_position + m[0])
			m[1] = (m[1] as Vector2).lerp(to.normalized() * 420.0, pull * 0.25)
			if to.length() < 10.0:
				m[1] = Vector2.ZERO
				m[0] = Vector2(99999, 0)
		m[0] += m[1] * delta
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0)
	var a := 1.0 - k
	if k < 1.0:
		# 白い芯（はじめの一瞬）
		if _t < 0.08:
			draw_circle(Vector2.ZERO, 11.0 * big * (1.0 - _t / 0.08) + 4.0, Color(1, 0.97, 0.85, 0.9))
		# 広がる輪
		draw_arc(Vector2.ZERO, RING * big * out, 0, TAU, 28, Color(1.0, 0.86, 0.55, a * 0.8), 2.5 * a + 0.5)
		# 斬った向きへ かたよる光のすじ
		for i in RAYS:
			var ang := _seed + i * TAU / RAYS + sin(i * 7.3) * 0.3
			var v := Vector2.from_angle(ang)
			v.x += dir * 0.6
			v = v.normalized()
			var r0 := (8.0 + 26.0 * out) * big
			var r1 := r0 + (14.0 + 10.0 * sin(i * 3.1)) * big * a
			draw_line(v * r0, v * r1, Color(1.0, 0.9, 0.6, a), 1.5)
	for m in _motes:
		var p: Vector2 = m[0]
		if p.x > 9000.0:
			continue
		draw_circle(p, 2.0, Color(0.42, 0.68, 1.0, 0.9))
		draw_circle(p, 1.0, Color(0.92, 0.97, 1.0, 1.0))
