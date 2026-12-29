class_name CinderBat
extends Enemy
## 火の粉コウモリ：燃えのこった骨と炭でできたコウモリ。
## ・頭の上に来て、体をふるわせると（shake）、火の粉が落ちて床が燃える
## ・急降下（swoop）して かみつく
## ・たおすと 火だるまになって、主人公のほうへ落ちてきて はじける（fall）。はなれるか、落ちる前に もう一度斬る
## 絵は tools/art/monsters/cinder_bat.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("火の粉コウモリ")
@export var ember_damage := 7.0
@export var burst_damage := 15.0
@export var shake_every := 5.0

var _mode := ""             # shake / fall
var _wait := 2.0
var _made := 0
var _burning := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	_wait = randf_range(1.0, 3.0)


func _set_mode(m: String) -> void:
	_mode = m
	_made = 0
	_enter(State.SPECIAL)
	sprite.play(m)


func _ai(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and _wait == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) < 46.0 and to.y > 24.0 and to.y < 110.0:
			_wait = shake_every
			_set_mode("shake")
			EnemyVoice.play(self, "attack", true)
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	match _mode:
		"shake":
			# 主人公の頭の上へ寄りながら、火の粉を3つ落とす
			var want := Vector2.ZERO
			if _player_alive():
				want = Vector2(clampf((player.global_position.x - global_position.x) * 2.5, -70.0, 70.0), clampf((player.global_position.y - 78.0 - global_position.y) * 2.0, -50.0, 50.0))
			velocity = velocity.move_toward(want, 400.0 * delta)
			if _made < 3 and _t >= 0.5 + _made * 0.35:
				_made += 1
				FirePatch.make(get_parent(), global_position + Vector2(0, 14), ember_damage * power, {"width": 12.0, "life": 1.5, "vel": Vector2((_made - 2) * 34.0, 20.0)})
				Game.sfx("bonfire", -13.0)
			if _t >= 1.6:
				_mode = ""
				_cooldown = 0.6
				_enter(State.CHASE)
		"fall":
			var go := 0.0
			if _player_alive():
				go = clampf((player.global_position.x - global_position.x) * 2.0, -75.0, 75.0)
			velocity = velocity.move_toward(Vector2(go, 210.0), 420.0 * delta)
			if (_t > 0.15 and test_move(global_transform, Vector2(0, 6))) or _t > 2.2:
				_mode = ""
				BossHazard.make(get_parent(), global_position + Vector2(0, 2), "burst", burst_damage * power * (1.4 if elite else 1.0), Color(1.0, 0.5, 0.15), {"radius": 34.0, "warn": 0.28, "life": 0.2})
				_finish_death(1.0)


func _die(dir: float) -> void:
	if _burning:
		_mode = ""
		_finish_death(dir)      # 落ちる前に もう一度斬られた：はじけない
		return
	_burning = true
	velocity = Vector2(dir * 60.0, -70.0)
	_set_mode("fall")
	EnemyVoice.play(self, "death", true)


func _can_flinch(poise_damage: float) -> bool:
	return false if _burning else super._can_flinch(poise_damage)


func _tell() -> float:
	if state == State.SPECIAL:
		return 0.35 + 0.3 * absf(sin(_t * 20.0)) if _mode == "fall" or _t < 0.5 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "fall" if state == State.SPECIAL else super._tell_red()
