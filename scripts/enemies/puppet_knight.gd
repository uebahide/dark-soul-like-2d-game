class_name PuppetKnight
extends Boss
## 糸引きの騎士（第3ワールド・ステージ4のボス）。中身のない よろいを、大樹の根の糸が 上から あやつっている。
##   斬る（slash。黄）
##   振り子（sway。赤）：糸でつり上げられ、部屋を ふりこのように2回 横ぎる。下にきたとき ころがってすれちがう → 糸がもつれて攻めどき
##   ぶらさがり（limp）：力がぬけて ぐったりする。これは わな。剣で斬ると はね起きて 大回り（whirl）。斬らずに待つ。魔法なら安全
##   大回り（whirl。黄）：剣をふり回しながら 近づく
##   糸の雨（strings。赤）：上から細い糸がたれて、鳴ると切りさく
## 第2形態：糸が切れて くずれ、よろいの中から 根があふれ出す。よつんばいになり、大剣は しっぽの先。
##   しっぽ突き（stabs。黄）：3回つく。さいごは 剣がささって攻めどき
##   とびかかり（pounce。黄）：左右に衝撃波   足ばらい（sweep。赤）：低くなぎはらう。とびこえる   根のとげ（roots）
## 絵は tools/art/monsters/puppet_knight.py（b のつく動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("糸引きの騎士")
@export var sway_damage := 18.0
@export var whirl_damage := 11.0
@export var string_damage := 12.0
@export var stab_damage := 13.0
@export var pounce_damage := 18.0
@export var sweep_damage := 17.0
@export var root_damage := 14.0
@export var wave_damage := 12.0
@export var special_every := 2.5
@export var open_time := 2.1
@export var open_bonus := 1.4

const YANK := 0.75
const PASS := 1.05
const REST := 0.3
const WHIRL := 0.42
const SPIN := 1.0
const LIMP := 1.7
const STR := 0.5
const STABS := [0.55, 1.15, 1.75]
const CROUCH := 0.5
const SWEEP := 0.55
const ROOTS := 0.5
const CUT := 1.5
const TOPS := [-34.0, -12.0, 0.0, 14.0, 36.0]     ## 絵の上のはしを 糸が通る場所
const THREAD := Color(0.77, 0.73, 0.63, 0.75)

var _special := 1.5
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
var _floor_y := 0.0
var _from := Vector2.ZERO
var _way := 1.0
var _strings := true


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()
	queue_redraw()


func _play(anim: String) -> void:
	var a := _look(anim)
	if sprite.animation != a:
		sprite.play(a)


func _look(anim: String) -> String:
	return "b" + anim if not _strings and sprite.sprite_frames.has_animation("b" + anim) else anim


func _sync_look() -> void:
	var want := _look(str(sprite.animation))
	if sprite.animation != want:
		var f := sprite.frame
		sprite.play(want)
		sprite.frame = f


func _bar_height() -> float:
	return 150.0


## 絵の上のはしから先の 糸
func _draw() -> void:
	if not _strings or state == State.DEAD:
		return
	for top: float in TOPS:
		var x := top * _size
		var up := Vector2(x * facing * 0.8, -480.0)
		draw_line(Vector2(x * facing, -164.0 * _size), up, Color(0.06, 0.05, 0.08, 0.7), 3.0)
		draw_line(Vector2(x * facing, -164.0 * _size), up, THREAD, 1.2)


# ---------- 技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -8.0:
		_behind += delta
		if _behind > (0.35 if phase == 1 else 0.28):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 78.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.6), 320.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif phase == 1 and dist < 94.0 * _size:
		_begin(_find_attack("slash"))
	elif phase >= 2 and dist < 128.0 * _size:
		_begin(_find_attack("btail"))


func _choose(dist: float) -> String:
	var s: Array = ["sway", "strings", "whirl", "limp"] if phase == 1 else ["stabs", "pounce", "sweep", "roots"]
	if phase == 1 and dist > 120.0 * _size:
		s = ["sway", "strings", "whirl"]
	elif phase >= 2 and dist > 150.0 * _size:
		s = ["pounce", "roots"]
	s.erase(_last_special)
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_hit = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	if is_on_floor():
		_floor_y = global_position.y
	match m:
		"sway":
			sprite.play("sway")
			sprite.pause()
			sprite.frame = 0
			_from = global_position
			EnemyVoice.play(self, "attack", true)
			Game.sfx("swing", -4.0)
		"limp":
			sprite.play("limp")
			Game.sfx("clang", -10.0)
		"whirl":
			sprite.play("slash")
			sprite.pause()
			EnemyVoice.play(self, "attack", true)
		"strings":
			sprite.play("whirl")
			sprite.pause()
			sprite.frame = 2
		"stabs": sprite.play("btail")
		"pounce": sprite.play("bjump")
		"sweep": sprite.play("bsweep")
		"roots": sprite.play("bjump")
		"cut":
			sprite.play("cut")
			Game.sfx("clang", 2.0)
		"open":
			sprite.play(_look("stagger"))
			_rest(open_time)
	if m in ["stabs", "pounce", "sweep", "roots"]:
		sprite.pause()
		sprite.frame = 0
		if m != "roots":
			EnemyVoice.play(self, "attack", true)


