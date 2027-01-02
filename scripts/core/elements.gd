class_name Elements
extends RefCounted
## 属性（火・氷・雷・風・光・毒・水）と、敵との相性。【本体の担当のファイル。敵の表はモンスター担当と相談して直す】
##
## しくみ：
##   1. 攻撃する側が、当てる直前に Elements.now = "fire" のように属性を入れ、当てたあと "" にもどす
##      （魔法とサブ武器は tags から自動で決まる。剣は WEAPONS の表）
##   2. 敵は enemy.gd の take_hit の中で Elements.scale(self) を1回だけ呼び、ダメージにかける
##   3. 弱点なら WEAK 倍、効きにくい属性なら RESIST 倍。頭の上に「弱点！」「効かない」が出る
##
## 敵を足したら FOES に1行足す（名前は scenes/enemies/ のファイル名）。書かなければ、相性なし。

const WEAK := 1.5        ## 弱点の属性で攻めたときの倍率
const RESIST := 0.25     ## 効きにくい属性で攻めたときの倍率（ほとんど効かない）

## 属性の名前と色
const NAMES := {"fire": "火", "ice": "氷", "thunder": "雷", "wind": "風", "light": "光", "poison": "毒", "water": "水"}
const COLORS := {
	"fire": Color(1.0, 0.55, 0.25), "ice": Color(0.6, 0.88, 1.0), "thunder": Color(0.85, 0.78, 1.0), "wind": Color(0.6, 1.0, 0.8),
	"light": Color(1.0, 0.92, 0.55), "poison": Color(0.75, 0.55, 0.95), "water": Color(0.45, 0.7, 1.0),
}

## 魔法の属性（画面に出す用。当たりの属性は spells.gd の tags で決まるので、そろえておく）
const SPELLS := {"light_blade": "light", "fire_ball": "fire", "flame_sword": "fire", "ice_spear": "ice", "thunder": "thunder", "wind_blade": "wind"}
## サブ武器の属性（画面に出す用。当たりの属性は subs.gd の tags）
const SUBS := {"bomb": "fire"}
## 属性のある剣。ふつうの攻撃も、飛ぶ物も、全部この属性になる
const WEAPONS := {
	"ember_sword": "fire", "dragon_sword": "fire",
	"coral_sword": "water", "anchor_blade": "water", "sea_trident": "water",
	"venom_dagger": "poison",
}

## 剣から飛ぶ物（weapon_fx.gd の kind）の属性
const FX := {"dragon": "fire", "bubble": "water", "wave": "water", "spear": "water"}

