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
var _magic := false          # 火が魔法のものか（魔法しか効かない敵にも効く）
var mark_power := 1.6        # しるしの倍率（光の刃の段階で変わる）
var _mark := 0.0            # 光のしるしの残り時間
var _mark_fx: SpellFx
var _knives := 0            # 刺さっている投げナイフの数
var _knife_time := 0.0
var _knife_fx: SubFx
var _chill := 0             # 氷のやりが当たった数
var _chill_time := 0.0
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


func burn(damage: float, magic := false, sec := 3.0) -> void:
	_burn = maxf(_burn, sec)
	_burn_damage = damage
	_magic = magic


## 魔法「光の刃」のしるし。次に剣で斬ると大ダメージ（weapon_traits.gd の strike）
func mark(sec: float, power := 1.6) -> void:
	_mark = sec
	mark_power = power
	if not is_instance_valid(_mark_fx):
		_mark_fx = SpellFx.cast(enemy, Vector2.ZERO, "light_mark", {"spell": "light_blade", "life": 99.0})
		_mark_fx.position = Vector2(0, -26 if enemy.flying else -44)


## しるしがあれば消して true
func use_mark() -> bool:
	if _mark <= 0.0:
		return false
	_mark = 0.0
	if is_instance_valid(_mark_fx):
		_mark_fx.queue_free()
	return true


## サブ武器「投げナイフ」が刺さった。剣で斬ると、いっぺんに抜けて大ダメージ（weapon_traits.gd の strike）
func add_knife() -> void:
	_knives = mini(_knives + 1, Subs.KNIFE_MAX)
	_knife_time = 6.0
	if not is_instance_valid(_knife_fx):
		_knife_fx = SubFx.put(enemy, WeaponTraits.center(enemy) - enemy.global_position, "knives_stuck", {"life": 99.0})
	_knife_fx.seed = _knives


## 刺さったナイフを全部ぬいて、数を返す
func pull_knives() -> int:
	var n := _knives
	_knives = 0
	if is_instance_valid(_knife_fx):
		_knife_fx.queue_free()
	return n


## 氷のやりが当たった。3本たまったら true
func chill() -> bool:
	_chill += 1
	_chill_time = 1.2
	if _chill < 3:
		return false
	_chill = 0
	return true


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
func freeze(sec: float, ice := false) -> void:
	if enemy is Boss:
		slow(sec, 0.4)
		return
	if _freeze > 0.0 or _freeze_wait > 0.0:
		return
	_freeze = sec
	_freeze_wait = sec + 3.0
	enemy.set_physics_process(false)
	enemy.sprite.speed_scale = 0.0
	if ice:
		SpellFx.cast(enemy, WeaponTraits.center(enemy), "ice_block", {"spell": "ice_spear", "life": sec, "seed": randi() % 2, "on_end": Spells.ice_break.bind(enemy.get_parent())})
	else:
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
	if _mark > 0.0:
		_mark -= delta
		if _mark <= 0.0 and is_instance_valid(_mark_fx):
			_mark_fx.queue_free()
	if _knives > 0:
		_knife_time -= delta
		if _knife_time <= 0.0:
			pull_knives()
	_chill_time -= delta
	if _chill_time <= 0.0:
		_chill = 0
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
			WeaponFx.make(enemy, WeaponTraits.center(enemy), "burning" if _burn > 0.0 else "poisoned", {"life": 0.5, "seed": randi() % 100})
			# 火と毒は属性がちがうので、べつべつに当てる（相性は scripts/core/elements.gd）
			if _burn > 0.0:
				Game.magic_hit = _magic
				Elements.now = "fire"
				quiet_hit(enemy, _burn_damage)
				Game.magic_hit = false
			if _poison > 0.0 and _stacks > 0 and is_instance_valid(enemy):
				Elements.now = "poison"
				quiet_hit(enemy, _poison_damage * _stacks)
			Elements.now = ""
	elif _slow <= 0.0 and _freeze <= 0.0 and _freeze_wait <= 0.0 and _thorns == 0 and _bite <= 0.0 and _mark <= 0.0 and _chill == 0 and _knives == 0:
		queue_free()


func _unfreeze() -> void:
	_freeze = 0.0
	enemy.set_physics_process(true)
	enemy.sprite.speed_scale = 1.0


func _release() -> void:
	if is_instance_valid(_mark_fx):
		_mark_fx.queue_free()
	pull_knives()
	if _slow > 0.0:
		_slow = 0.0
		enemy.move_speed = _speed
	if _freeze > 0.0:
		_unfreeze()
