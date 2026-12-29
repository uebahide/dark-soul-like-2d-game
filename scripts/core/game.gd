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
	# 第2ワールド
	"mermaid_breath": {"name": "人魚の息", "how": "水の中で息が切れず、速く泳げる", "key": "水中で自由"},
	"parry": {"name": "受け流し", "how": "攻撃が当たる直前に W。敵がよろける", "key": "直前にW"},
	# 第3ワールド
	"wall_kick": {"name": "壁けり", "how": "空中で かべにふれて ↑", "key": "かべで↑"},
	"poison_ward": {"name": "毒よけ", "how": "毒の沼でダメージを受けない", "key": "毒が平気"},
	"tree_blessing": {"name": "大樹の加護", "how": "HPが少しずつ回復する", "key": "自動で回復"},
}
## 開発者用の機能（F1＝開発者の部屋へ、F2＝開発パネル）。人に配るときは false にする
const DEV_MODE := true
const DEV_ROOM := "res://scenes/levels/dev_room.tscn"
## 素材。敵を倒すと手に入る（どの敵が何を落とすかは、敵の「Drop」）
const MATERIALS := {
	"bone": "骨片", "fang": "獣の牙", "hide": "獣の皮", "silk": "蜘蛛の糸", "iron": "鉄くず",
	"steel": "鋼の板", "magic": "魔石", "spirit": "霊のしずく", "ember": "火の石", "scale": "竜のうろこ",
	# 第2ワールド：沈んだ海の都
	"shell": "貝がら", "seaweed": "海そう", "crabshell": "かにの甲ら", "jelly": "くらげのしずく", "coral": "さんご",
	"doubloon": "海ぞくの金貨", "pearl": "真珠", "mermaid": "人魚のうろこ", "deeplight": "深海の光", "seaking": "海王の宝珠",
	# 第3ワールド：毒の沼と大樹の森
	"toadskin": "毒ガエルの皮", "venom": "毒のきば", "spore": "きのこの胞子", "thorn": "いばらのとげ", "amber": "こはく",
	"beetle": "かぶと虫の甲ら", "petal": "食人花の花びら", "mist": "霧のしずく", "leaf": "精霊の葉", "heartwood": "大樹の心材",
	# 錬成素材：錬成所の「素材」タブで作る（作り方は下の REFINED）
	"hardbone": "かたい骨材", "leather": "なめし革", "ingot": "鉄ののべ棒", "alloy": "鋼の合金", "crystal": "魔力の結晶", "dragoncore": "竜炎の核",
	"shellpowder": "貝の粉", "seacloth": "海の布", "shellplate": "甲らの板", "coralsteel": "さんご鋼", "goldbar": "金ののべ棒", "moonpearl": "月の真珠", "seaheart": "海王の心",
	"venomleather": "毒の革", "sporemed": "胞子の薬", "thornthread": "いばらの糸", "amberorb": "こはくの玉", "beetlesteel": "甲虫の鋼", "floweroil": "花の精油", "heartstone": "大樹の心臓石",
}
## 素材のレア度（1＝よく手に入る 〜 5＝とてもめずらしい）。持ち物の説明に ★ で出る
const RARITY := {
	"bone": 1, "fang": 1, "hide": 2, "silk": 2, "iron": 2,
	"steel": 3, "magic": 3, "spirit": 4, "ember": 4, "scale": 5,
	"shell": 1, "seaweed": 1, "crabshell": 2, "jelly": 2, "coral": 2, "doubloon": 3, "pearl": 3, "mermaid": 4, "deeplight": 4, "seaking": 5,
	"toadskin": 1, "venom": 1, "spore": 2, "thorn": 2, "amber": 2, "beetle": 3, "petal": 3, "mist": 4, "leaf": 4, "heartwood": 5,
	"hardbone": 2, "leather": 3, "ingot": 3, "alloy": 4, "crystal": 4, "dragoncore": 5,
	"shellpowder": 2, "seacloth": 3, "shellplate": 3, "coralsteel": 3, "goldbar": 4, "moonpearl": 4, "seaheart": 5,
	"venomleather": 3, "sporemed": 3, "thornthread": 3, "amberorb": 4, "beetlesteel": 4, "floweroil": 4, "heartstone": 5,
}
## 錬成素材の作り方。gold＝お金、mats＝材料（ふつうの素材でも、ほかの錬成素材でもいい）。
## 錬成所の「素材」タブにこの順でならぶ。1行足せば、作れる素材が増える（名前は MATERIALS、星は RARITY にも足す）。
## 第2・第3ワールドの錬成素材は、第1ワールドの素材も使う。
const REFINED := {
	"hardbone": {"gold": 60, "mats": {"bone": 6, "fang": 3}},
	"leather": {"gold": 80, "mats": {"hide": 5, "silk": 2}},
	"ingot": {"gold": 100, "mats": {"iron": 6}},
	"alloy": {"gold": 200, "mats": {"steel": 4, "ingot": 1}},
	"crystal": {"gold": 250, "mats": {"magic": 4, "spirit": 2}},
	"dragoncore": {"gold": 500, "mats": {"scale": 2, "ember": 4, "crystal": 1}},
	"shellpowder": {"gold": 120, "mats": {"shell": 6}},
	"seacloth": {"gold": 180, "mats": {"seaweed": 6, "jelly": 2, "leather": 1}},
	"shellplate": {"gold": 200, "mats": {"crabshell": 5, "shellpowder": 1, "hardbone": 1}},
	"coralsteel": {"gold": 260, "mats": {"coral": 5, "ingot": 1}},
	"goldbar": {"gold": 300, "mats": {"doubloon": 5, "ingot": 1}},
	"moonpearl": {"gold": 450, "mats": {"pearl": 3, "deeplight": 2, "crystal": 1}},
	"seaheart": {"gold": 800, "mats": {"seaking": 1, "mermaid": 4, "moonpearl": 1, "alloy": 1}},
	"venomleather": {"gold": 250, "mats": {"toadskin": 5, "venom": 3, "leather": 1}},
	"sporemed": {"gold": 280, "mats": {"spore": 5, "mist": 1}},
	"thornthread": {"gold": 260, "mats": {"thorn": 6, "silk": 3}},
	"amberorb": {"gold": 400, "mats": {"amber": 4, "leaf": 1, "crystal": 1}},
	"beetlesteel": {"gold": 450, "mats": {"beetle": 5, "alloy": 1}},
	"floweroil": {"gold": 420, "mats": {"petal": 4, "sporemed": 1}},
	"heartstone": {"gold": 1200, "mats": {"heartwood": 1, "amberorb": 2, "beetlesteel": 1, "dragoncore": 1}},
}


