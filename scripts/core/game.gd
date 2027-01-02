extends Node
## ゲーム全体で共有するデータ（オートロード名：Game）。
## どのシーンからでも Game.souls のように使える。

signal souls_changed
signal stats_changed
signal banner(text: String, sub: String, color: Color)
signal got(info: Dictionary)      # 何かを手に入れた／覚えた（時間を止める演出。scripts/ui/get_show.gd）
signal skill_learned(id: String)
signal equipment_changed            # 装備を変えたとき（主人公の見た目を変える）
signal loot_items(list: Array)   # 拾った物 [{id, name, n}]。アイコンつきの行で出す（scripts/ui/loot_log.gd）
signal loot(text: String)          # 素材やお金を手に入れたとき（画面の左下に出す）

const SAVE_PATH := "user://save.json"   # セーブ1。セーブ2・3 は save2.json・save3.json（save_path を見る）
const LEVEL_STEP := 2           # ステータスを何回上げると、レベルが1上がるか
const SAVE_SLOTS := 3                   # セーブデータの数
const FIRST_LEVEL := "res://scenes/levels/stage1_forest.tscn"

## 覚えられる技の一覧。ボスを倒す（または石碑を調べる）と1つずつ覚える。
## name=名前、how=使い方（覚えたときに出る説明）、key=一時停止の画面に出る短い説明
const SKILLS := {
	"double_jump": {"name": "二段ジャンプ", "how": "空中でもう一度 ↑", "key": "空中で↑"},
	"plunge": {"name": "落下斬り", "how": "空中で S", "key": "空中でS"},
	"air_dash": {"name": "空中ダッシュ", "how": "空中で D", "key": "空中でD"},
	"light_blade": {"name": "光の刃", "how": "F で光を飛ばす", "key": "F"},
	"frost_step": {"name": "氷渡り", "how": "氷の上ですべらない", "key": "氷で安定"},
	# 第2ワールド
	"mermaid_breath": {"name": "人魚の息", "how": "水の中で息が切れず、速く泳げる", "key": "水中で自由"},
	"parry": {"name": "受け流し", "how": "ぴったり防御の時間が2倍にのびる", "key": "直前にW"},
	# 第3ワールド
	"wall_kick": {"name": "壁けり", "how": "空中で かべにふれて ↑", "key": "かべで↑"},
	"poison_ward": {"name": "毒よけ", "how": "毒の沼でダメージを受けない", "key": "毒が平気"},
	"tree_blessing": {"name": "大樹の加護", "how": "HPが少しずつ回復する", "key": "自動で回復"},
}
## 開発者用の機能（F1＝開発者の部屋へ、F2＝開発パネル）。人に配るときは false にする
const DEV_MODE := true
const DEV_ROOM := "res://scenes/levels/dev_room.tscn"
## ---------- 装備・素材・錬成のデータ ----------
## 中身は scripts/core/items.gd にある【装備・錬成担当のファイル】。ここは名前をつないでいるだけなので、
## ほかの場所からは今までどおり Game.EQUIPMENT や Game.MATERIALS と書ける。
const MATERIALS := Items.MATERIALS
const RARITY := Items.RARITY
const REFINED := Items.REFINED
const SLOTS := Items.SLOTS
const EQUIPMENT := Items.EQUIPMENT
const TINTS := Items.TINTS
const SLOT_PART := Items.SLOT_PART
const KIND_PART := Items.KIND_PART
const DROPS := Items.DROPS
const BOSS_DROPS := Items.BOSS_DROPS
const CARRY := Items.CARRY
const RARITY_DROP := Items.RARITY_DROP
const DROP_MORE := Items.DROP_MORE
## ---------- サブ武器（G キー）----------
## 宝箱から手に入る。1つだけ装備して G で使う。鍛冶屋で Lv3 まで改造できる。
## cool＝次に使えるまでの秒数、stamina＝使うスタミナ、power＝ダメージ倍率（攻撃力にかける）
## up＝Lv2・Lv3 の説明、cost＝Lv2・Lv3 への改造の値段。動きの中身は scripts/player/subs.gd
## desc は14文字まで（えらぶ輪で1行）。more＝持ち物メニューと錬成所に出す、くわしい説明（34文字まで）
const SUBWEAPONS := {
	"bow": {"name": "弓", "desc": "長押しで 遠く強く飛ぶ", "more": "長押しで 遠く強く飛ぶ。引く間は ↑↓でねらえる", "cool": 0.25, "stamina": 10.0, "power": 1.0,
		"up": ["矢が2本になる", "火の矢。当たると燃えつづける"], "cost": [{"gold": 300, "mats": {"fang": 6, "hide": 4}}, {"gold": 900, "mats": {"ember": 5, "steel": 4}}]},
	"boomerang": {"name": "ブーメラン", "desc": "行きと帰りで2回切る", "more": "行きと帰りで切る。落とし物も持ち帰る", "cool": 0.9, "stamina": 12.0, "power": 0.65,
		"up": ["先で回って、何度も切る", "2枚いっぺんに投げる"], "cost": [{"gold": 700, "mats": {"doubloon": 5, "seaweed": 6}}, {"gold": 2000, "mats": {"steel": 5, "abyssiron": 3}}]},
	"whip": {"name": "むち", "desc": "先っぽが当たると強い", "more": "先っぽが当たると大ダメージ。つたも切れる", "cool": 0.42, "stamina": 12.0, "power": 0.75,
		"up": ["もっと長くなる", "先っぽで、敵の足が遅くなる"], "cost": [{"gold": 600, "mats": {"hide": 8, "shell": 6}}, {"gold": 1800, "mats": {"silk": 6, "mermaid": 2}}]},
	"gun": {"name": "銃", "desc": "盾もくだく強い弾", "more": "盾ごとふきとばす強い弾。次に撃てるまでが長い", "cool": 1.3, "stamina": 16.0, "power": 2.4,
		"up": ["早く撃てるようになる", "敵を4体までつらぬく"], "cost": [{"gold": 1200, "mats": {"iron": 8, "amber": 5}}, {"gold": 3500, "mats": {"steel": 8, "glowstone": 3}}]},
	"hookshot": {"name": "フックショット", "desc": "かべへ飛ぶ、敵を引く", "more": "かべへ飛ぶ（ジャンプを押すと ななめ上）。軽い敵は引きよせる", "cool": 0.7, "stamina": 14.0, "power": 0.8,
		"up": ["もっと遠くまで届く", "さらに遠くまで届く"], "cost": [{"gold": 700, "mats": {"iron": 8, "deeplight": 2}}, {"gold": 2000, "mats": {"steel": 6, "abyssiron": 4}}]},
	"bomb": {"name": "ばくだん", "desc": "転がって大ばくはつ", "more": "転がって、敵にふれると大ばくはつ。ひびのかべもこわせる", "cool": 1.3, "stamina": 16.0, "power": 2.4,
		"up": ["ばくはつが広くなる", "小さいばくだんが3つ飛びちる"], "cost": [{"gold": 400, "mats": {"iron": 8, "magic": 3}}, {"gold": 1200, "mats": {"ember": 8, "magic": 4}}]},
	"knife": {"name": "投げナイフ", "desc": "刺して剣で斬ると強い", "more": "敵に5本まで刺さる。剣で斬ると全部抜けて大ダメージ", "cool": 0.2, "stamina": 6.0, "power": 0.4,
		"up": ["3本いっぺんに投げる", "毒のナイフになる"], "cost": [{"gold": 300, "mats": {"iron": 6, "fang": 4}}, {"gold": 900, "mats": {"steel": 6, "spirit": 3}}]},
	"torch": {"name": "たいまつ", "desc": "灯して暗がりを照らす", "more": "灯す間 MPを使い、暗がりを照らす。W でふると攻撃、E で照明に火を移せる", "cool": 0.0, "stamina": 0.0, "power": 0.0,
		"up": ["照らす輪が広くなる", "MPの減りが ゆっくりになる"], "cost": [{"gold": 300, "mats": {"bone": 6, "ember": 2}}, {"gold": 900, "mats": {"ember": 8, "scale": 1}}]},
	"hammer": {"name": "ハンマー", "desc": "敵を打ち上げる一撃", "more": "地面をたたいて敵を打ち上げる。盾ごとたたき、岩もくだく", "cool": 1.0, "stamina": 26.0, "power": 2.4,
		"up": ["しょうげき波が左右に走る", "岩のとげが前へ走る"], "cost": [{"gold": 1000, "mats": {"iron": 10, "toadskin": 6}}, {"gold": 3000, "mats": {"steel": 10, "beetle": 5}}]},
	"mirror": {"name": "鏡の盾", "desc": "弾を返す、目をくらます", "more": "光で前の敵をひるませ、飛んでくる弾や魔法をはね返す", "cool": 1.0, "stamina": 14.0, "power": 0.6,
		"up": ["かまえる時間がのびる", "返すとき、光の矢も3本出る"], "cost": [{"gold": 1200, "mats": {"steel": 4, "mist": 2}}, {"gold": 3500, "mats": {"glowstone": 3, "moonpearl": 1}}]},
}

## ---------- 魔法（F キー）----------
## 魔法の本（宝箱）で覚える。1つ選んで F で使う。mp＝Lv1 のときに使うMP（段階ごとのMPと威力は spells.gd の STAGES）
## desc は14文字まで（えらぶ輪で1行に入る長さ）。動きと効果は scripts/player/spells.gd
const SPELLS := {
	"light_blade": {"name": "光の刃", "desc": "次の剣の一撃が大ダメージ", "mp": 4.0},
	"fire_ball": {"name": "火の玉", "desc": "火を飛ばす。育つと火柱", "mp": 6.0},
	"flame_sword": {"name": "炎の剣", "desc": "大きな炎をまとった剣の一撃", "mp": 9.0},
	"ice_spear": {"name": "氷のやり", "desc": "育つと数がふえ、氷づけ", "mp": 5.0},
	"thunder": {"name": "いなずま", "desc": "育つほど とびうつる雷", "mp": 10.0},
	"heal": {"name": "いやしの光", "desc": "輪の中にいる間 HPが回復", "mp": 15.0},
	"barrier": {"name": "バリア", "desc": "攻撃を防ぎ、割れてはじく", "mp": 12.0},
	"wind_blade": {"name": "風の刃", "desc": "何度も当たる風。竜巻に育つ", "mp": 5.0},
}
## 敵の攻撃の重さ。敵から受けるダメージ全部にかける（1.0 でもとの強さ。大きいほどこわい）
const ENEMY_DAMAGE := 1.25
## ステージごとの敵の強さと、ボスごとの強さは resources/power.json（tools/power_table.py が「目安の強さ」から作る）。
## 表に無いステージ（開発者の部屋など）は、HP はそのまま、攻撃は ENEMY_DAMAGE 倍。
const SPELL_MAX_LEVEL := 5 ## 魔法のレベルの上限（育てるのは錬成所の魔導士）
const MAX_MP := 60.0
const MP_REGEN := 2.0      ## 1秒あたりのMP回復

## ---------- ワールド ----------
## stars＝難易度（1〜5）。bosses＝そのワールドのボス（最後の1体を倒すと、次のワールドへの道が開く）
## mark＝そのワールドのステージのファイル名にふくまれる文字（どのワールドにいるかの判定に使う）
const WORLDS := [
	{"name": "暗いお城", "desc": "灰の王たちが眠る、石の城と その土地", "stars": 1, "mark": "/stage", "first": "res://scenes/levels/stage1_forest.tscn",
		"bosses": ["red_wolf", "ash_king", "drowned_warden", "bell_bishop", "forge_giant", "first_king"]},
	{"name": "沈んだ海の都", "desc": "のろいで海の底に沈んだ、古い都", "stars": 2, "mark": "/w2_", "first": "res://scenes/levels/w2_1_beach.tscn",
		"bosses": ["ghost_captain", "great_octopus", "mermaid_witch", "sea_idol", "lantern_fish", "sea_king"]},
	{"name": "毒の沼と大樹の森", "desc": "くさった沼から、空までとどく大樹へ", "stars": 3, "mark": "/w3_", "first": "res://scenes/levels/w3_1_swamp.tscn",
		"bosses": ["swamp_toad", "root_worm", "forest_witch", "hollow_knight", "spore_queen", "heart_of_tree"]},
]

