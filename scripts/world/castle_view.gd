class_name CastleView
extends Sprite2D
## 森の遠景のお城。主人公が進むほど 大きく近くなる（ユーザー「画面の奥の背景にある城に近づいていく」）。
## いっしょに、手前の木の列を はじまりの野原では消し、登るほど 林を下へさげる（見おろす感じになる）。

@export var from_x := 200.0        ## ここから
@export var to_x := 8000.0         ## ここまで進むと、いちばん大きい
@export var small := 0.27
@export var big := 0.68
@export var near_from := 700.0     ## 手前の木が見え始める所
@export var near_to := 2100.0

@onready var _far: Sprite2D = get_node_or_null("../../Far/Sprite")
@onready var _near: Sprite2D = get_node_or_null("../../Near/Sprite")
var _x := -1.0


func _ready() -> void:
	centered = false
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())


func _process(delta: float) -> void:
	var c := get_viewport().get_camera_2d()
	if c == null:
		return
	var x := c.get_screen_center_position().x
	_x = x if _x < 0.0 or absf(x - _x) > 600.0 else lerpf(_x, x, minf(1.0, delta * 4.0))
	var t := clampf((_x - from_x) / (to_x - from_x), 0.0, 1.0)
	var k := small * pow(big / small, t)           # 同じ歩数で、同じ割合ずつ大きくなる
	scale = Vector2(k, k)
	position = Vector2(lerpf(330.0, 270.0, t), lerpf(168.0, 204.0, t))
	if _far != null:
		_far.position.y = 62.0 * smoothstep(0.35, 0.95, t)
	if _near != null:
		_near.position.y = 86.0 * smoothstep(0.35, 0.95, t)
		_near.modulate.a = 0.75 * smoothstep(near_from, near_to, _x) * (1.0 - 0.9 * smoothstep(0.72, 0.95, t))
