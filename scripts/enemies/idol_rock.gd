class_name IdolRock
extends Node2D
## 石の海神像の部屋に落ちてくる石のかけら。床に影が出てから落ちる。盾で受けられる

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/idol_rock.png"))

var damage := 14.0
var warn := 0.55
var _look := Sprite2D.new()
var _t := 0.0
var _y := -200.0
var _v := 0.0
var _down := -1.0


static func make(parent: Node, floor_pos: Vector2, damage_: float, warn_ := 0.55) -> IdolRock:
	var r := IdolRock.new()
	r.damage = damage_
	r.warn = warn_
	r._look.texture = TEX
	r._look.position.y = r._y
	r._look.rotation = randf() * 6.0
	r.add_child(r._look)
	r.z_index = 3
	parent.add_child(r)
	r.global_position = floor_pos
	r.add_to_group("idol_rocks")
	return r


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _down >= 0.0:
		_down += delta
		modulate.a = clampf((0.7 - _down) / 0.4, 0.0, 1.0)
		if _down > 0.7:
			queue_free()
		return
	if _t < warn:
		_look.position = Vector2(sin(_t * 60.0) * 1.5, _y)
		return
	_v += 900.0 * delta
	_y += _v * delta
	_look.rotation += 4.0 * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and damage > 0.0:
		var to := p.global_position - global_position
		if absf(to.x) < 19.0 and _y > to.y - 46.0 and _y < to.y + 4.0:
			if p.take_hit(damage, global_position.x, 120.0, false):
				damage = 0.0
	if _y >= -9.0:
		_y = -9.0
		_down = 0.0
		Game.sfx("slam", -12.0)
	_look.position = Vector2(0, _y)


func _draw() -> void:
	if _down >= 0.0:
		for i in 6:
			var a := -0.4 - i * 0.46
			draw_circle(Vector2(cos(a), sin(a) * 0.6) * (10.0 + _down * 60.0), 3.0 - i % 3 * 0.7, Color(0.6, 0.65, 0.66, 0.8))
		return
	var k := clampf(_t / warn, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 8.0 + 9.0 * k, Color(0.0, 0.0, 0.0, 0.55))
	draw_arc(Vector2.ZERO, 8.0 + 9.0 * k, 0.0, TAU, 20, Color(1.0, 0.85, 0.4, 0.8 * k), 2.0)
