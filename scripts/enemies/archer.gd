class_name BoneArcher
extends Enemy
## 骨の弓の射手（弓兵）：布をかぶせられた死体。自分の背骨とあばらの弓で、自分の背中にささった矢をぬいて撃つ。
## ・ねらい撃ち（aim）：黄色い線でねらう。線が太く光ったら向きが決まり、すぐ速い矢が来る（防御できる）
## ・矢の雨（sky）：空へ撃つと、地面に赤い印が出て、少しあとに矢が落ちてくる（arrow_rain.gd。防御できない）
## ・近づかれると、ぬいた矢でつきさして（stab）、後ろへとびのきながら撃つ（hop）
## ・背中の矢の数が、残りの矢の数。なくなると、胸の中から矢をさがす間（empty）すきだらけ＝攻めどき
## 絵は tools/art/monsters/archer.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("射手")
@export var arrow_damage := 17.5        ## 矢のダメージ
@export var arrow_speed := 390.0        ## 矢の速さ
@export var rain_damage := 14.0         ## 矢の雨 1本のダメージ
@export var ammo_max := 4               ## 背中の矢の数（絵は4本まで）
@export var aim_time := 1.0             ## ねらいはじめてから撃つまでの秒数
@export var lock_time := 0.3            ## 撃つ何秒前に、向きが決まるか（この間によける）
@export var empty_time := 2.2           ## 矢をさがしている秒数
@export var empty_bonus := 1.5          ## その間に受けるダメージの倍率
@export var near := 90.0                ## これより近いと、後ろへ下がる

const ARROW := preload("res://assets/sprites/bone_arrow.png")

var ammo := 4
var _mode := ""             # aim / loose / sky / pull / hop / empty / refill
var _aim := Vector2.RIGHT
var _shot_done := false
var _line: Line2D


func _ready() -> void:
	super._ready()
	ammo = ammo_max
	combo_chance = 0.0
	roam = 30.0
	_line = Line2D.new()
	_line.width = 1.0
	_line.z_index = 3
	_line.visible = false
	add_child(_line)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_sync_ammo()


# ---------- 背中の矢の数に合わせた絵 ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _hold_pose(anim):
		return
	if _base() != anim:
		sprite.play(anim)


func _ammo_look() -> String:
	return "" if ammo >= 3 else ("_2" if ammo >= 1 else "_0")


## 残りの矢の数の絵（4・3本＝名前だけ、2・1本＝_2、なし＝_0）に、とちゅうのコマのまま取りかえる
func _sync_ammo() -> void:
	var want := _base() + _ammo_look()
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


# ---------- 動き ----------
func _set_mode(m: String) -> void:
	_mode = m
	_shot_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_line.visible = false
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_line.visible = false
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)
	if ammo <= 0:
		_set_mode("empty")
		EnemyVoice.play(self, "hurt")
		return
	if _cooldown == 0.0 and absf(to.y) < sight_height and is_on_floor():
		if dist < 40.0 and absf(to.y) < 40.0:
			_start_attack(attacks[0])
		elif dist > 80.0 and randf() < 0.35 and _open_sky():
			_set_mode("sky")
			EnemyVoice.play(self, "attack")
		else:
			_set_mode("aim")
			EnemyVoice.play(self, "attack")
		return
	# 近いと下がり、遠いと寄る
	var want := 0.0
	if dist < near and _room_behind(16.0):
		want = -float(facing)
	elif dist > 170.0 and _can_walk(float(facing)):
		want = float(facing)
	velocity.x = move_toward(velocity.x, want * move_speed, 500.0 * delta)
	_play("walk" if want != 0.0 else "idle")


func _do_mode(delta: float) -> void:
	if _mode != "hop":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"aim":
			if not _player_alive():
				_calm(0.5)
				return
			var locked := _t > aim_time - lock_time
			if not locked:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_aim = _aim_at_player()
			_show_line(locked)
			if _t >= aim_time:
				_line.visible = false
				_fire(_aim)
				_set_mode("loose")
		"loose":
			if _t >= 0.35:
				_after_shot()
		"sky":
			if _t >= 0.62 and not _shot_done:
				_shot_done = true
				ammo -= 1
				Game.sfx("arrow", -6.0)
				_rain()
			if _t >= 0.95:
				_after_shot()
		"pull":
			if _t >= 0.55:
				_calm(attack_cooldown)
		"hop":
			if _t >= 0.24 and not _shot_done and _player_alive():
				_shot_done = true
				if ammo > 0:
					_fire(_aim_at_player())
			if _t > 0.15 and is_on_floor():
				velocity.x = 0.0
				_after_shot()
		"empty":
			if _t >= empty_time:
				_set_mode("refill")
				ammo = ammo_max
				Game.sfx("hit", -12.0)
		"refill":
			if _t >= 0.35:
				_calm(0.3)


