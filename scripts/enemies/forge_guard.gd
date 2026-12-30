class_name CrucibleGuard
extends Enemy
## るつぼ頭の番人：鋳鉄の大きな人形。頭のるつぼに、とけた鉄が入っている。左手は くさりでつながった金とこ。
## ・こぶし（punch）は防御できる。金とこ（anvil。赤）は遠くまで とどく
## ・頭をかたむけて、とけた鉄をこぼす（pour）。床が しばらく燃える
## ・こぼしたあとは 頭が空（_1）になり、軽くて速い。そのかわり やわらかくなる。しばらくすると また鉄がたまる
## ・頭が空のときか、体勢をくずすと ひざをつく（kneel）＝大きなすき
## 絵は tools/art/monsters/crucible_guard.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("るつぼ頭の番人")
@export var pour_every := 6.0
@export var empty_time := 8.0
@export var empty_speed := 2.1          ## 空のときの 速さの倍率
@export var full_guard := 0.7           ## 鉄が入っている間に受けるダメージの倍率
@export var empty_guard := 1.2
@export var fire_damage := 8.0
@export var kneel_time := 2.0
@export var open_bonus := 1.4

const POUR_AT := 0.5

var _mode := ""             # pour / kneel
var _empty := 0.0
var _wait := 2.0
var _done := 0
var _speed := 0.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	_speed = move_speed


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _empty > 0.0:
		_empty -= delta
		if _empty <= 0.0:
			_empty = 0.0
			_wait = pour_every
			_flash = 0.7
			Game.sfx("bonfire", -8.0)
	move_speed = _speed * (empty_speed if _empty > 0.0 else 1.0)
	super._physics_process(delta)
	_sync_look()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_1" if _empty > 0.0 else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


func _set_mode(m: String) -> void:
	_mode = m
	_done = 0
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			_do_mode()
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor() and _empty <= 0.0 and _wait == 0.0 and _cooldown == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) < 96.0 * _size and absf(to.y) < 60.0 * _size:
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("pour")
			EnemyVoice.play(self, "attack", true)
			return
	super._state_chase(delta)


func _do_mode() -> void:
	match _mode:
		"pour":
			# 足もとから先へ、とけた鉄が流れて広がる
			if _done < 4 and _t >= POUR_AT + _done * 0.14:
				var x: float = facing * (54.0 + [0.0, 26.0, -22.0, 52.0][_done]) * _size
				FirePatch.make(get_parent(), global_position + Vector2(x, 0), fire_damage * power * (1.4 if elite else 1.0), {"width": 15.0, "life": 3.6, "warn": 0.1})
				if _done == 0:
					Game.sfx("splash", -2.0)
					_check_pour()
				_done += 1
			if _t >= 1.12:
				_empty = empty_time
				_calm(0.4)
		"kneel":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.3)


func _check_pour() -> void:
	if not _player_alive():
		return
	var to := player.global_position - global_position
	if to.x * facing > 30.0 * _size and to.x * facing < 78.0 * _size and absf(to.y) < 70.0 * _size:
		player.take_hit(fire_damage * 2.0 * power, global_position.x, 120.0, true)


func _state_attack(delta: float) -> void:
	var a := _attack
	super._state_attack(delta)
	if a.anim == "anvil" and _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", -2.0)
		if _player_alive() and absf(player.global_position.x - global_position.x) < 180.0 * _size:
			player.shake(3.0)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "kneel":
		damage *= open_bonus
	elif _empty > 0.0:
		damage *= empty_guard
	else:
		damage *= full_guard
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode == "kneel" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, _knockback: float) -> void:
	velocity.x = dir * 40.0
	# 頭の鉄が こぼれて、空になる
	if _empty <= 0.0:
		_empty = empty_time
		for i in 3:
			FirePatch.make(get_parent(), global_position + Vector2(-dir * 6.0, -60), fire_damage, {"width": 9.0, "life": 1.3, "vel": Vector2((i - 1) * 90.0, -130.0)})
	_set_mode("kneel")
	Game.sfx("clang", 0.0)


func _tell() -> float:
	if state == State.SPECIAL:
		return 0.35 + 0.4 * _t / POUR_AT if _mode == "pour" and _t < POUR_AT else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "pour" if state == State.SPECIAL else super._tell_red()
