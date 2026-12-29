class_name HangedPirate
extends Enemy
## しばり首の海ぞく：つるされたまま首がのびた海ぞくの亡霊。
## ・曲刀で 右から左、左から右へ 2回斬る（slash。2回めまで気をぬけない）
## ・はなれると短筒をうつ（shot。黄）。うったあとは弾をこめる（reload）＝攻めどき
## ・近くで斬りかかられると、海の霧になって消え（mist）、うしろに あらわれて斬る（form → slash）
## 絵は tools/art/monsters/hanged_pirate.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("しばり首の海ぞく")
@export var shot_damage := 13.0
@export var shot_speed := 400.0
@export var reload_time := 1.3
@export var reload_bonus := 1.4
@export var mist_every := 5.0           ## 霧になったあと、つぎに霧になれるまでの秒数

const SHOT_AT := 0.5
const MIST_OUT := 0.3
const MIST_GONE := 0.75

var _mode := ""             # shot / reload / mist / form
var _done := false
var _loaded := true
var _mist_wait := 1.0
var _shot_wait := 1.5


func _physics_process(delta: float) -> void:
	_mist_wait = maxf(0.0, _mist_wait - delta)
	_shot_wait = maxf(0.0, _shot_wait - delta)
	super._physics_process(delta)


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
	if not _player_alive() or not is_on_floor():
		super._state_chase(delta)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	if absf(to.y) < sight_height:
		if not _loaded and dist > 70.0:
			_set_mode("reload")
			return
		if _mist_wait == 0.0 and dist < 58.0 and player.state == Player.State.ATTACK and _spot() != INF:
			_vanish()
			return
		if _cooldown == 0.0 and _loaded and _shot_wait == 0.0 and dist > 88.0 and dist < 210.0:
			_set_facing(1 if to.x >= 0.0 else -1)
			_shot_wait = randf_range(2.2, 3.6)
			_set_mode("shot")
			EnemyVoice.play(self, "attack")
			return
	super._state_chase(delta)


func _vanish() -> void:
	_mist_wait = mist_every * randf_range(0.8, 1.3)
	_set_mode("mist")
	Game.sfx("magic", -14.0)


## 主人公の向こうがわの、立てる場所。なければ INF
func _spot() -> float:
	var side := signf(player.global_position.x - global_position.x)
	if side == 0.0:
		side = float(facing)
	for gap: float in [48.0, 34.0]:
		var x := player.global_position.x + side * gap
		if absf(x - home.x) > leash:
			continue
		var from := Vector2(global_position.x, global_position.y - 20.0)
		var space := get_world_2d().direct_space_state
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, Vector2(x, from.y), 1)).is_empty():
			continue
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, from.y), Vector2(x, global_position.y + 8.0), 1)).is_empty():
			continue
		return x
	return INF


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"shot":
			if not _done and _t >= SHOT_AT:
				_done = true
				_loaded = false
				var from := global_position + Vector2(facing * 34.0, -45.0) * _size
				var aim := Vector2(facing, 0.12)
				if _player_alive():
					aim = (player.global_position + Vector2(0, -22) - from).normalized()
				if aim.x * facing < 0.3:
					aim = Vector2(facing, 0.12)
				LeadBall.make(get_parent(), from, aim.normalized() * shot_speed, shot_damage * power * (1.4 if elite else 1.0))
				velocity.x = -facing * 70.0
				Game.sfx("slam", -8.0)
			if _t >= 0.88:
				_set_mode("reload")
		"reload":
			if _t >= reload_time:
				_loaded = true
				Game.sfx("clang", -16.0)
				_calm(0.15)
		"mist":
			_dodge_inv = 0.1
			if not _done and _t >= MIST_OUT:
				_done = true
				var x := _spot() if _player_alive() else INF
				if x != INF:
					global_position.x = x
			if _t >= MIST_GONE:
				_dodge_inv = 0.0
				if _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_set_mode("form")
		"form":
			if _t >= 0.3:
				_mode = ""
				_start_attack(attacks[0])
				_t = 0.14


func _state_attack(delta: float) -> void:
	# 2回斬り：1回めと2回めの間は当たらない
	if _t >= 0.52 and _t - delta < 0.52:
		_hit_done = true
	if _t >= 0.67 and _t - delta < 0.67:
		_hit_done = false
		Game.sfx("swing", -8.0)
	super._state_attack(delta)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "reload":
		damage *= reload_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := SHOT_AT - _t if _mode == "shot" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	if state == State.ATTACK and _t > 0.52 and _t < 0.67:
		return 0.6
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
