class_name BellBishop
extends Boss
## 鐘の司教（第4ステージのボス）。大きな鐘を やどかりのように せおって、長い腕で はう。顔が弱点。鐘は かたくて、後ろから斬っても はじかれる。
##   長いうで（slash）・鐘ごと たおれこむ（slam。赤。波が左右へ走る）
##   鐘にこもって鳴らす（toll）：音の輪（sound_ring.gd）が3回広がる。盾で受けるか、ころがって くぐる。そのあと ぐったりする＝攻めどき
##   ころがる（roll。赤）：鐘にこもって部屋のはしまで ころがる。二段ジャンプか、ころがりで よける。かべに当たると ぐったりする
## 第2形態：鐘がくだけて、やせて背の高い体が立ち上がる。武器は鐘のついた杖
##   杖（slash）・消えて うしろから杖（blink）・小さな鐘が ならんで落ちる（bells。すきまに立つ）
##   まぼろし（choir）：3人にふえて順に鐘を鳴らす。影のある 本物を斬れば、全部きえて ぐったりする
## 絵は tools/art/monsters/bell_bishop.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

const BELL := preload("res://assets/sprites/bishop_bell.png")
const BRONZE := [Color(0.7, 0.5, 0.26), Color(0.42, 0.3, 0.18), Color(0.36, 0.56, 0.48), Color(0.95, 0.8, 0.5)]

@export_group("鐘の司教")
@export var ring_damage := 13.0
@export var roll_damage := 27.0
@export var roll_speed := 330.0
@export var bell_damage := 16.0
@export var daze_time := 1.8
@export var open_bonus := 1.35
@export var special_every := 6.0        ## 鐘にこもる技・まぼろしの技を出す間隔（秒）

const RING_AT := [0.55, 1.1, 1.65]
const ROLL_AT := 0.65
const CHOIR_AT := 1.35                  # まぼろしの技で、鐘を鳴らしはじめるまで

var _behind := 0.0
var _special := 4.0
var _last := ""
var _last_special := ""
var _count := 0
var _hit := false
var _breaking := false
var _shards: Array = []
var _shard_t := 9.0
static var _hinted := false


func _ready() -> void:
	super._ready()
	$Shape.shape = $Shape.shape.duplicate()


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()
	if _shard_t < 1.6:
		_shard_t += delta
		for s in _shards:
			s[1].y += 520.0 * delta
			s[0] += s[1] * delta
			if s[0].y > -2.0:
				s[0].y = -2.0
				s[1] *= Vector2(0.45, -0.3)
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


func _bar_height() -> float:
	return 100.0


# ---------- ふだんの動きと、技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	# せおった鐘が重いので、第1形態は ふりむくのが おそい
	if to * facing < -6.0:
		_behind += delta
		if _behind > (0.55 if phase == 1 else 0.15):
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > (84.0 if phase == 1 else 70.0) and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.7), 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor():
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
	if _special <= 0.0:
		var s: Array = ["toll", "roll"] if phase == 1 else ["choir", "bells"]
		s.erase(_last_special)
		_last_special = s.pick_random()
		_special = special_every * (1.0 if phase == 1 else 0.85)
		return _last_special
	if _behind > 0.0:
		return ""
	var list: Array[String] = []
	if dist < _find_attack("slash").use_range:
		list.append("slash")
	if phase == 1 and dist < _find_attack("slam").use_range:
		list.append("slam")
	if phase >= 2:
		list.append("blink")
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
		Game.sfx("clang", -2.0)
		if _player_alive():
			player.shake(6.0)
		_spawn_shockwaves()


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_hit = false
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"toll", "roll":
			sprite.play("toll")
			Game.sfx("clang", -6.0)
			if not _hinted:
				_hinted = true
				Game.banner.emit("鐘にこもった", "音の輪は、盾で受けるか ころがって くぐる", Color(1.0, 0.85, 0.5))
		"daze":
			sprite.play("daze")
		"bells":
			sprite.play("cast_2")
			EnemyVoice.play(self, "attack", true)
		"blink", "choir":
			Game.sfx("magic", -6.0)


