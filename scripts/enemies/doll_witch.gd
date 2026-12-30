class_name DollWitch
extends Enemy
## わら人形の魔女（森の魔女）：さかさまの首の老婆。
## ・鎌で斬る（slash。黄）、はなれると 鎌を投げる（throw。行って もどってくる。黄）
## ・わら人形に くぎを3回打つ（curse。赤）。主人公のまわりの輪が ちぢみきったときに ころがる。
##   打っている魔女を斬ると、人形がこわれて のろいがとまり、ひるむ
## ・近づかれると 木の葉になって（gone）うしろへ回る。のろいのあとは つかれる（tired）＝攻めどき
## 絵は tools/art/monsters/doll_witch.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("わら人形の魔女")
@export var sickle_damage := 10.0
@export var nail_damage := 11.0
@export var curse_every := 7.0
@export var gone_every := 4.0
@export var curse_range := 260.0
@export var tired_time := 1.5
@export var tired_bonus := 1.5

const NAILS := [0.95, 1.55, 2.15]
const THROW_AT := 0.42

var _mode := ""             # throw / curse / gone / back / tired
var _curse_wait := 2.0
var _gone_wait := 1.0
var _done := false
static var _hinted := false


func _physics_process(delta: float) -> void:
	_curse_wait = maxf(0.0, _curse_wait - delta)
	_gone_wait = maxf(0.0, _gone_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	if m == "back":
		sprite.play_backwards("gone")
	else:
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
	if _player_alive() and is_on_floor() and not _too_far():
		var to := player.global_position - global_position
		var dist := absf(to.x)
		if absf(to.y) < sight_height:
			if dist < 46.0 * _size and _gone_wait == 0.0 and _cooldown > 0.15:
				_vanish()
				return
			if _cooldown == 0.0:
				if _curse_wait == 0.0 and dist < curse_range - 40.0:
					_curse_wait = curse_every * randf_range(0.9, 1.3)
					_set_facing(1 if to.x >= 0.0 else -1)
					_set_mode("curse")
					EnemyVoice.play(self, "attack", true)
					return
				if dist > 84.0 * _size and dist < 210.0 * _size:
					_set_facing(1 if to.x >= 0.0 else -1)
					_set_mode("throw")
					return
	super._state_chase(delta)


func _vanish() -> void:
	_gone_wait = gone_every * randf_range(0.8, 1.3)
	_set_mode("gone")
	Game.sfx("roll", -4.0)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"throw":
			if not _done and _t >= THROW_AT:
				_done = true
				Game.sfx("swing_heavy", -8.0)
				var far := clampf(absf(player.global_position.x - global_position.x) + 30.0, 90.0, 220.0) if _player_alive() else 150.0
				WitchSickle.make(self, global_position + Vector2(facing * 30.0, -30.0) * _size, facing, far, sickle_damage * power * (1.4 if elite else 1.0))
			if _t >= THROW_AT + 1.24:
				_calm(attack_cooldown)
		"curse":
			if not _done:
				_done = true
				if _player_alive():
					for at in NAILS:
						CurseNail.make(self, player, at, nail_damage * power * (1.4 if elite else 1.0))
				if not _hinted:
					_hinted = true
					Game.banner.emit("わら人形の のろい", "輪が ちぢみきったら ころがる。魔女を斬れば とまる", Color(1.0, 0.7, 0.7))
			# くぎに合わせて かなづちをふる
			var f := 0
			for at in NAILS:
				if _t > at - 0.3 and _t < at:
					f = 1
				elif _t >= at and _t < at + 0.16:
					f = 2
			sprite.pause()
			sprite.frame = f
			if _t >= NAILS[2] + 0.3:
				_set_mode("tired")
		"tired":
			if _t >= tired_time:
				_calm(0.5)
		"gone":
			if _t >= 0.32:
				visuals.visible = false
			if _t >= 0.55:
				_jump_behind()
				visuals.visible = true
				_set_mode("back")
		"back":
			if _t >= 0.32:
				_calm(0.25)


## 主人公の うしろがわで、床がある所へ
func _jump_behind() -> void:
	if not _player_alive():
		return
	var side := signf(player.global_position.x - global_position.x)
	if side == 0.0:
		side = 1.0
	var space := get_world_2d().direct_space_state
	for dx in [100.0, 76.0, -110.0, -80.0]:
		var x: float = player.global_position.x + side * dx
		var from := Vector2(x, player.global_position.y - 26.0)
		var way := space.intersect_ray(PhysicsRayQueryParameters2D.create(player.global_position + Vector2(0, -26), from + Vector2(signf(x - player.global_position.x) * 22.0, 0), 1))
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 60), 1))
		if way.is_empty() and not floor_hit.is_empty():
			global_position = floor_hit.position + Vector2(0, -1)
			velocity = Vector2.ZERO
			break
	_set_facing(1 if player.global_position.x >= global_position.x else -1)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	if was == "gone" and _t > 0.12:
		return false
	if was == "tired":
		return super.take_hit(damage * tired_bonus, from_x, 0.0, 0.0)
	if was == "curse" and state != State.DEAD:
		# 人形がこわれる
		CurseNail.cancel(self)
		var r := super.take_hit(damage * tired_bonus, from_x, 0.0, 0.0)
		if state != State.DEAD:
			Game.sfx("clang", -6.0)
			EnemyVoice.play(self, "hurt", true)
			_set_mode("tired")
			_t = tired_time * 0.35
		return r
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _finish_death(dir: float) -> void:
	CurseNail.cancel(self)
	visuals.visible = true
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := -1.0
		if _mode == "throw":
			left = THROW_AT - _t
		elif _mode == "curse":
			left = NAILS[0] - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "curse" if state == State.SPECIAL else super._tell_red()
