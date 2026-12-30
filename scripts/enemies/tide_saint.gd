class_name TideSaint
extends SwiftFoe
## 海鳴りの剣聖（沈んだ町のわき道の中ボス。たおさなくても先へ進める、とても強い相手）。体は小さいが、技の速さと まぎらわしさは ボスより上。
## ・居合（iai。赤）：しずかに かまえる。待つ長さは毎回ちがう。赤い線が光ったら、その線を一瞬で斬って通りぬける。第2形態は つづけて3回
## ・四連（combo。黄、最後だけ赤）：4回目を ためることがある
## ・受け流し（parry）：正面から剣で斬ると 突きかえされる（riposte。赤）。待つか、魔法
## ・波の刃（wave。黄）：床を走る斬撃を 間をずらして2〜3本。とびこえる
## ・落月（leap。赤）：とびあがって まっすぐ突きさす。床に波が走る
## ・千本（storm。赤。第2形態）：姿が消え、部屋じゅうに線が つぎつぎ光る。終わると ひざをつく（kneel）＝いちばんの攻めどき
## ・回復びんを飲もうとすると、すぐ居合に来る。遠くから魔法をうつと、水になって かわす
## 絵は tools/art/monsters/tide_saint.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const WATER := Color(0.45, 0.78, 1.0)

@export_group("海鳴りの剣聖")
@export var iai_damage := 21.0
@export var cut_damage := 12.0
@export var finish_damage := 20.0
@export var riposte_damage := 22.0
@export var wave_damage := 12.0
@export var fall_damage := 22.0
@export var storm_damage := 15.0
@export var kneel_time := 2.3
@export var kneel_bonus := 1.6

var phase := 1
var _last := ""
var _iai_left := 0
var _line_to := 0.0
var _parry_wait := 2.0
var _storm_wait := 3.0
var _calm_t := 0.0          # 相手を見失ってからの時間
var _cast_was := false
var _tired := 0             # つづけて技を出した数。3つで ひと休み
static var _hinted := false


func _physics_process(delta: float) -> void:
	_parry_wait = maxf(0.0, _parry_wait - delta)
	_storm_wait = maxf(0.0, _storm_wait - delta)
	super._physics_process(delta)
	if state == State.IDLE and hp < max_hp:
		_calm_t += delta
		if _calm_t > 5.0:          # 部屋の外から少しずつ けずるのを ふせぐ
			hp = max_hp
			phase = 1
	elif state != State.IDLE:
		_calm_t = 0.0
		_bar_time = 4.0


