class_name DrownedWarden
extends Boss
## 溺れた獄長（第3ステージのボス）。水の入った鉄のかぶとの中で、顔だけがただよっている。武器は くさりのついた いかり。
##   なぎはらい（slash）・ふりおろし（slam。赤。波が左右へ走る）
##   いかり投げ（throw）：まっすぐ とんできて、床をひきずって もどる。もどりは ジャンプでこえる
##   水門（valve）：腰の輪を回して、部屋に水を入れる（dungeon_flood.gd）。流れで押される
##   もぐる（sub）：水がある間だけ。波紋が主人公を追い、止まって あわ立ったところから つき上げる（赤）。そのあと ひざをつく＝攻めどき
## 第2形態：かぶとが割れて、首からウナギがはい出す。3回つづけてかむ（eels）。もぐるのは2回つづけて
## 絵は tools/art/monsters/drowned_warden.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

const ANCHOR := preload("res://assets/sprites/warden_anchor.png")

@export_group("溺れた獄長")
@export var throw_damage := 24.0
@export var throw_range := 235.0
@export var rise_damage := 32.0
@export var eel_damage := 15.0
@export var flood_every := 17.0         ## 何秒ごとに水を入れるか
@export var flood_time := 11.0
@export var kneel_time := 1.6
@export var open_bonus := 1.35

const THROW_AT := 0.42
const EEL_AT := [0.32, 0.54, 0.76]
const SINK := 0.36
const FOLLOW := 1.15                    # 波紋が追う秒数
const BUBBLE := 0.6                    # 止まってから つき上げるまで

var _behind := 0.0
var _flood_cool := 4.0
var _flood: DungeonFlood = null
var _throw_cool := 0.0
var _last := ""
var _dives := 0
var _hits := [false, false, false]
var _anchor := Vector2.ZERO             # 投げた いかりの場所（自分から見て）
var _anchor_on := false
var _back := false
static var _hinted := false


func _physics_process(delta: float) -> void:
	if active:
		_flood_cool -= delta
		_throw_cool -= delta
	super._physics_process(delta)
	_sync_look()
	queue_redraw()


# ---------- 第2形態の絵 ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_2" if phase >= 2 else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		var on := sprite.is_playing()
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)
		if not on:
			sprite.pause()


# ---------- ふだんの動きと、技えらび ----------
func _flooded() -> bool:
	return is_instance_valid(_flood) and _flood.depth() > 0.6


func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind > 0.18:
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 74.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.4), 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	var m := _choose(dist)
	if m == "":
		return
	_last = m
	if m in ["slash", "slam"]:
		_begin(_find_attack(m))
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	if _flood_cool <= 0.0 and not is_instance_valid(_flood):
		return "valve"
	var list: Array[String] = []
	if _flooded() and _last != "sub":
		return "sub"
	for a in attacks:
		if dist <= a.use_range:
			list.append(a.anim)
	if phase >= 2 and dist < 120.0 * _size:
		list.append("eels")
	if dist > 95.0 * _size and dist < throw_range + 20.0 and _throw_cool <= 0.0:
		list.append("throw")
	if list.size() > 1:
		list.erase(_last)
	return list.pick_random() if not list.is_empty() else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _boss_attack(delta: float) -> void:
	var a := _attack
	super._boss_attack(delta)
	if state == State.ATTACK and a.anim == "slam" and _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", 0.0)
		if _player_alive():
			player.shake(6.0)
		_spawn_shockwaves()


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_back = false
	_hits = [false, false, false]
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"throw":
			sprite.play("throw")
			_throw_cool = 5.0
			_anchor_on = false
		"valve":
			sprite.play("valve")
			Game.sfx("clang", -4.0)
		"sub":
			sprite.play("dive")
			_dives = 1 if phase == 1 else 2
			Game.sfx("slam", -8.0)
		"eels":
			sprite.play("eels_2")
			EnemyVoice.play(self, "attack", true)
		"kneel":
			sprite.play("kneel")


func _do_move(delta: float) -> void:
	if _move != "sub":
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	match _move:
		"throw": _throw(delta)
		"valve":
			if _t >= 1.0:
				_flood_cool = flood_every * (1.0 if phase == 1 else 0.75)
				_flood = DungeonFlood.make(get_parent(), arena_left - 24.0, arena_right + 24.0, global_position.y, flood_time)
				Game.sfx("slam", -4.0)
				if not _hinted:
					_hinted = true
					Game.banner.emit("水が 流れこんでくる", "あわ立った場所から はなれる", Color(0.6, 0.95, 1.0))
				_last = ""
				_end_move()
				_cooldown = 1.3
		"sub": _submerge(delta)
		"eels":
			for i in 3:
				if _t >= EEL_AT[i] and _t - delta < EEL_AT[i]:
					Game.sfx("swing", -3.0)
				if _t >= EEL_AT[i] and _t < EEL_AT[i] + 0.1 and not _hits[i] and _player_alive():
					var to := player.global_position - global_position
					if to.x * facing > -10.0 * _size and to.x * facing < 128.0 * _size and absf(to.y) < 70.0 * _size:
						_hits[i] = true
						player.take_hit(eel_damage * power, global_position.x, 90.0)
			if _t >= 1.1:
				_end_move()
		"kneel":
			if _t >= kneel_time:
				_end_move()


