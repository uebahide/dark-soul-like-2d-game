class_name WeaponTraits
extends RefCounted
## 武器の個性。武器ごとの「特別な効果・ふりの速さ・光・音」を、全部ここで決める。【装備・錬成担当のファイル】
## player.gd からは、次の4つだけが呼ばれる：
##   speed()     … ふりの速さ（攻撃の時間と絵の速さにかける）
##   on_swing()  … 剣をふった瞬間。飛ぶ物や地割れを出し、ふる音の名前を返す
##   strike()    … 敵に当てる。ダメージの倍率と、当たったときの効果
##   hit_sound() … 当たった音の名前
## 毒・火・足どめなど「敵にしばらく残る効果」は weapon_status.gd、光と飛ぶ物は weapon_fx.gd。

## ふりの速さごとの数字：[画面に出す言葉, 速さ, ダメージ, ひるませる強さ]
const PACE := {
	"vfast": ["とてもはやい", 1.3, 0.82, 0.7],
	"fast": ["はやい", 1.15, 0.92, 0.85],
	"normal": ["ふつう", 1.0, 1.0, 1.0],
	"slow": ["おそい", 0.85, 1.2, 1.25],
	"vslow": ["とてもおそい", 0.72, 1.42, 1.5],
}
## 武器ごとの、ふりの速さと個性の説明（錬成所の画面に出る。24文字まで）
const TRAITS := {
	"bone_sword": ["normal", "強攻撃で骨のかけらが飛び散る"],
	"fang_dagger": ["fast", "背中から斬ると威力1.5倍"],
	"iron_sword": ["normal", "盾に防がれにくい"],
	"steel_sword": ["normal", "3発目の威力が1.3倍"],
	"silk_rapier": ["fast", "糸がからんで敵が遅くなる"],
	"magic_sword": ["normal", "当てるとMPが回復する"],
	"spirit_blade": ["normal", "当てるとHPを少し吸う"],
	"knight_sword": ["slow", "強攻撃で前に地割れが走る"],
	"ember_sword": ["slow", "敵が燃えて、ダメージが続く"],
	"dragon_sword": ["slow", "強攻撃で竜の炎が前へ飛ぶ"],
	"pirate_cutlass": ["normal", "当てると、ときどきお金が出る"],
	"shell_dagger": ["fast", "続けて当てるほど威力が上がる"],
	"coral_sword": ["normal", "3発目であわが前へ飛ぶ"],
	"pearl_rapier": ["fast", "当てるとスタミナが回復する"],
	"anchor_blade": ["vslow", "強攻撃で前後に大波が立つ"],
	"abyss_blade": ["normal", "敵を手前へ引きよせる"],
	"sea_trident": ["slow", "3発目で水の槍が遠くへ飛ぶ"],
	"venom_dagger": ["vfast", "毒がたまり、ダメージが続く"],
	"mist_dagger": ["vfast", "3発目で一瞬、霧になって無敵"],
	"thorn_rapier": ["fast", "5回当てると、とげがはじけて大ダメージ"],
	"petal_rapier": ["fast", "花びらが舞い、周りの敵も切る"],
	"amber_sword": ["normal", "3発目で敵を少しの間かためる"],
	"beetle_greatsword": ["slow", "強攻撃がはさみになり、2回当たる"],
	"heartwood_sword": ["vslow", "強攻撃で根がつき出て、HPも回復"],
}

