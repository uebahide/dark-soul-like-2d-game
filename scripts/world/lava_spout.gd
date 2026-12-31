class_name LavaSpout
extends Area2D
## 溶岩が ふき上がる所。ふくらんで あわが出たあと、柱になって ふき出す。位置は 溶岩の表面。

@export var height := 100.0
@export var damage := 28.0
@export var period := 3.4
@export var delay := 0.0

const WARN := 0.8
const ON := 0.9

var _t := 0.0
var _col: ColorRect
var _light := Hot.glow(0.0, 1.6)
var _bub := CPUParticles2D.new()
var _boiled := false


func _ready() -> void:
	_t = -delay
	collision_layer = 0
	collision_mask = 2
	z_index = 2
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(18, height - 8.0)
	s.position.y = -height / 2.0
	add_child(s)
	_col = Hot.molten(Vector2(28, height))
	add_child(_col)
	add_child(_light)
	Hot.sparks(_bub, 14)
	_bub.emitting = false
	add_child(_bub)


func _physics_process(delta: float) -> void:
	_t += delta
	var c := fposmod(_t, period)
	var a := period - WARN - ON
	var k := 0.0
	if c < a:
		_boiled = false
	elif c < a + WARN:
		k = 0.09 + 0.05 * sin(c * 26.0)
		if not _boiled:
			_boiled = true
			_bub.restart()
	else:
		var u := (c - a - WARN) / ON
		k = minf(1.0, u * 7.0) * (1.0 - smoothstep(0.72, 1.0, u))
	_col.visible = k > 0.0
	_col.scale.y = k
	_col.position = Vector2(-14, -height * k)
	_light.energy = k * 1.3
	_light.position.y = -height * k * 0.6
	if k > 0.6:
		for b in get_overlapping_bodies():
			if b is Player and b.take_hit(damage, global_position.x, 120.0, true):
				b.velocity.y = -220.0
