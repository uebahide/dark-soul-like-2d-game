class_name ForgeGiant
extends Boss
## 火床の巨人（第5ステージのボス）。胸が炉、せなかが煙突になった大男。右うでの先は 金とこと とけあった大槌。
##   なぎはらい（slash）・ふりおろし（slam。赤。火の波が左右へ走る）
##   煙突（chimney）：うずくまって、せなかの煙突から火の玉をふき上げる。落ちた所が燃える
##   ふいご（bellows。赤）：息をすいこんで引きよせ、胸の炉から炎をはく。後ろへ回るか、遠くへ はなれる。はいたあとは火が弱まって ひざをつく＝攻めどき
## 第2形態：胸の鉄ごうしが ふきとび、心臓が見える（前からの攻撃がよく効く）
##   床わり（plunge）：槌を床につきさすと、床が しま模様に ふき出す。1回目に光らなかった所が2回目に光る
##   大とび（leap。赤）：とび上がって、主人公の上に落ちてくる
## 絵は tools/art/monsters/forge_giant.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("火床の巨人")
@export var fire_damage := 9.0
@export var blast_damage := 28.0
@export var pillar_damage := 20.0
@export var leap_damage := 34.0
@export var special_every := 6.5
@export var kneel_time := 1.9
@export var open_bonus := 1.35
@export var heart_bonus := 1.15         ## 第2形態で、前から当てたときのダメージの倍率

const INHALE := 1.0
const BLAST := 0.85
const REACH := 178.0
const PLUNGE_AT := 0.6
const JUMP_AT := 0.4
const AIR := 0.9
const IRON := [Color(0.42, 0.4, 0.44), Color(0.26, 0.24, 0.28), Color(1.0, 0.55, 0.2), Color(0.5, 0.28, 0.2)]

var _behind := 0.0
var _special := 4.0
var _last := ""
var _last_special := ""
var _count := 0
var _hit := false
var _breaking := false
var _shards: Array = []
var _shard_t := 9.0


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
	return 120.0


# ---------- ふだんの動きと、技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind > (0.4 if phase == 1 else 0.2):
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 78.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.5), 400.0 * delta)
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
	if _special <= 0.0 and _behind == 0.0:
		var s: Array = ["chimney", "bellows"] if phase == 1 else ["bellows", "plunge", "chimney"]
		s.erase(_last_special)
		_last_special = s.pick_random()
		_special = special_every * (1.0 if phase == 1 else 0.8)
		return _last_special
	if _behind > 0.0:
		return ""
	var list: Array[String] = []
	for a in attacks:
		if dist <= a.use_range:
			list.append(a.anim)
	if phase >= 2 and dist > 110.0 * _size:
		list.append("leap")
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
		_quake()


func _quake() -> void:
	Game.sfx("slam", 2.0)
	if _player_alive():
		player.shake(7.0)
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
		"chimney":
			sprite.play("chimney")
			Game.sfx("bonfire", -3.0)
		"bellows":
			sprite.play("bellows")
			sprite.pause()
			EnemyVoice.play(self, "alert", true)
			call_out("息を すいこんでいる", "炎が来る。後ろへ回るか、はなれる", Color(1.0, 0.75, 0.4))
		"plunge":
			sprite.play("plunge_2")
			EnemyVoice.play(self, "attack", true)
		"leap":
			sprite.play("leap_2")
			sprite.pause()
		"kneel":
			sprite.play("stagger")


func _do_move(delta: float) -> void:
	if _move != "leap":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"chimney": _chimney()
		"bellows": _bellows(delta)
		"plunge": _plunge()
		"leap": _leap()
		"kneel":
			if _t >= kneel_time:
				_end_move()


## 火の玉を ふき上げる。主人公のまわりに ばらばらと落ちる
func _chimney() -> void:
	var n := 7 if phase == 1 else 10
	if _count < n and _t >= 0.6 + _count * 0.15:
		var from := global_position + Vector2(-facing * (6.0 if _count % 2 else 20.0), -136.0)
		var x := global_position.x
		if _player_alive():
			x = player.global_position.x + [0.0, 56.0, -56.0, 28.0, -84.0, 84.0, 0.0, -28.0, 110.0, -110.0][_count % 10]
		x = clampf(x, arena_left, arena_right)
		var up := -190.0 - _count % 3 * 25.0
		var air := (-up + sqrt(up * up + 2.0 * 520.0 * 136.0)) / 520.0 + 0.12
		FirePatch.make(get_parent(), from, fire_damage * power, {"width": 15.0, "life": 2.0, "vel": Vector2((x - from.x) / air, up)})
		Game.sfx("bonfire", -9.0)
		_count += 1
	if _t >= 0.6 + n * 0.15 + 0.5:
		_end_move()


func _bellows(delta: float) -> void:
	sprite.frame = mini(3, int(_t / INHALE * 4.0)) if _t < INHALE else 4 + int(_t * 9.0) % 4
	if _t < INHALE:
		if _player_alive():
			var to := player.global_position.x - global_position.x
			if _t < INHALE - 0.35:
				_set_facing(1 if to >= 0.0 else -1)
			if absf(to) > 50.0 * _size and absf(to) < 300.0 * _size:
				player.move_and_collide(Vector2(-signf(to) * 58.0 * delta, 0.0))
		return
	if _t - delta < INHALE:
		Game.sfx("roar", 0.0)
		Game.sfx("bonfire", 2.0)
	if _t < INHALE + BLAST:
		if _player_alive():
			player.shake(2.0)
			var to := player.global_position - global_position
			var far := REACH * _size * clampf((_t - INHALE) / 0.2, 0.2, 1.0)
			if not _hit and to.x * facing > 4.0 * _size and to.x * facing < far and to.y > -100.0 * _size and to.y < 16.0 * _size:
				_hit = player.take_hit(blast_damage * power, global_position.x, 240.0, true)
		return
	for i in 3:
		FirePatch.make(get_parent(), global_position + Vector2(facing * (80.0 + i * 38.0), 0), fire_damage * power, {"width": 14.0, "life": 1.6, "warn": 0.1})
	_start_move("kneel")


