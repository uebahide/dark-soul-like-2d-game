class_name StoneSpike
extends Node2D
## 天井のつらら石。【ステージ担当】下を主人公が通ると、砂がこぼれて ふるえてから落ちる。下にいる敵にも当たる（さそいこんで落とせる）。
## 一度落ちたら、ステージを読みなおすまで 生えない。位置は 天井。

@export var drop := 120.0             ## 天井から床まで（ドット）
@export var damage := 18.0
@export var wait := 0.6               ## ふるえてから落ちるまで（秒）

var state := 0                        # 0＝ぶらさがる、1＝ふるえる、2＝落ちる、3＝くだけた
var _t := 0.0
var _v := 0.0
var _hits := []
var _pic := Sprite2D.new()
var _sand := CPUParticles2D.new()


func _ready() -> void:
	_pic.texture = Art.tex("props/stalactite_s")
	_pic.position.y = 14.0
	_pic.z_index = -1
	add_child(_pic)
	_sand.amount = 18
	_sand.lifetime = 0.9
	_sand.emitting = false
	_sand.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sand.emission_rect_extents = Vector2(7, 1)
	_sand.direction = Vector2.DOWN
	_sand.spread = 8.0
	_sand.initial_velocity_min = 5.0
	_sand.initial_velocity_max = 30.0
	_sand.gravity = Vector2(0, 260)
	_sand.scale_amount_min = 1.0
	_sand.scale_amount_max = 2.0
	_sand.color = Color(0.72, 0.66, 0.60)
	add_child(_sand)


func _physics_process(delta: float) -> void:
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Player
	match state:
		0:
			if p != null and absf(p.global_position.x - global_position.x) < 26.0 and p.global_position.y > global_position.y and p.global_position.y < global_position.y + drop + 20.0:
				state = 1
				_t = 0.0
				_sand.emitting = true
				Game.sfx("clang", -16.0, 0.3)
		1:
			_pic.position.x = sin(_t * 70.0) * 1.5
			if _t > wait:
				state = 2
		2:
			_v += 900.0 * delta
			_pic.position.y += _v * delta
			var tip := _pic.global_position + Vector2(0, 14)
			for b: Node2D in [p] + get_tree().get_nodes_in_group("enemies"):
				if b == null or b in _hits or absf(b.global_position.x - tip.x) > 16.0 or absf(b.global_position.y - 18.0 - tip.y) > 26.0:
					continue
				_hits.append(b)
				if b == p:
					p.take_hit(damage, tip.x, 90.0)
				else:
					(b as Enemy).take_hit(45.0, tip.x, 6.0, 40.0)
			if _pic.position.y >= drop - 16.0:
				state = 3
				_pic.visible = false
				Game.sfx("land", -6.0)
				if p != null and p.global_position.distance_to(tip) < 300.0:
					p.shake(2.5)
				_sand.position.y = drop - 4.0
				_sand.one_shot = true
				_sand.explosiveness = 1.0
				_sand.direction = Vector2.UP
				_sand.spread = 75.0
				_sand.initial_velocity_min = 40.0
				_sand.initial_velocity_max = 120.0
				_sand.scale_amount_max = 3.5
				_sand.restart()
