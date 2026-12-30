class_name LandShark
extends Enemy
## 人のみ陸ざめ：砂の中を泳ぐ さめ。見えるのは、サーベルのささった背びれだけ。
## ・砂の中（_under）では ほとんど傷つかない。でも強攻撃なら引きずり出せる
## ・近づくと砂がもり上がり（warn。黄）、弧をえがいて飛びかかる（leap）。下をくぐってよける
## ・落ちると しばらく じたばたする（flop）＝攻めどき。そのあと人の手ではって かみつき（bite）、また もぐる（dive）
## 絵は tools/art/monsters/land_shark.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("人のみ陸ざめ")
@export var swim_speed := 105.0
@export var leap_damage := 19.0
@export var warn_time := 0.55
@export var flop_time := 1.35
@export var flop_bonus := 1.4
@export var surface_time := 4.5         ## 砂の上にいる秒数。すぎると もぐる
@export var sand_guard := 0.7           ## 砂の中にいる間、受けるダメージをへらす割合

var _mode := ""             # warn / leap / flop / dive
var _under := true
var _done := false
var _up_time := 0.0
var _dust := 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _under and state != State.DEAD:
		_up_time += delta


func _play(anim: String) -> void:
	super._play("swim" if _under and anim in ["idle", "walk"] else anim)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _under:
		if _up_time > surface_time and is_on_floor() and _cooldown < 0.5:
			_set_mode("dive")
			Game.sfx("land", -8.0)
			return
		super._state_chase(delta)
		return
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var side := 1 if to.x >= 0.0 else -1
	_play("swim")
	# 近すぎるときは、とおりすぎてから ふり返る
	if side != facing and (dist > 95.0 * _size or not _can_walk(float(facing))):
		_set_facing(side)
	if _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * swim_speed * (1.0 if side != facing or dist > 70.0 * _size else 0.6), 400.0 * delta)
	else:
		velocity.x = 0.0
	if _cooldown == 0.0 and side == facing and dist > 45.0 * _size and dist < 125.0 * _size and absf(to.y) < sight_height:
		_set_mode("warn")
		Game.sfx("land", -8.0)


func _do_mode(delta: float) -> void:
	match _mode:
		"warn":
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _player_alive() and _t < warn_time * 0.6:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= warn_time:
				_under = false
				_up_time = 0.0
				var dist := absf(player.global_position.x - global_position.x) if _player_alive() else 100.0
				velocity = Vector2(facing * clampf(dist * 2.0, 150.0, 250.0), -255.0)
				_set_mode("leap")
				Game.sfx("swing_heavy", -4.0)
				EnemyVoice.play(self, "attack", true)
		"leap":
			if not _floor_ahead():
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if not _done and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x + 2.0 * facing) < 46.0 * _size and to.y > -44.0 * _size and to.y < 40.0 * _size:
					if player.take_hit(leap_damage * power * (1.4 if elite else 1.0), global_position.x, 210.0, false):
						_done = true
			if _t > 0.12 and is_on_floor():
				_set_mode("flop")
				Game.sfx("slam", -8.0)
		"flop":
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _t >= flop_time:
				_calm(0.1)
		"dive":
			velocity.x = move_toward(velocity.x, facing * 40.0 if _can_walk(float(facing)) else 0.0, 300.0 * delta)
			if _t >= 0.42:
				_under = true
				_calm(randf_range(0.6, 1.4))
				_play("swim")


func _floor_ahead() -> bool:
	var x := global_position.x + facing * 34.0
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 8.0), Vector2(x, global_position.y + 110.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _under and state != State.DEAD:
		if poise_damage >= 2.5 or Game.magic_hit:
			# 引きずり出す
			_under = false
			_up_time = 0.0
			var r := super.take_hit(damage, from_x, 0.0, 0.0)
			if state != State.DEAD:
				velocity = Vector2((1.0 if global_position.x >= from_x else -1.0) * 60.0, -130.0)
				_set_mode("flop")
				Game.sfx("slam", -8.0)
				EnemyVoice.play(self, "hurt", true)
			return r
		Game.sfx("clang", -10.0)
		return super.take_hit(damage * (1.0 - sand_guard), from_x, 0.0, 0.0)
	if state == State.SPECIAL and _mode == "flop":
		return super.take_hit(damage * flop_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _finish_death(dir: float) -> void:
	_under = false
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := warn_time - _t if _mode == "warn" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