func _rest(more := 0.0) -> void:
	_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + more


func _do_move(delta: float) -> void:
	if not (_move in ["sway", "whirl", "pounce"]):
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"sway": _sway()
		"limp":
			if _t >= LIMP:
				_end_move()
				_rest(-0.8)
		"whirl": _whirl()
		"strings": _rain()
		"stabs": _stabs(delta)
		"pounce": _pounce()
		"sweep": _sweep()
		"roots": _roots()
		"cut":
			visuals.position.x = sin(_t * 50.0) * (1.5 if _t > 0.6 else 0.0)
			if _t >= CUT:
				visuals.position.x = 0.0
				_strings = false
				Game.sfx("slam", 2.0)
				EnemyVoice.play(self, "alert", true)
				if _player_alive():
					player.shake(8.0)
				_end_move()
				_special = 0.9
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.9):
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool, push := 200.0, low := -20.0) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > -low:
		return false
	return player.take_hit(damage * power, global_position.x, push, red)


# ---------- 第1形態 ----------
## 振り子：つり上げられて（YANK）、はしから はしへ2回
func _sway() -> void:
	velocity = Vector2.ZERO
	collision_mask = 0
	var l := arena_left + 46.0
	var r := arena_right - 46.0
	if _t < YANK:
		if not _move_flag:
			_move_flag = true
			_way = 1.0 if global_position.x < (l + r) * 0.5 else -1.0
			_set_facing(int(_way))
		var k := smoothstep(0.0, 1.0, _t / YANK)
		global_position = _from.lerp(Vector2(l if _way > 0.0 else r, _floor_y - 116.0), k)
		return
	var t := _t - YANK
	var pas := int(t / (PASS + REST))
	if pas >= 2:
		collision_mask = 1
		global_position.y = _floor_y - 1.0
		Game.sfx("slam", 0.0)
		if _player_alive():
			player.shake(6.0)
		_start_move("open")
		return
	if pas != _count:
		_count = pas
		_hit = false
		_way = -_way
		_set_facing(int(_way))
	var u := clampf((t - pas * (PASS + REST)) / PASS, 0.0, 1.0)
	if u > 0.0 and u < 0.05 and not _hit:
		Game.sfx("swing_heavy", -6.0)
	# ふりこ：まん中で いちばん速く、いちばん低い
	var s := -cos(u * PI)
	var last := pas == 1 and u > 0.5
	global_position = Vector2(lerpf(l if _way > 0.0 else r, r if _way > 0.0 else l, (s + 1.0) * 0.5), _floor_y - 2.0 - 114.0 * pow(absf(s), 1.7) * (0.25 if last else 1.0))
	sprite.frame = 0 if u < 0.55 else 1
	if not _hit and _player_alive():
		var to := player.global_position + Vector2(0, -16) - (global_position + Vector2(facing * 16.0, -42.0) * _size)
		if absf(to.x) < 46.0 * _size and absf(to.y) < 52.0 * _size:
			_hit = player.take_hit(sway_damage * power, global_position.x - _way * 20.0, 220.0, true)


func _whirl() -> void:
	if _t < WHIRL:
		sprite.frame = 0 if _t < 0.2 else 1
		velocity.x = 0.0
		return
	if not _move_flag:
		_move_flag = true
		sprite.play("whirl")
	var t := _t - WHIRL
	if t < SPIN:
		velocity.x = facing * 122.0
		if fmod(t, 0.25) < get_physics_process_delta_time():
			Game.sfx("swing_heavy", -8.0)
		if int(t / 0.5) >= _count and not _hit:
			_hit = _strike(-58.0, 94.0, 62.0, whirl_damage, false)
			if _hit:
				_count = int(t / 0.5) + 1
		elif int(t / 0.5) >= _count:
			_hit = false
	else:
		velocity.x = 0.0
		_play("idle")
		if t > SPIN + 0.45:
			_end_move()
			_rest()


## 糸の雨：主人公の所から はじめて、左右へ広がる
func _rain() -> void:
	if _t >= STR and _count < 5 and _t >= STR + _count * 0.2:
		var px := player.global_position.x if _player_alive() else global_position.x
		if _count == 0:
			_from.x = px
		var x: float = px if _count % 2 == 0 else _from.x + [0.0, 58.0, 0.0, -58.0, 0.0][_count]
		x = clampf(x, arena_left + 8.0, arena_right - 8.0)
		HarpString.make(get_parent(), Vector2(x, _floor_y - 300.0), Vector2(x, _floor_y), string_damage * power, 0.72)
		_count += 1
	if _t >= STR + 1.75:
		_end_move()
		_rest()