## 鍛えた武器の、個性の伸び（＋3 と ＋5 で強くなる）：[何が, ふつう, ＋3, ＋5]。数字は下の up() が読む場所と同じにする
const GROWS := {
	"bone_sword": ["骨のかけら", "5個", "7個", "9個"],
	"fang_dagger": ["背中から斬る威力", "1.5倍", "1.8倍", "2.2倍"],
	"iron_sword": ["盾をぬける力", "75％", "90％", "100％"],
	"steel_sword": ["3発目の威力", "1.3倍", "1.5倍", "1.8倍"],
	"silk_rapier": ["遅くする時間", "2秒", "3秒", "4秒"],
	"magic_sword": ["もどるMP", "3", "4", "6"],
	"spirit_blade": ["吸うHP", "1.5％", "2％", "3％"],
	"knight_sword": ["地割れの威力", "1倍", "1.4倍", "1.8倍"],
	"ember_sword": ["炎の威力", "1倍", "1.5倍", "2倍"],
	"dragon_sword": ["竜の炎の威力", "1倍", "1.3倍", "1.6倍"],
	"pirate_cutlass": ["お金が出る割合", "25％", "35％", "50％"],
	"shell_dagger": ["1回ごとの威力", "＋6％", "＋8％", "＋10％"],
	"coral_sword": ["あわの数", "3個", "4個", "5個"],
	"pearl_rapier": ["もどるスタミナ", "6", "8", "11"],
	"anchor_blade": ["大波の威力", "1倍", "1.3倍", "1.6倍"],
	"abyss_blade": ["引きよせる力", "1倍", "1.3倍", "1.6倍"],
	"sea_trident": ["水の槍の威力", "1倍", "1.3倍", "1.6倍"],
	"venom_dagger": ["毒の威力", "1倍", "1.5倍", "2倍"],
	"mist_dagger": ["霧の時間", "0.45秒", "0.6秒", "0.8秒"],
	"thorn_rapier": ["はじける威力", "1倍", "1.3倍", "1.6倍"],
	"petal_rapier": ["花びらの威力", "1倍", "1.5倍", "2倍"],
	"amber_sword": ["固める時間", "1.3秒", "1.7秒", "2.2秒"],
	"beetle_greatsword": ["2回目の威力", "1倍", "1.3倍", "1.6倍"],
	"heartwood_sword": ["根の威力と回復", "1倍", "1.4倍", "1.8倍"],
}


## 鍛えた段（ふつう・＋3から・＋5）で変わる数
static func up(normal: float, three: float, five: float) -> float:
	return [normal, three, five][Game.forge_tier(weapon())]


static var _combo := 0          # 貝の短剣：続けて当てた回数
static var _combo_at := 0       # 最後に当てた時刻（ミリ秒）
static var _healed := false     # 大樹の大剣：この一ふりで もう回復したか


## いま持っている武器の id（素手のような初期の剣なら ""）
static func weapon() -> String:
	var id: String = Game.equipped.get("weapon", "")
	return id if TRAITS.has(id) else ""


static func pace(id: String) -> Array:
	return PACE[TRAITS[id][0]] if TRAITS.has(id) else PACE["normal"]


## ふりの速さ。落下斬りと、サブ武器・魔法の動きは変えない
static func speed(attack: String) -> float:
	if attack == "use":
		return Subs.speed()       # サブ武器ごとの速さ（魔法は1.0）
	return 1.0 if attack in ["plunge", "cast", "flame"] else pace(weapon())[1]


static func _sound(kind: String, normal: String) -> String:
	var n := "weapon_%s_%s" % [weapon(), kind]
	return n if weapon() != "" and ResourceLoader.exists("res://assets/audio/%s.wav" % n) else normal


static func hit_sound() -> String:
	return _sound("hit", "hit")


## 弱攻撃1発ぶんのダメージ。飛ぶ物や毒は、これの何割かで決める
static func _base(p: Player) -> float:
	return p.base_damage * Game.damage_mult() * pace(weapon())[2]


