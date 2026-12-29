class_name MoltenOnes
extends Enemy
## 溶けた者：溶鉱炉に落ちた人々が、とけた鉄とまざって1つになったもの。
## ・遠いと、床に ひらたく広がって流れてくる（sink）。その間は ほとんど斬れない。止まって ふくらんだら 上から おおいかぶさる（wave。赤）
## ・おおいかぶさったあとは、冷えて黒い岩になる（cold）。弱い攻撃は はじくが、強攻撃なら ひび割れて大ダメージ（crack）
## 絵は tools/art/monsters/molten_ones.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("溶けた者")
@export var flow_speed := 105.0
@export var flow_time := 1.7
@export var cold_time := 2.1
@export var crack_time := 1.5
@export var crack_bonus := 2.2          ## 岩になったとき、強攻撃のダメージの倍率
@export var fire_damage := 7.0

var _mode := ""             # sink / cold / crack
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _set_mode(m: String) -> void:
	_mode = m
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
	if _player_alive() and is_on_floor() and _cooldown == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) > 62.0 * _size and absf(to.x) < 190.0 and absf(to.y) < 50.0:
			_set_facing(1 if to.x >= 0.0 else -1)
			if _can_walk(float(facing)):
				_set_mode("sink")
				Game.sfx("splash", -8.0)
				return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	match _mode:
		"sink":
			var go := 0.0
			if _t > 0.3 and _player_alive():
				var to := player.global_position.x - global_position.x
				if absf(to) > 12.0:
					_set_facing(1 if to >= 0.0 else -1)
				if _can_walk(float(facing)):
					go = facing * flow_speed
				if absf(to) < 40.0 * _size or _t >= flow_time or go == 0.0:
					velocity.x = 0.0
					_mode = ""
					_start_attack(attacks[0])
					return
			velocity.x = move_toward(velocity.x, go, 500.0 * delta)
			if _t > flow_time + 0.5:
				_calm(0.3)
		"cold":
			velocity.x = 0.0
			if _t >= cold_time:
				_calm(0.4)
		"crack":
			velocity.x = 0.0
			if _t >= crack_time:
				_steady = steady_time
				_calm(0.5)


func _state_attack(delta: float) -> void:
	var a := _attack
	super._state_attack(delta)
	if _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", -7.0)
		FirePatch.make(get_parent(), global_position + Vector2(facing * 40.0 * _size, 0), fire_damage, {"width": 20.0, "life": 1.3})
	if state == State.RECOVER:
		_set_mode("cold")
		Game.sfx("clang", -14.0)
		if not _hinted:
			_hinted = true
			Game.banner.emit("冷えて 岩になった", "強攻撃で たたきわる", Color(1.0, 0.75, 0.5))


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL:
		match _mode:
			"sink":
				damage *= 0.3
				poise_damage = 0.0
			"cold":
				if poise_damage >= 2.5 or Game.magic_hit:
					var hit := super.take_hit(damage * crack_bonus, from_x, 0.0, 0.0)
					if state != State.DEAD:
						_set_mode("crack")
						Game.sfx("slam", -3.0)
						Game.hitstop(0.06)
					return hit
				Game.sfx("clang", -5.0)
				damage *= 0.25
				poise_damage = 0.0
			"crack":
				damage *= 1.4
				poise_damage = 0.0
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


func _tell_red() -> bool:
	return state == State.ATTACK and super._tell_red()
