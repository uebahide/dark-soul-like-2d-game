class_name Hot
extends RefCounted
## 鍛冶場の仕かけの、共通の道具（湯気・火の粉・とけた鉄の帯・明かり）


static func steam(p: CPUParticles2D, amount := 24, spread := 18.0) -> void:
	p.amount = amount
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(spread, 2)
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -30)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 46.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color_ramp = _ramp(Color(0.92, 0.88, 0.84, 0.42), Color(0.8, 0.78, 0.78, 0.0))
	p.z_index = 5


static func sparks(p: CPUParticles2D, amount := 18) -> void:
	p.amount = amount
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.gravity = Vector2(0, 420)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 190.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color_ramp = _ramp(Color(1.0, 0.86, 0.42), Color(0.9, 0.22, 0.05, 0.0))
	p.z_index = 6


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


## とけた鉄・溶岩の帯。falling＝上から下へ流れる
static func molten(size: Vector2, falling := true) -> ColorRect:
	var r := ColorRect.new()
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/lava.gdshader")
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("falling", falling)
	r.material = m
	return r


static func glow(energy := 1.0, scale := 1.6) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = load("res://assets/props/light.png")
	l.color = Color(1.0, 0.5, 0.18)
	l.energy = energy
	l.texture_scale = scale
	return l