## 剣をふった瞬間（落下斬りは着地した瞬間）
static func on_swing(p: Player, attack: String, normal_sound: String) -> String:
	var heavy := attack in ["heavy", "plunge"]
	var third := attack == "attack3"
	var d := _base(p)
	var at := p.global_position
	var f := p.facing
	_healed = false
	match weapon():
		"bone_sword":
			if heavy:
				for i in int(up(5, 7, 9)):
					_fx(p, "bone", at + Vector2(f * 26, -18), {"damage": d * 0.3, "vel": Vector2(f * (150 + i * 18), -110 + i * 190.0 / up(5, 7, 9)), "fall": 260.0, "life": 0.5, "area": Vector2(4, 4), "pierce": 1})
		"knight_sword":
			if heavy and p.is_on_floor():
				for i in 4:
					_ground(p, "crack", f * (38 + i * 20), {"damage": d * up(0.5, 0.7, 0.9), "delay": i * 0.06, "life": 0.4, "area": Vector2(10, 12)})
		"dragon_sword":
			if heavy:
				_fx(p, "dragon", at + Vector2(f * 30, -20), {"damage": d * up(1.0, 1.3, 1.6), "vel": Vector2(f * 230, 0), "life": 0.75, "area": Vector2(10, 9), "pierce": 3})
		"coral_sword":
			if third:
				for i in int(up(3, 4, 5)):
					_fx(p, "bubble", at + Vector2(f * 30, -16 - i * 7), {"damage": d * 0.35, "vel": Vector2(f * (105 - i * 18), -12 - i * 8), "life": 1.1, "area": Vector2(6, 6), "pierce": 1, "seed": i})
		"anchor_blade":
			if heavy and p.is_on_floor():
				for side in [1, -1]:
					_ground(p, "wave", f * side * 26, {"damage": d * up(0.7, 0.91, 1.12), "vel": Vector2(f * side * 120, 0), "life": 0.45, "area": Vector2(14, 20), "poise": 1.0, "knock": 170.0, "dir": f * side})
		"sea_trident":
			if third:
				_fx(p, "spear", at + Vector2(f * 34, -18), {"damage": d * up(0.9, 1.17, 1.44), "vel": Vector2(f * 340, 0), "life": 0.6, "area": Vector2(16, 9), "pierce": 4})
		"mist_dagger":
			if third:
				p._invincible = maxf(p._invincible, up(0.45, 0.6, 0.8))
				_fx(p, "mist", at, {"life": 0.5})
		"petal_rapier":
			_fx(p, "petals", at + Vector2(f * 12, -18), {"damage": d * up(0.2, 0.3, 0.4), "life": 0.4, "area": Vector2(44, 26), "poise": 0.0})
		"heartwood_sword":
			if heavy and p.is_on_floor():
				for i in 4:
					_ground(p, "root", f * (34 + i * 17), {"damage": d * up(0.5, 0.7, 0.9), "delay": i * 0.05, "life": 0.5, "area": Vector2(8, 18), "seed": i})
	return _sound("swing", normal_sound)


