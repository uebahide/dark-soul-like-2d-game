class_name SporeOrb
extends CharacterBody2D
## 胞子の女王と 大樹の心臓が出すもの（絵は _draw で描く）
##   orb  … 光る胞子の玉。ゆっくり追ってくる。斬ると 女王へ はね返る（魔法や飛び道具でも同じ）
##   cap  … 妖精の輪のきのこ。地面からのびて、ふくらんで はじける。間の あいた所に立つ
##   ink  … 墨のしずく。上から落ちる。地面の影で知らせる（tint で色をかえると、樹液になる）
##   glob … はじけ飛ぶ 樹液。山なりに飛んで、地面でつぶれる

const PINK := Color(1.0, 0.5, 0.82)
const INK := Color(0.2, 0.13, 0.34)

var kind := "orb"
var damage := 12.0
var delay := 0.0
var warn := 1.0
var floor_y := 0.0
var returned := false
var queen: Node2D
var tint := INK
var _t := 0.0
var _end := -1.0
var _hit := false
var _seed := 0.0


static func make(parent: Node, pos: Vector2, kind_: String, damage_: float, opts := {}) -> SporeOrb:
	var b := SporeOrb.new()
	b.kind = kind_
	b.damage = damage_
	b.collision_layer = 4 if kind_ == "orb" else 0
	b.collision_mask = 0
	b.z_index = 5
	b._seed = randf() * TAU
	for k in opts:
		b.set(k, opts[k])
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	shape.shape = c
	b.add_child(shape)
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("spore_orbs")
	return b


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	_t += delta
	queue_redraw()
	if _end >= 0.0:
		_end += delta
		if _end > 0.35:
			queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var to := p.global_position + Vector2(0, -18) - global_position if p != null else Vector2(9999, 0)
	match kind:
		"orb":
			if returned:
				if not is_instance_valid(queen):
					_finish()
					return
				var q := queen.global_position + Vector2(0, -62) - global_position
				velocity = q.normalized() * 380.0
				global_position += velocity * delta
				if q.length() < 24.0:
					queen.call("orb_back")
					_finish()
				return
			var want := to.normalized() * 78.0 + Vector2(0, sin(_t * 4.0 + _seed) * 22.0)
			velocity = velocity.move_toward(want, 150.0 * delta)
			global_position += velocity * delta
			if to.length() < 21.0:
				p.take_hit(damage, global_position.x, 110.0, false)
				_finish()
			elif _t > 6.0:
				_finish()
		"cap":
			if _t >= warn:
				Game.sfx("slam", -12.0)
				if absf(to.x) < 27.0 and to.y > -52.0:
					p.take_hit(damage, global_position.x, 150.0, true)
				_finish()
		"ink":
			if _t >= warn:
				global_position.y += 470.0 * delta
				if not _hit and absf(to.x) < 15.0 and absf(to.y) < 24.0:
					_hit = p.take_hit(damage, global_position.x, 90.0, true)
				if global_position.y >= floor_y - 4.0:
					global_position.y = floor_y
					_finish()
		"glob":
			velocity.y += 520.0 * delta
			global_position += velocity * delta
			if not _hit and to.length() < 20.0:
				_hit = p.take_hit(damage, global_position.x, 90.0, false)
				_finish()
			elif global_position.y >= floor_y and velocity.y > 0.0:
				global_position.y = floor_y
				_finish()


func _finish() -> void:
	_end = 0.0
	set_deferred("collision_layer", 0)


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if kind != "orb" or returned or _end >= 0.0 or _t < 0.2:
		return false
	returned = true
	Game.sfx("clang", -4.0)
	set_deferred("collision_layer", 0)
	return true


