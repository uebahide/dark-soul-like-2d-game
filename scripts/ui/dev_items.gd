class_name DevItems
## 開発パネル（dev_panel.gd）の、ページごとの中身。【開発室担当のファイル】
## 敵・装備・サブ武器・魔法・技・矢・ステージは、ゲームの表から自動で作る。だから 新しく足した物は、ここを直さなくても ならぶ。
##
## 1つの物：{"t": 名前, "d": 説明, "i": 絵, "v": 右に出す言葉を返す関数, "on": 印をつけるかを返す関数, "a": 決定で すること, "s": 左右で すること（-1 か 1 が入る）}
## "h" だけの行は 見出し。見出しの "cols" は、その下のならべ方（2＝2列）

const PAGES := [["新しい物", "start", "news"], ["敵", "attack", "foes"], ["装備", "gear", "gear"], ["サブと魔法", "sub", "tools"], ["強さ", "up", "power"], ["場所", "walk", "places"], ["調べる", "aim", "watch"]]
const STAT_NAMES := {"vitality": ["生命力", "HPが増える"], "endurance": ["持久力", "スタミナが増える"], "strength": ["筋力", "攻撃力が上がる"], "defense": ["防御力", "受けるダメージが へる"], "magic": ["魔力", "魔法が強くなり、MPも増える"]}

static var _name_cache := {}


static func build(page: String, p: Node) -> Array:
	return Callable(DevItems, page).call(p)


static func head(text: String, cols := 1) -> Dictionary:
	return {"h": text, "cols": cols}


static func onoff(f: Callable) -> Callable:
	return func() -> String: return "する" if f.call() else "しない"


# ---------------------------------------------------------------- 新しい物
static func news(p: Node) -> Array:
	var out := [head("えらんで決定を押すと、要る物を持って、ためせる場所へ行く")]
	for n in DevNews.LIST:
		out.append({"t": n["name"], "d": n["text"], "v": func() -> String: return n["day"], "a": p.run_news.bind(n)})
	return out


# ---------------------------------------------------------------- 敵
static func foe_name(path: String) -> String:
	var id := path.get_file().get_basename()
	if not _name_cache.has(id):
		var s := Game.foe_name(id)
		if s == "":                  # ボスと、まだステージに置いていない敵
			var e: Node = load(path).instantiate()
			s = str(e.get("display_name"))
			e.free()
		_name_cache[id] = s
	return _name_cache[id]


static func foe_icon(path: String) -> String:
	return "res://assets/ui/foes/%s.png" % path.get_file().get_basename()


static func power_name(stage: String) -> String:
	if stage == "":
		return "いまの場所のまま"
	for lv in Game.travel_levels():
		if lv["path"].get_file().get_basename() == stage:
			return lv["name"]
	return stage


static func foes(p: Node) -> Array:
	var out := [head("敵の出し方")]
	out.append({"t": "もう一度 出す", "d": "前に出した敵を消して、同じ敵を 同じ数だけ 出し直す。遊んでいる時に 0 を押しても できる。", "a": p.again, "v": func() -> String: return "0"})
	out.append({"t": "敵を全部消す", "d": "いまいる敵を、全部消す。", "a": p._clear_enemies})
	out.append({"t": "出す数", "d": "一度に出す敵の数。", "v": func() -> String: return "%d体" % p.count, "s": func(by: int) -> void: p.count = wrapi(p.count + by, 1, 7)})
	out.append({"t": "出す場所", "d": "「場所をえらぶ」にすると、マップを見わたして、敵を出す場所を決められる。", "v": func() -> String: return "場所をえらぶ" if p.pick_place else "主人公の前", "s": func(_by: int) -> void: p.pick_place = not p.pick_place})
	out.append({"t": "敵の強さ", "d": "体力と攻撃を、えらんだステージの敵と同じ強さにする。これから出す敵に効く。", "v": func() -> String: return power_name(Game.dev_power), "s": p.turn_power})
	out.append({"t": "強敵にする", "d": "「古強者の」がつく、大きくて強い敵にして出す。", "v": onoff(func() -> bool: return p.elite), "s": func(_by: int) -> void: p.elite = not p.elite})
	var groups := {}
	var order := []
	var where := {}
	for lv in Game.travel_levels():
		var w := Game.world_of(lv["path"])
		var name_: String = lv["name"] if Game.stage_open(lv["path"]) else ("第1ワールドの ほかの敵" if w == 0 else "第%dワールドの敵" % (w + 1))
		for id in lv["foes"]:
			if not where.has(id):
				where[id] = name_
		if not order.has(name_):
			order.append(name_)
	order.append("ボス")
	order.append("まだステージに いない敵")
	for path in p._enemy_paths():
		var id: String = path.get_file().get_basename()
		var g: String = "ボス" if id.begins_with("boss_") else where.get(id, "まだステージに いない敵")
		if not groups.has(g):
			groups[g] = []
		groups[g].append({"t": foe_name(path), "i": foe_icon(path), "d": "この敵を出す。主人公の少し前に 出てくる。" if g != "ボス" else "このボスを出して、すぐに戦いを始める。", "a": p.summon.bind([path])})
	for g in order:
		if groups.has(g):
			out.append(head(g, 2))
			out += groups[g]
	return out


