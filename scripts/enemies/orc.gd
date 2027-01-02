class_name ButcherOrc
extends Enemy
## 肉切りのオーク：人の顔の皮のエプロンをつけた、太った豚の大男。
## ・包丁の横なぎ（swing）。ときどき続けて、たたき切り（chop）
## ・たたき切りを外すと、包丁が地面にささって ぬけない（stuck）＝攻めどき
## ・はなれていると、くさりの鉤を投げる（throw → hookout）。当たると引きよせられて（drag）、たたき切りが来る。
##   引きよせられたあと、光ってから振り下ろすので、転がればよけられる。盾なら鉤をはじける
## ・体力が半分より少なく、主人公がはなれていると、肉を食べて回復する（eat）。斬れば止められる
## rank 2（第2ワールド）鮫あごのオーク：たたき切りで 床を波の刃が走る
## rank 3（第3ワールド）百面のオーク：床から骨のとげも走る・横なぎを2回つづける・鉤を外すと すぐもう一度 投げる
## 絵は tools/art/monsters/orc.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("オーク")
@export var rank := 1                   ## 1〜3。大きいほど凶悪（上の説明）
@export var wave_damage := 13.0         ## たたき切りから走る波・とげのダメージ（rank 2から）
@export var hook_damage := 8.0          ## 鉤が当たったときのダメージ
@export var hook_speed := 330.0
@export var hook_range := 185.0         ## 鉤がとどく長さ
@export var hook_wait := 4.0            ## 鉤を投げてから、次に投げるまでの秒数
@export var stuck_time := 1.2           ## 包丁がささっている秒数
@export var stuck_bonus := 1.4          ## その間に受けるダメージの倍率
@export var eat_heal := 0.3             ## 食べ終わると、体力がこの割合もどる
@export var eat_time := 1.8

const HOOK := preload("res://assets/sprites/orc_hook.png")
const HAND := Vector2(38, -40)          # くさりが出る手の場所（右向きのとき）

var _mode := ""             # throw / hookout / hookback / drag / stuck / eat
var _hook := Vector2.ZERO   # 鉤の場所（ステージの座標）
var _hook_cool := 1.0
var _eaten := false
var _chain: Node2D
var _again := false         # 鉤を もう一度投げたか
var _swings := 0            # つづけた 横なぎの数


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	roam = 52.0
	roam_speed = 0.55
	_chain = Node2D.new()
	_chain.z_index = 4
	_chain.visible = false
	add_child(_chain)
	_chain.draw.connect(_draw_chain)


func _exit_tree() -> void:
	_let_go()


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_let_go()
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _let_go() -> void:
	if _chain != null:
		_chain.visible = false
	if holder == self:
		holder = null


func _ai(delta: float) -> void:
	_hook_cool = maxf(0.0, _hook_cool - delta)
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_let_go()
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and _cooldown == 0.0 and is_on_floor():
		var to := player.global_position - global_position
		var dist := absf(to.x)
		if not _eaten and hp < max_hp * 0.5 and dist > 85.0:
			_eaten = true
			_set_mode("eat", "eat")
			return
		if _hook_cool == 0.0 and dist > 78.0 and dist < hook_range and absf(to.y) < 24.0 and not is_instance_valid(holder):
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("throw", "throw")
			EnemyVoice.play(self, "attack")
			return
	super._state_chase(delta)


func _state_attack(delta: float) -> void:
	var chop := _attack.anim == "chop"
	super._state_attack(delta)
	if chop and state == State.ATTACK and _t >= _attack.hit_from + 0.06 and _t - delta < _attack.hit_from + 0.06:
		Game.sfx("slam", -8.0)
		if player != null and is_instance_valid(player) and absf(player.global_position.x - global_position.x) < 150.0:
			player.shake(3.0)
		_quake()
	if state != State.RECOVER:
		return
	if chop and not _hit_done:
		_set_mode("stuck", "stuck")
	elif not chop and randf() < (0.75 if elite else 0.5) and _player_alive() and absf(player.global_position.x - global_position.x) < 90.0:
		# 横なぎから、続けて たたき切り
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
		_swings += 1
		_start_attack(attacks[1] if rank >= 3 and _swings == 1 else attacks[0])
	else:
		_swings = 0


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	match _mode:
		"throw":
			if _t >= 0.6:
				_hook = _hand()
				_chain.visible = true
				_hook_cool = hook_wait
				_set_mode("hookout", "hookout")
				Game.sfx("clang", -10.0)
		"hookout":
			_hook.x += facing * hook_speed * delta
			_catch()
			if _mode == "hookout" and (absf(_hook.x - global_position.x) > hook_range or _wall_at(_hook)):
				_set_mode("hookback", "pull")
		"hookback":
			_hook = _hook.move_toward(_hand(), hook_speed * 0.75 * delta)
			if _hook.distance_to(_hand()) < 6.0:
				if rank >= 3 and not _again and _player_alive():
					_again = true
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
					_set_mode("throw", "throw")
					_t = 0.15
				else:
					_again = false
					_calm(0.5)
		"drag":
			_drag(delta)
		"stuck":
			if _t >= stuck_time:
				_calm(0.4)
		"eat":
			if fmod(_t, 0.45) < delta:
				Game.sfx("hit", -14.0)
			if _t >= eat_time:
				hp = minf(max_hp, hp + max_hp * eat_heal)
				hp_changed.emit()
				_bar_time = 4.0
				_flash = 0.6
				EnemyVoice.play(self, "alert", true)
				_calm(0.3)
	_chain.queue_redraw()


