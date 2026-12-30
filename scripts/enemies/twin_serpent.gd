class_name TwinSerpent
extends Enemy
## 双頭の輪へび：体の前と後ろに頭がある、神殿の番人。だから うしろへ回っても かみつかれる。
## ・前の頭（bite）と うしろの頭（back）が、それぞれ近い相手にかみつく。どちらも盾で受けられる
## ・おたがいの首をくわえて輪になり（curl）、車輪のように転がってくる（wheel。赤）。とびこえる
##   かべで1回はねかえり、2回めで目が回る（dizzy）＝攻めどき。転がっている間は斬れない
## 絵は tools/art/monsters/twin_serpent.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("双頭の輪へび")
@export var wheel_damage := 18.0
@export var wheel_speed := 205.0
@export var wheel_every := 6.0
@export var dizzy_time := 1.9
@export var dizzy_bonus := 1.5

const CURL := 0.65

var _mode := ""             # curl / wheel / dizzy
var _hit := false
var _bounces := 0
var _wheel_wait := 2.5


func _physics_process(delta: float) -> void:
	_wheel_wait = maxf(0.0, _wheel_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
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
	var dir := 1 if to.x >= 0.0 else -1
	if _cooldown == 0.0 and is_on_floor() and absf(to.y) < sight_height:
		if dist < attacks[0].use_range:
			# ふりむかずに、近いほうの頭で かみつく
			_start_attack(attacks[0] if dir == facing else attacks[1])
			return
		if _wheel_wait == 0.0 and dist < 210.0 * _size:
			_set_facing(dir)
			_set_mode("curl")
			EnemyVoice.play(self, "alert", true)
			return
	if dist > 60.0 * _size:
		_set_facing(dir)
	if dist > 60.0 * _size and _can_walk(float(dir)):
		velocity.x = move_toward(velocity.x, dir * move_speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _do_mode(delta: float) -> void:
	match _mode:
		"curl":
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			if _t >= CURL:
				_bounces = 0
				_set_mode("wheel")
				Game.sfx("swing_heavy", -3.0)
		"wheel":
			_wheel_wait = wheel_every * randf_range(0.9, 1.3)
			velocity.x = move_toward(velocity.x, facing * wheel_speed, 900.0 * delta)
			if not _hit and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < 34.0 * _size and to.y > -40.0 * _size and to.y < 20.0 * _size:
					_hit = player.take_hit(wheel_damage * power * (1.4 if elite else 1.0), global_position.x, 210.0, true)
			if wall_check.is_colliding() or not _can_walk(float(facing)):
				Game.sfx("slam", -5.0)
				_bounces += 1
				_set_facing(-facing)
				velocity.x = facing * 90.0
				if _bounces >= 2:
					_set_mode("dizzy")
					return
				_hit = false
			if _t > 1.9 and is_on_floor():
				_set_mode("dizzy")
		"dizzy":
			velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)
			if _t >= dizzy_time:
				_calm(0.5)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _mode == "wheel" and state == State.SPECIAL:
		if Game.magic_hit:
			return super.take_hit(damage, from_x, 0.0, 0.0)
		Game.sfx("clang", -6.0)
		return false
	if _mode == "dizzy":
		return super.take_hit(damage * dizzy_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, 0.0 if _mode == "curl" else poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := CURL - _t if _mode == "curl" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return true if state == State.SPECIAL else super._tell_red()
