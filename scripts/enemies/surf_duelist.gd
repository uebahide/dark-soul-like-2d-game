class_name SurfDuelist
extends SwiftFoe
## 波乗りの双剣士：頭が おうむ貝になった、おぼれた剣士。静かに歩いて間合いをつめ、いっきに攻める。
## ・連続斬り（combo。黄）：左、右、ためてから 両手。ためる長さが毎回ちがう
## ・受け流しのかまえ（parry）：この間に正面から剣で斬ると、すぐ突きかえす（riposte。赤）。待つか、魔法か、うしろから
## ・波にのって すべってくる（surf。黄）：とびこえる。止まると 波だけが 先へ走る
## ・とびあがって両手で たたきつけ（leap。黄）、左右へ波。着地したあとが攻めどき
## 絵は tools/art/monsters/surf_duelist.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const BLUE := Color(0.35, 0.7, 0.95)

@export_group("波乗りの双剣士")
@export var cut_damage := 9.0
@export var finish_damage := 15.0
@export var riposte_damage := 18.0
@export var surf_damage := 13.0
@export var leap_damage := 16.0
@export var wave_damage := 9.0

var _parry_wait := 1.5
var _surf_wait := 1.0


func _physics_process(delta: float) -> void:
	_parry_wait = maxf(0.0, _parry_wait - delta)
	_surf_wait = maxf(0.0, _surf_wait - delta)
	super._physics_process(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	if _cooldown == 0.0 and is_on_floor() and absf(player.global_position.y - global_position.y) < sight_height:
		_choose()
		return
	_dance(delta, 44.0, 84.0, move_speed)
	_face()          # 後ずさりでも 相手から目をはなさない


func _choose() -> void:
	var dist := _gap()
	var r := randf()
	_face()
	if dist > 70.0 and dist < 240.0 and _surf_wait == 0.0 and r < 0.6:
		_surf()
	elif dist > 74.0 and dist < 170.0 and r < 0.75:
		_leap()
	elif dist < 74.0:
		if _parry_wait == 0.0 and r < 0.4:
			_parry_wait = randf_range(3.5, 6.0)
			_set_mode("parry")
		elif _surf_wait == 0.0 and r > 0.68 and _back_off():
			_cooldown = 0.0               # とびのいて、そのまま波にのって もどってくる
		else:
			_combo()
	else:
		_cooldown = 0.15
		_side = signf(player.global_position.x - global_position.x)
		_side_t = 0.3


func _combo() -> void:
	_set_mode("combo")
	_side_t = randf_range(0.0, 0.42)        # 最後の一撃の前に ためる長さ
	_hits = [[0.18, -4.0, 56.0, 46.0, cut_damage, false], [0.36, -4.0, 60.0, 46.0, cut_damage, false], [0.74 + _side_t, -4.0, 64.0, 50.0, finish_damage, false]]
	EnemyVoice.play(self, "attack")


func _surf() -> void:
	_surf_wait = randf_range(3.0, 5.0)
	_set_mode("surf")
	_hits = [[0.42, 1.0, 0.0, 0.0, 0.0, false]]
	EnemyVoice.play(self, "attack")


func _leap() -> void:
	_set_mode("leap")
	EnemyVoice.play(self, "attack")


func _do_mode(delta: float) -> void:
	match _mode:
		"combo":
			var last := 0.74 + _side_t
			var go := (_t > 0.12 and _t < 0.42) or (_t > last - 0.08 and _t < last + 0.08)
			velocity.x = move_toward(velocity.x, facing * 150.0 if go and _ground_ahead(facing, 16.0) else 0.0, 1500.0 * delta)
			sprite.pause()
			sprite.frame = 0 if _t < 0.16 else 2 if _t < 0.22 else 3 if _t < 0.34 else 4 if _t < 0.4 else 5 if _t < 0.5 else 7 if _t < last - 0.02 else 9 if _t < last + 0.06 else 11 if _t < last + 0.35 else 12
			if _t > last + 0.12:
				_bonus = 1.3
			if _t > 0.42 and _t < 0.5:
				_face()
			if _t > last + 0.5:
				_calm(attack_cooldown * randf_range(0.7, 1.2))
		"parry":
			velocity.x = move_toward(velocity.x, facing * 16.0 if _ground_ahead(facing) else 0.0, 900.0 * delta)
			_face()
			queue_redraw()
			if _t >= 1.25:
				queue_redraw()
				if _gap() < 80.0:
					_combo()
				else:
					_leap()
		"riposte":
			velocity.x = move_toward(velocity.x, facing * 260.0 if _t > 0.1 and _t < 0.24 and _ground_ahead(facing, 18.0) else 0.0, 2600.0 * delta)
			if _t > 0.1 and _t < 0.26:
				_echo(Color(BLUE, 0.6), 0.04, 0.2)
			if _t >= 0.7:
				_calm(attack_cooldown)
		"surf":
			sprite.pause()
			if _t < 0.42:
				velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
				sprite.frame = 0 if _t < 0.2 else 1
			elif _t < 1.35 and not _done:
				sprite.frame = 2 + int(_t * 10.0) % 2
				velocity.x = facing * 285.0
				_echo(Color(BLUE, 0.45), 0.07, 0.25)
				if int(_t * 12.0) != int((_t - delta) * 12.0):
					_scatter(Color(0.8, 0.95, 1.0), 4, global_position + Vector2(facing * 20.0, 16.0))
				if _next < 2 and _strike(-16.0, 36.0, 26.0, surf_damage):
					_next = 2
				var past := (global_position.x - player.global_position.x) * facing if _player_alive() else 0.0
				if past > 90.0 or not _ground_ahead(facing, 30.0):
					_done = true
					_t = 1.35
					if _ground_ahead(facing, 40.0) and past < 0.0:
						FlyingBlade.make(get_parent(), global_position + Vector2(facing * 26.0, -4.0), Vector2(facing * 240.0, 0), wave_damage * power, "wave").life = 0.6
			else:
				velocity.x = move_toward(velocity.x, 0.0, 1300.0 * delta)
				sprite.frame = 4
				_bonus = 1.3
				if _t > 1.75:
					_calm(attack_cooldown * 0.8)
		"leap":
			sprite.pause()
			if _t < 0.3:
				velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
				sprite.frame = 0
			elif not _done and _n >= 0 and velocity.y == 0.0 and is_on_floor() and _t < 0.34:
				var air := 0.62
				var dx := (player.global_position.x - global_position.x if _player_alive() else facing * 80.0) - facing * 26.0
				velocity = Vector2(clampf(dx / air, -300.0, 300.0), -gravity * air * 0.5)
				_hits = [[0.3 + air - 0.03, 1.0, 0.0, 0.0, 0.0, false]]
				Game.sfx("roll", -4.0)
			elif not _done:
				sprite.frame = 1 if velocity.y < 60.0 else 2
				if velocity.y > 0.0:
					_echo(Color(BLUE, 0.5), 0.05, 0.22)
				if is_on_floor() and _t > 0.5:
					_done = true
					_t = 2.0
					_side_t = 2.0
					velocity.x = 0.0
					Game.sfx("slam", -5.0)
					_strike(-20.0, 60.0, 46.0, leap_damage)
					for s: float in [-1.0, 1.0]:
						FlyingBlade.make(get_parent(), global_position + Vector2(s * 26.0, -4.0), Vector2(s * 210.0, 0), wave_damage * power, "wave").life = 0.55
			else:
				sprite.frame = 4 if _t < 2.4 else 5
				_bonus = 1.4
				if _t > 2.75:
					_calm(attack_cooldown)


## かまえている間の、剣の青い光
func _draw() -> void:
	if state != State.SPECIAL or _mode != "parry":
		return
	var a := 0.35 + 0.25 * sin(_t * 9.0)
	draw_arc(Vector2(facing * 14.0, -24.0) * _size, 21.0 * _size, -1.1 if facing > 0 else PI - 1.1, 1.1 if facing > 0 else PI + 1.1, 16, Color(0.5, 0.85, 1.0, a), 2.0)


func _calm(wait: float) -> void:
	super._calm(wait)
	queue_redraw()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "parry" and (from_x - global_position.x) * facing > 0.0:
		if not Game.magic_hit and _gap() < 90.0:
			Game.sfx("clang", 2.0)
			_flash = 1.0
			_face()
			_set_mode("riposte")
			_hits = [[0.2, -6.0, 66.0, 44.0, riposte_damage, true]]
			queue_redraw()
			call_out("受け流された", "かまえている間は 斬らずに待つか、魔法で くずそう", Color(0.6, 0.9, 1.0))
			return true
		if Game.magic_hit:
			_mode = ""
			_calm(0.6)
			queue_redraw()
			return super.take_hit(damage * 1.3, from_x, 9.0, knockback)
	return super.take_hit(damage, from_x, poise_damage, knockback)


## 波から とびおりる体
func _body_danger() -> float:
	return leap_damage if state == State.SPECIAL and _mode == "leap" and not _done and not is_on_floor() else 0.0