func _do_move(delta: float) -> void:
	if _move != "roll":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"toll":
			_tuck_look()
			if _count < 3 and _t >= RING_AT[_count]:
				_count += 1
				SoundRing.make(get_parent(), global_position + Vector2(0, -34) * _size, ring_damage * power)
				if _player_alive():
					player.shake(2.5)
			if _t >= RING_AT[2] + 0.45:
				_start_move("daze")
		"roll": _roll(delta)
		"daze":
			if _t >= daze_time:
				_end_move()
		"bells": _bells()
		"blink": _blink()
		"choir": _choir()


## 鐘の中：手だけが ふちから出て、鳴るたびに ゆれる
func _tuck_look() -> void:
	sprite.pause()
	sprite.frame = 0 if _t < 0.1 else (1 if _t < 0.25 else 2 + int(_t * 10.0) % 4)


func _roll(delta: float) -> void:
	if _t < ROLL_AT:
		_tuck_look()
		if _player_alive():
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
		return
	if not _move_flag:
		_move_flag = true
		sprite.play("roll")
		Game.sfx("swing_heavy", 0.0)
	velocity.x = move_toward(velocity.x, facing * roll_speed, 1100.0 * delta)
	if not _hit and _player_alive():
		var to := player.global_position - global_position
		if absf(to.x) < 34.0 * _size and to.y > -76.0 * _size and to.y < 16.0 * _size:
			_hit = player.take_hit(roll_damage * power, global_position.x - facing * 10.0, 250.0, true)
	var end := (facing > 0 and global_position.x >= arena_right - 34.0) or (facing < 0 and global_position.x <= arena_left + 34.0) or is_on_wall()
	if end or _t > ROLL_AT + 2.4:
		velocity.x = 0.0
		Game.sfx("slam", 0.0)
		Game.sfx("clang", 0.0)
		if _player_alive():
			player.shake(7.0)
		_set_facing(-facing)
		_start_move("daze")


## 小さな鐘が、こちらがわから むこうがわへ ならんで落ちる。1つは主人公の真上に来る
func _bells() -> void:
	if not _move_flag and _t >= 0.45:
		_move_flag = true
		var gap := 62.0
		var x := player.global_position.x if _player_alive() else global_position.x
		while x - gap > arena_left:
			x -= gap
		var i := 0
		var n := int((arena_right - x) / gap) + 1
		while x < arena_right:
			var h := JudgingHand.make(get_parent(), Vector2(x, global_position.y), bell_damage * power, BELL)
			h.delay = (i if facing > 0 else n - i) * 0.13
			x += gap
			i += 1
	if _t >= 1.5:
		_end_move()


## 消えて、主人公の うしろに現れて 杖をふる
func _blink() -> void:
	visuals.modulate.a = clampf(absf(_t - 0.26) / 0.26, 0.0, 1.0)
	if not _move_flag and _t >= 0.26:
		_move_flag = true
		if _player_alive():
			var side := -player.facing
			var x := player.global_position.x + side * 78.0
			if x < arena_left + 16.0 or x > arena_right - 16.0:
				x = player.global_position.x - side * 78.0
			global_position.x = x
			_set_facing(1 if player.global_position.x >= x else -1)
	if _t >= 0.52:
		_end_move()
		_cooldown = 0.0
		_begin(_find_attack("slash"))


