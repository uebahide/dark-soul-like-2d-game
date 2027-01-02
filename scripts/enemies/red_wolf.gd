class_name RedWolf
extends Boss
## 赤眼の人喰い狼（第1ステージのボス）。ふつうの狼を大きくした姿で、目が赤く、牙が口の外まで出ている。
## はじめてのボスなので、技は3つだけ。どれも「大きくためる → 1回 → 息を切らす（攻めどき）」の形：
##  かみつき（slash）：近く。首を引いてから かみつく
##  突進（rush）：低くかまえて走りぬけ、すべって止まる。後ろへ よけるか、引きつけて かわす
##  とびかかり（pounce → leap → slam）：低くかまえて、主人公のいた所へ とぶ。走りぬければ当たらない
## 体力が半分になると一度ほえて、そこからは 突進 → とびかかり（または その逆）と 2回続ける。そのぶん 長く息を切らす
## その時の遠ぼえで、ふつうの狼を2体呼ぶ（summon。部屋の両はしから走ってくる。ボスを倒すと いっしょに倒れる）。後ろへ とびのかない。絵は tools/art/monsters3d/redwolf.py、強さの数字は tools/build_enemies.gd

@export_group("人喰い狼")
@export var rush_speed := 310.0
@export var tell := 0.8                ## かまえてから 走る・とぶまでの秒数
@export var rest := 1.5                ## 息を切らしている秒数（攻めどき）
@export var open_bonus := 1.3          ## 息を切らしている間に受けるダメージの倍率
@export var turn_time := 0.45          ## 後ろへ回られてから ふり向くまでの秒数
@export var back_speed := 20.0         ## にらみながら 後ろへ下がる速さ

var _behind := 0.0
var _rush_hit := false
var _again := 0             # もう1回 続けるか（第2形態）
var _step := ""             # ready / run / skid
var _step_t := 0.0
var _last := ""
var _pack: Array[Enemy] = []     # 呼んだ狼


# ---------- ふだんの動きと、技えらび ----------
## 終わりまで見せたい絵（立ち姿にもどる途中）は、idle で切らない
func _play(anim: String) -> void:
	if anim in ["idle", "walk"] and sprite.is_playing() and (_turn_t > 0.0 and sprite.animation == "turn" or anim == "idle" and sprite.animation in ["slash", "slam", "roar"]):
		return
	if sprite.animation != anim or sprite.get_playing_speed() < 0.0:
		sprite.play(anim)


func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind >= turn_time:
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if _cooldown > 0.0 and dist < 120.0 * _size and _behind == 0.0 and global_position.x - facing * 30.0 > arena_left and global_position.x - facing * 30.0 < arena_right:
		# 次の技まで、にらみながら じりじり下がる
		velocity.x = move_toward(velocity.x, -facing * back_speed, 300.0 * delta)
		if not (sprite.is_playing() and sprite.animation in ["turn", "slash", "slam", "roar"]) and not (sprite.animation == "walk" and sprite.get_playing_speed() < 0.0):
			sprite.play("walk", -0.55, true)
	elif dist > 92.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	var m := _choose(dist)
	if m == "":
		return
	_last = m
	_again = 1 if phase >= 2 and m != "slash" else 0
	if m == "slash":
		_begin(_find_attack("slash"))
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	var list: Array[String] = []
	if dist <= 118.0 * _size:
		list.append("slash")
	else:
		list.append("rush")
		if dist <= 330.0 * _size:
			list.append("pounce")
	# 近くに はりつかれたままなら、かみつきの次は 突進で主人公の横を走りぬける（また間合いがあく）
	if dist <= 118.0 * _size and _last == "slash":
		list.append("rush")
	if list.size() > 1:
		list.erase(_last)
	return list.pick_random() if not list.is_empty() else ""


# ---------- 専用の技 ----------
func _start_move(m: String) -> void:
	_move = m
	_enter(State.RECOVER)
	_set_step("ready")
	_rush_hit = false
	sprite.play("crouch")
	EnemyVoice.play(self, "attack", true)


func _set_step(s: String) -> void:
	_step = s
	_step_t = 0.0


