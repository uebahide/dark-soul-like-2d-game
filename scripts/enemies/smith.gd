class_name FurnaceSmith
extends Enemy
## 炉腹の鍛冶：腹が そのまま炉になった大男。鉄の面が顔にとけついている。
## ・槌を腹の火で焼く（stoke）。焼いた槌は まっ赤になり、しばらく強くなる。たたきつけた床が燃える（fire_patch.gd）
## ・焼いている間に斬ると、火がこぼれて うずくまる（spill）＝大きなすき
## ・ふりまわし（swing）は防御できる。たたきつけ（smash。赤）は防御できない
## 絵は tools/art/monsters/furnace_smith.py（_1＝槌が焼けた姿）、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("炉腹の鍛冶")
@export var stoke_time := 1.05
@export var stoke_every := 5.0          ## 槌が冷えてから、また焼くまで
@export var hot_time := 9.0
@export var hot_power := 1.25           ## 槌が熱い間の、ダメージの倍率
@export var fire_damage := 7.0
@export var spill_time := 2.0
@export var open_bonus := 1.5

var _mode := ""             # stoke / spill
var _hot := 0.0
var _wait := 1.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _hot > 0.0:
		_hot -= delta
		if _hot <= 0.0:
			_cool()
	super._physics_process(delta)
	_sync_look()


func _cool() -> void:
	if _hot != 0.0:
		power /= hot_power
	_hot = 0.0
	_wait = stoke_every


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_1" if _hot > 0.0 else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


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
			_do_mode()
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor() and _hot <= 0.0 and _wait == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) < 170.0 and absf(to.x) > 50.0 and absf(to.y) < 70.0:
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("stoke")
			Game.sfx("bonfire", -8.0)
			return
	super._state_chase(delta)


func _do_mode() -> void:
	match _mode:
		"stoke":
			if _t >= stoke_time:
				_hot = hot_time
				power *= hot_power
				EnemyVoice.play(self, "alert", true)
				_calm(0.0)
		"spill":
			if _t >= spill_time:
				_steady = steady_time
				_calm(0.3)


func _state_attack(delta: float) -> void:
	var a := _attack
	super._state_attack(delta)
	if a.anim == "smash" and _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", -4.0)
		if _hot > 0.0:
			for i in 3:
				FirePatch.make(get_parent(), global_position + Vector2(facing * (46.0 + i * 30.0) * _size, 0), fire_damage, {"width": 15.0, "life": 2.0 + i * 0.25, "warn": 0.15 + i * 0.16})


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "spill":
		damage *= open_bonus
	var stoking := state == State.SPECIAL and _mode == "stoke"
	var hit := super.take_hit(damage, from_x, 0.0 if stoking else poise_damage, knockback)
	if hit and stoking and state != State.DEAD:
		_wait = stoke_every
		_set_mode("spill")
		Game.sfx("clang", -2.0)
		EnemyVoice.play(self, "hurt", true)
		for i in 2:
			FirePatch.make(get_parent(), global_position + Vector2(facing * 12.0, -24), fire_damage, {"width": 9.0, "life": 1.2, "vel": Vector2(-facing * (60.0 + i * 50.0), -120.0)})
	return hit


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


func _tell_red() -> bool:
	return state == State.ATTACK and super._tell_red()