# ---------------------------------------------------------------- 装備
static func gear(p: Node) -> Array:
	var out := [head("えらぶと、手に入れて身に着ける。もう一度えらぶと はずす")]
	out.append({"t": "装備を全部はずす", "d": "武器・防具・アクセサリーを 全部はずして、はじめの姿にもどす。", "a": p.strip_gear})
	out.append({"t": "アクセサリーを着けられる数", "d": "一度に着けられる アクセサリーの数。", "v": func() -> String: return "%dつ" % Game.accessory_slots, "s": func(by: int) -> void: p.accessory_slots(by)})
	out.append({"t": "いまの武器を 鍛えた段", "d": "装備している武器を鍛えた段を、＋0〜＋5に変える。段が上がると攻撃力が増え、＋3と＋5では 武器の個性も強くなる。", "v": p.forge_name, "s": p.turn_forge})
	for slot in Game.SLOTS:
		out.append(head(Game.SLOTS[slot], 2))
		for id in Game.EQUIPMENT:
			var e: Dictionary = Game.EQUIPMENT[id]
			if e["slot"] == slot:
				out.append({"t": e["name"], "i": "res://assets/icons/%s.png" % id, "d": e["desc"], "on": Game.is_equipped.bind(id), "a": p.wear.bind(id)})
	return out


# ---------------------------------------------------------------- サブ武器・魔法・矢
static func tools(p: Node) -> Array:
	var out := [head("まとめて")]
	out.append({"t": "サブ武器と魔法と矢を ぜんぶ持つ", "d": "サブ武器と魔法を全部手に入れて、矢を いっぱいにする。", "a": p._all_tools})
	out.append({"t": "魔法のレベルを 全部1つ上げる", "d": "レベル5の次は、レベル1にもどる。", "a": p._spell_levels})
	out.append(head("サブ武器（G）　決定：使う物にする　左右：改造のレベル"))
	for id in Game.SUBWEAPONS:
		var s: Dictionary = Game.SUBWEAPONS[id]
		out.append({"t": s["name"], "i": "res://assets/icons/sub_%s.png" % id, "d": "%s。　Lv2：%s。　Lv3：%s。" % [s["more"], s["up"][0], s["up"][1]], "on": func() -> bool: return Game.sub_equipped == id,
			"v": func() -> String: return "持っていない" if Game.sub_level(id) == 0 else "Lv%d" % Game.sub_level(id), "a": p.take_sub.bind(id), "s": p.turn_sub.bind(id)})
	out.append(head("魔法（F）　決定：使う物にする　左右：魔法のレベル"))
	for id in Game.SPELLS:
		out.append({"t": Game.SPELLS[id]["name"], "i": "res://assets/icons/spell_%s.png" % id, "d": Game.SPELLS[id]["desc"] + "。F を長押しすると、覚えているレベルまで ためられる。", "on": func() -> bool: return Game.current_spell() == id,
			"v": func() -> String: return "Lv%d" % Game.spell_level(id) if Game.known_spells().has(id) else "覚えていない", "a": p.take_spell.bind(id), "s": p.turn_spell.bind(id)})
	out.append(head("矢　決定：いっぱいにして、使う矢にする"))
	for id in Items.ARROWS:
		out.append({"t": Game.MATERIALS[id], "i": "res://assets/icons/%s.png" % id, "d": Items.ARROWS[id]["desc"] + "。", "on": func() -> bool: return Game.current_arrow() == id,
			"v": func() -> String: return "%d本" % Game.material_count(id), "a": p.take_arrow.bind(id)})
	return out


