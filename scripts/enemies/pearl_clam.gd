class_name PearlClam
extends Enemy
## 顔真珠の大貝：のみこんだ人の顔が、真珠にうかんでいる。
## ・遠くでは殻を少しあけて、真珠を光らせてさそう（lure）。近づくと、とびついて はさむ（snap。黄）
## ・はなれていると、真珠をはき出す（spit）。転がってくる真珠を斬ると 打ち返せる → 当たると気をうしなう（stun）
## ・殻がとじている間は ほとんど斬れない。はさんだあと・はいたあとは 開いたまま（gape）＝攻めどき
## 絵は tools/art/monsters/pearl_clam.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("顔真珠の大貝")
@export var pearl_damage := 14.0
@export var shell_cut := 0.15          ## 殻がとじているときに通るダメージ
@export var gape_time := 1.5
@export var stun_time := 2.6
@export var gape_bonus := 1.4
@export var stun_bonus := 1.8

const SPIT_AT := 0.5

var _mode := ""             # spit / gape / hop / stun
var _done := false
var _hits := 0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_hits = 0
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)
	sprite.play("shut")


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


## 歩かない。その場で待つ・はねて近づく・はく・はさむ
func _state_idle(delta: float) -> void:
	super._state_idle(delta)
	if state == State.IDLE:
		velocity.x = 0.0
		_play("lure")


func _state_chase(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	if _cooldown > 0.0 or not is_on_floor():
		_play("shut")
		return
	_set_facing(1 if to.x >= 0.0 else -1)
	if absf(to.y) > sight_height:
		_play("lure")
		return
	if dist <= attacks[0].use_range:
		_start_attack(attacks[0])
	elif dist < 210.0 * _size and (dist > 105.0 * _size or randf() < 0.4):
		_set_mode("spit")
		EnemyVoice.play(self, "attack", true)
	else:
		_set_mode("hop")


func _do_mode(delta: float) -> void:
	if _mode != "hop":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"spit":
			if not _done and _t >= SPIT_AT:
				_done = true
				Game.sfx("magic", -8.0)
				velocity.x = -facing * 50.0
				FacePearl.make(self, global_position + Vector2(facing * 24.0, -30.0) * _size, Vector2(facing * 165.0, -90.0), pearl_damage * power * (1.4 if elite else 1.0))
			if _t >= SPIT_AT + 0.25:
				_set_mode("gape")
		"gape":
			if _t >= gape_time or _hits >= 5:
				Game.sfx("clang", -8.0)
				_calm(0.9)
		"stun":
			if _t >= stun_time:
				Game.sfx("clang", -8.0)
				_calm(0.5)
		"hop":
			if not _done and _t >= 0.22:
				_done = true
				velocity.y = -170.0
				Game.sfx("jump", -10.0)
			if _done and not is_on_floor():
				velocity.x = facing * 120.0 if _can_walk(float(facing)) or velocity.y > 0.0 else 0.0
			if _t > 0.34 and is_on_floor():
				Game.sfx("land", -5.0)
				velocity.x = 0.0
				_calm(0.35)


func _state_recover(delta: float) -> void:
	super._state_recover(delta)
	if state == State.RECOVER and _mode == "":
		_set_mode("gape")


## 打ち返された真珠が当たった
func pearl_back(from_x: float) -> void:
	if state == State.DEAD:
		return
	super.take_hit(20.0, from_x, 0.0, 0.0)
	if state != State.DEAD:
		_set_mode("stun")
		EnemyVoice.play(self, "hurt", true)
		if _player_alive():
			player.shake(3.0)


func is_open() -> bool:
	return _mode in ["gape", "stun"] or (_mode == "spit" and _t > 0.25) or (state == State.ATTACK and _t < _attack.hit_from and _t > 0.15)


func take_hit(damage: float, from_x: float, _poise_damage := 1.0, _knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	if not is_open():
		Game.sfx("clang", -5.0)
		return super.take_hit(damage * (0.6 if Game.magic_hit else shell_cut), from_x, 0.0, 0.0)
	_hits += 1
	return super.take_hit(damage * (stun_bonus if _mode == "stun" else gape_bonus), from_x, 0.0, 0.0)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := SPIT_AT - _t if _mode == "spit" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
