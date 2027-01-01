class_name GraveWolf
extends Boss
## 墓守の大狼（第1ステージのボス）。たてがみは死人のうで、わき腹の中で魂の火がもえている。
## 近く：かみつき（slash）、前足のなぎはらい（sweep）。後ろへ回られると、少しおくれてふり向く
## 遠く：突進（rush。走りぬけたあと すべって止まる＝攻めどき）、とびかかり（leap→slam）
## かね（toll）：首のかねを鳴らして遠ぼえ。死人のうでが、主人公の足もとから次々に出る。走り続ければ当たらない。大狼はその間むぼうび
## 第2形態：目が赤くなり、手下を呼ぶ。突進は往復。やみにまぎれて（vanish）目だけになり、部屋のはしから突進してくる
## 絵は tools/art/monsters/big_wolf.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("大狼")
@export var rush_speed := 350.0
@export var rush_tell := 0.6           ## かまえてから走りだすまでの秒数
@export var skid_time := 1.15          ## すべったあとの すきの秒数
@export var open_bonus := 1.3          ## すきの間に受けるダメージの倍率
@export var toll_every := 11.0         ## 何秒ごとに かねを鳴らすか
@export var vanish_every := 15.0       ## 第2形態で、何秒ごとに やみにまぎれるか
@export var turn_time := 0.28          ## ふり向くまでの秒数

var _behind := 0.0
var _toll := 5.0
var _vanish := 4.0
var _rush_hit := false
var _rush_left := 0         # のこりの往復の数
var _step := ""             # rush の中の段階：ready / run / skid
var _step_t := 0.0
var _arms := 0
var _last := ""
var _eyes: Node2D


func _ready() -> void:
	super._ready()
	# やみの中で光る目
	_eyes = Node2D.new()
	_eyes.visible = false
	_eyes.z_index = 5
	add_child(_eyes)
	for x in [0.0, 9.0]:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(-4, -1), Vector2(0, -2.5), Vector2(4, 0.5), Vector2(0, 1.5)])
		p.position = Vector2(x, 0)
		p.color = Color(1.0, 0.2, 0.15)
		_eyes.add_child(p)


func _physics_process(delta: float) -> void:
	if active:
		_toll -= delta
		_vanish -= delta
	super._physics_process(delta)
	_sync_look()


# ---------- 第2形態の絵 ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	# ふり向きの途中と、攻撃のあと 立ち姿へ戻っている途中は、絵を変えない
	if anim in ["idle", "walk"] and sprite.is_playing() and (_turn_t > 0.0 and _base() == "turn" or anim == "idle" and _base() in ["slash", "sweep", "slam", "skid", "roar"]):
		return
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
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind >= turn_time * (0.6 if phase >= 2 else 1.0):
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	var speed := move_speed * (1.35 if phase >= 2 else 1.0)
	if dist > 88.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * speed, 400.0 * delta)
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
	if m in ["rush", "toll", "vanish"]:
		_start_move(m)
	else:
		_combo_left = 1 if phase >= 2 and m in ["slash", "sweep"] and randf() < 0.6 else 0
		_begin(_find_attack(m))


func _choose(dist: float) -> String:
	if phase >= 2 and _vanish <= 0.0:
		return "vanish"
	if _toll <= 0.0:
		return "toll"
	var list: Array[String] = []
	if dist <= 118.0 * _size:
		list.append("slash")
	if dist <= 98.0 * _size:
		list.append("sweep")
	if dist >= 105.0 * _size:
		list.append("rush")
	if dist >= 130.0 * _size:
		list.append("leap")
	if list.size() > 1:
		list.erase(_last)        # 同じ技を続けない
	return list.pick_random() if not list.is_empty() else ""


## かみつきの次は なぎはらい、なぎはらいの次は かみつき
func _boss_attack(delta: float) -> void:
	if not _leaping and _combo_left > 0 and _t + delta >= _attack.total and _attack.anim in ["slash", "sweep"]:
		_combo_left = 0
		if _player_alive():
			var to := player.global_position.x - global_position.x
			if absf(to) < 130.0 * _size:
				_set_facing(1 if to >= 0.0 else -1)
				_begin(_find_attack("sweep" if _attack.anim == "slash" else "slash"))
				return
	super._boss_attack(delta)


# ---------- 専用の技 ----------
func _start_move(m: String) -> void:
	_move = m
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"rush":
			_rush_left = 1 if phase >= 2 else 0
			_ready_rush()
		"toll":
			_toll = toll_every * (0.75 if phase >= 2 else 1.0)
			_arms = 0
			sprite.play("roar")
			Game.sfx("bell" if ResourceLoader.exists("res://assets/audio/bell.wav") else "clang", -4.0, 0.02)
			Game.sfx("voice_wolf_howl", -3.0)
		"vanish":
			_vanish = vanish_every
			_move_flag = false
			sprite.play("crouch")
			collision_layer = 0
			Game.sfx("bonfire", -10.0)


