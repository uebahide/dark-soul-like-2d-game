class_name Ballista
extends StaticBody2D
## 城壁の大弓。引きしぼって光ってから、太い矢を まっすぐ撃つ。とびこえて近づき、たたきこわす。位置は 台の足もと。

@export var dir := -1.0
@export var damage := 26.0
@export var every := 2.8
@export var reach := 460.0
@export var ballista_id := ""

const DRAW := 0.9

var _t := 0.0
var _hp := 4
var _flash := 0.0
var _bolts: Array = []
var _pic := Sprite2D.new()


func _ready() -> void:
	add_to_group("ballistas")
	collision_layer = 4
	collision_mask = 0
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(40, 34)
	s.position.y = -17
	add_child(s)
	_pic.texture = Art.tex("props/ballista")
	_pic.position.y = -21
	_pic.flip_h = dir > 0.0
	add_child(_pic)
	if ballista_id != "" and Game.collected.has(ballista_id):
		_break(true)


func _break(quiet := false) -> void:
	_hp = 0
	collision_layer = 0
	_pic.rotation = -0.5 * dir
	_pic.position.y = -10
	_pic.modulate = Color(0.45, 0.42, 0.42)
	z_index = -4
	if not quiet:
		Game.sfx("slam", -4.0)
		if ballista_id != "":
			Game.collected.append(ballista_id)


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _hp <= 0:
		return false
	_hp -= 1
	_flash = 1.0
	Game.sfx("sub_hammer_hit", -6.0)
	if _hp <= 0:
		_break()
	return true


func arrow_hit() -> void:
	take_hit(0.0, 0.0)


func _physics_process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 5.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	if _hp > 0:
		var d := p.global_position - global_position
		if d.x * dir > -8.0 and absf(d.x) < reach and absf(d.y) < 130.0:
			_t += delta
		else:
			_t = minf(_t, every - DRAW)
		if _t >= every:
			_t = 0.0
			_bolts.append([global_position + Vector2(24.0 * dir, -15), 3.0])
			Game.sfx("sub_bow_use", 0.0, 0.0)
		var k := clampf((_t - every + DRAW) / DRAW, 0.0, 1.0)
		_pic.position.x = -dir * 3.0 * k + (randf_range(-0.6, 0.6) if k > 0.6 else 0.0)
		_pic.modulate = Color(1, 1, 1).lerp(Color(1.7, 1.25, 0.8), maxf(k * 0.8, _flash))
	for b in _bolts:
		var to: Vector2 = b[0] + Vector2(dir * 300.0 * delta, 0)
		if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(b[0], to, 1)).is_empty():
			b[1] = 0.0
			Game.sfx("clang", -12.0)
			continue
		b[0] = to
		b[1] -= delta
		if absf(p.global_position.x - to.x) < 18.0 and absf(p.global_position.y - 13.0 - to.y) < 15.0:
			if p.take_hit(damage, to.x - dir * 8.0, 200.0):
				b[1] = 0.0
	_bolts = _bolts.filter(func(b): return b[1] > 0.0)
	queue_redraw()


func _draw() -> void:
	var tex := Art.tex("props/ballista_bolt")
	for b in _bolts:
		draw_set_transform(to_local(b[0]), 0.0, Vector2(dir, 1.0))
		draw_texture(tex, -tex.get_size() / 2.0)
	if _hp > 0 and _t > every - DRAW:        # どこを通るか、先に うすい線で見せる
		var k := (_t - every + DRAW) / DRAW
		draw_set_transform(Vector2.ZERO)
		draw_line(Vector2(24.0 * dir, -15), Vector2(reach * dir, -15), Color(1.0, 0.7, 0.4, 0.22 * k), 1.5)