# ---------------------------------------------------------------- 強さ
static func power(p: Node) -> Array:
	var out := [head("いまの強さ")]
	out.append({"t": "無敵", "d": "敵の攻撃を受けても、傷つかない。", "v": onoff(func() -> bool: return Game.dev_invincible), "s": func(_by: int) -> void: p._toggle_invincible()})
	out.append({"t": "スタミナとMPを へらさない", "d": "攻撃・回避・魔法を、いくらでも続けて使える。", "v": onoff(func() -> bool: return p.endless), "s": func(_by: int) -> void: p.endless = not p.endless})
	out.append({"t": "全回復", "d": "HP・スタミナ・MP・回復びんを、いっぱいにする。", "v": func() -> String: return "HP %d　攻撃 %d" % [roundi(Game.max_hp()), Game.attack_power()], "a": p._heal})
	out.append({"t": "難しさ", "d": "受けるダメージと、攻撃に使うスタミナの大きさが変わる。", "v": Game.difficulty_name, "s": func(by: int) -> void: Game.next_difficulty(by)})
	out.append(head("まとめて合わせる"))
	out.append({"t": "はじめの強さ", "d": "ステータスと回復びんを、ゲームを始めた時の数にもどす。装備は そのまま。", "a": p._reset_stats})
	for lv in Game.travel_levels():
		var st: String = lv["path"].get_file().get_basename()
		if Game.stage_open(lv["path"]) and Game.power()["stages"].has(st):
			out.append({"t": "「%s」のボスと戦う強さ" % lv["name"], "d": "そのステージのボスの「目安の強さ」に、ステータスと回復びんを合わせる。いまの装備の分も入れて計算する。", "a": p.fit_power.bind(st)})
	out.append(head("1つずつ変える　左右：1ずつ　決定：5ふやす"))
	for s in Game.STATS:
		out.append({"t": STAT_NAMES[s][0], "d": STAT_NAMES[s][1] + "。", "v": func() -> String: return str(Game.get(s)), "a": p._stat.bind(s, 5), "s": func(by: int) -> void: p._stat(s, by)})
	out.append({"t": "回復びん", "d": "持てる回復びんの数。", "v": func() -> String: return "%d本" % Game.flasks_max, "s": p._flask})
	out.append({"t": "経験値 ＋1000", "d": "かがり火で ステータスを上げるのに使う。", "v": func() -> String: return str(Game.souls), "a": p._souls})
	out.append({"t": "お金 ＋3000 と、素材ぜんぶ ＋20", "d": "錬成所で、何でも作れるようにする。矢も増える。", "v": func() -> String: return str(Game.gold), "a": p._rich})
	out.append(head("技　決定：覚える／忘れる", 2))
	for id in Game.SKILLS:
		out.append({"t": Game.SKILLS[id]["name"], "d": Game.SKILLS[id]["how"] + "。", "on": func() -> bool: return Game.skills.has(id), "a": func() -> void: p._set_skill(not Game.skills.has(id), id)})
	out.append({"t": "全部 覚える", "d": "技を全部覚える。", "a": p._all_skills.bind(true)})
	out.append({"t": "全部 忘れる", "d": "技を全部忘れる。", "a": p._all_skills.bind(false)})
	return out


