class_name SporeQueen
extends Boss
## 胞子の女王（第3ワールド・ステージ5のボス）。きのこの かさをかぶった女王。レースのスカートの下で、死人の手が 女王をはこんでいる。
##   おうぎ（fan。黄）
##   胞子の玉（orbs）：光る玉が ゆっくり追ってくる。斬ると 女王へ はね返る。2つ返すと ひっくり返って攻めどき
##   おじぎ（hands。赤）：スカートの下から 死人の手がのびて、足もとを つかむ。とびこえる
##   舞い（dance。黄）：くるくる回って 部屋を横ぎり、胞子の雲をのこす
##   妖精の輪（ring。赤）：きのこが ならんで生えて はじける。間に立つ
## 第2形態：かさが めくれて 墨にとける。かさの裏の顔が 目をさます。
##   つめ（bclaw。黄、2回）   墨の雨（rain。赤）   もぐる（dive。赤）：墨だまりになって追い、足もとから とび出す → 攻めどき
## 玉・きのこ・墨は spore_orb.gd、絵は tools/art/monsters/spore_queen.py（b のつく動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("胞子の女王")
@export var orb_damage := 10.0
@export var hands_damage := 16.0
@export var dance_damage := 14.0
@export var ring_damage := 14.0
@export var cloud_damage := 4.0
@export var ink_damage := 11.0
@export var claw_damage := 11.0
@export var rise_damage := 19.0
@export var wave_damage := 11.0
@export var orb_return := 45.0       ## はね返した玉 1つで 女王がうけるダメージ
@export var special_every := 2.5
@export var open_time := 2.2
@export var open_bonus := 1.4

const CAST := 0.6
const HANDS := 0.7
const SPIN := 0.5
const RING := 0.45
const RAIN := 0.55
const CLAWS := [0.45, 0.85]
const SINK := 0.5
const FOLLOW := 1.5
const LOCK := 0.7
const MELT := 1.6

var _special := 1.5
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
var _melted := false
var _back := 0
var _way := 1.0


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	if active and state != State.DEAD:
		global_position.x = clampf(global_position.x, arena_left, arena_right)
	_sync_look()


func _look(anim: String) -> String:
	return "b" + anim if _melted and sprite.sprite_frames.has_animation("b" + anim) else anim


func _play(anim: String) -> void:
	var a := _look(anim)
	if sprite.animation != a:
		sprite.play(a)


func _sync_look() -> void:
	var want := _look(str(sprite.animation))
	if sprite.animation != want:
		var f := sprite.frame
		sprite.play(want)
		sprite.frame = f


func _bar_height() -> float:
	return 158.0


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
		if _behind > 0.32:
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 74.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.4), 320.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif phase == 1 and dist < 88.0 * _size:
		_begin(_find_attack("fan"))
	elif phase >= 2 and dist < 92.0 * _size:
		_start_move("claws")


func _choose(dist: float) -> String:
	var s: Array = ["orbs", "hands", "dance", "ring"] if phase == 1 else ["dive", "rain", "orbs", "ring"]
	if phase == 1 and dist > 150.0 * _size:
		s.erase("hands")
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
	match m:
		"orbs":
			_back = 0
			sprite.play(_look("cast"))
			EnemyVoice.play(self, "attack", true)
		"ring", "rain":
			sprite.play(_look("cast"))
			EnemyVoice.play(self, "attack", true)
		"hands":
			sprite.play("curtsy")
			EnemyVoice.play(self, "attack", true)
		"dance":
			sprite.play("curtsy")
			_way = float(facing)
			EnemyVoice.play(self, "attack", true)
		"claws": sprite.play("bclaw")
		"dive":
			sprite.play("bsink")
			Game.sfx("magic", -4.0)
		"melt":
			sprite.play("melt")
			EnemyVoice.play(self, "death", true)
		"open":
			sprite.play(_look("stagger"))
			_rest(open_time)
	if m in ["orbs", "ring", "rain", "hands", "dance", "claws", "melt"]:
		sprite.pause()
		sprite.frame = 0