const SMITH_ROOM := "res://scenes/levels/smith_room.tscn"
const TITLE_SCENE := "res://scenes/main.tscn"

# ---- 成長（かがり火で上げる） ----
var vitality := 0   # 生命力：HPが増える
var endurance := 0  # 持久力：スタミナが増える
var strength := 0   # 筋力：攻撃力が増える
var defense := 0    # 防御力：受けるダメージがへる。盾で守るスタミナも軽くなる
var magic := 0      # 魔力：魔法が強くなる。MPの上限も増える
## レベル上げ1回ぶんの強さ。武器と防具が主役で、レベルは補助（2027-01-02 ユーザー「武器による強化の恩恵を感じたい」「レベル上げももちろん必要」）。
## 前は 筋力 0.08・生命力 15・防御力 0.015・魔力 0.08。その頃のセーブで上げた分は、前の強さのまま数える（OLD_UP と old_ups。急に弱くならないように）
const STRENGTH_UP := 0.05
const VITALITY_UP := 10.0
const OLD_UP := {"strength": 0.03, "vitality": 5.0, "defense": 0.005, "magic": 0.03}     # 前の強さとの差
var old_ups := {}           # 前の強さで数える回数 {"strength": 5, …}
const STATS := ["vitality", "endurance", "strength", "defense", "magic"]     # かがり火で上げられる数字
const DEFENSE_CUT := 0.01      # かがり火で上げた防御力1につき、受けるダメージが へる割合（DEFENSE_CUT_MAX まで）
const DEFENSE_CUT_GEAR := 0.02 # 装備の「防御力＋1」につき、へる割合
const DEFENSE_CUT_MAX := 0.45
const GUARD_EASE := 0.02       # 防御力1につき、盾で守るスタミナが へる割合（GUARD_EASE_MAX まで）
const GUARD_EASE_MAX := 0.5
const MAGIC_UP := 0.05         # かがり火で上げた魔力1につき、魔法のダメージが増える割合
const MAGIC_UP_GEAR := 0.08    # 装備の「魔力＋1」につき、増える割合
const MAGIC_MP := 3.0          # 魔力1につき、MPの上限が増える数

# ---- 持ち物 ----
var souls := 0          # 敵を倒すと手に入る「経験値」
var flasks_max := 3     # 回復びんの最大数
var flasks := 3
var gold := 0           # お金。敵を倒すと手に入る。錬成に使う
var _carry_of := ""     # 下の _carry を作ったステージ
var _carry := {}        # いまのステージで出る、前の場所の素材（carry_pools）
var materials := {}     # 素材の数 {"bone": 3, …}
var owned: Array = []   # 錬成した装備（EQUIPMENT のキー）
var extra_equip := {}   # 装備の効果に、その場だけ足す数（キー → 数）。テストで使う。セーブはしない
var equipped := {}      # 装備中 {"weapon": "bone_sword", …}。アクセサリーは "accessory"・"accessory2"・"accessory3"
var accessory_slots := 1    # アクセサリーを付けられる数（1〜3）。add_accessory_slot() で増える
var arrow_equipped := "arrow_bone"      # えらんでいる矢（items.gd の ARROWS）
var arrow_shot := "arrow_bone"          # さいごに うった矢の種類（subs.gd が読む）
var subs := {}              # 持っているサブ武器とレベル {"bow": 1, …}
var sub_equipped := ""      # いま装備しているサブ武器
var spells: Array = []      # 覚えた魔法（SPELLS のキー。光の刃は技として覚える）
var spell_levels := {}      # 魔法のレベル（SPELLS のキー → 1〜5。書いていなければ 1）
var spell_equipped := ""    # いま F で出る魔法
var mp := MAX_MP
var magic_hit := false      # いま当たった攻撃が魔法かどうか（魔法しか効かない敵が見る）
var world_spots := {}       # ワールドごとの、最後に休んだ場所 {"1": {"level": …, "bonfire": …}}
var dev_all_worlds := false # 開発パネルの「全ワールド開放」
var smith_return_level := ""    # 錬成所から もどる先
var smith_return_bonfire := ""

# ---- 進み具合 ----
var level_path := FIRST_LEVEL
var checkpoint_id := ""            # 最後に休んだかがり火
var lit_bonfires: Array = []       # 火をともしたかがり火
var defeated_bosses: Array = []    # 倒したボス
var seen_intro: Array = []         # ステージ名を表示済みのステージ
var skills: Array = []             # 覚えた技（SKILLS のキー）
var arrive_door := ""             # 別のステージから来たとき、どの通り道の前に出るか
var collected: Array = []          # 取った宝物・開けた近道（それぞれの id）
var deaths := 0
var play_time := 0.0
var save_slot := 1                      # いま遊んでいるセーブデータ（1〜SAVE_SLOTS）
var place := ""                         # 最後にセーブした場所の名前（セーブを選ぶ画面に出す）

# ---- 落とした経験値 ----
var has_drop := false
var drop_amount := 0
var drop_pos := Vector2.ZERO
var drop_level := ""

# 再読み込みのあとで、かがり火メニューを開くかどうか
var open_rest_menu := false
var ring_open := false             # えらぶ輪が開いている間 true（主人公は動かない）
var base_speed := 1.0              # ふだんの時間の速さ（格闘場の「ゆっくり」だけが変える）
var dev_invincible := false        # 開発パネルの「無敵」
var dev_pick_on_load := false      # ステージに入ったら、場所選びを始める
var dev_power := ""                # 開発パネルの「敵の強さ」。ステージの名前を入れると、どこにいても そのステージの強さになる
var dev_panel: CanvasLayer

var _sfx_cache := {}
var _players: Array[AudioStreamPlayer] = []

# --- 主人公の声 ---
# 音は assets/audio/hero_male_attack1.wav のような名前（hero_<声>_<場面><番号>.wav）。無いファイルは鳴らないだけ
const SETTINGS_PATH := "user://settings.json"      # セーブデータとは別の、ゲーム全体の設定
const VOICES := ["male", "female", "none"]
const VOICE_NAMES := {"male": "男性", "female": "女性", "none": "なし"}
const VOICE_COUNT := {"attack": 3, "heavy": 2, "jump": 2, "dodge": 2, "cast": 2, "hurt": 3, "death": 1}     # 場面ごとの音の数
const VOICE_CHANCE := {"attack": 0.5, "jump": 0.34, "dodge": 0.34, "cast": 0.7}     # 声を出す割合（書いていない場面は必ず）
const VOICE_CREDIT := "声：SkyRae（CC BY 3.0、OpenGameArt）。加工あり"     # 録音の作者名とライセンス。必ず画面に出す（assets/audio/CREDITS.txt）
const VOICE_CUT := ["hurt", "death"]               # 前の声の途中でも割りこむ場面
var hero_voice := "male"

# --- 難しさ ---
# ユーザー（2027-01-01 22:13）「現在の難易度よりもう少し敵のダメージ量が減った普通モードも」「普通モードでは攻撃での体力（スタミナ）の減りももう少し少なく」
# hurt＝受けるダメージの倍率、tire＝攻撃で使うスタミナの倍率。hard が もとの難しさ。セーブとは別の設定なので、いつでも変えられる（タイトル・一時停止の N）
## 22:44「優しいも追加して」→ easy
const LEVELS := {"easy": {"name": "優しい", "hurt": 0.45, "tire": 0.5}, "normal": {"name": "普通", "hurt": 0.7, "tire": 0.7}, "hard": {"name": "難しい", "hurt": 1.0, "tire": 1.0}}
var difficulty := "hard"
var key_guide := true        ## 画面の下の キーの案内（scripts/ui/key_guide.gd）
var _voice_player: AudioStreamPlayer
var _voice_last := {}                              # 場面ごとの、前に鳴らした番号（同じ番号を続けない）
var _music: AudioStreamPlayer
var _music_name := ""
var _hitstop_id := 0


func _ready() -> void:
	# 持ち物メニューのキー（I と Tab）
	if not InputMap.has_action("sub"):       # サブ武器のキー（G）
		InputMap.add_action("sub")
		var g := InputEventKey.new()
		g.physical_keycode = KEY_G
		InputMap.action_add_event("sub", g)
		var gp := InputEventJoypadButton.new()
		gp.button_index = JOY_BUTTON_RIGHT_STICK
		InputMap.action_add_event("sub", gp)
	# ダッシュのキー（シフト と C）。押しながら移動で走る。シフトは前は回避だったので、回避からは外す
	if not InputMap.has_action("dash"):
		InputMap.add_action("dash")
		for code in [KEY_SHIFT, KEY_C]:
			var dk := InputEventKey.new()
			dk.physical_keycode = code
			InputMap.action_add_event("dash", dk)
		var dp := InputEventJoypadButton.new()
		dp.button_index = JOY_BUTTON_LEFT_STICK
		InputMap.action_add_event("dash", dp)
		for ev in InputMap.action_get_events("roll"):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_SHIFT:
				InputMap.action_erase_event("roll", ev)
	# えらぶ輪のキー：R＝魔法、T＝サブ武器（短く押すと次へ、長押しで輪。scripts/ui/tool_ring.gd）
	for pair in [["ring_spell", KEY_R], ["ring_sub", KEY_T]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var ev := InputEventKey.new()
			ev.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], ev)
	if not InputMap.has_action("inventory"):
		InputMap.add_action("inventory")
		for code in [KEY_I, KEY_TAB]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event("inventory", ev)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 大きさを書いていない字（Label など）の大きさ。project.godot の default_font_size は このバージョンでは効かないので、ここで決める
	ThemeDB.fallback_font_size = UiSkin.FS
	ThemeDB.get_default_theme().default_font_size = UiSkin.FS
	for i in 20:      # 同時に鳴らせる音の数（魔法の音は長いので多め）
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	_voice_player = AudioStreamPlayer.new()
	add_child(_voice_player)
	load_settings()
	if DEV_MODE:
		dev_panel = CanvasLayer.new()
		dev_panel.set_script(load("res://scripts/ui/dev_panel.gd"))
		add_child(dev_panel)


func _input(event: InputEvent) -> void:
	if DEV_MODE and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F1, KEY_1]:
		get_viewport().set_input_as_handled()
		go_dev_room()


## 開発者の部屋へ行く（どこからでも）
func go_dev_room(door := "") -> void:
	if dev_panel != null:
		dev_panel.keep_save()      # いまの冒険を とっておく（開発室で変えた物から もどせるように）
		dev_panel.close()
	get_tree().paused = false
	level_path = DEV_ROOM
	checkpoint_id = ""
	arrive_door = door
	reload_level()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta


# ---------- 能力の計算 ----------
func max_hp() -> float:
	return 100.0 + vitality * VITALITY_UP + _old_up("vitality") + equip("hp")

func max_stamina() -> float:
	return 100.0 + endurance * 10.0 + equip("stamina")

func damage_mult() -> float:
	return (1.0 + strength * STRENGTH_UP + _old_up("strength")) * weapon_mult()

## 装備で上がる攻撃の倍率（武器・首かざりなどの atk と、鍛えた段）
func weapon_mult() -> float:
	return (1.0 + equip("atk")) * (1.0 + FORGE_UP * forge_level(equipped.get("weapon", "")))

