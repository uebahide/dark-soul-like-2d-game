class_name ChainRide
extends AnimatableBody2D
## くさりで つるした台。乗ると動きだし、溶岩の上を 向こう岸まで運ぶ。降りると、主人公に近いほうの岸で待つ。
## 位置は 台の上の面の まん中。

@export var travel := 1000.0
@export var speed := 62.0
@export var rope := 120.0          ## レールまでの高さ

const HALF := 44.0

var riding := false
var _x0 := 0.0
var _at := 0.0
var _dir := 1.0
var _on := 0.0
var _off := 0.0
var _art := Node2D.new()
var _v := 0.0


func _ready() -> void:
	_x0 = position.x
	add_to_group("chain_ride")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(HALF * 2.0, 8)
	s.position.y = 4
	s.one_way_collision = true
	add_child(s)
	add_child(_art)
	for x in [-38.0, 38.0]:
		var c := Sprite2D.new()
		c.texture = Art.tex("props/chain")
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		c.region_enabled = true
		c.region_rect = Rect2(0, 0, 8, rope)
		c.position = Vector2(x, -rope / 2.0)
		_art.add_child(c)
	var b := Sprite2D.new()
	b.texture = Art.tex("props/ride_plate")
	b.position.y = 8
	_art.add_child(b)
	var t := Sprite2D.new()
	t.texture = Art.tex("props/ride_trolley")
	t.position.y = -rope
	_art.add_child(t)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var rel := p.global_position - global_position
	riding = absf(rel.x) < HALF + 5.0 and rel.y > -6.0 and rel.y < 4.0 and p.is_on_floor()
	var want := 0.0
	if riding:
		_off = 0.0
		_on += delta
		if _on > 0.45:
			if _at <= 0.0:
				_dir = 1.0
			elif _at >= travel and _v == 0.0:
				_dir = -1.0 if _on > 2.2 else 0.0      # 着いたあと すぐには もどらない
			want = _dir * speed
	else:
		_off += delta
		if _off > 0.8:
			_on = 0.0
			var here := p.global_position.x - (global_position.x - _at)
			if here < 70.0:
				want = -190.0
			elif here > travel - 70.0:
				want = 190.0
			else:                                        # とちゅうの足場にいるとき：行ったり来たり
				if _at <= 0.0:
					_dir = 1.0
				elif _at >= travel:
					_dir = -1.0
				elif _dir == 0.0:
					_dir = 1.0
				want = _dir * speed
		else:
			want = _v
	_v = move_toward(_v, want, 260.0 * delta)
	var next := clampf(_at + _v * delta, 0.0, travel)
	if next == _at and (_at <= 0.0 or _at >= travel):
		if absf(_v) > 20.0 and riding:
			_on = 0.0
			Game.sfx("clang", -10.0)
		_v = 0.0
	_at = next
	position.x = _x0 + _at
	_art.rotation = clampf(-_v * 0.0004, -0.03, 0.03)
