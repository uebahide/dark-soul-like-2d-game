class_name Boss
extends Enemy
## ボスの動き。全ステージのボスがこのスクリプトを使い、インスペクターの数字で個性を出している。
## 攻撃の数字（ダメージ・当たり判定・時間）は、インスペクターの「攻撃」の一覧で変えられる。
## 攻撃の anim 名で種類を見分けている：slash / sweep / thrust / leap / slam / cast（飛び道具）

signal phase_changed(phase: int)

@export_group("ボス")
@export var boss_id := "ash_king"
@export var phase2_ratio := 0.5        ## HPがこの割合を下回ると第2形態
@export var stagger_time := 2.2        ## 体勢を崩している時間（攻撃のチャンス）
@export var shockwave: PackedScene     ## 叩きつけのときに左右へ走る衝撃波
@export var shockwave_from_phase := 2  ## 衝撃波を出しはじめる形態
@export var death_text := "王は灰に還った"   ## 倒したときに出る言葉
@export var reward_skill := ""         ## 倒すと覚える技（Game.SKILLS のキー）
@export var phase3_ratio := 0.0        ## 0より大きいと、HPがこの割合を下回ったとき第3形態になる

@export_group("ボスの特別な力")
@export var volley := 1                ## cast で一度に撃つ弾の数
@export var summon: PackedScene        ## 形態が変わるときに呼ぶ手下
@export var summon_count := 2
@export var rain: PackedScene          ## 第2形態から、叩きつけのあとに空から降るもの
@export var rain_count := 4
@export var teleports := false         ## 第2形態から、cast の前に瞬間移動する

@export_group("新しい動き（第2・第3ワールド）")
## 使う動きの名前をならべる。順番にくり出す：
## charge＝部屋のはしまで突進／dive＝地面にもぐって足もとから飛び出す／spikes＝地面から とげ・触手・根
## clouds＝毒や墨の雲をまく／ring＝弾を扇の形にばらまく／pull＝うずで引きよせて はじける／ward＝しばらく魔法しか効かない
@export var moves: PackedStringArray = []
@export var move_every := 7.5          ## 何秒ごとに使うか（形態が進むと短くなる）
@export var move_damage := 22.0
@export var hazard_color := Color(0.5, 0.9, 0.9)

var active := false     # 戦いが始まっているか
var phase := 1
var arena_left := -100000.0
var arena_right := 100000.0

var _combo_left := 0
var _roared := false
var _leaping := false
var _move := ""          # いま出している「新しい動き」
var _move_i := 0
var _next_move := 5.0
var _move_flag := false
var _move_x := 0.0
var _ward: BossHazard
var _ward_t := 0.0          # 魔法のまもりの残り時間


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
	Game.sfx("roar", -5.0 if EnemyVoice.play(self, "alert", true) else 0.0, 0.0)


