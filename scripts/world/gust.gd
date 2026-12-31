class_name Gust
extends Node2D
## ときどき横から吹く、強い風。吹く前に 雪がざわつく。岩やかべの かげに入ると 飛ばされない。位置は 左上。force がプラスなら右へ。

@export var size := Vector2(600, 160)
@export var force := 92.0
@export var calm := 2.6
@export var blow := 1.9
@export var delay := 0.0

const WARN := 0.8

var _t := 0.0
var _snow := CPUParticles2D.new()
var _sounded := false
var _lines: Array = []
var _show := 0.0


func _ready() -> void:
	add_to_group("gusts")
	_t = -delay
	z_index = 12
	_snow.amount = int(size.x * size.y / 900.0)
	_snow.lifetime = 0.7
	_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow.emission_rect_extents = Vector2(size.x / 2.0, size.y / 2.0)
	_snow.position = size / 2.0 - Vector2(signf(force) * 120.0, 0)
	_snow.direction = Vector2(signf(force), 0.05)
	_snow.spread = 3.0
	_snow.gravity = Vector2.ZERO
	_snow.initial_velocity_min = 380.0
	_snow.initial_velocity_max = 620.0
	_snow.texture = load("res://assets/props/rain.png")
	_snow.particle_flag_align_y = true
	_snow.scale_amount_min = 1.0
	_snow.scale_amount_max = 2.2
	_snow.color = Color(0.95, 0.98, 1.0, 0.8)
	_snow.emitting = false
	add_child(_snow)
	for i in int(size.x * size.y / 2600.0):      # 風のすじ
		_lines.append([randf(), randf(), randf_range(0.8, 1.3), randf() * TAU])


func _draw() -> void:
	if _show <= 0.01:
		return
	for l in _lines:
		var head: float = fposmod(l[0] + _t * l[2] * 520.0 / size.x, 1.15)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in 14:
			var u: float = head - k * 9.0 / size.x
			if u < 0.0 or u > 1.0:
				continue
			var x: float = u * size.x if force > 0.0 else (1.0 - u) * size.x
			pts.append(Vector2(x, l[1] * size.y + sin(u * size.x / 60.0 + l[3]) * 5.0))
			cols.append(Color(0.92, 0.97, 1.0, 0.75 * _show * (1.0 - k / 14.0)))
		if pts.size() > 1:
			draw_polyline_colors(pts, cols, 1.5)


## いまの風の強さ（0〜1）
func power() -> float:
	var c := fposmod(_t, calm + WARN + blow) - calm - WARN
	return 0.0 if c < 0.0 else smoothstep(0.0, 0.25, c) * (1.0 - smoothstep(blow - 0.3, blow, c))


func _physics_process(delta: float) -> void:
	_t += delta
	var c := fposmod(_t, calm + WARN + blow)
	_snow.emitting = c > calm and c < calm + WARN + blow - 0.4
	_show = move_toward(_show, 0.0 if c <= calm or c > calm + WARN + blow - 0.3 else (0.4 if c < calm + WARN else 1.0), delta * 3.0)
	queue_redraw()
	_snow.speed_scale = 0.45 if c < calm + WARN else 1.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or not Rect2(global_position, size).has_point(p.global_position + Vector2(0, -8)):
		_sounded = c > calm
		return
	if c > calm and not _sounded:
		Game.sfx("spell_wind_blade_cast", -8.0, 0.0)
	_sounded = c > calm
	var k := power()
	if k > 0.0 and p.state != Player.State.DEAD and not sheltered(p):
		var hit := p.move_and_collide(Vector2(force * k * delta, 0))
		if hit != null and hit.get_normal().y < -0.5:       # 坂の上でも 流される
			p.move_and_collide(hit.get_remainder().slide(hit.get_normal()))


## 風上に岩やかべがあるか
func sheltered(p: Player) -> bool:
	var from := p.global_position + Vector2(0, -13)
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(-signf(force) * 46.0, 0), 1)).is_empty()
