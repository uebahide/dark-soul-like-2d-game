class_name BloodNurse
extends SwiftFoe
## 血糸の看護尼（癒やし手）：背中の糸車から 赤い糸を出し、傷ついた仲間につないで HPをもどす。
## ・手当て（heal）：糸を まん中で斬るか、本人をひるませると止まり、しばらく使えない。
## ・仲間がいる間は うしろに下がっている。ひとりになると、針の三段突き（thrust。黄）と 針投げ（throw。黄）で攻めてくる
## ・狂い血：1.2秒 つながれた仲間は、赤くそまって 攻撃と足が ずっと強くなる
## ・針が当たると、自分のHPも もどる。はなれていると 走りこんで（rush）突いてくる
## rank（ワールド）が上がると、いちどに つなぐ仲間がふえ（1→2→2人）、もどす量もふえる
## 絵は tools/art/monsters/casters.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const RED := Color(1.0, 0.45, 0.5)

@export_group("血糸の看護尼")
@export var rank := 1
@export var needle_damage := 15.0
@export var heal_rate := 0.1         ## 1秒に もどすHP（最大HPの割合）
@export var heal_time := 5.0           ## 手当ての長さ
@export var heal_range := 210.0

var _heal_wait := 0.3
var _look_t := 0.0
var _near_ally := false                # 近くに 生きている仲間がいるか


func _physics_process(delta: float) -> void:
	_heal_wait = maxf(0.0, _heal_wait - delta)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.3
		_near_ally = not _allies(false).is_empty()
	super._physics_process(delta)


## 近くの仲間。hurt なら 傷ついている者だけ（傷の深い順）
func _allies(hurt: bool) -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e == self or e is Boss or e is BloodNurse or e.state == State.DEAD or e._down:
			continue
		if hurt and e.hp > e.max_hp * 0.9:
			continue
		var to := e.global_position - global_position
		if to.length() > heal_range or absf(to.y) > 90.0:
			continue
		var from := global_position + Vector2(0, -30)
		if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, e.global_position + Vector2(0, 0.0 if e.flying else -20.0), 1)).is_empty():
			continue
		out.append(e)
	if hurt:
		out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.hp / a.max_hp < b.hp / b.max_hp)
	return out


func _state_chase(delta: float) -> void:
	if _heal_wait == 0.0 and is_on_floor():
		var list := _allies(true)
		if not list.is_empty():
			_heal(list)
			return
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	if _cooldown == 0.0 and is_on_floor() and absf(player.global_position.y - global_position.y) < sight_height:
		var d := _gap()
		if d < 56.0:
			_thrust()
			return
		if not _near_ally and d < 150.0 and randf() < 0.55:
			_face()
			_set_mode("rush", "walk")
			sprite.speed_scale = 2.0
			return
		if d < 210.0:
			_throw()
			return
	if _near_ally:
		_dance(delta, 110.0, 175.0, move_speed)
	else:
		_dance(delta, 30.0, 50.0, move_speed * 1.4)


func _heal(list: Array) -> void:
	_set_mode("heal")
	_n = 0
	_face_to(list[0])
	Game.sfx("magic", -8.0)
	call_out("赤い糸の手当て", "糸か 本人を斬ると 止まる", RED)
	for i in mini(list.size(), 1 if rank == 1 else 2):
		BloodThread.make(self, list[i])


func _face_to(e: Enemy) -> void:
	_set_facing(1 if e.global_position.x >= global_position.x else -1)


## 糸を斬られた
func thread_cut(from_x: float) -> void:
	_flash = 1.0
	_spawn_spark()
	_heal_wait = 4.5
	_poise = 0.0
	_on_stagger(1.0 if global_position.x >= from_x else -1.0, 40.0)
	_t = -0.7


## 針が当たると 血をすって、自分のHPをもどす
func _strike(near: float, far: float, high: float, damage: float, red := false, push := 130.0) -> bool:
	var ok := super._strike(near, far, high, damage, red, push)
	if ok:
		hp = minf(max_hp, hp + max_hp * 0.07)
		_scatter(RED, 10)
	return ok


