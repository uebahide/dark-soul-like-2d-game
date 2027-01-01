class_name Spells
extends RefCounted
## 魔法8種の中身：段階（Lv1〜5）・動き・範囲・敵に残る効果・音。【装備・錬成担当のファイル】
## 名前と説明は scripts/core/game.gd の SPELLS。強さとMPは下の STAGES、育てる値段は COSTS（錬成所の魔導士 scripts/ui/mage_menu.gd）。絵は spell_fx.gd、音は tools/art/spell_sounds.py。
## 威力は「剣の弱攻撃1発＝1.0」。下の数字が、そのまま広さ（16＝1マス）や秒数になる。

const HIT_MP := 1.5            ## 剣で敵を斬るたびに戻るMP
const BURN := 0.2              ## 火：0.5秒ごとのダメージ（威力）。3秒つづく
const FREEZE_TIME := 1.5       ## 氷づけの秒数（ボスは遅くなるだけ）
const CHAIN_RANGE := 90.0
const HEAL_TIME := 4.0         ## いやしの輪が残る秒数
const CHARGE_TIME := 0.4       ## ボタンを長押しして、1段階ためるのにかかる秒数
const MAX_STAGE := 5

## 段階ごとの強さ。左から Lv1〜5。Lv4 が「育てるしくみ」を入れる前の強さ。
## mp＝使うMP、power＝威力、size＝絵の大きさ（当たる広さも いっしょに変わる）
const STAGES := {
	"light_blade": {"mp": [4, 6, 7, 8, 11], "power": [0.7, 0.9, 1.2, 1.5, 2.1], "size": [0.65, 0.8, 0.9, 1.0, 1.4],
		"mark": [1.2, 1.3, 1.45, 1.6, 2.0]},       # しるしが付いた敵への、次の剣の一撃の倍率
	"fire_ball": {"mp": [6, 10, 14, 19, 25], "power": [0.8, 1.2, 1.6, 2.2, 2.8], "size": [0.6, 0.75, 0.9, 1.0, 1.5],
		"burst": [0.4, 0.55, 0.8, 1.0, 1.0], "burn": [0.0, 0.0, 2.0, 3.0, 3.0]},      # はじける大きさ、敵が燃える秒数
	"flame_sword": {"mp": [9, 12, 16, 21, 28], "power": [1.9, 2.7, 3.6, 4.6, 5.8], "size": [0.62, 0.76, 0.9, 1.0, 1.25],
		"burn": [0.0, 2.0, 2.0, 3.0, 4.0], "run": [0, 0, 0, 3, 5]},      # 敵が燃える秒数、地面を走る炎の数（威力は半分。一撃が当たった敵には当たらない）
	"ice_spear": {"mp": [5, 8, 10, 12, 18], "power": [0.8, 1.3, 1.8, 2.4, 3.2], "size": [0.8, 0.9, 1.0, 1.0, 1.2],
		"count": [1, 2, 3, 3, 5], "pierce": [1, 1, 2, 3, 3]},      # やりの数、つらぬく敵の数。Lv4 から、3本当たると氷づけ
	"thunder": {"mp": [10, 13, 16, 20, 27], "power": [1.6, 2.2, 2.9, 3.6, 4.4], "size": [0.6, 0.75, 0.9, 1.0, 1.3],
		"chain": [0, 1, 2, 3, 4]},                 # とびうつる数
	"heal": {"mp": [15, 18, 21, 25, 30], "power": [0.0, 0.0, 0.0, 0.0, 0.0], "size": [0.7, 0.8, 0.9, 1.0, 1.35],
		"total": [0.2, 0.27, 0.34, 0.42, 0.5]},    # ずっと輪の中にいたとき、最大HPの何割もどるか
	"barrier": {"mp": [12, 15, 19, 22, 28], "power": [1.0, 1.4, 1.7, 2.0, 2.6], "size": [0.85, 0.9, 0.95, 1.0, 1.1],
		"blocks": [1, 1, 2, 2, 3]},                # 防げる回数
	"wind_blade": {"mp": [5, 7, 9, 12, 17], "power": [1.0, 1.5, 2.0, 2.5, 3.6], "size": [0.55, 0.7, 0.85, 1.0, 1.5],
		"times": [2, 3, 4, 5, 7]},                 # 当たる回数
}
## 育てると何が変わるか（魔導士の画面に出る。左から Lv1〜5。20文字まで）
const NOTES := {
	"light_blade": ["次の剣が1.2倍", "次の剣が1.3倍", "次の剣が1.45倍", "次の剣が1.6倍", "大きな刃。次の剣が2倍"],
	"fire_ball": ["小さな火を飛ばす", "当たると小さくはじける", "爆発が広がり、2秒もえる", "火柱が立ち、地面ももえる", "大火球。火柱が3本立つ"],
	"flame_sword": ["炎をまとった重い一撃", "炎がのび、敵が2秒もえる", "さらに大きな炎の一撃", "地面を3つの炎が走る", "特大の炎。5つの炎が走る"],
	"ice_spear": ["やりを1本飛ばす", "やりが2本になる", "やりが3本になる", "3本当てると氷づけ", "大きなやりが5本になる"],
	"thunder": ["雷を1つ落とす", "近くの1体へとびうつる", "2体までとびうつる", "3体までとびうつる", "太い雷。4体へとびうつる"],
	"heal": ["HPが2割もどる", "HPが2割7分もどる", "HPが3割4分もどる", "HPが4割2分もどる", "大きな輪。HPが5割もどる"],
	"barrier": ["攻撃を1回防ぐ", "割れたとき強くはじく", "2回まで防ぐ", "2回防ぎ、強くはじく", "3回まで防ぐ"],
	"wind_blade": ["小さな風が2回当たる", "3回当たる", "4回当たる", "竜巻になり5回当たる", "大竜巻。7回当たる"],
}
## 育てる値段。左から Lv2・3・4・5 にするとき。素材は、その魔法が手に入るステージより後の物を使い、少しずつ育つようにする（表は python3 tools/gear_when.py）。
## gold＝お金、souls＝残り火。素材は魔法ごとにちがう（COST_MATS）
const COST_GOLD := [[300, 0], [900, 600], [2600, 2000], [6000, 5000]]
const COST_MATS := {
	"light_blade": [{"bone": 10, "magic": 2}, {"spirit": 5, "scale": 1, "crystal": 1}, {"pearl": 6, "deeplight": 4, "crystal": 1}, {"leaf": 6, "amberorb": 1, "mist": 4}],
	"fire_ball": [{"fang": 10, "magic": 2}, {"ember": 4, "crystal": 1}, {"coral": 8, "coralsteel": 1, "dragoncore": 1}, {"petal": 8, "floweroil": 1, "dragoncore": 1}],
	"flame_sword": [{"ember": 5, "magic": 3}, {"ember": 6, "scale": 1, "alloy": 1}, {"abyssiron": 3, "doubloon": 6, "dragoncore": 1}, {"beetle": 8, "amberorb": 1, "dragoncore": 1}],
	"ice_spear": [{"shell": 10, "magic": 4}, {"coral": 6, "deeplight": 3, "crystal": 1}, {"abyssiron": 4, "jelly": 8, "moonpearl": 1}, {"mist": 8, "amberorb": 1, "beetle": 4}],
	"thunder": [{"doubloon": 6, "magic": 4}, {"thorn": 8, "abyssiron": 2, "crystal": 1}, {"amber": 8, "beetle": 4, "goldbar": 1}, {"beetle": 8, "beetlesteel": 1, "mist": 4}],
	"heal": [{"hide": 6, "magic": 2}, {"spirit": 4, "jelly": 5, "crystal": 1}, {"mermaid": 5, "seaweed": 10, "moonpearl": 1}, {"leaf": 8, "sporemed": 2, "floweroil": 1}],
	"barrier": [{"crabshell": 8, "amber": 4}, {"leaf": 3, "shellplate": 1, "crystal": 1}, {"mist": 4, "crabshell": 10, "moonpearl": 1}, {"glowstone": 4, "beetle": 8, "beetlesteel": 1}],
	"wind_blade": [{"leaf": 3, "silk": 4}, {"petal": 6, "mist": 3, "crystal": 1}, {"glowstone": 3, "mermaid": 4, "seacloth": 1}, {"glowstone": 7, "leaf": 6, "thornthread": 2}],
}


