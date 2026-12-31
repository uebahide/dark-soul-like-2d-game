class_name AltarLift
extends AnimatableBody2D
## 祭壇の昇降機。塔の鐘が全部鳴ると目ざめ、乗ると屋根の上まで運ぶ。降りると、主人公に近いほうへ むかえに行く。
## 位置は 台の上の面の まん中（いちばん下にいるとき）。

@export var travel := 800.0
@export var group := ""
@export var total := 2
@export var speed := 130.0

const HALF := 46.0

var awake := false
var _y0 := 0.0
var _at := 0.0
var _goal := 0.0
var _on := 0.0
var _left := true
var _glow := PointLight2D.new()
var _marks: Array = []


func _ready() -> void:
	add_to_group("altar_lift")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	_y0 = position.y
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(HALF * 2.0, 10)
	s.position.y = 5
	s.one_way_collision = true
	add_child(s)
	var b := Sprite2D.new()
	b.texture = Art.tex("props/altar_slab")
	b.position.y = 12
	add_child(b)
	_glow.texture = load("res://assets/props/light.png")
	_glow.color = Color(1.0, 0.86, 0.5)
	_glow.texture_scale = 1.8
	_glow.position.y = -10
	add_child(_glow)
	for i in total:                       # 鳴った鐘の数だけ ともる、台の紋章
		var l := PointLight2D.new()
		l.texture = _glow.texture
		l.color = Color(1.0, 0.8, 0.4)
		l.texture_scale = 0.35
		l.position = Vector2((i - (total - 1) / 2.0) * 34.0, 10)
		add_child(l)
		_marks.append(l)
	awake = GreatBell.count(group) >= total


func wake() -> void:
	awake = true


func _physics_process(delta: float) -> void:
	var n := GreatBell.count(group)
	for i in total:
		_marks[i].energy = 1.6 if i < n else 0.0
	_glow.energy = move_toward(_glow.energy, 0.8 if awake else 0.0, delta)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or not awake:
		return
	var rel := p.global_position - global_position
	var riding := absf(rel.x) < HALF + 4.0 and rel.y > -6.0 and rel.y < 4.0 and p.is_on_floor()
	if _at == _goal:
		if riding:
			_on += delta
			if _left and _on > 0.5:
				_left = false
				_goal = travel if _at == 0.0 else 0.0
				Game.sfx("bell", -12.0, 0.0)
		else:
			_on = 0.0
			_left = true
			var up := _y0 - p.position.y
			if absf(p.global_position.x - global_position.x) < 260.0:
				_goal = travel if up > travel - 60.0 else (0.0 if up < 260.0 and up > -60.0 else _goal)
	_at = move_toward(_at, _goal, speed * delta)
	position.y = _y0 - _at
