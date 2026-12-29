class_name AbyssDark
extends Node2D
## 迷い灯の大口が 灯を消したときの まっくらやみ。主人公のまわりだけ 少し見える。
## 中に いのる娘の灯が 3つうかぶ。赤くまたたいた灯（real）から、大口が出てくる

var lights: Array[Vector2] = []     ## 灯の場所（世界の座標）
var real := 0
var red := false                    ## 本物の灯が 赤くまたたく
var show_lights := false
var closing := false
var _k := 0.0
var _t := 0.0
var _shade := Sprite2D.new()


static func make(parent: Node) -> AbyssDark:
	var d := AbyssDark.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.035, 0.1, 1.0])
	g.colors = PackedColorArray([Color(0, 0.01, 0.04, 0.0), Color(0, 0.01, 0.04, 0.25), Color(0, 0.01, 0.04, 0.95), Color(0, 0.01, 0.04, 0.97)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 512
	tex.height = 512
	d._shade.texture = tex
	d._shade.scale = Vector2.ONE * 3.0
	d._shade.show_behind_parent = true
	d.add_child(d._shade)
	d.z_index = 6
	d.modulate.a = 0.0
	parent.add_child(d)
	d.add_to_group("abyss_dark")
	return d


func _physics_process(delta: float) -> void:
	_t += delta
	_k = move_toward(_k, 0.0 if closing else 1.0, delta * (3.0 if closing else 2.4))
	modulate.a = _k
	if closing and _k == 0.0:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null:
		global_position = p.global_position + Vector2(0, -20)
	queue_redraw()


func _draw() -> void:
	if not show_lights:
		return
	for i in lights.size():
		var o := lights[i] - global_position + Vector2(0, sin(_t * 2.6 + i * 2.0) * 3.0)
		var hot := red and i == real and fmod(_t, 0.16) < 0.11
		var c := Color(1.0, 0.25, 0.2) if hot else Color(0.5, 0.9, 1.0)
		draw_circle(o, 26.0, Color(c, 0.10))
		draw_circle(o, 16.0, Color(c, 0.18))
		# いのる娘の形
		var w := c.lightened(0.15 if hot else 0.6)
		draw_colored_polygon(PackedVector2Array([o + Vector2(-3, -6), o + Vector2(3, -6), o + Vector2(8, 17), o + Vector2(3, 13), o + Vector2(0, 19), o + Vector2(-3, 13), o + Vector2(-8, 17)]), w)
		draw_circle(o + Vector2(0, -9), 4.0, w)
		draw_polyline(PackedVector2Array([o + Vector2(0, -13), o + Vector2(3, -26), o + Vector2(-3, -40)]), Color(c, 0.5), 1.5)
