class_name AnchorCaptain
extends Boss
## 錨を引く船長（第2ワールド・ステージ1のボス）。右手に錨、左うでは大砲、腹には舵輪がうまっている。
##   なぎはらい（sweep。黄）・ふりおろし（smash。赤）→ 錨が床にささって抜けない（stuck）＝攻めどき
##   錨なげ（throw。黄）：床すれすれに錨が飛び、くさりで引きもどされる。行きと帰りの2回、とびこえる
##   大砲（cannon）：弧をえがく砲弾。床で はねてから はじける
## 第2形態：腹の舵輪が緑の火で回りだす。しばり首の海ぞくを1人よぶ
##   いっせい砲撃（call）：錨をかかげると、見えない船から砲弾がふる。床の輪の すきまへ逃げる
##   海の霧（mist）：霧になって消え、うしろに あらわれて なぎはらう
## 絵は tools/art/monsters/anchor_captain.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("錨を引く船長")
@export var throw_damage := 20.0
@export var bomb_damage := 16.0
@export var rain_damage := 17.0
@export var special_every := 5.0
@export var stuck_time := 1.7
@export var open_bonus := 1.35

const ANCHOR := preload("res://assets/sprites/captain_anchor.png")
const THROW_AT := 0.44
const REACH := 235.0
const SHOT_AT := 0.44
const CALL_AT := 0.7
const HAND_Y := -20.0       ## 飛んでいる錨の高さ

var _behind := 0.0
var _special := 3.0
var _last := ""
var _last_special := ""
var _count := 0
var _hook := 0.0            # 手から錨までの距離
var _hook_dir := 1
var _hook_hit := [false, false]
var _chain := 0.0           # 帰りのくさりが ぴんと張るまでの待ち
static var _hinted := false


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()
	queue_redraw()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_2" if phase >= 2 else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


func _bar_height() -> float:
	return 112.0


# ---------- ふだんの動きと、技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind > (0.35 if phase == 1 else 0.18):
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 74.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.4), 400.0 * delta)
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
	if m in ["sweep", "smash"]:
		_begin(_find_attack(m))
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	if _special <= 0.0:
		var s: Array = ["cannon", "throw"] if phase == 1 else ["call", "mist", "throw", "cannon"]
		s.erase(_last_special)
		if dist < 60.0 * _size and s.size() > 1:
			s.erase("throw")
		_last_special = s.pick_random()
		_special = special_every * (1.0 if phase == 1 else 0.75) * randf_range(0.85, 1.15)
		return _last_special
	var list: Array[String] = []
	for a in attacks:
		if dist <= a.use_range:
			list.append(a.anim)
	if dist > 120.0 * _size and dist < REACH and randf() < 0.03:
		list.append("throw")
	if list.size() > 1:
		list.erase(_last)
	return list.pick_random() if not list.is_empty() else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _boss_attack(delta: float) -> void:
	if _attack.anim == "smash" and _t >= _attack.hit_from and _t - delta < _attack.hit_from:
		Game.sfx("slam", 2.0)
		if _player_alive():
			player.shake(7.0)
		if phase >= 2:
			_spawn_shockwaves()
	if _attack.anim == "smash" and _t >= _attack.hit_to + 0.08:
		_start_move("stuck")
		return
	super._boss_attack(delta)


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	sprite.play(m)
	match m:
		"throw":
			_hook = 0.0
			_hook_hit = [false, false]
			_hook_dir = facing
			_chain = 0.0
			EnemyVoice.play(self, "attack", true)
		"cannon":
			Game.sfx("bonfire", -8.0)
		"call":
			EnemyVoice.play(self, "alert", true)
			Game.sfx("bell", -6.0)
			if not _hinted:
				_hinted = true
				Game.banner.emit("亡霊船の いっせい砲撃", "床の輪の すきまへ逃げる", Color(0.6, 1.0, 0.8))
		"mist":
			Game.sfx("magic", -6.0)