func _draw() -> void:
	if delay > 0.0:
		return
	match kind:
		"orb":
			if _end >= 0.0:
				var u := _end / 0.35
				for i in 8:
					draw_circle(Vector2.from_angle(i * TAU / 8.0 + _seed) * (8.0 + 24.0 * u), 3.0 * (1.0 - u), PINK * Color(1, 1, 1, 1.0 - u))
				return
			var c := Color(0.7, 1.0, 0.95) if returned else PINK
			draw_circle(Vector2.ZERO, 15.0 + sin(_t * 6.0) * 1.5, c * Color(1, 1, 1, 0.18))
			for i in 14:
				var d := Vector2.from_angle(i * TAU / 14.0 + _t * 0.7)
				var l := 11.0 + 2.0 * sin(_t * 5.0 + i * 2.0)
				draw_line(d * 5.0, d * l, c.darkened(0.15), 1.0)
				draw_circle(d * l, 1.3, c.lightened(0.45))
			draw_circle(Vector2.ZERO, 6.5, c.darkened(0.45))
			draw_circle(Vector2(-1.4, -1.6), 4.0, c)
			draw_circle(Vector2(-2.0, -2.2), 1.6, c.lightened(0.7))
			if returned:
				draw_line(Vector2.ZERO, -velocity.normalized() * 26.0, c * Color(1, 1, 1, 0.6), 3.0)
		"cap":
			if _end >= 0.0:
				var u := _end / 0.35
				draw_circle(Vector2(0, -20), 14.0 + 20.0 * u, PINK * Color(1, 1, 1, 0.6 * (1.0 - u)))
				for i in 9:
					draw_circle(Vector2(0, -20) + Vector2.from_angle(i * TAU / 9.0) * (12.0 + 28.0 * u), 3.0 * (1.0 - u), Color(1, 0.85, 0.95, 1.0 - u))
				return
			var k := clampf(_t / warn, 0.0, 1.0)
			var hh := 26.0 * minf(1.0, k * 1.8)
			var w := 8.0 + 6.0 * k + (sin(_t * 45.0) * 1.2 if k > 0.7 else 0.0)
			draw_rect(Rect2(-27, -1.5, 54, 2.5), PINK * Color(1, 1, 1, 0.25 + 0.5 * k))
			draw_colored_polygon(PackedVector2Array([Vector2(-2.5, 0), Vector2(-1.8, -hh), Vector2(1.8, -hh), Vector2(3.0, 0)]), Color(0.72, 0.68, 0.66))
			var pts := PackedVector2Array()
			for i in 11:
				var a := PI + i * PI / 10.0
				pts.append(Vector2(cos(a) * w, -hh + 1.0 + sin(a) * w * 0.8))
			draw_colored_polygon(pts, Color(0.45, 0.1, 0.25).lerp(Color(1.0, 0.45, 0.75), k))
			draw_line(Vector2(-w, -hh + 1.5), Vector2(w, -hh + 1.5), Color(0.25, 0.08, 0.2), 1.5)
			for q: Vector2 in [Vector2(-0.5, -0.35), Vector2(0.1, -0.6), Vector2(0.55, -0.3)]:
				draw_circle(Vector2(q.x * w, -hh + q.y * w), 1.4, Color(0.95, 0.86, 0.8))
		"ink", "glob":
			if _end >= 0.0:
				var u := _end / 0.35
				for i in 7:
					var a := PI + (i + 0.5) * PI / 7.0
					draw_circle(Vector2(cos(a) * 22.0 * u, sin(a) * 16.0 * u * (1.0 - u) * 3.0), 3.0 * (1.0 - u), tint.lightened(0.25))
				return
			if kind == "glob":
				var d := velocity.normalized()
				draw_line(-d * 15.0, Vector2.ZERO, tint.darkened(0.2), 4.0)
				draw_circle(Vector2.ZERO, 6.5, tint.darkened(0.45))
				draw_circle(Vector2.ZERO, 5.0, tint)
				draw_circle(Vector2(-1.5, -1.5), 1.5, tint.lightened(0.6))
				return
			var g := floor_y - global_position.y
			var k := clampf(_t / warn, 0.0, 1.0)
			draw_rect(Rect2(-14.0, g - 2.0, 28.0, 3.0), Color(1.0, 0.35, 0.45, 0.25 + 0.5 * k))
			var r := 3.0 + 4.0 * k
			draw_line(Vector2(0, -r - 9.0 * k), Vector2.ZERO, tint.lightened(0.2), 3.0)
			draw_circle(Vector2.ZERO, r + 1.0, tint.lightened(0.35))
			draw_circle(Vector2.ZERO, r, tint)
			draw_circle(Vector2(-1.5, -1.5), 1.3, Color(0.8, 0.75, 1.0))
