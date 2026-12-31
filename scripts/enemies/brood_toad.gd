class_name BroodToad
extends Enemy
## 背卵のひきがえる：背中のあなに、たまごのかわりに 人の顔がつまったカエル。
## ・遠くから、手のついた長い舌をのばす（tongue。赤）。つかまると引きよせられて（reel）かみつかれる
##   引きよせられている間に 舌かカエルを斬ると、はなして ひるむ
## ・近いと、しゃがんで（crouch。黄）とびあがり、のしかかる（leap → land）。おりたあとは攻めどき
## ・体力が半分をきると、背中の顔が子ガエルになって とび出す（hatch）
## 絵は tools/art/monsters/brood_toad.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("背卵のひきがえる")
@export var tongue_damage := 7.0
@export var bite_damage := 14.0
@export var slam_damage := 15.0
@export var child_damage := 8.0
@export var tongue_reach := 168.0
@export var hatch_every := 9.0

const TONGUE_AT := 0.33
const CROUCH := 0.42

var _mode := ""             # tongue / reel / crouch / leap / land / hatch
var _hit := false
var _did := false
var _hatch_wait := 0.0
var _part: EnemyPart        # のびた舌（ここも斬れる）


func _ready() -> void:
	super._ready()
	_part = EnemyPart.make(self, Vector2(70, 26))
	_part.on_hit = func(_d: float) -> void: _release()


func _physics_process(delta: float) -> void:
	_hatch_wait = maxf(0.0, _hatch_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
	_did = false
	_enter(State.SPECIAL)
	sprite.play("hold" if m == "reel" else m)


func _calm(wait: float) -> void:
	_free_part()
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _free_part() -> void:
	_part.on = false
	if holder == self:
		holder = null


func _exit_tree() -> void:
	if holder == self:
		holder = null


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_free_part()
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)
	if _cooldown == 0.0 and is_on_floor() and absf(to.y) < sight_height:
		if hp < max_hp * 0.5 and _hatch_wait == 0.0:
			_hatch_wait = hatch_every
			_set_mode("hatch")
			EnemyVoice.play(self, "alert", true)
			return
		if dist > 80.0 * _size and dist < tongue_reach * _size and absf(to.y) < 26.0 * _size and not is_instance_valid(holder):
			_set_mode("tongue")
			EnemyVoice.play(self, "attack")
			return
		if dist <= 80.0 * _size:
			_set_mode("crouch")
			return
	if dist > 60.0 * _size and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _do_mode(delta: float) -> void:
	var to := player.global_position - global_position if player != null else Vector2.ZERO
	var mul := power * (1.4 if elite else 1.0)
	if _mode != "leap":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"tongue":
			if _t >= TONGUE_AT and _t < 0.6:
				_part.position = Vector2(facing * 104.0, -30.0) * _size
				_part.on = true
				if _t - delta < TONGUE_AT:
					Game.sfx("swing", -4.0)
				var ahead := to.x * facing
				var reach := tongue_reach * _size * clampf((_t - TONGUE_AT) / 0.1 + 0.4, 0.0, 1.0)
				if _t < 0.46 and not _hit and _player_alive() and ahead > 10.0 * _size and ahead < reach and absf(to.y) < 30.0 * _size:
					_hit = player.take_hit(tongue_damage * mul, global_position.x, 0.0, true)
					if _hit and player.state == Player.State.HURT and not is_instance_valid(holder):
						_set_mode("reel")
						holder = self
						return
			elif _t >= 0.6:
				_part.on = false
			if _t >= 0.75:
				_calm(attack_cooldown * randf_range(0.9, 1.3))
		"reel":
			if not _player_alive() or absf(to.y) > 44.0 * _size or to.x * facing < -10.0 * _size:
				_calm(0.6)
				return
			_part.position = Vector2(facing * 62.0, -30.0) * _size
			_part.on = true
			var gap := to.x * facing
			if gap > 44.0 * _size:
				player.velocity.x = 0.0
				player.move_and_collide(Vector2(-facing * 135.0 * delta, 0.0))
			if (gap <= 46.0 * _size and _t > 0.55) or _t > 1.5:
				if gap < 70.0 * _size:
					if player._invincible < 2.0:      # つかまっている間は、当たったあとの無敵がない
						player._invincible = 0.0
					if player.take_hit(bite_damage * mul, global_position.x, 200.0, true):
						Game.sfx("hit", -3.0)
				_calm(attack_cooldown * 1.4)
		"crouch":
			if _t >= CROUCH:
				_set_mode("leap")
				velocity = Vector2(clampf(to.x / 0.72, -170.0, 170.0), -285.0)
				Game.sfx("swing_heavy", -7.0)
		"leap":
			if velocity.y > 0.0 and not _hit and _player_alive() and absf(to.x) < 40.0 * _size and to.y > -20.0 * _size and to.y < 34.0 * _size:
				_hit = player.take_hit(slam_damage * mul, global_position.x, 170.0, false)
			if _t > 0.15 and is_on_floor():
				var was := _hit
				_set_mode("land")
				_hit = was
				Game.sfx("slam", -6.0)
				if _player_alive():
					player.shake(3.0)
		"land":
			if _t < 0.1 and not _hit and _player_alive() and absf(to.x) < 56.0 * _size and absf(to.y) < 22.0 * _size:
				_hit = player.take_hit(slam_damage * mul, global_position.x, 170.0, false)
			if _t >= 1.0:
				_calm(attack_cooldown * randf_range(0.7, 1.1))
		"hatch":
			if _t >= 0.75 and not _did:
				_did = true
				Game.sfx("magic", -8.0)
				for i in 3:
					if get_tree().get_nodes_in_group("swamp_brood").size() < 6:
						SwampBrood.make(get_parent(), global_position + Vector2(-facing * (i * 12.0), -46.0), Vector2((i - 1) * 90.0, -190.0 - i * 20.0), "toad", child_damage * power)
			if _t >= 1.2:
				_calm(0.6)


func _release() -> void:
	if _mode in ["tongue", "reel"] and state == State.SPECIAL:
		_free_part()
		_mode = ""
		_poise = 0.0
		if player != null:
			player._invincible = maxf(player._invincible, 0.3)
		EnemyVoice.play(self, "hurt", true)
		_on_stagger(-float(facing), 60.0)
		_t = -0.7               # 長くひるむ


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	var ok := super.take_hit(damage * (1.25 if was == "land" else 1.0), from_x, poise_damage, knockback)
	if ok and was == "reel" and state != State.DEAD:
		_release()
	return ok


func _tell() -> float:
	if state == State.SPECIAL:
		var left := -1.0
		if _mode == "tongue":
			left = TONGUE_AT - _t
		elif _mode == "crouch":
			left = CROUCH - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "tongue" if state == State.SPECIAL else super._tell_red()


## とび上がる体（落ちてくる体は、_do_mode の当たり）
func _body_danger() -> float:
	return slam_damage if state == State.SPECIAL and _mode == "leap" and velocity.y <= 0.0 and not _hit else 0.0