# ---------- 第2形態 ----------
func _stabs(_delta: float) -> void:
	if _count < 3:
		var at: float = STABS[_count]
		if _t < at:
			sprite.frame = 0 if _t < at - 0.4 else 1
			if _player_alive() and _t < at - 0.2:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
				var gap := absf(player.global_position.x - global_position.x)
				velocity.x = facing * (90.0 if gap > 110.0 * _size else -70.0 if gap < 62.0 * _size else 0.0)
		else:
			if not _move_flag:
				_move_flag = true
				velocity.x = 0.0
				Game.sfx("slam", -5.0)
				sprite.frame = 2
			if not _hit and _t < at + 0.14:
				_hit = _strike(44.0, 142.0, 56.0, stab_damage, false, 130.0)
			if _t >= at + 0.2 and _count < 2 or _t >= at + 0.35:
				_count += 1
				_move_flag = false
				_hit = false
		return
	_start_move("open")


func _pounce() -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= CROUCH:
				_count = 1
				sprite.frame = 1
				var air := 0.72
				var goal := clampf(player.global_position.x if _player_alive() else global_position.x, arena_left + 50.0, arena_right - 50.0)
				velocity = Vector2((goal - global_position.x) / air, -gravity * air * 0.5)
				Game.sfx("swing_heavy", 0.0)
		1:
			if _t > CROUCH + 0.2 and is_on_floor():
				_count = 2
				_t = 0.0
				velocity.x = 0.0
				sprite.frame = 2
				Game.sfx("slam", 1.0)
				if _player_alive():
					player.shake(7.0)
					if absf(player.global_position.x - global_position.x) < 62.0 * _size and player.global_position.y > global_position.y - 46.0:
						player.take_hit(pounce_damage * power, global_position.x, 230.0, false)
				for dir in [-1, 1]:
					var s := shockwave.instantiate()
					get_parent().add_child(s)
					s.global_position = global_position + Vector2(dir * 60.0, 0.0) * _size
					s.launch(Vector2(dir, 0), wave_damage * power)
		2:
			velocity.x = 0.0
			if _t >= 0.6:
				_end_move()
				_rest()


## 足ばらい：低い。とびこえる
func _sweep() -> void:
	if _t < SWEEP:
		sprite.frame = 0
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 1
		Game.sfx("swing_heavy", 0.0)
	if _t < SWEEP + 0.2 and not _hit:
		_hit = _strike(-40.0, 142.0, 14.0, sweep_damage, true, 180.0)
	if _t >= SWEEP + 0.25:
		sprite.frame = 2
	if _t >= SWEEP + 0.7:
		_end_move()
		_rest()


func _roots() -> void:
	if not _move_flag and _t >= ROOTS:
		_move_flag = true
		sprite.frame = 2
		Game.sfx("slam", -2.0)
		var px := player.global_position.x if _player_alive() else global_position.x
		for i in 5:
			BossHazard.make(get_parent(), Vector2(clampf(px + (i - 2) * 62.0, arena_left + 10.0, arena_right - 10.0), global_position.y), "spike", root_damage * power, Color(0.62, 0.46, 0.3), {"delay": absf(i - 2) * 0.24, "warn": 0.65, "height": 60.0})
	if _t >= ROOTS + 1.1:
		_end_move()
		_rest()


# ---------- おわり方 ----------
func _end_move() -> void:
	super._end_move()
	collision_mask = 1
	visuals.position.x = 0.0
	sprite.play(_look("idle"))


func _cancel_move() -> void:
	if _move == "sway":
		global_position.y = _floor_y - 2.0
	collision_mask = 1
	visuals.position.x = 0.0
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	_start_move("cut")


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"sway": left = YANK - _t
		"whirl": left = WHIRL - _t
		"strings": left = STR - _t
		"stabs": left = STABS[_count] - _t if _count < 3 else -1.0
		"pounce": left = CROUCH - _t if _count == 0 else -1.0
		"sweep": left = SWEEP - _t
		"roots": left = ROOTS - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["sway", "strings", "sweep", "roots"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "cut":
		return false
	if _move == "limp" and state != State.DEAD and not Game.magic_hit:
		# わな：はね起きて 大回り
		Game.sfx("clang", 0.0)
		call_out("糸が はねた", "ぐったりした騎士は わな。斬らずに待つか、魔法で", Color(1.0, 0.75, 0.6))
		_set_facing(1 if from_x >= global_position.x else -1)
		_start_move("whirl")
		_t = WHIRL - 0.24
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


## とびかかる体
func _body_danger() -> float:
	return pounce_damage if _move == "pounce" and _count == 1 else super._body_danger()