## その段階の数字。例：Spells.of("fire_ball", "power", 3)
static func of(id: String, what: String, stage: int) -> float:
	return float(STAGES[id][what][clampi(stage, 1, MAX_STAGE) - 1])


## その段階で使うMP
static func mp(id: String, stage := 1) -> float:
	return of(id, "mp", stage)


## いまの段階から、次の段階に育てる値段 {"gold", "souls", "mats"}。もう最大なら {}
static func grow_cost(id: String, now: int) -> Dictionary:
	if now < 1 or now >= MAX_STAGE:
		return {}
	return {"gold": COST_GOLD[now - 1][0], "souls": COST_GOLD[now - 1][1], "mats": COST_MATS[id][now - 1]}


static func can_grow(id: String) -> bool:
	var cost := grow_cost(id, Game.spell_level(id))
	if cost.is_empty() or id not in Game.known_spells() or Game.gold < cost["gold"] or Game.souls < cost["souls"]:
		return false
	return cost["mats"].keys().all(func(m): return Game.material_count(m) >= cost["mats"][m])


## 1段階育てる（魔導士の画面から）。お金・残り火・素材をはらう
static func grow(id: String) -> bool:
	if not can_grow(id):
		return false
	var lv := Game.spell_level(id)
	var cost := grow_cost(id, lv)
	Game.gold -= cost["gold"]
	Game.souls -= cost["souls"]
	for m in cost["mats"]:
		Game.materials[m] = Game.material_count(m) - cost["mats"][m]
	Game.set_spell_level(id, lv + 1)          # ここでセーブもする
	Game.souls_changed.emit()
	return true


