class_name DrownedKing
extends Boss
## 沈んだ都の王（第2ワールドの最後のボス）。頭と両肩に、いっしょに沈んだ町をのせている。大剣は大聖堂の塔。
##   塔の大剣（cut → up。黄）：ふりおろし、ときどき 斬りあげが つづく
##   王のかまえ（guard）：剣を立てて光る。前から斬ると はじき返され、突きの反撃（rip。赤）がくる
##     待てば かまえがとけて つかれる（open）＝攻めどき。魔法を当てると かまえがくずれる
##   潮の剣（stab。赤）：剣を床につきさすと、左右に低い波（tide_wave.gd）。とびこえる
##   町の鐘（toll。黄）：肩の町の鐘が鳴り、音の輪が3つ広がる（sound_ring.gd）。そのあと つかれる
## 第2形態：腰から下が うずまく水になり、町の灯が赤くなる
##   水ばしら（geyser。赤）：足もとから つぎつぎ ふき出す（lava_pillar.gd の色ちがい）
##   大うず（swirl。赤）：体を引きよせて、はじける。走ってはなれる。そのあと つかれる
## 絵は tools/art/monsters/drowned_king.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("沈んだ都の王")
@export var riposte_damage := 24.0
@export var wave_damage := 15.0
@export var bell_damage := 13.0
@export var geyser_damage := 17.0
@export var burst_damage := 22.0
@export var guard_time := 1.7
@export var special_every := 3.2
@export var open_time := 2.1
@export var open_bonus := 1.45

const WATER := Color(0.25, 1.2, 5.0)
const SEA := Color(0.5, 0.9, 1.0)
const STAB := 0.36
const RIP := 0.2
const PULL := 2.1
const BURST_R := 92.0

var _special := 2.0
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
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
	return 180.0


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
		if _behind > (0.3 if phase == 1 else 0.15):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 92.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.55), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif dist < 128.0 * _size:
		_begin(_find_attack("cut"))


func _choose(dist: float) -> String:
	var s: Array = ["guard", "stab", "toll"] if phase == 1 else ["guard", "stab", "toll", "geyser", "swirl", "swirl"]
	if dist > 150.0 * _size:
		s.erase("guard")
	while s.has(_last_special):
		s.erase(_last_special)
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


## ふりおろしのあと、近くにいれば 斬りあげがつづく
func _end_attack() -> void:
	if _attack != null and _attack.anim == "cut" and _player_alive() and randf() < (0.4 if phase == 1 else 0.75):
		var to := player.global_position.x - global_position.x
		if absf(to) < 140.0 * _size:
			_set_facing(1 if to >= 0.0 else -1)
			_begin(_find_attack("up"))
			return
	super._end_attack()


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_hit = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"guard":
			sprite.play("guard")
			Game.sfx("clang", -4.0)
			if not _hinted:
				_hinted = true
				Game.banner.emit("王のかまえ", "斬ると はじき返される。待つか、魔法で くずそう", SEA)
		"rip":
			sprite.play("rip")
			Game.sfx("clang", 2.0)
		"stab": sprite.play("stab")
		"toll":
			sprite.play("toll")
			EnemyVoice.play(self, "alert", true)
		"geyser":
			sprite.play("toll")
			Game.sfx("magic", -3.0)
		"swirl":
			sprite.play("swirl_2")
			EnemyVoice.play(self, "attack", true)
			BossHazard.make(self, global_position + Vector2(0, -24) * _size, "vortex", 0.0, SEA, {"radius": BURST_R, "warn": 0.0, "life": PULL}).top_level = false
			BossHazard.make(self, global_position + Vector2(0, -20) * _size, "burst", burst_damage * power, SEA, {"radius": BURST_R, "warn": PULL, "life": 0.3}).top_level = false
		"open":
			_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + open_time
			sprite.play("stagger")