## 前の強さで上げた分の、おまけ
func _old_up(stat: String) -> float:
	return float(OLD_UP[stat]) * mini(int(get(stat)), int(old_ups.get(stat, 0)))

## 魔法のダメージの倍率。魔力と、装備の「魔法の力」（magic）で上がる。筋力は効かない（武器の攻撃力は効く）
func magic_mult() -> float:
	return (1.0 + magic * MAGIC_UP + equip("mind") * MAGIC_UP_GEAR + _old_up("magic")) * weapon_mult() * (1.0 + equip("magic"))

## 画面に出す「魔力」の数字（魔法1発ぶんのもとになるダメージ）
func magic_power() -> int:
	var p := get_tree().get_first_node_in_group("player")
	var base: float = p.base_damage if p != null else 20.0
	return roundi(base * magic_mult())

## 受けるダメージに かける倍率（防具と防御力を合わせたもの）。0.7 なら 3割へる
func damage_taken_mult() -> float:
	return (1.0 - armor_cut()) * (1.0 - minf(defense * DEFENSE_CUT + equip("defense") * DEFENSE_CUT_GEAR + _old_up("defense"), DEFENSE_CUT_MAX))

## 防具の「受けるダメージ−」を合わせた割合。たし算でなく かけ算（20％と10％なら 28％）なので、いくつ着けても 0 にはならない
func armor_cut() -> float:
	var left := 1.0 - minf(float(extra_equip.get("def", 0.0)), 1.0)
	for slot in equipped:
		left *= 1.0 - equip_of(equipped[slot], "def")
	return minf(1.0 - left, 0.8)

## 画面に出す「防御力」の数字（受けるダメージが何％へるか）
func defense_power() -> int:
	return roundi((1.0 - damage_taken_mult()) * 100.0)

## 盾で守るときのスタミナに かける倍率（盾の guard と、防御力で軽くなる）
func guard_cost_mult() -> float:
	return (1.0 - minf(equip("guard"), 0.9)) * (1.0 - minf(defense_total() * GUARD_EASE, GUARD_EASE_MAX))

## 防御力の点＝かがり火で上げた数＋装備の「防御力＋」（装備のキー defense）
func defense_total() -> int:
	return defense + roundi(equip("defense"))

## 魔力の点＝かがり火で上げた数＋装備の「魔力＋」（装備のキー mind。magic は「魔法の力 ◯％」で別もの）
func magic_total() -> int:
	return magic + roundi(equip("mind"))

## ステータスを上げた回数の合計（レベルと、次に必要な経験値のもと）
func stat_points() -> int:
	return vitality + endurance + strength + defense + magic

## 画面に出す「攻撃力」の数字（弱攻撃1発ぶんのダメージ）。基本の値は主人公の base_damage
func attack_power() -> int:
	var p := get_tree().get_first_node_in_group("player")
	var base: float = p.base_damage if p != null else 20.0
	return roundi(base * damage_mult())

## 画面に出るレベル。ステータスを LEVEL_STEP 回上げるごとに 1 上がる（tools/power_table.py の LEVEL_STEP と同じ数にする）
func player_level() -> int:
	return 1 + stat_points() / LEVEL_STEP


## あと何回ステータスを上げると、レベルが上がるか
func level_ups_left() -> int:
	return LEVEL_STEP - stat_points() % LEVEL_STEP

## 次のレベルアップに必要な経験値
func level_cost() -> int:
	return 80 + stat_points() * 45


# ---------- 素材・お金・装備 ----------
## 装備している物の効果を合計する（例：equip("atk")）
## MPの上限（装備の mp で増える）
func max_mp() -> float:
	return MAX_MP + magic_total() * MAGIC_MP + equip("mp")


func equip(key: String) -> float:
	var total := float(extra_equip.get(key, 0.0))
	for slot in equipped:
		total += equip_of(equipped[slot], key)
	return total


## 装備1つの効果（出来ばえ こみ）
func equip_of(id: String, key: String) -> float:
	return float(EQUIPMENT.get(id, {}).get(key, 0.0)) * (1.0 + QUALITY[grade_of(id)][1])


# ---- 武器を鍛える（＋1〜＋5）。錬成所の武器のタブで R。必ず成功する（2027-01-02 ユーザーの選択） ----
const FORGE_MAX := 5
const FORGE_UP := 0.1                           # 1段で、武器の強さが増える割合（＋5 で 1.5倍）
const FORGE_MATS := [0.4, 0.6, 0.8, 1.0, 1.3]   # 作る時の素材の何倍か（錬成素材は ＋3 と ＋5 の時だけ、1つずつ）
const FORGE_GOLD := [0.5, 0.8, 1.2, 1.6, 2.2]
var forged := {}                 # 武器 → 段（1〜5）。無ければ 0。武器が壊れても残る（作り直せば、鍛えた段はもどる）


func forge_level(id: String) -> int:
	return clampi(int(forged.get(id, 0)), 0, FORGE_MAX)


## 個性の強さ：0＝ふつう、1＝＋3から、2＝＋5（weapon_traits.gd が読む）
func forge_tier(id: String) -> int:
	var n := forge_level(id)
	return 2 if n >= 5 else (1 if n >= 3 else 0)


## 画面に出す名前。鍛えた武器には「＋2」が付く
func gear_name(id: String) -> String:
	var n := forge_level(id)
	return str(EQUIPMENT[id]["name"]) + ("＋%d" % n if n > 0 else "")


## 次の段に鍛える値段。鍛えられない物は {}
func forge_cost(id: String) -> Dictionary:
	var n := forge_level(id)
	var item: Dictionary = EQUIPMENT.get(id, {})
	if item.get("slot", "") != "weapon" or n >= FORGE_MAX:
		return {}
	var mats := {}
	for m in item["mats"]:
		if REFINED.has(m):
			if n == 2 or n == 4:
				mats[m] = 1
		else:
			mats[m] = ceili(int(item["mats"][m]) * FORGE_MATS[n] - 0.001)
	return {"gold": roundi(int(item["gold"]) * FORGE_GOLD[n] / 10.0) * 10, "mats": mats}


func can_forge(id: String) -> bool:
	var cost := forge_cost(id)
	return owned.has(id) and not cost.is_empty() and craft_plan(cost)["ok"]


func forge(id: String) -> bool:
	if not can_forge(id):
		return false
	_pay(craft_plan(forge_cost(id)))
	forged[id] = forge_level(id) + 1
	stats_changed.emit()
	save_game()
	return true


# ---- 錬成の樹（gear_tree.gd）・出来ばえ・目標 ----
## 出来ばえ：[名前, 効果がふえる割合]。錬成所のハンマー打ち（smith_menu.gd）が上手いほど良くなる
const QUALITY := {-1: ["ひび割れ", -0.05], 0: ["ふつう", 0.0], 1: ["良い出来", 0.03], 2: ["会心の出来", 0.05]}
var quality: Dictionary = {}     # 装備 → 出来ばえ（-1〜2）。無ければ 0
var goal_item := ""              # 錬成の「目標」にした装備。足りない素材を画面の右上に出す（goal_tag.gd）


## 装備のいまの値段。樹で前にある装備を持っていると安くなる。{"gold", "souls", "mats"}
func craft_cost(id: String) -> Dictionary:
	var item: Dictionary = EQUIPMENT[id]
	var before := GearTree.parent(id)
	var k := 1.0 - (GearTree.DISCOUNT if before != "" and not item.has("from") and owned.has(before) else 0.0)
	var mats := {}
	for m in item.get("mats", {}):
		mats[m] = ceili(int(item["mats"][m]) * k - 0.001)
	return {"gold": ceili(int(item.get("gold", 0)) * k - 0.001), "souls": ceili(int(item.get("souls", 0)) * k - 0.001), "mats": mats}


## 値段をはらうための計画。足りない錬成素材は、もとの素材から一緒に作る。
## {"ok" 作れるか, "gold"・"souls" ぜんぶの値段, "use" へる素材, "make" 一緒に作る錬成素材, "short" 足りない もとの素材}
func craft_plan(cost: Dictionary) -> Dictionary:
	var plan := {"ok": true, "gold": int(cost.get("gold", 0)), "souls": int(cost.get("souls", 0)), "use": {}, "make": {}, "short": {}}
	for m in cost.get("mats", {}):
		_plan_mat(plan, m, int(cost["mats"][m]))
	plan["ok"] = plan["short"].is_empty() and gold >= plan["gold"] and souls >= plan["souls"]
	return plan


func _plan_mat(plan: Dictionary, m: String, need: int) -> void:
	var from_bag := mini(need, material_count(m) - int(plan["use"].get(m, 0)))
	if from_bag > 0:
		plan["use"][m] = int(plan["use"].get(m, 0)) + from_bag
	var rest := need - from_bag
	if rest <= 0:
		return
	if not REFINED.has(m):
		plan["short"][m] = int(plan["short"].get(m, 0)) + rest
		return
	plan["make"][m] = int(plan["make"].get(m, 0)) + rest
	plan["gold"] += int(REFINED[m].get("gold", 0)) * rest
	for r in REFINED[m]["mats"]:
		_plan_mat(plan, r, int(REFINED[m]["mats"][r]) * rest)


func _pay(plan: Dictionary) -> void:
	gold -= plan["gold"]
	souls -= plan["souls"]
	for m in plan["use"]:
		materials[m] = material_count(m) - int(plan["use"][m])


## 素材が出るワールドの番号（0から）。錬成素材は、もとの素材のいちばん先のワールド
func material_world(m: String) -> int:
	if REFINED.has(m):
		var w := 0
		for r in REFINED[m]["mats"]:
			w = maxi(w, material_world(r))
		return w
	var keys := MATERIALS.keys()
	var at := keys.find(m)
	return 2 if at >= keys.find("toadskin") else (1 if at >= keys.find("shell") else 0)


## まだ見せない装備か（行けないワールドの素材を使う物と、前の指輪がない育つ指輪）。ネタバレ防止
func craft_secret(id: String) -> bool:
	if owned.has(id) or _grown(id):
		return false
	if not craft_visible(id):
		return true
	for m in EQUIPMENT[id].get("mats", {}):
		if not world_unlocked(material_world(m)):
			return true
	return false


## その素材が出るステージのうち、かがり火をともした所。{"name", "bonfire"}。無ければ {}
func material_place(m: String) -> Dictionary:
	for lv in travel_levels():
		if not stage_materials(lv).has(m) and stage_boss_material(lv) != m:
			continue
		for b in lv["bonfires"]:
			if lit_bonfires.has(b["id"]):
				return {"name": lv["name"], "bonfire": b["id"]}
	return {}


func set_goal(id: String) -> void:
	goal_item = "" if goal_item == id else id
	stats_changed.emit()
	save_game()


func grade_of(id: String) -> int:
	return clampi(int(quality.get(id, 0)), -1, 2)


## 「会心の出来（＋5％）」のような文
func grade_text(g: int) -> String:
	return QUALITY[g][0] + ("" if g == 0 else "（全部の効果 %s%d％）" % ["＋" if g > 0 else "-", absi(roundi(QUALITY[g][1] * 100.0))])


## 打ち直しにかかる物：お金は作る時の4割、素材は3割
func reforge_cost(id: String) -> Dictionary:
	var item: Dictionary = EQUIPMENT[id]
	var mats := {}
	for m in item.get("mats", {}):
		mats[m] = ceili(int(item["mats"][m]) * 0.3 - 0.001)
	return {"gold": maxi(100, int(item.get("gold", 0)) * 2 / 5), "mats": mats}


func can_reforge(id: String) -> bool:
	return owned.has(id) and grade_of(id) < 2 and craft_plan(reforge_cost(id))["ok"]


const BROKEN := -2      # 打ち直しで壊れた