# ---------------------------------------------------------------- 場所
static func places(p: Node) -> Array:
	var out := [head("開発室の中", 2)]
	for s in DevNews.SPOTS:
		out.append({"t": s[1], "d": s[2], "a": p.go.bind("spot:" + s[0])})
	out.append(head("いまのマップ"))
	out.append({"t": "マップを見わたして、行く場所をえらぶ", "d": "矢印でマップを動かして、決定した場所へ行く。遊んでいる時に 3 を押しても できる。", "v": func() -> String: return "3", "a": p._start_pick.bind(p._warp, "マップワープ：行く場所をえらぶ")})
	out.append({"t": "仕かけを もとにもどす", "d": "この場所を読み直す。敵は全部もどり、開発室で下ろした橋や 火をつけた火台も、もとにもどる。", "a": p.reset_place})
	out.append({"t": "ボスを全員 復活させる", "d": "倒したボスを、倒していないことにする。ステージに入り直すと、ボスがいる。", "a": p._revive_bosses})
	for lv in Game.travel_levels():
		if not Game.stage_open(lv["path"]):
			continue
		out.append(head(lv["name"], 2))
		var n := 0
		for b in lv["bonfires"]:
			n += 1
			out.append({"t": "ボスの先の かがり火" if b["boss"] else "%dつ目の かがり火" % n, "i": "res://assets/ui/buttons/fire.png", "d": "この かがり火の前へ行く。敵は全部もどる。", "a": p.go.bind("fire:" + b["id"])})
		if str(lv.get("boss", "")) != "":
			out.append({"t": "ボスの部屋の前", "i": "res://assets/ui/buttons/attack.png", "d": "ボスの部屋の 霧の門の前へ行く。倒したボスも、また戦えるようにする。", "a": p.go.bind("gate:" + lv["path"].get_file().get_basename() + ":" + lv["boss"])})
		out.append({"t": "マップから場所をえらぶ", "i": "res://assets/ui/buttons/walk.png", "d": "ステージに入ってから、マップを見わたして 行く場所をえらぶ。", "a": p.go_pick.bind(lv["path"])})
	out.append(head("ほかの場所"))
	out.append({"t": "錬成所", "d": "鍛冶屋と魔導士のいる部屋。", "a": p.go.bind("smith")})
	out.append({"t": "ワールドをえらぶ画面", "d": "全部のワールドを開けて、ワールドをえらぶ画面を見る。", "a": p._worlds})
	out.append(head("冒険の記録"))
	out.append({"t": "開発の前の冒険に もどる", "d": "ここで変えた強さや持ち物を なかったことにして、開発の道具を使う前の記録から 続ける。2回押すと もどる。", "v": p.kept_when, "a": p.restore_save})
	out.append({"t": "いまの状態を、もどる先にする", "d": "「開発の前の冒険に もどる」で もどる所を、いまの記録に かえる。2回押すと かわる。", "a": p.renew_save})
	return out


# ---------------------------------------------------------------- 調べる
static func watch(p: Node) -> Array:
	var out := [head("見えるようにする")]
	out.append({"t": "当たる所を見せる", "d": "青は体、黄は ふりかぶっている攻撃、赤は いま当たる攻撃。どのステージでも見える。", "v": onoff(func() -> bool: return p.boxes), "s": func(_by: int) -> void: p.boxes = not p.boxes})
	out.append({"t": "数字を見せる", "d": "主人公の場所（列と行）・動き・攻撃の時刻、いちばん近い敵の体力と動きを、画面の左に出す。", "v": onoff(func() -> bool: return p.numbers), "s": func(_by: int) -> void: p.numbers = not p.numbers})
	out.append({"t": "体力バーやボタンを消す", "d": "画面の案内を全部消して、ゲームの絵だけにする。写真や動画をとる時に使う。", "v": onoff(func() -> bool: return p.clean), "s": func(_by: int) -> void: p.clean = not p.clean})
	out.append(head("時間"))
	out.append({"t": "速さ", "d": "ゲーム全体を ゆっくり動かす。", "v": func() -> String: return {1.0: "ふつう", 0.5: "半分", 0.25: "4分の1", 0.1: "10分の1"}.get(Game.base_speed, "%.2f倍" % Game.base_speed), "s": p.turn_speed})
	out.append({"t": "時間を止めて、1コマずつ進める", "d": "遊んでいる時に 9 を押すと、時間が止まる。止まっている間に 9 を押すと 1コマ進み、0 を押すと また動き出す。", "v": func() -> String: return "9", "a": p.freeze})
	out.append(head("敵"))
	out.append({"t": "敵を動かさない", "d": "敵が その場で止まる。攻撃を当てることはできる。", "v": onoff(func() -> bool: return p.still), "s": func(_by: int) -> void: p.set_still(not p.still)})
	out.append({"t": "敵を倒れなくする", "d": "敵の体力が へっても、すぐに もどる。", "v": onoff(func() -> bool: return p.undying), "s": func(_by: int) -> void: p.undying = not p.undying})
	out.append({"t": "敵の体力を 半分にする", "d": "いまいる敵の体力を、半分より少し下まで へらす。ボスの「半分になると変わる動き」を すぐに見られる。", "a": p.half_hp})
	out.append(head("説明と やり直し"))
	out.append({"t": "はじめての時の説明を、全部もう一度出す", "d": "一度しか出ない説明の記録を消す。同じ場面になると、また説明が出る。", "a": p.forget_tips})
	out.append({"t": "やられてみる", "d": "その場で倒れて、倒れた時の画面を見る。", "a": p.die})
	out.append({"t": "このページの物を 全部もとにもどす", "d": "速さ・当たる所・数字・敵の止まり方などを、ふつうの状態にもどす。無敵と 敵の強さも もどす。", "a": p.calm})
	return out
