extends Node
## ゲーム全体で共有するデータ（オートロード名：Game）。
## どのシーンからでも Game.souls のように使える。

signal souls_changed
signal stats_changed
signal banner(text: String, sub: String, color: Color)
signal skill_learned(id: String)
signal equipment_changed            # 装備を変えたとき（主人公の見た目を変える）
signal loot(text: String)          # 素材やお金を手に入れたとき（画面の左下に出す）

const SAVE_PATH := "user://save.json"
const FIRST_LEVEL := "res://scenes/levels/stage1_forest.tscn"

## 覚えられる技の一覧。ボスを倒す（または石碑を調べる）と1つずつ覚える。
## name=名前、how=使い方（覚えたときに出る説明）、key=一時停止の画面に出る短い説明
const SKILLS := {
	"double_jump": {"name": "二段ジャンプ", "how": "空中でもう一度 ↑", "key": "空中で↑"},
	"plunge": {"name": "落下斬り", "how": "空中で S", "key": "空中でS"},
	"air_dash": {"name": "空中ダッシュ", "how": "空中で D", "key": "空中でD"},
	"light_blade": {"name": "光の刃", "how": "F で光を飛ばす", "key": "F"},
	"flame_sword": {"name": "炎の剣", "how": "強攻撃（S）が炎をまとう", "key": "Sが強化"},
	"frost_step": {"name": "氷渡り", "how": "氷の上ですべらない", "key": "氷で安定"},
}
## 開発者用の機能（F1＝開発者の部屋へ、F2＝開発パネル）。人に配るときは false にする
const DEV_MODE := true
const DEV_ROOM := "res://scenes/levels/dev_room.tscn"
## 素材。敵を倒すと手に入る（どの敵が何を落とすかは、敵の「Drop」）
const MATERIALS := {"bone": "骨片", "fang": "獣の牙", "iron": "鉄くず", "magic": "魔石", "scale": "竜のうろこ"}
## 装備の場所（1か所に1つだけ装備できる）
const SLOTS := {"weapon": "剣", "armor": "防具", "shield": "盾", "helmet": "ヘルメット", "shoes": "シューズ", "accessory": "アクセサリー"}
## 錬成できる装備。gold=お金、souls=残り火、mats=素材。
## 効果：atk=攻撃力＋割合、def=受けるダメージ−割合、hp=最大HP＋、stamina=最大スタミナ＋、
## guard=防御のスタミナ消費−割合、speed=足の速さ＋割合、regen=スタミナ回復＋割合、souls=もらえる残り火＋割合、gold=もらえるお金＋割合
const EQUIPMENT := {
	"bone_sword": {"slot": "weapon", "name": "骨の剣", "desc": "攻撃力＋15％", "atk": 0.15, "gold": 100, "mats": {"bone": 5}},
	"steel_sword": {"slot": "weapon", "name": "鋼の剣", "desc": "攻撃力＋35％", "atk": 0.35, "gold": 400, "mats": {"iron": 8, "fang": 4}},
	"dragon_sword": {"slot": "weapon", "name": "竜牙の剣", "desc": "攻撃力＋70％", "atk": 0.7, "gold": 1200, "souls": 1500, "mats": {"scale": 3, "iron": 10}},
	"leather_armor": {"slot": "armor", "name": "革のよろい", "desc": "受けるダメージ−10％", "def": 0.1, "gold": 120, "mats": {"fang": 5}},
	"steel_armor": {"slot": "armor", "name": "鋼のよろい", "desc": "受けるダメージ−22％", "def": 0.22, "gold": 500, "mats": {"iron": 10}},
	"dragon_armor": {"slot": "armor", "name": "竜鱗のよろい", "desc": "受けるダメージ−38％", "def": 0.38, "gold": 1400, "souls": 1500, "mats": {"scale": 4, "iron": 8}},
	"bone_shield": {"slot": "shield", "name": "骨の盾", "desc": "防御のスタミナ消費−25％", "guard": 0.25, "gold": 100, "mats": {"bone": 6}},
	"steel_shield": {"slot": "shield", "name": "鋼の大盾", "desc": "防御のスタミナ消費−50％", "guard": 0.5, "gold": 450, "mats": {"iron": 10}},
	"bone_helm": {"slot": "helmet", "name": "骨のかぶと", "desc": "最大HP＋20", "hp": 20.0, "gold": 100, "mats": {"bone": 5}},
	"steel_helm": {"slot": "helmet", "name": "鋼のかぶと", "desc": "最大HP＋50", "hp": 50.0, "gold": 400, "mats": {"iron": 8}},
	"magic_crown": {"slot": "helmet", "name": "魔石のかんむり", "desc": "最大HP＋40、スタミナ＋30", "hp": 40.0, "stamina": 30.0, "gold": 700, "souls": 800, "mats": {"magic": 6}},
	"wolf_shoes": {"slot": "shoes", "name": "狼皮のくつ", "desc": "足の速さ＋10％", "speed": 0.1, "gold": 150, "mats": {"fang": 6}},
	"wind_shoes": {"slot": "shoes", "name": "疾風のくつ", "desc": "足の速さ＋20％、スタミナ回復＋20％", "speed": 0.2, "regen": 0.2, "gold": 600, "souls": 600, "mats": {"fang": 8, "magic": 4}},
	"ash_cape": {"slot": "accessory", "name": "灰のマント", "desc": "スタミナ回復＋35％", "regen": 0.35, "gold": 300, "mats": {"fang": 4, "magic": 3}},
	"ember_ring": {"slot": "accessory", "name": "残り火の指輪", "desc": "もらえる残り火＋25％", "souls_up": 0.25, "gold": 400, "souls": 500, "mats": {"magic": 5}},
	"gold_ring": {"slot": "accessory", "name": "金運の指輪", "desc": "もらえるお金＋50％", "gold_up": 0.5, "gold": 300, "mats": {"bone": 8, "iron": 4}},
	"dragon_charm": {"slot": "accessory", "name": "竜の護符", "desc": "攻撃力＋15％、受けるダメージ−10％", "atk": 0.15, "def": 0.1, "gold": 1000, "souls": 1200, "mats": {"scale": 2, "magic": 6}},
}
## 装備したときの見た目。主人公の絵の「部分」ごとに、暗い色・ふつうの色・明るい色（0〜255）を決める。
## 部分の名前：blade 刃／armor よろい／helm かぶと／plume かぶとの羽／shield 盾／boot くつ／cape マント／cloth 服／trim 金のかざり
const LOOKS := {
	"bone_sword": {"blade": [[150, 140, 110], [226, 218, 190], [255, 250, 230]]},
	"steel_sword": {"blade": [[80, 112, 170], [160, 196, 244], [236, 248, 255]]},
	"dragon_sword": {"blade": [[20, 110, 90], [60, 200, 160], [190, 255, 230]]},
	"leather_armor": {"armor": [[70, 44, 26], [140, 92, 54], [196, 146, 96]]},
	"steel_armor": {"armor": [[56, 78, 124], [116, 150, 204], [210, 228, 250]]},
	"dragon_armor": {"armor": [[16, 84, 70], [44, 150, 120], [130, 226, 190]]},
	"bone_shield": {"shield": [[130, 120, 96], [200, 192, 164], [244, 238, 214]]},
	"steel_shield": {"shield": [[56, 78, 124], [116, 150, 204], [210, 228, 250]]},
	"bone_helm": {"helm": [[130, 120, 96], [206, 198, 170], [246, 240, 216]]},
	"steel_helm": {"helm": [[56, 78, 124], [116, 150, 204], [210, 228, 250]], "plume": [[20, 50, 120], [50, 100, 200], [110, 170, 250]]},
	"magic_crown": {"helm": [[130, 90, 30], [220, 170, 60], [255, 230, 140]], "plume": [[70, 30, 120], [140, 80, 210], [200, 150, 255]]},
	"wolf_shoes": {"boot": [[60, 50, 42], [120, 104, 90], [176, 160, 144]]},
	"wind_shoes": {"boot": [[30, 110, 130], [80, 190, 210], [190, 245, 250]]},
	"ash_cape": {"cape": [[50, 50, 58], [110, 108, 120], [170, 168, 180]]},
	"ember_ring": {"trim": [[160, 70, 20], [240, 130, 50], [255, 200, 120]]},
	"gold_ring": {"trim": [[170, 130, 40], [255, 220, 90], [255, 245, 180]]},
	"dragon_charm": {"cloth": [[16, 70, 60], [36, 120, 100], [80, 180, 150]]},
}
const SMITH_ROOM := "res://scenes/levels/smith_room.tscn"
const TITLE_SCENE := "res://scenes/main.tscn"

