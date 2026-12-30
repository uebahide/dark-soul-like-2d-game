class_name RockCrab
extends Enemy
## 舟を背おう岩がに：難破した船の へさきを殻にしている。
## ・浜の船の残がいに化けて待つ（hidden）。近づくか斬ると、砂から立ち上がる（rise）
## ・正面は大ばさみで守る（guard）。強攻撃か、後ろからなら効く。向きを変えるのが遅いので、回りこめる
## ・はさむ（snap）・たたきつける（slam。赤）→ はさみが砂に ささって抜けない（stuck）＝攻めどき
## ・泡をはく（foam。foam_bubble.gd）・はさみをかまえて走ってくる（brace → rush）
## 絵は tools/art/monsters/rock_crab.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("岩がに")
@export var starts_hidden := true
@export var wake_range := 70.0
@export var turn_time := 0.5            ## 向きを変えるのにかかる秒数
@export var stuck_time := 1.5
@export var open_bonus := 1.5           ## はさみがささっている間に受けるダメージの倍率
@export var claw_guard := 0.85          ## 正面からの弱い攻撃を防ぐ割合
@export var rush_speed := 185.0
@export var rush_damage := 18.0
@export var foam_damage := 7.0

const FOAM_AT := 0.45
const BRACE_TIME := 0.55

var _mode := ""             # hidden / rise / stuck / foam / brace / rush / guard
var _set_up := false
var _done := false
var _turn := 0.0
var _foam_wait := 2.0
var _rush_wait := 3.0
var _speed := 1.0


func _physics_process(delta: float) -> void:
	_foam_wait = maxf(0.0, _foam_wait - delta)
	_rush_wait = maxf(0.0, _rush_wait - delta)
	super._physics_process(delta)
	if not _set_up:
		_set_up = true
		if starts_hidden and state != State.DEAD:
			_set_mode("hidden")


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	visuals.position.x = 0.0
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
	var side := 1 if to.x >= 0.0 else -1
	if side != facing and dist > 4.0 * _size:
		# ゆっくり向きを変える
		_turn += delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("walk")
		if _turn >= turn_time:
			_turn = 0.0
			_set_facing(side)
		return
	_turn = 0.0
	if dist > 44.0 * _size and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed * _speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or absf(to.y) > sight_height:
		return
	if dist > 80.0 * _size and dist < 200.0 * _size:
		if _rush_wait == 0.0:
			_rush_wait = randf_range(5.0, 7.5)
			_set_mode("brace")
			EnemyVoice.play(self, "attack")
			return
		if _foam_wait == 0.0:
			_foam_wait = randf_range(4.5, 6.5)
			_set_mode("foam")
			return
	var a := _pick_attack(dist)
	if a != null:
		_start_attack(a)


func _do_mode(delta: float) -> void:
	if _mode != "rush":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"hidden":
			if _player_alive():
				var to := player.global_position - global_position
				# 近づく前に、ときどき泣き声のように ふるえる
				visuals.position.x = sin(_t * 50.0) * 0.6 if absf(to.x) < 130.0 * _size and fmod(_t, 1.7) < 0.18 else 0.0
				if absf(to.x) < wake_range and absf(to.y) < 48.0 * _size:
					_wake()
		"rise":
			if _t >= 0.6:
				_calm(0.1)
		"guard":
			if _t >= 0.22:
				_calm(minf(_cooldown, 0.2))
		"stuck":
			visuals.position.x = sin(_t * 45.0) * 0.8 if fmod(_t, 0.5) > 0.3 else 0.0
			if _t >= stuck_time:
				_calm(0.35)
		"foam":
			if not _done and _t >= FOAM_AT:
				_done = true
				Game.sfx("magic", -14.0)
				for i in (5 if elite else 4):
					var from := global_position + Vector2(facing * 30.0, -16.0) * _size
					FoamBubble.make(get_parent(), from, Vector2(facing * (70.0 + i * 34.0), -70.0 + i * 26.0), foam_damage * power * (1.4 if elite else 1.0), 5.0 + (i * 3) % 4)
			if _t >= 0.9:
				_calm(0.4)
		"brace":
			visuals.position.x = sin(_t * 55.0) * 0.7
			if _t >= BRACE_TIME:
				visuals.position.x = 0.0
				_set_mode("rush")
				Game.sfx("swing_heavy", -6.0)
		"rush":
			velocity.x = move_toward(velocity.x, facing * rush_speed, 1400.0 * delta)
			if not _done and _player_alive():
				var to := player.global_position - global_position
				if to.x * facing > -10.0 * _size and to.x * facing < 50.0 * _size and absf(to.y) < 44.0 * _size:
					if player.take_hit(rush_damage * power * (1.4 if elite else 1.0), global_position.x, 230.0, false):
						_done = true
						_t = maxf(_t, 0.75)
			if _t >= 1.0 or not _can_walk(float(facing)):
				if wall_check.is_colliding():
					Game.sfx("slam", -8.0)
				# 止まれずに つんのめる
				velocity.x *= 0.4
				_set_mode("stuck")
				_t = stuck_time * 0.45


func _wake() -> void:
	visuals.position.x = 0.0
	_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("rise")
	Game.sfx("land", -4.0)
	EnemyVoice.play(self, "alert", true)


func _state_attack(delta: float) -> void:
	if _attack.anim == "slam" and _t >= _attack.hit_to + 0.05:
		Game.sfx("slam", -6.0)
		_set_mode("stuck")
		return
	super._state_attack(delta)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL:
		match _mode:
			"hidden", "rise":
				damage *= 0.5
				if _mode == "hidden" and _player_alive():
					_wake()
				return super.take_hit(damage, from_x, 0.0, 0.0)
			"stuck":
				return super.take_hit(damage * open_bonus, from_x, poise_damage, knockback)
	var front := (from_x - global_position.x) * facing > 0.0
	if front and poise_damage < 2.5 and not Game.magic_hit and (state in [State.IDLE, State.CHASE, State.RECOVER] or _mode in ["guard", "brace", "rush"]):
		# 大ばさみで受ける
		Game.sfx("clang", -4.0)
		if _mode in ["", "guard"]:
			var wait := _cooldown
			_set_mode("guard")
			_cooldown = minf(wait, 0.3)
		return super.take_hit(damage * (1.0 - claw_guard), from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _on_stagger(dir: float, knockback: float) -> void:
	visuals.position.x = 0.0
	super._on_stagger(dir, knockback * 0.4)


func _tell() -> float:
	if state == State.SPECIAL:
		var at: float = {"foam": FOAM_AT, "brace": BRACE_TIME}.get(_mode, -1.0)
		var left := at - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