func _state_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	_play("idle")
	_face()
	if _sees_player() and _gap() < sight_range:
		EnemyVoice.play(self, "alert", true)
		Game.banner.emit(display_name, "町が沈んだ夜から、剣をふりつづけている", WATER)
		_enter(State.CHASE)
		_cooldown = 0.9


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	if phase == 1 and hp < max_hp * 0.55:
		phase = 2
		_storm_wait = 1.2
		_set_mode("roar")
		EnemyVoice.play(self, "alert", true)
		return
	# 回復をねらう
	if player.state == Player.State.HEAL and _cooldown < 0.9 and _gap() > 40.0 and is_on_floor():
		_iai(1, 0.12)
		return
	if _cooldown == 0.0 and is_on_floor():
		_choose()
		return
	# 静かに間合いをつめる。近すぎたら すり足で下がる
	var dist := _gap()
	var want := float(facing) if dist > 92.0 else (-float(facing) if dist < 54.0 else 0.0)
	_face()
	if want != 0.0 and _ground_ahead(want, 22.0):
		velocity.x = move_toward(velocity.x, want * move_speed, 700.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		_play("idle")


func _choose() -> void:
	_face()
	var dist := _gap()
	var s: Array[String] = []
	if _tired >= (3 if phase == 1 else 4):
		_tired = 0
		_cooldown = 1.1 if phase == 1 else 0.8        # ひと息
		return
	if phase == 2 and _storm_wait == 0.0:
		s = ["storm"]
	elif dist < 84.0:
		s = ["combo", "combo", "iai"]
		if _parry_wait == 0.0:
			s.append("parry")
			s.append("parry")
	elif dist < 330.0:
		s = ["iai", "wave", "leap"]
	if s.is_empty():
		_cooldown = 0.2
		return
	var pick := s.filter(func(m: String) -> bool: return m != _last)
	var m: String = (pick if not pick.is_empty() else s).pick_random()
	_last = m
	_tired += 1
	match m:
		"iai": _iai(1 if phase == 1 else 3, randf_range(0.45, 1.0))
		"combo": _combo()
		"parry":
			_parry_wait = randf_range(4.0, 7.0)
			_set_mode("parry")
		"storm":
			_storm_wait = 15.0
			_tired = 0
			_set_mode("storm", "ready")
			_n = 0
		_:
			_set_mode(m)
			_n = 0
	EnemyVoice.play(self, "attack")


## 居合：times＝つづける回数、wait＝かまえたまま待つ長さ
func _iai(times: int, wait: float) -> void:
	_iai_left = times
	_face()
	_set_mode("iai", "ready")
	_side_t = wait


func _combo() -> void:
	_set_mode("combo")
	_side_t = 0.0 if randf() < 0.4 else randf_range(0.2, 0.55)      # 4回目を ためる長さ
	_hits = [[0.24, -8.0, 74.0, 56.0, cut_damage, false], [0.5, -8.0, 74.0, 66.0, cut_damage, false], [0.72, -8.0, 74.0, 56.0, cut_damage, false], [1.14 + _side_t, -10.0, 82.0, 60.0, finish_damage, true]]


## 行ける所まで（かべと床を たしかめながら）
func _reach_x(dir: float, far: float) -> float:
	var d := far
	while d > 12.0 and not _ground_ahead(dir, d):
		d -= 12.0
	return global_position.x + dir * maxf(0.0, d - 8.0)


func _do_mode(delta: float) -> void:
	match _mode:
		"iai":
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			var warn := 0.42 if phase == 1 else 0.36
			if not _done:
				if _t < _side_t:
					_face()
				else:
					_done = true
					_t = 0.0
					_side_t = -1.0
					var past := clampf(_gap() + 90.0, 150.0, 270.0)
					_line_to = _reach_x(facing, past)
					Game.sfx("clang", -10.0)
					SlashLine.make(get_parent(), global_position + Vector2(facing * -10.0, -19.0), Vector2(_line_to, global_position.y - 19.0), iai_damage * power, warn, true)
			elif _side_t < 0.0:
				if _t >= warn:
					_side_t = 0.0
					sprite.play("cut")
					for i in 6:
						_ghost_at(lerpf(global_position.x, _line_to, i / 6.0), 0.12 + i * 0.05)
					global_position.x = _line_to
					_iai_left -= 1
			else:
				_bonus = 1.25 if _iai_left <= 0 else 1.0
				if _iai_left > 0 and _t > warn + 0.3:
					var left := _iai_left
					_iai(left, randf_range(0.06, 0.4))
				elif _t > warn + 0.85:
					_calm(attack_cooldown)
		"combo":
			var last := 1.14 + _side_t
			var hot := false
			for h in _hits:
				hot = hot or absf(_t - float(h[0])) < 0.08
			if not hot and _t < last - 0.12:
				_face()
			velocity.x = move_toward(velocity.x, facing * 170.0 if hot and _gap() > 30.0 and _ground_ahead(facing, 16.0) else 0.0, 1700.0 * delta)
			sprite.pause()
			sprite.frame = 0 if _t < 0.2 else 2 if _t < 0.29 else 3 if _t < 0.38 else 4 if _t < 0.47 else 5 if _t < 0.55 else 6 if _t < 0.6 else 1 if _t < 0.69 else 2 if _t < 0.78 else 3 if _t < 0.86 else 7 if _t < last - 0.03 else 9 if _t < last + 0.07 else 11 if _t < last + 0.5 else 12
			if _t > last + 0.12:
				_bonus = 1.3
			if _t > last + (0.75 if phase == 1 else 0.6):
				_calm(attack_cooldown)
		"parry":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_face()
			queue_redraw()
			if _t >= 1.4:
				_iai(1, 0.1) if randf() < 0.5 else _combo()
		"riposte":
			velocity.x = move_toward(velocity.x, facing * 220.0 if _t > 0.12 and _t < 0.24 and _gap() > 30.0 else 0.0, 2600.0 * delta)
			_echo(Color(WATER, 0.5), 0.05, 0.2)
			if _t >= 0.75:
				_calm(attack_cooldown)
		"wave":
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			var times: Array = [0.42, 0.95] if phase == 1 else [0.38, 0.72, 1.3]
			if _hits.is_empty():
				for at: float in times:
					_hits.append([at, 10.0, 60.0, 60.0, cut_damage, false])
			sprite.pause()
			var near := 9.0
			for at: float in times:
				if absf(_t - at) < absf(near):
					near = _t - at
				if _t >= at and _t - delta < at:
					FlyingBlade.make(get_parent(), global_position + Vector2(facing * 34.0, -4.0), Vector2(facing * (260.0 if at < 1.0 else 330.0), 0), wave_damage * power, "wave")
			sprite.frame = 0 if near < -0.03 else 2 if near < 0.07 else 3 if near < 0.16 else 0
			if _t < float(times[-1]) and near < -0.2:
				_face()
			if _t > float(times[-1]) + 0.55:
				_calm(attack_cooldown * 0.8)
		"leap":
			sprite.pause()
			if _n == 0:
				velocity.x = 0.0
				sprite.frame = 0
				if _t >= 0.32:
					_n = 1
					_t = 0.0
					_echo(Color(WATER, 0.7))
					velocity = Vector2(0, -430.0)
					Game.sfx("roll", -2.0)
			elif _n == 1:
				sprite.frame = 1
				_echo(Color(WATER, 0.4), 0.05, 0.2)
				if velocity.y > -60.0 or is_on_ceiling():
					_n = 2
					_t = 0.0
					_hits = [[0.5, 1.0, 0.0, 0.0, 0.0, true]]
			elif _n == 2:
				# 宙で止まり、ねらいを つけてから 落ちる
				sprite.frame = 1 if _t < 0.3 else 2
				velocity = Vector2.ZERO
				if _t < 0.34 and _player_alive():
					var x := player.global_position.x + player.velocity.x * 0.12
					global_position.x = move_toward(global_position.x, x, 420.0 * delta)
					_face()
				queue_redraw()
				if _t >= 0.5:
					_n = 3
					velocity = Vector2(0, 620.0)
					Game.sfx("swing_heavy", 0.0)
			elif _n == 3:
				sprite.frame = 2
				velocity.y = 620.0
				_echo(Color(WATER, 0.6), 0.03, 0.2)
				if not _done and _player_alive() and absf(player.global_position.x - global_position.x) < 22.0 and absf(player.global_position.y - global_position.y) < 46.0:
					_done = player.take_hit(fall_damage * power, global_position.x, 180.0, true)
				if is_on_floor():
					_n = 4
					_t = 0.0
					queue_redraw()
					Game.sfx("slam", 0.0)
					if _player_alive():
						player.shake(5.0)
					for s: float in [-1.0, 1.0]:
						FlyingBlade.make(get_parent(), global_position + Vector2(s * 24.0, -4.0), Vector2(s * 230.0, 0), wave_damage * power, "wave")
			else:
				velocity.x = 0.0
				sprite.frame = 3 if _t < 0.2 else 4
				_bonus = 1.35
				if _t > 0.8:
					_calm(attack_cooldown)
		"storm":
			velocity.x = 0.0
			if visuals.visible and _t > 0.7 and _n == 0:
				_scatter(WATER, 30)
				_show_self(false)
				Game.sfx("magic", -4.0)
				Game.banner.emit("千本", "線の光る場所から はなれつづけろ", Color(1.0, 0.5, 0.5))
			if _t > 1.15 + _n * 0.34 and _n < 9 and _player_alive():
				# 主人公の いる所・行く先を ねらう。上と下、ななめ、床すれすれを まぜる
				var c := player.global_position + Vector2(player.velocity.x * (0.0 if _n % 3 == 0 else 0.3), 0)
				var y := global_position.y
				var from: Vector2
				var till: Vector2
				match _n % 4:
					0: from = Vector2(c.x - 95.0, y - 110.0); till = Vector2(c.x + 75.0, y)
					1: from = Vector2(c.x + 95.0, y - 110.0); till = Vector2(c.x - 75.0, y)
					2: from = Vector2(c.x - 170.0, y - 9.0); till = Vector2(c.x + 170.0, y - 9.0)
					_: from = Vector2(c.x + 12.0, y - 130.0); till = Vector2(c.x - 12.0, y)
				SlashLine.make(get_parent(), from, till, storm_damage * power, 0.55, true)
				_n += 1
			if _n >= 9 and _t > 1.15 + 9 * 0.34 + 0.75:
				global_position = _spot_beside([70.0, -70.0, 45.0, -45.0])
				_show_self(true)
				_scatter(WATER, 20)
				_face()
				_set_mode("kneel")
				_bonus = kneel_bonus
		"kneel":
			velocity.x = 0.0
			_bonus = kneel_bonus
			if _t >= kneel_time:
				_calm(0.3)
		"roar":
			velocity.x = 0.0
			if not _done and _t > 0.4:
				_done = true
				Game.sfx("roar", -3.0)
				Game.banner.emit(display_name, "海が 鳴りはじめた", WATER)
				_scatter(WATER, 40)
				if _player_alive():
					player.shake(6.0)
				_strike(-70.0, 70.0, 70.0, 6.0, false, 260.0)
			if _t > 1.2:
				_calm(0.1)
		"mist":
			# 水になって かわし、つめよる
			_dodge_inv = 0.1
			velocity.x = facing * 330.0 if _gap() > 66.0 and _ground_ahead(facing, 24.0) else 0.0
			visuals.modulate.a = 0.3
			_echo(Color(WATER, 0.5), 0.04, 0.25)
			if _t > 0.4:
				visuals.modulate.a = 1.0
				_combo() if _gap() < 90.0 else _iai(1, 0.1)


func _ghost_at(x: float, time: float) -> void:
	var keep := global_position.x
	global_position.x = x
	_echo(Color(WATER, 0.65), 0.0, time + 0.15)
	global_position.x = keep


func _think(delta: float) -> void:
	super._think(delta)
	if not _player_alive():
		return
	var casting: bool = player.state == Player.State.ATTACK and player._attack == "use"
	if casting and not _cast_was and state in [State.CHASE, State.RECOVER] and is_on_floor() and _gap() > 80.0 and _gap() < 300.0 and randf() < 0.65:
		_face()
		_set_mode("mist", "walk")
	_cast_was = casting


func _calm(wait: float) -> void:
	visuals.modulate.a = 1.0
	super._calm(wait * (1.0 if phase == 1 else 0.7))
	queue_redraw()


func _can_flinch(poise_damage: float) -> bool:
	return not (state == State.SPECIAL and _mode in ["iai", "storm", "roar", "mist"]) and super._can_flinch(poise_damage)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "parry" and (from_x - global_position.x) * facing > 0.0:
		if not Game.magic_hit and _gap() < 100.0:
			Game.sfx("clang", 2.0)
			_flash = 1.0
			_face()
			_set_mode("riposte", "cut")
			_hits = [[0.2, -8.0, 84.0, 56.0, riposte_damage, true]]
			queue_redraw()
			if not _hinted:
				_hinted = true
				Game.banner.emit("受け流された", "かまえている間は 斬らずに待つか、魔法で くずそう", WATER)
			return true
	if state == State.IDLE:
		_enter(State.CHASE)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _finish_death(dir: float) -> void:
	_show_self(true)
	visuals.modulate.a = 1.0
	for s in get_tree().get_nodes_in_group("slash_lines") + get_tree().get_nodes_in_group("flying_blades"):
		s.queue_free()
	super._finish_death(dir)


func _draw() -> void:
	if state != State.SPECIAL:
		return
	if _mode == "parry":
		var a := 0.35 + 0.25 * sin(_t * 9.0)
		draw_arc(Vector2(facing * 16.0, -30.0), 27.0, -1.1 if facing > 0 else PI - 1.1, 1.1 if facing > 0 else PI + 1.1, 18, Color(0.5, 0.85, 1.0, a), 2.0)
	elif _mode == "leap" and _n == 2:
		# 落ちてくる場所
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), global_position + Vector2(0, 260), 1))
		if not hit.is_empty():
			var y: float = hit.position.y - global_position.y
			draw_line(Vector2.ZERO, Vector2(0, y), Color(1.0, 0.35, 0.35, minf(0.8, _t * 2.0)), 2.0)
			draw_set_transform(Vector2(0, y - 1.0), 0.0, Vector2(1.0, 0.2))
			draw_circle(Vector2.ZERO, 22.0, Color(1.0, 0.3, 0.3, 0.45))
			draw_set_transform(Vector2.ZERO)


## 強い相手なので、HPの棒は大きく、いつも見せる
func _draw_bar() -> void:
	if state in [State.IDLE, State.DEAD]:
		return
	var w := 74.0
	var y := -_bar_height()
	_bar.draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 6), Color(0.05, 0.04, 0.08))
	_bar.draw_rect(Rect2(-w / 2, y, w * hp / max_hp, 4), Color(0.45, 0.78, 1.0) if phase == 1 else Color(1.0, 0.35, 0.4))
