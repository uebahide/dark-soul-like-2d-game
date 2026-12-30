class_name Spells
extends RefCounted
## 魔法7種の中身：動き・範囲・敵に残る効果・音。【装備・錬成担当のファイル】
## 名前・説明・MP・威力は scripts/core/game.gd の SPELLS。絵は spell_fx.gd、音は tools/art/spell_sounds.py。
## 威力は「剣の弱攻撃1発＝1.0」。下の数字が、そのまま広さ（16＝1マス）や秒数になる。

const HIT_MP := 1.5            ## 剣で敵を斬るたびに戻るMP
const MARK_POWER := 1.6        ## 光のしるしが付いた敵への、次の剣の一撃の倍率
const BURN := 0.2              ## 火：0.5秒ごとのダメージ（威力）。3秒つづく
const FREEZE_TIME := 1.5       ## 氷づけの秒数（ボスは遅くなるだけ）
const CHAIN := 3               ## いなずまが とびうつる数
const CHAIN_RANGE := 90.0
const HEAL_TIME := 4.0         ## いやしの輪が残る秒数
const HEAL_TOTAL := 0.4        ## ずっと中にいたとき、最大HPの何割もどるか


static func sound(id: String, part: String, volume := -3.0) -> void:
	Game.sfx("spell_%s_%s" % [id, part], volume, 0.04)


## 魔法を出す（player_tools.gd の fire_spell から）。damage＝威力1.0ぶんのダメージ
static func cast(p: Player, id: String, unit: float) -> void:
	var par := p.get_parent()
	var f := p.facing
	var at := p.global_position
	var hand := at + Vector2(f * 22.0, -26.0)       # 前に出した手（小さい敵にも当たるように、手より少し下）
	var dmg: float = unit * float(Game.SPELLS[id]["power"])
	SpellFx.cast(par, at, "circle", {"spell": id, "life": 0.55})
	sound(id, "cast")
	match id:
		"light_blade":
			SpellFx.cast(par, hand, id, {"spell": id, "dir": f, "vel": Vector2(f * 300.0, 0), "life": 0.95, "damage": dmg, "center": Vector2(0, 2), "area": Vector2(9, 17), "solid": true,
				"tags": ["light", "magic"], "poise": 1.0, "knock": 60.0, "on_hit": _light_hit})
		"fire_ball":
			SpellFx.cast(par, hand, id, {"spell": id, "dir": f, "vel": Vector2(f * 220.0, 0), "life": 1.35, "damage": 0.01, "center": Vector2(0, 4), "area": Vector2(8, 10), "solid": true, "pierce": 1,
				"tags": ["fire", "magic"], "poise": 0.0, "knock": 0.0, "on_end": _fire_burst.bind(par, f, dmg, unit)})
		"ice_spear":
			for i in 3:
				SpellFx.cast(par, hand + Vector2(f * [0, 8, 0][i], [-6, 3, 12][i]), id, {"spell": id, "dir": f, "vel": Vector2(f * 360.0, 0), "life": 0.9, "delay": [0.05, 0.0, 0.1][i], "seed": i,
					"damage": dmg / 3.0, "center": Vector2(0, 4), "area": Vector2(14, 8), "solid": true, "pierce": 3, "tags": ["ice", "arrow", "magic"], "poise": 0.6, "knock": 40.0, "on_hit": _ice_hit})
		"thunder":
			# 狙いを決めて、少しためてから落とす
			var foe := _nearest(p, hand, 180.0, [], f)
			var spot := WeaponTraits.center(foe) if foe != null else at + Vector2(f * 80.0, -16)
			p.get_tree().create_timer(0.28, false, true).timeout.connect(_thunder.bind(weakref(p), weakref(foe) if foe != null else null, spot, dmg))
		"heal":
			for old in p.get_tree().get_nodes_in_group("heal_ring"):
				old.queue_free()             # 輪は1つだけ
			var ring := SpellFx.cast(par, _floor(p, at + Vector2(0, -4), 40.0, at), id, {"spell": id, "life": HEAL_TIME, "each": _heal_step.bind(p)})
			ring.add_to_group("heal_ring")
			ring.z_index = 1
			sound(id, "hit", -8.0)
		"barrier":
			_clear_shell(p)
			p.tools.barrier = 20.0
			var shell := SpellFx.cast(p, at, id, {"spell": id, "life": 20.0})
			shell.name = "BarrierShell"
			shell.position = Vector2(0, -24)
		"wind_blade":
			SpellFx.cast(par, _floor(p, at + Vector2(f * 14.0, -10), 40.0, at + Vector2(f * 14.0, 0)), id, {"spell": id, "dir": f, "vel": Vector2(f * 85.0, 0), "life": 2.1, "damage": dmg / 5.0,
				"area": Vector2(15, 26), "center": Vector2(0, -28), "again": 0.1, "times": 5, "solid": true, "tags": ["wind", "magic"], "poise": 0.6, "knock": 0.0,
				"on_hit": _wind_hit.bind(f), "each": _wind_step})


