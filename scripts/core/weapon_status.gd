class_name WeaponStatus
extends Node
## 武器が敵につける「しばらく残る効果」：遅くする・燃える・毒・いばら・こはくで固める・はさみの2回目。
## 敵の子として付き、効果が全部おわると自分で消える。【装備・錬成担当のファイル】

const TICK := 0.5            ## 火と毒のダメージの間かく（秒）
const POISON_MAX := 5        ## 毒がたまる最大の数

var enemy: Enemy
var _slow := 0.0
var _speed := 0.0            # 遅くする前の足の速さ
var _burn := 0.0
var _burn_damage := 0.0
var _poison := 0.0
var _poison_damage := 0.0
var _stacks := 0
var _tick := 0.0
var _thorns := 0
var _thorn_time := 0.0
var _freeze := 0.0
var _freeze_wait := 0.0      # つづけて固められないための待ち時間
var _bite := 0.0
var _bite_damage := 0.0
var _bite_from := 0.0


## その敵の効果の入れ物。無ければ作る
static func on(e: Enemy) -> WeaponStatus:
	var s := e.get_node_or_null("WeaponStatus") as WeaponStatus
	if s == null:
		s = WeaponStatus.new()
		s.name = "WeaponStatus"
		s.enemy = e
		e.add_child(s)
	return s


## 盾や反撃に じゃまされず、ひるませもしないダメージ（毒・火・とげ）
static func quiet_hit(e: Enemy, damage: float) -> void:
	if e.state == Enemy.State.DEAD or e._down:
		return
	var guard := e.front_guard
	var counter := e.counter
	e.front_guard = 0.0
	e.counter = 0.0
	e.take_hit(damage, e.global_position.x - 1.0, 0.0, 0.0)
	e.front_guard = guard
	e.counter = counter


func slow(sec: float, ratio: float) -> void:
	if enemy is Boss:
		ratio = 1.0 - (1.0 - ratio) * 0.5      # ボスには半分だけ効く
	if _slow <= 0.0:
		_speed = enemy.move_speed
		enemy.move_speed = _speed * ratio
	_slow = sec


func burn(damage: float) -> void:
	_burn = 3.0
	_burn_damage = damage


func poison(damage: float) -> void:
	_poison = 4.0
	_poison_damage = damage
	_stacks = mini(_stacks + 1, POISON_MAX)


## いばらを1つ足す。5つたまったら true（はじける）
func add_thorn() -> bool:
	_thorns += 1
	_thorn_time = 6.0
	if _thorns < 5:
		return false
	_thorns = 0
	return true


## こはくで固める。ボスは固まらず、遅くなるだけ
func freeze(sec: float) -> void:
	if enemy is Boss:
		slow(sec, 0.4)
		return
	if _freeze > 0.0 or _freeze_wait > 0.0:
		return
	_freeze = sec
	_freeze_wait = sec + 3.0
	enemy.set_physics_process(false)
	enemy.sprite.speed_scale = 0.0
	WeaponFx.make(enemy, WeaponTraits.center(enemy), "amber_block", {"life": sec})


func second_bite(damage: float, from_x: float) -> void:
	_bite = 0.17
	_bite_damage = damage
	_bite_from = from_x


func _physics_process(delta: float) -> void:
	if enemy.state == Enemy.State.DEAD:
		_release()
		queue_free()
		return
	if _slow > 0.0:
		_slow -= delta
		if _slow <= 0.0:
			enemy.move_speed = _speed
	if _freeze > 0.0:
		_freeze -= delta
		if _freeze <= 0.0:
			_unfreeze()
	_freeze_wait = maxf(0.0, _freeze_wait - delta)
	_thorn_time -= delta
	if _thorn_time <= 0.0:
		_thorns = 0
	if _bite > 0.0:
		_bite -= delta
		if _bite <= 0.0 and enemy.take_hit(_bite_damage, _bite_from, 1.0, 60.0):
			WeaponFx.make(enemy.get_parent(), WeaponTraits.center(enemy), "beetle_greatsword", {"life": 0.3, "weapon_hit": true})
			Game.sfx(WeaponTraits.hit_sound(), -4.0)
	_burn = maxf(0.0, _burn - delta)
	_poison = maxf(0.0, _poison - delta)
	if _poison <= 0.0:
		_stacks = 0
	if _burn > 0.0 or _poison > 0.0:
		_tick += delta
		if _tick >= TICK:
			_tick = 0.0
			var damage := (_burn_damage if _burn > 0.0 else 0.0) + _poison_damage * _stacks
			WeaponFx.make(enemy, WeaponTraits.center(enemy), "burning" if _burn > 0.0 else "poisoned", {"life": 0.5, "seed": randi() % 100})
			quiet_hit(enemy, damage)
	elif _slow <= 0.0 and _freeze <= 0.0 and _freeze_wait <= 0.0 and _thorns == 0 and _bite <= 0.0:
		queue_free()


func _unfreeze() -> void:
	_freeze = 0.0
	enemy.set_physics_process(true)
	enemy.sprite.speed_scale = 1.0


func _release() -> void:
	if _slow > 0.0:
		_slow = 0.0
		enemy.move_speed = _speed
	if _freeze > 0.0:
		_unfreeze()
