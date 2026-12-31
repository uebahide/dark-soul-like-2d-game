class_name BrambleWarden
extends Enemy
## いばら磔の番人：いばらに しばりつけられて死んだ騎士を、いばらが はこんでいる。
## ・長い いばらのむち（whip。黄）。遠くまでとどく
## ・足を地面にさして（root）、主人公の足もとから とげを出す（赤）
## ・近づくと いばらのかごに とじこもる（close）。この間に剣で斬ると、かごがはじけて とげがささる（burst）
##   待っていれば、かごがしおれて 攻めどき（wilt）。魔法なら かごの上からでも安全
## 絵は tools/art/monsters/bramble_warden.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("いばら磔の番人")
@export var root_damage := 14.0
@export var burst_damage := 17.0
@export var root_every := 5.5
@export var close_every := 4.5
@export var close_time := 1.25
@export var wilt_time := 1.4
@export var wilt_bonus := 1.4

const THORN := Color(0.42, 0.5, 0.28)

var _mode := ""             # root / close / burst / wilt
var _hit := false
var _root_wait := 2.0
var _close_wait := 0.5


func _physics_process(delta: float) -> void:
	_root_wait = maxf(0.0, _root_wait - delta)
	_close_wait = maxf(0.0, _close_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
	_enter(State.SPECIAL)
	sprite.play("hurt" if m == "wilt" else m)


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
	if _player_alive() and _cooldown == 0.0 and is_on_floor() and not _too_far():
		var to := player.global_position - global_position
		if absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			if absf(to.x) < 72.0 * _size and _close_wait == 0.0:
				_close_wait = close_every * randf_range(0.9, 1.3)
				_set_mode("close")
				return
			if _root_wait == 0.0 and absf(to.x) > 60.0 * _size and absf(to.x) < 220.0 * _size:
				_root_wait = root_every * randf_range(0.9, 1.3)
				_set_mode("root")
				EnemyVoice.play(self, "attack", true)
				return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"root":
			if _t >= 0.3 and not _hit and _player_alive():
				_hit = true
				Game.sfx("slam", -12.0)
				for i in 4:
					# 足もと → にげる先、の順に出る
					var x := player.global_position.x + (i - 1) * 32.0 * signf(player.global_position.x - global_position.x)
					BossHazard.make(get_parent(), _floor_at(x), "spike", root_damage * power, THORN, {"delay": absf(i - 1) * 0.16, "warn": 0.6, "height": 46.0})
			if _t >= 1.0:
				_calm(attack_cooldown)
		"close":
			if _t >= close_time:
				_set_mode("wilt")
		"burst":
			if _t >= 0.06 and _t < 0.24 and not _hit and _player_alive():
				var to := player.global_position + Vector2(0, -16) - (global_position + Vector2(0, -60.0 * _size))
				if absf(to.x) < 86.0 * _size and absf(to.y) < 90.0 * _size:
					_hit = player.take_hit(burst_damage * power * (1.4 if elite else 1.0), global_position.x, 220.0, true)
			if _t >= 0.7:
				_calm(attack_cooldown)
		"wilt":
			if _t >= wilt_time:
				_calm(0.2)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	if was == "close" and _t > 0.12 and not Game.magic_hit and state != State.DEAD:
		Game.sfx("clang", -3.0)
		_set_mode("burst")
		Game.sfx("swing_heavy", -1.0)
		call_out("とじた いばら", "斬らずに待つ。しおれたら 攻めどき", Color(1.0, 0.75, 0.75))
		return false
	if was == "wilt":
		return super.take_hit(damage * wilt_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, 0.0 if was != "" else poise_damage, knockback)


## とじた いばらのかご
func _body_danger() -> float:
	return burst_damage * 0.4 if state == State.SPECIAL and _mode == "close" and _t > 0.12 else 0.0
