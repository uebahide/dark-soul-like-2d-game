class_name Boss
extends Enemy
## ボス「灰冠の王」の動き。
## 攻撃の数字（ダメージ・当たり判定・時間）は、インスペクターの「攻撃」の一覧で変えられる。
## 攻撃の anim 名で種類を見分けている：slash / sweep / thrust / leap / slam

signal phase_changed(phase: int)

@export_group("ボス")
@export var boss_id := "ash_king"
@export var phase2_ratio := 0.5        ## HPがこの割合を下回ると第2形態
@export var stagger_time := 2.2        ## 体勢を崩している時間（攻撃のチャンス）
@export var shockwave: PackedScene     ## 第2形態の衝撃波

var active := false     # 戦いが始まっているか
var phase := 1
var arena_left := -100000.0
var arena_right := 100000.0

var _combo_left := 0
var _roared := false
var _leaping := false


func _ready() -> void:
	super._ready()
	add_to_group("boss")


func _bar_height() -> float:
	return 80.0


func start_fight() -> void:
	active = true
	_cooldown = 1.0
	_enter(State.SPECIAL)
	sprite.play("roar")
	Game.sfx("roar", 0.0, 0.0)


func _ai(delta: float) -> void:
	if not active and state != State.DEAD:
		velocity.x = 0.0
		_play("idle")
		return
	match state:
		State.IDLE, State.CHASE, State.RECOVER: _boss_move(delta)
		State.ATTACK: _boss_attack(delta)
		State.SPECIAL: _boss_roar(delta)
		State.HURT: _boss_staggered(delta)
		State.DEAD: _boss_dead(delta)
	global_position.x = clampf(global_position.x, arena_left, arena_right)


func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)

	var speed := move_speed * (1.3 if phase == 2 else 1.0)
	if dist > 46.0:
		velocity.x = move_toward(velocity.x, facing * speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")

	if _cooldown == 0.0 and is_on_floor():
		var a := _pick_attack(dist)
		if a != null:
			_combo_left = (1 if phase == 2 and randf() < 0.6 else 0)
			_begin(a)


func _begin(a: AttackData) -> void:
	_start_attack(a)
	_leaping = false
	if a.anim == "leap":
		# プレイヤーの位置めがけて跳ぶ
		_leaping = true
		var air_time := 0.85
		var target_x := clampf(player.global_position.x, arena_left + 20.0, arena_right - 20.0)
		velocity.y = -gravity * air_time * 0.5
		velocity.x = (target_x - global_position.x) / air_time


func _boss_attack(delta: float) -> void:
	var a := _attack
	if _leaping:
		# 空中にいる間は待ち、着地したら「叩きつけ」に切りかえる
		if _t > 0.15 and is_on_floor():
			_leaping = false
			velocity.x = 0.0
			var slam := _find_attack("slam")
			if slam != null:
				_start_attack(slam)
				Game.sfx("slam", 0.0)
				if _player_alive():
					player.shake(8.0)
				if phase == 2:
					_spawn_shockwaves()
			else:
				_end_attack()
		return

	var is_active := _t >= a.hit_from and _t <= a.hit_to
	var speed := facing * a.lunge if is_active else 0.0
	velocity.x = move_toward(velocity.x, speed, 2400.0 * delta)
	if _t >= a.hit_from and _t - delta < a.hit_from and a.anim != "slam":
		Game.sfx(a.sfx, -2.0)
	if is_active and not _hit_done:
		_check_hit(a)
	if _t >= a.total:
		# 第2形態では、続けてもう一撃くり出すことがある
		if _combo_left > 0 and _player_alive() and a.anim != "slam":
			_combo_left -= 1
			var to := player.global_position.x - global_position.x
			_set_facing(1 if to >= 0.0 else -1)
			var next := _find_attack("sweep" if a.anim != "sweep" else "thrust")
			if next != null:
				_begin(next)
				return
		_end_attack()


func _end_attack() -> void:
	_cooldown = attack_cooldown * randf_range(0.8, 1.25) * (0.6 if phase == 2 else 1.0)
	_enter(State.RECOVER)


func _boss_roar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _t >= 0.9:
		_enter(State.CHASE)


func _boss_staggered(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if _t >= stagger_time:
		_poise = 0.0
		_enter(State.CHASE)


func _boss_dead(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if _t > 2.2:
		modulate.a = maxf(0.0, modulate.a - delta * 0.7)
		if modulate.a <= 0.0:
			queue_free()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if not active or state == State.SPECIAL:
		return false
	# 体勢を崩している間は、ダメージが増える
	if state == State.HURT:
		damage *= 1.3
	var result := super.take_hit(damage, from_x, poise_damage, knockback)
	if state != State.DEAD and phase == 1 and hp <= max_hp * phase2_ratio:
		_start_phase2()
	return result


func _on_stagger(_dir: float, _knockback: float) -> void:
	if state == State.HURT or _leaping:
		return
	_enter(State.HURT)
	velocity.x = 0.0
	sprite.play("stagger")
	Game.sfx("clang", 0.0)


func _start_phase2() -> void:
	phase = 2
	_poise = 0.0
	_leaping = false
	_enter(State.SPECIAL)
	sprite.play("roar")
	Game.sfx("roar", 2.0, 0.0)
	phase_changed.emit(2)
	# 近くにいるプレイヤーを吹き飛ばす
	if _player_alive():
		player.shake(7.0)
		if global_position.distance_to(player.global_position) < 70.0:
			player.take_hit(8.0, global_position.x, 260.0, true)


func _spawn_shockwaves() -> void:
	if shockwave == null:
		return
	for dir in [-1, 1]:
		var s := shockwave.instantiate()
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(dir * 30.0, 0.0)
		if s.has_method("launch"):
			s.launch(Vector2(dir, 0), 18.0)


func _find_attack(anim: String) -> AttackData:
	for a in attacks:
		if a.anim == anim:
			return a
	return null


## 「叩きつけ」は着地のときだけ使うので、ふつうの選択からは外す
func _pick_attack(dist: float) -> AttackData:
	var options: Array[AttackData] = []
	for a in attacks:
		if a.anim != "slam" and dist <= a.use_range and dist >= a.min_range:
			options.append(a)
	if options.is_empty():
		return null
	return options[randi() % options.size()]
