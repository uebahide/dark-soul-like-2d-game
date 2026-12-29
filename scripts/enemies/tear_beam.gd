class_name TearBeam
extends Node2D
## 石の海神像の「悲しみの顔」の涙。目から出た光る水が、床をなめるように動く。床に当たっている所を とびこえる。盾では受けられない

const HIGH := 26.0

var damage := 16.0
var time := 1.0             ## 片道の時間
var back := false           ## もどってくるか（第2形態）
var _from_x := 0.0
var _to_x := 0.0
var _t := 0.0
var _hit := false
var _trail: Array[Vector3] = []


## eye は目の場所、from_x から to_x まで 床（floor_y）をなめる
static func make(parent: Node, eye: Vector2, floor_y: float, from_x: float, to_x: float, damage_: float, back_ := false) -> TearBeam:
	var b := TearBeam.new()
	b.damage = damage_
	b.back = back_
	b._from_x = from_x - eye.x
	b._to_x = to_x - eye.x
	b.set_meta("floor", floor_y - eye.y)
	b.z_index = 4
	parent.add_child(b)
	b.global_position = eye
	b.add_to_group("tear_beams")
	return b


func tip() -> Vector2:
	var k := _t / time
	if k > 1.0:
		k = 2.0 - k
	return Vector2(lerpf(_from_x, _to_x, clampf(k, 0.0, 1.0)), float(get_meta("floor")))


func _physics_process(delta: float) -> void:
	var was := _t
	_t += delta
	queue_redraw()
	if back and was <= time and _t > time:
		_hit = false
	if _t >= time * (2.0 if back else 1.0):
		queue_free()
		return
	var at := tip()
	_trail.append(Vector3(at.x, at.y, _t))
	if _trail.size() > 26:
		_trail.pop_front()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not _hit:
		var to := p.global_position - global_position - at
		if absf(to.x) < 13.0 and to.y > -HIGH + 5.0 and to.y < 12.0:
			_hit = p.take_hit(damage, global_position.x, 150.0, true)


func _draw() -> void:
	var at := tip()
	for q in _trail:
		var a := 1.0 - (_t - q.z) / 0.45
		if a > 0.0:
			draw_circle(Vector2(q.x, q.y - 2.0 - 12.0 * a * absf(sin(q.x))), 1.0 + 3.0 * a, Color(0.5, 0.85, 1.0, 0.7 * a))
	for z in [-6.0, 6.0]:
		var a := Vector2(z, 0)
		var b := at + Vector2(z * 0.5, 0)
		var w := 5.0 + sin(_t * 50.0 + z) * 1.0
		draw_line(a, b, Color(0.1, 0.35, 0.8, 0.45), w + 5.0)
		draw_line(a, b, Color(0.4, 0.8, 1.0, 0.9), w)
		draw_line(a, b, Color(0.95, 1.0, 1.0), w * 0.4)
	for i in 9:
		var an := -PI * (i + 0.5) / 9.0
		var l := 9.0 + 9.0 * absf(sin(_t * 31.0 + i * 2.1))
		draw_line(at, at + Vector2(cos(an), sin(an)) * l, Color(0.8, 0.97, 1.0, 0.9), 2.0)
