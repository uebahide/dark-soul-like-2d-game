class_name MetalPour
extends Area2D
## とけた鉄が、天井の口から どっと流れ落ちる。落ちる前に しずくが たれる。位置は 天井の口。

@export var height := 160.0
@export var width := 26.0
@export var damage := 30.0
@export var on_time := 1.5
@export var off_time := 1.9
@export var delay := 0.0

const WARN := 0.7

var _t := 0.0
var _flow: ColorRect
var _drip: ColorRect
var _light := Hot.glow(0.0, 1.8)
var _sparks := CPUParticles2D.new()
var _k := 0.0        # 下のはしが どこまで来たか（0〜1）
var _top := 0.0      # 上のはし


func _ready() -> void:
	_t = -delay
	collision_layer = 0
	collision_mask = 2
	z_index = 2
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(width - 8.0, height)
	s.position.y = height / 2.0
	add_child(s)
	_flow = Hot.molten(Vector2(width, height))
	_flow.position.x = -width / 2.0
	add_child(_flow)
	_drip = Hot.molten(Vector2(6, 26))
	add_child(_drip)
	var n := Sprite2D.new()
	n.texture = Art.tex("props/pour_mouth")
	n.position.y = 4.0
	add_child(n)
	_light.position.y = height - 10.0
	add_child(_light)
	Hot.sparks(_sparks, 22)
	_sparks.one_shot = false
	_sparks.explosiveness = 0.0
	_sparks.emitting = false
	_sparks.position.y = height - 2.0
	add_child(_sparks)


func _physics_process(delta: float) -> void:
	_t += delta
	var c := fposmod(_t, on_time + off_time)
	var on := c >= off_time
	var warn := not on and c >= off_time - WARN
	if on:
		if _k == 0.0:
			_near_sfx()
		_k = minf(1.0, _k + delta * 6.0)
		_top = 0.0
	elif _k > 0.0:
		_top += delta * 5.0
		if _top >= 1.0:
			_k = 0.0
			_top = 0.0
	_flow.visible = _k > 0.0
	_flow.position.y = _top * height
	_flow.scale.y = maxf(0.0, _k - _top)
	_drip.visible = warn
	_drip.position = Vector2(-3, 6.0 + 22.0 * fposmod(c * 2.6, 1.0))
	_sparks.emitting = on and _k >= 1.0
	_light.energy = move_toward(_light.energy, 1.2 if _k >= 1.0 else (0.25 if warn else 0.0), delta * 5.0)
	if _k >= 1.0 and on:
		for b in get_overlapping_bodies():
			if b is Player:
				b.take_hit(damage, global_position.x, 150.0, true)


func _near_sfx() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and absf(p.global_position.x - global_position.x) < 200.0 and absf(p.global_position.y - global_position.y) < 200.0:
		Game.sfx("spell_fire_ball_cast", -14.0, 0.1)