## 打ち直したあとの出来ばえ。hit＝打った結果（forge_hammer.gd の grade）
## 3打ともぴったり（2）：会心／3打とも外した（-1）：壊れてなくなる／ほか：1段下がる。ただし、外さなければ（1）ひびは直る
func reforge_result(id: String, hit: int) -> int:
	if hit >= 2:
		return 2
	if hit < 0:
		return BROKEN
	if hit == 1 and grade_of(id) < 0:
		return 0
	return maxi(-1, grade_of(id) - 1)


func reforge(id: String, hit: int) -> bool:
	if not can_reforge(id):
		return false
	_pay(craft_plan(reforge_cost(id)))
	var after := reforge_result(id, hit)
	if after == BROKEN:       # はずして消す。作る時の素材の半分がもどる
		if is_equipped(id):
			equipped.erase(slot_of(id))
			equipment_changed.emit()
		owned.erase(id)
		quality.erase(id)
		for m in EQUIPMENT[id].get("mats", {}):
			materials[m] = material_count(m) + int(EQUIPMENT[id]["mats"][m]) / 2
	else:
		quality[id] = after
	stats_changed.emit()
	save_game()
	return true


## 剣のとどく距離の倍率（装備している剣の reach。無ければ 1.0）
## いま持っている武器の種類（"sword"・"greatsword" など。items.gd の kind）
func weapon_kind() -> String:
	return str(EQUIPMENT.get(equipped.get("weapon", ""), {}).get("kind", ""))


func reach() -> float:
	return float(EQUIPMENT.get(equipped.get("weapon", ""), {}).get("reach", 1.0))


func material_count(id: String) -> int:
	return int(materials.get(id, 0))


## いま使う矢の種類（items.gd の ARROWS）。えらんだ矢が0本なら、持っているほかの矢。どれも無ければ、えらんだ矢のまま
func current_arrow() -> String:
	if material_count(arrow_equipped) > 0:
		return arrow_equipped
	for a in Items.ARROWS:
		if material_count(a) > 0:
			return a
	return arrow_equipped


## いま使う矢の数（kind を書けば、その種類の数）
func arrows(kind := "") -> int:
	return material_count(kind if kind != "" else current_arrow())


## 矢を1本使う（Lv2で2本飛ぶときも1本）。うった種類は arrow_shot に残る
func use_arrow() -> void:
	arrow_shot = current_arrow()
	materials[arrow_shot] = maxi(0, material_count(arrow_shot) - 1)
	if material_count(arrow_shot) == 0 and arrows() > 0:
		loot.emit("%sがなくなった。つぎは %s" % [MATERIALS[arrow_shot], MATERIALS[current_arrow()]])


## 持っている矢の中で、次（dir=1）か前（-1）の種類にする
func next_arrow(dir := 1) -> void:
	var have := Items.ARROWS.keys().filter(func(a): return material_count(a) > 0)
	if have.size() > 0:
		arrow_equipped = have[posmod(have.find(current_arrow()) + dir, have.size())]


## 敵を倒したときに落とす矢：[種類, 数]（落とさないなら数は0）。file＝敵のシーンのファイル名
func arrow_drop(file: String) -> Array:
	if sub_level("bow") <= 0 or not Items.ARROW_DROPS.has(file):
		return ["", 0]
	var d: Array = Items.ARROW_DROPS[file]
	return ["arrow_iron" if randf() < d[3] else "arrow_bone", randi_range(d[1], d[2]) if randf() < d[0] else 0]


## 敵を倒したとき：お金と素材を、その場の地面に落とす（拾うのは scripts/world/loot_drop.gd）。
## 穴の上など 地面が無い場所で倒したときは、そのまま手に入る。
func drop_loot(pos: Vector2, drop: String, count: int, money: int, souls_ := 0) -> void:
	var scene := get_tree().current_scene
	var direct := {}
	var direct_money := 0
	if money > 0 and not LootDrop.spawn(scene, pos, "gold", money):
		direct_money = money
	if souls_ > 0 and not LootDrop.spawn(scene, pos, "souls", souls_):      # 経験値（ユーザー 2027-01-02「他のアイテムと同じようにドロップ」）
		direct["souls"] = souls_
	if drop != "" and count > 0 and MATERIALS.has(drop) and not LootDrop.spawn(scene, pos, drop, count):
		direct[drop] = count
	give_loot(direct, direct_money)


## お金と素材を手に入れる。mats は {素材の名前: 個数}。"souls"＝経験値も入れてよい
func give_loot(mats: Dictionary, money: int) -> void:
	var parts := []
	if money > 0:
		money = int(round(money * (1.0 + equip("gold_up"))))
		gold += money
		parts.append({"id": "gold", "name": "お金", "n": money})
	if int(mats.get("souls", 0)) > 0:
		add_souls(int(mats["souls"]))
		parts.append({"id": "souls", "name": "経験値", "n": int(mats["souls"])})
	for m in mats:
		if Items.ARROWS.has(m):      # 矢は持てる数が決まっている
			var n := mini(int(mats[m]), Items.ARROW_MAX - material_count(m))
			if n > 0:
				materials[m] = material_count(m) + n
				parts.append({"id": m, "name": MATERIALS[m], "n": n})
			else:
				parts.append({"id": m, "name": MATERIALS[m], "n": 0, "full": true})
		elif MATERIALS.has(m) and int(mats[m]) > 0:
			materials[m] = material_count(m) + int(mats[m])
			parts.append({"id": m, "name": MATERIALS[m], "n": int(mats[m])})
	if not parts.is_empty():
		loot_items.emit(parts)


## 敵が落とす素材の数を、装備（drop_up）で増やす。count＝もとの数。
## 端数は確率：1.5倍で1つなら、2体に1体が2つ落とす。ボスは増えすぎないように ＋1〜＋2 だけ
func loot_count(count: int, is_boss := false) -> int:
	var up := equip("drop_up")
	if count <= 0 or up <= 0.0:
		return count
	if is_boss:
		return count + (2 if up >= 1.0 else 1)
	var n := count * (1.0 + up)
	return int(n) + (1 if randf() < fmod(n, 1.0) else 0)


## 錬成所の一覧に出すか。前の装備から育てる物（from）は、前の物を持つまで出さない。育ったあとの、前の物も出さない
func craft_visible(id: String) -> bool:
	if owned.has(id):
		return true
	var before: String = EQUIPMENT[id].get("from", "")
	if before != "":
		return owned.has(before)
	return not _grown(id)


## それを育てた先の装備を、もう持っているか
func _grown(id: String) -> bool:
	for e in EQUIPMENT:
		if EQUIPMENT[e].get("from", "") == id and (owned.has(e) or _grown(e)):
			return true
	return false


## ---------- 鍛冶場が ひらくまでと、はじめの武器（骨の剣）。ユーザー 2027-01-02
## 1個めの かがり火には 転移の石は出ない。2個めに火をともすと 地面から現れる（scripts/world/warp_zone.gd の _call）。
## 骨の剣を作るまで、その先は いばらの壁（thorn_wall.gd）が ふさぐ
const FIRST_FIRE := "forest_1"
const SECOND_FIRE := "forest_2"
const FORGE_OPEN := "forge_open"

## 2個めの かがり火より先まで 進んでいるか（前のセーブでも ふさがらないように）
func past_second_fire() -> bool:
	return not defeated_bosses.is_empty() or lit_bonfires.any(func(b): return b != FIRST_FIRE and b != SECOND_FIRE)


func forge_open() -> bool:
	return collected.has(FORGE_OPEN) or not owned.is_empty() or past_second_fire()


## 骨の剣（か、ほかの武器）を 作ったことがあるか
func has_first_sword() -> bool:
	return _grown("bone_sword") or owned.any(func(id): return EQUIPMENT.has(id) and EQUIPMENT[id]["slot"] == "weapon")


## はじめの骨の剣を 作っている途中か（鍛冶場の入口がひらいてから、剣ができるまで）。この間は 鍛冶場から出られず、骨の剣だけを作れる
func first_sword_quest() -> bool:
	return forge_open() and not has_first_sword()


## 骨の剣に足りない素材とお金 {"bone": 3, "gold": 40}。作ったあとや、足りていれば {}
func first_sword_short() -> Dictionary:
	var out := {}
	if has_first_sword():
		return out
	var cost := craft_cost("bone_sword")
	for m in cost["mats"]:
		if material_count(m) < int(cost["mats"][m]):
			out[m] = int(cost["mats"][m]) - material_count(m)
	if gold < int(cost["gold"]):
		out["gold"] = int(cost["gold"]) - gold
	return out


## いま作れるか。足りない錬成素材は、もとの素材があれば一緒に作れる（craft_plan）
func can_craft(id: String) -> bool:
	var item: Dictionary = EQUIPMENT[id]
	if owned.has(id) or (item.has("from") and not owned.has(item["from"])):
		return false
	return craft_plan(craft_cost(id))["ok"]


## 錬成素材（REFINED）を作れるか
func can_refine(id: String) -> bool:
	var r: Dictionary = REFINED.get(id, {})
	if r.is_empty() or gold < int(r.get("gold", 0)):
		return false
	if Items.ARROWS.has(id) and (sub_level("bow") <= 0 or material_count(id) >= Items.ARROW_MAX):
		return false
	for m in r["mats"]:
		if material_count(m) < int(r["mats"][m]):
			return false
	return true


## 錬成素材を1つ作る：お金と材料をはらう
func refine(id: String) -> bool:
	if not can_refine(id):
		return false
	var r: Dictionary = REFINED[id]
	gold -= int(r.get("gold", 0))
	for m in r["mats"]:
		materials[m] = material_count(m) - int(r["mats"][m])
	materials[id] = material_count(id) + int(r.get("make", 1))
	if Items.ARROWS.has(id):
		materials[id] = mini(materials[id], Items.ARROW_MAX)
	stats_changed.emit()
	save_game()
	return true


## 錬成する：お金・経験値・素材をはらって手に入れ、そのまま装備する。grade＝出来ばえ（0〜2）
func craft(id: String, grade := 0) -> bool:
	if not can_craft(id):
		return false
	var item: Dictionary = EQUIPMENT[id]
	_pay(craft_plan(craft_cost(id)))
	quality[id] = grade
	if goal_item == id:
		goal_item = ""
	if item.has("from"):          # 前の装備は材料になって、なくなる
		owned.erase(item["from"])
	owned.append(id)
	if item.has("from") and is_equipped(item["from"]):      # 育てた指輪は、前の指輪と同じ所に付ける
		equipped[slot_of(item["from"])] = id
	else:
		_put_on(id)
	souls_changed.emit()
	stats_changed.emit()
	save_game()
	equipment_changed.emit()
	return true


## 装備する／はずす（持っている物だけ）
func toggle_equip(id: String) -> void:
	if not owned.has(id):
		return
	if is_equipped(id):
		equipped.erase(slot_of(id))
	else:
		_put_on(id)
	stats_changed.emit()
	save_game()
	equipment_changed.emit()


# ---- アクセサリーの装備数（最大3） ----
const ACCESSORY_SLOTS := ["accessory", "accessory2", "accessory3"]


## いま使える、アクセサリーのスロット名
func accessory_names() -> Array:
	return ACCESSORY_SLOTS.slice(0, clampi(accessory_slots, 1, 3))


## その装備を付けているスロット名。付けていなければ ""
func slot_of(id: String) -> String:
	for slot in equipped:
		if equipped[slot] == id and id != "":
			return slot
	return ""


func is_equipped(id: String) -> bool:
	return slot_of(id) != ""


## いま装備したら入るスロット名。アクセサリーは空いている所。全部うまっていれば1つ目
func free_slot(id: String) -> String:
	var slot: String = EQUIPMENT[id]["slot"]
	if slot == "accessory":
		for s in accessory_names():
			if equipped.get(s, "") == "":
				return s
	return slot


