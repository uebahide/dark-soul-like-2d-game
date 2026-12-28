class_name PlayerShot
extends Area2D
## 主人公が飛ばす物（矢・ナイフ・弾・ばくだん・ブーメラン・魔法の弾）。
## 場面ファイルは無く、PlayerShot.make() がその場で作る。絵は _draw() で描いている。
## 当たった相手に「<tag>_hit」という関数があれば呼ぶ（例：的の arrow_hit、ひびのかべの bomb_hit、つたの fire_hit）。

var kind := "arrow"
var vel := Vector2.ZERO
var life := 1.0
var damage := 10.0
var pierce := 1            ## 何体まで当たるか
var grav := 0.0            ## 下へ引っぱる力（ばくだん）
var radius := 0.0          ## 0より大きいと、当たったときに ばくはつする
var tags: Array = []       ## "arrow" "fire" "bomb" "knife" "ice" "magic" など
var knock := 60.0
var poise := 1.0
var out_time := 0.0        ## ブーメラン：この秒数たつと戻りはじめる
var owner_node: Node2D     ## 撃った人（ブーメランが戻る先）

var _age := 0.0
var _hit: Array = []
var _back := false
var _carry: Array = []     # ブーメランが運んでいる落とし物


static func make(parent: Node, pos: Vector2, kind_: String, velocity: Vector2, damage_: float, opts := {}) -> PlayerShot:
	var s := PlayerShot.new()
	s.kind = kind_
	s.vel = velocity
	s.damage = damage_
	for k in opts:
		s.set(k, opts[k])
	s.collision_layer = 0
	s.collision_mask = 21      # 1＝かべ、4＝敵、16＝的（まと）
	s.z_index = 4
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0 if kind_ in ["wind_blade", "boomerang", "fire_ball"] else 3.0
	shape.shape = c
	s.add_child(shape)
	parent.add_child(s)
	s.global_position = pos
	return s


func _physics_process(delta: float) -> void:
	_age += delta
	life -= delta
	if life <= 0.0:
		_finish()
		return
	if out_time > 0.0 and (_age >= out_time or _back) and is_instance_valid(owner_node):
		# ブーメラン：持ち主のところへ戻る
		_back = true
		var to := owner_node.global_position + Vector2(0, -14) - global_position
		if to.length() < 12.0:
			_finish()
			return
		vel = to.normalized() * vel.length()
	vel.y += grav * delta
	position += vel * delta
	if kind in ["boomerang", "bomb"]:
		rotation += 14.0 * delta
	else:
		rotation = vel.angle()
	if out_time > 0.0:
		for d in get_tree().get_nodes_in_group("loot"):
			if not _carry.has(d) and d.global_position.distance_to(global_position) < 18.0:
				_carry.append(d)
		for d in _carry:
			if is_instance_valid(d):
				d.global_position = global_position + Vector2(0, 8)
	queue_redraw()
	for body in get_overlapping_bodies():
		if body in _hit:
			continue
		_hit.append(body)
		var used := false
		for t in tags:
			if body.has_method(t + "_hit"):
				body.call(t + "_hit")
				used = true
		var hurt := false
		if body.has_method("take_hit"):
			Game.magic_hit = tags.has("magic")
			hurt = body.take_hit(damage, global_position.x - signf(vel.x) * 8.0, poise, knock)
			Game.magic_hit = false
		if hurt:
			Game.sfx("hit", -5.0)
			pierce -= 1
			if radius > 0.0 or pierce <= 0:
				_finish()
				return
		elif used or not body is CharacterBody2D:
			# 仕かけ、または かべ
			if out_time > 0.0:
				_back = true
			else:
				_finish()
				return


## 消える。ばくはつする物は、ここで まわりにダメージを与える
func _finish() -> void:
	for d in _carry:
		if is_instance_valid(d) and is_instance_valid(owner_node):
			d.global_position = owner_node.global_position
			d._floor_y = owner_node.global_position.y
	if radius > 0.0:
		PlayerShot.blast(get_parent(), global_position, radius, damage, tags, _hit)
	queue_free()


