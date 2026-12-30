class_name ThroatWitch
extends Boss
## 百の喉の魔女（第2ワールド・ステージ3のボス）。町の人の声をうばって、町を沈めた人魚の魔女。長い首に うばった口がならぶ。
##   つめ（claw。黄）：首をのばして大きくひっかく
##   音の糸（strings。赤）：たて琴を鳴らすと、部屋に糸がはられ、少しして切りさく。糸の間へ
##   声のびん（jar）：われると、声が輪になって広がる。盾で受けるか、転がってくぐる
##   もぐる（dive）→ 反対がわから低い波（wave。赤。とびこえる）といっしょに あらわれる
## 第2形態：頭のうしろの文字盤が光り、針が回る。糸が2回つづき、大合唱（chorus）で輪が4つ広がる
##   合唱のあとは 声がかれて せきこむ（spent）＝攻めどき。合唱の間に たくさん斬ると、とちゅうで止まる
## 絵は tools/art/monsters/throat_witch.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("百の喉の魔女")
@export var string_damage := 15.0
@export var jar_damage := 13.0
@export var wave_damage := 16.0
@export var chorus_damage := 14.0
@export var special_every := 4.0
@export var spent_time := 2.2
@export var open_bonus := 1.4
@export var hush_damage := 110.0        ## 合唱の間に これだけ斬ると、とちゅうで止まる

const PLUCK := 0.42
const THROW := 0.42

var _special := 2.5
var _last := ""
var _last_special := ""
var _count := 0
var _hush := 0.0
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
	return 150.0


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
		if _behind > 0.25:
			_set_facing(-facing)
	else:
		_behind = 0.0
	# 少し はなれて立つのが好き
	if dist > 130.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.3), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	var m := _choose(dist)
	if m == "":
		return
	_last = m
	if m == "claw":
		_begin(_find_attack("claw"))
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	if _special <= 0.0:
		var s: Array = ["strings", "jar", "dive"] if phase == 1 else ["strings", "strings", "jar", "dive", "chorus", "chorus"]
		while s.has(_last_special):
			s.erase(_last_special)
		_last_special = s.pick_random()
		_special = special_every * (1.0 if phase == 1 else 0.8) * randf_range(0.85, 1.15)
		return _last_special
	if dist < 104.0 * _size:
		return "claw" if _last != "claw" or randf() < 0.6 else "jar"
	return "jar" if dist < 260.0 * _size and randf() < 0.04 else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_hush = 0.0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"strings": sprite.play("pluck")
		"jar": sprite.play("throw")
		"dive":
			sprite.play("dive")
			Game.sfx("magic", -5.0)
		"chorus":
			sprite.play("chorus")
			EnemyVoice.play(self, "alert", true)
			if not _hinted:
				_hinted = true
				Game.banner.emit("百の喉の大合唱", "輪が来るときに 盾で受けるか、転がってくぐる", Color(0.6, 1.0, 0.95))
		"spent":
			sprite.play("spent")
			EnemyVoice.play(self, "hurt", true)


func _do_move(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"strings": _strings()
		"jar": _jar()
		"dive": _dive()
		"chorus": _chorus()
		"spent":
			if _t >= spent_time:
				_end_move()


## 音の糸：1回めは たて糸、2回めは 琴から広がる ななめの糸
func _strings() -> void:
	if not _move_flag and _t >= PLUCK:
		_move_flag = true
		_count += 1
		Game.sfx("bell", -9.0)
		var y := global_position.y
		if _count == 1:
			var gap := 62.0 if phase == 1 else 56.0
			var x0 := player.global_position.x if _player_alive() else global_position.x
			for i in range(-3, 4):
				var x := x0 + i * gap
				if x > arena_left - 10.0 and x < arena_right + 10.0:
					HarpString.make(get_parent(), Vector2(x, y), Vector2(x + 16.0 * (1 if i % 2 else -1), y - 190.0), string_damage * power, 0.78 + 0.05 * absi(i))
		else:
			var from := global_position + Vector2(facing * 34.0, -78.0) * _size
			for i in 5:
				HarpString.make(get_parent(), from, Vector2(from.x + facing * (38.0 + i * 66.0), y), string_damage * power, 0.8 + 0.07 * i)
	if _t >= PLUCK + 0.75:
		if phase >= 2 and _count < 2:
			_t = 0.05
			_move_flag = false
			sprite.play("pluck")
			if _player_alive():
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
		elif _t >= PLUCK + 1.0:
			_end_move()


func _jar() -> void:
	if not _move_flag and _t >= THROW:
		_move_flag = true
		Game.sfx("swing", -2.0)
		var from := global_position + Vector2(facing * 26.0, -104.0) * _size
		var x := player.global_position.x if _player_alive() else from.x + facing * 100.0
		for i in (1 if phase == 1 else 2):
			var goal := clampf(x + facing * (46.0 - i * 100.0), arena_left + 10.0, arena_right - 10.0)
			var air := 0.72 + i * 0.12
			VoiceJar.make(get_parent(), from, Vector2((goal - from.x) / air, 98.0 / air - 0.5 * 520.0 * air), jar_damage * power)
	if _t >= THROW + 0.5:
		_end_move()


## もぐって、部屋のはしから 波といっしょに あらわれる
func _dive() -> void:
	if _t < 0.36:
		return
	if not _move_flag:
		_move_flag = true
		collision_layer = 0
		visuals.visible = false
	if _count == 0 and _t >= 0.75:
		_count = 1
		var mid := (arena_left + arena_right) * 0.5
		var px := player.global_position.x if _player_alive() else mid
		# 主人公から遠いほうの はし。広い部屋では、とおくなりすぎない所
		var side := -1.0 if px > mid else 1.0
		global_position.x = clampf(px + side * 210.0, arena_left + 40.0, arena_right - 40.0)
		_set_facing(1 if px >= global_position.x else -1)
		visuals.visible = true
		collision_layer = 4
		sprite.play("rise")
		Game.sfx("bonfire", -4.0)
		_wave()
	if phase >= 2 and _count == 1 and _t >= 1.55:
		_count = 2
		_wave()
	if _t >= (1.6 if phase == 1 else 2.2):
		_end_move()


func _wave() -> void:
	var goal := arena_right if facing > 0 else arena_left
	if absf(goal - global_position.x) > 520.0 * _size:
		goal = global_position.x + facing * 520.0
	TideWave.make(get_parent(), global_position + Vector2(facing * 46.0, 0) * _size, facing, goal, wave_damage * power)


func _chorus() -> void:
	if _count < 4 and _t >= 0.7 + _count * 0.62:
		_count += 1
		SoundRing.make(get_parent(), global_position + Vector2(facing * 4.0, -84.0) * _size, chorus_damage * power, 330.0, 165.0).modulate = Color(0.6, 1.1, 1.6)
	if _t >= 0.7 + 4 * 0.62 + 0.3:
		_start_move("spent")


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


func _cancel_move() -> void:
	if _move == "dive":
		visuals.visible = true
		collision_layer = 4
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.8
	_last_special = "jar"
	super._start_phase(new_phase)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"strings": left = PLUCK - _t if not _move_flag else -1.0
		"jar": left = THROW - _t
		"chorus": left = 0.7 - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move == "strings" if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "spent"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "dive" and _move_flag and _count == 0:
		return false
	if is_open():
		damage *= open_bonus
	var r := super.take_hit(damage, from_x, poise_damage, knockback)
	if r and _move == "chorus" and state == State.RECOVER:
		_hush += damage
		if _hush >= hush_damage:
			_start_move("spent")
	return r
