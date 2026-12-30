class_name StoneIdol
extends Boss
## 三つ顔の海神像（第2ワールド・ステージ4のボス）。前を向いている顔で、つぎの技が分かる。
##   怒り（赤い目。slam）：両手をたたきつけ、左右に衝撃波が走る。とびこえる
##   悲しみ（青い目。tears）：涙の光が床をなめてくる。とびこえる（tear_beam.gd）
##   笑い（黄の目。laugh）：わらうたびに、足もとから石のとげ（frost_spikes.gd）
##   うではらい（sweep。黄）：近くの相手をはらう
## 石の体はかたく、ふつうに斬っても あまり効かない。大技のあと 胸の戸がひらいて目が出る（open）＝攻めどき
## 第2形態：石がわれて、中につめこまれた いけにえたちが見える。かたさはなくなるが、速くなる。
##   突進（rush）で かべにぶつかり、石のかけらが落ちてくる（idol_rock.gd）
## 絵は tools/art/monsters/stone_idol.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("三つ顔の海神像")
@export var slam_damage := 22.0
@export var wave_damage := 14.0
@export var tear_damage := 16.0
@export var thorn_damage := 14.0
@export var rush_damage := 20.0
@export var rock_damage := 13.0
@export var rush_speed := 270.0
@export var special_every := 3.2
@export var open_time := 1.9
@export var stone_guard := 0.55         ## 石の体に当てたときの効きめ
@export var open_bonus := 1.5

const SLAM := 0.5
const CRY := 0.6
const RUSH := 0.6
const EYE := Vector2(12, -128)

var _special := 1.5
var _last_special := ""
var _count := 0
var _behind := 0.0
static var _hinted := false


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()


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
	return 170.0


# ---------- 技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind > (0.4 if phase == 1 else 0.2):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 74.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.8), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose())
	elif dist < 100.0 * _size:
		_begin(_find_attack("sweep"))


func _choose() -> String:
	var s: Array = ["slam", "tears", "laugh"] if phase == 1 else ["slam", "tears", "laugh", "rush", "rush"]
	while s.has(_last_special):
		s.erase(_last_special)
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"slam": sprite.play("slam")
		"tears":
			sprite.play("tears")
			Game.sfx("magic", -5.0)
		"laugh":
			sprite.play("laugh")
			EnemyVoice.play(self, "alert", true)
		"rush":
			sprite.play("rush_2")
			EnemyVoice.play(self, "attack", true)
		"open":
			_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + open_time
			sprite.play("open" if phase == 1 else "stagger")
			Game.sfx("clang", -4.0)
			if not _hinted and phase == 1:
				_hinted = true
				Game.banner.emit("胸の戸が ひらいた", "石の体はかたい。中の目を ねらおう", Color(1.0, 0.8, 0.5))


func _do_move(delta: float) -> void:
	if _move != "rush":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"slam": _slam()
		"tears": _tears()
		"laugh": _laugh()
		"rush": _rush(delta)
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.8):
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > 20.0:
		return false
	return player.take_hit(damage * power, global_position.x, 230.0, red)


func _slam() -> void:
	if not _move_flag and _t >= SLAM:
		_move_flag = true
		_count += 1
		Game.sfx("slam", 1.0)
		if _player_alive():
			player.shake(8.0)
		_strike(10.0, 122.0, 60.0, slam_damage, false)
		for dir in [-1, 1]:
			var s := shockwave.instantiate()
			get_parent().add_child(s)
			s.global_position = global_position + Vector2(facing * 84.0 + dir * 24.0, 0.0) * _size
			s.launch(Vector2(dir, 0), wave_damage * power)
	if _t >= SLAM + 0.55:
		if phase >= 2 and _count < 2:
			_t = 0.0
			_move_flag = false
			sprite.play("slam_2")
			sprite.set_frame_and_progress(0, 0.0)
			if _player_alive():
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
		else:
			_start_move("open")


func _tears() -> void:
	if not _move_flag and _t >= CRY:
		_move_flag = true
		Game.sfx("bonfire", -3.0)
		var goal := arena_right if facing > 0 else arena_left
		if absf(goal - global_position.x) > 300.0 * _size:
			goal = global_position.x + facing * 300.0
		var eye := global_position + Vector2(facing * EYE.x, EYE.y) * _size
		TearBeam.make(get_parent(), eye, global_position.y, global_position.x + facing * 40.0, goal, tear_damage * power, phase >= 2)
	if _t >= CRY + (1.1 if phase == 1 else 2.1):
		_start_move("open")


## 3回わらう。わらうたびに 主人公の足もとと、その左右に とげ
func _laugh() -> void:
	if _count < 3 and _t >= 0.5 + _count * 0.62:
		_count += 1
		EnemyVoice.play(self, "attack", true)
		var x := player.global_position.x if _player_alive() else global_position.x
		for i: int in ([0] if _count < 3 else [-2, 0, 2]):
			var at := x + i * 34.0
			if at > arena_left - 10.0 and at < arena_right + 10.0:
				var s := FrostSpikes.make(get_parent(), Vector2(at, global_position.y), thorn_damage * power, {"width": 17.0, "height": 44.0, "warn": 0.5})
				s.modulate = Color(0.95, 0.82, 0.55)
		if phase >= 2:
			_rock(x + randf_range(50.0, 100.0) * (1 if _count % 2 else -1))
	if _t >= 0.5 + 3 * 0.62 + 0.35:
		_start_move("open")


func _rock(x: float, wait := 0.6) -> void:
	IdolRock.make(get_parent(), Vector2(clampf(x, arena_left, arena_right), global_position.y), rock_damage * power, wait)


## 手で床をかいて突進。かべにぶつかると、石が落ちてきて よろける
func _rush(delta: float) -> void:
	if _t < RUSH:
		velocity.x = -facing * 24.0
		return
	velocity.x = move_toward(velocity.x, facing * rush_speed, 1300.0 * delta)
	if int(_t / 0.18) != int((_t - delta) / 0.18):
		Game.sfx("slam", -11.0)
	if not _move_flag:
		_move_flag = _strike(-20.0, 78.0, 74.0, rush_damage, true)
	var end := arena_right - global_position.x if facing > 0 else global_position.x - arena_left
	if end < 6.0 or is_on_wall() or _t > RUSH + 1.6:
		Game.sfx("slam", 2.0)
		if _player_alive():
			player.shake(9.0)
			for i in 4:
				_rock(player.global_position.x + (i - 1) * 62.0, 0.5 + 0.14 * i)
		_start_move("open")


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.6
	_last_special = "laugh"
	super._start_phase(new_phase)
	Game.sfx("clang", 2.0)
	for i in 5:
		_rock(global_position.x + (i - 2) * 72.0 + 20.0, 0.4 + 0.12 * i)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"slam": left = SLAM - _t
		"tears": left = CRY - _t
		"laugh": left = 0.5 - _t
		"rush": left = RUSH - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move != "slam" if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if is_open():
		damage *= open_bonus if phase == 1 else 1.3
	elif phase == 1 and active and state != State.HURT and state != State.SPECIAL:
		damage *= stone_guard
		Game.sfx("clang", -9.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)
