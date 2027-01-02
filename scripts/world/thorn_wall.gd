class_name ThornWall
extends StaticBody2D
## 怨骨のいばら：森の2個めの かがり火の先を ふさぐ壁。骨の剣を作るまで 切れない（ユーザー 2027-01-02「骨の剣の作成を必須の流れに」）。
## 剣で斬ると、ななめに切れて くずれる。一度切ると、ずっと開いたまま。絵は tools/art3d/thorn.py

const ID := "thorn_wall"
const SIZE := Vector2(96, 144)     ## 絵の大きさ（ゲームのドット）。足もとは 下から7

@export var practice := false      ## 開発室の練習用：冒険の進みぐあいに関係なく 立っていて、切っても 記録しない

var _wait := 0.0
var _cut := -1.0                    # 切れてからの時間
var _tex: Texture2D = preload("res://assets/props/thorn_wall.png")
var _bits: Array = []
var _shake := 0.0


func _ready() -> void:
	if open_now() and not practice:
		queue_free()
		return
	collision_layer = 5          # 1＝通れない壁、4＝主人公の剣が当たる
	collision_mask = 0
	add_to_group("thorn_walls")
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(34, 600)           # 上は とびこえられないように、空まで
	s.shape = r
	s.position = Vector2(0, -290)
	add_child(s)
	z_index = 1


## もう切ったか、この先の かがり火まで進んでいる（前のセーブ）
static func open_now() -> bool:
	return Game.collected.has(ID) or Game.past_second_fire()


func _process(delta: float) -> void:
	_wait -= delta
	_shake = maxf(0.0, _shake - delta * 4.0)
	if _cut >= 0.0:
		_cut += delta
		for b in _bits:
			b[0] += b[1] * delta
			b[1].y += 420.0 * delta
			b[2] += b[3] * delta
			if b[0].y > -2.0 and b[1].y > 0.0:
				b[0].y = -2.0
				b[1] *= Vector2(0.55, -0.35)
				b[3] *= 0.5
		if _cut > 2.6:
			queue_free()
		queue_redraw()
		return
	if _shake > 0.0:
		queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and p.controllable and _wait <= 0.0 and absf(p.global_position.x - global_position.x) < 46.0 and absf(p.global_position.y - global_position.y) < 120.0:
		_tell()


func _tell() -> void:
	_wait = 7.0
	if Game.has_first_sword():
		Game.banner.emit("骨の剣で 切りはらう", "怨骨のいばらは 骨の刃に もろい", Color(1.0, 0.86, 0.55))
	else:
		Game.banner.emit("怨骨のいばら", "ただの剣では 切れない。鍛冶場で 骨の剣を 打ってもらおう", Color(0.9, 0.82, 0.72))


func take_hit(_damage: float, from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _cut >= 0.0:
		return false
	if not Game.has_first_sword():
		_shake = 1.0
		Game.sfx("clang", -6.0)
		if _wait < 5.0:
			_tell()
		return false
	_cut = 0.0
	if not practice:
		Game.collected.append(ID)
		Game.save_game()
	collision_layer = 0
	Game.sfx("slam", 0.0)
	Game.sfx("foe_rush", -4.0)
	var way := signf(global_position.x - from_x)
	for i in 34:
		_bits.append([Vector2(randf_range(-26, 26), randf_range(-118, -8)), Vector2(way * randf_range(10, 120), randf_range(-150, -20)), randf() * TAU, randf_range(-9, 9), randf_range(2.0, 5.0), i % 3 == 0])
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(7.0)
	Game.banner.emit("道が ひらいた", "", Color(1.0, 0.86, 0.55))
	return true


func _draw() -> void:
	var at := Vector2(-SIZE.x * 0.5, 7.0 - SIZE.y)
	if _cut < 0.0:
		draw_texture_rect(_tex, Rect2(at + Vector2(sin(_shake * 40.0) * 1.5 * _shake, 0), SIZE), false)
		return
	# ななめに切れて、上が すべり落ち、下は 左右にたおれる
	var k := minf(_cut / 0.9, 1.0)
	var a := clampf(1.0 - (_cut - 0.7) / 0.6, 0.0, 1.0)
	var fall := k * k
	var l := 0.62
	var r := 0.42
	_half([Vector2(0, 0), Vector2(1, 0), Vector2(1, r), Vector2(0, l)], at + Vector2(20.0 * k, 66.0 * fall), 0.55 * fall, a)
	_half([Vector2(0, l), Vector2(1, r), Vector2(1, 1), Vector2(0, 1)], at + Vector2(0, 22.0 * fall), -0.10 * fall, a)
	# 切り口の光
	var g := clampf(1.0 - _cut / 0.35, 0.0, 1.0)
	if g > 0.0:
		draw_line(at + Vector2(-10, SIZE.y * l + 4), at + Vector2(SIZE.x + 10, SIZE.y * r - 4), Color(1.0, 0.93, 0.75, g), 5.0 * g, true)
		draw_line(at + Vector2(-10, SIZE.y * l + 4), at + Vector2(SIZE.x + 10, SIZE.y * r - 4), Color(1, 1, 1, g), 2.0 * g, true)
	var fade := clampf((2.6 - _cut) / 0.8, 0.0, 1.0)
	for b in _bits:
		var dir: Vector2 = Vector2.from_angle(b[2]) * float(b[4])
		draw_line(b[0] - dir - Vector2(0, 0.5), b[0] + dir, Color(0.05, 0.03, 0.04, fade), 3.0)
		draw_line(b[0] - dir, b[0] + dir, Color(0.88, 0.82, 0.68, fade) if b[5] else Color(0.34, 0.23, 0.17, fade), 1.6)
	# 骨から はなれていく たましい
	for i in 7:
		var u := clampf((_cut - 0.15 - i * 0.12) / 1.6, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			var q := Vector2(-28.0 + i * 9.0 + sin(u * 7.0 + i) * 6.0, -20.0 - u * 110.0 - i % 3 * 14.0)
			draw_circle(q, 3.4, Color(0.55, 0.85, 1.0, 0.25 * sin(u * PI)))
			draw_circle(q, 1.4, Color(0.9, 1.0, 1.0, 0.9 * sin(u * PI)))


func _half(uv: Array, at: Vector2, turn: float, a: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var mid := SIZE * 0.5
	for u: Vector2 in uv:
		pts.append(at + mid + (u * SIZE - mid).rotated(turn))
		uvs.append(u)
	draw_colored_polygon(pts, Color(1, 1, 1, a), uvs, _tex)