func _rest(more := 0.0) -> void:
	_special = special_every * (1.0 if phase == 1 else 0.75) * randf_range(0.85, 1.15) + more


func _do_move(delta: float) -> void:
	if _move != "dance" and _move != "dive":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"orbs": _orbs()
		"hands": _hands()
		"dance": _dance()
		"ring": _ring()
		"rain": _rain()
		"claws": _claws()
		"dive": _dive(delta)
		"melt":
			sprite.frame = clampi(int(_t / 0.45), 0, 2)
			visuals.position.x = sin(_t * 46.0) * 1.2
			if _t >= MELT:
				visuals.position.x = 0.0
				_melted = true
				Game.sfx("slam", 1.0)
				if _player_alive():
					player.shake(7.0)
				_end_move()
				_special = 0.8
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.9):
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool, push := 200.0) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > 20.0:
		return false
	return player.take_hit(damage * power, global_position.x, push, red)


## 光る玉。第2形態は 4つ
func _orbs() -> void:
	var n := 3 if phase == 1 else 4
	if _t >= CAST and _count < n and _t >= CAST + _count * 0.32:
		sprite.frame = 1
		var o := SporeOrb.make(get_parent(), global_position + Vector2(facing * (30.0 - _count * 24.0), -112.0), "orb", orb_damage * power, {"queen": self})
		o.velocity = Vector2(facing * 40.0, -30.0)
		Game.sfx("magic", -8.0)
		_count += 1
	if _t >= CAST + n * 0.32 + 0.5:
		_end_move()
		_rest(1.2)


## 玉が はね返ってきた
func orb_back() -> void:
	if state == State.DEAD or _move == "melt" or (_move == "dive" and _count < 3):
		return
	_back += 1
	Game.sfx("hit", 0.0)
	super.take_hit(orb_return, global_position.x + facing * 10.0, 0.0, 0.0)
	if state == State.DEAD or _move == "melt" or _back < 2:
		return
	_back = 0
	_cancel_move()
	_start_move("open")


func _hands() -> void:
	if _t < HANDS:
		sprite.frame = 0 if _t < 0.25 else 1
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 2
		Game.sfx("foe_rush", 0.0)
	if _t < HANDS + 0.24 and not _hit:
		_hit = _strike(-10.0, 130.0, 15.0, hands_damage, true, 190.0)
	if _t >= HANDS + 0.45:
		sprite.frame = 1
	if _t >= HANDS + 0.85:
		_end_move()
		_rest()


## 舞い：向いているほうへ 部屋のはしまで
func _dance() -> void:
	if _t < SPIN:
		velocity.x = 0.0
		sprite.frame = 0
		return
	if not _move_flag:
		_move_flag = true
		sprite.play("dance")
		Game.sfx("foe_light", 0.0)
	var t := _t - SPIN
	velocity.x = _way * 205.0
	if _count < 4 and t > 0.25 + _count * 0.35:
		_count += 1
		Game.sfx("foe_light", -6.0)
		BossHazard.make(get_parent(), global_position + Vector2(-_way * 34.0, -24.0), "cloud", cloud_damage * power, SporeOrb.PINK, {"radius": 24.0, "warn": 0.5, "life": 2.4})
	if not _hit and _player_alive():
		var to := player.global_position - global_position
		if absf(to.x) < 52.0 * _size and to.y > -60.0 * _size:
			_hit = player.take_hit(dance_damage * power, global_position.x, 200.0, false)
	var wall := global_position.x < arena_left + 46.0 if _way < 0.0 else global_position.x > arena_right - 46.0
	if t > 1.7 or (t > 0.2 and wall):
		velocity.x = 0.0
		_end_move()
		_cooldown = 0.8
		_rest()


