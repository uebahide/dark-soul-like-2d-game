class_name AshKing
extends Boss
## 灰冠の王（第2ステージのボス）。焼け死んだ王。玉座が背中にとけついている。
## 第1形態：重い。後ろからの攻撃は玉座に当たって あまり効かない。前から戦う
##   ふりおろし（slash）・なぎはらい（sweep）・突き（thrust）・とびかかり（leap→slam）
##   すわりこみ（sit。赤い合図）：玉座ごと とび上がって すわる。衝撃波が左右へ走る。しばらく立てない＝攻めどき
## 第2形態：玉座がくだけ落ちて、身軽になり、剣が火をふく。後ろも弱点になる
##   突きの通ったあとに火が残る。連続で斬る。剣を地面につきたてると、火の柱が左右へ順にふき出す（すき間がある）
## 絵は tools/art/monsters/ash_king.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("灰冠の王")
@export var back_guard := 0.65          ## 第1形態で、後ろからのダメージを この割合だけへらす
@export var sit_every := 9.0            ## 何秒ごとに すわりこむか
@export var sit_open := 1.35            ## すわったあと、立ち上がるまでの秒数
@export var open_bonus := 1.3
@export var turn_time := 0.3            ## 第1形態の、ふり向くまでの秒数

var _behind := 0.0
var _sit := 5.0
var _last := ""
var _fire_x := 0.0
var _combo := 0


func _physics_process(delta: float) -> void:
	if active:
		_sit -= delta
	super._physics_process(delta)
	_sync_look()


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
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind >= (turn_time if phase == 1 else 0.1):
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 84.0 * _size and _behind == 0.0:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.8), 500.0 * delta)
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
	if m == "sit":
		_start_move("sit")
		return
	_combo = 0
	if phase >= 2 and m in ["slash", "sweep"]:
		_combo = 1 + randi() % 2
	_begin(_find_attack(m))


func _choose(dist: float) -> String:
	if _sit <= 0.0 and dist < 190.0 * _size:
		return "sit"
	var list: Array[String] = []
	for a in attacks:
		if a.anim != "slam" and dist <= a.use_range and dist >= a.min_range:
			list.append(a.anim)
	if list.size() > 1:
		list.erase(_last)
	return list.pick_random() if not list.is_empty() else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0          # 連続技は下の _boss_attack で決める
	_fire_x = global_position.x


func _boss_attack(delta: float) -> void:
	var a := _attack
	# 第2形態の突き：通ったあとに火が残る
	if phase >= 2 and a.anim == "thrust" and _t > a.hit_from and _t < a.hit_to + 0.15 and absf(global_position.x - _fire_x) > 26.0:
		_fire_x = global_position.x
		BossHazard.make(get_parent(), global_position + Vector2(0, -9) * _size, "cloud", 7.0 * power, hazard_color, {"radius": 15.0, "warn": 0.35, "life": 2.4, "drift": Vector2.ZERO})
	if not _leaping and _combo > 0 and a.anim in ["slash", "sweep"] and _t >= a.hit_to + 0.12 and _player_alive():
		var to := player.global_position.x - global_position.x
		if absf(to) < 150.0 * _size:
			var left := _combo - 1
			_set_facing(1 if to >= 0.0 else -1)
			_begin(_find_attack("sweep" if a.anim == "slash" else "slash"))
			_combo = left
			_t = 0.1            # つづけての一撃は 少し速い
			return
	super._boss_attack(delta)


# ---------- すわりこみ／火の柱 ----------
func _start_move(m: String) -> void:
	if m != "sit":
		super._start_move(m)
		return
	_move = m
	_move_flag = false
	_sit = sit_every * (1.0 if phase == 1 else 0.8)
	_enter(State.RECOVER)
	velocity.x = 0.0
	sprite.play("sit")
	sprite.pause()
	EnemyVoice.play(self, "attack", true)


const SIT_HIT := 0.68

func _do_move(delta: float) -> void:
	if _move != "sit":
		super._do_move(delta)
		return
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	sprite.frame = 0 if _t < 0.34 else (1 if _t < SIT_HIT else (2 if _t < SIT_HIT + 0.3 else 3))
	if _t >= SIT_HIT and not _move_flag:
		_move_flag = true
		Game.sfx("slam", 0.0)
		if _player_alive():
			player.shake(7.0)
			var to := player.global_position - global_position
			if absf(to.x) < 48.0 * _size and absf(to.y) < 40.0 * _size:
				player.take_hit(move_damage * power, global_position.x, 240.0, true)
		if phase == 1:
			_spawn_shockwaves()
		else:
			for i in range(1, 6):
				for dir in [-1, 1]:
					var x: float = global_position.x + dir * (26.0 + i * 46.0)
					if x > arena_left - 30.0 and x < arena_right + 30.0:
						BossHazard.make(get_parent(), Vector2(x, global_position.y), "spike", move_damage * 0.8 * power, hazard_color, {"delay": i * 0.2 - 0.15, "warn": 0.55, "height": 70.0})
	if _t >= SIT_HIT + sit_open:
		_end_move()


## 玉座がくだけ落ちる
func _start_phase(new_phase: int) -> void:
	super._start_phase(new_phase)
	_sit = 4.0
	Game.sfx("slam", 0.0)
	for i in 9:
		var d := Polygon2D.new()
		var w := randf_range(3.0, 7.0)
		d.polygon = PackedVector2Array([Vector2(-w, -w * 0.5), Vector2(w * 0.4, -w), Vector2(w, w * 0.6), Vector2(-w * 0.5, w)])
		d.color = [Color(0.25, 0.16, 0.13), Color(0.35, 0.27, 0.16), Color(0.3, 0.09, 0.09)][i % 3]
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(-facing * randf_range(8.0, 26.0), -randf_range(30.0, 105.0))
		var end := Vector2(d.global_position.x - facing * randf_range(-12.0, 60.0), global_position.y - 2.0)
		var tw := d.create_tween()
		tw.set_parallel()
		tw.tween_property(d, "global_position:x", end.x, 0.6)
		tw.tween_property(d, "global_position:y", end.y, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(d, "rotation", randf_range(-6.0, 6.0), 0.6)
		tw.chain().tween_property(d, "modulate:a", 0.0, 1.5).set_delay(2.0)
		tw.chain().tween_callback(d.queue_free)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	if _move == "sit":
		var left := SIT_HIT - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left < 0.35 and left > 0.0 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _move == "sit" or super._tell_red()


func is_open() -> bool:
	return _move == "sit" and _t > SIT_HIT


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var back := (from_x - global_position.x) * facing < 0.0
	if is_open():
		damage *= open_bonus
	elif back and phase == 1 and state != State.HURT:
		damage *= 1.0 - back_guard
		if active and state != State.SPECIAL:
			Game.sfx("clang", -8.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)
