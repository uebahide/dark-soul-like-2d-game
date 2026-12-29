extends AnimatableBody2D
## 昇降機。上から一度乗って降りると、近道として ずっと使えるようになる。
## 使えるようになったあとは、下（上）で近くに行くと、向こうからむかえに来る。

@export var travel := 512.0      ## 上から下までの長さ（ドット）
@export var speed := 150.0
@export var rope := 300.0        ## 上にいるときの、くさりの長さ
@export var lift_id := ""        ## ゲーム全体で重ならない名前

var _top := 0.0
var _goal := 0.0
var _stay := 0.0
var _left := true      # 前に着いてから、一度降りたか

@onready var sensor: Area2D = $Sensor


func _ready() -> void:
	_top = position.y
	_goal = _top
	_draw_rope()


func _draw_rope() -> void:
	var h := rope + position.y - _top
	for c in [$Chain0, $Chain1]:
		c.region_rect = Rect2(0, -h, 8, h)
		c.position.y = -h / 2.0


func _physics_process(delta: float) -> void:
	if not is_equal_approx(position.y, _goal):
		position.y = move_toward(position.y, _goal, speed * delta)
		_draw_rope()
		if is_equal_approx(position.y, _goal):
			Game.sfx("land", -4.0)
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	if sensor.overlaps_body(p) and p.is_on_floor():
		_stay += delta
		if _left and _stay > 0.35:
			_stay = 0.0
			_left = false
			_goal = _top if position.y > _top + 1.0 else _top + travel
			Game.sfx("clang", -8.0)
			if not Game.collected.has(lift_id):
				Game.collected.append(lift_id)
				Game.save_game()
				Game.banner.emit("近道の昇降機が動いた", "", Color(0.9, 0.88, 0.8))
		return
	_stay = 0.0
	_left = true
	if Game.collected.has(lift_id):
		var other := _top if position.y > _top + 1.0 else _top + travel
		var at := p.global_position
		if absf(at.x - global_position.x) < 110.0 and absf(at.y - (global_position.y + other - position.y)) < 40.0:
			_goal = other