## 装備する。アクセサリーが全部うまっているときは、いちばん前に付けた物（1つ目）をはずして つめる
func _put_on(id: String) -> void:
	var slot := free_slot(id)
	if slot == "accessory" and equipped.get(slot, "") != "":
		var names := accessory_names()
		for i in names.size() - 1:
			equipped[names[i]] = equipped[names[i + 1]]
		slot = names[-1]
	equipped[slot] = id


## アクセサリーの装備数を1つ増やす（宝箱など）。もう3つなら何もしないで false
## show：true なら、時間を止める演出つきで知らせる（宝箱など）。false は ふつうの知らせ
func add_accessory_slot(show := false) -> bool:
	if accessory_slots >= 3:
		return false
	accessory_slots += 1
	show_get(show, "力が広がった", "アクセサリーを %dつ 付けられる" % accessory_slots, "持ち物（I）の「アクセサリー」で装備する", Art.path("ui/find_chest"), Color(1.0, 0.85, 0.5))
	sfx("skill", -2.0)
	stats_changed.emit()
	save_game()
	return true


# ---------- ワールド ----------
## いま遊べるステージ（ファイル名）。ユーザー（2027-01-01）「作り直す予定だから、第一ステージ以外は一旦データに含めないで」
## ほかのステージのファイルは残してある。作り直せたら ここに名前を足して、export_presets.cfg の exclude_filter からも外す。空なら全部あそべる。
## テスト（tools/test.tscn）では全部あそべる。しぼった動きのテストは test_stages.gd の only_first
const OPEN_STAGES := ["stage1_forest", "stage2_castle"]
@onready var open_stages: Array = [] if Array(OS.get_cmdline_args()).any(func(a): return str(a).contains("res://tools/test")) else OPEN_STAGES


func stage_open(path: String) -> bool:
	var n := path.get_file().get_basename()
	if not open_stages.is_empty() and (n.begins_with("stage") or n.begins_with("w2_") or n.begins_with("w3_")) and not open_stages.has(n):
		return false
	return ResourceLoader.exists(path)


## そのステージが 何番目のワールドか（0＝第1ワールド）
func world_of(path: String) -> int:
	for i in range(WORLDS.size() - 1, 0, -1):
		if path.contains(WORLDS[i]["mark"]):
			return i
	return 0


func world_unlocked(i: int) -> bool:
	if i > 0 and not stage_open(WORLDS[i]["first"]):
		return false
	return i <= 0 or dev_all_worlds or defeated_bosses.has(WORLDS[i - 1]["bosses"][-1])


## ワールドを選ぶ画面を出す
func open_world_map() -> void:
	if get_tree().get_first_node_in_group("world_map") != null:
		return
	var m := CanvasLayer.new()
	m.set_script(load("res://scripts/ui/world_map.gd"))
	get_tree().current_scene.add_child(m)


## ワールドへ移る。そのワールドで最後に休んだかがり火（なければ最初のステージ）に出る
func travel_world(i: int) -> void:
	var spot: Dictionary = world_spots.get(str(i), {})
	level_path = str(spot.get("level", WORLDS[i]["first"]))
	if not stage_open(level_path):
		level_path = WORLDS[i]["first"]
		spot = {}
	if not stage_open(level_path):      # いまは無いワールド
		level_path = FIRST_LEVEL
	checkpoint_id = str(spot.get("bonfire", ""))
	arrive_door = ""
	open_rest_menu = false
	revive_foes()
	save_game()
	move_stage(null, true)


# ---------- 倒した敵 ----------
## 倒した敵は、かがり火で休んでも倒れたまま。復活するのは「やられた時」と「かがり火へ移動した時」だけ
## （ユーザー 2026-12-31。素材を集めたい時は、かがり火の移動を使う）。ボスは別（defeated_bosses）。
## ステージ → {敵のしるし: true}。しるしは、ステージから見た敵の場所の名前（get_path_to）。
## セーブには入れない（ゲームを開き直すと、全部復活する）。あとから呼び出された手下は数えない
var slain: Dictionary = {}
var _slain_hold := false      # やられてから読み直すまでの間に倒れた敵は、書かない


## ステージが読まれたとき（level.gd の _ready）：もう倒した敵を消し、残りの敵が倒れたら書きとめる
func slain_setup(level: Node) -> void:
	_slain_hold = false
	var path := level_path
	var here: Dictionary = slain.get(path, {})
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or e is Boss or not level.is_ancestor_of(e):
			continue
		var mark := str(level.get_path_to(e))
		if here.has(mark):
			e.get_parent().remove_child(e)
			e.queue_free()
		else:
			(e as Enemy).died.connect(func(_foe: Enemy) -> void: _note_slain(path, mark))


func _note_slain(path: String, mark: String) -> void:
	if _slain_hold:
		return
	if not slain.has(path):
		slain[path] = {}
	slain[path][mark] = true


## 敵をみんな復活させる（次にステージを読んだとき、全員いる）
func revive_foes() -> void:
	slain.clear()


# ---------- かがり火の移動 ----------
## ステージの一覧（resources/travel.json。tools/list_travel.py がステージのファイルから作る）
var _travel_levels: Array = []
var _foe_names: Dictionary = {}
var _boss_names: Dictionary = {}

func travel_levels() -> Array:
	if _travel_levels.is_empty():
		var f := FileAccess.open("res://resources/travel.json", FileAccess.READ)
		if f != null:
			var data = JSON.parse_string(f.get_as_text())
			if typeof(data) == TYPE_DICTIONARY:
				_travel_levels = data.get("levels", []).filter(func(lv): return stage_open(lv["path"]))
				_foe_names = data.get("names", {})
				_boss_names = data.get("boss_names", {})
	return _travel_levels


## 敵の名前（foe は敵のファイル名。travel.json の names）。表に無ければ ""
func foe_name(foe: String) -> String:
	travel_levels()
	return str(_foe_names.get(foe, ""))


## ボスの名前（travel.json の boss_names）。表に無ければ ""
func boss_name(boss_id: String) -> String:
	travel_levels()
	return str(_boss_names.get(boss_id, ""))


## 飛べるかがり火（一度ともした所だけ）。ワールドごとに分けて返す：
## [[{"id", "level", "stage", "label", "here", "info"}, …], …]（info は travel.json のそのステージの行）
func travel_spots() -> Array:
	var out := []
	for i in WORLDS.size():
		out.append([])
	for lv in travel_levels():
		var n := 0
		for b in lv["bonfires"]:
			n += 1
			if not lit_bonfires.has(b["id"]):
				continue
			var label := "ボスの先" if b["boss"] else ("入口" if n == 1 else "%dつ目" % n)
			out[world_of(lv["path"])].append({
				"id": b["id"], "level": lv["path"], "stage": lv["name"], "label": label,
				"here": lv["path"] == level_path and b["id"] == checkpoint_id, "info": lv,
			})
	return out


## そのステージで手に入る物（宝箱・魔法の本・落ちている宝物・石碑）。lv は travel.json のステージの行。
## [{"kind", "what", "got", "boss"}, …]。boss＝ボスを倒すと手に入る（ステージの中をさがしても無い）。kind は sub＝サブ武器・spell＝魔法・chest＝宝箱・flask＝回復びん・souls＝経験値のかたまり・stone＝技の石碑（この順）。
## what は中身の名前。まだ取っていない物の名前は、画面に出さない（ネタバレになるから）
func stage_finds(lv: Dictionary) -> Array:
	var out := []
	for f in lv.get("finds", []):
		var id := str(f["id"])
		var what := str(f["what"])
		var got := collected.has(id) if id != "" else what in known_spells()
		out.append({"kind": str(f["kind"]), "what": what, "got": got, "boss": bool(f.get("boss", false))})
	return out


## そのステージで取れる素材（敵が落とす物。ボスの素材は別に stage_boss_material）
func stage_materials(lv: Dictionary) -> Array:
	var out := []
	for foe in lv.get("foes", []):
		var m: String = Items.drop_of(foe, str(lv["path"]).get_file().get_basename())
		if not out.has(m):
			out.append(m)
	return out


## 前の場所の素材（items.gd の CARRY）：{"stage": {素材: 選ばれやすさ}, "world": {…}, "older": {…}, "rare": {前のワールドの★5}}。
## lv は travel.json のステージの行。その場所に まだ前がないものは空
func carry_pools(lv: Dictionary) -> Dictionary:
	var out := {"stage": {}, "world": {}, "older": {}, "rare": {}}
	var levels := travel_levels()
	var here := levels.find(lv)
	var world := world_of(str(lv.get("path", "")))
	for i in here:
		var ago := world - world_of(levels[i]["path"])
		var key := "stage" if ago == 0 else ("world" if ago == 1 else "older")
		for m in stage_materials(levels[i]) + [stage_boss_material(levels[i])]:
			if m != "" and int(RARITY.get(m, 0)) >= 5:
				if ago > 0:
					out["rare"][m] = 1.0      # ★5は強敵だけが落とす
			elif m != "":
				var weight: float = Items.CARRY_WEIGHT[int(RARITY.get(m, 1))] * Items.CARRY_MORE.get(m, 1.0) * (Items.NEAR_STAGE if ago == 0 and i == here - 1 else 1.0)
				out[key][m] = maxf(out[key].get(m, 0.0), weight)
	return out


## 敵を1体倒したときの、前の場所の素材：{素材: 1}。count＝強敵なら2
func carry_loot(count: int) -> Dictionary:
	if _carry_of != level_path:
		_carry_of = level_path
		_carry = {}
		for lv in travel_levels():
			if lv["path"] == level_path:
				_carry = carry_pools(lv)
	var out := {}
	for key in _carry:
		var pool: Dictionary = _carry[key]
		if pool.is_empty() or (count < 2 if key == "rare" else randf() >= CARRY[key]):
			continue
		var pick := randf() * float(pool.values().reduce(func(a, b): return a + b, 0.0))
		for m in pool:
			pick -= pool[m]
			if pick <= 0.0:
				out[m] = int(out.get(m, 0)) + loot_count(1 if key == "rare" else count)
				break
	return out


func stage_boss_material(lv: Dictionary) -> String:
	return "" if str(lv.get("boss", "")) == "" else str(BOSS_DROPS.get(lv["boss"], "scale"))


## かがり火へ飛ぶ。回復して、敵も復活する（休むだけでは、敵は倒れたまま）
func travel_to(bonfire_id: String) -> bool:
	for lv in travel_levels():
		for b in lv["bonfires"]:
			if b["id"] == bonfire_id and lit_bonfires.has(bonfire_id) and ResourceLoader.exists(lv["path"]):
				var other_stage: bool = level_path != lv["path"]
				level_path = lv["path"]
				checkpoint_id = bonfire_id
				arrive_door = ""
				world_spots[str(world_of(level_path))] = {"level": level_path, "bonfire": bonfire_id}
				flasks = flasks_max
				mp = max_mp()
				open_rest_menu = false
				revive_foes()
				save_game()
				move_stage(null, other_stage)      # 別のステージへ飛ぶときは、行き先の札を出す
				return true
	return false


func open_travel_menu() -> void:
	if get_tree().get_first_node_in_group("travel_menu") != null:
		return
	var m := CanvasLayer.new()
	m.set_script(load("res://scripts/ui/travel_menu.gd"))
	get_tree().current_scene.add_child(m)


# ---------- サブ武器と魔法 ----------
func sub_level(id: String) -> int:
	return int(subs.get(id, 0))


