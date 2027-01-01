class_name ForestMood
extends Node
## 森を進むほど、空と光が変わる：夕焼け → 暗い墓地 → 石の橋で ぱっと開けた夕日 → たそがれの城下町 → 夜の城門。
## stops は [列, 全体の明るさ, 空と遠景の色, もやの強さ, 日のすじの強さ] を 左から順に。間は なめらかに混ぜる。
## 地下（under より下）では、上の明るさに関係なく cave の明るさにする。

@export var stops: Array = []
@export var under := Rect2()
@export var cave := Color(0.56, 0.58, 0.72)

var _x := -1.0
var _dark: CanvasModulate
var _skies: Array = []
var _castle: Node2D


func _ready() -> void:
	var level := get_parent()
	_dark = level.get_node("Darkness")
	for n in ["Sky", "Far", "Near"]:
		_skies.append(level.get_node("Background/%s/Sprite" % n))
	_castle = level.get_node_or_null("Background/Castle/Sprite")


func _process(delta: float) -> void:
	var c := get_viewport().get_camera_2d()
	if c == null or stops.is_empty():
		return
	var at := c.get_screen_center_position()
	var x := at.x / 16.0
	var k := minf(1.0, delta * 2.5)
	if _x < 0.0 or absf(x - _x) > 40.0:
		k = 1.0
	_x = x
	var i := 0
	while i < stops.size() - 2 and x > stops[i + 1][0]:
		i += 1
	var a: Array = stops[i]
	var b: Array = stops[i + 1]
	var t := smoothstep(a[0], b[0], x)
	var dark: Color = (a[1] as Color).lerp(b[1], t)
	if under.has_point(at):
		dark = cave
	_dark.color = _dark.color.lerp(dark, k)
	var sky: Color = (a[2] as Color).lerp(b[2], t)
	for s: CanvasItem in _skies:
		s.self_modulate = s.self_modulate.lerp(sky, k)
	if _castle:
		_castle.self_modulate = _castle.self_modulate.lerp(sky, k)
	var air := get_parent().get_node_or_null("Air")
	if air and air.get("_back_mat"):
		air._back_mat.set_shader_parameter("fog", lerpf(a[3], b[3], t))
		air._back_mat.set_shader_parameter("ray", lerpf(a[4], b[4], t))
		air._back_mat.set_shader_parameter("haze", lerpf(a[4], b[4], t) * 0.45)