## 2回目は、少しだけ早く出る
func _tell_time() -> float:
	return tell * (0.7 if phase >= 2 and _again == 0 else 1.0)


func _do_move(delta: float) -> void:
	_step_t += delta
	match _step:
		"ready":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _player_alive() and _step_t < _tell_time() * 0.6:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
				if sprite.animation == "idle":
					sprite.play("crouch")
			if _step_t >= _tell_time():
				if _move == "pounce" and _player_alive():
					_move = ""
					_begin(_find_attack("leap"))
					Game.sfx("foe_rush", -4.0)
				else:
					_set_step("run")
					sprite.play("run")
					Game.sfx("foe_rush", -2.0)
		"run":
			velocity.x = facing * rush_speed
			if _player_alive():
				var to := player.global_position - global_position
				if not _rush_hit and to.x * facing > -20.0 * _size and to.x * facing < 88.0 * _size and to.y > -50.0 * _size and to.y < 20.0 * _size:
					_rush_hit = true
					player.take_hit(move_damage * power, global_position.x, 240.0)
				if to.x * facing < -90.0 * _size:
					_stop_rush()
			if _step_t > 1.5 or global_position.x <= arena_left + 6.0 or global_position.x >= arena_right - 6.0 or is_on_wall():
				_stop_rush()
		"skid":
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if sprite.animation == "skid" and not sprite.is_playing():
				sprite.play("tired")
			if _again > 0 and _step_t > 0.6:
				_go_again("pounce")
			elif _step_t >= 0.5 + _rest_time():
				_end_move()
		"tired":
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if sprite.animation != "tired" and not (sprite.animation == "slam" and sprite.is_playing()):
				sprite.play("tired")
			if _again > 0 and _step_t > 0.35:
				_go_again("rush")
			elif _step_t >= _rest_time():
				_end_move()


## 息を切らす長さ。2回続けたあとは 長い
func _rest_time() -> float:
	return rest * (1.35 if phase >= 2 else 1.0)


func _go_again(m: String) -> void:
	_again = 0
	_start_move(m)


func _stop_rush() -> void:
	_set_step("skid")
	sprite.play("skid")
	Game.sfx("land", -2.0)


func _end_move() -> void:
	super._end_move()
	_cooldown = attack_cooldown * randf_range(0.7, 1.0)


## とびかかりの着地のあとは、息を切らす
func _end_attack() -> void:
	var was := _attack.anim if _attack != null else ""
	super._end_attack()
	if was == "slam":
		_move = "rest"
		_set_step("tired")
	else:
		_cooldown = attack_cooldown * randf_range(0.8, 1.2)


func _cancel_move() -> void:
	_again = 0
	super._cancel_move()


## 遠ぼえは、ほえ終わるまで見せる
func _boss_roar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _t >= 1.4:
		_cooldown = maxf(_cooldown, 0.7)
		_enter(State.CHASE)


func _start_phase(new_phase: int) -> void:
	super._start_phase(new_phase)
	_again = 0
	Game.sfx("voice_wolf_howl", -2.0)


## 呼んだ狼は、もう仲間を呼ばない（遠ぼえで 立ち止まらず、すぐ走ってくる）
func _spawn_summons() -> void:
	var before := get_parent().get_children()
	super._spawn_summons()
	for n in get_parent().get_children():
		if n is HungryWolf and not before.has(n):
			n._howled = true
			n._set_facing(1 if global_position.x >= n.global_position.x else -1)
			_pack.append(n)


func _finish_death(dir: float) -> void:
	super._finish_death(dir)
	for w in _pack:
		if is_instance_valid(w) and w.state != State.DEAD:
			w.take_hit(99999.0, global_position.x, 9.0)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	if _move in ["rush", "pounce"] and _step == "ready":
		var left := _tell_time() - _step_t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _move == "" and super._tell_red()


func is_open() -> bool:
	return _move != "" and _step in ["skid", "tired"] and _again == 0


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	return super.take_hit(damage * (open_bonus if is_open() else 1.0), from_x, poise_damage, knockback)
