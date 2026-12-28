extends Node
## ゲーム全体で共有するデータ（オートロード名：Game）。
## どのシーンからでも Game.souls のように使える。

signal souls_changed
signal stats_changed
signal banner(text: String, sub: String, color: Color)
signal skill_learned(id: String)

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
const TITLE_SCENE := "res://scenes/main.tscn"

# ---- 成長（かがり火で上げる） ----
var vitality := 0   # 生命力：HPが増える
var endurance := 0  # 持久力：スタミナが増える
var strength := 0   # 筋力：攻撃力が増える

# ---- 持ち物 ----
var souls := 0          # 敵を倒すと手に入る「残り火」
var flasks_max := 3     # 回復びんの最大数
var flasks := 3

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
	return 100.0 + vitality * 15.0

func max_stamina() -> float:
	return 100.0 + endurance * 10.0

func damage_mult() -> float:
	return 1.0 + strength * 0.08

func player_level() -> int:
	return 1 + vitality + endurance + strength

## 次のレベルアップに必要な残り火
func level_cost() -> int:
	return 80 + (vitality + endurance + strength) * 45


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
		"souls": souls, "flasks_max": flasks_max,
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
