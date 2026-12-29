class_name CandleGuard
extends Enemy
## ろうそくの衛兵（亡者の兵）：かぶとの上のろうそくの あかりで物を見ている、お城の見はり。
## ・引きずり斬り（swing）：重い剣を後ろへ引いて、下からふり上げる
## ・捨て身のふりおろし（chop）：とびこんで斬る。外すと つんのめって動けない（stuck）＝攻めどき
## ・角ぶえ（horn）：近くに仲間がいると、ふいて ふるい立たせる。火が赤くなり、しばらく速く・強くなる。ふいている間に斬れば止められる
## ・強攻撃か 後ろからの攻撃で、ろうそくの火が消える（snuff）。目が見えず、手さぐりで歩き（grope）、でたらめに斬る（flail）。
##   flail は仲間の敵にも当たる。しばらくすると、火はまたともる
## 絵は tools/art/monsters/candle_guard.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("ろうそくの衛兵")
@export var dark_time := 5.0            ## 火が消えている秒数
@export var dark_bonus := 1.35          ## 火が消えている間に受けるダメージの倍率
@export var rally_time := 7.0           ## 角ぶえで いきりたつ秒数
@export var rally_range := 170.0        ## 角ぶえが届く距離
@export var stuck_time := 0.85          ## ふりおろしを外したあとの すき

var _mode := ""             # stuck / horn / snuff / grope / flail
var _dark := 0.0            # 火がともるまでの残り時間
var _rally := 0.0
var _horn_cool := 2.0
var _blind_dir := 1
var _done := false
var _base_speed := 0.0
var _light: PointLight2D
static var _glow: GradientTexture2D     # あかりの絵（全員で使い回す）


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	_base_speed = move_speed
	_horn_cool = randf_range(1.0, 5.0)
	# ろうそくのあかり
	_light = PointLight2D.new()
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.gradient = Gradient.new()
		_glow.gradient.set_color(0, Color.WHITE)
		_glow.gradient.set_color(1, Color(0, 0, 0, 0))
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 96
		_glow.height = 96
	_light.texture = _glow
	_light.position = Vector2(6, -56)
	_light.energy = 0.7
	add_child(_light)


func _physics_process(delta: float) -> void:
	_rally = maxf(0.0, _rally - delta)
	_horn_cool = maxf(0.0, _horn_cool - delta)
	if _dark > 0.0 and state != State.DEAD:
		_dark -= delta
		if _dark <= 0.0 and _mode in ["grope", ""]:
			_relight()
		elif _dark <= 0.0:
			_dark = 0.05
	move_speed = _base_speed * (1.7 if _rally > 0.0 else 1.0)
	super._physics_process(delta)
	_sync_look()


func is_dark() -> bool:
	return _dark > 0.0


func _relight() -> void:
	_dark = 0.0
	Game.sfx("bonfire", -20.0)
	if _mode == "grope":
		_calm(0.5)


# ---------- いきりたった姿（火が赤い） ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	_light.enabled = _dark <= 0.0 and state != State.DEAD
	_light.color = Color(1.0, 0.35, 0.25) if _rally > 0.0 else Color(1.0, 0.72, 0.38)
	_light.position.x = facing * 6.0
	var want := _base() + ("_2" if _rally > 0.0 else "")
	if not sprite.sprite_frames.has_animation(want):
		return
	if sprite.animation != want:
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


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
	if _dark > 0.0 and state in [State.IDLE, State.CHASE]:
		_set_mode("grope")
		return
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _horn_cool == 0.0 and _cooldown == 0.0 and _rally == 0.0 and _player_alive() and is_on_floor():
		if absf(player.global_position.x - global_position.x) > 60.0 and not _friends().is_empty():
			_set_mode("horn")
			_horn_cool = 14.0
			# 仲間が同時にふかないように
			for e in _friends():
				if e is CandleGuard:
					e._horn_cool = maxf(e._horn_cool, 8.0)
			return
	super._state_chase(delta)


func _friends() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool:
		return e != self and e is Enemy and not e is Boss and e.state != State.DEAD and e.global_position.distance_to(global_position) < rally_range)


## 角ぶえを聞いた
func rally() -> void:
	if state != State.DEAD and _dark <= 0.0:
		_rally = rally_time
		_flash = 0.6
		if state == State.IDLE:
			_enter(State.CHASE)


func _state_attack(delta: float) -> void:
	var chop := _attack.anim == "chop"
	super._state_attack(delta)
	if chop and state == State.RECOVER and not _hit_done:
		_set_mode("stuck")
		Game.sfx("clang", -12.0)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	match _mode:
		"stuck":
			if _t >= stuck_time:
				_calm(0.3)
		"horn":
			if _t >= 0.6 and not _done:
				_done = true
				Game.sfx("horn" if ResourceLoader.exists("res://assets/audio/horn.wav") else "roar", -10.0, 0.03)
				rally()
				for e in _friends():
					if e is CandleGuard:
						e.rally()
					elif e.state == State.IDLE and e.player != null:
						e._enter(State.CHASE)
			if _t >= 1.2:
				_calm(0.2)
		"snuff":
			if _t >= 0.45:
				_blind_dir = facing if randf() < 0.5 else -facing
				_set_mode("grope")
		"grope":
			# 手さぐり：ときどき向きを変え、がけでは止まる
			_set_facing(_blind_dir)
			if _can_walk(float(facing)) and not is_on_wall():
				velocity.x = facing * 22.0
			else:
				_blind_dir = -_blind_dir
			if _t >= 0.9:
				_blind_dir = -facing if randf() < 0.5 else facing
				if _player_alive() and global_position.distance_to(player.global_position) < 90.0 or randf() < 0.4:
					_set_mode("flail")
				else:
					_t = 0.0
		"flail":
			for hit in [[0.17, 0.3], [0.5, 0.6]]:
				if _t >= hit[0] and _t - delta < hit[0]:
					Game.sfx("swing", -4.0)
					_done = false
					velocity.x = facing * 90.0
				if _t >= hit[0] and _t < hit[1] and not _done:
					_flail_hit()
			if _t >= 0.8:
				_set_mode("grope")


## でたらめな剣は、主人公にも仲間にも当たる
func _flail_hit() -> void:
	var box := Rect2(global_position + Vector2(facing * 34.0 - 24.0, -50.0), Vector2(48, 48))
	if _player_alive() and box.has_point(player.global_position + Vector2(0, -16)):
		_done = true
		player.take_hit(12.0 * power, global_position.x, 130.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and e.state != State.DEAD and box.has_point(e.global_position + Vector2(0, -20)):
			_done = true
			e.take_hit(12.0, global_position.x, 2.0)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	var behind := (from_x - global_position.x) * facing < 0.0
	var open := _mode == "stuck" and state == State.SPECIAL
	if _dark > 0.0 or open:
		damage *= dark_bonus
	var blow := _dark <= 0.0 and (poise_damage >= 2.5 or (behind and state != State.IDLE) or (state == State.SPECIAL and _mode == "horn"))
	var r := super.take_hit(damage, from_x, poise_damage, knockback)
	if blow and state != State.DEAD:
		_dark = dark_time
		_rally = 0.0
		_set_mode("snuff")
		velocity.x = signf(global_position.x - from_x) * knockback
		Game.sfx("guard", -14.0)
	return r


func _on_stagger(dir: float, knockback: float) -> void:
	super._on_stagger(dir, knockback)
	_mode = ""


func _tell() -> float:
	if state == State.SPECIAL and _mode == "flail":
		return 0.4 if _t < 0.17 else 0.0
	return super._tell()
