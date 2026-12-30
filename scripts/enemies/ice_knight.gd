class_name TwinGuard
extends Enemy
## 背中あわせの近衛：王を守ったまま、背中と背中が凍ってくっついた2人の騎士。
## ・ふり向かない。前にいれば大剣（cleave）、後ろにいれば鉾（back）が来る。どちらも防御できる
## ・回転斬り（spin。赤）は 前も後ろも当たる。転がってよける。そのあと2人が べつべつの方へ引っぱりあって動けない（tear）＝攻めどき
## ・体力がへると、後ろの騎士が はがれ落ちる（split）。残ったひとりは速く、2回つづけて斬る（chain）。そのかわり 背中が弱い
## 絵は tools/art/monsters/twin_guard.py（_1＝ひとりになった姿）、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("背中あわせの近衛")
@export var spin_every := 7.0
@export var tear_time := 2.0
@export var open_bonus := 1.5
@export var split_ratio := 0.45         ## 体力がこの割合になると、はがれる
@export var solo_speed := 2.4
@export var solo_back := 1.4            ## ひとりのとき、背中に受けるダメージの倍率

var _mode := ""             # tear / split
var _solo := false
var _spin_wait := 3.0
var _speed := 0.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	_speed = move_speed


func _physics_process(delta: float) -> void:
	_spin_wait = maxf(0.0, _spin_wait - delta)
	move_speed = _speed * (solo_speed if _solo else 1.0)
	super._physics_process(delta)
	_sync_look()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	if not _solo or _mode == "split":
		return
	var want := _base() + "_1"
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
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _mode == "tear" and _t >= tear_time:
				_steady = steady_time
				_calm(0.3)
			elif _mode == "split" and _t >= 0.95:
				_calm(0.2)
			return
		_mode = ""
	super._ai(delta)


# ---------- 2人のときは、ふり向かずに 前にも後ろにも歩く ----------
func _state_chase(delta: float) -> void:
	if _solo:
		super._state_chase(delta)
		return
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var dir := signf(to.x)
	if dist > 58.0 * _size and _step_ok(dir):
		velocity.x = move_toward(velocity.x, dir * move_speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or absf(to.y) > sight_height:
		return
	if _spin_wait == 0.0 and dist < 112.0 * _size:
		_spin_wait = spin_every
		_start_attack(_find("spin"))
	elif to.x * facing >= 0.0 and dist < 88.0 * _size:
		_start_attack(_find("cleave"))
	elif to.x * facing < 0.0 and dist < 104.0 * _size:
		_start_attack(_find("back"))


## 後ろ向きに歩くときも、がけの前で止まる
func _step_ok(dir: float) -> bool:
	if not _can_walk(dir):
		return false
	if int(dir) == facing:
		return true
	var from := global_position + Vector2(dir * 30.0, -8.0) * _size
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 26), 1)).is_empty()


func _find(anim: String) -> AttackData:
	for a in attacks:
		if a.anim == anim:
			return a
	return attacks[0]


func _pick_attack(dist: float) -> AttackData:
	var a := _find("chain_1")
	return a if dist < a.use_range else null


func _state_attack(delta: float) -> void:
	var a := _attack
	if a.anim == "chain_1":
		# 2回斬り：間では当たらない
		if _t >= 0.38 and _t - delta < 0.38:
			_hit_done = true
		if _t >= 0.56 and _t - delta < 0.56:
			_hit_done = false
			Game.sfx("swing_heavy", -8.0)
	super._state_attack(delta)
	if state == State.ATTACK and a.anim == "spin" and _t > 0.2 and _player_alive():
		var dir := signf(player.global_position.x - global_position.x)
		if _step_ok(dir):
			velocity.x = dir * 60.0
	if state == State.RECOVER and a.anim == "spin":
		_set_mode("tear")
		Game.sfx("clang", -4.0)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "split":
		return false
	if state == State.SPECIAL and _mode == "tear":
		damage *= open_bonus
	elif _solo and (from_x - global_position.x) * facing < 0.0:
		damage *= solo_back
	var was := state
	var hit := super.take_hit(damage, from_x, poise_damage, knockback)
	if was != State.DEAD and state != State.DEAD and not _solo and hp <= max_hp * split_ratio:
		_split()
	return hit


func _split() -> void:
	_solo = true
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("split")
	_poise = 0.0
	Game.sfx("clang", 2.0)
	Game.sfx("enemy_death", -8.0)
	EnemyVoice.play(self, "alert", true)
	if _player_alive() and absf(player.global_position.x - global_position.x) < 220.0 * _size:
		player.shake(4.0)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


func _on_stagger(dir: float, knockback: float) -> void:
	if _solo:
		super._on_stagger(dir, knockback)
		return
	velocity.x = dir * 30.0
	_set_mode("tear")


func _finish_death(dir: float) -> void:
	_solo = true
	_mode = ""
	super._finish_death(dir)