## たたき切りのあと、前へ走るもの（第2・第3ワールドの なかま）
func _quake() -> void:
	if rank < 2:
		return
	var hit := wave_damage * power * (1.4 if elite else 1.0)
	call_out("波の刃" if rank == 2 else "百の叫び", "とびこえる", Color(0.6, 0.9, 1.0) if rank == 2 else Color(1.0, 0.5, 0.4))
	if rank == 2:
		FlyingBlade.make(get_parent(), global_position + Vector2(facing * 66.0 * _size, 0), Vector2(facing * 210.0, 0), hit, "wave").life = 0.9
		return
	for i in 5:
		var at := _path_end(facing, 72.0 + i * 27.0)
		if at == Vector2.INF:
			break
		FrostSpikes.make(get_parent(), at, hit, {"warn": 0.34, "height": 34.0, "delay": i * 0.1, "width": 11.0, "dark": Color(0.2, 0.05, 0.06), "mid": Color(0.62, 0.46, 0.36), "lit": Color(0.96, 0.88, 0.72)})


# ---------- くさりの鉤 ----------
func _hand() -> Vector2:
	return global_position + Vector2(HAND.x * facing, HAND.y) * _size


func _wall_at(at: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = at
	q.collision_mask = 1
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _catch() -> void:
	if not _player_alive():
		return
	# 鉤は胸の高さをまっすぐ飛ぶ。ジャンプでとびこえられる
	var to := player.global_position - _hook
	if absf(to.x) > 13.0 or to.y < 6.0 or to.y > 62.0:
		return
	if not player.take_hit(hook_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, false):
		return
	if player.state == Player.State.HURT and not is_instance_valid(holder):
		holder = self
		_set_mode("drag", "pull")
	else:
		Game.sfx("clang", -4.0)       # 盾で はじかれた
		_set_mode("hookback", "pull")


func _drag(delta: float) -> void:
	if not _player_alive():
		_calm(0.8)
		return
	var goal := global_position.x + facing * 44.0
	var step := clampf(goal - player.global_position.x, -360.0 * delta, 360.0 * delta)
	var hit := player.move_and_collide(Vector2(step, 0.0))
	player.velocity.x = 0.0
	if player.state == Player.State.HURT:
		player._t = 0.0
	_hook = player.global_position + Vector2(0, -20)
	if absf(goal - player.global_position.x) < 4.0 or hit != null or _t > 0.8:
		_calm(0.0)
		if absf(player.global_position.x - global_position.x) < 75.0:
			_start_attack(attacks[0])


func _draw_chain() -> void:
	var a := _hand() - global_position
	var b := _hook - global_position
	var n := int(a.distance_to(b) / 5.0)
	for i in n:
		var at := a.lerp(b, i / float(maxi(n, 1))) + Vector2(0, sin(i / float(maxi(n, 1)) * PI) * 5.0)
		_chain.draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 2) if i % 2 == 0 else Vector2(2, 3)), Color(0.36, 0.33, 0.34) if i % 2 == 0 else Color(0.22, 0.2, 0.22))
	_chain.draw_set_transform(b, 0.0, Vector2(facing, 1))
	_chain.draw_texture_rect(HOOK, Rect2(Vector2(-8, -8), HOOK.get_size() * 0.5), false)      # 2倍細かい絵


# ---------- ダメージ・合図 ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode in ["stuck", "eat"]:
		damage *= stuck_bonus
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and state == State.SPECIAL and _mode == "eat":
		# 食べているところを斬られた：落として、よろける
		_mode = ""
		_on_stagger(1.0 if global_position.x >= from_x else -1.0, 40.0)
	return ok


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode in ["drag", "hookout"] else super._can_flinch(poise_damage)


func _finish_death(dir: float) -> void:
	_let_go()
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "throw" and _t > 0.3:
		return 0.35 + 0.4 * (_t - 0.3) / 0.3
	return super._tell()