func _do_move(delta: float) -> void:
	if _move != "rip":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"guard":
			if _player_alive() and _t < guard_time - 0.3:
				var to := player.global_position.x - global_position.x
				if absf(to) > 10.0 * _size:
					_set_facing(1 if to >= 0.0 else -1)
			if _t >= guard_time:
				_start_move("open")
		"rip": _riposte(delta)
		"stab": _stab()
		"toll":
			if _count < 3 and _t >= 0.55 + _count * 0.6:
				_count += 1
				SoundRing.make(get_parent(), global_position + Vector2(-facing * 6.0, -112.0) * _size, bell_damage * power, 320.0, 190.0)
				Game.sfx("bell", -2.0)
			if _t >= 0.55 + 3 * 0.6 + 0.2:
				_start_move("open")
		"geyser":
			if _count < 5 and _t >= 0.35 + _count * 0.42:
				var x := player.global_position.x if _player_alive() else global_position.x
				LavaPillar.make(get_parent(), Vector2(clampf(x, arena_left, arena_right), global_position.y), geyser_damage * power, {"width": 19.0, "height": 96.0, "warn": 0.62, "life": 0.4}).modulate = WATER
				_count += 1
			if _t >= 0.35 + 5 * 0.42 + 0.4:
				_rest()
		"swirl":
			if _player_alive() and _t < PULL:
				var to := player.global_position.x - global_position.x
				if absf(to) > 24.0 * _size and absf(to) < 300.0 * _size:
					player.move_and_collide(Vector2(-signf(to) * 74.0 * delta, 0.0))
			if _t >= PULL and not _move_flag:
				_move_flag = true
				Game.sfx("slam", 2.0)
				if _player_alive():
					player.shake(8.0)
			if _t >= PULL + 0.45:
				_start_move("open")
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.85):
				_end_move()


func _riposte(delta: float) -> void:
	var on := _t >= RIP and _t < RIP + 0.17
	velocity.x = move_toward(velocity.x, facing * 300.0 if on else 0.0, 3600.0 * delta)
	if _t >= RIP and _t - delta < RIP:
		Game.sfx("swing_heavy", 2.0)
	if on and not _hit and _player_alive():
		var to := player.global_position - global_position
		if to.x * facing > -10.0 * _size and to.x * facing < 168.0 * _size and to.y > -76.0 * _size and to.y < 20.0 * _size:
			_hit = player.take_hit(riposte_damage * power, global_position.x, 260.0, true)
	if _t >= RIP + 0.6:
		_rest()


func _stab() -> void:
	if not _move_flag and _t >= STAB:
		_move_flag = true
		_count += 1
		Game.sfx("slam", 1.0)
		if _player_alive():
			player.shake(6.0)
		for dir: int in [-1, 1]:
			var goal := arena_right if dir > 0 else arena_left
			if absf(goal - global_position.x) > 480.0 * _size:
				goal = global_position.x + dir * 480.0
			TideWave.make(get_parent(), global_position + Vector2(facing * 34.0 + dir * 26.0, 0) * _size, dir, goal, wave_damage * power, 190.0 if _count == 1 else 235.0)
	if _t >= STAB + 0.7:
		if phase >= 2 and _count < 2:
			_t = 0.0
			_move_flag = false
			sprite.play("stab_2")
			sprite.set_frame_and_progress(0, 0.0)
		else:
			_rest()


## つかれずに 終わる技のあと
func _rest() -> void:
	_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.7, 1.0)
	_end_move()


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


func _cancel_move() -> void:
	if _move == "swirl":
		for c in get_children():
			if c is BossHazard:
				c.queue_free()
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.6
	_last_special = "toll"
	super._start_phase(new_phase)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"guard": return 0.2 + 0.12 * sin(_t * 14.0)
		"rip": left = RIP - _t
		"stab": left = STAB - _t
		"toll": left = 0.55 - _t
		"geyser": left = 0.35 - _t
		"swirl": left = PULL - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["rip", "stab", "geyser", "swirl"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "guard" and state == State.RECOVER:
		if Game.magic_hit:
			var r := super.take_hit(damage, from_x, 0.0, 0.0)
			if state == State.RECOVER:
				_start_move("open")
			return r
		if (from_x - global_position.x) * facing > 0.0:
			_spawn_spark()
			_start_move("rip")
			return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)
