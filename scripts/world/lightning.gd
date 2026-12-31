class_name LightningZone
extends Node2D
## 雷。主人公が この場所にいる間、近くに落ちる。落ちる所は 先に青白く光る。屋根や石の下にいれば当たらない。位置は 左上。

@export var size := Vector2(500, 900)
@export var damage := 24.0
@export var every := 2.4

const WARN := 0.95
const R := 15.0

var _wait := 1.5
var _at := Vector2.ZERO
var _t := 0.0           # 0 より大きい間：落ちる前
var _flash := 0.0
var _path := PackedVector2Array()
var _light := PointLight2D.new()


func _ready() -> void:
	z_index = 13
	_light.texture = load("res://assets/props/light.png")
	_light.color = Color(0.7, 0.82, 1.0)
	_light.energy = 0.0
	_light.texture_scale = 3.4
	add_child(_light)


func _physics_process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.2)
	_light.energy = _flash * 2.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	if _t > 0.0:
		_t -= delta
		if _t <= 0.0:
			_strike(p)
	else:
		_wait -= delta
		if _wait <= 0.0 and Rect2(global_position, size).has_point(p.global_position + Vector2(0, -8)) and p.state != Player.State.DEAD:
			_wait = every * randf_range(0.75, 1.25)
			var x := clampf(p.global_position.x + p.velocity.x * 0.5 + randf_range(-26.0, 26.0), global_position.x + 8.0, global_position.x + size.x - 8.0)
			var top := maxf(global_position.y, p.global_position.y - 230.0)
			var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, top), Vector2(x, p.global_position.y + 260.0), 9))
			if not hit.is_empty():
				_at = to_local(hit.position)
				_t = WARN
	queue_redraw()


func _strike(p: Player) -> void:
	_flash = 1.0
	_light.position = _at + Vector2(0, -20)
	_path = PackedVector2Array()
	for i in 15:
		_path.append(_at + Vector2(0.0 if i == 0 else randf_range(-11.0, 11.0), -i * 24.0))
	Game.sfx("slam", -5.0, 0.1)
	p.shake(3.0)
	var d := p.global_position - to_global(_at)
	if absf(d.x) < R + 5.0 and d.y < 12.0 and d.y > -300.0:
		p.take_hit(damage, to_global(_at).x, 120.0, true)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and absf(e.global_position.x - to_global(_at).x) < R and absf(e.global_position.y - to_global(_at).y) < 24.0:
			e.take_hit(damage, to_global(_at).x, 2.0, 60.0)


func _draw() -> void:
	if _t > 0.0:
		var k := 1.0 - _t / WARN
		draw_set_transform(_at, 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, R * 1.2, Color(0.6, 0.78, 1.0, 0.15 + 0.35 * k))
		draw_arc(Vector2.ZERO, R * 1.2, 0.0, TAU, 24, Color(0.85, 0.94, 1.0, 0.4 + 0.6 * k), 2.0)
		draw_set_transform(Vector2.ZERO)
		for i in 3:             # 小さな火花が 立ちのぼる
			var x := sin(_t * 43.0 + i * 2.1) * R
			draw_line(_at + Vector2(x, 0), _at + Vector2(x + sin(_t * 91.0 + i) * 5.0, -10.0 - 16.0 * k), Color(0.8, 0.92, 1.0, 0.4 + 0.5 * k), 1.0)
	if _flash > 0.0 and _path.size() > 1:
		draw_polyline(_path, Color(0.55, 0.7, 1.0, 0.45 * _flash), 9.0)
		draw_polyline(_path, Color(1, 1, 1, _flash), 2.5)