## 敵との相性。weak＝弱点、resist＝ほとんど効かない
const FOES := {
	# ---- 第1ワールド：枯れ森と墓地
	"skeleton": {"weak": ["light"], "resist": ["poison"]},
	"skeleton_fiend": {"weak": ["light"], "resist": ["poison"]},
	"archer": {"weak": ["light"], "resist": ["poison"]},
	"crawler": {"weak": ["fire", "light"], "resist": ["poison"]},
	"hand": {"weak": ["light"], "resist": ["poison"]},
	"wolf": {"weak": ["fire"]},
	"spider": {"weak": ["fire"], "resist": ["poison"]},
	"crow": {"weak": ["wind"]},
	"centipede": {"weak": ["fire"], "resist": ["poison"]},
	"rock_beetle": {"weak": ["ice"], "resist": ["fire"]},
	"orc": {"weak": ["poison"]},
	"troll": {"weak": ["fire", "poison"]},
	"boss_red_wolf": {"weak": ["fire"]},
	"boss_grave_wolf": {"weak": ["fire"], "resist": ["ice"]},
	"assassin": {"weak": ["fire", "wind"]},            # 羽が もえる・とばされる
	# ---- お城
	"soldier": {"weak": ["wind", "water"]},            # 頭のろうそくが消える
	"bat": {"weak": ["wind", "fire"]},
	"heavy_knight": {"weak": ["thunder"], "resist": ["wind"]},
	"headless": {"weak": ["thunder", "light"], "resist": ["poison"]},
	"reaper": {"weak": ["light"], "resist": ["poison", "ice"]},
	"boss_ash_king": {"weak": ["wind"], "resist": ["fire"]},
	# ---- 地下牢と水路
	"jailer": {"weak": ["thunder"]},
	"gazer": {"weak": ["light"]},
	"bloated": {"weak": ["ice"], "resist": ["water"]},
	"fishman": {"weak": ["thunder"], "resist": ["water"]},
	"ooze": {"weak": ["ice", "water"], "resist": ["fire", "poison"]},      # とけた鉄の体
	"boss_warden": {"weak": ["thunder"], "resist": ["water"]},
	# ---- 灰の大聖堂
	"priest": {"weak": ["poison", "fire"], "resist": ["light"]},
	"paladin": {"weak": ["thunder"], "resist": ["light"]},
	"ghost": {"weak": ["light"], "resist": ["poison"]},
	"boss_bishop": {"weak": ["thunder"], "resist": ["light"]},
	# ---- 鍛冶場：火の敵。火は ほとんど効かない
	"forge_guard": {"weak": ["water", "ice"], "resist": ["fire"]},
	"smith": {"weak": ["water", "ice"], "resist": ["fire"]},
	"ember_bat": {"weak": ["water", "wind"], "resist": ["fire"]},
	"dragon": {"weak": ["ice", "water"], "resist": ["fire"]},
	"boss_giant": {"weak": ["ice", "water"], "resist": ["fire"]},
	# ---- 王墓：氷の敵
	"spearman": {"weak": ["fire"], "resist": ["ice"]},
	"ice_knight": {"weak": ["fire", "thunder"], "resist": ["ice"]},
	"ice_dragon": {"weak": ["fire"], "resist": ["ice", "water"]},
	"boss_first_king": {"weak": ["fire"], "resist": ["ice"]},
	# ---- 骸骨・オーク・トロールの なかま
	"w2_fiend": {"weak": ["thunder", "light"], "resist": ["water", "poison"]},
	"w3_fiend": {"weak": ["fire", "light"], "resist": ["poison"]},
	"w2_orc": {"weak": ["thunder"], "resist": ["water"]},
	"w3_orc": {"weak": ["ice"], "resist": ["fire"]},
	"w2_troll": {"weak": ["thunder"], "resist": ["water"]},
	"w3_troll": {"weak": ["fire"], "resist": ["poison"]},
	# ---- 魔法を使う敵（どのワールドにも出る）。魔導師は 自分の使う属性が効きにくい
	"mage": {"weak": ["water"], "resist": ["fire"]},
	"w2_mage": {"weak": ["thunder"], "resist": ["ice"]},
	"w3_mage": {"weak": ["wind", "poison"], "resist": ["fire", "thunder", "ice"]},
	"nurse": {"weak": ["fire"]},
	"w2_nurse": {"weak": ["fire"]},
	"w3_nurse": {"weak": ["fire"]},
	"summoner": {"weak": ["light"], "resist": ["poison"]},
	"w2_summoner": {"weak": ["light"], "resist": ["poison"]},
	"w3_summoner": {"weak": ["light"], "resist": ["poison"]},
	# ---- 第2ワールド：海。水は ほとんど効かない
	"w2_clam": {"weak": ["thunder"], "resist": ["water"]},
	"w2_crab": {"weak": ["thunder"], "resist": ["water"]},
	"w2_deepfish": {"weak": ["light"], "resist": ["water"]},
	"w2_duelist": {"weak": ["thunder"], "resist": ["water"]},
	"w2_den_boss": {"weak": ["thunder", "fire"], "resist": ["water", "ice"]},      # 沈んだ町の わき道の番人
	"w2_eel": {"weak": ["ice"], "resist": ["thunder", "water"]},
	"w2_fishman": {"weak": ["thunder"], "resist": ["poison", "water"]},
	"w2_golem": {"weak": ["light"], "resist": ["poison", "water"]},
	"w2_jelly": {"weak": ["ice"], "resist": ["thunder", "water"]},
	"w2_knight": {"weak": ["thunder"], "resist": ["water"]},
	"w2_mermaid": {"weak": ["ice"], "resist": ["water"]},
	"w2_pirate": {"weak": ["light", "fire"], "resist": ["poison"]},
	"w2_serpent": {"weak": ["ice"], "resist": ["poison", "water"]},
	"w2_shark": {"weak": ["thunder", "poison"], "resist": ["water"]},
	"w2_wisp": {"weak": ["wind"], "resist": ["fire"]},
	"boss_w2_captain": {"weak": ["thunder"], "resist": ["water"]},
	"boss_w2_idol": {"weak": ["ice"], "resist": ["water", "poison"]},
	"boss_w2_king": {"weak": ["thunder"], "resist": ["water"]},
	"boss_w2_lantern": {"weak": ["light"], "resist": ["water"]},
	"boss_w2_octopus": {"weak": ["thunder"], "resist": ["water"]},
	"boss_w2_witch": {"weak": ["thunder"], "resist": ["water", "poison"]},
	# ---- 第3ワールド：森と沼。草木は火に弱く、毒は ほとんど効かない
	"w3_beetle": {"weak": ["ice"]},
	"w3_flower": {"weak": ["fire"], "resist": ["water"]},
	"w3_guard": {"weak": ["fire"], "resist": ["water"]},
	"w3_hunter": {"weak": ["fire"], "resist": ["wind", "poison"]},     # 木の葉の体。風には のる
	"w3_mist": {"weak": ["wind"], "resist": ["water", "poison"]},
	"w3_moth": {"weak": ["fire", "wind"]},
	"w3_shroom": {"weak": ["fire"], "resist": ["poison"]},
	"w3_snake": {"weak": ["ice"], "resist": ["poison"]},
	"w3_thorn": {"weak": ["fire"], "resist": ["poison"]},
	"w3_toad": {"weak": ["thunder"], "resist": ["poison", "water"]},
	"w3_treant": {"weak": ["fire"], "resist": ["water"]},
	"w3_wasp": {"weak": ["wind"], "resist": ["poison"]},
	"w3_witch": {"weak": ["fire"], "resist": ["poison"]},
	"boss_w3_heart": {"weak": ["fire"], "resist": ["water", "poison"]},
	"boss_w3_knight": {"weak": ["fire", "thunder"], "resist": ["poison"]},  # 中身は 糸と根
	"boss_w3_queen": {"weak": ["wind"], "resist": ["poison"]},
	"boss_w3_toad": {"weak": ["ice"], "resist": ["poison", "water"]},
	"boss_w3_witch": {"weak": ["fire"], "resist": ["poison"]},
	"boss_w3_worm": {"weak": ["ice"], "resist": ["thunder"]},
}

