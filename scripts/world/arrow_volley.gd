class_name ArrowVolley
extends Node2D
## 城からの矢の雨。角笛が鳴り、空から いっせいに降る。屋根の下に かくれるか、盾で受ける。位置は 左上。

@export var size := Vector2(600, 900)
@export var damage := 16.0
@export var every := 6.5

const WARN := 1.5
const RAIN := 1.4

var _wait := 3.0
var _warn := 0.0
var _rain := 0.0
var _arrows: Array = []
var _stuck: Array = []
var _tex: Texture2D


func _ready() -> void:
	z_index = 8
	_tex = Art.tex("props/arrow")


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var here := Rect2(global_position, size).has_point(p.global_position + Vector2(0, -8)) and p.state != Player.State.DEAD
	if _warn > 0.0:
		_warn -= delta
		if _warn <= 0.0:
			_rain = RAIN
			Game.sfx("sub_bow_use", -4.0)
	elif _rain > 0.0:
		_rain -= delta
		if here:
			for i in 2:
				_spawn(p.global_position + Vector2(randf_range(-230.0, 230.0), 0))
			if randf() < delta * 5.0:
				_spawn(p.global_position)
	elif here:
		_wait -= delta
		if _wait <= 0.0:
			_wait = every
			_warn = WARN
			Game.sfx("roar", -14.0)
			p.pop_text("矢の雨！ かくれろ", Color(1.0, 0.75, 0.5))
	var space := get_world_2d().direct_space_state
	for a in _arrows:
		var from: Vector2 = a[0]
		var to: Vector2 = from + a[1] * delta
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 9))
		if not hit.is_empty():
			a[2] = 0.0
			_stuck.append([to_local(hit.position), a[1].angle(), 2.5])
			continue
		a[0] = to
		a[2] -= delta
		if absf(p.global_position.x - to.x) < 7.0 and to.y > p.global_position.y - 27.0 and to.y < p.global_position.y:
			a[2] = 0.0
			p.take_hit(damage, to.x - signf(a[1].x) * 20.0, 60.0)
	_arrows = _arrows.filter(func(a): return a[2] > 0.0)
	for s in _stuck:
		s[2] -= delta
	_stuck = _stuck.filter(func(s): return s[2] > 0.0)
	queue_redraw()


## 飛ぶ向き（右上の城から 左下へ）を さかのぼった所から射る
func _spawn(at: Vector2) -> void:
	var v := Vector2(-150, 470)
	_arrows.append([at - v * randf_range(0.62, 0.8), v, 2.6])


func _draw() -> void:
	for a in _arrows:
		draw_set_transform(to_local(a[0]), a[1].angle())
		draw_texture(_tex, -_tex.get_size() / 2.0)
	for s in _stuck:
		draw_set_transform(s[0], s[1])
		draw_texture(_tex, Vector2(-_tex.get_width() * 0.7, -_tex.get_height() / 2.0), Color(1, 1, 1, minf(1.0, s[2])))
	draw_set_transform(Vector2.ZERO)


## テスト用：空いている矢の数
func falling() -> int:
	return _arrows.size()
