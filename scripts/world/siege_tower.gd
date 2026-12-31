class_name SiegeTower
extends AnimatableBody2D
## 車輪のついた攻城やぐら。てっぺんに乗ると、敵の城壁まで ごろごろ進む。主人公が反対側にいれば むかえに行く。
## 位置は いちばん左にいるときの、地面の まん中。

@export var travel := 480.0
@export var speed := 42.0
@export var decks: Array = [-32.0, -80.0, -128.0, -176.0, -224.0]     ## 床の高さ（最後が てっぺん）

const HALF := 56.0

var _x0 := 0.0
var _at := 0.0
var _goal := 0.0
var _on := 0.0
var _left := true
var _t := 0.0
var _art := Sprite2D.new()
var _wheels: Array = []


func _ready() -> void:
	add_to_group("siege_tower")
	collision_layer = 8          # 下から ぬけられる床
	collision_mask = 0
	sync_to_physics = false
	z_index = -2
	_x0 = position.x
	for y in decks:
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		s.shape.size = Vector2(HALF * 2.0 - 6.0, 8)
		s.position.y = y + 4.0
		s.one_way_collision = true
		add_child(s)
	_art.texture = Art.tex("props/siege_tower")
	_art.position.y = -119.0        # 絵の地面は 上から244
	add_child(_art)
	for x in [-40.0, 40.0]:
		var w := Sprite2D.new()
		w.texture = Art.tex("props/siege_wheel")
		w.position = Vector2(x, -15)
		add_child(w)
		_wheels.append(w)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var rel := p.global_position - global_position
	var top: float = decks[-1]
	var riding: bool = absf(rel.x) < HALF + 4.0 and absf(rel.y - top) < 8.0 and p.is_on_floor()
	if _at == _goal:
		if riding:
			_on += delta
			if _left and _on > 0.6:
				_left = false
				_goal = travel if _at == 0.0 else 0.0
				Game.sfx("clang", -6.0, 0.0)
		else:
			_on = 0.0
			_left = true
			var side := 0.0 if p.global_position.x < _x0 + travel / 2.0 else travel
			if side != _at and absf(rel.x) > 200.0 and absf(rel.y) < 420.0:
				_goal = side
	elif not riding and _goal == travel and rel.x < -HALF - 30.0 and _at < travel * 0.6:
		_goal = 0.0              # とちゅうで落ちたら、もどってくる
	var was := _at
	_at = move_toward(_at, _goal, speed * delta)
	position.x = _x0 + _at
	if _at != was:
		_t += delta
		for w in _wheels:
			w.rotation += (_at - was) / 15.0
		_art.rotation = sin(_t * 7.0) * 0.004
		if fmod(_t, 0.55) < delta:
			Game.sfx("roll", -15.0)
			if absf(rel.x) < 400.0:
				p.shake(1.0)
