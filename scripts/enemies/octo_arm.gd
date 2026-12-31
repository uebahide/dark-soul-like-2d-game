class_name OctoArm
extends Node2D
## 大ダコの のびる足。4つの点（根もと・まげ1・まげ2・先）を動かすと、皮の絵がその形にそってのびる。
## ボスの子どもにして使うほか、床から突き出す足（burst）や、斬り落とされた足（severed）にもなる

static var SKIN: Texture2D = HdTex.of(preload("res://assets/sprites/octo_skin.png"))
const N := 18

var pts: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var goal: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var speed := 7.0            ## 形が変わる速さ
var wave := 5.0             ## くねる大きさ
var cut := 0.0              ## 1＝根もとだけ（斬り落とされた）
var line := Line2D.new()
var _t := randf() * 9.0

# 床から突き出す足
var _burst := false
var _warn := 0.6
var _life := 0.5
var _damage := 0.0
var _height := 74.0
var _hit := false
# 斬り落とされた足
var _severed := false


func _init() -> void:
	line.texture = SKIN
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.width = 24.0
	var c := Curve.new()
	c.add_point(Vector2(0, 1.0))
	c.add_point(Vector2(0.6, 0.62))
	c.add_point(Vector2(1, 0.14))
	line.width_curve = c
	add_child(line)


static func burst(parent: Node, floor_pos: Vector2, damage: float, warn := 0.6) -> OctoArm:
	var a := OctoArm.new()
	a._burst = true
	a._damage = damage
	a._warn = warn
	a._t = 0.0
	a.line.width = 20.0
	a.line.visible = false
	a.z_index = 2
	parent.add_child(a)
	a.global_position = floor_pos
	a.add_to_group("octo_bursts")
	return a


static func severed(parent: Node, pos: Vector2, shape: Array[Vector2], size := 1.0) -> void:
	var a := OctoArm.new()
	a.scale = Vector2.ONE * size
	a._severed = true
	a._t = 0.0
	a.z_index = 2
	parent.add_child(a)
	a.global_position = pos
	a.pts = shape.duplicate()
	a.goal = shape.duplicate()


func snap_to_goal() -> void:
	pts = goal.duplicate()


func _physics_process(delta: float) -> void:
	_t += delta
	if _burst:
		_do_burst()
	elif _severed:
		# のたうちまわって、しぼんで消える
		wave = 16.0 * maxf(0.0, 1.0 - _t / 1.6)
		modulate.a = clampf((2.2 - _t) / 0.6, 0.0, 1.0)
		if _t > 2.2:
			queue_free()
	else:
		var k := 1.0 - exp(-speed * delta)
		for i in 4:
			pts[i] = pts[i].lerp(goal[i], k)
	_shape()


func _shape() -> void:
	var out := PackedVector2Array()
	var end := lerpf(1.0, 0.24, cut)
	for i in N:
		var u := end * i / (N - 1.0)
		var p := pts[0].bezier_interpolate(pts[1], pts[2], pts[3], u)
		var q := pts[0].bezier_interpolate(pts[1], pts[2], pts[3], minf(u + 0.03, 1.03))
		var side := (q - p).normalized().orthogonal()
		var w := wave * (3.0 if _severed else 1.0)
		var at := p + side * sin(_t * (17.0 if _severed else 3.2) - u * 7.0) * w * u
		if not _burst:
			at.y = minf(at.y, -3.0)      # 床より下へは いかない
		out.append(at)
	line.points = out


func tip() -> Vector2:
	return pts[3]


func _do_burst() -> void:
	queue_redraw()
	if _t < _warn:
		return
	if not line.visible:
		line.visible = true
		Game.sfx("slam", -8.0)
	var u := _t - _warn
	var up := clampf(u / 0.09, 0.0, 1.0) if u < _life else clampf(1.0 - (u - _life) / 0.22, 0.0, 1.0)
	var h := _height * up
	wave = 5.0 * up
	pts = [Vector2(0, 2), Vector2(-5, -h * 0.4), Vector2(9, -h * 0.75), Vector2(-7, -h)]
	if not _hit and u < 0.3:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			var to := p.global_position - global_position
			if absf(to.x) < 19.0 and to.y > -h and to.y < 14.0:
				_hit = p.take_hit(_damage, global_position.x, 170.0, true)
	if u > _life + 0.22:
		queue_free()


func _draw() -> void:
	if not _burst or _t >= _warn + 0.1:
		return
	var k := clampf(_t / _warn, 0.0, 1.0)
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.25))
	draw_circle(Vector2.ZERO, 8.0 + 14.0 * k, Color(0.07, 0.02, 0.09, 0.75))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 28, Color(1.0, 0.3, 0.25, 0.3 + 0.6 * k), 2.5)
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var v := fmod(_t * 1.7 + i * 0.2, 1.0)
		draw_circle(Vector2(sin(i * 2.4) * 15.0, -v * 20.0), 2.2 * (1.0 - v), Color(0.6, 0.45, 0.7, 0.8))