# ---------------------------------------------------------------- それぞれの効果
static func _light_hit(e: Enemy) -> void:
	SpellFx.cast(e.get_parent(), WeaponTraits.center(e), "light_blade_hit", {"spell": "light_blade", "life": 0.45})
	sound("light_blade", "hit")
	if e.state != Enemy.State.DEAD:
		WeaponStatus.on(e).mark(6.0)


## 火の玉がはじける：火柱（まわり2.5マス）と、もえる地面
static func _fire_burst(at: Vector2, par: Node, f: int, dmg: float, unit: float) -> void:
	var ground := _floor(par, at + Vector2(-f * 4.0, 0), 60.0, at + Vector2(0, 26))
	var burn := func(e: Enemy) -> void:
		if e.state != Enemy.State.DEAD:
			WeaponStatus.on(e).burn(unit * BURN, true)
	var c := at - ground
	SpellFx.cast(par, ground, "fire_ball_hit", {"spell": "fire_ball", "life": 1.0})       # 絵だけ（けむりが残る）
	SpellFx.cast(par, ground, "hit_box", {"spell": "fire_ball", "life": 0.6, "damage": dmg, "area": Vector2(40, 30), "center": Vector2(0, minf(c.y, -20.0)), "tags": ["fire", "magic"], "poise": 2.0, "knock": 120.0, "on_hit": burn})
	sound("fire_ball", "hit", 0.0)
	if c.y > -40.0:
		SpellFx.cast(par, ground, "fire_ground", {"spell": "fire_ball", "life": 3.0, "delay": 0.4, "each": _fire_step.bind(unit)})
	var p := par.get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(3.0)


## もえる地面：中に入った敵に火がつく
static func _fire_step(fx: SpellFx, _delta: float, unit: float) -> void:
	for e in _foes(fx):
		var d: Vector2 = e.global_position - fx.global_position
		if absf(d.x) < 34.0 and absf(d.y) < 14.0 and not e.flying:
			WeaponStatus.on(e).burn(unit * BURN, true)


static func _ice_hit(e: Enemy) -> void:
	sound("ice_spear", "hit", -9.0)
	if e.state == Enemy.State.DEAD:
		return
	if WeaponStatus.on(e).chill():       # 3本当たった
		WeaponStatus.on(e).freeze(FREEZE_TIME, true)
		SpellFx.cast(e.get_parent(), WeaponTraits.center(e) + Vector2(0, 16), "ice_spear_hit", {"spell": "ice_spear", "life": 0.8})
		sound("ice_spear", "hit", -1.0)


## 氷づけが終わると、氷が くだけ散る（weapon_status.gd から）
static func ice_break(at: Vector2, par: Node) -> void:
	SpellFx.cast(par, at, "ice_break", {"spell": "ice_spear", "life": 0.5})
	sound("ice_spear", "break", -5.0)