static func sound(id: String, part: String, volume := -3.0) -> void:
	Game.sfx("spell_%s_%s" % [id, part], volume, 0.04)


## 魔法を出す（player_tools.gd の fire_spell から）。unit＝威力1.0ぶんのダメージ、stage＝段階（1〜5。長押しで ためた分）
static func cast(p: Player, id: String, unit: float, stage := 1) -> void:
	stage = clampi(stage, 1, MAX_STAGE)
	var size := of(id, "size", stage)
	var par := p.get_parent()
	var f := p.facing
	var at := p.global_position
	var hand := at + Vector2(f * 22.0, -26.0)       # 前に出した手（小さい敵にも当たるように、手より少し下）
	var dmg: float = unit * of(id, "power", stage)
	if id == "flame_sword":          # 構えたときに、もう光と音を出してある（flame_ready）
		_flame_slash(p, dmg, unit, size, stage)
		return
	SpellFx.cast(par, at, "circle", {"spell": id, "life": 0.55, "size": 0.7 + stage * 0.12})
	sound(id, "cast", -6.0 + stage)
	match id:
		"light_blade":
			SpellFx.cast(par, hand, id, {"spell": id, "dir": f, "vel": Vector2(f * 300.0, 0), "life": 0.95, "damage": dmg, "size": size, "center": Vector2(0, 2 + 10 * (1.0 - minf(1.0, size))), "area": Vector2(9, 17) * size, "solid": true,
				"tags": ["light", "magic"], "poise": 1.0, "knock": 60.0, "on_hit": _light_hit.bind(of(id, "mark", stage))})
		"fire_ball":
			SpellFx.cast(par, hand, id, {"spell": id, "dir": f, "vel": Vector2(f * 220.0, 0), "life": 1.35, "damage": dmg if stage == 1 else 0.01, "size": size, "center": Vector2(0, 4), "area": Vector2(8, 10) * maxf(1.0, size), "solid": true, "pierce": 1,
				"tags": ["fire", "magic"], "poise": 1.0 if stage == 1 else 0.0, "knock": 60.0 if stage == 1 else 0.0, "on_end": _fire_burst.bind(par, f, dmg, unit, stage)})
		"ice_spear":
			var n := int(of(id, "count", stage))
			for i in n:
				var y: float = [[0], [-3, 6], [-6, 3, 12], [], [-10, -4, 2, 8, 14]][n - 1][i]
				SpellFx.cast(par, hand + Vector2(f * 8.0 * (1 - absi(i * 2 - n + 1) / maxf(1.0, n - 1)), y), id, {"spell": id, "dir": f, "vel": Vector2(f * 360.0, 0), "life": 0.9, "delay": [0.05, 0.0, 0.1, 0.15, 0.2][i], "seed": i, "size": size,
					"damage": dmg / n, "center": Vector2(0, 4), "area": Vector2(14, 8), "solid": true, "pierce": int(of(id, "pierce", stage)), "tags": ["ice", "arrow", "magic"], "poise": 0.6, "knock": 40.0, "on_hit": _ice_hit.bind(stage >= 4)})
		"thunder":
			# 狙いを決めて、少しためてから落とす
			var foe := _nearest(p, hand, 180.0, [], f)
			var spot := WeaponTraits.center(foe) if foe != null else at + Vector2(f * 80.0, -16)
			p.get_tree().create_timer(0.28, false, true).timeout.connect(_thunder.bind(weakref(p), weakref(foe) if foe != null else null, spot, dmg, stage))
		"heal":
			for old in p.get_tree().get_nodes_in_group("heal_ring"):
				old.queue_free()             # 輪は1つだけ
			var ring := SpellFx.cast(par, _floor(p, at + Vector2(0, -4), 40.0, at), id, {"spell": id, "life": HEAL_TIME, "size": size, "each": _heal_step.bind(p, of(id, "total", stage))})
			ring.add_to_group("heal_ring")
			ring.z_index = 1
			sound(id, "hit", -8.0)
		"barrier":
			_clear_shell(p)
			p.tools.barrier = 20.0
			p.tools.barrier_left = int(of(id, "blocks", stage))
			p.tools.barrier_stage = stage
			var shell := SpellFx.cast(p, at, id, {"spell": id, "life": 20.0, "size": size, "layers": p.tools.barrier_left})
			shell.name = "BarrierShell"
			shell.position = Vector2(0, -24)
		"wind_blade":
			SpellFx.cast(par, _floor(p, at + Vector2(f * 14.0, -10), 40.0, at + Vector2(f * 14.0, 0)), id, {"spell": id, "dir": f, "vel": Vector2(f * 85.0, 0), "life": 1.3 + size * 0.8, "size": size, "damage": dmg / of(id, "times", stage),
				"area": Vector2(15, 26) * size, "center": Vector2(0, -28) * size, "again": 0.1, "times": int(of(id, "times", stage)), "solid": true, "tags": ["wind", "magic"], "poise": 0.6, "knock": 0.0,
				"on_hit": _wind_hit.bind(f, size), "each": _wind_step})


