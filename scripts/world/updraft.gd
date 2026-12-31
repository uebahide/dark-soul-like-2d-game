class_name Updraft
extends Area2D
## 吹き上げる風。中に入ると、上へ運ばれる。いちばん上では ふわふわと とどまる。位置は 風の下のはしの まん中。

@export var size := Vector2(64, 300)
@export var speed := 190.0
@export var tint := Color(0.86, 0.96, 1.0)

var _in := false
var _time := 0.0
var _lines: Array = []


func _ready() -> void:
	add_to_group("updrafts")
	collision_layer = 0
	collision_mask = 2
	z_index = 3
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = size
	s.position.y = -size.y / 2.0
	add_child(s)
	for i in int(size.x / 2.6):                  # 風のすじ（描くのは _draw）
		_lines.append([randf(), randf_range(0.7, 1.35), randf_range(0.6, 1.0), randf() * TAU])
	var p := CPUParticles2D.new()                # まい上がる雪
	p.amount = int(size.y / 5.0)
	p.lifetime = size.y / 210.0
	p.preprocess = p.lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.46, 4)
	p.direction = Vector2(0, -1)
	p.spread = 4.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 160.0
	p.initial_velocity_max = 230.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.4
	p.color_ramp = _fade()
	add_child(p)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for l in _lines:
		var head := fposmod(l[0] + _time * l[1] * 260.0 / size.y, 1.25)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in 12:
			var u: float = head - k * 14.0 / size.y
			if u < 0.0 or u > 1.0:
				continue
			var x: float = (fposmod(l[0] * 7.3, 1.0) - 0.5) * size.x * 0.9 + sin(u * size.y / 46.0 + l[3]) * 6.0
			pts.append(Vector2(x, -u * size.y))
			cols.append(Color(tint, 0.8 * l[2] * (1.0 - k / 12.0) * smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.86, u)))
		if pts.size() > 1:
			draw_polyline_colors(pts, cols, 1.5 * l[2] + 0.5)


func _fade() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return g


func _physics_process(delta: float) -> void:
	var now := false
	for b in get_overlapping_bodies():
		if b is Player and b.state != Player.State.DEAD:
			now = true
			if not _in:
				Game.sfx("spell_wind_blade_cast", -12.0, 0.1)
			var top := global_position.y - size.y + 26.0
			var want := -speed * clampf((b.global_position.y - top) / 40.0, -0.3, 1.0)      # 上のはしに近づくと ゆっくりに
			b.velocity.y = move_toward(b.velocity.y, want, 2400.0 * delta)
	_in = now
