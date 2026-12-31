class_name PufferGuard
extends Enemy
## 針ふぐの銛兵：人の歯がならんだ ふぐの兵。
## ・さんごの銛で つく（thrust）
## ・つづけて斬られると、いっきにふくらんで針を立てる（puff。赤）。はなれてよける。ふくらんでいる間（hold）に斬ると、針がささる
## ・はなれていると、針の玉になって はねながら転がってくる（ball）
## ・ふくらんだあとは空気がぬけて後ろへ飛び（leak）、ひっくり返って ぜえぜえ言う（tired）＝攻めどき
## 絵は tools/art/monsters/puffer_guard.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("針ふぐの銛兵")
@export var burst_damage := 17.0
@export var ball_damage := 16.0
@export var prick_damage := 6.0         ## ふくらんでいる間に斬った人が受けるダメージ
@export var burst_radius := 50.0
@export var ball_every := 7.0
@export var tired_time := 1.8
@export var tired_bonus := 1.5

const PUFF_AT := 0.5

var _mode := ""             # puff / hold / ball / leak / tired
var _angry := 0
var _angry_t := 0.0
var _ball_wait := 2.5
var _roll := false          # ふくらんだあと、転がるか
var _done := false
var _prick := 0.0


func _physics_process(delta: float) -> void:
	_angry_t = maxf(0.0, _angry_t - delta)
	_ball_wait = maxf(0.0, _ball_wait - delta)
	_prick = maxf(0.0, _prick - delta)
	if _angry_t == 0.0:
		_angry = 0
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
	if _player_alive() and is_on_floor() and _cooldown == 0.0 and _ball_wait == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) > 80.0 * _size and absf(to.x) < 190.0 * _size and absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			_roll = true
			_set_mode("puff")
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	if _mode in ["puff", "hold", "tired"]:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"puff":
			if not _done and _t >= PUFF_AT:
				_done = true
				Game.sfx("slam", -6.0)
				EnemyVoice.play(self, "attack", true)
				if _player_alive() and _near(burst_radius):
					player.take_hit(burst_damage * power * (1.4 if elite else 1.0), global_position.x, 230.0, true)
			if _t >= PUFF_AT + 0.25:
				_ball_wait = ball_every * randf_range(0.8, 1.2)
				_set_mode("ball" if _roll else "hold")
				if _roll and _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
		"hold":
			if _t >= 0.8:
				_leak()
		"ball":
			velocity.x = move_toward(velocity.x, facing * 165.0, 700.0 * delta)
			if is_on_floor():
				if _t > 0.1:
					Game.sfx("land", -10.0)
				velocity.y = -165.0
			if _wall_ahead():
				_set_facing(-facing)
				velocity.x = facing * 120.0
			elif is_on_floor() and not _floor_next():
				velocity = Vector2.ZERO
				_leak()
				return
			if not _done and _player_alive() and _near(36.0):
				if player.take_hit(ball_damage * power * (1.4 if elite else 1.0), global_position.x, 190.0, false):
					_done = true
					_t = maxf(_t, 1.3)
			if _t >= 1.7 and is_on_floor():
				_leak()
		"leak":
			# 空気がぬけて、ふらふら後ろへ飛ぶ
			velocity.x = -facing * 120.0 if _can_walk(-float(facing)) else 0.0
			visuals.rotation = sin(_t * 30.0) * 0.25
			if _t >= 0.42 and is_on_floor():
				visuals.rotation = 0.0
				_set_mode("tired")
				Game.sfx("land", -6.0)
		"tired":
			if _t >= tired_time:
				_calm(0.2)


func _near(r: float) -> bool:
	var to := player.global_position + Vector2(0, -20) - (global_position + Vector2(0, -36.0 * _size))
	return Vector2(to.x, to.y * 0.7).length() < (r + 6.0) * _size


func _leak() -> void:
	_set_mode("leak")
	velocity.y = -120.0
	Game.sfx("jump", -6.0)
	EnemyVoice.play(self, "hurt", true)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL:
		if _mode in ["hold", "ball"] or (_mode == "puff" and _t > PUFF_AT):
			if Game.magic_hit:
				return super.take_hit(damage, from_x, 0.0, 0.0)
			Game.sfx("clang", -6.0)
			if _prick == 0.0 and _player_alive() and player.state == Player.State.ATTACK and _near(70.0):
				_prick = 0.5
				player.take_hit(prick_damage * power, global_position.x, 120.0, true)
			return super.take_hit(damage * 0.15, from_x, 0.0, 0.0)
		if _mode == "tired":
			return super.take_hit(damage * tired_bonus, from_x, 0.0, 0.0)
		return super.take_hit(damage, from_x, 0.0, 0.0)
	_angry += 1
	_angry_t = 1.6
	var r := super.take_hit(damage, from_x, poise_damage, knockback)
	if state != State.DEAD and _angry >= 3 and is_on_floor():
		_angry = 0
		_roll = false
		_set_mode("puff")
	return r


func _tell() -> float:
	if state == State.SPECIAL:
		var left := PUFF_AT - _t if _mode == "puff" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.4) if left > 0.0 and left < 0.4 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return true if state == State.SPECIAL else super._tell_red()


func _finish_death(dir: float) -> void:
	visuals.rotation = 0.0
	super._finish_death(dir)


## 針を立てて ふくらんでいる体
func _body_danger() -> float:
	return prick_damage if state == State.SPECIAL and _mode == "hold" else 0.0