const SLOTS := {"weapon": "剣", "armor": "防具", "shield": "盾", "helmet": "ヘルメット", "shoes": "シューズ", "accessory": "アクセサリー"}
## 錬成できる装備。gold=お金、souls=残り火、mats=素材。
## 効果：atk=攻撃力＋割合、def=受けるダメージ−割合、hp=最大HP＋、stamina=最大スタミナ＋、
## guard=防御のスタミナ消費−割合、speed=足の速さ＋割合、regen=スタミナ回復＋割合、souls=もらえる残り火＋割合、gold=もらえるお金＋割合
## kind=アイコンの形、tint=色（下の TINTS の名前）、form=主人公に重ねる形の絵（assets/sprites/hero/ のファイル名。無ければ色だけ変わる）、
## plume=かぶとの羽の色（TINTS の名前）、reach=剣のとどく距離（1.0 がふつう。長い剣ほど大きい）
const EQUIPMENT := {
	# ---- 剣
	"bone_sword": {"slot": "weapon", "name": "骨の剣", "desc": "攻撃力＋15％", "kind": "sword", "tint": "bone", "atk": 0.15, "form": "bone_sword", "gold": 100, "mats": {"bone": 8}},
	"fang_dagger": {"slot": "weapon", "name": "牙の短剣", "desc": "攻撃力＋12％、足の速さ＋8％、リーチ−20％", "kind": "dagger", "tint": "fang", "atk": 0.12, "speed": 0.08, "form": "fang_dagger", "reach": 0.8, "gold": 100, "mats": {"fang": 9}},
	"iron_sword": {"slot": "weapon", "name": "鉄の剣", "desc": "攻撃力＋25％、リーチ＋5％", "kind": "sword", "tint": "iron", "atk": 0.25, "form": "iron_sword", "reach": 1.05, "gold": 200, "mats": {"iron": 9}},
	"steel_sword": {"slot": "weapon", "name": "鋼の剣", "desc": "攻撃力＋35％、リーチ＋15％", "kind": "sword", "tint": "steel", "atk": 0.35, "form": "steel_sword", "reach": 1.15, "gold": 600, "mats": {"steel": 8, "fang": 5, "ingot": 1}},
	"silk_rapier": {"slot": "weapon", "name": "蜘蛛糸の細剣", "desc": "攻撃力＋30％、スタミナ回復＋20％、リーチ＋25％", "kind": "rapier", "tint": "silk", "atk": 0.3, "regen": 0.2, "form": "silk_rapier", "reach": 1.25, "gold": 700, "mats": {"silk": 10, "iron": 5, "leather": 1}},
	"magic_sword": {"slot": "weapon", "name": "魔石の剣", "desc": "攻撃力＋45％、スタミナ＋20、リーチ＋10％", "kind": "sword", "tint": "magic", "atk": 0.45, "stamina": 20.0, "form": "magic_sword", "reach": 1.1, "gold": 1300, "mats": {"magic": 12, "steel": 6, "crystal": 2, "ingot": 1}},
	"spirit_blade": {"slot": "weapon", "name": "霊刀", "desc": "攻撃力＋50％、もらえる残り火＋15％、リーチ＋20％", "kind": "rapier", "tint": "spirit", "atk": 0.5, "souls_up": 0.15, "form": "spirit_blade", "reach": 1.2, "gold": 1600, "souls": 900, "mats": {"spirit": 12, "magic": 6, "crystal": 2, "alloy": 1}},
	"knight_sword": {"slot": "weapon", "name": "騎士の大剣", "desc": "攻撃力＋55％、受けるダメージ−5％、リーチ＋30％", "kind": "greatsword", "tint": "steel", "atk": 0.55, "def": 0.05, "form": "knight_sword", "reach": 1.3, "gold": 1700, "mats": {"steel": 18, "hide": 6, "ingot": 2, "leather": 1}},
	"ember_sword": {"slot": "weapon", "name": "火石の大剣", "desc": "攻撃力＋65％、リーチ＋35％", "kind": "greatsword", "tint": "ember", "atk": 0.65, "form": "ember_sword", "reach": 1.35, "gold": 2000, "souls": 1200, "mats": {"ember": 15, "steel": 9, "ingot": 2, "alloy": 1}},
	"dragon_sword": {"slot": "weapon", "name": "竜牙の剣", "desc": "攻撃力＋80％、リーチ＋40％", "kind": "greatsword", "tint": "dragon", "atk": 0.8, "form": "dragon_sword", "reach": 1.4, "gold": 3750, "souls": 3000, "mats": {"scale": 6, "steel": 12, "dragoncore": 1, "alloy": 2}},
	# ---- よろい
	"leather_armor": {"slot": "armor", "name": "革のよろい", "desc": "受けるダメージ−10％", "kind": "armor", "tint": "hide", "def": 0.1, "form": "leather_armor", "gold": 100, "mats": {"hide": 8}},
	"bone_armor": {"slot": "armor", "name": "骨のよろい", "desc": "受けるダメージ−12％、最大HP＋10", "kind": "armor", "tint": "bone", "def": 0.12, "hp": 10.0, "form": "leather_armor", "gold": 150, "mats": {"bone": 15}},
	"silk_robe": {"slot": "armor", "name": "蜘蛛糸の衣", "desc": "受けるダメージ−8％、スタミナ回復＋25％", "kind": "robe", "tint": "silk", "def": 0.08, "regen": 0.25, "form": "robe", "gold": 450, "mats": {"silk": 10, "leather": 1}},
	"iron_armor": {"slot": "armor", "name": "鉄のよろい", "desc": "受けるダメージ−18％", "kind": "armor", "tint": "iron", "def": 0.18, "form": "steel_armor", "gold": 500, "mats": {"iron": 12, "ingot": 1}},
	"steel_armor": {"slot": "armor", "name": "鋼のよろい", "desc": "受けるダメージ−25％", "kind": "armor", "tint": "steel", "def": 0.25, "form": "steel_armor", "gold": 800, "mats": {"steel": 12, "hide": 5, "ingot": 1}},
	"magic_robe": {"slot": "armor", "name": "魔石のローブ", "desc": "受けるダメージ−15％、スタミナ＋30", "kind": "robe", "tint": "magic", "def": 0.15, "stamina": 30.0, "form": "robe", "gold": 1200, "mats": {"magic": 12, "silk": 6, "crystal": 2, "leather": 1}},
	"ember_armor": {"slot": "armor", "name": "火石のよろい", "desc": "受けるダメージ−30％、攻撃力＋8％", "kind": "armor", "tint": "ember", "def": 0.3, "atk": 0.08, "form": "dragon_armor", "gold": 2000, "souls": 1200, "mats": {"ember": 15, "steel": 9, "ingot": 2, "alloy": 1}},
	"dragon_armor": {"slot": "armor", "name": "竜鱗のよろい", "desc": "受けるダメージ−40％", "kind": "armor", "tint": "dragon", "def": 0.4, "form": "dragon_armor", "gold": 3750, "souls": 3000, "mats": {"scale": 6, "steel": 12, "dragoncore": 1, "alloy": 2}},
	# ---- 盾
	"bone_shield": {"slot": "shield", "name": "骨の盾", "desc": "防御のスタミナ消費−25％", "kind": "shield", "tint": "bone", "guard": 0.25, "form": "bone_shield", "gold": 100, "mats": {"bone": 9}},
	"hide_shield": {"slot": "shield", "name": "皮の盾", "desc": "防御のスタミナ消費−20％、スタミナ回復＋10％", "kind": "shield", "tint": "hide", "guard": 0.2, "regen": 0.1, "form": "bone_shield", "gold": 150, "mats": {"hide": 9}},
	"iron_shield": {"slot": "shield", "name": "鉄の盾", "desc": "防御のスタミナ消費−35％", "kind": "shield", "tint": "iron", "guard": 0.35, "form": "iron_shield", "gold": 400, "mats": {"iron": 10, "ingot": 1}},
	"steel_shield": {"slot": "shield", "name": "鋼の大盾", "desc": "防御のスタミナ消費−50％", "kind": "shield", "tint": "steel", "guard": 0.5, "form": "steel_shield", "gold": 700, "mats": {"steel": 12, "ingot": 1}},
	"spirit_shield": {"slot": "shield", "name": "霊の盾", "desc": "防御のスタミナ消費−40％、もらえる残り火＋10％", "kind": "shield", "tint": "spirit", "guard": 0.4, "souls_up": 0.1, "form": "iron_shield", "gold": 1200, "souls": 600, "mats": {"spirit": 9, "iron": 6, "crystal": 2, "ingot": 1}},
	"ember_shield": {"slot": "shield", "name": "火石の盾", "desc": "防御のスタミナ消費−45％、攻撃力＋5％", "kind": "shield", "tint": "ember", "guard": 0.45, "atk": 0.05, "form": "iron_shield", "gold": 1600, "souls": 750, "mats": {"ember": 12, "steel": 6, "ingot": 2, "alloy": 1}},
	"dragon_shield": {"slot": "shield", "name": "竜鱗の大盾", "desc": "防御のスタミナ消費−65％、受けるダメージ−5％", "kind": "shield", "tint": "dragon", "guard": 0.65, "def": 0.05, "form": "steel_shield", "gold": 3250, "souls": 2400, "mats": {"scale": 5, "steel": 9, "dragoncore": 1, "alloy": 2}},
	# ---- かぶと
	"bone_helm": {"slot": "helmet", "name": "骨のかぶと", "desc": "最大HP＋20", "kind": "helm", "tint": "bone", "hp": 20.0, "form": "bone_helm", "gold": 100, "mats": {"bone": 8}},
	"hide_hood": {"slot": "helmet", "name": "皮のずきん", "desc": "最大HP＋15、足の速さ＋5％", "kind": "hood", "tint": "hide", "hp": 15.0, "speed": 0.05, "form": "hide_hood", "gold": 100, "mats": {"hide": 6, "fang": 3}},
	"iron_helm": {"slot": "helmet", "name": "鉄のかぶと", "desc": "最大HP＋35", "kind": "helm", "tint": "iron", "hp": 35.0, "form": "iron_helm", "gold": 400, "mats": {"iron": 9, "ingot": 1}},
	"steel_helm": {"slot": "helmet", "name": "鋼のかぶと", "desc": "最大HP＋50", "kind": "helm", "tint": "steel", "hp": 50.0, "form": "steel_helm", "plume": "steel", "gold": 650, "mats": {"steel": 10, "ingot": 1}},
	"magic_crown": {"slot": "helmet", "name": "魔石のかんむり", "desc": "最大HP＋40、スタミナ＋30", "kind": "crown", "tint": "gold", "hp": 40.0, "stamina": 30.0, "form": "magic_crown", "plume": "magic", "gold": 1400, "souls": 750, "mats": {"magic": 12, "iron": 6, "crystal": 2, "ingot": 1}},
	"spirit_mask": {"slot": "helmet", "name": "霊の仮面", "desc": "最大HP＋30、もらえる残り火＋15％", "kind": "mask", "tint": "spirit", "hp": 30.0, "souls_up": 0.15, "plume": "spirit", "form": "spirit_mask", "gold": 1300, "souls": 750, "mats": {"spirit": 11, "crystal": 2, "alloy": 1}},
	"dragon_helm": {"slot": "helmet", "name": "竜のかぶと", "desc": "最大HP＋80、受けるダメージ−5％", "kind": "helm", "tint": "dragon", "hp": 80.0, "def": 0.05, "form": "dragon_helm", "plume": "ember", "gold": 3250, "souls": 2400, "mats": {"scale": 5, "steel": 9, "dragoncore": 1, "alloy": 2}},
	# ---- くつ
	"hide_shoes": {"slot": "shoes", "name": "皮のくつ", "desc": "足の速さ＋6％", "kind": "shoes", "tint": "hide", "speed": 0.06, "gold": 100, "mats": {"hide": 6}},
	"wolf_shoes": {"slot": "shoes", "name": "狼皮のくつ", "desc": "足の速さ＋10％", "kind": "shoes", "tint": "wolf", "speed": 0.1, "gold": 150, "mats": {"fang": 9, "hide": 5}},
	"silk_shoes": {"slot": "shoes", "name": "蜘蛛糸のくつ", "desc": "足の速さ＋12％、スタミナ回復＋10％", "kind": "shoes", "tint": "silk", "speed": 0.12, "regen": 0.1, "gold": 500, "mats": {"silk": 8, "leather": 1}},
	"iron_boots": {"slot": "shoes", "name": "鉄のブーツ", "desc": "受けるダメージ−6％、最大HP＋15", "kind": "boots", "tint": "iron", "def": 0.06, "hp": 15.0, "gold": 450, "mats": {"iron": 10, "ingot": 1}},
	"wind_shoes": {"slot": "shoes", "name": "疾風のくつ", "desc": "足の速さ＋20％、スタミナ回復＋20％", "kind": "shoes", "tint": "wind", "speed": 0.2, "regen": 0.2, "gold": 1200, "souls": 900, "mats": {"magic": 6, "silk": 9, "crystal": 2, "leather": 1}},
	"ember_boots": {"slot": "shoes", "name": "火石のブーツ", "desc": "足の速さ＋10％、攻撃力＋5％", "kind": "boots", "tint": "ember", "speed": 0.1, "atk": 0.05, "gold": 1400, "souls": 600, "mats": {"ember": 9, "hide": 6, "ingot": 2, "leather": 1}},
	"dragon_boots": {"slot": "shoes", "name": "竜鱗のブーツ", "desc": "足の速さ＋15％、受けるダメージ−8％", "kind": "boots", "tint": "dragon", "speed": 0.15, "def": 0.08, "gold": 3000, "souls": 2000, "mats": {"scale": 4, "steel": 6, "dragoncore": 1, "crystal": 2}},
	# ---- アクセサリー
	"fang_necklace": {"slot": "accessory", "name": "牙の首かざり", "desc": "攻撃力＋8％", "kind": "necklace", "tint": "fang", "atk": 0.08, "gold": 100, "mats": {"fang": 12}},
	"bone_charm": {"slot": "accessory", "name": "骨のお守り", "desc": "最大HP＋25", "kind": "charm", "tint": "bone", "hp": 25.0, "gold": 100, "mats": {"bone": 12}},
	"iron_bracelet": {"slot": "accessory", "name": "鉄のうでわ", "desc": "防御のスタミナ消費−20％、受けるダメージ−5％", "kind": "bracelet", "tint": "iron", "guard": 0.2, "def": 0.05, "gold": 400, "mats": {"iron": 10, "ingot": 1}},
	"ash_cape": {"slot": "accessory", "name": "灰のマント", "desc": "スタミナ回復＋35％", "kind": "cape", "tint": "ash", "regen": 0.35, "form": "ash_cape", "gold": 450, "mats": {"hide": 5, "magic": 4, "leather": 1}},
	"silk_cape": {"slot": "accessory", "name": "蜘蛛糸のマント", "desc": "足の速さ＋8％、スタミナ回復＋15％", "kind": "cape", "tint": "silk", "speed": 0.08, "regen": 0.15, "form": "ash_cape", "gold": 500, "mats": {"silk": 10, "leather": 1}},
	"gold_ring": {"slot": "accessory", "name": "金運の指輪", "desc": "もらえるお金＋50％", "kind": "ring", "tint": "gold", "gold_up": 0.5, "gold": 450, "mats": {"bone": 8, "iron": 5, "hardbone": 1}},
	"magic_amulet": {"slot": "accessory", "name": "魔石の首かざり", "desc": "最大HP＋20、スタミナ＋20", "kind": "necklace", "tint": "magic", "hp": 20.0, "stamina": 20.0, "gold": 700, "mats": {"magic": 8, "crystal": 1}},
	"ember_ring": {"slot": "accessory", "name": "残り火の指輪", "desc": "もらえる残り火＋25％", "kind": "ring", "tint": "ember", "souls_up": 0.25, "gold": 600, "souls": 400, "mats": {"ember": 5, "magic": 4, "ingot": 1}},
	"spirit_ring": {"slot": "accessory", "name": "霊の指輪", "desc": "スタミナ＋40", "kind": "ring", "tint": "spirit", "stamina": 40.0, "gold": 750, "souls": 300, "mats": {"spirit": 8, "crystal": 1}},
	"dragon_charm": {"slot": "accessory", "name": "竜の護符", "desc": "攻撃力＋15％、受けるダメージ−10％", "kind": "charm", "tint": "dragon", "atk": 0.15, "def": 0.1, "gold": 2500, "souls": 2400, "mats": {"scale": 2, "magic": 6, "dragoncore": 1, "crystal": 2}},
	# ==== 第2ワールド（沈んだ海の都）の素材で作る装備
	"pirate_cutlass": {"slot": "weapon", "name": "海ぞくの曲刀", "desc": "攻撃力＋90％、もらえるお金＋20％、リーチ＋15％", "kind": "sword", "tint": "gold", "atk": 0.9, "gold_up": 0.2, "form": "steel_sword", "reach": 1.15, "gold": 2250, "mats": {"doubloon": 10, "shell": 8, "goldbar": 1, "steel": 6}},
	"coral_sword": {"slot": "weapon", "name": "さんごの剣", "desc": "攻撃力＋100％、魔法の力＋15％、リーチ＋10％", "kind": "sword", "tint": "coral", "atk": 1.0, "magic": 0.15, "form": "magic_sword", "reach": 1.1, "gold": 3400, "mats": {"coral": 12, "jelly": 8, "coralsteel": 2, "seacloth": 1, "alloy": 2}},
	"sea_trident": {"slot": "weapon", "name": "海王の槍", "desc": "攻撃力＋120％、リーチ＋55％", "kind": "rapier", "tint": "sea", "atk": 1.2, "form": "trident", "reach": 1.55, "gold": 6000, "souls": 3000, "mats": {"mermaid": 9, "seaheart": 1, "coralsteel": 2, "alloy": 2}},
	"crab_armor": {"slot": "armor", "name": "かに甲らのよろい", "desc": "受けるダメージ−45％", "kind": "armor", "tint": "coral", "def": 0.45, "form": "steel_armor", "gold": 3200, "mats": {"crabshell": 15, "shell": 9, "shellplate": 2, "shellpowder": 1, "leather": 2}},
	"mermaid_robe": {"slot": "armor", "name": "人魚の衣", "desc": "受けるダメージ−30％、最大MP＋30、MP回復＋30％", "kind": "robe", "tint": "sea", "def": 0.3, "mp": 30.0, "mregen": 0.3, "form": "robe", "gold": 3600, "mats": {"mermaid": 9, "seaweed": 12, "seacloth": 2, "coralsteel": 1, "leather": 2}},
	"shell_shield": {"slot": "shield", "name": "大貝の盾", "desc": "防御のスタミナ消費−70％", "kind": "shield", "tint": "pearl", "guard": 0.7, "form": "steel_shield", "gold": 2100, "mats": {"shell": 15, "crabshell": 5, "shellpowder": 1, "iron": 6}},
	"pearl_crown": {"slot": "helmet", "name": "真珠のかんむり", "desc": "最大HP＋70、最大MP＋20", "kind": "crown", "tint": "pearl", "hp": 70.0, "mp": 20.0, "form": "magic_crown", "gold": 2250, "mats": {"pearl": 8, "doubloon": 5, "moonpearl": 1, "iron": 6}},
	"deep_helm": {"slot": "helmet", "name": "深海のかぶと", "desc": "最大HP＋100、水の中で息が長く続く", "kind": "helm", "tint": "deep", "hp": 100.0, "breath": 8.0, "form": "iron_helm", "gold": 3800, "mats": {"deeplight": 8, "crabshell": 9, "moonpearl": 2, "shellplate": 1, "hardbone": 2}},
	"seaweed_shoes": {"slot": "shoes", "name": "海そうのくつ", "desc": "足の速さ＋18％、泳ぎが速くなる", "kind": "shoes", "tint": "sea", "speed": 0.18, "swim": 0.35, "gold": 1800, "mats": {"seaweed": 12, "jelly": 5, "seacloth": 1, "silk": 6}},
	"jelly_charm": {"slot": "accessory", "name": "くらげのお守り", "desc": "MP回復＋60％", "kind": "charm", "tint": "deep", "mregen": 0.6, "gold": 1650, "mats": {"jelly": 10, "seaweed": 5, "seacloth": 1, "magic": 6}},
	"pearl_ring": {"slot": "accessory", "name": "真珠の指輪", "desc": "最大MP＋40", "kind": "ring", "tint": "pearl", "mp": 40.0, "gold": 2250, "mats": {"pearl": 6, "deeplight": 3, "moonpearl": 1, "magic": 6}},
	"seaking_amulet": {"slot": "accessory", "name": "海王の首かざり", "desc": "攻撃力＋20％、魔法の力＋30％", "kind": "necklace", "tint": "sea", "atk": 0.2, "magic": 0.3, "gold": 6000, "souls": 3000, "mats": {"mermaid": 6, "seaheart": 1, "moonpearl": 2, "crystal": 2}},
	"shell_dagger": {"slot": "weapon", "name": "貝の短剣", "desc": "攻撃力＋85％、足の速さ＋12％、リーチ−15％", "kind": "dagger", "tint": "pearl", "atk": 0.85, "speed": 0.12, "reach": 0.85, "form": "fang_dagger", "gold": 1950, "mats": {"shell": 12, "crabshell": 5, "shellpowder": 1, "steel": 6}},
	"pearl_rapier": {"slot": "weapon", "name": "真珠の細剣", "desc": "攻撃力＋95％、スタミナ回復＋25％、リーチ＋30％", "kind": "rapier", "tint": "pearl", "atk": 0.95, "regen": 0.25, "reach": 1.3, "form": "silk_rapier", "gold": 3800, "mats": {"pearl": 9, "jelly": 9, "moonpearl": 2, "seacloth": 1, "alloy": 2}},
	"anchor_blade": {"slot": "weapon", "name": "いかりの大剣", "desc": "攻撃力＋115％、リーチ＋45％、足の速さ−5％", "kind": "greatsword", "tint": "deep", "atk": 1.15, "speed": -0.05, "reach": 1.45, "form": "knight_sword", "gold": 4000, "mats": {"crabshell": 12, "doubloon": 9, "shellplate": 2, "goldbar": 1, "alloy": 2}},
	"abyss_blade": {"slot": "weapon", "name": "深海の剣", "desc": "攻撃力＋110％、魔法の力＋25％、リーチ＋20％", "kind": "sword", "tint": "deep", "atk": 1.1, "magic": 0.25, "reach": 1.2, "form": "spirit_blade", "gold": 4400, "mats": {"deeplight": 9, "mermaid": 6, "moonpearl": 2, "seacloth": 1, "alloy": 2}},
	"pirate_coat": {"slot": "armor", "name": "海ぞくの上着", "desc": "受けるダメージ−35％、もらえるお金＋25％", "kind": "armor", "tint": "gold", "def": 0.35, "gold_up": 0.25, "form": "leather_armor", "gold": 2250, "mats": {"doubloon": 10, "seaweed": 8, "goldbar": 1, "hide": 6}},
	"mermaid_mail": {"slot": "armor", "name": "人魚のよろい", "desc": "受けるダメージ−50％、泳ぎが速くなる", "kind": "armor", "tint": "sea", "def": 0.5, "swim": 0.2, "form": "dragon_armor", "gold": 4400, "mats": {"mermaid": 12, "crabshell": 9, "seacloth": 2, "shellplate": 1, "leather": 2}},
	"crab_shield": {"slot": "shield", "name": "かに甲らの盾", "desc": "防御のスタミナ消費−60％、受けるダメージ−5％", "kind": "shield", "tint": "coral", "guard": 0.6, "def": 0.05, "form": "iron_shield", "gold": 1950, "mats": {"crabshell": 10, "shell": 6, "shellplate": 1, "iron": 6}},
	"deep_shield": {"slot": "shield", "name": "深海の盾", "desc": "防御のスタミナ消費−75％、最大MP＋20", "kind": "shield", "tint": "deep", "guard": 0.75, "mp": 20.0, "form": "steel_shield", "gold": 4000, "mats": {"deeplight": 6, "coral": 12, "moonpearl": 2, "coralsteel": 1, "ingot": 2}},
	"pirate_hat": {"slot": "helmet", "name": "海ぞくの帽子", "desc": "最大HP＋60、もらえるお金＋20％", "kind": "hood", "tint": "gold", "hp": 60.0, "gold_up": 0.2, "form": "hide_hood", "gold": 1950, "mats": {"doubloon": 8, "seaweed": 6, "goldbar": 1, "iron": 6}},
	"wave_boots": {"slot": "shoes", "name": "波のブーツ", "desc": "足の速さ＋15％、スタミナ回復＋20％", "kind": "boots", "tint": "sea", "speed": 0.15, "regen": 0.2, "gold": 2250, "mats": {"jelly": 10, "shell": 8, "seacloth": 1, "silk": 6}},
	"deep_boots": {"slot": "shoes", "name": "深海のくつ", "desc": "足の速さ＋12％、泳ぎがとても速い、息が少し長く続く", "kind": "shoes", "tint": "deep", "speed": 0.12, "swim": 0.5, "breath": 4.0, "gold": 3400, "mats": {"deeplight": 6, "seaweed": 12, "moonpearl": 2, "seacloth": 1, "leather": 2}},
	"doubloon_necklace": {"slot": "accessory", "name": "金貨の首かざり", "desc": "もらえるお金＋50％", "kind": "necklace", "tint": "gold", "gold_up": 0.5, "gold": 1950, "mats": {"doubloon": 12, "goldbar": 1, "magic": 6}},
	"deeplight_ring": {"slot": "accessory", "name": "深海の光の指輪", "desc": "魔法の力＋20％、MP回復＋30％", "kind": "ring", "tint": "deep", "magic": 0.2, "mregen": 0.3, "gold": 3800, "mats": {"deeplight": 8, "pearl": 5, "moonpearl": 3, "crystal": 2}},
	# ==== 第3ワールド（毒の沼と大樹の森）の素材で作る装備
	"venom_dagger": {"slot": "weapon", "name": "毒牙の短剣", "desc": "攻撃力＋110％、足の速さ＋10％、リーチ−15％", "kind": "dagger", "tint": "toad", "atk": 1.1, "speed": 0.1, "form": "fang_dagger", "reach": 0.85, "gold": 3600, "mats": {"venom": 12, "toadskin": 6, "venomleather": 1, "steel": 8}},
	"thorn_rapier": {"slot": "weapon", "name": "いばらの細剣", "desc": "攻撃力＋130％、スタミナ回復＋20％、リーチ＋30％", "kind": "rapier", "tint": "thorn", "atk": 1.3, "regen": 0.2, "form": "silk_rapier", "reach": 1.3, "gold": 5600, "mats": {"thorn": 15, "amber": 6, "thornthread": 2, "amberorb": 1, "alloy": 3}},
	"heartwood_sword": {"slot": "weapon", "name": "大樹の大剣", "desc": "攻撃力＋170％、リーチ＋50％", "kind": "greatsword", "tint": "heart", "atk": 1.7, "form": "heart_sword", "reach": 1.5, "gold": 10000, "souls": 6000, "mats": {"beetle": 12, "heartstone": 1, "beetlesteel": 2, "alloy": 3}},
	"toad_armor": {"slot": "armor", "name": "毒ガエルのよろい", "desc": "受けるダメージ−42％、毒の沼のダメージ半分", "kind": "armor", "tint": "toad", "def": 0.42, "poison": 0.5, "form": "leather_armor", "gold": 3300, "mats": {"toadskin": 15, "venom": 5, "venomleather": 1, "hide": 8}},
	"beetle_armor": {"slot": "armor", "name": "甲虫のよろい", "desc": "受けるダメージ−55％", "kind": "armor", "tint": "thorn", "def": 0.55, "form": "dragon_armor", "gold": 6000, "mats": {"beetle": 15, "amber": 6, "beetlesteel": 2, "amberorb": 1, "leather": 3}},
	"leaf_robe": {"slot": "armor", "name": "精霊の葉の衣", "desc": "受けるダメージ−35％、最大MP＋40、魔法の力＋20％", "kind": "robe", "tint": "leaf", "def": 0.35, "mp": 40.0, "magic": 0.2, "form": "robe", "gold": 6000, "mats": {"leaf": 9, "petal": 9, "amberorb": 2, "floweroil": 1, "leather": 3}},
	"beetle_shield": {"slot": "shield", "name": "甲虫の大盾", "desc": "防御のスタミナ消費−80％、受けるダメージ−5％", "kind": "shield", "tint": "thorn", "guard": 0.8, "def": 0.05, "form": "steel_shield", "gold": 3900, "mats": {"beetle": 10, "thorn": 8, "beetlesteel": 1, "iron": 8}},
	"spore_hood": {"slot": "helmet", "name": "きのこのずきん", "desc": "最大HP＋90、MP回復＋30％", "kind": "hood", "tint": "petal", "hp": 90.0, "mregen": 0.3, "form": "hide_hood", "gold": 3300, "mats": {"spore": 12, "petal": 4, "sporemed": 1, "iron": 8}},
	"amber_crown": {"slot": "helmet", "name": "こはくのかんむり", "desc": "最大HP＋120、もらえる残り火＋20％", "kind": "crown", "tint": "amber", "hp": 120.0, "souls_up": 0.2, "form": "magic_crown", "gold": 6000, "mats": {"amber": 12, "leaf": 5, "amberorb": 2, "beetlesteel": 1, "hardbone": 3}},
	"mist_shoes": {"slot": "shoes", "name": "霧のくつ", "desc": "足の速さ＋25％、スタミナ回復＋25％", "kind": "shoes", "tint": "mist", "speed": 0.25, "regen": 0.25, "gold": 3900, "mats": {"mist": 8, "toadskin": 6, "sporemed": 1, "silk": 8}},
	"petal_cape": {"slot": "accessory", "name": "花びらのマント", "desc": "スタミナ回復＋45％、魔法の力＋15％", "kind": "cape", "tint": "petal", "regen": 0.45, "magic": 0.15, "form": "ash_cape", "gold": 3600, "mats": {"petal": 10, "spore": 5, "floweroil": 1, "magic": 8}},
	"amber_ring": {"slot": "accessory", "name": "こはくの指輪", "desc": "もらえるお金＋40％、残り火＋20％", "kind": "ring", "tint": "amber", "gold_up": 0.4, "souls_up": 0.2, "gold": 3000, "mats": {"amber": 12, "amberorb": 1, "magic": 8}},
	"heart_charm": {"slot": "accessory", "name": "大樹の護符", "desc": "攻撃力＋25％、受けるダメージ−15％、最大HP＋40", "kind": "charm", "tint": "heart", "atk": 0.25, "def": 0.15, "hp": 40.0, "gold": 10000, "souls": 6000, "mats": {"leaf": 8, "heartstone": 1, "amberorb": 2, "crystal": 3}},
	"mist_dagger": {"slot": "weapon", "name": "霧の短剣", "desc": "攻撃力＋120％、足の速さ＋15％、リーチ−15％", "kind": "dagger", "tint": "mist", "atk": 1.2, "speed": 0.15, "reach": 0.85, "form": "fang_dagger", "gold": 3900, "mats": {"mist": 6, "venom": 10, "sporemed": 1, "steel": 8}},
	"petal_rapier": {"slot": "weapon", "name": "花びらの細剣", "desc": "攻撃力＋125％、魔法の力＋20％、リーチ＋35％", "kind": "rapier", "tint": "petal", "atk": 1.25, "magic": 0.2, "reach": 1.35, "form": "silk_rapier", "gold": 5600, "mats": {"petal": 12, "leaf": 5, "floweroil": 2, "amberorb": 1, "alloy": 3}},
	"amber_sword": {"slot": "weapon", "name": "こはくの剣", "desc": "攻撃力＋135％、もらえる残り火＋15％、リーチ＋15％", "kind": "sword", "tint": "amber", "atk": 1.35, "souls_up": 0.15, "reach": 1.15, "form": "ember_sword", "gold": 5800, "mats": {"amber": 15, "thorn": 8, "amberorb": 2, "thornthread": 1, "alloy": 3}},
	"beetle_greatsword": {"slot": "weapon", "name": "甲虫の大剣", "desc": "攻撃力＋150％、リーチ＋45％", "kind": "greatsword", "tint": "thorn", "atk": 1.5, "reach": 1.45, "form": "knight_sword", "gold": 6800, "mats": {"beetle": 15, "thorn": 9, "beetlesteel": 2, "thornthread": 1, "alloy": 3}},
	"thorn_armor": {"slot": "armor", "name": "いばらのよろい", "desc": "受けるダメージ−48％、攻撃力＋10％", "kind": "armor", "tint": "thorn", "def": 0.48, "atk": 0.1, "form": "steel_armor", "gold": 5400, "mats": {"thorn": 18, "beetle": 6, "thornthread": 2, "beetlesteel": 1, "leather": 3}},
	"mist_robe": {"slot": "armor", "name": "霧のローブ", "desc": "受けるダメージ−30％、MP回復＋50％、足の速さ＋8％", "kind": "robe", "tint": "mist", "def": 0.3, "mregen": 0.5, "speed": 0.08, "form": "robe", "gold": 5600, "mats": {"mist": 9, "spore": 12, "sporemed": 2, "beetlesteel": 1, "leather": 3}},
	"amber_shield": {"slot": "shield", "name": "こはくの盾", "desc": "防御のスタミナ消費−70％、最大HP＋40", "kind": "shield", "tint": "amber", "guard": 0.7, "hp": 40.0, "form": "iron_shield", "gold": 3600, "mats": {"amber": 10, "toadskin": 6, "amberorb": 1, "iron": 8}},
	"heartwood_shield": {"slot": "shield", "name": "大樹の盾", "desc": "防御のスタミナ消費−90％、受けるダメージ−10％", "kind": "shield", "tint": "heart", "guard": 0.9, "def": 0.1, "form": "steel_shield", "gold": 9500, "souls": 5000, "mats": {"beetle": 9, "heartstone": 1, "beetlesteel": 2, "alloy": 3}},
	"beetle_helm": {"slot": "helmet", "name": "甲虫のかぶと", "desc": "最大HP＋140、受けるダメージ−5％", "kind": "helm", "tint": "thorn", "hp": 140.0, "def": 0.05, "form": "steel_helm", "gold": 6000, "mats": {"beetle": 12, "venom": 6, "beetlesteel": 2, "venomleather": 1, "hardbone": 3}},
	"toad_boots": {"slot": "shoes", "name": "毒ガエルのブーツ", "desc": "足の速さ＋20％、毒の沼のダメージ半分", "kind": "boots", "tint": "toad", "speed": 0.2, "poison": 0.5, "gold": 3450, "mats": {"toadskin": 12, "spore": 5, "venomleather": 1, "silk": 8}},
	"leaf_shoes": {"slot": "shoes", "name": "精霊の葉のくつ", "desc": "足の速さ＋22％、MP回復＋30％", "kind": "shoes", "tint": "leaf", "speed": 0.22, "mregen": 0.3, "gold": 5400, "mats": {"leaf": 8, "thorn": 9, "amberorb": 2, "thornthread": 1, "leather": 3}},
	"venom_necklace": {"slot": "accessory", "name": "毒きばの首かざり", "desc": "攻撃力＋22％", "kind": "necklace", "tint": "toad", "atk": 0.22, "gold": 3450, "mats": {"venom": 12, "toadskin": 5, "venomleather": 1, "magic": 8}},
}
## 装備の色。名前ごとに 暗い色・ふつうの色・明るい色（0〜255）。装備の "tint" でこの名前を選ぶ。
const TINTS := {
	"bone": [[130, 120, 96], [206, 198, 170], [246, 240, 216]],
	"fang": [[150, 140, 120], [236, 228, 204], [255, 252, 240]],
	"hide": [[70, 44, 26], [140, 92, 54], [196, 146, 96]],
	"silk": [[120, 110, 140], [206, 198, 226], [250, 246, 255]],
	"iron": [[60, 62, 70], [122, 128, 140], [190, 196, 206]],
	"steel": [[56, 78, 124], [116, 150, 204], [210, 228, 250]],
	"magic": [[70, 30, 120], [150, 90, 220], [214, 180, 255]],
	"spirit": [[40, 110, 110], [120, 220, 200], [220, 255, 245]],
	"ember": [[140, 50, 16], [236, 120, 40], [255, 206, 120]],
	"dragon": [[16, 84, 70], [44, 150, 120], [130, 226, 190]],
	"wolf": [[60, 50, 42], [120, 104, 90], [176, 160, 144]],
	"wind": [[30, 110, 130], [80, 190, 210], [190, 245, 250]],
	"ash": [[50, 50, 58], [110, 108, 120], [170, 168, 180]],
	"gold": [[150, 110, 30], [240, 196, 70], [255, 240, 170]],
	# 第2・第3ワールド
	"coral": [[150, 40, 60], [236, 100, 110], [255, 190, 180]],
	"pearl": [[150, 140, 160], [232, 224, 236], [255, 252, 255]],
	"sea": [[20, 80, 120], [50, 160, 200], [160, 236, 250]],
	"deep": [[24, 28, 80], [60, 70, 170], [150, 190, 255]],
	"toad": [[60, 80, 30], [130, 160, 60], [200, 226, 120]],
	"thorn": [[24, 60, 40], [50, 116, 70], [130, 190, 130]],
	"leaf": [[40, 110, 40], [100, 200, 90], [200, 250, 170]],
	"heart": [[90, 40, 24], [170, 90, 50], [236, 170, 110]],
	"petal": [[130, 30, 100], [220, 80, 170], [255, 180, 230]],
	"amber": [[150, 80, 10], [240, 160, 40], [255, 226, 130]],
	"mist": [[100, 100, 150], [180, 180, 230], [240, 240, 255]],
}
## その装備が、主人公の絵のどの部分の色を変えるか。
## 部分の名前：blade 刃／armor よろい／helm かぶと／plume かぶとの羽／shield 盾／boot くつ／cape マント／cloth 服／trim 金のかざり
const SLOT_PART := {"weapon": "blade", "armor": "armor", "shield": "shield", "helmet": "helm", "shoes": "boot"}
const KIND_PART := {"cape": "cape", "ring": "trim", "bracelet": "trim", "necklace": "cloth", "charm": "cloth"}
## どの敵が、どの素材を落とすか（敵のシーンのファイル名）。ここに無い敵は骨片、ボスは竜のうろこ
const DROPS := {
	"skeleton": "bone", "hand": "bone",
	"wolf": "fang", "bat": "fang", "crow": "fang", "crawler": "fang",
	"orc": "hide", "fishman": "hide", "bloated": "hide",
	"spider": "silk",
	"soldier": "iron", "archer": "iron", "spearman": "iron", "headless": "iron", "jailer": "iron",
	"heavy_knight": "steel", "paladin": "steel", "ice_knight": "steel", "forge_guard": "steel",
	"priest": "magic", "gazer": "magic", "ooze": "magic",
	"ghost": "spirit", "reaper": "spirit",
	"ember_bat": "ember", "smith": "ember",
	"dragon": "scale", "ice_dragon": "scale", "troll": "scale",
	# 第2ワールド
	"w2_crab": "crabshell", "w2_pirate": "doubloon", "w2_jelly": "jelly", "w2_eel": "shell", "w2_fishman": "seaweed", "w2_mermaid": "mermaid",
	"w2_clam": "pearl", "w2_shark": "shell", "w2_deepfish": "deeplight", "w2_knight": "doubloon", "w2_serpent": "mermaid", "w2_golem": "coral", "w2_wisp": "deeplight",
	# 第3ワールド
	"w3_toad": "toadskin", "w3_snake": "venom", "w3_shroom": "spore", "w3_beetle": "beetle", "w3_flower": "petal", "w3_witch": "leaf",
	"w3_wasp": "venom", "w3_thorn": "thorn", "w3_mist": "mist", "w3_treant": "amber", "w3_guard": "beetle", "w3_moth": "spore",
}
## ボスが落とす素材（書いていないボスは 竜のうろこ）
const BOSS_DROPS := {
	"ghost_captain": "doubloon", "great_octopus": "coral", "mermaid_witch": "mermaid", "sea_idol": "pearl", "lantern_fish": "deeplight", "sea_king": "seaking",
	"swamp_toad": "toadskin", "root_worm": "amber", "forest_witch": "leaf", "hollow_knight": "beetle", "spore_queen": "mist", "heart_of_tree": "heartwood",
}
## ---------- サブ武器（G キー）----------
## 宝箱から手に入る。1つだけ装備して G で使う。鍛冶屋で Lv3 まで改造できる。
## cool＝次に使えるまでの秒数、stamina＝使うスタミナ、power＝ダメージ倍率（攻撃力にかける）
## up＝Lv2・Lv3 の説明、cost＝Lv2・Lv3 への改造の値段。動きの中身は scripts/player/player_tools.gd
const SUBWEAPONS := {
	"bow": {"name": "弓", "desc": "矢をまっすぐ飛ばす。遠くの的も撃てる", "cool": 0.45, "stamina": 10.0, "power": 0.7,
		"up": ["矢が2本になる", "火の矢になる（威力アップ）"], "cost": [{"gold": 300, "mats": {"fang": 6, "hide": 4}}, {"gold": 900, "mats": {"ember": 5, "steel": 4}}]},
	"boomerang": {"name": "ブーメラン", "desc": "飛んで戻ってくる。落とし物も持ち帰る", "cool": 0.9, "stamina": 12.0, "power": 0.6,
		"up": ["もっと遠くまで飛ぶ", "威力アップ"], "cost": [{"gold": 300, "mats": {"bone": 8, "silk": 3}}, {"gold": 900, "mats": {"steel": 5, "spirit": 3}}]},
	"whip": {"name": "むち", "desc": "剣よりずっと遠くまで届く", "cool": 0.4, "stamina": 12.0, "power": 0.8,
		"up": ["もっと長くなる", "威力アップ"], "cost": [{"gold": 300, "mats": {"hide": 8}}, {"gold": 900, "mats": {"silk": 6, "scale": 1}}]},
	"gun": {"name": "銃", "desc": "とても強い弾。次に撃てるまでが長い", "cool": 1.3, "stamina": 16.0, "power": 2.2,
		"up": ["早く撃てるようになる", "敵をつらぬく"], "cost": [{"gold": 500, "mats": {"iron": 8, "ember": 3}}, {"gold": 1400, "mats": {"steel": 8, "scale": 2}}]},
	"hookshot": {"name": "フックショット", "desc": "かべに引っかけて一気に移動（ジャンプを押しながらで ななめ上）", "cool": 0.7, "stamina": 14.0, "power": 0.5,
		"up": ["もっと遠くまで届く", "さらに遠くまで届く"], "cost": [{"gold": 400, "mats": {"iron": 8, "silk": 4}}, {"gold": 1200, "mats": {"steel": 6, "spirit": 3}}]},
	"bomb": {"name": "ばくだん", "desc": "投げるとばくはつ。ひびのかべもこわせる", "cool": 1.2, "stamina": 16.0, "power": 2.0,
		"up": ["ばくはつが広くなる", "威力アップ"], "cost": [{"gold": 400, "mats": {"ember": 4, "iron": 5}}, {"gold": 1200, "mats": {"ember": 8, "magic": 4}}]},
	"knife": {"name": "投げナイフ", "desc": "すばやく投げられる小さな刃", "cool": 0.2, "stamina": 6.0, "power": 0.4,
		"up": ["3本いっぺんに投げる", "威力アップ"], "cost": [{"gold": 300, "mats": {"iron": 6, "fang": 4}}, {"gold": 900, "mats": {"steel": 6}}]},
	"torch": {"name": "たいまつ", "desc": "火でなぎはらう。つたを焼き、暗い所を照らす", "cool": 0.45, "stamina": 10.0, "power": 0.7,
		"up": ["火が大きくなる", "威力アップ"], "cost": [{"gold": 300, "mats": {"bone": 6, "ember": 2}}, {"gold": 900, "mats": {"ember": 8}}]},
	"hammer": {"name": "ハンマー", "desc": "重い一撃。盾ごとたたき、岩もくだく", "cool": 1.0, "stamina": 26.0, "power": 2.6,
		"up": ["威力アップ", "しょうげきが広がる"], "cost": [{"gold": 400, "mats": {"iron": 10}}, {"gold": 1200, "mats": {"steel": 10, "scale": 1}}]},
	"mirror": {"name": "鏡の盾", "desc": "かまえている間、飛んでくる弾や魔法をはね返す", "cool": 1.0, "stamina": 14.0, "power": 1.5,
		"up": ["はね返せる時間がのびる", "はね返した弾が強くなる"], "cost": [{"gold": 400, "mats": {"steel": 4, "magic": 4}}, {"gold": 1200, "mats": {"spirit": 5, "scale": 2}}]},
}

