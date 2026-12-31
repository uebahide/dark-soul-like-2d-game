class_name Conveyor
extends StaticBody2D
## 動く床（鍛冶場の流れ作業の台）。上に乗った物を speed の向きへ運ぶ。敵も運ばれる。位置は左上のかど。

@export var width := 160.0
@export var speed := -46.0       ## 1秒に進むドット。マイナスは左向き

var _belt := Sprite2D.new()
var _rolls: Array = []
var _x := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	constant_linear_velocity = Vector2(speed, 0)
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(width, 16)
	s.position = Vector2(width / 2.0, 8)
	add_child(s)
	var n := int(width / 16.0)
	for i in n:
		var r := Sprite2D.new()
		r.texture = Art.tex("props/belt_roll")
		r.position = Vector2(8 + i * 16, 9)
		add_child(r)
		_rolls.append(r)
	_belt.texture = Art.tex("props/belt")
	_belt.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_belt.region_enabled = true
	_belt.centered = false
	add_child(_belt)


func _process(delta: float) -> void:
	_x = fposmod(_x - speed * delta, 32.0)
	_belt.region_rect = Rect2(_x, 0, width, 16)
	for r in _rolls:
		r.rotation += speed * delta / 6.0
