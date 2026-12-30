class_name ShadowGulper
extends Enemy
## 大口の影魚：ふだんは影にとけて、目と 尾の赤い灯だけが見える。
## ・主人公のまわりを ゆっくり回り（影）、あらわれて口をひらき（show）、いっきに のみこみに来る（gulp。赤。転がって くぐりぬける）
## ・外すと、水と「前にのみこんだもの」で腹がふくれて うごけない（full）＝攻めどき
## ・影のときに斬ると、しばらく姿がかくせなくなる
## 絵は tools/art/monsters/shadow_gulper.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("大口の影魚")
@export var gulp_damage := 19.0
@export var gulp_speed := 330.0
@export var show_time := 0.6
@export var full_time := 2.0
@export var full_bonus := 1.6
@export var hidden_alpha := 0.13

const FLOAT := 46.0         ## 床からの いちばん低い高さ

var _mode := ""             # show / gulp / snap / full
var _side := 1.0
var _dir := Vector2.RIGHT
var _done := false
var _lit := 0.0             # 姿をかくせない残り時間
var _alpha := 1.0


func _ready() -> void:
	super._ready()
	_side = -1.0 if randf() < 0.5 else 1.0


func _physics_process(delta: float) -> void:
	_lit = maxf(0.0, _lit - delta)
	super._physics_process(delta)
	var hide_now := state in [State.IDLE, State.CHASE] and _lit == 0.0
	_alpha = move_toward(_alpha, hidden_alpha if hide_now else 1.0, delta * (1.6 if hide_now else 6.0))
	sprite.modulate.a = _alpha
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	visuals.rotation = 0.0
	_side = -_side if randf() < 0.5 else _side
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.rotation = 0.0
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	# 主人公の右か左へ、はなれて回りこむ
	var target := player.global_position + Vector2(_side * 104.0, -44.0 + sin(_t * 1.7) * 14.0)
	var gap := target - global_position
	velocity = velocity.move_toward(gap.limit_length(1.0) * move_speed * (1.0 if gap.length() > 20.0 else 0.4), 200.0 * delta)
	_set_facing(1 if to.x >= 0.0 else -1)
	_play("walk")
	if _cooldown == 0.0 and absf(to.x) > 50.0 * _size and absf(to.x) < 150.0 * _size and absf(to.y) < 90.0 * _size:
		_set_mode("show")
		EnemyVoice.play(self, "attack", true)


func _do_mode(delta: float) -> void:
	match _mode:
		"show":
			velocity = velocity.move_toward(Vector2(-facing * 26.0, 0.0), 260.0 * delta)
			if _player_alive() and _t < show_time - 0.16:
				var to := player.global_position + Vector2(0, -58) - global_position
				_set_facing(1 if to.x >= 0.0 else -1)
				_dir = Vector2(to.x, clampf(to.y, -absf(to.x) * 0.55, absf(to.x) * 0.55)).normalized()
			# 向かう先へ かたむく（左向きのときは、左右をひっくり返した形で考える）
			visuals.rotation = asin(clampf(_dir.y, -1.0, 1.0)) * facing * minf(1.0, _t * 4.0)
			if _t >= show_time:
				_set_mode("gulp")
				Game.sfx("swing_heavy", -3.0)
		"gulp":
			velocity = _dir * gulp_speed
			if _floor_gap() < (FLOAT + 14.0) * _size:          # 口が床に めりこまない高さを とぶ
				velocity.y = minf(velocity.y, -40.0)
				visuals.rotation = move_toward(visuals.rotation, 0.0, delta * 4.0)
			if not _done and _player_alive():
				var to := player.global_position + Vector2(0, -18) - (global_position + Vector2(facing * 18.0, 2.0) * _size)
				if absf(to.x) < 26.0 * _size and absf(to.y) < 46.0 * _size:
					_done = player.take_hit(gulp_damage * power * (1.4 if elite else 1.0), global_position.x, 200.0, true)
			if _t >= 0.52 or is_on_wall():
				_set_mode("snap")
				Game.sfx("clang", -10.0)
		"snap":
			velocity = velocity.move_toward(Vector2.ZERO, 1400.0 * delta)
			if _t >= 0.2:
				visuals.rotation = 0.0
				_set_mode("full")
				Game.sfx("land", -6.0)
		"full":
			var gap := _floor_gap() - FLOAT * _size
			velocity = velocity.move_toward(Vector2(0, clampf(gap * 6.0, -60.0, 46.0)), 400.0 * delta)
			if _t >= full_time:
				_calm(randf_range(1.6, 2.6))


func _floor_gap() -> float:
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 200), 1))
	return hit.position.y - global_position.y if not hit.is_empty() else 200.0


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	_lit = 2.5
	if state == State.SPECIAL:
		return super.take_hit(damage * (full_bonus if _mode == "full" else 1.0), from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "show":
		var left := show_time - _t
		return 0.3 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return 0.0


func _tell_red() -> bool:
	return true


func _finish_death(dir: float) -> void:
	visuals.rotation = 0.0
	visuals.position.y -= 22.0
	super._finish_death(dir)


## 影のときに見えるもの：目と、尾の赤い灯
func _draw() -> void:
	if _alpha > 0.6 or state == State.DEAD:
		return
	var k := (1.0 - _alpha) * _size
	var f := float(facing)
	draw_circle(Vector2(f * 19.0, -16.0) * _size, 3.4, Color(0.4, 0.9, 1.0, 0.25 * k))
	draw_circle(Vector2(f * 19.0, -16.0) * _size, 1.7, Color(0.7, 1.0, 1.0, k))
	var tail := Vector2(-f * 104.0, -4.0 + sin(Time.get_ticks_msec() * 0.004) * 5.0) * _size
	draw_circle(tail, 4.0, Color(1.0, 0.3, 0.35, 0.25 * k))
	draw_circle(tail, 1.8, Color(1.0, 0.55, 0.55, k))
