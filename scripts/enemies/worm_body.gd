class_name WormBody
extends Node2D
## 根をはむ大虫の体。頭の通った道を、ふしが あとから ついていく。床より下は かくす。
## 動き（mode）：arc＝とびこえる／plow＝地面をはう／stand＝床から立ちあがる（goal へ頭を動かす）／dead＝くずれ落ちる／""＝地面の下
## 使うのは root_worm.gd。絵は tools/art/monsters/root_worm.py

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/root_worm_seg.png"))
const GAP := 25.0
const KINDS := [0, 1, 0, 2, 3, 0, 1, 2, 0, 3, 0]
const CODE := "shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float floor_y = 100000.0;
varying float wy;
void vertex() { wy = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y; }
void fragment() {
	if (wy > floor_y) { discard; }
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	COLOR = c * COLOR;
}"

var boss: Enemy
var floor_y := 0.0
var mode := ""
var head := Vector2.ZERO
var angle := 0.0
var goal := Vector2.ZERO        ## stand のとき、頭の行き先
var speed := 400.0
var base_x := 0.0
var look := 0.0
var hit := false                ## この動きで もう当てたか
var head_sprite: AnimatedSprite2D
var marks: Array = []           ## 土が もりあがる場所 [x, 残り時間]
var _segs: Array[Sprite2D] = []
var _parts: Array[EnemyPart] = []
var _trail: PackedVector2Array = []
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _apex := 150.0
var _k := 0.0
var _dur := 1.0
var _left := 0.0
var _t := 0.0
var _fall: Array = []


static func make(owner_: Enemy, count: int, mat: ShaderMaterial, head_: AnimatedSprite2D) -> WormBody:
	var b := WormBody.new()
	b.boss = owner_
	b.top_level = true
	owner_.add_child(b)
	b.global_position = Vector2.ZERO
	for i in range(count, -1, -1):
		var s := Sprite2D.new()
		s.texture = TEX
		s.hframes = 4
		s.vframes = 4
		s.material = mat
		s.frame = 12 if i == count else KINDS[i % KINDS.size()]
		b.add_child(s)
		b._segs.push_front(s)
	for i in count + 1:
		var p := EnemyPart.make(owner_, Vector2(30, 30), 0.6)
		p.top_level = true
		b._parts.append(p)
	b.head_sprite = head_
	if head_.get_parent() == null:
		head_.material = mat
		b.add_child(head_)
	b.hide_body()
	return b


func length() -> float:
	return _segs.size() * GAP


func hide_body() -> void:
	mode = ""
	head = Vector2(head.x, floor_y + 120.0)
	_trail = [head, head + Vector2(0, 600)]


# ---------- 動きの始まり ----------
func arc(from_x: float, to_x: float, apex: float) -> void:
	mode = "arc"
	hit = false
	_from = Vector2(from_x, floor_y + 34.0)
	_to = Vector2(to_x, floor_y + 34.0)
	_apex = apex
	_k = 0.0
	_dur = clampf(absf(to_x - from_x) / 250.0, 0.75, 1.15)
	head = _from
	_trail = [head, head + Vector2(0, 600)]


func plow(from_x: float, to_x: float) -> void:
	mode = "plow"
	hit = false
	_from = Vector2(from_x, floor_y + 34.0)
	_to = Vector2(to_x, 0)
	head = _from
	_trail = [head, head + Vector2(0, 600)]


func stand(x: float) -> void:
	mode = "stand"
	hit = false
	base_x = x
	head = Vector2(x, floor_y + 40.0)
	goal = Vector2(x, floor_y - 104.0)
	speed = 460.0
	angle = -PI / 2.0


func sink() -> void:
	if mode == "stand":
		mode = "sink"
		goal = Vector2(base_x, floor_y + 70.0)
		speed = 330.0
	elif mode != "":
		_down()


func _down() -> void:
	mode = "down"
	_left = length() + 70.0


func fall_dead() -> void:
	mode = "dead"
	_fall.clear()
	for i in _segs.size() + 1:
		_fall.append(Vector2(randf_range(-40, 40), randf_range(-90, 0)))


func mark(x: float, time: float) -> void:
	marks.append([x, time, time])