## 雷が落ちる。近くの敵へ とびうつる（とびうつった雷の威力は半分）
static func _thunder(who: WeakRef, target: WeakRef, spot: Vector2, dmg: float) -> void:
	var p := who.get_ref() as Player
	if p == null or not p.is_inside_tree():
		return
	var foe: Enemy = target.get_ref() as Enemy if target != null else null
	if foe != null and foe.state != Enemy.State.DEAD:
		spot = WeaponTraits.center(foe)
	else:
		foe = null
	var links := []
	var done: Array = [foe] if foe != null else []
	var from := spot
	for i in CHAIN if foe != null else 0:
		var next := _nearest(p, from, CHAIN_RANGE, done)
		if next == null:
			break
		done.append(next)
		from = WeaponTraits.center(next)
		links.append(from - spot)
	SpellFx.cast(p.get_parent(), spot, "thunder", {"spell": "thunder", "life": 0.5, "seed": randi() % 2, "links": links, "damage": 0.0 if foe != null else dmg, "area": Vector2(14, 20), "tags": ["thunder", "magic"], "poise": 2.0, "knock": 100.0})
	for i in done.size():
		var e: Enemy = done[i]
		_strike(e, dmg if i == 0 else dmg * 0.5, 2.0 if i == 0 else 1.0, p.global_position.x, 100.0, "thunder")
	sound("thunder", "hit", 0.0)
	p.shake(5.0)


static func _heal_step(fx: SpellFx, delta: float, p: Player) -> void:
	if not is_instance_valid(p) or p.hp <= 0.0:
		return
	var d := p.global_position - fx.global_position
	if absf(d.x) < 28.0 and d.y > -48.0 and d.y < 10.0 and p.hp < Game.max_hp():
		p.hp = minf(Game.max_hp(), p.hp + Game.max_hp() * HEAL_TOTAL / HEAL_TIME * delta)
		p.hp_changed.emit()


## バリアが割れる（player_tools.gd の absorb_hit から）：かけらが まわり3マスの敵をはじく
static func shatter(p: Player) -> void:
	_clear_shell(p)
	var dmg := p.base_damage * Game.damage_mult() * (1.0 + Game.equip("magic")) * float(Game.SPELLS["barrier"]["power"])
	var at := p.global_position + Vector2(0, -22)
	SpellFx.cast(p.get_parent(), at, "barrier_hit", {"spell": "barrier", "life": 0.5})
	for e in _foes(p):
		if WeaponTraits.center(e).distance_to(at) < 54.0:
			_strike(e, dmg, 3.0, at.x, 240.0)
	sound("barrier", "hit", 0.0)
	p.shake(4.0)


static func _clear_shell(p: Player) -> void:
	var old := p.get_node_or_null("BarrierShell")
	if old != null:
		old.name = "OldShell"
		old.queue_free()


static func _wind_hit(e: Enemy, f: int) -> void:
	sound("wind_blade", "hit", -8.0)
	if e is Boss or e.poise_max >= 90.0 or e.state == Enemy.State.DEAD:
		return
	e.velocity = Vector2(f * 85.0, -40.0 if e.flying else -130.0)      # 竜巻といっしょに運ぶ


## 竜巻は地面にそって進む（段差は1マスまで）
static func _wind_step(fx: SpellFx, delta: float) -> void:
	var y := _floor(fx, fx.global_position + Vector2(0, -17), 40.0, fx.global_position).y
	fx.global_position.y = move_toward(fx.global_position.y, y, 160.0 * delta)


# ---------------------------------------------------------------- 道具
static func _strike(e: Enemy, dmg: float, poise: float, from_x: float, knock := 100.0, element := "") -> void:
	Game.magic_hit = true
	Elements.now = element      # 属性（scripts/core/elements.gd）
	e.take_hit(dmg, from_x, poise, knock)
	Game.magic_hit = false
	Elements.now = ""


static func _foes(n: Node) -> Array:
	return n.get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and e.state != Enemy.State.DEAD and e.hp > 0.0)


## いちばん近い、かべに かくれていない敵。side が 0 でなければ、そちら側だけ
static func _nearest(n: Node2D, from: Vector2, reach: float, skip: Array, side := 0) -> Enemy:
	var best: Enemy = null
	for e in _foes(n):
		var c := WeaponTraits.center(e)
		var d := c - from
		if e in skip or d.length() > reach or absf(d.y) > 90.0 or (side != 0 and d.x * side < -14.0):
			continue
		if not n.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, c, 1)).is_empty():
			continue
		best = e
		reach = d.length()
	return best


## from の真下の地面。無ければ other
static func _floor(n: Node, from: Vector2, depth: float, other: Vector2) -> Vector2:
	var hit := (n as Node2D).get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), 1 | 8))
	return other if hit.is_empty() else hit["position"]