# ---------------------------------------------------------------- それぞれの効果
static func _light_hit(e: Enemy, power: float) -> void:
	SpellFx.cast(e.get_parent(), WeaponTraits.center(e), "light_blade_hit", {"spell": "light_blade", "life": 0.45})
	sound("light_blade", "hit")
	if e.state != Enemy.State.DEAD:
		WeaponStatus.on(e).mark(6.0, power)


## 火の玉がはじける。Lv1 は消えるだけ、Lv2・3 は爆発、Lv4 は火柱（まわり2.5マス）と もえる地面、Lv5 は火柱3本
static func _fire_burst(at: Vector2, par: Node, f: int, dmg: float, unit: float, stage: int) -> void:
	var big := of("fire_ball", "burst", stage)
	if stage <= 3:       # 空中で まるく はじける
		SpellFx.cast(par, at + Vector2(0, 4), "fire_pop", {"spell": "fire_ball", "life": 0.35 + stage * 0.12, "size": [0.5, 0.85, 1.25][stage - 1]})
		sound("fire_ball", "hit", -14.0 + stage * 4.0)
		if stage == 1:
			return
	var ground := _floor(par, at + Vector2(-f * 4.0, 0), 60.0, at + Vector2(0, 26))
	var burn := func(e: Enemy) -> void:
		if e.state != Enemy.State.DEAD:
			if of("fire_ball", "burn", stage) > 0.0:
				WeaponStatus.on(e).burn(unit * BURN, true, of("fire_ball", "burn", stage))
	if stage <= 3:
		SpellFx.cast(par, at, "hit_box", {"spell": "fire_ball", "life": 0.3, "damage": dmg, "area": Vector2(40, 34) * big, "tags": ["fire", "magic"], "poise": 1.0 + stage * 0.3, "knock": 90.0, "on_hit": burn})
		return
	var c := at - ground
	SpellFx.cast(par, ground, "fire_ball_hit", {"spell": "fire_ball", "life": 1.0})       # 絵だけ（けむりが残る）
	var wide := 40.0
	if stage == 5:       # 両わきにも、少しおくれて火柱
		wide = 74.0
		for side in [-1, 1]:
			SpellFx.cast(par, _floor(par, ground + Vector2(side * 46.0, -20), 60.0, ground + Vector2(side * 46.0, 0)), "fire_ball_hit", {"spell": "fire_ball", "life": 0.9, "delay": 0.14, "size": 0.9})
	SpellFx.cast(par, ground, "hit_box", {"spell": "fire_ball", "life": 0.6, "damage": dmg, "area": Vector2(wide, 30), "center": Vector2(0, minf(c.y, -20.0)), "tags": ["fire", "magic"], "poise": 2.0, "knock": 120.0, "on_hit": burn})
	sound("fire_ball", "hit", 0.0)
	if c.y > -40.0:
		for side in ([0] if stage == 4 else [-1, 1]):
			SpellFx.cast(par, _floor(par, ground + Vector2(side * 34.0, -20), 60.0, ground + Vector2(side * 34.0, 0)), "fire_ground", {"spell": "fire_ball", "life": 3.0, "delay": 0.4, "each": _fire_step.bind(unit)})
	var p := par.get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(3.0 if stage == 4 else 6.0)