## 狂い血：1体につき1回だけ
func _frenzy(e: Enemy) -> void:
	if e.has_meta("frenzy"):
		return
	e.set_meta("frenzy", true)
	e.power *= 1.35
	e.move_speed *= 1.25
	e.tint *= Color(1.5, 0.62, 0.62)
	e.modulate = e.tint
	_scatter(RED, 18, e.global_position)
	call_out("狂い血", "赤くそまった敵は 攻撃が強い", RED)


func _thrust() -> void:
	_face()
	_set_mode("thrust")
	var late := 1.32 if randf() < _tricky() else 1.02      # 3発目を おくらせることがある
	_hits = [[0.4, -4.0, 56.0, 40.0, needle_damage, false], [0.68, -4.0, 58.0, 40.0, needle_damage, false], [late, -4.0, 66.0, 40.0, needle_damage * 1.3, false]]
	EnemyVoice.play(self, "attack")


func _throw() -> void:
	_face()
	_set_mode("throw")
	_hits = [[0.55, 1.0, 0.0, 0.0, 0.0, false]]
	if rank >= 2:
		_hits.append([0.8, 1.0, 0.0, 0.0, 0.0, false])
	if rank >= 3:
		_hits.append([1.2, 1.0, 0.0, 0.0, 0.0, false])


func _do_mode(delta: float) -> void:
	match _mode:
		"heal":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			var live := 0
			for n in get_tree().get_nodes_in_group("blood_threads"):
				var b := n as BloodThread
				if b.nurse != self or not b.good():
					continue
				if _t > 1.2:
					_frenzy(b.ally)
				if _t > 0.3:
					b.ally.hp = minf(b.ally.max_hp, b.ally.hp + b.ally.max_hp * heal_rate * delta)
					b.ally._bar_time = maxf(b.ally._bar_time, 1.0)
				if b.ally.hp < b.ally.max_hp and b.ally.global_position.distance_to(global_position) < heal_range * 1.4:
					live += 1
			var close := _player_alive() and _gap() < 34.0 and absf(player.global_position.y - global_position.y) < 40.0 and _t > 1.2
			if _t > heal_time or close or (live == 0 and _t > 0.4):
				_heal_wait = 1.5 if not close else 3.0
				_calm(0.2)
		"rush":
			_echo(Color(1.0, 0.3, 0.35, 0.4), 0.06)
			velocity.x = facing * 250.0 if _ground_ahead(facing, 20.0) else 0.0
			if _gap() < 46.0 or _t > 0.6 or velocity.x == 0.0:
				_thrust()
		"thrust":
			var last := float(_hits[2][0])
			var hot := false
			for h in _hits:
				hot = hot or (_t > float(h[0]) - 0.05 and _t < float(h[0]) + 0.1)
			velocity.x = move_toward(velocity.x, facing * 130.0 if hot and _ground_ahead(facing, 16.0) else 0.0, 1500.0 * delta)
			sprite.pause()
			sprite.frame = 3 if hot else (4 if _t > last + 0.1 and _t < last + 0.3 else 0)
			if _t > last + 0.55:
				_calm(attack_cooldown * randf_range(0.8, 1.2))
		"throw":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			sprite.pause()
			sprite.frame = 0
			for h in _hits:
				var at := float(h[0])
				if _t >= at - 0.03 and _t < at + 0.13:
					sprite.frame = 3
				if _t >= at and _t - delta < at and _player_alive():
					_face()
					var from := global_position + Vector2(facing * 18.0, -32.0) * _size
					var aim := (player.global_position + Vector2(0, -16) - from).normalized() * 300.0
					for k in 3:            # 3本を 扇に投げる
						FlyingBlade.make(get_parent(), from, aim.rotated((k - 1) * 0.17), needle_damage * 0.8 * power * (1.4 if elite else 1.0), "needle")
			if _t > float(_hits[-1][0]) + 0.45:
				_calm(attack_cooldown * randf_range(1.0, 1.5))