# ---- 成長（かがり火で上げる） ----
var vitality := 0   # 生命力：HPが増える
var endurance := 0  # 持久力：スタミナが増える
var strength := 0   # 筋力：攻撃力が増える

# ---- 持ち物 ----
var souls := 0          # 敵を倒すと手に入る「残り火」
var flasks_max := 3     # 回復びんの最大数
var flasks := 3
var gold := 0           # お金。敵を倒すと手に入る。錬成に使う
var materials := {}     # 素材の数 {"bone": 3, …}
var owned: Array = []   # 錬成した装備（EQUIPMENT のキー）
var equipped := {}      # 装備中 {"weapon": "bone_sword", …}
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

# ---- 落とした残り火 ----
var has_drop := false
var drop_amount := 0
var drop_pos := Vector2.ZERO
var drop_level := ""

# 再読み込みのあとで、かがり火メニューを開くかどうか
var open_rest_menu := false
var dev_invincible := false        # 開発パネルの「無敵」
var dev_pick_on_load := false      # ステージに入ったら、場所選びを始める
var dev_panel: CanvasLayer

var _sfx_cache := {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _music_name := ""
var _hitstop_id := 0


func _ready() -> void:
	# 持ち物メニューのキー（I と Tab）
	if not InputMap.has_action("inventory"):
		InputMap.add_action("inventory")
		for code in [KEY_I, KEY_TAB]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event("inventory", ev)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	if DEV_MODE:
		dev_panel = CanvasLayer.new()
		dev_panel.set_script(load("res://scripts/ui/dev_panel.gd"))
		add_child(dev_panel)


func _input(event: InputEvent) -> void:
	if DEV_MODE and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F1, KEY_1]:
		get_viewport().set_input_as_handled()
		go_dev_room()