## 宝箱から手に入れる
func give_sub(id: String, show := false) -> void:
	if not SUBWEAPONS.has(id) or sub_level(id) > 0:
		return
	subs[id] = 1
	if id == "bow":
		materials["arrow_bone"] = maxi(material_count("arrow_bone"), Items.ARROW_START)
	if sub_equipped == "":
		sub_equipped = id
	show_get(show, "サブ武器を手に入れた", SUBWEAPONS[id]["name"], "G で使う。T で切りかえ（長押しで えらぶ輪）", _icon_path("sub_" + id), Color(1.0, 0.85, 0.5))
	sfx("skill", -2.0)
	save_game()


## 使える魔法のならび（技「光の刃」を覚えていれば、それも魔法として選べる）
func known_spells() -> Array:
	var out := []
	for id in SPELLS:
		if spells.has(id) or (id == "light_blade" and has_skill("light_blade")):
			out.append(id)
	return out


## 魔法のレベル（1〜SPELL_MAX_LEVEL）。F を長押しすると、このレベルまで ためられる（player_tools.gd）
func spell_level(id: String) -> int:
	return clampi(int(spell_levels.get(id, 1)), 1, SPELL_MAX_LEVEL)


## 魔法のレベルを決めて、セーブする（魔導士のメニューから呼ぶ）
func set_spell_level(id: String, level: int) -> void:
	spell_levels[id] = clampi(level, 1, SPELL_MAX_LEVEL)
	stats_changed.emit()
	save_game()


## いまのステージの敵の強さ [HPの倍率, 攻撃の倍率]
## 強さの表（resources/power.json）。{"stages": {ステージ: {hp, atk, souls, goal}}, "bosses": {ボスの id: {hp, atk, souls}}, "elites": {敵の名前: {hp, atk, souls}}}
var _power := {}
var _elite: Node = null     # いまのステージにいる、とても強い中ボス（近くにいる間は、受けるダメージがその倍率になる）

func power() -> Dictionary:
	if _power.is_empty():
		var f := FileAccess.open("res://resources/power.json", FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text()) if f != null else null
		_power = data if typeof(data) == TYPE_DICTIONARY else {"stages": {}, "bosses": {}, "elites": {}}
	return _power


## いまのステージの行（表に無いステージは {}）
func stage_power() -> Dictionary:
	if dev_power != "":        # 開発パネルの「敵の強さ」
		return power()["stages"].get(dev_power, {})
	return power()["stages"].get(level_path.get_file().get_basename(), {})


## この先のボスの「目安の強さ」。{"level", "attack", "hp", "def", "magic", "flask"}。表に無いステージは {}
func stage_goal() -> Dictionary:
	return stage_power().get("goal", {})


## 敵が出てきたときに1回呼ぶ（enemy.gd の _ready）：表に合わせて HP と経験値を決める。
## ボスと中ボスは HP を表の数字そのものに、ほかの敵は もとの HP に ステージの倍率をかける
func scale_foe(e: Node) -> void:
	var row: Dictionary = stage_power()
	if row.is_empty():
		return
	var special: Dictionary = {}
	if e is Boss:
		special = power()["bosses"].get(str(e.boss_id), {})
	else:
		special = power().get("elites", {}).get(str(e.scene_file_path).get_file().get_basename(), {})
		if not special.is_empty():
			_elite = e
	if special.is_empty():
		e.max_hp *= float(row.get("hp", 1.0))
		e.souls = int(round(e.souls * float(row.get("souls", 1.0))))
	else:
		e.max_hp = float(special["hp"])
		e.souls = int(round(e.souls * float(special.get("souls", 1.0))))
	e.hp = e.max_hp


## 敵から受けるダメージの倍率。ボスと戦っている間はボスの倍率、中ボスの近くでは中ボスの倍率、ほかはステージの倍率
func enemy_damage() -> float:
	var row: Dictionary = stage_power()
	if row.is_empty():
		return ENEMY_DAMAGE
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	if boss != null and boss.active and boss.hp > 0.0 and power()["bosses"].has(str(boss.boss_id)):
		return float(power()["bosses"][str(boss.boss_id)]["atk"])
	if _elite != null and is_instance_valid(_elite) and _elite.hp > 0.0:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null and p.global_position.distance_to(_elite.global_position) < 360.0:
			return float(power()["elites"][str(_elite.scene_file_path).get_file().get_basename()]["atk"])
	return float(row.get("atk", ENEMY_DAMAGE))


## いま覚えている魔法の中で、いちばん高いレベル（1つも無ければ 0）
func best_spell_level() -> int:
	var best := 0
	for id in known_spells():
		best = maxi(best, spell_level(id))
	return best


func current_spell() -> String:
	var known := known_spells()
	if known.has(spell_equipped):
		return spell_equipped
	return "" if known.is_empty() else str(known[0])


func learn_spell(id: String, show := false, delay := 0.0) -> void:
	if not SPELLS.has(id) or spells.has(id):
		return
	spells.append(id)
	spell_equipped = id
	if delay > 0.0:          # ボスのごほうび：倒した言葉が消えてから知らせる（先にセーブしておく）
		save_game()
		await get_tree().create_timer(delay).timeout
	show_get(show, "魔法を覚えた", SPELLS[id]["name"], "F で使う。R で切りかえ（長押しで えらぶ輪）", _icon_path("spell_" + id), Color(0.65, 0.8, 1.0))
	sfx("skill", -2.0)
	save_game()


## 改造の値段（もう最大なら空）
func upgrade_cost(id: String) -> Dictionary:
	var lv := sub_level(id)
	if lv < 1 or lv >= 3:
		return {}
	return SUBWEAPONS[id]["cost"][lv - 1]


func can_upgrade(id: String) -> bool:
	var c := upgrade_cost(id)
	if c.is_empty() or gold < int(c.get("gold", 0)):
		return false
	for m in c.get("mats", {}):
		if material_count(m) < int(c["mats"][m]):
			return false
	return true


func upgrade_sub(id: String) -> bool:
	if not can_upgrade(id):
		return false
	var c := upgrade_cost(id)
	gold -= int(c.get("gold", 0))
	for m in c.get("mats", {}):
		materials[m] = material_count(m) - int(c["mats"][m])
	subs[id] = sub_level(id) + 1
	save_game()
	return true


func has_skill(id: String) -> bool:
	return skills.has(id)


## 技を覚える。はじめて覚えたときだけ画面に知らせる
func learn_skill(id: String, delay := 0.0, show := false) -> void:
	if SPELLS.has(id) and not SKILLS.has(id):      # ボスのごほうびが魔法のとき（炎の剣）
		learn_spell(id, show, delay)
		return
	if id == "" or skills.has(id) or not SKILLS.has(id):
		return
	skills.append(id)
	save_game()
	# ボスを倒した言葉が消えてから知らせる
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	sfx("bonfire", -4.0, 0.0)
	skill_learned.emit(id)
	show_get(show, "技を覚えた", SKILLS[id]["name"], SKILLS[id]["how"], Art.path("ui/find_stone_big"), Color(0.6, 0.95, 1.0))


## 何かを手に入れた／覚えた知らせ。show が true で、画面（hud.gd）がつながっていれば、時間を止める演出（get_show.gd）。
## そうでなければ、ふつうの知らせ（小さな見出し＝kind、大きな字＝name）
func show_get(show: bool, kind: String, name: String, how: String, icon: String, color: Color) -> void:
	if show and not got.get_connections().is_empty():
		got.emit({"kind": kind, "name": name, "how": how, "icon": icon, "color": color})
	else:
		banner.emit(name, kind, color)


## アイコンの絵の場所（大きい絵 _28 があれば そちら）
func _icon_path(id: String) -> String:
	var big := "res://assets/icons/%s_28.png" % id
	return big if ResourceLoader.exists(big) else "res://assets/icons/%s.png" % id


func add_souls(amount: int) -> void:
	souls += amount
	souls_changed.emit()


func try_level_up(stat: String) -> bool:
	var cost := level_cost()
	if souls < cost or not STATS.has(stat):
		return false
	souls -= cost
	match stat:
		"vitality": vitality += 1
		"endurance": endurance += 1
		"strength": strength += 1
		"defense": defense += 1
		"magic": magic += 1
	souls_changed.emit()
	stats_changed.emit()
	save_game()
	return true


# ---------- 進行 ----------
## slot を渡すと、そのセーブデータで始める（0 なら今のまま）
func new_game(slot := 0) -> void:
	if slot > 0:
		save_slot = clampi(slot, 1, SAVE_SLOTS)
	place = ""
	vitality = 0; endurance = 0; strength = 0; defense = 0; magic = 0
	souls = 0; flasks_max = 3; flasks = 3
	level_path = FIRST_LEVEL
	checkpoint_id = ""
	arrive_door = ""
	gold = 0; materials = {}; owned = []; equipped = {}; accessory_slots = 1; quality = {}; forged = {}; old_ups = {}; goal_item = ""
	world_spots = {}; subs = {}; sub_equipped = ""; arrow_equipped = "arrow_bone"; spells = []; spell_levels = {}; spell_equipped = ""; mp = max_mp()
	lit_bonfires = []; defeated_bosses = []; seen_intro = []; skills = []; collected = []
	deaths = 0; play_time = 0.0
	has_drop = false
	open_rest_menu = false
	revive_foes()


## かがり火で休む：回復する（ステージを読み直す。倒した敵も復活する）
func rest_at(bonfire_id: String) -> void:
	checkpoint_id = bonfire_id
	arrive_door = ""
	if level_path != SMITH_ROOM and level_path != DEV_ROOM:
		world_spots[str(world_of(level_path))] = {"level": level_path, "bonfire": bonfire_id}
	if not lit_bonfires.has(bonfire_id):
		lit_bonfires.append(bonfire_id)
	flasks = flasks_max
	open_rest_menu = true
	revive_foes()               # 休むと 敵が復活する（2027-01-01 に もどした）
	save_game()
	reload_level()


## やられたとき：経験値をその場に落として、かがり火からやり直す
func player_died(at: Vector2) -> void:
	deaths += 1
	if souls > 0:
		has_drop = true
		drop_amount = souls
		drop_pos = at
		drop_level = level_path
	souls = 0
	flasks = flasks_max
	open_rest_menu = false
	revive_foes()            # やられたら、敵はみんな復活する
	_slain_hold = true
	souls_changed.emit()
	save_game()


## ステージを移る（演出つき。scripts/ui/stage_move.gd）。level_path などを書きかえて、セーブしてから呼ぶ。
## from＝入っていく門や扉（主人公が そこへ歩いて入り、そこを中心に画面が閉じる）。card＝行き先の名前の札を出すか
var mover: StageMove = null

func move_stage(from: Node2D = null, card := true) -> void:
	if mover == null:
		mover = StageMove.new()
		add_child(mover)
	mover.start(from, card)


## 同じステージの中の別の場所へ、ステージ移動と同じ画面で移る。まっ暗な間に swap を呼ぶ
func move_inside(from: Node2D, swap: Callable) -> void:
	if mover == null:
		mover = StageMove.new()
		add_child(mover)
	mover.hop(from, swap)


func reload_level() -> void:
	ring_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	# 少しあと（このフレームの最後）で切りかえる。主人公が動いている最中にステージを外すと、
	# 「body->get_space() is null」というエラーが出るため
	get_tree().change_scene_to_file.call_deferred(level_path)


func go_to_title() -> void:
	ring_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	play_music("")
	get_tree().change_scene_to_file(TITLE_SCENE)


# ---------- 音 ----------
## 効果音を鳴らす。pitch_var は高さのゆらぎ（毎回少し違う音にする）
func sfx(sound: String, volume_db := 0.0, pitch_var := 0.08) -> void:
	if sound == "":
		return
	if not _sfx_cache.has(sound):
		var path := "res://assets/audio/%s.wav" % sound
		_sfx_cache[sound] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _sfx_cache[sound]
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = volume_db
			p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			p.play()
			return