## もえる地面：中に入った敵に火がつく
static func _fire_step(fx: SpellFx, _delta: float, unit: float) -> void:
	for e in _foes(fx):
		var d: Vector2 = e.global_position - fx.global_position
		if absf(d.x) < 34.0 and absf(d.y) < 14.0 and not e.flying:
			WeaponStatus.on(e).burn(unit * BURN, true)


## 炎の剣：主人公の「heavy」の絵のコマごとの、剣のつばの場所（足もとから、右向き）と、刃の向き（度。0＝前、−90＝上）
const FLAME_BLADE := {      # コマごとの [手の x, 手の y, 刃の角度]。絵を作り直したら tools/art3d/anims.py の pack が出す表（hero/meta.json の points）から写す
	"heavy": [[-14, -21, -41], [-16, -23, -61], [-18, -27, -55], [-18, -30, -33], [-19, -33, -26], [-19, -34, -41], [-18, -37, -65], [-15, -37, -63], [12, -23, -67], [16, -15, 14], [11, -13, 40], [11, -14, 35], [12, -14, 26], [16, -17, -1], [14, -26, -65], [7, -22, -37]],
	"heavy_g": [[-9, -21, 148], [-11, -21, 123], [-13, -24, 131], [-14, -29, 153], [-11, -36, 178], [-6, -41, -167], [-1, -44, -170], [2, -44, 179], [6, -45, -171], [23, -29, -106], [19, -12, -35], [13, -6, 17], [12, -6, 19], [11, -6, 20], [10, -6, 20], [10, -5, 19], [10, -5, 20], [10, -6, 21]],
}
## 左向きの絵（体の左側から写した絵）での同じ表。数字は右向きと同じ向きで書く（使う時に うら返す）
const FLAME_BLADE_L := {
	"heavy": [[-8, -23, -22], [-9, -25, -31], [-9, -29, -35], [-10, -33, -25], [-11, -35, -22], [-12, -36, -31], [-15, -38, -50], [-10, -39, -76], [18, -25, -52], [10, -14, 36], [1, -11, 109], [1, -11, 108], [3, -12, 97], [8, -15, 24], [17, -26, -85], [14, -24, -99]],
	"heavy_g": [[-12, -20, 160], [-12, -21, 146], [-12, -24, 144], [-12, -30, 156], [-10, -36, 175], [-7, -41, -175], [-5, -43, -176], [-4, -43, 178], [4, -45, -174], [23, -29, -115], [21, -12, -37], [15, -6, 21], [14, -7, 26], [14, -7, 27], [14, -7, 25], [14, -7, 24], [14, -6, 24], [15, -7, 28]],
}


## 炎の剣：ふりかぶる。剣に火がつき、ふり下ろすまでに大きくなる（player.gd の _start_spell から）
static func flame_ready(p: Player, stage: int) -> void:
	SpellFx.cast(p.get_parent(), p.global_position, "circle", {"spell": "flame_sword", "life": 0.5, "size": 0.7 + stage * 0.12})
	sound("flame_sword", "cast", -7.0 + stage)
	var hold := SpellFx.cast(p, p.global_position, "flame_sword_hold", {"spell": "flame_sword", "dir": p.facing, "life": 0.74, "each": _flame_hold.bind(p, 1.0 + stage * 0.14)})
	_flame_hold(hold, 0.0, p, 1.0 + stage * 0.14)


