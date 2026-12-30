class_name WeepingMaid
extends Enemy
## 泣く侍女：王といっしょに 生きたまま埋められた侍女の霊。壁をすりぬける。
## ・主人公が こちらを向いている間は、顔をかくして泣き、動かない。長く見ていると 消えて（fade）、後ろに あらわれる
## ・背中を向けると、顔を上げて すべるように近づき、飛びかかる（lunge）。当たると スタミナもうばう
## ・飛びかかる前に ふり向けば、はずかしがって うずくまる（shame）＝攻めどき
## 絵は tools/art/monsters/weeping_maid.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("泣く侍女")
@export var watch_time := 2.4           ## 見られつづけて 消えるまでの秒数
@export var shame_time := 1.3
@export var open_bonus := 1.5
@export var stamina_steal := 35.0

var _mode := ""             # fade / shame
var _watched := 0.0
var _done := false
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _seen() -> bool:
	return player.facing * (global_position.x - player.global_position.x) > 0.0


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_show()
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _show() -> void:
	sprite.modulate.a = 0.85
	if state != State.DEAD:
		collision_layer = 4


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_show()
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	var goal := to + Vector2(0, -36)
	if _seen():
		_play("idle")
		sprite.modulate.a = move_toward(sprite.modulate.a, 0.85, 2.0 * delta)
		velocity = velocity.move_toward(Vector2(0, sin(_t * 2.0) * 4.0), 500.0 * delta)
		if goal.length() < 170.0:
			_watched += delta
			if not _hinted and _watched > 0.6 and goal.length() < 110.0:
				_hinted = true
				Game.banner.emit("泣く侍女", "見ている間は動かない。背中を向けると来る", Color(0.7, 0.85, 1.0))
		if _watched >= watch_time and goal.length() < 130.0:
			_watched = 0.0
			_set_mode("fade", "idle")
			EnemyVoice.play(self, "alert")
		return
	# 見られていない：顔を上げて近づく（近いほど うすく見えにくい）
	_watched = maxf(0.0, _watched - delta)
	_play("walk")
	sprite.modulate.a = move_toward(sprite.modulate.a, 0.6, 1.5 * delta)
	velocity = velocity.move_toward(goal.limit_length(20.0) / 20.0 * move_speed, 300.0 * delta)
	if _cooldown == 0.0 and absf(goal.x) < 74.0 * _size and absf(goal.y) < 40.0:
		_start_attack(attacks[0])
		_swoop_dir = goal.normalized()


func _state_attack(delta: float) -> void:
	sprite.modulate.a = 1.0
	if _t < _attack.hit_from and _player_alive():
		if _seen() and _t > 0.08:
			_set_mode("shame", "shame")
			velocity = Vector2(-facing * 50.0, 0.0)
			return
		_swoop_dir = (player.global_position + Vector2(0, -26) - global_position).normalized()
	super._state_attack(delta)


func _check_hit(a: AttackData) -> void:
	super._check_hit(a)
	if _hit_done and not _done:
		_done = true
		player.stamina = maxf(0.0, player.stamina - stamina_steal)


func _start_attack(a: AttackData) -> void:
	_done = false
	super._start_attack(a)


func _do_mode(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
	match _mode:
		"fade":
			if not _done:
				sprite.modulate.a = clampf(0.85 - _t / 0.45, 0.0, 1.0)
				if _t >= 0.7:
					_done = true
					collision_layer = 0
					if _player_alive():
						global_position = player.global_position + Vector2(-player.facing * 84.0, -30.0)
						_set_facing(1 if player.global_position.x >= global_position.x else -1)
					sprite.play("walk")
			else:
				sprite.modulate.a = clampf((_t - 0.7) / 0.5, 0.0, 0.6)
				if _t >= 1.1:
					_calm(0.15)
		"shame":
			if _t >= shame_time:
				_calm(0.6)


func _state_dead(_delta: float) -> void:
	# 床へ落ちずに、その場で うすれて消える
	velocity = Vector2(0, 6)
	if _t > 0.7:
		modulate.a = clampf(1.0 - (_t - 0.7) / 0.6, 0.0, 1.0)
		if modulate.a <= 0.0:
			queue_free()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "shame":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _finish_death(dir: float) -> void:
	_mode = ""
	sprite.modulate.a = 1.0
	super._finish_death(dir)