## 妖精の輪：等しい間で生える。間に すきまがある
func _ring() -> void:
	if not _move_flag and _t >= RING:
		_move_flag = true
		sprite.frame = 1
		Game.sfx("magic", -4.0)
		var px := player.global_position.x if _player_alive() else global_position.x
		for wave in (1 if phase == 1 else 2):
			for i in range(-4, 5):
				var x := px + (i + 0.5 * wave) * 84.0
				if x > arena_left + 6.0 and x < arena_right - 6.0:
					SporeOrb.make(get_parent(), Vector2(x, global_position.y), "cap", ring_damage * power, {"warn": 1.0, "delay": wave * 0.95})
	if _t >= RING + (1.15 if phase == 1 else 1.9):
		_end_move()
		_rest()


# ---------- 第2形態 ----------
func _rain() -> void:
	if _t >= RAIN and _count < 9 and _t >= RAIN + _count * 0.17:
		sprite.frame = 1
		var px := player.global_position.x if _player_alive() else global_position.x
		var x := px if _count % 3 == 0 else randf_range(arena_left + 12.0, arena_right - 12.0)
		SporeOrb.make(get_parent(), Vector2(x, global_position.y - 150.0), "ink", ink_damage * power, {"warn": 0.6, "floor_y": global_position.y})
		_count += 1
	if _t >= RAIN + 2.2:
		_end_move()
		_rest()


func _claws() -> void:
	if _count < 2:
		var at: float = CLAWS[_count]
		if _t < at:
			sprite.frame = _count * 2
		else:
			if not _move_flag:
				_move_flag = true
				sprite.frame = _count * 2 + 1
				velocity.x = facing * 150.0
				Game.sfx("foe_rush", -3.0)
			if not _hit and _t < at + 0.14:
				_hit = _strike(-6.0, 96.0, 60.0, claw_damage, false, 120.0)
			if _t >= at + 0.2:
				_count += 1
				_move_flag = false
				_hit = false
		return
	if _t >= 1.5:
		_end_move()
		_cooldown = 1.0


## もぐる → 墨だまりで追う → 足もとで止まって あわだつ → とび出す → 攻めどき
func _dive(delta: float) -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= SINK:
				_count = 1
				_t = 0.0
				collision_layer = 0
				sprite.play("bpud")
		1:
			var to := player.global_position.x - global_position.x if _player_alive() else 0.0
			velocity.x = move_toward(velocity.x, clampf(to * 6.0, -165.0, 165.0), 900.0 * delta)
			if _t >= FOLLOW:
				_count = 2
				_t = 0.0
				velocity.x = 0.0
				sprite.play("bboil")
				Game.sfx("magic", 0.0)
		2:
			velocity.x = 0.0
			if _t >= LOCK:
				_count = 3
				_t = 0.0
				collision_layer = 4
				sprite.play("brise")
				Game.sfx("slam", 2.0)
				EnemyVoice.play(self, "attack", true)
				if _player_alive():
					player.shake(8.0)
					if absf(player.global_position.x - global_position.x) < 42.0 * _size and player.global_position.y > global_position.y - 100.0:
						player.take_hit(rise_damage * power, global_position.x, 230.0, true)
				for dir in [-1, 1]:
					var s := shockwave.instantiate()
					get_parent().add_child(s)
					s.global_position = global_position + Vector2(dir * 52.0, 0.0) * _size
					s.launch(Vector2(dir, 0), wave_damage * power)
		3:
			if _t >= 0.55:
				_start_move("open")


# ---------- おわり方 ----------
func _end_move() -> void:
	super._end_move()
	collision_layer = 4
	visuals.position.x = 0.0
	sprite.play(_look("idle"))


func _cancel_move() -> void:
	if state != State.DEAD:
		collision_layer = 4
	visuals.position.x = 0.0
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	_start_move("melt")


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"orbs": left = CAST - _t
		"hands": left = HANDS - _t
		"dance": left = SPIN - _t
		"ring": left = RING - _t
		"rain": left = RAIN - _t
		"claws": left = CLAWS[_count] - _t if _count < 2 else -1.0
		"dive": left = LOCK - _t if _count == 2 else -1.0
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["hands", "ring", "rain", "dive"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "melt" or (_move == "dive" and _count in [1, 2]):
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)