func _do_move(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"stuck":
			if _t >= stuck_time * (1.0 if phase == 1 else 0.7):
				_end_move()
		"throw": _throw(delta)
		"cannon": _cannon()
		"call": _call()
		"mist": _mist()


func hook_x() -> float:
	return global_position.x + _hook_dir * (40.0 * _size + _hook)


## 錨なげ：行って、止まって、帰ってくる
func _throw(delta: float) -> void:
	if _t < THROW_AT:
		return
	if not _move_flag:
		if _t - delta < THROW_AT:
			Game.sfx("swing_heavy", 0.0)
		_hook += 430.0 * delta
		_hook_check(0)
		var edge := arena_right - 14.0 if _hook_dir > 0 else arena_left + 14.0
		if _hook >= REACH or (hook_x() - edge) * _hook_dir > 0.0:
			_move_flag = true
			_chain = 0.38
			Game.sfx("clang", -2.0)
		return
	if _chain > 0.0:
		_chain -= delta
		if _chain <= 0.0:
			sprite.play("reel")
			Game.sfx("swing_heavy", -3.0)
		return
	if _hook > 0.0:
		_hook = maxf(0.0, _hook - 390.0 * delta)
		_hook_check(1)
		if _hook == 0.0:
			Game.sfx("clang", -6.0)
			_t = 100.0
	elif _t > 100.35:
		_end_move()


func _hook_check(i: int) -> void:
	if _hook_hit[i] or not _player_alive():
		return
	var to := player.global_position - Vector2(hook_x(), global_position.y)
	if absf(to.x) < 27.0 and to.y > -30.0 and to.y < 30.0:
		if player.take_hit(throw_damage * power, hook_x() - _hook_dir * (10.0 if i == 0 else -10.0), 160.0, false):
			_hook_hit[i] = true


func _cannon() -> void:
	var n := 3 if phase == 1 else 5
	if _count < n and _t >= SHOT_AT + _count * 0.3:
		if _count > 0:
			sprite.play("cannon")
			sprite.frame = 3
		var from := global_position + Vector2(facing * 62.0, -92.0) * _size
		var x := from.x + facing * 120.0
		if _player_alive():
			x = player.global_position.x + [0.0, 48.0, -44.0, 84.0, -80.0][_count]
		x = clampf(x, arena_left + 10.0, arena_right - 10.0)
		var up := -150.0 - _count % 2 * 40.0
		var air := (-up + sqrt(up * up + 2.0 * 620.0 * 92.0)) / 620.0
		SeaBomb.lob(get_parent(), from, Vector2((x - from.x) / air, up), bomb_damage * power, 0.65)
		Game.sfx("slam", -5.0)
		velocity.x = -facing * 60.0
		_count += 1
	if _t >= SHOT_AT + n * 0.3 + 0.45:
		_end_move()


## 見えない船からの砲撃。はしから順に落ちるが、2か所だけ すきまがある
func _call() -> void:
	if not _move_flag and _t >= CALL_AT:
		_move_flag = true
		var n := maxi(5, int((arena_right - arena_left) / 48.0))
		var gap := randi() % (n - 1)
		var left := randf() < 0.5
		for i in n:
			var k := i if left else n - 1 - i
			if k == gap or k == (gap + n / 2) % n:
				continue
			var x := arena_left + (arena_right - arena_left) * (k + 0.5) / n
			SeaBomb.fall(get_parent(), Vector2(x, global_position.y), rain_damage * power, 0.75 + i * 0.14)
	if _t >= CALL_AT + 2.3:
		_end_move()


func _mist() -> void:
	if _t < 0.35:
		return
	if not _move_flag:
		_move_flag = true
		set_deferred("collision_layer", 0)
	if _count == 0 and _t >= 0.8 and _player_alive():
		_count = 1
		var side := -float(player.facing)
		var x := player.global_position.x + side * 78.0
		if x < arena_left + 16.0 or x > arena_right - 16.0:
			x = player.global_position.x - side * 78.0
		global_position.x = clampf(x, arena_left + 16.0, arena_right - 16.0)
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
		sprite.play("form")
	if _count == 1 and _t >= 1.13:
		collision_layer = 4
		_move = ""
		_begin(_find_attack("sweep"))
		_t = 0.2
	elif _t > 2.0:
		collision_layer = 4
		_end_move()


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


func _cancel_move() -> void:
	if _move == "mist":
		collision_layer = 4
	_hook = 0.0
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 1.5
	_last_special = "throw"
	super._start_phase(new_phase)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"":
			return super._tell()
		"throw":
			left = THROW_AT - _t if _t < THROW_AT else (_chain if _chain > 0.0 else -1.0)
		"cannon":
			left = SHOT_AT - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return false if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "stuck"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "mist" and _t > 0.2:
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


# ---------- 飛んでいる錨と くさり ----------
func _draw() -> void:
	if _move != "throw" or _t < THROW_AT or _t >= 100.0:
		return
	var tip := Vector2(_hook_dir * (40.0 * _size + _hook), HAND_Y)
	var hand := Vector2(_hook_dir * 34.0, -66.0) * _size
	var end := tip - Vector2(_hook_dir * 34.0, 0)
	var sag := 16.0 * (_chain / 0.38 if _chain > 0.0 else (0.5 if not _move_flag else 0.0))
	var n := maxi(3, int(hand.distance_to(end) / 6.0))
	for i in n + 1:
		var u := float(i) / n
		var q := hand.lerp(end, u) + Vector2(0, sin(u * PI) * sag)
		draw_circle(q, 2.4 if i % 2 else 1.6, Color(0.05, 0.07, 0.1))
		draw_circle(q, 1.6 if i % 2 else 0.9, Color(0.42, 0.44, 0.48))
	draw_set_transform(tip, 0.0, Vector2(_hook_dir, 1.0))
	draw_texture(ANCHOR, Vector2(-64, -42), Color(0.75, 0.78, 0.8))
	draw_set_transform(Vector2.ZERO)
