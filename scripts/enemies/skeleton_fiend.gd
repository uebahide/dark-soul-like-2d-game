class_name SkeletonFiend
extends SkeletonDigger
## 血ぬれの怨骨：墓場の骸骨（skeleton.gd）の、強くて凶悪な なかま。次がちがう：
## ・土の下をもぐって追ってきて、足もとから飛び出す（tunnel → burst）
## ・身をかがめてから、とびかかる（pounce）。着地のあとは つめが地面にささって動けない＝攻めどき
## ・のびる腕のあと、下からもう一度斬り上げる（attack → attack3）
## ・投げた頭が主人公を追いかけ、その間、体も つめでおそってくる
## ・体力が半分より減ると、さけんで速くなる（roar）
## ・組み上がるとき、まわりの地面から骨のとげを出す
## rank 2（第2ワールド）珊瑚食いの怨骨：着地と飛び出しで、左右へ さんごの とげが走る
## rank 3（第3ワールド）根まといの鬼骨：とげが もっと遠くまで走り、とびかかりを 2回つづける
## 絵は tools/art/monsters/fiend.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("怨骨")
@export var rank := 1                   ## 1〜3。大きいほど凶悪（上の説明）
@export var tunnel_speed := 84.0        ## 土の下を進む速さ
@export var burst_damage := 22.0        ## 足もとから飛び出したときのダメージ
@export var claw_damage := 14.0         ## 頭がない間の つめのダメージ
@export var spike_damage := 14.0        ## 組み上がるときの とげのダメージ
@export var stuck_time := 1.0           ## とびかかりのあと、動けない秒数
@export var stuck_bonus := 1.4          ## 動けない間に受けるダメージの倍率
@export var chain_chance := 0.7         ## のびる腕のあと、斬り上げにつなげる確率
@export var rage_ratio := 0.5           ## 体力がこの割合を下回ると怒る

const TUNNEL_MAX := 3.0
const BURST_WARN := 0.4
const CROUCH_TIME := 0.55
const AIR_TIME := 0.5

var _mode := ""             # crouch / air / stuck / roar（とびかかりと さけび）
var _phase := ""            # 土の中：tunnel / warn / burst
var _pt := 0.0              # _phase の経過秒数
var _raged := false
var _claw_t := 0.0          # つめ：0より大きい間は ふっている
var _claw_wait := 0.0
var _claw_hit := false
var _leaps := 0             # つづけて とびかかった回数


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL and not _down:
			_brave = maxf(0.0, _brave - delta)
			_do_mode(delta)
			return
		_mode = ""          # よろけた・倒れた
	super._ai(delta)


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim)


# ---------- 土の下から追ってくる ----------
func _state_buried(delta: float) -> void:
	_pt += delta
	if _phase == "":
		velocity.x = 0.0
		if _player_alive():
			var to := player.global_position - global_position
			if absf(to.x) < wake_range and absf(to.y) < 60.0:
				_phase = "tunnel"
				_pt = 0.0
				sprite.play("tunnel")
				Game.sfx("slam", -14.0)
	elif _phase == "tunnel":
		var dx := player.global_position.x - global_position.x if _player_alive() else 0.0
		_set_facing(1 if dx >= 0.0 else -1)
		var stop := not _can_walk(float(facing))
		velocity.x = 0.0 if stop else facing * tunnel_speed
		if absf(dx) < 8.0 or _pt > TUNNEL_MAX or (stop and _pt > 0.6):
			_phase = "warn"         # 土が大きくもり上がって知らせる
			_pt = 0.0
			Game.sfx("land", -2.0)
	elif _phase == "warn":
		velocity.x = 0.0
		visuals.position.x = sin(_pt * 70.0) * 1.5
		if _pt >= BURST_WARN:
			visuals.position.x = 0.0
			_phase = "burst"
			_pt = 0.0
			collision_layer = 4
			sprite.play("burst")
			Game.sfx("slam", -4.0)
			_touch(26.0, burst_damage, true, 40.0)
			_run_spikes()
	else:
		velocity.x = 0.0
		if _pt >= 0.7:
			_wake()


## 体が主人公に重なっていたら当てる
func _touch(reach: float, damage: float, unblockable: bool, tall: float) -> bool:
	if not _player_alive():
		return false
	var to := player.global_position - global_position
	if absf(to.x) > reach * _size or absf(to.y) > tall * _size:
		return false
	return player.take_hit(damage * power * (1.4 if elite else 1.0), global_position.x, 200.0, unblockable)


# ---------- とびかかり ----------
func _start_attack(a: AttackData) -> void:
	if a.anim == "pounce":
		if not _can_land():
			_cooldown = 0.3
			_enter(State.CHASE)
			return
		_attack = a
		_hit_done = false
		_leaps = 0
		_set_mode("crouch", "crouch")
		if not EnemyVoice.play(self, "attack"):
			Game.sfx("roar", -14.0)
		return
	super._start_attack(a)


## 着地する所に地面があるか（穴や溶岩へは とばない）
func _can_land() -> bool:
	if not _player_alive():
		return false
	var x := player.global_position.x
	for sx in [x - 8.0, x, x + 8.0]:
		var q := PhysicsRayQueryParameters2D.create(Vector2(sx, global_position.y - 24.0), Vector2(sx, global_position.y + 30.0), 1 | 8)
		if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return absf(x - home.x) < leash


