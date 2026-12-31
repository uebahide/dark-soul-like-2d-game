class_name ArmSerpent
extends Enemy
## うで継ぎの沼へび：沼にしずんだ人の うでが つながった へび。頭は大きな手で、手のひらに口がある。
## ・はじめは、どろから助けをもとめる手のふりをしている（bait）。近づくと 足もとから つき出る
##   先に気づいて斬れば、大きなダメージ
## ・首をのばして つかみかかる（strike。黄）
## ・どろにもぐり（dive → under）、足もとから つき出る（erupt。赤）。どろが もりあがったら 横へよける
## ・つき出たあとは たおれて、しばらく動けない（flop）＝攻めどき
## 絵は tools/art/monsters/arm_serpent.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("うで継ぎの沼へび")
@export var erupt_damage := 17.0
@export var dive_every := 5.0
@export var under_speed := 150.0
@export var flop_time := 1.7
@export var flop_bonus := 1.4
@export var bait_bonus := 1.8

const WARN := 0.5

var _mode := ""             # bait / dive / under / warn / erupt / flop
var _hit := false
var _dive_wait := 2.0
var _born := false


func _physics_process(delta: float) -> void:
	_dive_wait = maxf(0.0, _dive_wait - delta)
	super._physics_process(delta)
	# どろの中・手だけ出している間・つき出しの間は、体で止めない（足もとの つき出しが外れないように）
	solid_body = not (state == State.SPECIAL and _mode in ["bait", "dive", "under", "warn", "erupt"])
	if not _born and is_on_floor():
		_born = true
		if state in [State.IDLE, State.CHASE] and not elite:
			_set_mode("bait")


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
	_enter(State.SPECIAL)
	match m:
		"under", "warn":
			sprite.play("dive")
			sprite.frame = 2
			sprite.pause()
		_:
			sprite.play(m)


func _calm(wait: float) -> void:
	visuals.position.x = 0.0
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.position.x = 0.0
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and _cooldown == 0.0 and _dive_wait == 0.0 and is_on_floor() and not _too_far():
		var to := player.global_position - global_position
		if absf(to.x) < 200.0 * _size and absf(to.y) < sight_height:
			_set_mode("dive")
			EnemyVoice.play(self, "alert", true)
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	var to := player.global_position - global_position if player != null else Vector2(999, 0)
	if _mode != "under":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"bait":
			if _player_alive() and absf(to.x) < 46.0 * _size and absf(to.y) < 40.0 * _size:
				_set_mode("warn")
		"dive":
			if _t >= 0.45:
				_set_mode("under")
		"under":
			_dive_wait = dive_every * randf_range(0.9, 1.3)
			var dir := signf(to.x)
			var go := _player_alive() and absf(to.x) > 8.0 * _size
			if go and int(dir) != facing:
				_set_facing(int(dir))
			velocity.x = dir * under_speed if go and _can_walk(dir) else 0.0
			visuals.position.x = sin(_t * 40.0) * 0.8
			if (absf(to.x) < 14.0 * _size and _t > 0.45) or _t > 1.6:
				_set_mode("warn")
		"warn":
			velocity.x = 0.0
			visuals.position.x = sin(_t * 70.0) * 2.0
			if _t >= WARN:
				visuals.position.x = 0.0
				_set_mode("erupt")
				Game.sfx("slam", -5.0)
				EnemyVoice.play(self, "attack", true)
		"erupt":
			if _t > 0.06 and _t < 0.32 and not _hit and _player_alive() and absf(to.x) < 27.0 * _size and to.y > -112.0 * _size and to.y < 20.0 * _size:
				_hit = player.take_hit(erupt_damage * power * (1.4 if elite else 1.0), global_position.x, 190.0, true)
			if _t >= 0.6:
				_set_mode("flop")
				Game.sfx("slam", -11.0)
		"flop":
			if _t >= flop_time:
				_calm(0.4)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	match was:
		"dive", "under", "warn":
			return false            # どろの中
		"bait":
			var ok := super.take_hit(damage * bait_bonus, from_x, 0.0, 0.0)
			if ok and state != State.DEAD:
				_mode = ""
				EnemyVoice.play(self, "hurt", true)
				_on_stagger(1.0 if global_position.x >= from_x else -1.0, 40.0)
				_t = -0.5
			return ok
		"flop":
			return super.take_hit(damage * flop_bonus, from_x, 0.0, 0.0)
		"erupt":
			return super.take_hit(damage, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		return 0.35 + 0.4 * _t / WARN if _mode == "warn" else 0.0
	return super._tell()


func _tell_red() -> bool:
	return true if state == State.SPECIAL else super._tell_red()