## 敵に当てる（player.gd の _check_hits から）。当たったら true
static func strike(p: Player, body: Node, damage: float, poise: float, attack: String) -> bool:
	var id := weapon()
	var numbers := pace(id)
	damage *= numbers[2]
	# 強攻撃は もともと盾をくずせる（2.5 以上）。軽い武器でも、そこは残す
	poise = maxf(poise * numbers[3], 2.5) if poise >= 2.5 else poise * numbers[3]
	if not body is Enemy:
		return body.take_hit(damage, p.global_position.x, poise, 90.0)
	var e := body as Enemy
	# 魔法「光の刃」のしるしが付いた敵には、大ダメージ
	var marks := e.get_node_or_null("WeaponStatus") as WeaponStatus
	var marked := marks != null and marks._mark > 0.0
	if marked:
		damage *= marks.mark_power
	# サブ武器「投げナイフ」が刺さっていたら、いっぺんに抜けて その分のダメージ
	var knives := marks._knives if marks != null else 0
	damage += p.base_damage * Game.damage_mult() * Subs.KNIFE_BURST * knives
	if id == "":
		var hit: bool = e.take_hit(damage, p.global_position.x, poise, 90.0)
		if hit:
			_magic_back(e, marks)
		return hit
	var heavy := attack in ["heavy", "plunge"]
	var third := attack == "attack3"
	var guard := e.front_guard
	match id:
		"fang_dagger":
			if e.facing == int(signf(e.global_position.x - p.global_position.x)):   # 敵が向こうを向いている
				damage *= up(1.5, 1.8, 2.2)
		"iron_sword":
			e.front_guard *= up(0.25, 0.1, 0.0)
		"steel_sword":
			if third:
				damage *= up(1.3, 1.5, 1.8)
		"shell_dagger":
			var now := Time.get_ticks_msec()
			_combo = mini(_combo + 1, 7) if now - _combo_at < 1500 else 0
			_combo_at = now
			damage *= 1.0 + up(0.06, 0.08, 0.1) * _combo
	var ok: bool = e.take_hit(damage, p.global_position.x, poise, 90.0)
	if is_instance_valid(e):
		e.front_guard = guard
	if not ok:
		return false
	_magic_back(e, marks)

	var d := _base(p)
	var c := center(e)
	_fx(p, id, c, {"life": 0.36, "weapon_hit": true})
	match id:      # 持ち主に返ってくる効果
		"magic_sword":
			Game.mp = minf(Game.max_mp(), Game.mp + up(3, 4, 6))
		"spirit_blade":
			_heal(p, up(0.015, 0.02, 0.03))
		"pearl_rapier":
			p.stamina = minf(Game.max_stamina(), p.stamina + up(6, 8, 11))
			p.stamina_changed.emit()
		"pirate_cutlass":
			if randf() < up(0.25, 0.35, 0.5) and e.souls > 0:
				Game.drop_loot(e.global_position, "", 0, maxi(3, int(e.souls * 0.05)))
		"heartwood_sword":
			if heavy and not _healed:
				_healed = true
				_heal(p, up(0.05, 0.07, 0.09))
	if e.state == Enemy.State.DEAD:
		return true
	match id:      # 敵に残る効果
		"silk_rapier": WeaponStatus.on(e).slow(up(2, 3, 4), 0.5)
		"ember_sword": WeaponStatus.on(e).burn(d * up(0.1, 0.15, 0.2))
		"venom_dagger": WeaponStatus.on(e).poison(d * up(0.05, 0.075, 0.1))
		"thorn_rapier":
			if WeaponStatus.on(e).add_thorn():
				WeaponStatus.quiet_hit(e, d * up(2.0, 2.6, 3.2))
				_fx(p, "burst", c, {"life": 0.4})
		"amber_sword":
			if third:
				WeaponStatus.on(e).freeze(up(1.3, 1.7, 2.2))
		"abyss_blade":
			var gap := p.global_position.x - e.global_position.x
			if not e is Boss and absf(gap) > 26.0:      # 目の前（26ピクセル）で止まる強さで引く
				e.velocity.x = signf(gap) * minf(sqrt(1000.0 * (absf(gap) - 26.0)), up(150, 195, 240))
		"beetle_greatsword":
			if heavy:
				WeaponStatus.on(e).second_bite(d * up(1.2, 1.56, 1.92), p.global_position.x)
	return true


## 敵の体のまん中
static func center(e: Enemy) -> Vector2:
	return e.global_position + Vector2(0, 0 if e.flying else -16)


## 剣が当たった：MPが少し戻る。光のしるしが付いていたら はじける
static func _magic_back(e: Enemy, marks: WeaponStatus) -> void:
	Game.mp = minf(Game.max_mp(), Game.mp + Spells.HIT_MP)
	if marks == null:
		return
	var knives := marks.pull_knives()
	if knives > 0:
		SubFx.put(e.get_parent(), center(e), "knives_out", {"life": 0.4, "seed": knives})
		Subs.sound("knife", "hit", 0.0)
	if marks.use_mark():
		SpellFx.cast(e.get_parent(), center(e), "light_blade_hit", {"spell": "light_blade", "life": 0.4})
		Spells.sound("light_blade", "hit", -2.0)


static func _heal(p: Player, ratio: float) -> void:
	p.hp = minf(Game.max_hp(), p.hp + Game.max_hp() * ratio)
	p.hp_changed.emit()


static func _fx(p: Player, kind: String, pos: Vector2, opts: Dictionary) -> void:
	if not opts.has("dir"):
		opts["dir"] = p.facing
	WeaponFx.make(p.get_parent(), pos, kind, opts)


## 主人公の前（後ろ）の地面に出す。地面が無い所・かべの向こうには出さない
static func _ground(p: Player, kind: String, dx: float, opts: Dictionary) -> void:
	var space := p.get_world_2d().direct_space_state
	var from := p.global_position + Vector2(0, -12)
	var to := from + Vector2(dx, 0)
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1)).is_empty():
		return
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(to, to + Vector2(0, 30), 1 | 8))
	if not hit.is_empty():
		_fx(p, kind, hit["position"], opts)