func _do_mode(delta: float) -> void:
	match _mode:
		"crouch":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _player_alive():
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= CROUCH_TIME:
				if not _can_land():
					_calm(0.3)
					return
				_set_mode("air", "pounce")
				velocity.y = -gravity * AIR_TIME * 0.5
				velocity.x = clampf((player.global_position.x - global_position.x) / AIR_TIME, -330.0, 330.0)
				_brave = maxf(_brave, AIR_TIME)
				Game.sfx("foe_rush", -2.0)
		"air":
			if not _hit_done:
				_hit_done = _touch(24.0, _attack.damage, false, 34.0)
			if _t > 0.12 and is_on_floor():
				Game.sfx("land", 0.0)
				_run_spikes()
				_leaps += 1
				if rank >= 3 and _leaps < 2 and _can_land():
					_hit_done = false
					_set_mode("crouch", "crouch")       # もういちど とびかかる
					_t = 0.1
					return
				_set_mode("stuck", "stuck")
				_brave = 0.0
		"stuck":
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if _t >= stuck_time:
				_calm(0.2)
		"roar":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t >= 0.7:
				_calm(0.0)


## 左右へ 順番に つき出す とげ（第2・第3ワールドの なかま）。ジャンプか、間をあけて よける
func _run_spikes() -> void:
	if rank < 2:
		return
	call_out("さんごの とげ走り" if rank == 2 else "根のとげ走り", "とびこえるか はなれる", Color(1.0, 0.6, 0.5) if rank == 2 else Color(0.7, 1.0, 0.45))
	for dir: float in [-1.0, 1.0]:
		for i in rank:
			var at := _path_end(dir, 34.0 + i * 30.0)
			if at == Vector2.INF:
				break
			var look_: Dictionary = {"dark": Color(0.28, 0.05, 0.1), "mid": Color(0.78, 0.24, 0.24), "lit": Color(1.0, 0.62, 0.52)} if rank == 2 else {"dark": Color(0.08, 0.06, 0.04), "mid": Color(0.36, 0.27, 0.16), "lit": Color(0.62, 0.78, 0.34)}
			FrostSpikes.make(get_parent(), at, spike_damage * power, look_.merged({"warn": 0.42, "height": 24.0 + rank * 5.0, "delay": i * 0.14, "width": 12.0}))


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.RECOVER)


# ---------- 往復の斬りつけ ----------
func _state_attack(delta: float) -> void:
	var a := _attack
	super._state_attack(delta)
	if a.anim == "attack" and state == State.RECOVER and _player_alive() and randf() < chain_chance:
		var to := player.global_position - global_position
		if absf(to.x) < 120.0 and absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			for b in attacks:
				if b.anim == "attack3":
					_start_attack(b)


# ---------- 頭がない間も、つめでおそう ----------
func _state_headless(delta: float) -> void:
	if state == State.ATTACK and _t < _attack.total:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		return
	if state != State.RECOVER:
		_enter(State.RECOVER)
	_claw_wait -= delta
	var to := player.global_position - global_position if _player_alive() else Vector2(999, 0)
	if _claw_t > 0.0:
		_claw_t -= delta
		var active := _claw_t < 0.3 and _claw_t > 0.12
		velocity.x = move_toward(velocity.x, facing * 150.0 if active and _can_walk(float(facing)) else 0.0, 1400.0 * delta)
		if active and not _claw_hit and to.x * facing > -6.0:
			_claw_hit = _touch(38.0, claw_damage, false, 34.0)
		return
	_set_facing(1 if to.x >= 0.0 else -1)
	if absf(to.x) < 44.0 and absf(to.y) < 40.0 and _claw_wait <= 0.0:
		_claw_t = 0.5
		_claw_wait = 1.1
		_claw_hit = false
		sprite.play("claw")
		Game.sfx("foe_claw", -6.0)
		return
	_play("headless")
	var near := absf(to.x) < 34.0 or not _can_walk(float(facing))
	velocity.x = move_toward(velocity.x, 0.0 if near else facing * move_speed * 0.7, 500.0 * delta)


func catch_skull() -> void:
	_claw_t = 0.0
	super.catch_skull()


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _mode == "stuck":
		damage *= stuck_bonus
	var result := super.take_hit(damage, from_x, poise_damage, knockback)
	if result and not _raged and not _down and state != State.DEAD and hp <= max_hp * rage_ratio and not is_headless():
		_raged = true
		move_speed *= 1.35
		attack_cooldown *= 0.6
		modulate = modulate * Color(1.35, 0.85, 0.85)
		_brave = 1.5
		_set_mode("roar", "roar")
		if not EnemyVoice.play(self, "alert", true):
			Game.sfx("roar", -6.0)
	return result


func _state_down(delta: float) -> void:
	var was := _rising
	super._state_down(delta)
	if _rising and not was:
		# 組み上がりはじめ：まわりの地面から 骨のとげ（光って知らせてから出る）
		for x in [-30.0, 30.0, -54.0, 54.0]:
			BossHazard.make(get_parent(), global_position + Vector2(x, 0), "spike", spike_damage * power, Color(0.85, 0.3, 0.3), {"warn": 0.55, "height": 34.0, "delay": 0.0 if absf(x) < 40.0 else 0.15})


# ---------- 攻撃の合図 ----------
func _tell() -> float:
	if _hidden:
		return 0.7 if _phase == "warn" and fmod(_pt, 0.14) < 0.08 else 0.0
	if _mode == "crouch":
		return 0.0 if _t < CROUCH_TIME - 0.3 else 0.35 + 0.4 * (_t - CROUCH_TIME + 0.3) / 0.3
	if is_headless() and _claw_t > 0.3:
		return 0.5
	return 0.0 if _mode != "" else super._tell()


func _tell_red() -> bool:
	return _hidden or (_mode == "" and super._tell_red())