## 主人公の声を出す。kind は VOICE_COUNT の場面の名前。always で、割合に関係なく必ず出す
## 前の声が鳴っている間は重ねない（VOICE_CUT の場面だけ割りこむ）。鳴らしたら true
func voice(kind: String, always := false) -> bool:
	if hero_voice == "none" or not VOICE_COUNT.has(kind):
		return false
	if _voice_player.playing and not VOICE_CUT.has(kind):
		return false
	if not always and randf() > float(VOICE_CHANCE.get(kind, 1.0)):
		return false
	var count: int = VOICE_COUNT[kind]
	var n := randi_range(1, count)
	if count > 1 and n == int(_voice_last.get(kind, 0)):
		n = n % count + 1
	var sound := "hero_%s_%s%d" % [hero_voice, kind, n]
	if not _sfx_cache.has(sound):
		var path := "res://assets/audio/%s.wav" % sound
		_sfx_cache[sound] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _sfx_cache[sound]
	if stream == null:
		return false
	_voice_last[kind] = n
	_voice_player.stream = stream
	_voice_player.volume_db = 0.0      # 音量は音のファイルの側でそろえてある（tools/art/hero_voice.py）
	_voice_player.pitch_scale = 1.0 + randf_range(-0.03, 0.03)     # ゆらぎは小さく（大きいと別人に聞こえる）
	_voice_player.play()
	return true


## 声を次の種類に変える（男性 → 女性 → なし）。変えたら設定に書いて、ためしに1つ鳴らす
func next_voice(step := 1) -> void:
	var i := VOICES.find(hero_voice)
	hero_voice = VOICES[posmod(i + step, VOICES.size())]
	save_settings()
	_voice_player.stop()
	voice("attack", true)


func voice_name() -> String:
	return VOICE_NAMES.get(hero_voice, "男性")


## 光と空気の演出（scripts/core/air.gd）を つける／消す。重い携帯では消せるように
func toggle_air() -> void:
	Air.enabled = not Air.enabled
	save_settings()


## ゲーム全体の設定（声・光の演出・難しさ）。セーブデータを消しても残る
func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"hero_voice": hero_voice, "air": Air.enabled, "difficulty": difficulty, "key_guide": key_guide}))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if data is Dictionary and VOICES.has(str(data.get("hero_voice", ""))):
		hero_voice = str(data["hero_voice"])
	if data is Dictionary and data.has("air"):
		Air.enabled = bool(data["air"])
	if data is Dictionary and LEVELS.has(str(data.get("difficulty", ""))):
		difficulty = str(data["difficulty"])
	if data is Dictionary and data.has("key_guide"):
		key_guide = bool(data["key_guide"])


func toggle_key_guide() -> void:
	key_guide = not key_guide
	save_settings()
	sfx("ui", -4.0)


func difficulty_name() -> String:
	return LEVELS[difficulty]["name"]


func difficulty_mult(what: String) -> float:
	return LEVELS[difficulty][what]


func next_difficulty(step := 1) -> void:
	var all := LEVELS.keys()
	difficulty = all[posmod(all.find(difficulty) + step, all.size())]
	save_settings()
	sfx("ui", -4.0)


## 音楽を流す。"" を渡すと止める
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if track == "":
		_music.stop()
		return
	var path := "res://assets/audio/%s.ogg" % track
	if ResourceLoader.exists(path):
		_start_music(load(path))
	elif OS.has_feature("web"):
		_fetch_music(track)


func _start_music(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.play()


## ブラウザ版だけ：曲はゲーム本体のデータに入れず、必要になったときに music/◯◯.ogg を取りに行く
## （データを小さくして、最初の読みこみを速くするため。とどくまでは前の曲が流れつづける）
var _music_cache := {}

func _fetch_music(track: String) -> void:
	if _music_cache.has(track):
		_start_music(_music_cache[track])
		return
	var http := HTTPRequest.new()
	http.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			push_warning("曲を取れなかった: %s (%d, %d)" % [track, result, code])
			return
		var stream := AudioStreamOggVorbis.load_from_buffer(body)
		if stream == null:
			return
		_music_cache[track] = stream
		print("music loaded: ", track)
		if _music_name == track:
			_start_music(stream))
	var base := str(JavaScriptBridge.eval("new URL('.', window.location.href).href", true))
	if http.request(base + "music/%s.ogg" % track) != OK:
		http.queue_free()


## ヒットストップ：攻撃が当たった瞬間に、ゲームを一瞬だけ止めて手ごたえを出す
func hitstop(seconds := 0.06) -> void:
	_hitstop_id += 1
	var id := _hitstop_id
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _hitstop_id:
		Engine.time_scale = ToolRing.SLOW if ring_open else base_speed


