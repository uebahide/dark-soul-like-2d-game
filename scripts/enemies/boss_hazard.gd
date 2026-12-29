class_name BossHazard
extends Node2D
## ボスや敵が出す「場の危険」。絵は _draw で描いている（画像なし）。
## kind：
##   spike  … 地面から突き出る とげ・触手・根。先に地面がふるえて知らせ、そのあと飛び出す
##   cloud  … しばらく残る 毒の雲・墨・胞子。中にいると少しずつダメージ
##   burst  … 輪が光って知らせ、そのあと はじける
##   vortex … うずまき（見た目だけ。引きよせる力は boss.gd）
##   ward   … 魔法のまもり（見た目だけ。親について動く）
## 作るときは BossHazard.make(親, 場所, kind, ダメージ, 色, {オプション}) を使う。

var kind := "spike"
var damage := 20.0
var color := Color(0.6, 0.9, 0.8)
var warn := 0.8          ## 知らせている時間（この間は当たらない）
var life := 0.5          ## 当たり判定が出ている時間
var radius := 26.0       ## cloud・burst の大きさ
var height := 58.0       ## spike の高さ
var drift := Vector2.ZERO
var delay := 0.0

var _t := 0.0
var _hit := false
var _tick := 0.0


static func make(parent: Node, pos: Vector2, kind_: String, damage_: float, color_: Color, opts := {}) -> BossHazard:
	var h := BossHazard.new()
	h.kind = kind_
	h.damage = damage_
	h.color = color_
	for k in opts:
		h.set(k, opts[k])
	h.z_index = 4
	parent.add_child(h)
	h.global_position = pos
	return h


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = false
		return
	visible = true
	_t += delta
	position += drift * delta
	queue_redraw()
	if _t >= warn + life:
		queue_free()
		return
	if _t < warn or kind in ["vortex", "ward"]:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var to := p.global_position + Vector2(0, -14) - global_position
	match kind:
		"spike":
			if _t - delta < warn:
				Game.sfx("slam", -8.0)
			if not _hit and absf(to.x) < 13.0 and to.y > -height - 6.0 and to.y < 12.0:
				_hit = p.take_hit(damage, global_position.x, 150.0, true)
		"burst":
			if _t - delta < warn:
				Game.sfx("slam", -10.0)
			if not _hit and to.length() < radius:
				_hit = p.take_hit(damage, global_position.x, 180.0, true)
		"cloud":
			_tick -= delta
			if _tick <= 0.0 and to.length() < radius:
				_tick = 0.7
				p.take_hit(damage, global_position.x, 30.0, true)


func _draw() -> void:
	var k := clampf(_t / maxf(warn, 0.01), 0.0, 1.0)
	match kind:
		"spike":
			if _t < warn:
				# 知らせ：地面のふるえ
				for i in 5:
					var x := (i - 2) * 5.0 + sin(_t * 50.0 + i) * 1.5
					draw_rect(Rect2(x - 1, -2 - k * 4.0 * (i % 2), 2, 2 + k * 4.0 * (i % 2)), color * Color(1, 1, 1, 0.5 + 0.5 * k))
				draw_rect(Rect2(-12, -1, 24, 2), color * Color(1, 1, 1, 0.35 + 0.4 * sin(_t * 30.0)))
			else:
				var u := (_t - warn) / life
				var h := height * (minf(u * 6.0, 1.0) if u < 0.7 else (1.0 - u) / 0.3)
				var sway := sin(_t * 14.0) * 2.0
				draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-3 + sway, -h * 0.6), Vector2(sway * 1.6, -h), Vector2(4 + sway, -h * 0.55), Vector2(8, 0)]), color.darkened(0.25))
				draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(sway, -h * 0.7), Vector2(sway * 1.6, -h), Vector2(3, 0)]), color.lightened(0.15))
		"cloud":
			var a := minf(k, 1.0) * clampf((warn + life - _t) / 0.6, 0.0, 1.0) * 0.5
			for i in 7:
				var ang := i * 0.9 + _t * 0.6
				var c := Vector2(cos(ang), sin(ang * 1.3)) * radius * 0.5
				draw_circle(c, radius * (0.42 + 0.1 * sin(_t * 2.0 + i)), color * Color(1, 1, 1, a))
		"burst":
			if _t < warn:
				draw_arc(Vector2.ZERO, radius * (1.0 - 0.3 * k), 0, TAU, 24, color * Color(1, 1, 1, 0.4 + 0.5 * k), 1.5)
			else:
				var u := (_t - warn) / life
				draw_circle(Vector2.ZERO, radius * (0.5 + 0.5 * u), color * Color(1, 1, 1, 0.7 * (1.0 - u)))
				draw_arc(Vector2.ZERO, radius, 0, TAU, 24, color.lightened(0.4) * Color(1, 1, 1, 1.0 - u), 2.0)
		"vortex":
			for i in 4:
				var a0 := _t * 5.0 + i * TAU / 4.0
				draw_arc(Vector2.ZERO, radius * (1.0 - fmod(_t * 0.8 + i * 0.25, 1.0) * 0.8), a0, a0 + 1.6, 10, color * Color(1, 1, 1, 0.6), 2.0)
		"ward":
			for i in 3:
				var a0 := _t * 2.0 + i * TAU / 3.0
				draw_arc(Vector2(0, -height * 0.5), radius, a0, a0 + 1.5, 12, color * Color(1, 1, 1, 0.75), 2.0)
			draw_circle(Vector2(0, -height * 0.5), radius, color * Color(1, 1, 1, 0.1))
