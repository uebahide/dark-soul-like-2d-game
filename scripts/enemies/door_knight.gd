class_name DoorKnight
extends Enemy
## 戸をかかえた水死騎士：家の扉を盾に、街灯をこん棒にしている。
## ・正面から斬ると、扉があいて たくさんの手が出てくる（counter。赤）。斬ったら すぐ はなれる。
##   手が ひっこんで扉がしまるまでの間は、守れない
## ・強攻撃なら扉を はじける → よろめく（reel）＝攻めどき。背中は守っていない
## ・街灯で なぐる（swing）・ふりおろす（smash。あとのすきが大きい）
## ・はなれていると、扉をかまえて突っこむ（ready → rush）。かべにぶつかると よろめく
## 絵は tools/art/monsters/door_knight.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("戸をかかえた水死騎士")
@export var counter_damage := 14.0
@export var rush_damage := 16.0
@export var rush_speed := 175.0
@export var door_cut := 0.08            ## 扉ごしに通るダメージ
@export var reel_time := 1.7
@export var reel_bonus := 1.45

const HANDS_AT := 0.3
const READY := 0.55

var _mode := ""             # counter / ready / rush / reel
var _done := false
var _rush_wait := 3.0
var _turn := 0.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_rush_wait = maxf(0.0, _rush_wait - delta)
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
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	# ふりむくのが おそい → うしろへ回れる
	if to.x * facing < -4.0 * _size:
		_turn += delta
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")
		if _turn < 0.5:
			return
		_set_facing(-facing)
	_turn = 0.0
	if _cooldown == 0.0 and is_on_floor() and absf(to.y) < sight_height:
		if _rush_wait == 0.0 and dist > 85.0 * _size and dist < 200.0 * _size:
			_set_mode("ready")
			return
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)
			return
	if dist > 50.0 * _size and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _do_mode(delta: float) -> void:
	if _mode != "rush":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"counter":
			if not _done and _t >= HANDS_AT and _t < HANDS_AT + 0.2 and _in_front(76.0):
				_done = player.take_hit(counter_damage * _mul(), global_position.x, 170.0, true)
			if _t - delta < HANDS_AT and _t >= HANDS_AT:
				Game.sfx("swing_heavy", -3.0)
				EnemyVoice.play(self, "attack", true)
			if _t >= 1.15:
				_calm(0.6)
		"ready":
			if _t >= READY:
				_set_mode("rush")
				Game.sfx("swing_heavy", -6.0)
		"rush":
			_rush_wait = randf_range(5.0, 7.0)
			velocity.x = move_toward(velocity.x, facing * rush_speed, 1200.0 * delta)
			if not _done and _in_front(44.0):
				_done = player.take_hit(rush_damage * _mul(), global_position.x, 230.0, false)
				if _done:
					_calm(0.9)
					return
			if wall_check.is_colliding():
				Game.sfx("slam", -2.0)
				velocity.x = -facing * 70.0
				_set_mode("reel")
			elif not _can_walk(float(facing)) or _t > 1.1:
				velocity.x = 0.0
				_calm(0.9)
		"reel":
			if _t >= reel_time:
				_calm(0.3)


func _mul() -> float:
	return power * (1.4 if elite else 1.0)


func _in_front(reach: float) -> bool:
	if not _player_alive():
		return false
	var to := player.global_position - global_position
	return to.x * facing > -8.0 * _size and to.x * facing < reach * _size and absf(to.y) < 44.0 * _size


## 扉で守っているか
func is_guarding() -> bool:
	return (_mode in ["", "ready", "rush"] or (_mode == "counter" and _t < HANDS_AT + 0.2)) and state != State.HURT and state != State.DEAD \
		and not (state == State.ATTACK and _t > _attack.hit_from) and state != State.RECOVER


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	if _mode == "reel":
		return super.take_hit(damage * reel_bonus, from_x, 0.0, 0.0)
	var front := (from_x - global_position.x) * facing > 0.0
	if not front or not is_guarding() or Game.magic_hit:
		return super.take_hit(damage, from_x, poise_damage, knockback)
	if poise_damage >= 2.5:
		# 強攻撃：扉がはじかれる
		var r := super.take_hit(damage * 0.5, from_x, 0.0, 0.0)
		if state != State.DEAD:
			Game.sfx("slam", -3.0)
			velocity.x = -facing * 90.0
			_set_mode("reel")
		return r
	Game.sfx("clang", -4.0)
	var hit := super.take_hit(damage * door_cut, from_x, 0.0, 0.0)
	if state != State.DEAD and _mode == "" and state != State.ATTACK:
		_set_mode("counter")
	return hit


func _tell() -> float:
	if state == State.SPECIAL:
		var left := -1.0
		if _mode == "counter":
			left = HANDS_AT - _t
		elif _mode == "ready":
			left = READY - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "counter" if state == State.SPECIAL else super._tell_red()