static var now := ""          ## いま当てている攻撃の属性（"" は属性なし）
static var _said := {}        # 敵ごとの、最後に文字を出した時刻（出しすぎないため）


## 仕かけ用の印（tags）の中から属性をさがす。無ければ ""
static func of_tags(tags: Array) -> String:
	for t in tags:
		if NAMES.has(t):
			return t
	return ""


## いま持っている剣の属性。無ければ ""
static func weapon() -> String:
	return WEAPONS.get(Game.equipped.get("weapon", ""), "")


## 敵の名前（scenes/enemies/ のファイル名）。触手などの「体の一部」（EnemyPart）は、持ち主の名前
static func key(e: Node) -> String:
	if e is EnemyPart and is_instance_valid((e as EnemyPart).boss):
		e = (e as EnemyPart).boss
	return e.scene_file_path.get_file().get_basename()


## この敵に element の攻撃を当てたときの倍率（1.0＝ふつう）
static func rate(e: Node, element: String) -> float:
	if element == "":
		return 1.0
	var foe: Dictionary = FOES.get(key(e), {})
	if element in foe.get("resist", []):
		return RESIST
	if element in foe.get("weak", []):
		return WEAK
	return 1.0


## enemy.gd の take_hit から呼ぶ：いまの攻撃（now）の倍率を返し、弱点・効かないの文字と音を出す
static func scale(e: Node2D) -> float:
	var r := rate(e, now)
	if r == 1.0:
		return 1.0
	var id := e.get_instance_id()
	var t := Time.get_ticks_msec()
	if t - int(_said.get(id, -9999)) >= 700:
		if _said.size() > 60:
			_said.clear()
		_said[id] = t
		var top: float = e.call("_bar_height") if e.has_method("_bar_height") else 40.0
		if r > 1.0:
			pop(e, "弱点！", COLORS[now], top)
			Game.sfx("hit", -3.0, 0.0)
		else:
			pop(e, "効かない", Color(0.86, 0.86, 0.92), top)
			Game.sfx("clang", -7.0)
	return r


## 敵の頭の上に、浮かんで消える文字を出す
static func pop(e: Node2D, text: String, color: Color, top := 40.0) -> void:
	var par := e.get_parent()
	if par == null:
		return
	var l := Label.new()
	l.text = text
	l.size = Vector2(96, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 60
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED      # 暗いステージでも読める
	l.material = m
	par.add_child(l)
	l.global_position = e.global_position + Vector2(-48, -minf(top, 70.0) - 26.0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tw.tween_callback(l.queue_free)


## 画面に出す印：「　〔火〕」。属性が無ければ ""
static func tag(element: String) -> String:
	return "　〔%s〕" % NAMES[element] if NAMES.has(element) else ""


## 魔法・サブ武器・装備の名前のうしろに付ける印
static func tag_of(kind: String, id: String) -> String:
	match kind:
		"spell": return tag(SPELLS.get(id, ""))
		"sub": return tag(SUBS.get(id, ""))
	return tag(WEAPONS.get(id, ""))
