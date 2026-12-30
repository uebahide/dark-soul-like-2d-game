class_name RingGuard
extends Enemy
## 年輪の盾の番兵（森の守り手）：木に のまれた大男の兵。切り株の盾の目で にらんでいる。
## ・斧をふりおろす（chop。黄）。外しても当たっても、斧が地面にささって ぬけない（stuck）＝攻めどき
## ・近づくと 盾でおす（bash。黄）
## ・前からの攻撃は 盾で ほとんど止まる。でも盾を4回たたくと われる（snap）。強い攻撃は2回分
##   われたあとは 怒って、両手で斧をもつ。速くなり、ふりまわす（spin。赤）
## 絵は tools/art/monsters/ring_guard.py（b のついた動きが 盾なし）、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("年輪の盾の番兵")
@export var spin_damage := 13.0
@export var shield_need := 4
@export var shield_cut := 0.1
@export var stuck_time := 1.25
@export var snap_time := 1.7
@export var open_bonus := 1.35
@export var spin_every := 4.5

const SPIN_AT := 0.5

var _mode := ""             # stuck / snap / spin
var shield_on := true
var _cracks := 0
var _spin_wait := 1.0
var _hits := 0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_spin_wait = maxf(0.0, _spin_wait - delta)
	super._physics_process(delta)
	# 盾がなくなったら、b のついた絵にする
	if not shield_on:
		var want := str(sprite.animation) + "b"
		if sprite.sprite_frames.has_animation(want):
			var f := sprite.frame
			var p := sprite.frame_progress
			sprite.play(want)
			sprite.set_frame_and_progress(f, p)


func _play(anim: String) -> void:
	super._play(anim if shield_on or not sprite.sprite_frames.has_animation(anim + "b") else anim + "b")


func _set_mode(m: String) -> void:
	_mode = m
	_hits = 0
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
	if _player_alive() and is_on_floor() and not _too_far() and _cooldown == 0.0:
		var to := player.global_position - global_position
		var dist := absf(to.x)
		if absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			if not shield_on and _spin_wait == 0.0 and dist < 88.0 * _size:
				_spin_wait = spin_every * randf_range(0.9, 1.3)
				_set_mode("spin")
				EnemyVoice.play(self, "attack", true)
				return
			if shield_on and dist < 46.0 * _size and randf() < 0.6:
				_start_attack(attacks[1])
				return
			if dist <= attacks[0].use_range * _size / look:
				_start_attack(attacks[0])
				return
			_cooldown = 0.05
	super._state_chase(delta)


func _state_recover(delta: float) -> void:
	super._state_recover(delta)
	if state == State.RECOVER and _mode == "" and _attack != null and _attack.anim == "chop":
		_attack = null
		_set_mode("stuck")
		Game.sfx("slam", -6.0)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"stuck":
			visuals.position.x = sin(_t * 24.0) * 1.0 if _t > 0.4 else 0.0
			if _t >= stuck_time * (1.0 if shield_on else 0.75):
				visuals.position.x = 0.0
				_calm(0.5 if shield_on else 0.25)
		"snap":
			if _t >= snap_time:
				EnemyVoice.play(self, "alert", true)
				_calm(0.2)
		"spin":
			# ぐるぐる回りながら 近づく（2回当たる）
			if _t < SPIN_AT:
				sprite.pause()
				sprite.frame = 0 if _t < 0.2 else 1
			elif _t < SPIN_AT + 1.0:
				sprite.frame = 2 + int((_t - SPIN_AT) * 14.0) % 3
				velocity.x = facing * 92.0 if _can_walk(float(facing)) else 0.0
				var turn := int((_t - SPIN_AT) / 0.5)
				if fmod(_t - SPIN_AT, 0.25) < delta:
					Game.sfx("swing_heavy", -9.0)
				if _hits <= turn and _player_alive():
					var to := player.global_position - global_position
					if absf(to.x) < 74.0 * _size and to.y > -52.0 * _size and to.y < 24.0 * _size:
						if player.take_hit(spin_damage * power * (1.4 if elite else 1.0), global_position.x, 200.0, true):
							_hits = turn + 1
			else:
				sprite.frame = 5
				_set_mode("stuck")
				_t = 0.1


func is_open() -> bool:
	return state == State.SPECIAL and _mode in ["stuck", "snap"]


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	if is_open():
		return super.take_hit(damage * open_bonus, from_x, 0.0, 0.0)
	var front := (from_x - global_position.x) * facing > 0.0
	if shield_on and front:
		Game.sfx("clang", -4.0)
		_cracks += 2 if poise_damage >= 2.5 else 1
		var r := super.take_hit(damage * (0.6 if Game.magic_hit else shield_cut), from_x, 0.0, 0.0)
		if _cracks >= shield_need and state != State.DEAD:
			shield_on = false
			_set_mode("snap")
			Game.sfx("slam", -1.0)
			_steady = 0.0
			EnemyVoice.play(self, "hurt", true)
			if _player_alive():
				player.shake(4.0)
		return r
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := SPIN_AT - _t if _mode == "spin" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "spin" if state == State.SPECIAL else super._tell_red()