func _ai(delta: float) -> void:
	if not active and state != State.DEAD:
		velocity.x = 0.0
		_play("idle")
		return
	_next_move -= delta
	if _move != "" and state != State.DEAD:
		if state == State.RECOVER:
			_do_move(delta)
			global_position.x = clampf(global_position.x, arena_left, arena_right)
			return
		_cancel_move()      # よろけた・形態が変わった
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

	var speed: float = move_speed * [1.0, 1.0, 1.3, 1.55][phase]
	if dist > 46.0:
		velocity.x = move_toward(velocity.x, facing * speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")

	if _cooldown == 0.0 and is_on_floor() and not moves.is_empty() and _next_move <= 0.0:
		_start_move(moves[_move_i % moves.size()])
		_move_i += 1
		return
	if _cooldown == 0.0 and is_on_floor():
		var a := _pick_attack(dist)
		if a != null:
			_combo_left = 0
			if phase == 2 and randf() < 0.6: _combo_left = 1
			if phase == 3: _combo_left = 1 + randi() % 2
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
	elif a.anim == "cast" and teleports and phase >= 2 and _player_alive():
		# 瞬間移動：プレイヤーから遠いほうの端へ
		var mid := (arena_left + arena_right) * 0.5
		global_position.x = arena_right - 30.0 if player.global_position.x < mid else arena_left + 30.0
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
		_flash = 1.0
		Game.sfx("bonfire", -8.0)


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
				if phase >= shockwave_from_phase:
					_spawn_shockwaves()
				if phase >= 2:
					_spawn_rain()
			else:
				_end_attack()
		return

	var is_active := _t >= a.hit_from and _t <= a.hit_to
	var speed := facing * a.lunge if is_active else 0.0
	velocity.x = move_toward(velocity.x, speed, 2400.0 * delta)
	if _t >= a.hit_from and _t - delta < a.hit_from and a.anim != "slam":
		Game.sfx(a.sfx, -2.0)
	if a.ranged:
		if not _shot and _t >= a.hit_from:
			_shot = true
			_shoot_volley(a)
	elif is_active and not _hit_done:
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
	_cooldown = attack_cooldown * randf_range(0.8, 1.25) * [1.0, 1.0, 0.6, 0.45][phase]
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
		_start_phase(2)
	elif state != State.DEAD and phase == 2 and phase3_ratio > 0.0 and hp <= max_hp * phase3_ratio:
		_start_phase(3)
	return result


## ボスは ひるみ値（poise_max）が大きいので、いつでもたまる
func _can_flinch(_poise_damage: float) -> bool:
	return true


func _on_stagger(_dir: float, _knockback: float) -> void:
	if state == State.HURT or _leaping:
		return
	_enter(State.HURT)
	velocity.x = 0.0
	sprite.play("stagger")
	Game.sfx("clang", 0.0)


func _start_phase(new_phase: int) -> void:
	phase = new_phase
	_poise = 0.0
	_leaping = false
	_enter(State.SPECIAL)
	sprite.play("roar")
	Game.sfx("roar", 2.0, 0.0)
	phase_changed.emit(phase)
	_spawn_summons()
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


## cast：プレイヤーをねらって弾を撃つ（volley の数だけ、少しずつ角度を変える）
func _shoot_volley(a: AttackData) -> void:
	if projectile == null:
		return
	var n := volley + (1 if phase >= 2 else 0)
	for i in n:
		var p := projectile.instantiate()
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(facing * 20.0, -_bar_height() * 0.8)
		var aim := Vector2(facing, 0.0)
		if _player_alive():
			aim = (player.global_position + Vector2(0, -14) - p.global_position).normalized()
		aim = aim.rotated((i - (n - 1) * 0.5) * 0.3)
		if p.has_method("launch"):
			p.launch(aim, a.damage)


## 手下を呼ぶ（部屋の両はしに現れる）
func _spawn_summons() -> void:
	if summon == null:
		return
	for i in summon_count:
		var e := summon.instantiate()
		get_parent().add_child(e)
		var x := arena_left + 30.0 if i % 2 == 0 else arena_right - 30.0
		e.global_position = Vector2(x + (i / 2) * 20.0 * (1 if i % 2 == 0 else -1), global_position.y - 4.0)
		e.set("leash", 2000.0)
		e.set("sight_range", 600.0)
		e.set("sight_height", 300.0)
		e.set("souls", 0)


## 空から降らせる（プレイヤーのまわりに、ばらばらと）
func _spawn_rain() -> void:
	if rain == null or not _player_alive():
		return
	for i in rain_count:
		var r := rain.instantiate()
		get_parent().add_child(r)
		var x := clampf(player.global_position.x + randf_range(-110.0, 110.0), arena_left, arena_right)
		r.global_position = Vector2(x, global_position.y - 190.0 - i * 26.0)
		if r.has_method("launch"):
			r.launch(Vector2(0, 1), 16.0)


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


# ================================================================ 新しい動き（第2・第3ワールドのボス）
func parried() -> void:
	# ボスは 受け流されても すぐにはよろけない。体勢を少し崩すだけ
	_flash = 1.0
	_poise += 2.0
	if _poise >= poise_max and _move == "":
		_poise = 0.0
		_on_stagger(0.0, 0.0)


func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_next_move = move_every * [1.0, 1.0, 0.75, 0.6][phase]
	_enter(State.RECOVER)
	velocity.x = 0.0
	_flash = 0.8
	sprite.play("roar")
	Game.sfx("roar", -6.0, 0.1)
	var dmg := move_damage * power
	match m:
		"spikes":
			# 主人公の足もとと、そのまわりに とげ
			var n := 3 + phase
			for i in n:
				var x := player.global_position.x + (i - (n - 1) * 0.5) * 46.0 + randf_range(-8.0, 8.0)
				BossHazard.make(get_parent(), Vector2(clampf(x, arena_left, arena_right), global_position.y), "spike", dmg, hazard_color, {"delay": 0.25 + absf(i - (n - 1) * 0.5) * 0.18, "height": 62.0})
		"clouds":
			for i in 2 + phase:
				var x := clampf(player.global_position.x + randf_range(-90.0, 90.0), arena_left, arena_right)
				BossHazard.make(get_parent(), Vector2(x, global_position.y - randf_range(14.0, 50.0)), "cloud", dmg * 0.4, hazard_color, {"radius": 30.0, "warn": 0.9, "life": 5.0, "drift": Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 4.0))})
		"pull":
			BossHazard.make(self, global_position + Vector2(0, -24), "vortex", 0.0, hazard_color, {"radius": 70.0, "warn": 0.0, "life": 2.2}).top_level = false
			BossHazard.make(self, global_position + Vector2(0, -20), "burst", dmg * 1.2, hazard_color, {"radius": 62.0, "warn": 2.2, "life": 0.3}).top_level = false
		"ward":
			magic_only = true
			_ward = BossHazard.make(self, global_position, "ward", 0.0, Color(0.7, 0.8, 1.0), {"radius": 34.0, "height": _bar_height(), "warn": 0.0, "life": 7.0})
			_ward.top_level = false
			_ward_t = 7.0
			call_out("魔法のまもり", "しばらく 魔法（F）しか効かない", Color(0.7, 0.8, 1.0))
		"dive":
			set_deferred("collision_layer", 0)


