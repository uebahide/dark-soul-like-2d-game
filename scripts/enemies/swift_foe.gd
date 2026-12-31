class_name SwiftFoe
extends Enemy
## すばやい敵・細身で強い敵の、共通の道具（刺客・双剣士・狩人・剣聖が受けつぐ）。技は それぞれのファイルに書く
## _mode が技の名前。_plan に「いつ・どこへ・どれくらい」の攻撃をならべると、合図の光と当たりを まとめてやってくれる

var _mode := ""
var _done := false
var _n := 0                 # 技の中で数えるもの
var _hits: Array = []       # いまの技の攻撃：[時刻, 近いはし, 遠いはし, 高さ, ダメージ, 防御できないか]
var _next := 0              # つぎの _hits
var _live := -1.0           # 当たっている時間の残り
var _cur: Array = []
var _bonus := 1.0           # すきだらけのとき、受けるダメージの倍率
var _side := 1.0
var _side_t := 0.0
var _echo_t := 0.0


func _set_mode(m: String, anim := "") -> void:
	_mode = m
	_done = false
	_hits = []
	_next = 0
	_live = -1.0
	_bonus = 1.0
	_enter(State.SPECIAL)
	sprite.speed_scale = 1.0
	sprite.play(anim if anim != "" else m)
	sprite.set_frame_and_progress(0, 0.0)


func _calm(wait: float) -> void:
	_mode = ""
	_hits = []
	_live = -1.0
	_bonus = 1.0
	_show_self(true)
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	_echo_t -= delta
	if _mode != "":
		if state == State.SPECIAL:
			_run_hits(delta)
			_do_mode(delta)
			return
		_mode = ""
		_hits = []
		_live = -1.0
		_bonus = 1.0
		_show_self(true)
	super._ai(delta)


func _do_mode(_delta: float) -> void:
	pass


# ---------- 攻撃 ----------
func _run_hits(delta: float) -> void:
	if _next < _hits.size() and _t >= float(_hits[_next][0]):
		_cur = _hits[_next]
		_next += 1
		_live = 0.1
		Game.sfx("swing", -4.0)
	if _live > 0.0:
		_live -= delta
		if _strike(_cur[1], _cur[2], _cur[3], _cur[4], _cur[5]):
			_live = -1.0


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red := false, push := 130.0) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	if to.x * facing < near or to.x * facing > far or to.y < -high or to.y > (34.0 if player.is_on_floor() else 22.0):
		return false
	return player.take_hit(damage * power * (1.4 if elite else 1.0), global_position.x, push, red)


func _tell() -> float:
	if state == State.SPECIAL:
		if _next >= _hits.size():
			return 0.0
		var left := float(_hits[_next][0]) - _t
		return 0.35 + 0.4 * (1.0 - left / tell_time) if left > 0.0 and left < tell_time else 0.0
	return super._tell()


func _tell_red() -> bool:
	if state == State.SPECIAL:
		return _next < _hits.size() and _hits[_next][5]
	return super._tell_red()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and not visuals.visible:
		return false
	return super.take_hit(damage * (_bonus if state == State.SPECIAL else 1.0), from_x, poise_damage, knockback)


# ---------- 動きの道具 ----------
func _face() -> void:
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)


func _gap() -> float:
	return absf(player.global_position.x - global_position.x) if _player_alive() else 999.0


func _show_self(on: bool) -> void:
	if visuals.visible != on:
		visuals.visible = on
		set_deferred("collision_layer", 4 if on else 0)


## ねらった間合いを とりながら、せわしなく 行ったり来たりする
func _dance(delta: float, near: float, far: float, speed: float) -> void:
	_side_t -= delta
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if _side_t <= 0.0:
		_side_t = randf_range(0.25, 0.6)
		_side = signf(to) * (1.0 if randf() < 0.5 else -1.0)
	if dist > far:
		_side = signf(to)
	elif dist < near:
		_side = -signf(to)
	if _side != 0.0 and _ground_ahead(_side, 20.0):
		velocity.x = move_toward(velocity.x, _side * speed, 900.0 * delta)
		_set_facing(int(_side))
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_face()
		_play("idle")
		if dist < near and _cooldown > 0.05:
			_cooldown = 0.05              # おいつめられたら、すぐ反撃


## 主人公の横 dx の場所（床があって、かべの向こうでない所）。なければ いまの場所
func _spot_beside(list: Array) -> Vector2:
	if not _player_alive():
		return global_position
	var space := get_world_2d().direct_space_state
	var o := player.global_position + Vector2(0, -20)
	for dx: float in list:
		var to := o + Vector2(dx, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(o, to + Vector2(signf(dx) * 10.0, 0), 1)).is_empty():
			continue
		var f := space.intersect_ray(PhysicsRayQueryParameters2D.create(to, to + Vector2(0, 70), 1))
		if not f.is_empty():
			return f.position + Vector2(0, -1)
	return global_position


## 残像を1枚のこす
func _echo(color: Color, every := 0.0, time := 0.3) -> void:
	if every > 0.0:
		if _echo_t > 0.0:
			return
		_echo_t = every
	var g := Sprite2D.new()
	g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	g.offset = sprite.offset
	g.scale = Vector2(facing, 1.0) * _size / (look * dens)
	g.modulate = color
	g.z_index = z_index - 1
	get_parent().add_child(g)
	g.global_position = sprite.global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, time)
	tw.tween_callback(g.queue_free)


## 小さなかけら（羽・木の葉・水玉）を ちらす
func _scatter(color: Color, n := 14, at := Vector2.INF) -> void:
	var c := CPUParticles2D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = n
	c.lifetime = 0.8
	c.direction = Vector2(0, -1)
	c.spread = 100.0
	c.initial_velocity_min = 25.0
	c.initial_velocity_max = 90.0
	c.gravity = Vector2(0, 90)
	c.angle_max = 360.0
	c.scale_amount_min = 1.5
	c.scale_amount_max = 3.2
	c.color = color
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(8, 16)
	c.z_index = 4
	get_parent().add_child(c)
	c.global_position = (global_position if at == Vector2.INF else at) + Vector2(0, -20)
	c.emitting = true
	c.finished.connect(c.queue_free)