## まぼろし：3か所に現れて、順に鐘を鳴らす
func _choir() -> void:
	if _t < 0.3:
		visuals.modulate.a = 1.0 - _t / 0.3
		return
	if not _move_flag:
		_move_flag = true
		var spots := [lerpf(arena_left, arena_right, 0.14), lerpf(arena_left, arena_right, 0.5), lerpf(arena_left, arena_right, 0.86)]
		var me := randi() % 3
		_count = me
		for i in 3:
			var look := 1
			if _player_alive():
				look = 1 if player.global_position.x >= spots[i] else -1
			if i == me:
				global_position.x = spots[i]
				_set_facing(look)
				continue
			var f := BellPhantom.new()
			f.frames = sprite.sprite_frames
			f.offset = sprite.position + sprite.offset
			f.facing = look
			f.ring_at = CHOIR_AT + i * 0.4
			f.damage = ring_damage * power * 0.85
			get_parent().add_child(f)
			f.global_position = Vector2(spots[i], global_position.y)
		sprite.play("cast_2")
	visuals.modulate.a = minf(1.0, (_t - 0.3) / 0.25)
	var at := 0.3 + CHOIR_AT + _count * 0.4
	if _t < at and sprite.frame >= 5:
		sprite.frame = 2
	if _t >= at and not _hit:
		_hit = true
		SoundRing.make(get_parent(), global_position + Vector2(facing * 20.0, -70.0) * _size, ring_damage * power, 190.0)
	if _t >= 0.3 + CHOIR_AT + 1.3:
		_end_move()


func _clear_phantoms() -> void:
	for f in get_tree().get_nodes_in_group("bell_phantoms"):
		f.vanish()


func _cancel_move() -> void:
	super._cancel_move()
	visuals.modulate.a = 1.0
	_clear_phantoms()


func _end_move() -> void:
	super._end_move()
	visuals.modulate.a = 1.0


# ---------- 第2形態 ----------
func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	if new_phase != 2:
		return
	_breaking = true
	_special = 3.0
	sprite.play("shatter")
	Game.sfx("clang", 4.0)
	var box := $Shape.shape as RectangleShape2D
	box.size = Vector2(26, 92)
	$Shape.position.y = -46.0
	_shards.clear()
	for i in 34:
		_shards.append([Vector2(randf_range(-60, 20) * facing, randf_range(-118, -40)), Vector2(randf_range(-170, 170), randf_range(-230, 10)), BRONZE.pick_random(), randf_range(2.0, 6.0)])
	_shard_t = 0.0


func _boss_roar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _t >= (1.5 if _breaking else 0.9):
		_breaking = false
		_enter(State.CHASE)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"":
			return super._tell()
		"toll":
			left = RING_AT[0] - _t
		"roll":
			left = ROLL_AT - _t
		"choir":
			left = 0.3 + CHOIR_AT + _count * 0.4 - _t
	return 0.35 + 0.4 * (1.0 - left / 0.32) if left > 0.0 and left < 0.32 else 0.0


func _tell_red() -> bool:
	return _move == "roll" if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "daze"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if not active or state == State.SPECIAL:
		return false
	if _move in ["blink", "choir"] and visuals.modulate.a < 0.5:
		return false
	if is_open():
		damage *= open_bonus
	elif phase == 1 and state != State.HURT:
		if _move in ["toll", "roll"]:
			damage *= 0.1
			poise_damage = 0.0
			Game.sfx("clang", -1.0)
		elif (from_x - global_position.x) * facing < 0.0:
			damage *= 0.25
			poise_damage = 0.0
			Game.sfx("clang", -3.0)
	var found := _move == "choir" and _t > 0.5
	var hit := super.take_hit(damage, from_x, poise_damage, knockback)
	if hit and found and _move == "choir" and state != State.DEAD and state != State.SPECIAL:
		_cancel_move()
		_start_move("daze")
		Game.sfx("clang", 0.0)
	return hit


# ---------- 影と、くだけた鐘 ----------
func _draw() -> void:
	if state != State.DEAD:
		draw_set_transform(Vector2(-8 * facing if phase == 1 else 0, -1), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, (58.0 if phase == 1 else 34.0) * _size, Color(0, 0, 0, 0.45 * visuals.modulate.a))
		draw_set_transform(Vector2.ZERO)
	if _shard_t < 1.6:
		for i in _shards.size():
			var s: Array = _shards[i]
			var r: Vector2 = Vector2.from_angle(_shard_t * 6.0 + i) * float(s[3])
			draw_colored_polygon(PackedVector2Array([s[0] + r, s[0] + r.orthogonal() * 0.7, s[0] - r * 0.8]), Color(s[2], clampf((1.6 - _shard_t) * 2.0, 0.0, 1.0)))