## ---------- 魔法（F キー）----------
## 魔法の本（宝箱）で覚える。1つ選んで F で使う。mp＝使うMP、power＝ダメージ倍率
const SPELLS := {
	"light_blade": {"name": "光の刃", "desc": "敵をつらぬく光。光の水晶を光らせる", "mp": 6.0, "power": 0.9},
	"fire_ball": {"name": "火の玉", "desc": "当たるとはじける火の玉", "mp": 12.0, "power": 1.6},
	"ice_spear": {"name": "氷のやり", "desc": "速くて、何体もつらぬく", "mp": 10.0, "power": 1.1},
	"thunder": {"name": "いなずま", "desc": "前にいる敵の頭上に雷を落とす", "mp": 18.0, "power": 2.2},
	"heal": {"name": "いやしの光", "desc": "HPを3わり回復する", "mp": 25.0, "power": 0.0},
	"barrier": {"name": "バリア", "desc": "次に受ける攻撃を1回だけ防ぐ（20秒）", "mp": 20.0, "power": 0.0},
	"wind_blade": {"name": "風の刃", "desc": "大きな風の刃。敵を押しもどす", "mp": 8.0, "power": 0.8},
}
const MAX_MP := 60.0
const MP_REGEN := 2.0      ## 1秒あたりのMP回復

