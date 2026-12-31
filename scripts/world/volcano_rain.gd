class_name VolcanoRain
extends Node2D
## 火山弾。主人公が このはばの中にいる間、空から 火の岩が落ちてくる。落ちる所は、先に 地面が赤く光る。位置は 左上。

@export var size := Vector2(400, 400)
@export var damage := 24.0
@export var every := 1.15

const WARN := 1.0
const R := 20.0

var _wait := 1.0
var _list: Array = []       # [落ちる所, 残りの秒数]
var _tex: Texture2D
var _boom := CPUParticles2D.new()
var _light := Hot.glow(0.0, 1.5)


func _ready() -> void:
	z_index = 4
	_tex = Art.tex("props/meteor")
	Hot.sparks(_boom, 26)
	_boom.emitting = false
	add_child(_boom)
	add_child(_light)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	_light.energy = move_toward(_light.energy, 0.0, delta * 3.0)
	_wait -= delta
	if _wait <= 0.0 and Rect2(global_position, size).has_point(p.global_position + Vector2(0, -8)) and p.state != Player.State.DEAD:
		_wait = every * randf_range(0.7, 1.3)
		var x := clampf(p.global_position.x + p.velocity.x * 0.7 + randf_range(-70.0, 70.0), global_position.x + 12.0, global_position.x + size.x - 12.0)
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, p.global_position.y - 60.0), Vector2(x, global_position.y + size.y + 80.0), 1))
		if not hit.is_empty():
			_list.append([to_local(hit.position), WARN])
	for m in _list:
		m[1] -= delta
		if m[1] <= 0.0:
			_land(m[0], p)
	_list = _list.filter(func(m): return m[1] > 0.0)
	queue_redraw()


func _land(at: Vector2, p: Player) -> void:
	_boom.position = at
	_boom.restart()
	_light.position = at + Vector2(0, -10)
	_light.energy = 1.6
	Game.sfx("slam", -13.0, 0.2)
	var d := p.global_position - to_global(at)
	if absf(d.x) < R + 5.0 and d.y > -34.0 and d.y < 12.0:
		p.take_hit(damage, to_global(at).x, 150.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and absf(e.global_position.x - to_global(at).x) < R and absf(e.global_position.y - to_global(at).y) < 24.0:
			e.take_hit(damage, to_global(at).x, 2.0, 80.0)


func _draw() -> void:
	for m in _list:
		var k: float = 1.0 - m[1] / WARN
		var at: Vector2 = m[0]
		draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, R * (0.4 + 0.6 * k), Color(1.0, 0.35, 0.1, 0.18 + 0.3 * k))
		draw_arc(Vector2.ZERO, R, 0.0, TAU, 24, Color(1.0, 0.7, 0.3, 0.4 + 0.5 * k), 2.0)
		draw_set_transform(Vector2.ZERO)
		if m[1] < 0.62:          # 空から落ちてくる
			var u: float = m[1] / 0.62
			var q := at + Vector2(-90.0, -300.0) * u
			for i in 7:
				draw_circle(q + Vector2(-3.0, -10.0) * i, 7.0 - i * 0.8, Color(1.0, 0.75 - i * 0.09, 0.25 - i * 0.03, 0.5 - i * 0.06))
			draw_set_transform(q, m[1] * 9.0)
			draw_texture_rect(_tex, Rect2(-10, -10, 20, 20), false)
			draw_set_transform(Vector2.ZERO)