func _set_step(s: String) -> void:
	_step = s
	_step_t = 0.0


func _ready_rush() -> void:
	_set_step("ready")
	_rush_hit = false
	sprite.play("crouch")
	EnemyVoice.play(self, "attack")


func _do_move(delta: float) -> void:
	match _move:
		"rush": _do_rush(delta)
		"toll": _do_toll(delta)
		"vanish": _do_vanish()


func _do_rush(delta: float) -> void:
	_step_t += delta
	match _step:
		"ready":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _player_alive() and _step_t < rush_tell * 0.6:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _step_t >= rush_tell * (0.75 if phase >= 2 else 1.0):
				_set_step("run")
				sprite.play("run")
				Game.sfx("swing_heavy", -2.0)
		"run":
			velocity.x = facing * rush_speed * (1.1 if phase >= 2 else 1.0)
			if _player_alive():
				var to := player.global_position - global_position
				if not _rush_hit and to.x * facing > -20.0 * _size and to.x * facing < 92.0 * _size and to.y > -52.0 * _size and to.y < 20.0 * _size:
					_rush_hit = true
					player.take_hit(move_damage * power, global_position.x, 260.0)
				if to.x * facing < -95.0 * _size:
					_stop_rush()
			if _step_t > 1.5 or global_position.x <= arena_left + 6.0 or global_position.x >= arena_right - 6.0 or is_on_wall():
				_stop_rush()
		"skid":
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if _rush_left > 0 and _step_t > 0.45:
				_rush_left -= 1
				_ready_rush()
			elif _step_t >= skid_time:
				_end_move()


func _stop_rush() -> void:
	_set_step("skid")
	sprite.play("skid")
	Game.sfx("land", -2.0)


func _do_toll(_delta: float) -> void:
	velocity.x = 0.0
	# 0.45秒ごとに、主人公の足もと。第2形態では、行く先にも出る
	if _player_alive() and _arms < 5 and _t > 0.5 + _arms * 0.42:
		_arms += 1
		var y := global_position.y
		var x := player.global_position.x
		GraveArm.make(get_parent(), Vector2(clampf(x, arena_left - 40.0, arena_right + 40.0), y), 16.0 * power)
		if phase >= 2:
			GraveArm.make(get_parent(), Vector2(clampf(x + player.facing * 62.0, arena_left - 40.0, arena_right + 40.0), y), 16.0 * power)
		player.shake(1.5)
	if _t > 1.15 and _base() == "roar" and not sprite.is_playing() and _t < 2.9:      # 短い ほえ声の絵の時は、くり返す
		sprite.play("roar")
		sprite.frame = 3
	if _t >= 3.0:
		_end_move()


func _do_vanish() -> void:
	velocity.x = 0.0
	if _t < 0.5:
		sprite.modulate.a = 1.0 - _t / 0.5
	elif not _move_flag:
		# 主人公から遠いほうの はしへ
		_move_flag = true
		sprite.modulate.a = 0.0
		if _player_alive():
			var l := maxf(arena_left + 30.0, player.global_position.x - 230.0)
			var r := minf(arena_right - 30.0, player.global_position.x + 230.0)
			var left := absf(player.global_position.x - l) > absf(player.global_position.x - r)
			if absf(absf(player.global_position.x - l) - absf(player.global_position.x - r)) < 60.0:
				left = randf() < 0.5
			global_position.x = l if left else r
			_set_facing(1 if left else -1)
	elif _t > 1.1 and _t < 1.9:
		_eyes.visible = true
		_eyes.position = Vector2(facing * 78.0, -60.0) * _size - Vector2(4, 0)
		_eyes.modulate.a = clampf((_t - 1.1) * 4.0, 0.0, 1.0)
	elif _t >= 1.9:
		_appear()
		_move = "rush"
		_rush_left = 0
		_ready_rush()
		_step_t = rush_tell * 0.3
		Game.sfx("roar", -8.0, 0.1)


func _appear() -> void:
	sprite.modulate.a = 1.0
	_eyes.visible = false
	collision_layer = 4


func _cancel_move() -> void:
	_appear()
	super._cancel_move()


# ---------- 合図とダメージ ----------
func _tell() -> float:
	if _move == "rush" and _step == "ready":
		var left := rush_tell * (0.75 if phase >= 2 else 1.0) - _step_t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _move == "" and super._tell_red()


func is_open() -> bool:
	return (_move == "rush" and _step == "skid") or _move == "toll"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "vanish" and _t > 0.3:
		return false
	return super.take_hit(damage * (open_bonus if is_open() else 1.0), from_x, poise_damage, knockback)
