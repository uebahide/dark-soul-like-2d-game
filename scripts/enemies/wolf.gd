class_name HungryWolf
extends Enemy
## 飢えた狼：すぐには おそってこない。間合いのすぐ外を うろついて、すきをねらう。
## ・うろつく（prowl）：近づくと下がる。回復びんを飲む・背中を向けると、すぐ とびかかってくる
## ・とびかかり（crouch → leap）：低くかまえて光ったら合図。当たっても よけられても、そこで すべって止まる（skid）＝攻めどき
## ・攻撃のあとは とびのかない。少し止まって（rest）、ジリジリ後ろへ下がるだけ（slink）。その間は攻撃してこない（ユーザーの決まり 2027-01-01）
## ・遠ぼえ（howl）：1回だけ。近くの狼を呼び、前と後ろから はさむ。鳴いている間に斬れば止められる
## ・とびかかるのは、いつも1匹ずつ。ほかの狼は待っている
## 絵は tools/art/monsters/wolf.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("狼")
@export var prowl_distance := 84.0      ## うろつくときの主人公との距離
@export var run_speed := 150.0          ## 呼ばれたとき・後ろへ回りこむときの速さ
@export var leap_damage := 12.0         ## とびかかりのダメージ
@export var leap_range := 125.0         ## この距離より近いと とびかかる
@export var crouch_time := 0.5          ## かまえている秒数（合図）
@export var skid_time := 0.95           ## よけられたとき、すべって動けない秒数
@export var land_time := 0.85           ## とびかかりが当たったあと、そこで止まっている秒数
@export var rest_time := 0.55           ## かみついたあと・よろけたあと、止まっている秒数
@export var slink_time := 1.1           ## そのあと、ジリジリ下がる秒数
@export var slink_speed := 24.0         ## 下がる速さ（歩きより ずっとおそい）
@export var skid_bonus := 1.6           ## 動けない間に受けるダメージの倍率
@export var howl_range := 340.0         ## 遠ぼえが届く距離

const HOWL_TIME := 1.1
const AIR_TIME := 0.42

var _mode := ""             # crouch / leap / skid / rest / slink / howl
var _side := 0              # 主人公のどちら側にいたいか（-1＝左、1＝右）
var _howled := false
var _leap_dir := 1


func _ready() -> void:
	super._ready()
	add_to_group("wolves")
	combo_chance = 0.0      # かみついたら、そこで終わり
	roam = 96.0             # のそのそ歩き、地面をかぎ、見回す
	roam_rest = Vector2(1.2, 3.0)
	roam_acts = ["sniff", "sniff", "look"]


## とびのく・うしろへ すりぬける（かけひき）は しない
func _nimble() -> bool:
	return false


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""          # よろけた・倒れた
	super._ai(delta)


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


# ---------- うろつく ----------
func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var toward := 1 if to.x >= 0.0 else -1
	if not _howled and dist > 60.0 and is_on_floor() and _others_asleep():
		_howled = true
		_set_facing(toward)
		_set_mode("howl", "howl")
		if ResourceLoader.exists("res://assets/audio/voice_wolf_howl.wav"):
			EnemyVoice.play(self, "howl", true)
		else:
			Game.sfx("roar", -6.0)
		return
	if is_on_floor():
		_howled = true      # 鳴くのは、見つけたときの1回だけ
	if _side == 0:
		_side = _free_side(-toward)

	# すきを見つけたら、待たずに とびかかる
	var opening: bool = player.state == Player.State.HEAL or (player.facing == toward and dist < 110.0)
	if opening and dist > 50.0:
		_cooldown = minf(_cooldown, 0.2)

	# 反対側へ回りこむ：主人公の横を走りぬける
	if -toward != _side:
		_set_facing(toward)
		if _can_walk(float(toward)):
			velocity.x = move_toward(velocity.x, toward * run_speed, 900.0 * delta)
			_play("run")
			_cooldown = maxf(_cooldown, 0.5)      # 走りぬけた直後には かみつかない
			return
		_side = -toward     # 行けない（がけ・かべ）ので、こちら側でねらう

	_set_facing(toward)
	var want := 0.0
	var ideal := prowl_distance + sin(_t * 1.7 + float(get_instance_id() % 7)) * 16.0
	if dist < ideal - 10.0:
		want = -1.0
	elif dist > ideal + 10.0:
		want = 1.0
	if want < 0.0 and not _ground_at(global_position.x - toward * 24.0):
		want = 0.0          # 後ろは がけ
	if want > 0.0 and not _can_walk(float(toward)):
		want = 0.0
	var speed := run_speed if dist > prowl_distance * 2.0 else (slink_speed if want < 0.0 else move_speed)
	velocity.x = move_toward(velocity.x, want * toward * speed, 600.0 * delta)
	if absf(velocity.x) < 6.0:
		_play("idle")
	elif want < 0.0:
		_walk_back()
	else:
		_play("run" if speed == run_speed and want > 0.0 else "walk")

	if absf(to.y) > sight_height or not is_on_floor():
		return
	# ふみこまれたら かみつく。はなれていれば、順番を待って とびかかる
	if dist < 34.0 and _cooldown < 0.35 and not attacks.is_empty():
		_start_attack(attacks[0])
	elif _cooldown == 0.0 and dist < leap_range and _my_turn():
		_set_mode("crouch", "crouch")
		if not EnemyVoice.has(self, "attack"):
			Game.sfx("roar", -18.0)
		EnemyVoice.play(self, "attack")