## pos を中心に、半径 r の中の物へダメージ（ばくだん・火の玉・いなずま）
static func blast(parent: Node, pos: Vector2, r: float, dmg: float, tags_: Array, skip: Array = []) -> void:
	var space := (parent as Node2D).get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	q.shape = c
	q.transform = Transform2D(0.0, pos)
	q.collision_mask = 5
	for hit in space.intersect_shape(q, 24):
		var body: Object = hit["collider"]
		if body in skip:
			continue
		for t in tags_:
			if body.has_method(t + "_hit"):
				body.call(t + "_hit")
		if body.has_method("take_hit"):
			Game.magic_hit = tags_.has("magic")
			body.take_hit(dmg, pos.x, 2.0, 120.0)
			Game.magic_hit = false
	PlayerFx.make(parent, pos, "boom", {"size": r, "color": Color(0.6, 0.8, 1.0) if tags_.has("thunder") else Color(1.0, 0.6, 0.2)})
	Game.sfx("slam", -4.0)


func _draw() -> void:
	match kind:
		"arrow":
			var fire := tags.has("fire")
			draw_line(Vector2(-9, 0), Vector2(5, 0), Color(0.7, 0.5, 0.3), 1.5)
			draw_colored_polygon([Vector2(4, -3), Vector2(9, 0), Vector2(4, 3)], Color(1.0, 0.6, 0.2) if fire else Color(0.85, 0.88, 0.95))
			draw_line(Vector2(-9, -2), Vector2(-6, 0), Color(0.9, 0.9, 0.9), 1.0)
			draw_line(Vector2(-9, 2), Vector2(-6, 0), Color(0.9, 0.9, 0.9), 1.0)
			if fire:
				draw_circle(Vector2(6, 0), 3.0 + sin(_age * 40.0), Color(1.0, 0.75, 0.3, 0.7))
		"knife":
			draw_colored_polygon([Vector2(-5, -1.5), Vector2(3, -2), Vector2(7, 0), Vector2(3, 2), Vector2(-5, 1.5)], Color(0.85, 0.9, 1.0))
			draw_rect(Rect2(-7, -1.5, 3, 3), Color(0.5, 0.35, 0.25))
		"bullet":
			draw_rect(Rect2(-12, -0.5, 10, 1), Color(1.0, 0.9, 0.5, 0.5))
			draw_rect(Rect2(-3, -1.5, 6, 3), Color(1.0, 0.92, 0.6))
		"bomb":
			draw_circle(Vector2.ZERO, 5.0, Color(0.16, 0.15, 0.2))
			draw_circle(Vector2(-1.5, -1.5), 1.5, Color(0.45, 0.45, 0.55))
			draw_line(Vector2(3, -3), Vector2(6, -6), Color(0.7, 0.6, 0.4), 1.5)
			draw_circle(Vector2(6, -6), 1.5 + sin(_age * 30.0), Color(1.0, 0.7, 0.2))
		"boomerang":
			draw_polyline([Vector2(-7, 5), Vector2(0, -4), Vector2(7, 5)], Color(0.85, 0.7, 0.45), 3.0)
			draw_polyline([Vector2(-7, 5), Vector2(0, -4), Vector2(7, 5)], Color(1.0, 0.92, 0.7), 1.0)
		"fire_ball":
			draw_circle(Vector2(-5, 0), 3.5, Color(1.0, 0.4, 0.1, 0.6))
			draw_circle(Vector2.ZERO, 5.5 + sin(_age * 30.0) * 0.8, Color(1.0, 0.55, 0.15))
			draw_circle(Vector2(1, 0), 3.0, Color(1.0, 0.92, 0.6))
		"ice_spear":
			draw_colored_polygon([Vector2(-10, -2.5), Vector2(4, -3), Vector2(12, 0), Vector2(4, 3), Vector2(-10, 2.5)], Color(0.55, 0.85, 1.0))
			draw_line(Vector2(-8, 0), Vector2(9, 0), Color(1, 1, 1), 1.0)
		"wind_blade":
			draw_arc(Vector2(-8, 0), 14.0, -1.0, 1.0, 10, Color(0.7, 1.0, 0.85, 0.9), 3.0)
			draw_arc(Vector2(-12, 0), 14.0, -0.8, 0.8, 10, Color(0.7, 1.0, 0.85, 0.4), 2.0)
		_:
			draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