static func _flame_hold(fx: SpellFx, _delta: float, p: Player, big: float) -> void:
	if p.state != Player.State.ATTACK or p._attack != "flame":      # よろけた・回避した
		fx.queue_free()
		return
	var all: Dictionary = FLAME_BLADE_L if p.facing < 0 else FLAME_BLADE
	var tab: Array = all.get(String(p.sprite.animation), all["heavy"])
	var b: Array = tab[clampi(p.sprite.frame, 0, tab.size() - 1)]
	var f := p.facing
	var back: bool = absf(b[2]) > 90.0       # 刃が うしろを向いているときは、左右を返す（炎は いつも上へのぼる）
	var grow := lerpf(0.35, 1.0, minf(1.0, fx._t / 0.28)) if fx._t < 0.31 else lerpf(0.8, 0.25, (fx._t - 0.31) / 0.43)
	fx.position = Vector2(b[0] * f, b[1])
	fx.scale = Vector2((-f if back else f) * lerpf(0.9, big, 0.35), big * grow)
	fx.rotation = deg_to_rad((b[2] + 180.0 if back else b[2]) * f)


## 炎の剣：大きな炎といっしょに ふりぬく。Lv4 からは、地面を炎が走る
static func _flame_slash(p: Player, dmg: float, unit: float, size: float, stage: int) -> void:
	var f := p.facing
	var hit := []
	sound("flame_sword", "swing", -5.0 + stage)
	p.velocity.x = f * 130.0
	p.shake(1.0 + stage * 0.6)
	SpellFx.cast(p, p.global_position + Vector2(f * 4.0, -35.0 * size), "flame_sword", {"spell": "flame_sword", "dir": f, "life": 0.62, "size": size, "center": Vector2(30, -2) * size, "area": Vector2(40, 36) * size, "pierce": 99,
		"tags": ["fire", "magic", "flame_sword"], "poise": 3.0, "knock": 150.0, "on_hit": _flame_hit.bind(hit, p, unit, stage), "each": _flame_edge.bind(dmg)})
	for i in int(of("flame_sword", "run", stage)):
		var x := f * (64.0 * size + 12.0 + i * 25.0)
		var from := p.global_position + Vector2(0, -14)
		if not p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(x, 0), 1)).is_empty():
			break            # かべの向こうへは行かない
		var spot := _floor(p, from + Vector2(x, 0), 60.0, Vector2.INF)
		if spot == Vector2.INF:
			break            # がけ
		SpellFx.cast(p.get_parent(), spot, "flame_sword_run", {"spell": "flame_sword", "dir": f, "life": 0.6, "delay": 0.16 + i * 0.075, "size": 0.72 + (0.12 if stage == 5 else 0.0) + 0.06 * (i % 2), "each": _flame_run.bind(hit, p, dmg * 0.5, unit, stage)})


## 当たるのは、炎が前へ来てから、ふり終わるまで（炎の絵は そのあとも残る）
static func _flame_edge(fx: SpellFx, _delta: float, dmg: float) -> void:
	fx.damage = dmg if fx._t > 0.115 and fx._t < 0.3 else 0.0


static func _flame_hit(e: Enemy, hit: Array, p: Player, unit: float, stage: int) -> void:
	if hit.is_empty():
		sound("flame_sword", "hit", -6.0 + stage)
		Game.hitstop(0.08 + stage * 0.012)
		p.shake(3.0 + stage)
	hit.append(e)
	_flame_burn(e, unit, stage)


static func _flame_burn(e: Enemy, unit: float, stage: int) -> void:
	if e.state != Enemy.State.DEAD and of("flame_sword", "burn", stage) > 0.0:
		WeaponStatus.on(e).burn(unit * BURN, true, of("flame_sword", "burn", stage))


static func _flame_run(fx: SpellFx, _delta: float, hit: Array, p: Player, dmg: float, unit: float, stage: int) -> void:
	if fx._t > 0.3 or not is_instance_valid(p):
		return
	for e in _foes(fx):
		var d := WeaponTraits.center(e) - fx.global_position
		if e not in hit and absf(d.x) < 24.0 and d.y > -58.0 and d.y < 12.0:
			hit.append(e)
			_strike(e, dmg, 1.5, p.global_position.x, 80.0, "fire")
			_flame_burn(e, unit, stage)
			sound("flame_sword", "hit", -12.0)


