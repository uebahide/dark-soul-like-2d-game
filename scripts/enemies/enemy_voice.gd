class_name EnemyVoice
extends RefCounted
## 敵の声。assets/audio/voice_種類_場面.wav を鳴らす（ファイルがない声は、鳴らないだけ）。
## 場面：alert＝気づいた、attack＝攻撃の直前、hurt＝よろけた、death＝倒れた。
## うるさくならないように、声と声の間をあけ、遠い敵は小さく、攻撃とよろけの声は ときどきだけ鳴らす。

const CHANCE := {"alert": 0.8, "attack": 0.55, "hurt": 0.6, "death": 1.0}   ## 鳴る確率
const VOLUME := {"alert": -9.0, "attack": -9.0, "hurt": -8.0, "death": -5.0}
const GAP := 0.3             ## 声と声の間（秒）。倒れた声だけは待たない
const HEAR := 280.0          ## この距離より遠い敵の声は聞こえない

## 声の種類 → その声を使う敵（scenes/enemies のファイル名）
const KINDS := {
	"wolf": ["wolf", "boss_grave_wolf", "boss_red_wolf"],
	"skeleton": ["skeleton"],
	"fiend": ["skeleton_fiend", "w2_fiend", "w3_fiend"],
	"spider": ["spider"],
	"undead": ["soldier", "archer", "spearman", "jailer", "smith", "w2_pirate", "w3_guard", "boss_w2_captain"],
	"zombie": ["crawler", "hand", "bloated", "boss_warden"],
	"bird": ["crow", "assassin"],
	"bat": ["bat", "ember_bat"],
	"brute": ["orc", "troll", "w2_orc", "w3_orc", "w2_troll", "w3_troll"],
	"knight": ["heavy_knight", "forge_guard", "ice_knight", "paladin", "headless", "w2_knight", "w2_duelist", "w2_den_boss", "boss_ash_king", "boss_first_king", "boss_w2_king", "boss_w3_knight"],
	"fish": ["fishman", "w2_fishman", "w2_shark", "w2_eel", "w2_deepfish", "w2_serpent", "w3_snake", "w3_toad", "boss_w2_lantern", "boss_w3_toad", "boss_w2_octopus"],
	"witch": ["priest", "w2_mermaid", "w3_witch", "nurse", "w2_nurse", "w3_nurse", "boss_bishop", "boss_w2_witch", "boss_w3_witch"],
	"ghost": ["ghost", "reaper", "w2_wisp", "w3_mist", "gazer", "w3_hunter", "mage", "w2_mage", "w3_mage", "summoner", "w2_summoner", "w3_summoner"],
	"insect": ["centipede", "rock_beetle", "w3_beetle", "w3_moth", "w3_wasp", "w2_crab", "boss_w3_queen", "boss_w3_worm"],
	"plant": ["w3_shroom", "w3_flower", "w3_thorn", "w3_treant", "boss_w3_heart"],
	"dragon": ["dragon", "ice_dragon"],
	"giant": ["boss_giant", "w2_golem", "boss_w2_idol"],
	"slime": ["ooze", "w2_jelly", "w2_clam"],
}

static var _kind_of := {}
static var _last := -1000    # 最後に声が鳴ったコマ


static func kind(e: Enemy) -> String:
	if _kind_of.is_empty():
		for k in KINDS:
			for f in KINDS[k]:
				_kind_of[f] = k
	return _kind_of.get(e.scene_file_path.get_file().get_basename(), "")


static func file(e: Enemy, scene: String) -> String:
	return "voice_%s_%s" % [kind(e), scene]


static func has(e: Enemy, scene: String) -> bool:
	return kind(e) != "" and ResourceLoader.exists("res://assets/audio/%s.wav" % file(e, scene))


## 声を鳴らす。鳴らしたら true。sure＝確率と間をむしして、必ず鳴らす（遠ぼえなど）
static func play(e: Enemy, scene: String, sure := false) -> bool:
	if not has(e, scene):
		return false
	var far := 0.0
	if e.player != null and is_instance_valid(e.player):
		far = e.global_position.distance_to(e.player.global_position)
	if far > HEAR and not sure:
		return false
	var now := Engine.get_physics_frames()
	if not sure and scene != "death" and (now - _last < GAP * 60.0 or randf() > CHANCE.get(scene, 1.0)):
		return false
	_last = now
	# 遠いほど小さく。大きい敵（強敵・ボス）は少し大きな声
	var db: float = VOLUME.get(scene, -8.0) - far / HEAR * 8.0 + (3.0 if e is Boss or e.elite else 0.0)
	Game.sfx(file(e, scene), db, 0.1)
	return true