# ---------- セーブ ----------
func save_game() -> void:
	var data := {
		"vitality": vitality, "endurance": endurance, "strength": strength, "defense": defense, "magic": magic,
		"souls": souls, "flasks_max": flasks_max, "gold": gold, "materials": materials, "owned": owned, "equipped": equipped, "accessory_slots": accessory_slots, "quality": quality, "forged": forged, "old_ups": old_ups, "goal_item": goal_item,
		"world_spots": world_spots, "subs": subs, "sub_equipped": sub_equipped, "arrow_equipped": arrow_equipped, "spells": spells, "spell_levels": spell_levels, "spell_equipped": spell_equipped,
		"smith_return_level": smith_return_level, "smith_return_bonfire": smith_return_bonfire,
		"level_path": level_path, "checkpoint_id": checkpoint_id, "arrive_door": arrive_door,
		"lit_bonfires": lit_bonfires, "defeated_bosses": defeated_bosses,
		"seen_intro": seen_intro, "skills": skills, "collected": collected, "deaths": deaths, "play_time": play_time,
		"has_drop": has_drop, "drop_amount": drop_amount,
		"drop_x": drop_pos.x, "drop_y": drop_pos.y, "drop_level": drop_level,
		# セーブを選ぶ画面に出す分
		"place": _place_now(), "level": player_level(), "saved_at": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


## セーブデータのファイルの場所。slot が 0 なら、いま遊んでいるデータ
func save_path(slot := 0) -> String:
	if slot <= 0:
		slot = save_slot
	return SAVE_PATH if slot == 1 else "user://save%d.json" % slot


func has_save(slot := 0) -> bool:
	return FileAccess.file_exists(save_path(slot))


## どれか1つでもセーブデータがあるか
func any_save() -> bool:
	for slot in range(1, SAVE_SLOTS + 1):
		if has_save(slot):
			return true
	return false


## 最後に遊んだセーブデータの番号（1つも無ければ 0）
func last_slot() -> int:
	var best := 0
	var best_time := -1.0
	for slot in range(1, SAVE_SLOTS + 1):
		var info := save_info(slot)
		if not info.is_empty() and float(info["saved_at"]) > best_time:
			best = slot
			best_time = float(info["saved_at"])
	return best


## 最初の からっぽのセーブデータの番号（全部うまっていれば 0）
func empty_slot() -> int:
	for slot in range(1, SAVE_SLOTS + 1):
		if not has_save(slot):
			return slot
	return 0


func _read_save(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var f := FileAccess.open(save_path(slot), FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}


## セーブを選ぶ画面に出す中身。からっぽなら {}
func save_info(slot: int) -> Dictionary:
	var data := _read_save(slot)
	if data.is_empty():
		return {}
	var path := str(data.get("level_path", FIRST_LEVEL))
	return {
		"place": str(data.get("place", "")) if str(data.get("place", "")) != "" else "第%dワールド" % (world_of(path) + 1),
		# レベルは、いつも上げた回数から数え直す（前の数え方で書いたセーブでも、いまの数え方で出る）
		"level": 1 + (int(data.get("vitality", 0)) + int(data.get("endurance", 0)) + int(data.get("strength", 0)) + int(data.get("defense", 0)) + int(data.get("magic", 0))) / LEVEL_STEP,
		"play_time": float(data.get("play_time", 0.0)),
		"deaths": int(data.get("deaths", 0)),
		"saved_at": float(data.get("saved_at", 0.0)),
	}


## セーブデータを1つ消す（もどせない）
func delete_save(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(save_path(slot))


func _place_now() -> String:
	if level_path == SMITH_ROOM:
		place = "錬成所"
	elif level_path == DEV_ROOM:
		place = "開発者の部屋"
	else:
		var scene := get_tree().current_scene
		if scene is Level and scene.scene_file_path == level_path and scene.stage_subtitle != "":
			place = scene.stage_subtitle
	return place


## slot を渡すと、そのセーブデータに切りかえて読む（0 なら今のまま）
func load_game(slot := 0) -> bool:
	if slot > 0:
		save_slot = clampi(slot, 1, SAVE_SLOTS)
	var data := _read_save(save_slot)
	if data.is_empty():
		return false
	revive_foes()
	place = str(data.get("place", ""))
	vitality = int(data.get("vitality", 0))
	endurance = int(data.get("endurance", 0))
	strength = int(data.get("strength", 0))
	defense = int(data.get("defense", 0))
	magic = int(data.get("magic", 0))
	souls = int(data.get("souls", 0))
	flasks_max = int(data.get("flasks_max", 3))
	gold = int(data.get("gold", 0))
	materials = data.get("materials", {})
	owned = data.get("owned", [])
	equipped = data.get("equipped", {})
	accessory_slots = clampi(int(data.get("accessory_slots", 1)), 1, 3)
	quality = data.get("quality", {})
	forged = data.get("forged", {})
	old_ups = data.get("old_ups", {"strength": strength, "vitality": vitality, "defense": defense, "magic": magic})      # 前のセーブ：上げてある分は、前の強さのまま
	goal_item = str(data.get("goal_item", ""))
	if not EQUIPMENT.has(goal_item) or owned.has(goal_item):
		goal_item = ""
	world_spots = data.get("world_spots", {})
	subs = data.get("subs", {})
	arrow_equipped = str(data.get("arrow_equipped", "arrow_bone"))
	if not Items.ARROWS.has(arrow_equipped):
		arrow_equipped = "arrow_bone"
	if materials.has("arrow"):      # 矢が1種類だったころのセーブ
		materials["arrow_bone"] = int(materials["arrow"])
		materials.erase("arrow")
	if sub_level("bow") > 0 and not materials.has("arrow_bone"):      # 矢に数がなかったころのセーブ
		materials["arrow_bone"] = Items.ARROW_START
	sub_equipped = str(data.get("sub_equipped", ""))
	spells = data.get("spells", [])
	spell_levels = data.get("spell_levels", {})
	spell_equipped = str(data.get("spell_equipped", ""))
	mp = max_mp()
	smith_return_level = str(data.get("smith_return_level", ""))
	smith_return_bonfire = str(data.get("smith_return_bonfire", ""))
	flasks = flasks_max
	level_path = str(data.get("level_path", FIRST_LEVEL))
	checkpoint_id = str(data.get("checkpoint_id", ""))
	arrive_door = str(data.get("arrive_door", ""))
	if not stage_open(level_path):      # いまは無いステージで終わったセーブは、第1ステージの はじめから
		level_path = FIRST_LEVEL
		checkpoint_id = ""
		arrive_door = ""
		place = ""
	if smith_return_level != "" and not stage_open(smith_return_level):
		smith_return_level = FIRST_LEVEL
		smith_return_bonfire = ""
	lit_bonfires = data.get("lit_bonfires", [])
	defeated_bosses = data.get("defeated_bosses", [])
	if defeated_bosses.has("grave_wolf") and not defeated_bosses.has("red_wolf"):      # 森のボスが 墓守の大狼だったころのセーブ
		defeated_bosses[defeated_bosses.find("grave_wolf")] = "red_wolf"
	seen_intro = data.get("seen_intro", [])
	skills = data.get("skills", [])
	if skills.has("flame_sword"):      # 「炎の剣」は 2026-12-31 に、技から魔法に変わった。前のセーブで覚えていた人にも渡す
		skills.erase("flame_sword")
		if not spells.has("flame_sword"):
			spells.append("flame_sword")
	collected = data.get("collected", [])
	deaths = int(data.get("deaths", 0))
	play_time = float(data.get("play_time", 0.0))
	has_drop = bool(data.get("has_drop", false))
	drop_amount = int(data.get("drop_amount", 0))
	drop_pos = Vector2(float(data.get("drop_x", 0)), float(data.get("drop_y", 0)))
	drop_level = str(data.get("drop_level", ""))
	if has_drop and not stage_open(drop_level):      # 取りに行けないので、落とした経験値は返す
		souls += drop_amount
		has_drop = false
	open_rest_menu = false
	return true


# ---------------------------------------------------------------- 装備の見た目
var _look_parts: Dictionary = {}     # 主人公の絵の、部分ごとの色（assets/sprites/player_parts.json）


func _lum(c: Array) -> float:
	return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


## その装備が変える色。{部分の名前: [暗, 中, 明]}
func item_look(id: String) -> Dictionary:
	var item: Dictionary = EQUIPMENT.get(id, {})
	var out := {}
	var part: String = SLOT_PART.get(item.get("slot", ""), KIND_PART.get(item.get("kind", ""), ""))
	if part != "" and TINTS.has(item.get("tint", "")):
		out[part] = TINTS[item["tint"]]
	if TINTS.has(item.get("plume", "")):
		out["plume"] = TINTS[item["plume"]]
	return out


## いまの装備に合わせた「色の置きかえ表」。[もとの色のならび, 新しい色のならび]（どちらも 0〜1）
func look_colors(equip_set: Dictionary = equipped) -> Array:
	if _look_parts.is_empty():
		var f := FileAccess.open("res://assets/sprites/player_parts.json", FileAccess.READ)
		if f != null:
			_look_parts = JSON.parse_string(f.get_as_text())
	var src := PackedVector3Array()
	var dst := PackedVector3Array()
	for slot in equip_set:
		var look := item_look(equip_set[slot])
		for part in look:
			if not _look_parts.has(part):
				continue
			var base: Array = _look_parts[part]["ramp"]     # もとの 暗・中・明
			var to: Array = look[part]
			var d := Vector3(to[0][0], to[0][1], to[0][2])
			var m := Vector3(to[1][0], to[1][1], to[1][2])
			var h := Vector3(to[2][0], to[2][1], to[2][2])
			for c in _look_parts[part]["colors"]:
				# もとの色の明るさが 暗〜中〜明 のどこにあるかを調べ、新しい色の同じ場所の色にする
				var l := _lum(c)
				var out := Vector3.ZERO
				if l < _lum(base[0]):
					out = d * (l / _lum(base[0]))
				elif l < _lum(base[1]):
					out = d.lerp(m, (l - _lum(base[0])) / (_lum(base[1]) - _lum(base[0])))
				else:
					out = m.lerp(h, clampf((l - _lum(base[1])) / (_lum(base[2]) - _lum(base[1])), 0.0, 1.0))
				src.append(Vector3(c[0], c[1], c[2]) / 255.0)
				dst.append(out / 255.0)
	return [src, dst]


## 主人公の絵（スプライトや メニューの絵）に、装備の見た目をつける
func apply_look(material: ShaderMaterial, equip_set: Dictionary = equipped) -> void:
	if material == null:
		return
	var pair := look_colors(equip_set)
	var src: PackedVector3Array = pair[0]
	var dst: PackedVector3Array = pair[1]
	var n := mini(src.size(), 64)      # シェーダー（player_look.gdshader）の src・dst の数と合わせる
	src.resize(64)
	dst.resize(64)
	material.set_shader_parameter("swap_count", n)
	material.set_shader_parameter("src", src)
	material.set_shader_parameter("dst", dst)


# ---------------------------------------------------------------- 装備の形
## 主人公の絵は、立体の騎士から写した絵（tools/art3d）。装備の形は assets/sprites/hero3d/r・l/ の絵（.hpng）を重ねて作る：
##   体（body.png）に、マント・よろい・くつ・かぶとの「変わる所だけの絵」をはる → 盾と剣は、体の後ろに置く絵（_b）と 前に重ねる絵で 体をはさむ
##   絵の無い形（まだ立体で作っていない装備）は、何も着けていない時の形（def_shield・def_weapon、体はそのまま）で出す
const SHAPE_ORDER := ["accessory3", "accessory2", "accessory", "armor", "shoes", "helmet", "shield", "weapon"]      ## 見た目にかかわる装備の枠
const HERO_BODY_SLOTS := ["cape", "armor", "shoes", "helmet"]      ## 体にはる順
const HERO_WRAP_SLOTS := ["shield", "weapon"]                      ## 体をはさむ物（あとの物ほど手前）
const HERO_SHEET_W := 2048         ## 主人公の絵（全コマ）の、ゲームでの横はば。絵のファイルは これの2倍の細かさ（16列 × 256ドット。tools/art3d/anims.py の pack）
var _hero_cache := {}              ## 作った絵（鍵＝向き＋装備の形）。右向き・左向き・錬成所の「作ったあとの姿」の3枚まで持つ
var _hero_cache_order: Array = []
var _hero_layers := {}             ## 重ねる絵ごとの「コマごとの四角」（hero3d/layers.json。tools/art3d/anims.py の pack_layers が書く）


## その枠に着けている装備の形の名前。重ねる絵が無ければ ""
func _hero_form(equip_set: Dictionary, slot: String, have: Dictionary) -> String:
	var form := ""
	if slot == "cape":
		for s in ["accessory", "accessory2", "accessory3"]:
			var it: Dictionary = EQUIPMENT.get(equip_set.get(s, ""), {})
			if str(it.get("kind", "")) == "cape":
				form = str(it.get("form", ""))
	else:
		form = str(EQUIPMENT.get(equip_set.get(slot, ""), {}).get("form", ""))
	return form if form != "" and have.has(form) else ""


## 重ねる絵を読む（assets/sprites/hero3d/r・l/<名前>.hpng。中身は PNG。Godot に取りこませず じかに読むので、画面のメモリーを使わない）
func _hero_layer(side: String, layer: String) -> Image:
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/sprites/hero3d/%s/%s.hpng" % [side, layer]))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _hero_image(path: String) -> Image:
	var img: Image = (load(path) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## 重ねる四角を置く場所。松明をふる動きの四角は、絵のいちばん下より さらに下に書いてある（anims.py の pack_layers）：
## 松明を持った絵では「防御」のコマ（layers.json の guard から16コマ）の場所へ うつし、ふつうの絵では 置かない（画面の外＝ -9999）
func _hero_at(r: Array, torch: bool) -> Vector2i:
	var at := Vector2i(int(r[0]), int(r[1]))
	var cell := at.y / 192 * 16 + at.x / 256
	var guard := int(_hero_layers.get("guard", 187))
	var extra := cell - int(_hero_layers.get("size", [4096, 4032])[1]) / 192 * 16
	if extra >= 0:
		if not torch:
			return Vector2i(-9999, -9999)
		var to := guard + extra
		return Vector2i(to % 16 * 256 + at.x % 256, to / 16 * 192 + at.y % 192)
	return Vector2i(-9999, -9999) if torch and cell >= guard and cell < guard + 16 else at


## いまの装備の形を重ねた、主人公の絵（全コマが入った1枚）
## left＝左向き用の絵（体の左側から写して うら返してある。ゲームが うら返して出すと、左を向いても剣は右手・盾は左手のまま）
## torch＝松明を灯している時の絵：盾のかわりに松明（hand_torch）を持つ。その間は出ない「防御」のコマの場所に、松明をふる動き（torch・torch_r）を入れる
func hero_texture(equip_set: Dictionary = equipped, left := false, torch := false) -> Texture2D:
	if _hero_layers.is_empty():
		var f := FileAccess.open("res://assets/sprites/hero3d/layers.json", FileAccess.READ)
		if f != null:
			_hero_layers = JSON.parse_string(f.get_as_text())
	var side := "l" if left else "r"
	var have: Dictionary = _hero_layers.get(side, {})
	var body_forms: Array = []
	for slot in HERO_BODY_SLOTS:
		var form := _hero_form(equip_set, slot, have)
		if form != "":
			body_forms.append(form)
	var wraps: Array = []
	for slot in HERO_WRAP_SLOTS:
		var form := _hero_form(equip_set, slot, have)
		wraps.append("hand_torch" if torch and slot == "shield" else (form if form != "" else "def_" + slot))
	var key := side + "/" + "/".join(body_forms) + "//" + "/".join(wraps)
	if _hero_cache.has(key):
		_hero_cache_order.erase(key)
		_hero_cache_order.append(key)
		return _hero_cache[key]
	var img: Image
	if not have.has("body") or (body_forms.is_empty() and wraps == ["def_shield", "def_weapon"]):
		# 何も着けていない時の姿は、重ねずみの1枚がある
		img = _hero_image("res://assets/sprites/player_l.png" if left else "res://assets/sprites/player.png")
	else:
		# 重ねる絵は「コマごとの四角だけを つめた小さな絵」（.hpng）。表の1行＝[置く x, y, はば, 高さ, 絵の中の x, y]
		var size: Array = _hero_layers.get("size", [4096, 3840])
		img = Image.create_empty(int(size[0]), int(size[1]), false, Image.FORMAT_RGBA8)
		# 1）体
		var body := _hero_layer(side, "body")
		for r in have["body"]:
			img.blit_rect(body, Rect2i(int(r[4]), int(r[5]), int(r[2]), int(r[3])), _hero_at(r, torch))
		# 2）体の変わる所だけ置きかえる（消すだけの所は「ほぼ透明な黒」が入っている）
		for form in body_forms:
			var patch := _hero_layer(side, form)
			for r in have[form]:
				img.blit_rect_mask(patch, patch, Rect2i(int(r[4]), int(r[5]), int(r[2]), int(r[3])), _hero_at(r, torch))
		# 3）盾と剣の「体の後ろ」の絵：四角ごとに、後ろの絵を置いてから 体を上に もどす
		for form in wraps:
			if have.has(form + "_b"):
				var back := _hero_layer(side, form + "_b")
				for r in have[form + "_b"]:
					var at := _hero_at(r, torch)
					if at.y < 0:
						continue
					var src := Rect2i(int(r[4]), int(r[5]), int(r[2]), int(r[3]))
					var top := img.get_region(Rect2i(at, src.size))
					var solid: Image = top.duplicate()
					solid.convert(Image.FORMAT_RGBA4444)       # 「ほぼ透明な黒」を 本当の透明にした型
					img.blit_rect_mask(back, back, src, at)
					img.blit_rect_mask(top, solid, Rect2i(Vector2i.ZERO, src.size), at)
		# 4）盾と剣の「体の前」の絵（剣のふりの光は すきとおっているので、まぜて重ねる）
		for form in wraps:
			if have.has(form):
				var front := _hero_layer(side, form)
				for r in have[form]:
					img.blend_rect(front, Rect2i(int(r[4]), int(r[5]), int(r[2]), int(r[3])), _hero_at(r, torch))
	var tex := ImageTexture.create_from_image(img)
	# 絵は2倍の細かさ。「見かけの大きさ」を もとの大きさにしておくと、コマの切り出し（128×96）も 置く場所も そのままで、細かく出る
	if img.get_width() != HERO_SHEET_W:
		tex.set_size_override(Vector2i(HERO_SHEET_W, img.get_height() * HERO_SHEET_W / img.get_width()))
	_hero_cache[key] = tex
	_hero_cache_order.append(key)
	while _hero_cache_order.size() > 4:
		_hero_cache.erase(_hero_cache_order.pop_front())
	return tex
