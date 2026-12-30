class_name CoffinBeetle
extends Enemy
## 棺を背おう虫：背中のからが ひつぎになった、大きなかぶと虫。正面からの剣は はじく（重い攻撃なら通る）。
## ・近いと、角で つきあげる（toss。黄）
## ・うしろに回ると、ひつぎがひらいて 死人がつかみかかる（back。黄）。ずっと後ろにいるのも あぶない
## ・地面をかいて（scrape）つっこんでくる（rush。赤）。とびこえる。かべに当たると ひっくり返る（flip）＝攻めどき
##   かいている間に 重い攻撃を当てても ひっくり返る
## 絵は tools/art/monsters/coffin_beetle.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("棺を背おう虫")
@export var rush_damage := 17.0
@export var rush_speed := 245.0
@export var rush_every := 5.0
@export var back_damage := 14.0
@export var flip_time := 2.3
@export var flip_bonus := 1.6

const SCRAPE := 0.7
const BACK_AT := 0.43

var _mode := ""             # scrape / rush / back / flip
var _hit := false
var _rush_wait := 2.0
var _behind := 0.0
var _guard := 0.0


func _ready() -> void:
	super._ready()
	_guard = front_guard


func _physics_process(delta: float) -> void:
	_rush_wait = maxf(0.0, _rush_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
	front_guard = 0.0 if m == "flip" else _guard
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	front_guard = _guard
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		front_guard = _guard
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var dir := 1 if to.x >= 0.0 else -1
	var ready_ := _cooldown == 0.0 and is_on_floor() and absf(to.y) < sight_height
	if dir != facing and dist > 6.0 * _size:
		# ふりむくのは おそい
		_behind += delta
		if ready_ and dist < 78.0 * _size:
			_behind = 0.0
			_set_mode("back")
			EnemyVoice.play(self, "attack")
			return
		if _behind > 0.8:
			_behind = 0.0
			_set_facing(dir)
	else:
		_behind = 0.0
		if ready_ and dist < attacks[0].use_range:
			_start_attack(attacks[0])
			return
		if ready_ and _rush_wait == 0.0 and dist < 230.0 * _size:
			_set_mode("scrape")
			EnemyVoice.play(self, "alert", true)
			return
	if dir == facing and dist > 58.0 * _size and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _do_mode(delta: float) -> void:
	var to := player.global_position - global_position if player != null else Vector2(999, 0)
	var mul := power * (1.4 if elite else 1.0)
	if _mode != "rush":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"scrape":
			if _t >= SCRAPE:
				_set_mode("rush")
				Game.sfx("swing_heavy", -5.0)
		"rush":
			_rush_wait = rush_every * randf_range(0.9, 1.3)
			velocity.x = move_toward(velocity.x, facing * rush_speed, 1300.0 * delta)
			if not _hit and _player_alive():
				var x := to.x * facing
				if x > -40.0 * _size and x < 84.0 * _size and to.y > -46.0 * _size and to.y < 20.0 * _size:
					_hit = player.take_hit(rush_damage * mul, global_position.x, 230.0, true)
			if wall_check.is_colliding() or is_on_wall():
				Game.sfx("slam", -3.0)
				velocity = Vector2(-facing * 70.0, -120.0)
				_set_mode("flip")
				if _player_alive() and absf(to.x) < 200.0 * _size:
					player.shake(4.0)
			elif not _can_walk(float(facing)) or _t > 1.15:
				velocity.x *= 0.4
				_calm(0.7)
		"back":
			if _t >= BACK_AT and _t < BACK_AT + 0.16 and not _hit and _player_alive():
				if _t - delta < BACK_AT:
					Game.sfx("swing", -5.0)
				var x := -to.x * facing
				if x > 0.0 and x < 104.0 * _size and to.y > -70.0 * _size and to.y < 20.0 * _size:
					_hit = player.take_hit(back_damage * mul, global_position.x, 150.0, false)
			if _t >= 0.95:
				_calm(attack_cooldown)
		"flip":
			if _t >= flip_time:
				velocity.y = -130.0
				_calm(0.6)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	if was == "flip":
		return super.take_hit(damage * flip_bonus, from_x, 0.0, 0.0)
	var ok := super.take_hit(damage, from_x, 0.0 if was != "" else poise_damage, knockback)
	if ok and was == "scrape" and poise_damage >= 2.5 and state != State.DEAD:
		Game.sfx("slam", -5.0)
		velocity = Vector2(-facing * 60.0, -140.0)
		_set_mode("flip")
	return ok


func _tell() -> float:
	if state == State.SPECIAL:
		var left := -1.0
		if _mode == "scrape":
			left = SCRAPE - _t
		elif _mode == "back":
			left = BACK_AT - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "scrape" if state == State.SPECIAL else super._tell_red()
