class_name Pendulum
extends Node2D
## 天井からさがった、ゆれる大きな刃。位置は つるした所。

@export var length := 150.0
@export var swing := 58.0          ## ゆれる角度（度）
@export var period := 3.0
@export var phase := 0.0
@export var damage := 24.0

var _t := 0.0
var _was := 0.0
var _arm := Node2D.new()


func _ready() -> void:
	add_to_group("pendulums")
	z_index = 2
	add_child(_arm)
	var c := Sprite2D.new()
	c.texture = Art.tex("props/chain")
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.region_enabled = true
	c.region_rect = Rect2(0, 0, 8, length - 14.0)
	c.position.y = (length - 14.0) / 2.0
	_arm.add_child(c)
	var b := Sprite2D.new()
	b.texture = Art.tex("props/pendulum")
	b.position.y = length
	_arm.add_child(b)


func _physics_process(delta: float) -> void:
	_t += delta
	var a := sin((_t / period + phase) * TAU)
	_arm.rotation = deg_to_rad(swing) * a
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var blade := to_global(Vector2(0, length + 6.0).rotated(_arm.rotation))
	var d := p.global_position + Vector2(0, -13) - blade
	if signf(a) != signf(_was) and d.length() < 260.0:
		Game.sfx("swing", -12.0, 0.1)
	_was = a
	if absf(d.x) < 16.0 and absf(d.y) < 20.0:
		p.take_hit(damage, blade.x - cos((_t / period + phase) * TAU) * 10.0, 190.0, true)