## 開発者の部屋へ行く（どこからでも）
func go_dev_room() -> void:
	if dev_panel != null and dev_panel.is_open():
		dev_panel.close()
	get_tree().paused = false
	level_path = DEV_ROOM
	checkpoint_id = ""
	arrive_door = ""
	reload_level()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta


# ---------- 能力の計算 ----------
func max_hp() -> float:
	return 100.0 + vitality * 15.0 + equip("hp")

func max_stamina() -> float:
	return 100.0 + endurance * 10.0 + equip("stamina")

func damage_mult() -> float:
	return (1.0 + strength * 0.08) * (1.0 + equip("atk"))

## 画面に出す「攻撃力」の数字（弱攻撃1発ぶんのダメージ）。基本の値は主人公の base_damage
func attack_power() -> int:
	var p := get_tree().get_first_node_in_group("player")
	var base: float = p.base_damage if p != null else 20.0
	return roundi(base * damage_mult())

func player_level() -> int:
	return 1 + vitality + endurance + strength

## 次のレベルアップに必要な残り火
func level_cost() -> int:
	return 80 + (vitality + endurance + strength) * 45


# ---------- 素材・お金・装備 ----------
## 装備している物の効果を合計する（例：equip("atk")）
func equip(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		var item: Dictionary = EQUIPMENT.get(equipped[slot], {})
		total += float(item.get(key, 0.0))
	return total


func material_count(id: String) -> int:
	return int(materials.get(id, 0))


## 敵を倒したとき：お金と素材を、その場の地面に落とす（拾うのは scripts/world/loot_drop.gd）。
## 穴の上など 地面が無い場所で倒したときは、そのまま手に入る。
func drop_loot(pos: Vector2, drop: String, count: int, money: int) -> void:
	var scene := get_tree().current_scene
	var direct := {}
	var direct_money := 0
	if money > 0 and not LootDrop.spawn(scene, pos, "gold", money):
		direct_money = money
	if drop != "" and count > 0 and MATERIALS.has(drop) and not LootDrop.spawn(scene, pos, drop, count):
		direct[drop] = count
	give_loot(direct, direct_money)


## お金と素材を手に入れる。mats は {素材の名前: 個数}
func give_loot(mats: Dictionary, money: int) -> void:
	var parts := []
	if money > 0:
		money = int(round(money * (1.0 + equip("gold_up"))))
		gold += money
		parts.append("お金＋%d" % money)
	for m in mats:
		if MATERIALS.has(m) and int(mats[m]) > 0:
			materials[m] = material_count(m) + int(mats[m])
			parts.append("%s＋%d" % [MATERIALS[m], mats[m]])
	if not parts.is_empty():
		loot.emit("　".join(parts))


func can_craft(id: String) -> bool:
	var item: Dictionary = EQUIPMENT[id]
	if owned.has(id) or gold < int(item.get("gold", 0)) or souls < int(item.get("souls", 0)):
		return false
	for m in item.get("mats", {}):
		if material_count(m) < int(item["mats"][m]):
			return false
	return true


## 錬成する：お金・残り火・素材をはらって手に入れ、そのまま装備する
func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var item: Dictionary = EQUIPMENT[id]
	gold -= int(item.get("gold", 0))
	souls -= int(item.get("souls", 0))
	for m in item.get("mats", {}):
		materials[m] = material_count(m) - int(item["mats"][m])
	owned.append(id)
	equipped[item["slot"]] = id
	souls_changed.emit()
	stats_changed.emit()
	save_game()
	equipment_changed.emit()
	return true


## 装備する／はずす（持っている物だけ）
func toggle_equip(id: String) -> void:
	if not owned.has(id):
		return
	var slot: String = EQUIPMENT[id]["slot"]
	if equipped.get(slot, "") == id:
		equipped.erase(slot)
	else:
		equipped[slot] = id
	stats_changed.emit()
	save_game()
	equipment_changed.emit()


func has_skill(id: String) -> bool:
	return skills.has(id)


## 技を覚える。はじめて覚えたときだけ画面に知らせる
func learn_skill(id: String, delay := 0.0) -> void:
	if id == "" or skills.has(id) or not SKILLS.has(id):
		return
	skills.append(id)
	save_game()
	# ボスを倒した言葉が消えてから知らせる
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	sfx("bonfire", -4.0, 0.0)
	skill_learned.emit(id)
	banner.emit("技を覚えた：" + SKILLS[id]["name"], SKILLS[id]["how"], Color(0.6, 0.95, 1.0))


func add_souls(amount: int) -> void:
	souls += amount
	souls_changed.emit()


func try_level_up(stat: String) -> bool:
	var cost := level_cost()
	if souls < cost:
		return false
	souls -= cost
	match stat:
		"vitality": vitality += 1
		"endurance": endurance += 1
		"strength": strength += 1
	souls_changed.emit()
	stats_changed.emit()
	save_game()
	return true


# ---------- 進行 ----------
func new_game() -> void:
	vitality = 0; endurance = 0; strength = 0
	souls = 0; flasks_max = 3; flasks = 3
	level_path = FIRST_LEVEL
	checkpoint_id = ""
	arrive_door = ""
	gold = 0; materials = {}; owned = []; equipped = {}
	lit_bonfires = []; defeated_bosses = []; seen_intro = []; skills = []; collected = []
	deaths = 0; play_time = 0.0
	has_drop = false
	open_rest_menu = false


## かがり火で休む：回復して、敵を復活させる（ステージを読み直す）
func rest_at(bonfire_id: String) -> void:
	checkpoint_id = bonfire_id
	arrive_door = ""
	if not lit_bonfires.has(bonfire_id):
		lit_bonfires.append(bonfire_id)
	flasks = flasks_max
	open_rest_menu = true
	save_game()
	reload_level()


## やられたとき：残り火をその場に落として、かがり火からやり直す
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
	souls_changed.emit()
	save_game()


func reload_level() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(level_path)


func go_to_title() -> void:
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


## 音楽を流す。"" を渡すと止める
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if track == "":
		_music.stop()
		return
	var path := "res://assets/audio/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.play()


## ヒットストップ：攻撃が当たった瞬間に、ゲームを一瞬だけ止めて手ごたえを出す
func hitstop(seconds := 0.06) -> void:
	_hitstop_id += 1
	var id := _hitstop_id
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _hitstop_id:
		Engine.time_scale = 1.0


# ---------- セーブ ----------
func save_game() -> void:
	var data := {
		"vitality": vitality, "endurance": endurance, "strength": strength,
		"souls": souls, "flasks_max": flasks_max, "gold": gold, "materials": materials, "owned": owned, "equipped": equipped,
		"smith_return_level": smith_return_level, "smith_return_bonfire": smith_return_bonfire,
		"level_path": level_path, "checkpoint_id": checkpoint_id, "arrive_door": arrive_door,
		"lit_bonfires": lit_bonfires, "defeated_bosses": defeated_bosses,
		"seen_intro": seen_intro, "skills": skills, "collected": collected, "deaths": deaths, "play_time": play_time,
		"has_drop": has_drop, "drop_amount": drop_amount,
		"drop_x": drop_pos.x, "drop_y": drop_pos.y, "drop_level": drop_level,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	vitality = int(data.get("vitality", 0))
	endurance = int(data.get("endurance", 0))
	strength = int(data.get("strength", 0))
	souls = int(data.get("souls", 0))
	flasks_max = int(data.get("flasks_max", 3))
	gold = int(data.get("gold", 0))
	materials = data.get("materials", {})
	owned = data.get("owned", [])
	equipped = data.get("equipped", {})
	smith_return_level = str(data.get("smith_return_level", ""))
	smith_return_bonfire = str(data.get("smith_return_bonfire", ""))
	flasks = flasks_max
	level_path = str(data.get("level_path", FIRST_LEVEL))
	if not ResourceLoader.exists(level_path):
		level_path = FIRST_LEVEL
	checkpoint_id = str(data.get("checkpoint_id", ""))
	arrive_door = str(data.get("arrive_door", ""))
	lit_bonfires = data.get("lit_bonfires", [])
	defeated_bosses = data.get("defeated_bosses", [])
	seen_intro = data.get("seen_intro", [])
	skills = data.get("skills", [])
	collected = data.get("collected", [])
	deaths = int(data.get("deaths", 0))
	play_time = float(data.get("play_time", 0.0))
	has_drop = bool(data.get("has_drop", false))
	drop_amount = int(data.get("drop_amount", 0))
	drop_pos = Vector2(float(data.get("drop_x", 0)), float(data.get("drop_y", 0)))
	drop_level = str(data.get("drop_level", ""))
	open_rest_menu = false
	return true


# ---------------------------------------------------------------- 装備の見た目
var _look_parts: Dictionary = {}     # 主人公の絵の、部分ごとの色（assets/sprites/player_parts.json）


func _lum(c: Array) -> float:
	return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


## いまの装備に合わせた「色の置きかえ表」。[もとの色のならび, 新しい色のならび]（どちらも 0〜1）
func look_colors(equip_set: Dictionary = equipped) -> Array:
	if _look_parts.is_empty():
		var f := FileAccess.open("res://assets/sprites/player_parts.json", FileAccess.READ)
		if f != null:
			_look_parts = JSON.parse_string(f.get_as_text())
	var src := PackedVector3Array()
	var dst := PackedVector3Array()
	for slot in equip_set:
		var look: Dictionary = LOOKS.get(equip_set[slot], {})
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
	var n := mini(src.size(), 32)
	src.resize(32)
	dst.resize(32)
	material.set_shader_parameter("swap_count", n)
	material.set_shader_parameter("src", src)
	material.set_shader_parameter("dst", dst)


# ---------------------------------------------------------------- 装備の形
## 形を重ねる順（あとの物ほど手前）。絵は assets/sprites/hero/（描くプログラムは tools/art/hero_parts.py）
const SHAPE_ORDER := ["accessory", "armor", "shoes", "helmet", "shield", "weapon"]
var _hero_tex: ImageTexture = null
var _hero_key := "?"


## いまの装備の形を重ねた、主人公の絵（全コマが入った1枚）
func hero_texture(equip_set: Dictionary = equipped) -> Texture2D:
	var key := ""
	for slot in SHAPE_ORDER:
		key += str(equip_set.get(slot, "")) + "/"
	if key == _hero_key and _hero_tex != null:
		return _hero_tex
	var base_tex: Texture2D = load("res://assets/sprites/player.png")
	var img: Image = base_tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var rect := Rect2i(Vector2i.ZERO, img.get_size())
	for slot in SHAPE_ORDER:
		var path := "res://assets/sprites/hero/%s.png" % str(equip_set.get(slot, ""))
		if not ResourceLoader.exists(path):
			continue
		var patch: Image = (load(path) as Texture2D).get_image()
		var mask: Image = (load(path.replace(".png", "_m.png")) as Texture2D).get_image()
		patch.convert(Image.FORMAT_RGBA8)
		mask.convert(Image.FORMAT_RGBA8)
		img.blit_rect_mask(patch, mask, rect, Vector2i.ZERO)     # mask のある所だけ、絵を置きかえる
	_hero_tex = ImageTexture.create_from_image(img)
	_hero_key = key
	return _hero_tex