# ---------- 毎コマ ----------
func update(delta: float) -> void:
	_t += delta
	var before := head
	match mode:
		"arc":
			_k += delta / _dur
			head = _from.lerp(_to, _k) - Vector2(0, 4.0 * (_apex + 34.0) * _k * (1.0 - _k))
			if _k >= 1.0:
				_down()
		"plow":
			var dir := signf(_to.x - _from.x)
			var left := absf(_to.x - head.x)
			var y := floor_y - 15.0 + sin(_t * 12.0) * 4.0
			head = Vector2(head.x + dir * 265.0 * delta, move_toward(head.y, y if left > 40.0 else floor_y + 40.0, 230.0 * delta))
			if left < 8.0:
				_down()
		"down":
			head += Vector2(signf(_to.x - _from.x) * 40.0, 360.0) * delta
			_left -= 360.0 * delta
			if _left <= 0.0:
				hide_body()
		"stand", "sink":
			head = head.move_toward(goal, speed * delta)
			if mode == "sink" and head.y > floor_y + 60.0:
				hide_body()
		"dead":
			_do_fall(delta)
			return
	if mode in ["arc", "plow", "down"]:
		if head.distance_to(before) > 0.5:
			angle = lerp_angle(angle, (head - before).angle(), minf(1.0, delta * 22.0))
		_trail.insert(0, head)
		if _trail.size() > 120:
			_trail.resize(120)
	elif mode == "stand":
		angle = lerp_angle(angle, look, minf(1.0, delta * 13.0))
		var a := Vector2(base_x, floor_y + 40.0)
		var c := Vector2(base_x + (base_x - head.x) * 0.25, minf(head.y, floor_y - 60.0) - 26.0)
		_trail = []
		for i in 15:
			var u := i / 14.0
			_trail.append(head * (1.0 - u) * (1.0 - u) + c * 2.0 * u * (1.0 - u) + a * u * u)
		_trail.append(a + Vector2(0, 600))
	elif mode == "sink":
		_trail = [head, Vector2(base_x, floor_y + 90.0), Vector2(base_x, floor_y + 800.0)]
		angle = lerp_angle(angle, -PI / 2.0, delta * 8.0)
	_place()
	for m in marks:
		m[1] -= delta
	marks = marks.filter(func(m: Array) -> bool: return m[1] > 0.0)
	queue_redraw()


func _place() -> void:
	var i := 0
	var d := 0.0
	var want := GAP * 0.95
	for s in _segs.size():
		while i < _trail.size() - 2 and d + _trail[i].distance_to(_trail[i + 1]) < want:
			d += _trail[i].distance_to(_trail[i + 1])
			i += 1
		var a := _trail[i]
		var b := _trail[i + 1]
		var l := maxf(0.01, a.distance_to(b))
		var pos := a.lerp(b, (want - d) / l)
		if mode == "plow" or (mode == "down" and _to.y == 0.0):
			pos.y += maxf(0.0, s - 1) * 11.0       # はうときは、うしろの方が 土の中
		var seg := _segs[s]
		seg.position = pos
		seg.rotation = (a - b).angle()
		seg.flip_v = absf(wrapf(seg.rotation, -PI, PI)) > PI * 0.5
		if seg.frame < 12:
			seg.frame = KINDS[s % KINDS.size()] + 4 * (int(_t * 9.0 + s) % 3)
		_parts[s].global_position = pos
		_parts[s].on = mode != "" and pos.y < floor_y + 6.0
		want += GAP
	_set_head()


func _set_head() -> void:
	head_sprite.global_position = head
	head_sprite.global_rotation = angle
	head_sprite.flip_v = absf(wrapf(angle, -PI, PI)) > PI * 0.5


## 主人公に ふれているか
func touches(p: Player, head_only := false) -> bool:
	var c := p.global_position + Vector2(0, -16)
	if head.y < floor_y + 14.0 and head.distance_to(c) < (31.0 if mode != "plow" else 24.0):
		return true
	if head_only:
		return false
	for s in _segs:
		if s.position.y < floor_y + 4.0 and s.position.distance_to(c) < (23.0 if mode != "plow" else 17.0):
			return true
	return false


func _do_fall(delta: float) -> void:
	for p in _parts:
		p.on = false
	for i in _fall.size():
		var v: Vector2 = _fall[i]
		var at := head if i == _fall.size() - 1 else _segs[i].position
		if at.y > floor_y + 10.0 and _t < 9999.0 and at.y > floor_y + 30.0:
			continue                 # はじめから 土の中
		v.y += 620.0 * delta
		at += v * delta
		if at.y > floor_y - 15.0:
			at.y = floor_y - 15.0
			v = Vector2(v.x * 0.9, -v.y * 0.25)
		_fall[i] = v
		if i == _fall.size() - 1:
			head = at
			angle = lerp_angle(angle, 0.35 if absf(wrapf(angle, -PI, PI)) < PI * 0.5 else PI - 0.35, delta * 6.0)
		else:
			_segs[i].position = at
			_segs[i].rotation += v.x * 0.03 * delta
	_set_head()


## 土の もりあがり・出入り口の土くれ
func _draw() -> void:
	var spots: Array = []
	for m in marks:
		spots.append([m[0], 0.55 + 0.45 * (1.0 - m[1] / m[2])])
	if mode != "" and mode != "dead":
		var up := head.y < floor_y
		for s in _segs:
			var now := s.position.y < floor_y
			if now != up:
				spots.append([s.position.x, 0.8])
			up = now
	for q in spots:
		var k: float = q[1]
		draw_rect(Rect2(q[0] - 30.0 * k, floor_y - 2.0, 60.0 * k, 3.0), Color(0.78, 0.5, 0.26, 0.75 * k))
		for i in 13:
			var x: float = q[0] + (i - 6) * 5.4 * k
			var h := absf(sin(_t * 23.0 + i * 2.1)) * 21.0 * k * (1.0 - absf(i - 6) / 8.0)
			var r := 5.2 - absf(i - 6) * 0.45
			draw_circle(Vector2(x, floor_y - 1.0 - h), r + 1.0, Color(0.09, 0.06, 0.05))
			draw_circle(Vector2(x, floor_y - 1.0 - h), r, Color(0.36, 0.23, 0.14) if i % 2 else Color(0.62, 0.43, 0.26))