## 槌を床につきさす：床が しま模様に、2回にわけて ふき出す
func _plunge() -> void:
	if not _move_flag and _t >= PLUNGE_AT:
		_move_flag = true
		_quake_soft()
		var x := arena_left + 22.0
		var i := 0
		while x < arena_right:
			LavaPillar.make(get_parent(), Vector2(x, global_position.y), pillar_damage * power, {"warn": 0.85 if i % 2 == 0 else 1.75})
			x += 46.0
			i += 1
	if _t >= PLUNGE_AT + 2.3:
		_end_move()


func _quake_soft() -> void:
	Game.sfx("slam", 0.0)
	if _player_alive():
		player.shake(6.0)


func _leap() -> void:
	if _t < JUMP_AT:
		sprite.frame = 0
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 1
		Game.sfx("swing_heavy", 0.0)
		var x := global_position.x + facing * 120.0
		if _player_alive():
			x = player.global_position.x
		x = clampf(x - facing * 30.0 * _size, arena_left + 30.0, arena_right - 30.0)
		velocity = Vector2((x - global_position.x) / AIR, -gravity * AIR * 0.5)
		return
	if _t > JUMP_AT + 0.2 and is_on_floor() and _count == 0:
		_count = 1
		velocity.x = 0.0
		sprite.play("slam_2")
		sprite.frame = 6
		sprite.pause()
		_quake()
		if _player_alive():
			var to := player.global_position - global_position
			if absf(to.x + facing * -26.0 * _size) < 72.0 * _size and absf(to.y) < 46.0 * _size:
				player.take_hit(leap_damage * power, global_position.x, 250.0, true)
		_t = 10.0
	if _count == 1 and _t > 10.8:
		_end_move()


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


# ---------- 第2形態 ----------
func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	if new_phase != 2:
		return
	_breaking = true
	_special = 2.0
	_last_special = "bellows"
	sprite.play("shatter")
	Game.sfx("clang", 4.0)
	_shards.clear()
	for i in 26:
		_shards.append([Vector2(randf_range(0, 40) * facing, randf_range(-100, -64)), Vector2(randf_range(20, 230) * facing, randf_range(-230, 10)), IRON.pick_random(), randf_range(2.0, 5.5)])
	_shard_t = 0.0


func _boss_roar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _t >= (1.4 if _breaking else 0.9):
		_breaking = false
		_enter(State.CHASE)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"":
			return super._tell()
		"bellows":
			left = INHALE - _t
		"plunge":
			left = PLUNGE_AT - _t
		"leap":
			left = JUMP_AT - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["bellows", "plunge", "leap"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "kneel"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if is_open():
		damage *= open_bonus
	elif phase >= 2 and (from_x - global_position.x) * facing > 0.0:
		damage *= heart_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


# ---------- 炎と、とんだ鉄 ----------
func _draw() -> void:
	if _move == "bellows":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _size)
		var a := Vector2(facing * 26.0, -78.0)
		if _t < INHALE:
			# すいこむ風
			for i in 12:
				var u := 1.0 - fmod(_t * 1.6 + i / 12.0, 1.0)
				var s := a + Vector2(facing * 190.0 * u, sin(i * 2.7) * 52.0 * u)
				draw_line(s, s + (s - a).normalized() * 12.0, Color(1.0, 0.8, 0.55, 0.55 * (1.0 - u) + 0.1), 1.5)
		else:
			var out := clampf((INHALE + BLAST - _t) / 0.2, 0.0, 1.0)
			for layer in 3:
				for i in 34:
					var u := fmod(_t * (2.4 + 0.2 * layer) + i / 34.0, 1.0)
					if u > (_t - INHALE) / 0.2:
						continue
					var w: float = (9.0 + 26.0 * u) * [1.0, 0.75, 0.42][layer]
					var at := a + Vector2(facing * REACH * 0.92 * u * [1.05, 0.98, 0.85][layer], 34.0 * u + sin(i * 5.1 + _t * 13.0) * w * 0.8)
					at.y = minf(at.y, -4.0)
					draw_circle(at, w * 0.62 * out, [Color(0.78, 0.17, 0.05, 0.5), Color(1.0, 0.48, 0.12, 0.6), Color(1.0, 0.9, 0.5, 0.75)][layer])
	draw_set_transform(Vector2.ZERO)
	if _move == "leap" and _t >= JUMP_AT and _count == 0:
		# 落ちてくる場所の影
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), global_position + Vector2(0, 260), 1))
		if not hit.is_empty():
			draw_set_transform(hit.position - global_position, 0.0, Vector2(1.0, 0.18))
			draw_circle(Vector2.ZERO, 62.0 * _size, Color(0.6, 0.08, 0.03, 0.45))
			draw_set_transform(Vector2.ZERO)
	if _shard_t < 1.6:
		for i in _shards.size():
			var s: Array = _shards[i]
			var r: Vector2 = Vector2.from_angle(_shard_t * 6.0 + i) * float(s[3])
			draw_colored_polygon(PackedVector2Array([s[0] + r, s[0] + r.orthogonal() * 0.6, s[0] - r * 0.8]), Color(s[2], clampf((1.6 - _shard_t) * 2.0, 0.0, 1.0)))


## とび上がる体。着地は防御できないので、落ちる間は入れない
func _body_danger() -> float:
	return leap_damage if _move == "leap" and _move_flag and _count == 0 and velocity.y < 0.0 else super._body_danger()
