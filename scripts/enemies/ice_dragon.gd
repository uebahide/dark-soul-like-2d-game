class_name UnderIceDragon
extends Enemy
## 氷底の竜：王墓の氷の下にすむ、目のない大蛇の竜。体の前半分だけを 床から出して戦う。歩かない。
## ・かみつき（bite）は防御できる。つめ（claw。赤）は 床に氷のとげを走らせる（frost_spikes.gd）
## ・遠ぼえ（howl）で つららを落とす。床の輪から出る
## ・床へもぐり（dive）、背びれだけ見せて泳いでくる（swim）。床が大きくひび割れたら（crack。赤）真下から飛び出す（erupt）
## ・飛び出したあとは ぐったりする（tired）＝攻めどき
## 絵は tools/art/monsters/under_ice_dragon.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("氷底の竜")
@export var swim_speed := 165.0
@export var erupt_damage := 34.0
@export var spike_damage := 18.0
@export var icicle_damage := 17.0
@export var tired_time := 2.0
@export var open_bonus := 1.45
@export var howl_every := 9.0

const CRACK := 0.62
const REACH := 50.0         # 飛び出しが当たる幅（中心から左右へ）

var _mode := ""             # howl / dive / swim / crack / erupt / tired
var _count := 0
var _done := 0
var _howl_wait := 4.0
var _turn := 0.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_howl_wait = maxf(0.0, _howl_wait - delta)
	super._physics_process(delta)
	queue_redraw()


func is_under() -> bool:
	return state == State.SPECIAL and (_mode in ["swim", "crack"] or _mode == "dive" and _t > 0.4)


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_done = 0
	_enter(State.SPECIAL)
	sprite.play(anim)
	collision_layer = 0 if m in ["swim", "crack"] else 4


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	collision_layer = 4
	_enter(State.CHASE)
	sprite.play("idle")


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		if state != State.DEAD:
			collision_layer = 4
	super._ai(delta)


func _state_idle(delta: float) -> void:
	# 持ち場へ歩いて戻ったりはしない
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	_play("idle")
	if _sees_player():
		EnemyVoice.play(self, "alert")
		_enter(State.CHASE)


func _state_chase(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_play("idle")
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	if to.x * facing < -8.0 * _size:
		_turn += delta
		if _turn > 0.35:
			_turn = 0.0
			_set_facing(-facing)
	else:
		_turn = 0.0
	if _cooldown > 0.0 or absf(to.y) > sight_height or _turn > 0.0:
		return
	if _count >= 3 or dist > 150.0 * _size:
		_count = 0
		_set_mode("dive", "dive")
		Game.sfx("splash", -2.0)
	elif _howl_wait == 0.0:
		_howl_wait = howl_every
		_set_mode("howl", "howl")
		EnemyVoice.play(self, "attack", true)
	else:
		_count += 1
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)


func _state_attack(delta: float) -> void:
	var a := _attack
	super._state_attack(delta)
	if a.anim == "claw" and _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", -2.0)
		if _player_alive() and absf(player.global_position.x - global_position.x) < 240.0 * _size:
			player.shake(3.0)
		FrostSpikes.row(get_parent(), global_position + Vector2(facing * 122.0 * _size, 0), facing, 6, spike_damage * power * (1.4 if elite else 1.0), {"warn": 0.3})


## 泳いで行ける所か（壁とがけの前で止まる）
func _swim_ok(dir: float) -> bool:
	var from := global_position + Vector2(dir * 40.0, -10.0) * _size
	var space := get_world_2d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10), from, 1)).is_empty():
		return false
	return not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 26), 1)).is_empty()


func _do_mode(delta: float) -> void:
	if _mode != "swim":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _mode:
		"howl":
			if _done < 7 and _t >= 0.45 + _done * 0.13:
				var x := global_position.x + facing * 90.0
				if _player_alive():
					x = player.global_position.x + [0.0, 64.0, -64.0, 30.0, -100.0, 104.0, 0.0][_done]
				JudgingHand.make(get_parent(), Vector2(x, global_position.y), icicle_damage * power * (1.4 if elite else 1.0), JudgingHand.ICICLE)
				_done += 1
			if _t >= 1.6:
				_calm(0.5)
		"dive":
			if _t >= 0.62:
				_set_mode("swim", "swim")
		"swim":
			var dir := float(facing)
			if _player_alive():
				var dx := player.global_position.x - global_position.x
				dir = signf(dx) if absf(dx) > 6.0 * _size else 0.0
				if dir != 0.0:
					_set_facing(int(dir))
			velocity.x = move_toward(velocity.x, dir * swim_speed if dir != 0.0 and _swim_ok(dir) else 0.0, 900.0 * delta)
			var near := _player_alive() and absf(player.global_position.x - global_position.x) < 12.0 * _size
			if _t > 2.8 or _t > 0.7 and (near or not _swim_ok(dir)):
				_set_mode("crack", "swim")
				Game.sfx("clang", -4.0)
		"crack":
			visuals.position.x = sin(_t * 80.0) * 1.5
			if _t >= CRACK:
				visuals.position.x = 0.0
				_set_mode("erupt", "erupt")
				Game.sfx("slam", 1.0)
				EnemyVoice.play(self, "attack", true)
				if _player_alive():
					player.shake(6.0)
		"erupt":
			if _done == 0 and _t < 0.2 and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < REACH * _size and to.y > -130.0 * _size and to.y < 14.0 * _size:
					if player.take_hit(erupt_damage * power * (1.4 if elite else 1.0), global_position.x, 220.0, true):
						_done = 1
			if _t >= 0.5:
				_set_mode("tired", "tired")
		"tired":
			if _t >= tired_time:
				_howl_wait = minf(_howl_wait, 1.0)
				_calm(0.3)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if is_under():
		return false
	if state == State.SPECIAL and _mode == "tired":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


## ひるんでも 押されて動かない（床にうまっているので）。そのまま ぐったりする
func _on_stagger(_dir: float, _knockback: float) -> void:
	_set_mode("tired", "tired")


func _finish_death(dir: float) -> void:
	_mode = ""
	visuals.position.x = 0.0
	super._finish_death(dir)
	velocity = Vector2.ZERO


func _tell() -> float:
	if state == State.SPECIAL:
		return 0.0
	return super._tell()


# ---------- 飛び出す前の、床のひび割れ ----------
func _draw() -> void:
	if state != State.SPECIAL or _mode != "crack":
		return
	var k := clampf(_t / CRACK, 0.0, 1.0)
	var w := REACH * _size
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, w, Color(0.7, 0.1, 0.08, 0.25 + 0.4 * k))
	draw_arc(Vector2.ZERO, w, 0.0, TAU, 30, Color(1.0, 0.45, 0.35, 0.9), 4.0)
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		var a := (i - 4) / 4.0
		var from := Vector2(a * w * 0.15, -1)
		var mid := Vector2(a * w * 0.6 * k, 2.0 if i % 2 else -2.0)
		draw_polyline(PackedVector2Array([from, mid, Vector2(a * w * k, 0)]), Color(0.9, 1.0, 1.0, k), 1.6)
	for i in 6:
		var u := fmod(_t * 2.0 + i / 6.0, 1.0)
		draw_rect(Rect2(sin(i * 4.1) * w * 0.8, -u * 34.0, 3, 3), Color(0.8, 0.95, 1.0, 1.0 - u))