static func _ice_hit(e: Enemy, freeze: bool) -> void:
	sound("ice_spear", "hit", -9.0)
	if e.state == Enemy.State.DEAD:
		return
	if freeze and WeaponStatus.on(e).chill():       # 3本当たった
		WeaponStatus.on(e).freeze(FREEZE_TIME, true)
		SpellFx.cast(e.get_parent(), WeaponTraits.center(e) + Vector2(0, 16), "ice_spear_hit", {"spell": "ice_spear", "life": 0.8})
		sound("ice_spear", "hit", -1.0)


## 氷づけが終わると、氷が くだけ散る（weapon_status.gd から）
static func ice_break(at: Vector2, par: Node) -> void:
	SpellFx.cast(par, at, "ice_break", {"spell": "ice_spear", "life": 0.5})
	sound("ice_spear", "break", -5.0)


## 雷が落ちる。近くの敵へ とびうつる（とびうつった雷の威力は半分）
static func _thunder(who: WeakRef, target: WeakRef, spot: Vector2, dmg: float, stage: int) -> void:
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
	for i in int(of("thunder", "chain", stage)) if foe != null else 0:
		var next := _nearest(p, from, CHAIN_RANGE, done)
		if next == null:
			break
		done.append(next)
		from = WeaponTraits.center(next)
		links.append(from - spot)
	SpellFx.cast(p.get_parent(), spot, "thunder", {"spell": "thunder", "life": 0.5, "seed": randi() % 2, "links": links, "size": of("thunder", "size", stage), "damage": 0.0 if foe != null else dmg, "area": Vector2(14, 20), "tags": ["thunder", "magic"], "poise": 2.0, "knock": 100.0})
	for i in done.size():
		var e: Enemy = done[i]
		_strike(e, dmg if i == 0 else dmg * 0.5, 2.0 if i == 0 else 1.0, p.global_position.x, 100.0, "thunder")
	sound("thunder", "hit", -5.0 + stage)
	p.shake(1.0 + stage)


static func _heal_step(fx: SpellFx, delta: float, p: Player, total: float) -> void:
	if not is_instance_valid(p) or p.hp <= 0.0:
		return
	var d := p.global_position - fx.global_position
	if absf(d.x) < 28.0 * fx.size and d.y > -48.0 and d.y < 10.0 and p.hp < Game.max_hp():
		p.hp = minf(Game.max_hp(), p.hp + Game.max_hp() * total / HEAL_TIME * delta)
		p.hp_changed.emit()


## バリアが攻撃を受けた（player_tools.gd の absorb_hit から）。まだ残っていれば1枚へるだけ、最後の1枚なら割れる
static func guard(p: Player) -> void:
	p.tools.barrier_left -= 1
	if p.tools.barrier_left <= 0:
		p.tools.barrier = 0.0
		shatter(p)
		return
	var shell := p.get_node_or_null("BarrierShell") as SpellFx
	if shell != null:
		shell.layers = p.tools.barrier_left
	SpellFx.cast(p.get_parent(), p.global_position + Vector2(0, -22), "barrier_hit", {"spell": "barrier", "life": 0.3, "size": 0.5})
	sound("barrier", "hit", -8.0)


## バリアが割れる：かけらが まわりの敵をはじく（Lv4 で3マスほど）
static func shatter(p: Player) -> void:
	_clear_shell(p)
	var dmg := p.base_damage * Game.magic_mult() * of("barrier", "power", p.tools.barrier_stage)     # 魔法の強さは、魔力と装備の「魔法の力」（game.gd の magic_mult）
	var at := p.global_position + Vector2(0, -22)
	SpellFx.cast(p.get_parent(), at, "barrier_hit", {"spell": "barrier", "life": 0.5, "size": 0.6 + p.tools.barrier_stage * 0.1})
	for e in _foes(p):
		if WeaponTraits.center(e).distance_to(at) < 34.0 + p.tools.barrier_stage * 5.0:
			_strike(e, dmg, 3.0, at.x, 240.0)
	sound("barrier", "hit", 0.0)
	p.shake(4.0)


static func _clear_shell(p: Player) -> void:
	var old := p.get_node_or_null("BarrierShell")
	if old != null:
		old.name = "OldShell"
		old.queue_free()


static func _wind_hit(e: Enemy, f: int, size: float) -> void:
	sound("wind_blade", "hit", -8.0)
	if e is Boss or e.poise_max >= 90.0 or e.state == Enemy.State.DEAD:
		return
	e.velocity = Vector2(f * 85.0, (-40.0 if e.flying else -130.0) * minf(size, 1.2))      # 竜巻といっしょに運ぶ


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