## ほかの狼が とびかかろうとしている間は待つ
func _my_turn() -> bool:
	for w in get_tree().get_nodes_in_group("wolves"):
		if w != self and w is HungryWolf and w._mode in ["crouch", "leap"] and absf(w.global_position.x - global_position.x) < 320.0:
			return false
	return true


## 仲間がいない側をえらぶ
func _free_side(first: int) -> int:
	var count := {-1: 0, 1: 0}
	for w in get_tree().get_nodes_in_group("wolves"):
		if w != self and w is HungryWolf and w._side != 0 and w.state != State.DEAD and w.state != State.IDLE and absf(w.global_position.x - global_position.x) < 320.0:
			count[w._side] += 1
	return first if count[first] <= count[-first] else -first


func _others_asleep() -> bool:
	for w in get_tree().get_nodes_in_group("wolves"):
		if _hears(w):
			return true
	return false


func _hears(w: Node) -> bool:
	return w != self and w is HungryWolf and w.state == State.IDLE and absf(w.global_position.x - global_position.x) < howl_range and absf(w.global_position.y - global_position.y) < 90.0


## その場所の足もとに地面があるか
func _ground_at(x: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 12.0), Vector2(x, global_position.y + 26.0), 1 | 8)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


# ---------- とびかかり・すべる・はねる・遠ぼえ ----------
func _do_mode(delta: float) -> void:
	match _mode:
		"crouch":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _player_alive() and _t < crouch_time * 0.7:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= crouch_time:
				_leap()
		"leap":
			if not _hit_done:
				_hit_done = _touch()
				if _hit_done:
					velocity.x *= 0.35
					sprite.play("bite")
			if _t > 0.1 and is_on_floor():
				Game.sfx("land", -8.0)
				_set_mode("skid", "skid")
		"skid":
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if not _ground_at(global_position.x + facing * 20.0):
				velocity.x = 0.0
			if _t >= (land_time if _hit_done else skid_time):
				_slink()
		"rest":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t >= rest_time:
				_slink()
		"slink":
			var away := -float(facing)
			velocity.x = move_toward(velocity.x, away * slink_speed if _ground_at(global_position.x + away * 24.0) else 0.0, 300.0 * delta)
			_walk_back()
			if _t >= slink_time:
				_calm(randf_range(0.3, 0.7))
		"howl":
			velocity.x = 0.0
			if _t >= HOWL_TIME:
				for w in get_tree().get_nodes_in_group("wolves"):
					if _hears(w):
						w.call_by(self)
				_calm(0.6)


## 遠ぼえで呼ばれた：呼んだ狼の反対側へ回りこむ
func call_by(who: HungryWolf) -> void:
	_howled = true
	player = who.player
	home = who.global_position
	if who._side == 0 and _player_alive():
		who._side = 1 if who.global_position.x >= player.global_position.x else -1
	_side = _free_side(-who._side if who._side != 0 else 1)
	_cooldown = randf_range(0.8, 1.4)
	_enter(State.CHASE)


func _leap() -> void:
	# 主人公を少し飛びこえる所まで。とちゅうに がけがあれば、その手前まで
	var to := player.global_position.x - global_position.x if _player_alive() else facing * 60.0
	var far := clampf(absf(to) + 34.0, 50.0, leap_range + 34.0)
	var ok := 0.0
	while ok + 14.0 <= far and _ground_at(global_position.x + facing * (ok + 14.0 + 16.0)):
		ok += 14.0
	if ok < 28.0:
		_calm(0.6)
		return
	_hit_done = false
	_leap_dir = facing
	_set_mode("leap", "leap")
	velocity = Vector2(facing * ok / AIR_TIME, -gravity * AIR_TIME * 0.5)
	Game.sfx("foe_rush", -4.0)


## 主人公のほうを向いたまま、ジリジリ後ろへ下がる。今いる側に とどまる
func _slink() -> void:
	_side = 0
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("slink", "idle")


## 歩く絵を、ゆっくり逆に回す
func _walk_back() -> void:
	if sprite.animation != &"walk" or sprite.get_playing_speed() >= 0.0:
		sprite.play("walk", -0.55)


## かみついたあと：そこで止まる
func _state_recover(_delta: float) -> void:
	_set_mode("rest", "idle")


## 口の先が主人公に届いたか
func _touch() -> bool:
	if not _player_alive():
		return false
	var dx := (player.global_position.x - global_position.x) * facing
	if dx < -10.0 or dx > 38.0 * _size or absf(player.global_position.y - global_position.y) > 34.0 * _size:
		return false
	return player.take_hit(leap_damage * power * (1.4 if elite else 1.0), global_position.x, 160.0, false)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	return super.take_hit(damage * (skid_bonus if _mode == "skid" and not _hit_done else 1.0), from_x, poise_damage, knockback)


## すべっている間は、よろけず そのまま斬られる。とんでいる間も止まらない
func _can_flinch(poise_damage: float) -> bool:
	if _mode in ["skid", "leap"]:
		return false
	return super._can_flinch(poise_damage)


## よろけたあとも、とびのかない。その場で止まってから下がる
func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	if _t >= hurt_time:
		_set_mode("rest", "idle")


# ---------- 合図の光 ----------
func _tell() -> float:
	if _mode == "crouch" and state == State.SPECIAL:
		var left := crouch_time - _t
		return 0.35 + 0.4 * (1.0 - left / tell_time) if left <= tell_time else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode != "crouch" and super._tell_red()


## とびかかっている間は、口だけでなく体に触れても痛い
func _body_danger() -> float:
	return leap_damage if state == State.SPECIAL and _mode == "leap" and not _hit_done else 0.0