## いかりを投げる → 床をひきずって もどす
func _throw(delta: float) -> void:
	if _t < THROW_AT:
		return
	if not _anchor_on:
		if _back:
			if _t >= THROW_AT + 0.35:
				_end_move()
			return
		_anchor_on = true
		_anchor = Vector2(46.0, -58.0) * _size
		Game.sfx("swing_heavy", 0.0)
	if not _back:
		_anchor.x += 540.0 * delta
		_anchor.y = move_toward(_anchor.y, -20.0, 130.0 * delta)
		var x := global_position.x + _anchor.x * facing
		if _anchor.x >= throw_range or x < arena_left - 10.0 or x > arena_right + 10.0:
			_back = true
			_t = THROW_AT + 0.01
			Game.sfx("slam", -5.0)
	else:
		if _t < THROW_AT + 0.35:         # ささって、少し止まる
			return
		_anchor.y = -14.0
		_anchor.x -= 330.0 * delta
		sprite.frame = 6
		if _anchor.x <= 40.0 * _size:
			_anchor_on = false
			_t = THROW_AT
			return
	var i := 1 if _back else 0
	if not _hits[i] and _player_alive():
		var to := player.global_position - (global_position + Vector2(_anchor.x * facing, 0.0))
		if absf(to.x) < 25.0 * _size and to.y > (-26.0 if _back else -90.0 * _size) and to.y < 16.0 * _size:
			# 投げるときは前から、もどるときは後ろから当たる
			_hits[i] = player.take_hit(throw_damage * power * (0.8 if _back else 1.0), global_position.x + _anchor.x * facing * (2.0 if _back else 0.0), 190.0)


## 水にもぐる → 波紋が追う → つき上げる
func _submerge(delta: float) -> void:
	if _t < SINK:
		return
	if _t < SINK + FOLLOW + BUBBLE:
		if visuals.visible:
			visuals.visible = false
			collision_layer = 0
		var go := 0.0
		if _t < SINK + FOLLOW and _player_alive():
			go = clampf((player.global_position.x - global_position.x) * 7.0, -230.0, 230.0)
		velocity.x = go
		return
	velocity.x = 0.0
	if not visuals.visible:
		visuals.visible = true
		collision_layer = 4
		if _player_alive():
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
		sprite.play("rise")
		Game.sfx("slam", 0.0)
		EnemyVoice.play(self, "attack", true)
		if _player_alive():
			player.shake(5.0)
	var u := _t - (SINK + FOLLOW + BUBBLE)
	if u < 0.24 and not _hits[0] and _player_alive():
		var to := player.global_position - global_position
		if absf(to.x) < 30.0 * _size and to.y < 16.0 * _size and to.y > -115.0 * _size:
			_hits[0] = player.take_hit(rise_damage * power, global_position.x, 230.0, true)
	if u >= 0.62:
		_dives -= 1
		if _dives > 0:
			_hits[0] = false
			_t = 0.0
			sprite.play("dive")
			Game.sfx("slam", -8.0)
		else:
			_start_move("kneel")


func _surface() -> void:
	visuals.visible = true
	if state != State.DEAD:
		collision_layer = 4


func _cancel_move() -> void:
	super._cancel_move()
	_anchor_on = false
	_surface()


func _end_move() -> void:
	super._end_move()
	_anchor_on = false
	_surface()


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"throw":
			left = THROW_AT - _t if not _back and not _anchor_on else -1.0
		"eels":
			left = EEL_AT[0] - _t
		_:
			return super._tell() if _move == "" else 0.0
	return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0


func _tell_red() -> bool:
	return _move == "" and super._tell_red()


func is_open() -> bool:
	return _move == "kneel"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "sub" and not visuals.visible:
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


# ---------- いかりと波紋 ----------
func _draw() -> void:
	if _anchor_on:
		var hand := Vector2(44.0 * facing, -72.0) * _size
		var at := Vector2(_anchor.x * facing, _anchor.y)
		var n := int(hand.distance_to(at) / 5.0)
		for i in n:
			var q := hand.lerp(at, float(i) / n) + Vector2(0, sin(PI * i / n) * (10.0 if _back else 3.0))
			draw_rect(Rect2(q.round(), Vector2(4, 2) if i % 2 else Vector2(3, 3)), Color(0.36, 0.34, 0.35) if i % 2 else Color(0.22, 0.2, 0.22))
		draw_set_transform(at, 0.0, Vector2(facing, 1.0))
		draw_texture(ANCHOR, Vector2(-7, -32), Color(0.62, 0.6, 0.62))
		draw_set_transform(Vector2.ZERO)
	if _move == "sub" and not visuals.visible:
		var red := _t >= SINK + FOLLOW
		draw_set_transform(Vector2(0, -12), 0.0, Vector2(1.0, 0.28))
		for i in 3:
			var k := fmod(_t * 1.6 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 8.0 + 34.0 * k, 0.0, TAU, 36, Color(1.0, 0.35, 0.3, 1.0 - k) if red else Color(0.85, 1.0, 1.0, 1.0 - k), 3.0)
		draw_set_transform(Vector2.ZERO)
		if red:
			for i in 14:
				var u := fmod(_t * 2.4 + i * 0.37, 1.0)
				draw_circle(Vector2(sin(i * 7.3) * 26.0, -8.0 - 26.0 * u), 1.0 + 1.6 * (1.0 - u), Color(0.8, 1.0, 1.0, 0.9 * (1.0 - u)))
