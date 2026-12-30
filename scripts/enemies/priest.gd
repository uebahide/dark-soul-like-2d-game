class_name HundredPriest
extends Enemy
## 百手の司祭：背中に、いのる手が光の輪のようにならぶ。床から少し うかんでいる。体力は少ない。
## ・いのり（pray）：近くの仲間を光で守る（受けるダメージ7割へらし、ひるまない）。いのっている間に斬ると、手がくずれて長く止まる（broke）
## ・さばき（judge）：主人公の足もとへ、大きな光の手を3回落とす（judging_hand.gd）。動き続ければ よけられる
## ・近づくと 手の波で おしかえし（push）、姿を消して はなれた所に現れる
## 絵は tools/art/monsters/hundred_priest.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("百手の司祭")
@export var bless_range := 200.0        ## いのりが とどく距離
@export var pray_time := 5.0
@export var pray_every := 3.0
@export var hand_damage := 14.0
@export var hand_count := 3
@export var broke_time := 1.8
@export var open_bonus := 1.6

const GAP := 0.5                        # 手を落とす間隔

var _mode := ""             # pray / judge / broke / blink
var _pray_cool := 0.5
var _made := 0
var _friends: Array[Enemy] = []
var _to_x := 0.0
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_pray_cool = maxf(0.0, _pray_cool - delta)
	super._physics_process(delta)
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_made = 0
	_enter(State.SPECIAL)
	if sprite.sprite_frames.has_animation(m):
		sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	visuals.modulate.a = 1.0
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.modulate.a = 1.0
	super._ai(delta)


## 守る相手：近くで戦っている仲間（ほかの司祭とボスはのぞく）
func _find_friends() -> void:
	_friends.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e is HundredPriest and not e is Boss and not e.state in [State.DEAD, State.IDLE] and e.global_position.distance_to(global_position) < bless_range:
			_friends.append(e)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor():
		var to := player.global_position - global_position
		if absf(to.x) < 46.0 * _size and absf(to.y) < 40.0 * _size and _cooldown < 0.9:
			_set_facing(1 if to.x >= 0.0 else -1)
			_start_attack(attacks[0])
			return
		if _pray_cool == 0.0:
			_find_friends()
			if not _friends.is_empty():
				_set_mode("pray")
				Game.sfx("magic", -10.0)
				if not _hinted:
					_hinted = true
					Game.banner.emit("いのりが 敵を守っている", "先に 司祭をたおす", Color(1.0, 0.9, 0.6))
				return
		if _cooldown == 0.0 and absf(to.x) < sight_range and absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("judge")
			EnemyVoice.play(self, "attack", true)
			return
	super._state_chase(delta)


func _state_recover(delta: float) -> void:
	# おしかえしたあとは、姿を消して はなれる
	if _attack != null and _t >= 0.1 and _player_alive() and _blink_spot():
		_attack = null
		_set_mode("blink")
		Game.sfx("magic", -9.0)
		return
	super._state_recover(delta)


## 現れる場所をさがす（床があり、間にかべがない所だけ）
func _blink_spot() -> bool:
	var space := get_world_2d().direct_space_state
	for side in [-facing, facing]:
		for far in [125.0, 95.0]:
			var x: float = player.global_position.x + side * far
			if absf(x - home.x) > leash:
				continue
			var from := global_position + Vector2(0, -18) * _size
			var at := Vector2(x, from.y)
			if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, at + Vector2(side * 10.0, 0), 1)).is_empty():
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 26), 1))
			if not hit.is_empty():
				_to_x = x
				return true
	return false


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"pray":
			_find_friends()
			for f in _friends:
				f.blessed = 0.2
			var near := _player_alive() and global_position.distance_to(player.global_position) < 34.0 * _size and _t > 0.8
			if _t >= pray_time or near or (_friends.is_empty() and _t > 0.5):
				_pray_cool = pray_every
				_calm(0.0)
		"judge":
			if _made < hand_count and _t >= 0.45 + _made * GAP:
				_made += 1
				if _player_alive():
					JudgingHand.make(get_parent(), _floor_under(player.global_position), hand_damage * power * (1.4 if elite else 1.0))
			if _t >= 0.45 + hand_count * GAP + 0.25:
				_calm(attack_cooldown * randf_range(0.8, 1.2))
		"blink":
			visuals.modulate.a = absf(_t - 0.25) / 0.25
			if _made == 0 and _t >= 0.25:
				_made = 1
				global_position.x = _to_x
				_set_facing(1 if player.global_position.x >= _to_x else -1)
			if _t >= 0.5:
				_calm(0.5)
		"broke":
			if _t >= broke_time:
				_steady = steady_time
				_calm(0.4)


func _floor_under(pos: Vector2) -> Vector2:
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(pos + Vector2(0, -8), pos + Vector2(0, 140), 9))
	return hit.position if not hit.is_empty() else pos


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "blink":
		return false
	var praying := state == State.SPECIAL and _mode == "pray"
	if praying or (state == State.SPECIAL and _mode == "broke"):
		damage *= open_bonus
	var hit := super.take_hit(damage, from_x, poise_damage, knockback)
	if hit and praying and state != State.DEAD:
		_pray_cool = pray_every * 2.0
		_set_mode("broke")
		Game.sfx("clang", -4.0)
	return hit


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode in ["broke", "pray"] else super._can_flinch(poise_damage)


func _tell() -> float:
	return 0.35 if state == State.SPECIAL and _mode == "judge" and _t < 0.45 else super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "judge") or (state == State.ATTACK and super._tell_red())


func _draw() -> void:
	if state != State.SPECIAL or _mode != "pray":
		return
	# いのりの光の糸
	var a := Vector2(0, -40) * _size
	for f in _friends:
		if is_instance_valid(f):
			var b := f.global_position - global_position + Vector2(0, 0 if f.flying else -26)
			draw_line(a, b, Color(1.0, 0.85, 0.45, 0.25 + 0.15 * sin(_t * 9.0)), 3.0)
			draw_line(a, b, Color(1.0, 0.96, 0.8, 0.7), 1.0)
