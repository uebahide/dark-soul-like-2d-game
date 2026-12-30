class_name LullabyFlower
extends Enemy
## 子守り花の口（食人花）：舌の先に 子どもの人形をぶらさげて、人をさそう花。根がはっていて、歩かない。
## ・首をのばして かみつく（bite。黄）。外すと 頭が地面に落ちる（flop）＝攻めどき
## ・近づくと 口を大きくひらいて すいこむ（wide → snap。赤）。つかまると 口の中（hold）。連打で ぬけ出す
##   ひらいた口に 魔法や飛び道具を当てると、のどに つまって むせる（choke）＝大きな攻めどき
## ・はなれていると、毒の種を3つ とばす（spit）
## 絵は tools/art/monsters/lullaby_flower.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("子守り花の口")
@export var chew_damage := 7.0
@export var seed_damage := 9.0
@export var wide_every := 5.0
@export var wide_time := 0.85
@export var flop_time := 1.3
@export var choke_time := 2.4
@export var flop_bonus := 1.4
@export var choke_bonus := 1.8
@export var shot_bonus := 1.4          ## 魔法と飛び道具は いつでもよく効く
@export var mash_need := 6

const POISON := Color(0.38, 1.7, 0.75)
const SPIT_AT := 0.42

var _mode := ""             # wide / snap / hold / flop / spit / choke
var _wide_wait := 0.6
var _done := false
var _mash := 0
var _chews := 0
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_wide_wait = maxf(0.0, _wide_wait - delta)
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
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	super._ai(delta)


func _state_idle(delta: float) -> void:
	home.x = global_position.x
	super._state_idle(delta)


func _state_chase(_delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	_play("idle")
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)
	if _cooldown > 0.0 or absf(to.y) > sight_height:
		return
	if dist < 84.0 * _size and _wide_wait == 0.0 and not is_instance_valid(holder):
		_wide_wait = wide_every * randf_range(0.9, 1.3)
		_set_mode("wide")
		EnemyVoice.play(self, "attack", true)
	elif dist <= attacks[0].use_range * _size / look:
		_start_attack(attacks[0])
	elif dist < sight_range:
		_set_mode("spit")


func _state_recover(delta: float) -> void:
	super._state_recover(delta)
	if state == State.RECOVER and _mode == "":
		_set_mode("flop")
		Game.sfx("land", -6.0)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"wide":
			# すいこむ
			if _t > 0.2 and _player_alive():
				var to := player.global_position - global_position
				if to.x * facing > 30.0 * _size and to.x * facing < 150.0 * _size and absf(to.y) < 60.0 * _size and player.state != Player.State.ROLL:
					player.move_and_collide(Vector2(-facing * 58.0 * delta, 0))
			if _t >= wide_time:
				_set_mode("snap")
				Game.sfx("swing_heavy", -2.0)
		"snap":
			if not _done and _t < 0.16 and _player_alive() and not is_instance_valid(holder):
				var to := player.global_position - global_position
				if to.x * facing > -14.0 * _size and to.x * facing < 86.0 * _size and absf(to.y) < 46.0 * _size:
					_done = player.take_hit(chew_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, true)
					if _done and player.state == Player.State.HURT and _player_alive():
						_swallow()
						return
			if _t >= 0.34:
				_set_mode("flop")
				Game.sfx("land", -6.0)
		"hold":
			_hold()
		"flop":
			if _t >= flop_time:
				_calm(0.4)
		"choke":
			visuals.position.x = sin(_t * 40.0) * 1.0
			if _t >= choke_time:
				visuals.position.x = 0.0
				_calm(0.4)
		"spit":
			if not _done and _t >= SPIT_AT:
				_done = true
				Game.sfx("magic", -10.0)
				var from := global_position + Vector2(facing * 34.0, -98.0) * _size
				var far := clampf(absf(player.global_position.x - from.x), 40.0, 240.0) if _player_alive() else 120.0
				for i in 3:
					var f := FirePatch.make(get_parent(), from, seed_damage * power, {"vel": Vector2(facing * (far + (i - 1) * 46.0) * 1.05, -130.0), "width": 15.0, "life": 1.5})
					f.modulate = POISON
			if _t >= 0.8:
				_calm(attack_cooldown * randf_range(1.2, 1.7))


# ---------- のみこむ ----------
func _swallow() -> void:
	holder = self
	_mash = 0
	_chews = 0
	_set_mode("hold")
	Game.sfx("slam", -4.0)
	player.shake(3.0)
	player.visible = false
	if not _hinted:
		_hinted = true
		Game.banner.emit("花に のみこまれた", "攻撃ボタン（A）を連打して ぬけ出す", Color(1.0, 0.7, 0.7))


func _hold() -> void:
	if not _player_alive():
		_let_go()
		_calm(1.0)
		return
	player.global_position.x = global_position.x + facing * 14.0
	player.velocity = Vector2.ZERO
	player._t = 0.0
	player.visible = false
	for b in ["attack", "heavy", "roll", "jump", "guard", "move_left", "move_right"]:
		if InputMap.has_action(b) and Input.is_action_just_pressed(b):
			_mash += 1
			visuals.position.x = 2.0 if _mash % 2 else -2.0
	if _mash >= mash_need:
		_spit_out()
		_set_mode("choke")
		_t = choke_time * 0.4
		return
	if _t >= 0.6 * (_chews + 1):
		_chews += 1
		player._invincible = 0.0
		player.take_hit(chew_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, true)
		player.shake(2.0)
		if _chews >= 3:
			_spit_out()
			_calm(1.2)


func _spit_out() -> void:
	var p := player
	_let_go()
	if is_instance_valid(p) and p.state != Player.State.DEAD:
		p._invincible = 0.9
		p.velocity = Vector2(facing * 190.0, -150.0)
	Game.sfx("land", -2.0)


func _let_go() -> void:
	visuals.position.x = 0.0
	if holder == self:
		holder = null
		if is_instance_valid(player):
			player.visible = true


func _exit_tree() -> void:
	_let_go()


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, _knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	var shot: bool = Game.magic_hit or absf(from_x - global_position.x) > 100.0 * _size or (_player_alive() and player.state != Player.State.ATTACK and absf(player.global_position.x - global_position.x) > 90.0 * _size)
	if shot:
		damage *= shot_bonus
	match _mode if state == State.SPECIAL else "":
		"wide":
			if shot:
				var r := super.take_hit(damage, from_x, 0.0, 0.0)
				if state != State.DEAD:
					_set_mode("choke")
					EnemyVoice.play(self, "hurt", true)
					Game.sfx("slam", -8.0)
				return r
			return super.take_hit(damage, from_x, 0.0, 0.0)
		"flop":
			return super.take_hit(damage * flop_bonus, from_x, 0.0, 0.0)
		"choke":
			return super.take_hit(damage * choke_bonus, from_x, 0.0, 0.0)
		"snap", "hold", "spit":
			return super.take_hit(damage, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, 0.0)


func _finish_death(dir: float) -> void:
	_let_go()
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := wide_time - _t if _mode == "wide" else SPIT_AT - _t if _mode == "spit" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "wide" if state == State.SPECIAL else super._tell_red()
