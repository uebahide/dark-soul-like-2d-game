class_name GlassPaladin
extends Enemy
## 硝子の聖騎士：白い陶器のよろいに、中から光がもれる。体と同じ大きさのステンドグラスの大盾を持つ。
## ・盾は正面からの攻撃を ほとんど防ぐ。弱い攻撃を3回当てると、盾が光をためて まぶしい光を放つ（flash。防御できない）
## ・強攻撃は盾にひびを入れる。3回で盾がくだけ（shatter）、ひざをつく＝大きなすき
## ・くだけたあとは別人のように速い：走りこんで つきさし（rush）、うでにささった硝子のつめで ひっかく（claw）。もう防がない
## 後ろへ回るか、つきのすきを ねらえば、盾をこわさなくても たおせる
## 絵は tools/art/monsters/glass_paladin.py（_a _b＝ひびの入った盾、_1＝盾がないとき）、強さの数字は tools/build_enemies.gd

@export_group("硝子の聖騎士")
@export var shield_hits := 3            ## 盾がくだけるまでの強攻撃の回数
@export var flash_damage := 18.0
@export var flash_range := 92.0
@export var kneel_time := 1.9
@export var rage_speed := 104.0
@export var open_bonus := 1.5

const FLASH_AT := 0.55

var _mode := ""             # flash / shatter
var _crack := 0
var _bare := false          # 盾がくだけた
var _taps := 0              # 盾で受けた弱い攻撃の数
var _tap_wait := 0.0
var _done := false
var _shards: Array = []     # くだけた硝子 [場所, 速さ, 色]
var _shard_t := 9.0
static var _hinted := false

const GLASS := [Color(0.85, 0.2, 0.22), Color(0.2, 0.4, 0.85), Color(0.95, 0.72, 0.25), Color(0.2, 0.62, 0.48), Color(0.95, 0.95, 1.0)]


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_tap_wait = maxf(0.0, _tap_wait - delta)
	if _tap_wait == 0.0:
		_taps = 0
	super._physics_process(delta)
	_sync_look()
	if _shard_t < 1.2:
		_shard_t += delta
		for s in _shards:
			s[1].y += 500.0 * delta
			s[0] += s[1] * delta
			if s[0].y > -1.0:
				s[0].y = -1.0
				s[1] *= Vector2(0.4, -0.3)
	queue_redraw()


# ---------- ひび・盾なしの絵 ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want: String = _base() + ("_1" if _bare else ["", "_a", "_b"][mini(_crack, 2)])
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		var on := sprite.is_playing()
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)
		if not on:
			sprite.pause()


# ---------- 動き ----------
func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _pick_attack(dist: float) -> AttackData:
	# はじめの2つは盾があるとき、あとの2つは盾がくだけたあと
	var mine := attacks.slice(2, 4) if _bare else attacks.slice(0, 2)
	var ok: Array[AttackData] = []
	for a in mine:
		if dist <= a.use_range * _size and dist >= a.min_range:
			ok.append(a)
	return null if ok.is_empty() else ok.pick_random()


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"flash":
			if _t >= FLASH_AT and not _done:
				_done = true
				Game.sfx("magic", -1.0)
				if _player_alive():
					var to := player.global_position - global_position
					if to.x * facing > -10.0 and absf(to.x) < flash_range * _size and absf(to.y) < 60.0:
						player.take_hit(flash_damage * power * (1.4 if elite else 1.0), global_position.x, 280.0, true)
			if _t >= FLASH_AT + 0.4:
				_calm(0.5)
		"shatter":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.0)
				EnemyVoice.play(self, "alert", true)


func _break_shield() -> void:
	_bare = true
	_crack = 3
	_mode = ""
	move_speed = rage_speed
	attack_cooldown *= 0.55
	_shards.clear()
	for i in 26:
		_shards.append([Vector2(facing * randf_range(10, 28), randf_range(-68, -14)), Vector2(randf_range(-40, 170) * facing, randf_range(-190, 20)), GLASS.pick_random()])
	_shard_t = 0.0
	Game.sfx("clang", 2.0)
	Game.hitstop(0.08)
	_set_mode("shatter")


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	if state == State.SPECIAL and _mode == "shatter":
		return super.take_hit(damage * open_bonus, from_x, 0.0, knockback)
	var front := (from_x - global_position.x) * facing > 0.0
	var open := state == State.HURT or (state == State.ATTACK and _attack != null and _t >= _attack.hit_from)
	if _bare or not front or open:
		return super.take_hit(damage, from_x, poise_damage, knockback)
	# 盾で受ける
	if poise_damage >= 2.5:
		_crack += 1
		_taps = 0
		if _crack >= shield_hits:
			super.take_hit(damage * 0.5, from_x, 0.0, 0.0)
			if state != State.DEAD:
				_break_shield()
			return true
		Game.sfx("clang", 0.0)
		super.take_hit(damage * 0.3, from_x, 0.0, 0.0)
		velocity.x = -facing * 70.0
		return true
	Game.sfx("clang", -4.0)
	var hit := super.take_hit(damage * 0.12, from_x, 0.0, 0.0)
	if state == State.DEAD or _mode != "":
		return hit
	_taps += 1
	_tap_wait = 2.2
	if not _hinted and _taps == 2:
		_hinted = true
		Game.banner.emit("盾が 光をためている", "強攻撃で ひびを入れるか、後ろへ回る", Color(0.8, 0.9, 1.0))
	if _taps >= 3 and state != State.ATTACK:
		_taps = 0
		_set_mode("flash")
	return hit


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


func _tell() -> float:
	if state == State.SPECIAL:
		return 0.3 + 0.5 * _t / FLASH_AT if _mode == "flash" and _t < FLASH_AT else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "flash" if state == State.SPECIAL else super._tell_red()


func _draw() -> void:
	var c := Vector2(facing * 20.0, -42.0) * _size
	if state == State.SPECIAL and _mode == "flash":
		if _t < FLASH_AT:
			var k := _t / FLASH_AT
			for i in 5:
				draw_arc(c, lerpf(44.0 + i * 3.0, 14.0, k), i * TAU / 5.0 + _t * 3.0, i * TAU / 5.0 + 0.8 + _t * 3.0, 8, Color(GLASS[i], 0.3 + 0.6 * k), 2.0)
		else:
			var w := clampf(1.0 - (_t - FLASH_AT) / 0.35, 0.0, 1.0)
			for i in 9:
				var a := (-0.62 + i * 0.155) * 1.2
				var d := Vector2(facing * cos(a), sin(a))
				var side := d.orthogonal() * 7.0
				var far := c + d * flash_range * _size
				draw_colored_polygon(PackedVector2Array([c - side * 0.3, far - side, far + side, c + side * 0.3]), Color(GLASS[i % 5], 0.65 * w))
			draw_circle(c, 20.0 * w, Color(1.0, 0.98, 0.9, 0.9 * w))
	if _shard_t < 1.2:
		for i in _shards.size():
			var s: Array = _shards[i]
			var r := Vector2.from_angle(_shard_t * 9.0 + i) * (2.5 + i % 3)
			draw_colored_polygon(PackedVector2Array([s[0] + r, s[0] + r.orthogonal() * 0.5, s[0] - r]), Color(s[2], clampf((1.2 - _shard_t) * 2.0, 0.0, 1.0)))