func _do_move(delta: float) -> void:
	var dmg := move_damage * power
	match _move:
		"spikes", "clouds":
			if _t > 1.1:
				_end_move()
		"ward":
			if _t > 0.8:
				_move = ""        # まもりは時間で切れる（_ai の外でも数える）
				_enter(State.CHASE)
		"ring":
			if _t > 0.6 and not _move_flag:
				_move_flag = true
				var scene: PackedScene = projectile if projectile != null else load("res://scenes/props/orb.tscn")
				var n := 7 + phase * 2
				for i in n:
					var p := scene.instantiate()
					get_parent().add_child(p)
					p.global_position = global_position + Vector2(0, -_bar_height() * 0.6)
					p.set("homing", 0.0)
					if p.has_method("launch"):
						p.launch(Vector2.RIGHT.rotated(-PI * (0.04 + 0.92 * i / float(n - 1))), dmg * 0.7)
				Game.sfx("bonfire", -4.0)
			if _t > 1.3:
				_end_move()
		"pull":
			if _player_alive() and _t < 2.2:
				var dir := signf(global_position.x - player.global_position.x)
				player.move_and_collide(Vector2(dir * 62.0 * delta, 0.0))
			if _t > 2.9:
				_end_move()
		"charge":
			if _t < 0.7:
				# ためる：少し下がって知らせる
				velocity.x = -facing * 30.0
				_move_x = float(facing)
			elif _t < 1.9 and not _move_flag:
				velocity.x = _move_x * 330.0
				_play("walk")
				sprite.speed_scale = 2.4
				if _player_alive() and absf(player.global_position.x - global_position.x) < 30.0 and absf(player.global_position.y - global_position.y) < 56.0:
					player.take_hit(dmg * 1.2, global_position.x - _move_x * 10.0, 260.0)
				if global_position.x <= arena_left + 4.0 or global_position.x >= arena_right - 4.0 or is_on_wall():
					_move_flag = true
					_t = 1.9
					Game.sfx("slam", -2.0)
					if _player_alive():
						player.shake(6.0)
			else:
				sprite.speed_scale = 1.0
				velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
				_play("idle")
				if _t > 2.7:
					_end_move()
		"dive":
			if _t < 0.5:
				modulate.a = 1.0 - _t / 0.5
			elif _t < 1.9:
				# 地面の下を、主人公の足もとへ追いかける
				modulate.a = 0.0
				if _player_alive():
					global_position.x = move_toward(global_position.x, player.global_position.x, 210.0 * delta)
				if not _move_flag and _t > 1.2:
					_move_flag = true
					BossHazard.make(get_parent(), global_position, "burst", dmg * 1.3, hazard_color, {"radius": 40.0, "warn": 0.7, "life": 0.3})
			else:
				if modulate.a < 1.0:
					modulate.a = 1.0
					collision_layer = 4
					sprite.play("slam" if sprite.sprite_frames.has_animation("slam") else "roar")
					Game.sfx("slam", 0.0)
					if _player_alive():
						player.shake(7.0)
				if _t > 2.8:
					_end_move()


func _end_move() -> void:
	_move = ""
	_cooldown = 0.5
	_enter(State.RECOVER)


func _cancel_move() -> void:
	if _move == "dive":
		modulate.a = 1.0
		collision_layer = 4
	sprite.speed_scale = 1.0
	_move = ""


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# 魔法のまもりが消えたら、また剣が効く
	if _ward_t > 0.0:
		_ward_t -= delta
		if _ward_t <= 0.0:
			magic_only = false
			_ward = null


## とんで来る体。着地の たたきつけが防御できない技なら、落ちる間は入れない（先に触れて 防御できてしまうため）
func _body_danger() -> float:
	if not _leaping or is_on_floor():
		return 0.0
	var slam := _find_attack("slam")
	if slam == null:
		return move_damage
	return slam.damage if not slam.unblockable or velocity.y < 0.0 else 0.0
