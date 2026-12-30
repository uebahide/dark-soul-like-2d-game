class_name SoulReaper
extends Enemy
## 魂刈りの死神：ういていて、壁をすりぬける。背中に、長すぎる三本目のうでがある。
## ・消えて（blink）、主人公の後ろに あらわれ（rise）、大鎌をふる（reap）。あらわれる場所には、先に影が出る
## ・大鎌のあとは、鎌が重くて しばらく動けない（tired）＝攻めどき
## ・長いうでで魂をつかむ（snatch。赤い合図）。当たると残り火の一部をうばい、食べて（eat）速く強くなる。食べている間は すきだらけ
## ・倒すと、うばった残り火は1.5倍になって もどってくる
## 絵は tools/art/monsters/soul_reaper.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("魂刈り")
@export var steal := 0.2                ## うばう残り火の割合
@export var snatch_damage := 10.0
@export var tired_time := 1.1
@export var open_bonus := 1.4           ## すきの間に受けるダメージの倍率

const BLINK := 0.95                     # 消えてから あらわれるまでの秒数

var stolen := 0
var _mode := ""             # blink / rise / snatch / eat / tired
var _done := false
var _blink_cool := 1.5
var _snatch_cool := 5.0
var _spot := Vector2.ZERO
var _side := 1.0
var _fed := false
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_blink_cool = maxf(0.0, _blink_cool - delta)
	_snatch_cool = maxf(0.0, _snatch_cool - delta)
	super._physics_process(delta)
	_sync_look()
	queue_redraw()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if anim == "walk":
		anim = "idle"
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_1" if _fed else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_show()
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)
	sprite.play("idle")


func _show() -> void:
	sprite.modulate.a = 1.0
	if state != State.DEAD:
		collision_layer = 4


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_show()
		_mode = ""
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	var target := player.global_position + Vector2(_side * 74.0, -36.0 + sin(_t * 2.0) * 7.0)
	velocity = velocity.move_toward((target - global_position).limit_length(30.0) / 30.0 * move_speed * (1.4 if _fed else 1.0), 260.0 * delta)
	_play("idle")
	if _cooldown > 0.0 or absf(to.y) > 110.0 * _size:
		return
	var dist := absf(to.x)
	if _snatch_cool == 0.0 and dist > 30.0 * _size and dist < 95.0 * _size:
		_snatch_cool = 9.0
		_set_mode("snatch", "snatch")
		EnemyVoice.play(self, "attack", true)
	elif _blink_cool == 0.0:
		_blink_cool = 4.0 if _fed else 5.5
		_set_mode("blink", "idle")
		Game.sfx("bonfire", -14.0)
	elif dist < 80.0 * _size:
		_begin_reap()


func _begin_reap() -> void:
	_start_attack(attacks[0])
	_swoop_dir = Vector2(facing, 0.0)


func _state_attack(delta: float) -> void:
	super._state_attack(delta)
	if state == State.RECOVER:
		_set_mode("tired", "tired")


func _do_mode(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	match _mode:
		"blink":
			sprite.modulate.a = clampf(1.0 - _t / 0.3, 0.0, 1.0)
			if _t >= 0.3 and not _done:
				_done = true
				collision_layer = 0
				if _player_alive():
					_spot = player.global_position + Vector2(-player.facing * 46.0, -36.0)
			# 影は、少しだけ主人公を追いかけてから止まる
			if _done and _t < 0.6 and _player_alive():
				_spot = _spot.move_toward(player.global_position + Vector2(-player.facing * 46.0, -36.0), 160.0 * delta)
			if _t >= BLINK:
				global_position = _spot
				if _player_alive():
					_side = signf(global_position.x - player.global_position.x)
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_show()
				_set_mode("rise", "rise")
				Game.sfx("swing", -12.0)
		"rise":
			sprite.modulate.a = clampf(_t / 0.2, 0.2, 1.0)
			if _t >= 0.28:
				_mode = ""
				_show()
				_begin_reap()
		"snatch":
			if _t >= 0.5 and _t < 0.7:
				velocity.x = facing * 60.0
				if not _done and _player_alive():
					var to := player.global_position + Vector2(0, -16) - global_position
					if to.x * facing > 0.0 and to.x * facing < 88.0 * _size and absf(to.y) < 34.0 * _size:
						if player.take_hit(snatch_damage * power * (1.4 if elite else 1.0), global_position.x, 60.0, true):
							_done = true
							_take_souls()
							return
			if _t >= 1.0:
				_set_mode("tired", "tired")
		"eat":
			if _t >= 1.0:
				_fed = true
				hp = minf(max_hp, hp + max_hp * 0.1)
				hp_changed.emit()
				Game.sfx("bonfire", -8.0)
				_calm(0.4)
		"tired":
			if _t >= tired_time * (0.75 if _fed else 1.0):
				_side = -_side
				_calm(attack_cooldown)


func _take_souls() -> void:
	var n := int(Game.souls * steal)
	stolen += n
	Game.souls -= n
	Game.souls_changed.emit()
	Game.sfx("souls" if ResourceLoader.exists("res://assets/audio/souls.wav") else "magic", -6.0)
	if not _hinted and n > 0:
		_hinted = true
		Game.banner.emit("残り火を うばわれた", "死神を倒すと、1.5倍になって もどる", Color(0.7, 0.9, 1.0))
	_set_mode("eat", "eat")


# ---------- あらわれる場所の影 ----------
func _draw() -> void:
	if state != State.SPECIAL or _mode != "blink" or not _done:
		return
	var k := clampf((_t - 0.3) / (BLINK - 0.3), 0.0, 1.0)
	var c := _spot - global_position + Vector2(0, 34)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 8.0 + 16.0 * k, Color(0.05, 0.03, 0.09, 0.45 + 0.4 * k))
	draw_arc(Vector2.ZERO, 8.0 + 16.0 * k, 0.0, TAU, 28, Color(1.0, 0.35, 0.3, 0.3 + 0.5 * k), 1.5)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL:
		if _mode == "blink" and _t > 0.2:
			return false
		if _mode in ["tired", "eat"]:
			damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _finish_death(dir: float) -> void:
	sprite.modulate.a = 1.0
	super._finish_death(dir)
	if stolen > 0:
		Game.add_souls(int(stolen * 1.5))
		stolen = 0


func _tell() -> float:
	if state == State.SPECIAL and _mode == "snatch":
		var left := 0.5 - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left < 0.3 and left > 0.0 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "snatch") or super._tell_red()