## 撃ったあと：矢が残っていれば、背中から1本ぬく
func _after_shot() -> void:
	if ammo > 0:
		_set_mode("pull")
	else:
		_calm(0.2)


func _state_attack(delta: float) -> void:
	super._state_attack(delta)
	if state == State.RECOVER:
		_hop_or_rest()


func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	if _t >= hurt_time:
		_hop_or_rest()


## 後ろに場所があれば、とびのきながら撃つ
func _hop_or_rest() -> void:
	if _player_alive() and is_on_floor() and _room_behind(44.0) and _room_behind(76.0) and absf(player.global_position.x - global_position.x) < near:
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
		_set_mode("hop")
		velocity = Vector2(-facing * 165.0, -175.0)
	else:
		_calm(0.6)


# ---------- 撃つ ----------
func _muzzle() -> Vector2:
	return global_position + Vector2(facing * shot_offset.x, shot_offset.y) * _size


func _aim_at_player() -> Vector2:
	var aim := (player.global_position + Vector2(0, -17) - _muzzle()).normalized()
	aim.x = facing * maxf(absf(aim.x), 0.5)
	return aim.normalized()


func _fire(aim: Vector2) -> void:
	ammo -= 1
	var p := projectile.instantiate()
	p.speed = arrow_speed
	get_parent().add_child(p)
	p.global_position = _muzzle()
	var s := p.get_node_or_null("Sprite") as Sprite2D
	if s != null:
		s.texture = ARROW
		s.scale = Vector2(0.5, 0.5)      # 2倍細かい絵
	p.launch(aim, arrow_damage * power * (1.4 if elite else 1.0))
	Game.sfx("arrow", -4.0)


## ねらいの線。向きが決まると、太く明るくなる
func _show_line(locked: bool) -> void:
	var from := _muzzle()
	var q := PhysicsRayQueryParameters2D.create(from, from + _aim * 420.0, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	var end: Vector2 = from + _aim * 420.0 if hit.is_empty() else hit.position
	_line.points = PackedVector2Array([from - global_position, end - global_position])
	_line.width = 2.0 if locked else 1.0
	_line.default_color = Color(1.0, 0.88, 0.5, 0.9) if locked else Color(1.0, 0.75, 0.3, 0.2 + 0.25 * _t)
	_line.visible = _t > 0.2


func _rain() -> void:
	if not _player_alive():
		return
	var n := 5 if elite else 3
	for i in n:
		var x := player.global_position.x + player.velocity.x * 0.35 + (i - (n - 1) / 2.0) * 34.0
		ArrowRain.make(get_parent(), Vector2(x, player.global_position.y - 6.0), rain_damage * power * (1.4 if elite else 1.0), i * 0.09)


## 主人公の頭の上が、ひらけているか（天井の低い所では、矢の雨は使わない）
func _open_sky() -> bool:
	for at in [player.global_position, global_position]:
		var q := PhysicsRayQueryParameters2D.create(at + Vector2(0, -30), at + Vector2(0, -120), 1)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## 後ろへ d ドット下がっても、落ちたり かべにぶつかったりしないか
func _room_behind(d: float) -> bool:
	var x := global_position.x - facing * d
	var space := get_world_2d().direct_space_state
	var wall := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -12), Vector2(x, global_position.y - 12.0), 1)
	if not space.intersect_ray(wall).is_empty():
		return false
	var down := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 10.0), Vector2(x, global_position.y + 14.0), 9)
	return not space.intersect_ray(down).is_empty()


# ---------- ダメージ・合図 ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "empty":
		damage *= empty_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "aim" and _t > aim_time - lock_time:
		return 0.35 + 0.4 * (_t - aim_time + lock_time) / lock_time
	return super._tell()