## ---------- ワールド ----------
## stars＝難易度（1〜5）。bosses＝そのワールドのボス（最後の1体を倒すと、次のワールドへの道が開く）
## mark＝そのワールドのステージのファイル名にふくまれる文字（どのワールドにいるかの判定に使う）
const WORLDS := [
	{"name": "暗いお城", "desc": "灰の王たちが眠る、石の城と その土地", "stars": 1, "mark": "/stage", "first": "res://scenes/levels/stage1_forest.tscn",
		"bosses": ["grave_wolf", "ash_king", "drowned_warden", "bell_bishop", "forge_giant", "first_king"]},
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

# ---- 持ち物 ----
var souls := 0          # 敵を倒すと手に入る「残り火」
var flasks_max := 3     # 回復びんの最大数
var flasks := 3
var gold := 0           # お金。敵を倒すと手に入る。錬成に使う
var materials := {}     # 素材の数 {"bone": 3, …}
var owned: Array = []   # 錬成した装備（EQUIPMENT のキー）
var equipped := {}      # 装備中 {"weapon": "bone_sword", …}
var subs := {}              # 持っているサブ武器とレベル {"bow": 1, …}
var sub_equipped := ""      # いま装備しているサブ武器
var spells: Array = []      # 覚えた魔法（SPELLS のキー。光の刃は技として覚える）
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

# ---- 落とした残り火 ----
var has_drop := false
var drop_amount := 0
var drop_pos := Vector2.ZERO
var drop_level := ""

# 再読み込みのあとで、かがり火メニューを開くかどうか
var open_rest_menu := false
var ring_open := false             # えらぶ輪が開いている間 true（主人公は動かない）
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
	if not InputMap.has_action("sub"):       # サブ武器のキー（G）
		InputMap.add_action("sub")
		var g := InputEventKey.new()
		g.physical_keycode = KEY_G
		InputMap.action_add_event("sub", g)
		var gp := InputEventJoypadButton.new()
		gp.button_index = JOY_BUTTON_RIGHT_STICK
		InputMap.action_add_event("sub", gp)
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
## MPの上限（装備の mp で増える）
func max_mp() -> float:
	return MAX_MP + equip("mp")


func equip(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		var item: Dictionary = EQUIPMENT.get(equipped[slot], {})
		total += float(item.get(key, 0.0))
	return total


## 剣のとどく距離の倍率（装備している剣の reach。無ければ 1.0）
func reach() -> float:
	return float(EQUIPMENT.get(equipped.get("weapon", ""), {}).get("reach", 1.0))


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


## 錬成素材（REFINED）を作れるか
func can_refine(id: String) -> bool:
	var r: Dictionary = REFINED.get(id, {})
	if r.is_empty() or gold < int(r.get("gold", 0)):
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
	materials[id] = material_count(id) + 1
	stats_changed.emit()
	save_game()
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


# ---------- ワールド ----------
## そのステージが 何番目のワールドか（0＝第1ワールド）
func world_of(path: String) -> int:
	for i in range(WORLDS.size() - 1, 0, -1):
		if path.contains(WORLDS[i]["mark"]):
			return i
	return 0


func world_unlocked(i: int) -> bool:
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
	if not ResourceLoader.exists(level_path):
		level_path = WORLDS[i]["first"]
	checkpoint_id = str(spot.get("bonfire", ""))
	arrive_door = ""
	open_rest_menu = false
	save_game()
	reload_level()


# ---------- サブ武器と魔法 ----------
func sub_level(id: String) -> int:
	return int(subs.get(id, 0))


## 宝箱から手に入れる
func give_sub(id: String) -> void:
	if not SUBWEAPONS.has(id) or sub_level(id) > 0:
		return
	subs[id] = 1
	if sub_equipped == "":
		sub_equipped = id
	banner.emit("サブ武器「%s」を手に入れた" % SUBWEAPONS[id]["name"], "G で使う。T で切りかえ（長押しで えらぶ輪）", Color(1.0, 0.85, 0.5))
	sfx("skill", -2.0)
	save_game()


## 使える魔法のならび（技「光の刃」を覚えていれば、それも魔法として選べる）
func known_spells() -> Array:
	var out := []
	for id in SPELLS:
		if spells.has(id) or (id == "light_blade" and has_skill("light_blade")):
			out.append(id)
	return out


func current_spell() -> String:
	var known := known_spells()
	if known.has(spell_equipped):
		return spell_equipped
	return "" if known.is_empty() else str(known[0])


func learn_spell(id: String) -> void:
	if not SPELLS.has(id) or spells.has(id):
		return
	spells.append(id)
	spell_equipped = id
	banner.emit("魔法「%s」を覚えた" % SPELLS[id]["name"], "F で使う。R で切りかえ（長押しで えらぶ輪）", Color(0.65, 0.8, 1.0))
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
	world_spots = {}; subs = {}; sub_equipped = ""; spells = []; spell_equipped = ""; mp = max_mp()
	lit_bonfires = []; defeated_bosses = []; seen_intro = []; skills = []; collected = []
	deaths = 0; play_time = 0.0
	has_drop = false
	open_rest_menu = false


## かがり火で休む：回復して、敵を復活させる（ステージを読み直す）
func rest_at(bonfire_id: String) -> void:
	checkpoint_id = bonfire_id
	arrive_door = ""
	if level_path != SMITH_ROOM and level_path != DEV_ROOM:
		world_spots[str(world_of(level_path))] = {"level": level_path, "bonfire": bonfire_id}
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
	ring_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(level_path)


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
		Engine.time_scale = ToolRing.SLOW if ring_open else 1.0


# ---------- セーブ ----------
func save_game() -> void:
	var data := {
		"vitality": vitality, "endurance": endurance, "strength": strength,
		"souls": souls, "flasks_max": flasks_max, "gold": gold, "materials": materials, "owned": owned, "equipped": equipped,
		"world_spots": world_spots, "subs": subs, "sub_equipped": sub_equipped, "spells": spells, "spell_equipped": spell_equipped,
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
	world_spots = data.get("world_spots", {})
	subs = data.get("subs", {})
	sub_equipped = str(data.get("sub_equipped", ""))
	spells = data.get("spells", [])
	spell_equipped = str(data.get("spell_equipped", ""))
	mp = max_mp()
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
		key += str(EQUIPMENT.get(equip_set.get(slot, ""), {}).get("form", "")) + "/"
	if key == _hero_key and _hero_tex != null:
		return _hero_tex
	var base_tex: Texture2D = load("res://assets/sprites/player.png")
	var img: Image = base_tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var rect := Rect2i(Vector2i.ZERO, img.get_size())
	for slot in SHAPE_ORDER:
		var item: Dictionary = EQUIPMENT.get(equip_set.get(slot, ""), {})
		var path := "res://assets/sprites/hero/%s.png" % str(item.get("form", ""))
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
