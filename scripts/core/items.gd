class_name Items
extends RefCounted
## 装備・素材・錬成のデータ。【装備・錬成担当のファイル】
## ゲームの中では Game.EQUIPMENT、Game.MATERIALS のように Game を通して使う（game.gd が名前をつないでいる）。
## 中身：MATERIALS 素材の名前／RARITY レア度／REFINED 錬成素材の作り方／SLOTS 装備する場所／EQUIPMENT 装備／
## 　　　TINTS 装備の色／SLOT_PART・KIND_PART 色を変える部分／DROPS・BOSS_DROPS どの敵が何を落とすか／CARRY 前の場所の素材
## どの装備がどのステージから作れるか：python3 tools/gear_when.py　　アイコンを描き直す：python3 tools/art/icons.py

## 素材。敵を倒すと手に入る（どの敵が何を落とすかは、敵の「Drop」）
const MATERIALS := {
	"bone": "骨片", "fang": "獣の牙", "hide": "獣の皮", "silk": "蜘蛛の糸", "iron": "鉄くず",
	"steel": "鋼の板", "magic": "魔石", "spirit": "霊のしずく", "ember": "火の石", "scale": "竜のうろこ",
	# 第2ワールド：沈んだ海の都
	"shell": "貝がら", "seaweed": "海そう", "crabshell": "かにの甲ら", "jelly": "くらげのしずく", "coral": "さんご",
	"doubloon": "海ぞくの金貨", "pearl": "真珠", "mermaid": "人魚のうろこ", "deeplight": "深海の光", "seaking": "海王の宝珠", "abyssiron": "深海の黒鉄",
	# 第3ワールド：毒の沼と大樹の森
	"toadskin": "毒ガエルの皮", "venom": "毒のきば", "spore": "きのこの胞子", "thorn": "いばらのとげ", "amber": "こはく",
	"beetle": "かぶと虫の甲ら", "petal": "食人花の花びら", "mist": "霧のしずく", "leaf": "精霊の葉", "heartwood": "大樹の心材", "glowstone": "光苔の石",
	# 錬成素材：錬成所の「素材」タブで作る（作り方は下の REFINED）
	"hardbone": "かたい骨材", "leather": "なめし革", "ingot": "鉄ののべ棒", "alloy": "鋼の合金", "crystal": "魔力の結晶", "dragoncore": "竜炎の核",
	"shellpowder": "貝の粉", "seacloth": "海の布", "shellplate": "甲らの板", "coralsteel": "さんご鋼", "goldbar": "金ののべ棒", "moonpearl": "月の真珠", "seaheart": "海王の心",
	"venomleather": "毒の革", "sporemed": "胞子の薬", "thornthread": "いばらの糸", "amberorb": "こはくの玉", "beetlesteel": "甲虫の鋼", "floweroil": "花の精油", "heartstone": "大樹の心臓石",
	"arrow_bone": "骨の矢", "arrow_iron": "鉄の矢", "arrow_silk": "糸の矢",      # 弓のたま。数は素材と同じしくみで数えるが、画面では「消耗品」（下の CONSUMABLES）
}
## 素材のレア度（1＝よく手に入る 〜 5＝とてもめずらしい）。持ち物の説明に ★ で出る
const RARITY := {
	"bone": 1, "fang": 1, "hide": 2, "silk": 2, "iron": 2,
	"steel": 3, "magic": 3, "spirit": 4, "ember": 4, "scale": 5,
	"shell": 1, "seaweed": 1, "crabshell": 2, "jelly": 2, "coral": 2, "doubloon": 3, "pearl": 3, "mermaid": 4, "deeplight": 4, "seaking": 5, "abyssiron": 4,
	"toadskin": 1, "venom": 1, "spore": 2, "thorn": 2, "amber": 2, "beetle": 3, "petal": 3, "mist": 4, "leaf": 4, "heartwood": 5, "glowstone": 4,
	"hardbone": 2, "leather": 3, "ingot": 3, "alloy": 4, "crystal": 4, "dragoncore": 5,
	"shellpowder": 2, "seacloth": 3, "shellplate": 3, "coralsteel": 3, "goldbar": 4, "moonpearl": 4, "seaheart": 5,
	"venomleather": 3, "sporemed": 3, "thornthread": 3, "amberorb": 4, "beetlesteel": 4, "floweroil": 4, "heartstone": 5,
	"arrow_bone": 1, "arrow_iron": 2, "arrow_silk": 2,
}
## 錬成素材の作り方。gold＝お金、mats＝材料（ふつうの素材でも、ほかの錬成素材でもいい）。
## 錬成所の「素材」タブにこの順でならぶ。1行足せば、作れる素材が増える（名前は MATERIALS、星は RARITY にも足す）。
## 第2・第3ワールドの錬成素材は、第1ワールドの素材も使う。
## make＝1回でできる数（書かなければ1つ）
const REFINED := {
	"arrow_bone": {"gold": 20, "mats": {"bone": 2, "fang": 1}, "make": 10},
	"arrow_iron": {"gold": 60, "mats": {"iron": 2}, "make": 10},
	"arrow_silk": {"gold": 40, "mats": {"silk": 2}, "make": 10},
	"hardbone": {"gold": 60, "mats": {"bone": 6, "fang": 3}},
	"leather": {"gold": 80, "mats": {"hide": 5, "silk": 2}},
	"ingot": {"gold": 100, "mats": {"iron": 6}},
	"alloy": {"gold": 200, "mats": {"steel": 4, "ingot": 1}},
	"crystal": {"gold": 250, "mats": {"magic": 4}},
	"dragoncore": {"gold": 500, "mats": {"scale": 1, "ember": 4, "crystal": 1}},
	"shellpowder": {"gold": 120, "mats": {"shell": 6}},
	"seacloth": {"gold": 180, "mats": {"seaweed": 6, "jelly": 2, "leather": 1}},
	"shellplate": {"gold": 200, "mats": {"crabshell": 5, "shellpowder": 1, "hardbone": 1}},
	"coralsteel": {"gold": 260, "mats": {"coral": 5, "ingot": 1}},
	"goldbar": {"gold": 300, "mats": {"doubloon": 5, "ingot": 1}},
	"moonpearl": {"gold": 450, "mats": {"pearl": 4, "crystal": 1}},
	"seaheart": {"gold": 800, "mats": {"seaking": 1, "mermaid": 4, "moonpearl": 1, "alloy": 1}},
	"venomleather": {"gold": 250, "mats": {"toadskin": 5, "venom": 3, "leather": 1}},
	"sporemed": {"gold": 280, "mats": {"spore": 6, "venom": 2}},
	"thornthread": {"gold": 260, "mats": {"thorn": 6, "silk": 3}},
	"amberorb": {"gold": 400, "mats": {"amber": 5, "crystal": 1}},
	"beetlesteel": {"gold": 450, "mats": {"beetle": 5, "alloy": 1}},
	"floweroil": {"gold": 420, "mats": {"petal": 4, "sporemed": 1}},
	"heartstone": {"gold": 1200, "mats": {"heartwood": 1, "amberorb": 2, "beetlesteel": 1, "dragoncore": 1}},
}

## 消耗品（使うとなくなる物）。持ち物と錬成所では「素材」でなく「消耗品」のタブに出す（ユーザーの希望 2027-01-01）。
## 足すときは、MATERIALS・RARITY・（作れるなら）REFINED にも1行足して、ここに名前を足す
const CONSUMABLES := ["arrow_bone", "arrow_iron", "arrow_silk"]
## 矢（ユーザーの希望 2027-01-01：「錬成か、敵を倒したら手に入る」「落とす敵は弓兵と骸骨剣士ぐらい」）
## 種類（ユーザーの希望 2027-01-01：「種類があるように。骨の矢、鉄の矢、とか」）。power＝弓の威力の倍率、slow＝当たった敵をおそくする秒
const ARROWS := {
	"arrow_bone": {"power": 1.0, "desc": "軽くて作りやすい、ふつうの矢"},
	"arrow_iron": {"power": 1.5, "desc": "重い鉄の矢じり。威力が1.5倍"},
	"arrow_silk": {"power": 0.8, "slow": 3.0, "desc": "糸がからんで、敵の足が3秒おそくなる"},
}
const ARROW_MAX := 30           ## 種類ごとに持てる数
const ARROW_START := 10         ## 骨の矢。弓を手に入れたとき（と、前のセーブで弓を持っている人）にもらえる数
## 矢を落とす敵：[確率, 少なくとも, 多くて, 鉄の矢になる確率]。弓を持っている間だけ、いつもの素材とは別に落とす
const ARROW_DROPS := {"archer": [0.9, 3, 5, 0.5], "skeleton": [0.5, 2, 3, 0.0]}

const SLOTS := {"weapon": "剣", "armor": "防具", "shield": "盾", "helmet": "ヘルメット", "shoes": "シューズ", "accessory": "アクセサリー"}
## 錬成できる装備。gold=お金、souls=経験値、mats=素材。
## 効果：atk=攻撃力＋割合、def=受けるダメージ−割合、hp=最大HP＋、stamina=最大スタミナ＋、
## guard=防御のスタミナ消費−割合、speed=足の速さ＋割合、regen=スタミナ回復＋割合、souls=もらえる経験値＋割合、gold=もらえるお金＋割合
## defense=防御力＋点、mind=魔力＋点（かがり火で上げる数字に足す。効き方は game.gd）。盾で守ったとき：guard_mp=MP＋、guard_hp=HP＋、
## thorns=敵に返すダメージ（攻撃力に対する割合）、parry=ぴったり防御の時間＋秒（どれも読むのは player.gd）
## drop_up=敵が落とす素材の数＋割合（game.gd の loot_count）、from=材料になる前の装備（作るとなくなり、新しい物に育つ）
## kind=アイコンの形、tint=色（下の TINTS の名前）、form=主人公に重ねる形の名前（立体の主人公用の絵は assets/sprites/hero3d/r・l/<form>.hpng。作り方は tools/art3d/README.md。前の手描き用は assets/sprites/hero/ のファイル名。無ければ色だけ変わる）、
## plume=かぶとの羽の色（TINTS の名前）、reach=剣のとどく距離（1.0 がふつう。長い剣ほど大きい）
## 値段の決まり（2027-01-02）：森と城の素材だけで作れる装備は、樹（gear_tree.gd）の前の装備に要る物を「全部・同じ数いじょう」ふくめる。
## こうすると、めずらしい落とし物があっても、前の装備より先に「作」が出ることがない。確かめるのは tools/gear_when.py
## 強さの決まり（2027-01-02 ユーザーの選択「武器が主役になる」）：新しい武器で大きく強くなる（骨 ＋40％、鉄 ＋80％、鋼 ＋105％…）。レベル上げは補助（game.gd の STRENGTH_UP）。
## 変えたら tools/power_table.py の GOALS も合わせて、tools/hit_table.py で倒すまでの回数を見る
const EQUIPMENT := {
	# ---- 剣
	"bone_sword": {"slot": "weapon", "name": "骨の剣", "desc": "攻撃力＋40％", "kind": "sword", "tint": "bone", "atk": 0.4, "form": "bone_sword", "gold": 100, "mats": {"bone": 8}},
	"fang_dagger": {"slot": "weapon", "name": "牙の短剣", "desc": "攻撃力＋35％、足の速さ＋8％、リーチ−20％", "kind": "dagger", "tint": "fang", "atk": 0.35, "speed": 0.08, "form": "fang_dagger", "reach": 0.8, "gold": 100, "mats": {"fang": 9, "bone": 8}},
	"iron_sword": {"slot": "weapon", "name": "鉄の剣", "desc": "攻撃力＋80％、リーチ＋5％", "kind": "sword", "tint": "iron", "atk": 0.8, "form": "iron_sword", "reach": 1.05, "gold": 200, "mats": {"iron": 8, "bone": 8}},
	"steel_sword": {"slot": "weapon", "name": "鋼の剣", "desc": "攻撃力＋105％、リーチ＋15％", "kind": "sword", "tint": "steel", "atk": 1.05, "form": "steel_sword", "reach": 1.15, "gold": 600, "mats": {"steel": 8, "iron": 8, "bone": 8, "fang": 5}},
	"silk_rapier": {"slot": "weapon", "name": "蜘蛛糸の細剣", "desc": "攻撃力＋90％、スタミナ回復＋20％、リーチ＋25％", "kind": "rapier", "tint": "silk", "atk": 0.9, "regen": 0.2, "form": "silk_rapier", "reach": 1.25, "gold": 700, "mats": {"silk": 10, "fang": 9, "bone": 8, "steel": 3, "leather": 1}},
	"magic_sword": {"slot": "weapon", "name": "魔石の剣", "desc": "攻撃力＋130％、スタミナ＋20、リーチ＋10％", "kind": "sword", "tint": "magic", "atk": 1.3, "stamina": 20.0, "form": "magic_sword", "reach": 1.1, "gold": 1300, "mats": {"magic": 12, "steel": 6, "iron": 8, "bone": 8, "crystal": 2}},
	"spirit_blade": {"slot": "weapon", "name": "霊刀", "desc": "攻撃力＋140％、もらえる経験値＋15％、リーチ＋20％", "kind": "rapier", "tint": "spirit", "atk": 1.4, "souls_up": 0.15, "form": "spirit_blade", "reach": 1.2, "gold": 1600, "souls": 900, "mats": {"spirit": 12, "magic": 6, "crystal": 2, "alloy": 1}},
	"knight_sword": {"slot": "weapon", "name": "騎士の大剣", "desc": "攻撃力＋155％、受けるダメージ−8％、リーチ＋30％", "kind": "greatsword", "tint": "steel", "atk": 1.55, "def": 0.08, "form": "knight_sword", "reach": 1.3, "gold": 1700, "mats": {"steel": 14, "spirit": 6, "ingot": 2, "leather": 1}},
	"ember_sword": {"slot": "weapon", "name": "火石の大剣", "desc": "攻撃力＋180％、リーチ＋35％", "kind": "greatsword", "tint": "magma", "atk": 1.8, "form": "ember_sword", "reach": 1.35, "gold": 2000, "souls": 1200, "mats": {"ember": 15, "steel": 9, "ingot": 2, "alloy": 1}},
	"dragon_sword": {"slot": "weapon", "name": "竜牙の剣", "desc": "攻撃力＋220％、リーチ＋40％", "kind": "greatsword", "tint": "fang", "atk": 2.2, "form": "dragon_sword", "reach": 1.4, "gold": 3750, "souls": 3000, "mats": {"scale": 4, "steel": 12, "dragoncore": 1, "alloy": 2}},
	# ---- よろい
	"leather_armor": {"slot": "armor", "name": "革のよろい", "desc": "防御力＋1、受けるダメージ−20％", "kind": "armor", "tint": "hide", "defense": 1, "def": 0.2, "form": "leather_armor", "gold": 100, "mats": {"hide": 6}},
	"bone_armor": {"slot": "armor", "name": "骨のよろい", "desc": "防御力＋1、受けるダメージ−22％、最大HP＋20", "kind": "armor", "tint": "bone", "defense": 1, "def": 0.22, "hp": 20.0, "form": "bone_armor", "gold": 150, "mats": {"bone": 12, "hide": 6}},
	"silk_robe": {"slot": "armor", "name": "蜘蛛糸の衣", "desc": "魔力＋2、受けるダメージ−15％、スタミナ回復＋25％", "kind": "robe", "tint": "silk", "mind": 2, "def": 0.15, "regen": 0.25, "form": "silk_robe", "gold": 450, "mats": {"silk": 8, "hide": 6, "leather": 1}},
	"iron_armor": {"slot": "armor", "name": "鉄のよろい", "desc": "防御力＋2、受けるダメージ−32％", "kind": "armor", "tint": "iron", "defense": 2, "def": 0.32, "form": "iron_armor", "gold": 500, "mats": {"iron": 12, "bone": 12, "hide": 6}},
	"steel_armor": {"slot": "armor", "name": "鋼のよろい", "desc": "防御力＋3、受けるダメージ−40％", "kind": "armor", "tint": "steel", "defense": 3, "def": 0.4, "form": "steel_armor", "gold": 800, "mats": {"steel": 12, "iron": 12, "bone": 12, "hide": 6}},
	"magic_robe": {"slot": "armor", "name": "魔石のローブ", "desc": "防御力＋1、魔力＋3、受けるダメージ−28％、スタミナ＋30", "kind": "robe", "tint": "magic", "defense": 1, "mind": 3, "def": 0.28, "stamina": 30.0, "form": "magic_robe", "gold": 1200, "mats": {"magic": 12, "silk": 6, "crystal": 2, "leather": 1}},
	"ember_armor": {"slot": "armor", "name": "火石のよろい", "desc": "防御力＋3、受けるダメージ−45％、攻撃力＋15％", "kind": "armor", "tint": "magma", "defense": 3, "def": 0.45, "atk": 0.15, "form": "ember_armor", "gold": 2000, "souls": 1200, "mats": {"ember": 15, "steel": 9, "ingot": 2, "alloy": 1}},
	"dragon_armor": {"slot": "armor", "name": "竜鱗のよろい", "desc": "防御力＋4、受けるダメージ−54％", "kind": "armor", "tint": "dragon", "defense": 4, "def": 0.54, "form": "dragon_armor", "gold": 3750, "souls": 3000, "mats": {"scale": 3, "steel": 12, "dragoncore": 1, "alloy": 2}},
	# ---- 盾
	"bone_shield": {"slot": "shield", "name": "骨の盾", "desc": "防御力＋1、守るスタミナ−25％、守ると15％反撃", "kind": "shield", "tint": "bone", "defense": 1, "thorns": 0.15, "guard": 0.25, "form": "bone_shield", "gold": 100, "mats": {"bone": 9}},
	"hide_shield": {"slot": "shield", "name": "皮の盾", "desc": "防御力＋1、守るスタミナ−20％、スタミナ回復＋10％、ぴったり防御しやすい", "kind": "shield", "tint": "hide", "defense": 1, "parry": 0.04, "guard": 0.2, "regen": 0.1, "form": "hide_shield", "gold": 150, "mats": {"hide": 7, "bone": 9}},
	"iron_shield": {"slot": "shield", "name": "鉄の盾", "desc": "防御力＋2、守るスタミナ−35％", "kind": "shield", "tint": "iron", "defense": 2, "guard": 0.35, "form": "iron_shield", "gold": 400, "mats": {"iron": 10, "bone": 9}},
	"steel_shield": {"slot": "shield", "name": "鋼の大盾", "desc": "防御力＋3、守るスタミナ−50％", "kind": "shield", "tint": "steel", "defense": 3, "guard": 0.5, "form": "steel_shield", "gold": 700, "mats": {"steel": 12, "iron": 10, "bone": 9}},
	"spirit_shield": {"slot": "shield", "name": "霊の盾", "desc": "防御力＋1、魔力＋1、守るスタミナ−40％、もらえる経験値＋10％、守るとMP＋4", "kind": "shield", "tint": "spirit", "defense": 1, "mind": 1, "guard_mp": 4, "guard": 0.4, "souls_up": 0.1, "form": "spirit_shield", "gold": 1200, "souls": 600, "mats": {"spirit": 9, "iron": 6, "crystal": 2, "ingot": 1}},
	"ember_shield": {"slot": "shield", "name": "火石の盾", "desc": "防御力＋2、守るスタミナ−45％、攻撃力＋10％、守ると40％反撃", "kind": "shield", "tint": "magma", "defense": 2, "thorns": 0.4, "guard": 0.45, "atk": 0.1, "form": "ember_shield", "gold": 1600, "souls": 750, "mats": {"ember": 12, "steel": 6, "ingot": 2, "alloy": 1}},
	"dragon_shield": {"slot": "shield", "name": "竜鱗の大盾", "desc": "防御力＋4、守るスタミナ−65％、受けるダメージ−8％、守ると25％反撃", "kind": "shield", "tint": "dragon", "defense": 4, "thorns": 0.25, "guard": 0.65, "def": 0.08, "form": "dragon_shield", "gold": 3250, "souls": 2400, "mats": {"scale": 2, "steel": 9, "dragoncore": 1, "alloy": 2}},
	# ---- かぶと
	"bone_helm": {"slot": "helmet", "name": "骨のかぶと", "desc": "防御力＋1、最大HP＋35", "kind": "helm", "tint": "bone", "defense": 1, "hp": 35.0, "form": "bone_helm", "gold": 100, "mats": {"bone": 8}},
	"hide_hood": {"slot": "helmet", "name": "皮のずきん", "desc": "防御力＋1、最大HP＋25、足の速さ＋5％", "kind": "hood", "tint": "hide", "defense": 1, "hp": 25.0, "speed": 0.05, "form": "hide_hood", "gold": 100, "mats": {"hide": 5, "fang": 3, "bone": 8}},
	"iron_helm": {"slot": "helmet", "name": "鉄のかぶと", "desc": "防御力＋2、最大HP＋60", "kind": "helm", "tint": "iron", "defense": 2, "hp": 60.0, "form": "iron_helm", "gold": 400, "mats": {"iron": 9, "bone": 8}},
	"steel_helm": {"slot": "helmet", "name": "鋼のかぶと", "desc": "防御力＋2、最大HP＋85", "kind": "helm", "tint": "steel", "defense": 2, "hp": 85.0, "form": "steel_helm", "plume": "steel", "gold": 650, "mats": {"steel": 10, "iron": 9, "bone": 8}},
	"magic_crown": {"slot": "helmet", "name": "魔石のかんむり", "desc": "魔力＋3、最大HP＋70、スタミナ＋30", "kind": "crown", "tint": "gold", "mind": 3, "hp": 70.0, "stamina": 30.0, "form": "magic_crown", "plume": "magic", "gold": 1400, "souls": 750, "mats": {"magic": 12, "iron": 6, "crystal": 2, "ingot": 1}},
	"spirit_mask": {"slot": "helmet", "name": "霊の仮面", "desc": "防御力＋1、魔力＋2、最大HP＋50、もらえる経験値＋15％", "kind": "mask", "tint": "spirit", "defense": 1, "mind": 2, "hp": 50.0, "souls_up": 0.15, "plume": "spirit", "form": "spirit_mask", "gold": 1300, "souls": 750, "mats": {"spirit": 11, "crystal": 2, "alloy": 1}},
	"dragon_helm": {"slot": "helmet", "name": "竜のかぶと", "desc": "防御力＋3、最大HP＋135、受けるダメージ−8％", "kind": "helm", "tint": "dragon", "defense": 3, "hp": 135.0, "def": 0.08, "form": "dragon_helm", "plume": "ember", "gold": 3250, "souls": 2400, "mats": {"scale": 2, "steel": 9, "dragoncore": 1, "alloy": 2}},
	# ---- くつ
	"hide_shoes": {"slot": "shoes", "name": "皮のくつ", "desc": "防御力＋1、足の速さ＋6％", "kind": "shoes", "tint": "hide", "defense": 1, "form": "hide_shoes", "speed": 0.06, "gold": 100, "mats": {"hide": 4}},
	"wolf_shoes": {"slot": "shoes", "name": "狼皮のくつ", "desc": "防御力＋1、足の速さ＋10％", "kind": "shoes", "tint": "wolf", "defense": 1, "form": "wolf_shoes", "speed": 0.1, "gold": 150, "mats": {"fang": 9, "hide": 6}},
	"silk_shoes": {"slot": "shoes", "name": "蜘蛛糸のくつ", "desc": "魔力＋1、足の速さ＋12％、スタミナ回復＋10％", "kind": "shoes", "tint": "silk", "mind": 1, "form": "silk_shoes", "speed": 0.12, "regen": 0.1, "gold": 500, "mats": {"silk": 8, "fang": 9, "hide": 6, "leather": 1}},
	"iron_boots": {"slot": "shoes", "name": "鉄のブーツ", "desc": "防御力＋2、受けるダメージ−10％、最大HP＋25", "kind": "boots", "tint": "iron", "defense": 2, "form": "iron_boots", "def": 0.1, "hp": 25.0, "gold": 450, "mats": {"iron": 10, "hide": 4}},
	"wind_shoes": {"slot": "shoes", "name": "疾風のくつ", "desc": "防御力＋1、足の速さ＋20％、スタミナ回復＋20％", "kind": "shoes", "tint": "wind", "defense": 1, "form": "wind_shoes", "speed": 0.2, "regen": 0.2, "gold": 1200, "souls": 900, "mats": {"magic": 6, "silk": 9, "crystal": 2, "leather": 1}},
	"ember_boots": {"slot": "shoes", "name": "火石のブーツ", "desc": "防御力＋2、足の速さ＋10％、攻撃力＋10％", "kind": "boots", "tint": "magma", "defense": 2, "form": "ember_boots", "speed": 0.1, "atk": 0.1, "gold": 1400, "souls": 600, "mats": {"ember": 9, "hide": 6, "ingot": 2, "leather": 1}},
	"dragon_boots": {"slot": "shoes", "name": "竜鱗のブーツ", "desc": "防御力＋2、足の速さ＋15％、受けるダメージ−12％", "kind": "boots", "tint": "dragon", "defense": 2, "form": "dragon_boots", "speed": 0.15, "def": 0.12, "gold": 3000, "souls": 2000, "mats": {"scale": 2, "steel": 6, "dragoncore": 1, "crystal": 2}},
	# ---- アクセサリー
	"fang_necklace": {"slot": "accessory", "name": "牙の首かざり", "desc": "攻撃力＋15％", "kind": "necklace", "tint": "fang", "atk": 0.15, "gold": 100, "mats": {"fang": 12}},
	"bone_charm": {"slot": "accessory", "name": "骨のお守り", "desc": "最大HP＋45", "kind": "charm", "tint": "bone", "hp": 45.0, "gold": 100, "mats": {"bone": 12}},
	"iron_bracelet": {"slot": "accessory", "name": "鉄のうでわ", "desc": "防御のスタミナ消費−20％、受けるダメージ−8％", "kind": "bracelet", "tint": "iron", "guard": 0.2, "def": 0.08, "gold": 400, "mats": {"iron": 10, "ingot": 1}},
	"ash_cape": {"slot": "accessory", "name": "灰のマント", "desc": "スタミナ回復＋35％", "kind": "cape", "tint": "ash", "regen": 0.35, "form": "ash_cape", "gold": 450, "mats": {"hide": 6, "fang": 8, "leather": 1}},
	"silk_cape": {"slot": "accessory", "name": "蜘蛛糸のマント", "desc": "足の速さ＋8％、スタミナ回復＋15％", "kind": "cape", "tint": "silk", "speed": 0.08, "regen": 0.15, "form": "silk_cape", "gold": 500, "mats": {"silk": 10, "hide": 6, "fang": 8, "leather": 1}},
	"gold_ring": {"slot": "accessory", "name": "金運の指輪", "desc": "もらえるお金＋50％", "kind": "ring", "tint": "gold", "gold_up": 0.5, "gold": 450, "mats": {"bone": 8, "iron": 5, "hardbone": 1}},
	# 素材の数が増える指輪（5段階）。前の指輪を材料にして育てる。2段階目からは、前の指輪を持つまで錬成所に出ない
	"finder_ring": {"slot": "accessory", "name": "骨ひろいの指輪", "desc": "敵が落とす素材の数が1.25倍（ボスは＋1）", "kind": "ring", "tint": "bone", "drop_up": 0.25, "gold": 150, "mats": {"bone": 10, "fang": 6}},
	"grave_ring": {"slot": "accessory", "name": "墓あらしの指輪", "desc": "敵が落とす素材の数が1.5倍（ボスは＋1）", "kind": "ring", "tint": "spirit", "drop_up": 0.5, "from": "finder_ring", "gold": 900, "souls": 500, "mats": {"spirit": 5, "steel": 6, "crystal": 1}},
	"magic_amulet": {"slot": "accessory", "name": "魔石の首かざり", "desc": "最大HP＋35、スタミナ＋20", "kind": "necklace", "tint": "magic", "hp": 35.0, "stamina": 20.0, "gold": 700, "mats": {"magic": 8, "crystal": 1}},
	"ember_ring": {"slot": "accessory", "name": "経験の指輪", "desc": "もらえる経験値＋25％", "kind": "ring", "tint": "ember", "souls_up": 0.25, "gold": 600, "souls": 400, "mats": {"ember": 5, "magic": 4, "ingot": 1}},
	"spirit_ring": {"slot": "accessory", "name": "霊の指輪", "desc": "スタミナ＋40", "kind": "ring", "tint": "spirit", "stamina": 40.0, "gold": 750, "souls": 300, "mats": {"spirit": 8, "crystal": 1}},
	"dragon_charm": {"slot": "accessory", "name": "竜の護符", "desc": "攻撃力＋35％、受けるダメージ−15％", "kind": "charm", "tint": "dragon", "atk": 0.35, "def": 0.15, "gold": 2500, "souls": 2400, "mats": {"scale": 1, "magic": 6, "dragoncore": 1, "crystal": 2}},
	# ==== 第2ワールド（沈んだ海の都）の素材で作る装備
	"pirate_cutlass": {"slot": "weapon", "name": "海ぞくの曲刀", "desc": "攻撃力＋240％、もらえるお金＋20％、リーチ＋15％", "kind": "sword", "tint": "iron", "atk": 2.4, "gold_up": 0.2, "form": "pirate_cutlass", "reach": 1.15, "gold": 2250, "mats": {"doubloon": 10, "shell": 8, "goldbar": 1, "steel": 6}},
	"coral_sword": {"slot": "weapon", "name": "さんごの剣", "desc": "攻撃力＋270％、魔法の力＋15％、リーチ＋10％", "kind": "sword", "tint": "coral", "atk": 2.7, "magic": 0.15, "form": "coral_sword", "reach": 1.1, "gold": 3400, "mats": {"coral": 9, "mermaid": 5, "coralsteel": 2, "seacloth": 1, "alloy": 2}},
	"sea_trident": {"slot": "weapon", "name": "海王の槍", "desc": "攻撃力＋320％、リーチ＋55％", "kind": "rapier", "tint": "gold", "atk": 3.2, "form": "sea_trident", "reach": 1.55, "gold": 6000, "souls": 3000, "mats": {"mermaid": 9, "abyssiron": 4, "seaheart": 1, "coralsteel": 2, "alloy": 2}},
	"crab_armor": {"slot": "armor", "name": "かに甲らのよろい", "desc": "防御力＋4、受けるダメージ−58％", "kind": "armor", "tint": "crab", "defense": 4, "def": 0.58, "form": "crab_armor", "gold": 3200, "mats": {"crabshell": 15, "shell": 9, "shellplate": 2, "shellpowder": 1, "leather": 2}},
	"mermaid_robe": {"slot": "armor", "name": "人魚の衣", "desc": "防御力＋2、魔力＋4、受けるダメージ−45％、最大MP＋30、MP回復＋30％", "kind": "robe", "tint": "sea", "defense": 2, "mind": 4, "def": 0.45, "mp": 30.0, "mregen": 0.3, "form": "mermaid_robe", "gold": 3600, "mats": {"mermaid": 9, "seaweed": 12, "seacloth": 2, "coralsteel": 1, "leather": 2}},
	"shell_shield": {"slot": "shield", "name": "大貝の盾", "desc": "防御力＋3、守るスタミナ−70％、最大HP＋50", "kind": "shield", "tint": "pearl", "defense": 3, "hp": 50.0, "guard": 0.7, "form": "shell_shield", "gold": 2100, "mats": {"shell": 15, "crabshell": 5, "shellpowder": 1, "iron": 6}},
	"pearl_crown": {"slot": "helmet", "name": "真珠のかんむり", "desc": "防御力＋1、魔力＋3、最大HP＋120、最大MP＋20", "kind": "crown", "tint": "pearl", "defense": 1, "mind": 3, "hp": 120.0, "mp": 20.0, "form": "pearl_crown", "gold": 2250, "mats": {"pearl": 8, "doubloon": 5, "moonpearl": 1, "iron": 6}},
	"deep_helm": {"slot": "helmet", "name": "深海のかぶと", "desc": "防御力＋3、最大HP＋170、水の中で息が長く続く", "kind": "helm", "tint": "deep", "defense": 3, "hp": 170.0, "breath": 8.0, "form": "deep_helm", "gold": 3800, "mats": {"deeplight": 8, "crabshell": 5, "moonpearl": 2, "shellplate": 1, "hardbone": 2}},
	"seaweed_shoes": {"slot": "shoes", "name": "海そうのくつ", "desc": "防御力＋1、足の速さ＋18％、泳ぎが速くなる", "kind": "shoes", "tint": "thorn", "defense": 1, "form": "seaweed_shoes", "speed": 0.18, "swim": 0.35, "gold": 1800, "mats": {"seaweed": 12, "jelly": 5, "seacloth": 1, "silk": 6}},
	"jelly_charm": {"slot": "accessory", "name": "くらげのお守り", "desc": "MP回復＋60％", "kind": "charm", "tint": "deep", "mregen": 0.6, "gold": 1650, "mats": {"jelly": 10, "seaweed": 5, "seacloth": 1, "magic": 6}},
	"pearl_ring": {"slot": "accessory", "name": "真珠の指輪", "desc": "最大MP＋40", "kind": "ring", "tint": "pearl", "mp": 40.0, "gold": 2250, "mats": {"pearl": 8, "jelly": 4, "moonpearl": 1, "magic": 6}},
	"seaking_amulet": {"slot": "accessory", "name": "海王の首かざり", "desc": "攻撃力＋45％、魔法の力＋30％", "kind": "necklace", "tint": "sea", "atk": 0.45, "magic": 0.3, "gold": 6000, "souls": 3000, "mats": {"mermaid": 6, "seaheart": 1, "moonpearl": 2, "crystal": 2}},
	"shell_dagger": {"slot": "weapon", "name": "貝の短剣", "desc": "攻撃力＋230％、足の速さ＋12％、リーチ−15％", "kind": "dagger", "tint": "pearl", "atk": 2.3, "speed": 0.12, "reach": 0.85, "form": "shell_dagger", "gold": 1950, "mats": {"shell": 12, "crabshell": 5, "shellpowder": 1, "steel": 6}},
	"pearl_rapier": {"slot": "weapon", "name": "真珠の細剣", "desc": "攻撃力＋255％、スタミナ回復＋25％、リーチ＋30％", "kind": "rapier", "tint": "pearl", "atk": 2.55, "regen": 0.25, "reach": 1.3, "form": "pearl_rapier", "gold": 3800, "mats": {"pearl": 9, "jelly": 9, "moonpearl": 2, "seacloth": 1, "alloy": 2}},
	"anchor_blade": {"slot": "weapon", "name": "いかりの大剣", "desc": "攻撃力＋305％、リーチ＋45％、足の速さ−5％", "kind": "greatsword", "tint": "deep", "atk": 3.05, "speed": -0.05, "reach": 1.45, "form": "anchor_blade", "gold": 4000, "mats": {"abyssiron": 7, "crabshell": 6, "shellplate": 2, "goldbar": 1, "alloy": 2}},
	"abyss_blade": {"slot": "weapon", "name": "深海の剣", "desc": "攻撃力＋290％、魔法の力＋25％、リーチ＋20％", "kind": "sword", "tint": "deep", "atk": 2.9, "magic": 0.25, "reach": 1.2, "form": "abyss_blade", "gold": 4400, "mats": {"deeplight": 9, "mermaid": 6, "moonpearl": 2, "seacloth": 1, "alloy": 2}},
	"pirate_coat": {"slot": "armor", "name": "海ぞくの上着", "desc": "防御力＋3、受けるダメージ−50％、もらえるお金＋25％", "kind": "armor", "tint": "wine", "defense": 3, "def": 0.5, "gold_up": 0.25, "form": "pirate_coat", "gold": 2250, "mats": {"doubloon": 10, "seaweed": 8, "goldbar": 1, "hide": 6}},
	"mermaid_mail": {"slot": "armor", "name": "人魚のよろい", "desc": "防御力＋5、受けるダメージ−62％、泳ぎが速くなる", "kind": "armor", "tint": "sea", "defense": 5, "def": 0.62, "swim": 0.2, "form": "mermaid_mail", "gold": 4400, "mats": {"mermaid": 10, "deeplight": 4, "seacloth": 2, "shellplate": 1, "leather": 2}},
	"crab_shield": {"slot": "shield", "name": "かに甲らの盾", "desc": "防御力＋3、守るスタミナ−60％、受けるダメージ−8％、守ると30％反撃", "kind": "shield", "tint": "crab", "defense": 3, "thorns": 0.3, "guard": 0.6, "def": 0.08, "form": "crab_shield", "gold": 1950, "mats": {"crabshell": 10, "shell": 6, "shellplate": 1, "iron": 6}},
	"deep_shield": {"slot": "shield", "name": "深海の盾", "desc": "防御力＋2、魔力＋2、守るスタミナ−75％、最大MP＋20、守るとMP＋6", "kind": "shield", "tint": "deep", "defense": 2, "mind": 2, "guard_mp": 6, "guard": 0.75, "mp": 20.0, "form": "deep_shield", "gold": 4000, "mats": {"deeplight": 6, "coral": 12, "moonpearl": 2, "coralsteel": 1, "ingot": 2}},
	"pirate_hat": {"slot": "helmet", "name": "海ぞくの帽子", "desc": "防御力＋2、最大HP＋100、もらえるお金＋20％", "kind": "hood", "tint": "black", "defense": 2, "hp": 100.0, "gold_up": 0.2, "form": "pirate_hat", "gold": 1950, "mats": {"doubloon": 8, "seaweed": 6, "goldbar": 1, "iron": 6}},
	"wave_boots": {"slot": "shoes", "name": "波のブーツ", "desc": "防御力＋2、足の速さ＋15％、スタミナ回復＋20％", "kind": "boots", "tint": "sea", "defense": 2, "form": "wave_boots", "speed": 0.15, "regen": 0.2, "gold": 2250, "mats": {"jelly": 10, "shell": 8, "seacloth": 1, "silk": 6}},
	"deep_boots": {"slot": "shoes", "name": "深海のくつ", "desc": "防御力＋3、足の速さ＋12％、泳ぎがとても速い、息が少し長く続く", "kind": "shoes", "tint": "deep", "defense": 3, "form": "deep_boots", "speed": 0.12, "swim": 0.5, "breath": 4.0, "gold": 3400, "mats": {"deeplight": 6, "seaweed": 12, "moonpearl": 2, "seacloth": 1, "leather": 2}},
	"doubloon_necklace": {"slot": "accessory", "name": "金貨の首かざり", "desc": "もらえるお金＋80％", "kind": "necklace", "tint": "gold", "gold_up": 0.8, "gold": 1950, "mats": {"doubloon": 12, "goldbar": 1, "magic": 6}},
	"pirate_ring": {"slot": "accessory", "name": "海ぞくの指輪", "desc": "敵が落とす素材の数が2倍（ボスは＋2）", "kind": "ring", "tint": "gold", "drop_up": 1.0, "from": "grave_ring", "gold": 2600, "mats": {"doubloon": 10, "pearl": 4, "goldbar": 1, "crystal": 1}},
	"deeplight_ring": {"slot": "accessory", "name": "深海の光の指輪", "desc": "魔法の力＋20％、MP回復＋30％", "kind": "ring", "tint": "deep", "magic": 0.2, "mregen": 0.3, "gold": 3800, "mats": {"deeplight": 8, "pearl": 5, "moonpearl": 3, "crystal": 2}},
	# ==== 第3ワールド（毒の沼と大樹の森）の素材で作る装備
	"venom_dagger": {"slot": "weapon", "name": "毒牙の短剣", "desc": "攻撃力＋320％、足の速さ＋10％、リーチ−15％", "kind": "dagger", "tint": "toad", "atk": 3.2, "speed": 0.1, "form": "venom_dagger", "reach": 0.85, "gold": 3600, "mats": {"venom": 12, "toadskin": 6, "venomleather": 1, "steel": 8}},
	"thorn_rapier": {"slot": "weapon", "name": "いばらの細剣", "desc": "攻撃力＋340％、スタミナ回復＋20％、リーチ＋30％", "kind": "rapier", "tint": "thorn", "atk": 3.4, "regen": 0.2, "form": "thorn_rapier", "reach": 1.3, "gold": 5600, "mats": {"thorn": 15, "amber": 6, "thornthread": 2, "amberorb": 1, "alloy": 3}},
	"heartwood_sword": {"slot": "weapon", "name": "大樹の大剣", "desc": "攻撃力＋440％、リーチ＋50％", "kind": "greatsword", "tint": "heart", "atk": 4.4, "form": "heartwood_sword", "reach": 1.5, "gold": 10000, "souls": 6000, "mats": {"beetle": 9, "glowstone": 4, "heartstone": 1, "beetlesteel": 2, "alloy": 3}},
	"toad_armor": {"slot": "armor", "name": "毒ガエルのよろい", "desc": "防御力＋4、受けるダメージ−62％、毒の沼のダメージ半分", "kind": "armor", "tint": "toad", "defense": 4, "def": 0.62, "poison": 0.5, "form": "toad_armor", "gold": 3300, "mats": {"toadskin": 15, "venom": 5, "venomleather": 1, "hide": 8}},
	"beetle_armor": {"slot": "armor", "name": "甲虫のよろい", "desc": "防御力＋6、受けるダメージ−66％", "kind": "armor", "tint": "beetle", "defense": 6, "def": 0.66, "form": "beetle_armor", "gold": 6000, "mats": {"beetle": 15, "leaf": 3, "beetlesteel": 2, "amberorb": 1, "leather": 3}},
	"leaf_robe": {"slot": "armor", "name": "精霊の葉の衣", "desc": "防御力＋2、魔力＋5、受けるダメージ−50％、最大MP＋40、魔法の力＋20％", "kind": "robe", "tint": "leaf", "defense": 2, "mind": 5, "def": 0.5, "mp": 40.0, "magic": 0.2, "form": "leaf_robe", "gold": 6000, "mats": {"leaf": 9, "petal": 9, "amberorb": 2, "floweroil": 1, "leather": 3}},
	"beetle_shield": {"slot": "shield", "name": "甲虫の大盾", "desc": "防御力＋5、守るスタミナ−80％、受けるダメージ−8％", "kind": "shield", "tint": "beetle", "defense": 5, "guard": 0.8, "def": 0.08, "form": "beetle_shield", "gold": 3900, "mats": {"beetle": 10, "glowstone": 4, "beetlesteel": 1, "iron": 8}},
	"spore_hood": {"slot": "helmet", "name": "きのこのずきん", "desc": "防御力＋1、魔力＋3、最大HP＋150、MP回復＋30％", "kind": "hood", "tint": "spore", "defense": 1, "mind": 3, "hp": 150.0, "mregen": 0.3, "form": "spore_hood", "gold": 3300, "mats": {"spore": 12, "petal": 4, "sporemed": 1, "iron": 8}},
	"amber_crown": {"slot": "helmet", "name": "こはくのかんむり", "desc": "防御力＋2、魔力＋3、最大HP＋200、もらえる経験値＋20％", "kind": "crown", "tint": "amber", "defense": 2, "mind": 3, "hp": 200.0, "souls_up": 0.2, "form": "amber_crown", "gold": 6000, "mats": {"amber": 12, "leaf": 5, "amberorb": 2, "beetlesteel": 1, "hardbone": 3}},
	"mist_shoes": {"slot": "shoes", "name": "霧のくつ", "desc": "防御力＋1、魔力＋2、足の速さ＋25％、スタミナ回復＋25％", "kind": "shoes", "tint": "mist", "defense": 1, "mind": 2, "form": "mist_shoes", "speed": 0.25, "regen": 0.25, "gold": 3900, "mats": {"mist": 8, "toadskin": 6, "sporemed": 1, "silk": 8}},
	"petal_cape": {"slot": "accessory", "name": "花びらのマント", "desc": "スタミナ回復＋45％、魔法の力＋15％", "kind": "cape", "tint": "petal", "regen": 0.45, "magic": 0.15, "form": "petal_cape", "gold": 3600, "mats": {"petal": 10, "spore": 5, "floweroil": 1, "magic": 8}},
	"amber_ring": {"slot": "accessory", "name": "こはくの指輪", "desc": "もらえるお金＋80％、経験値＋20％", "kind": "ring", "tint": "amber", "gold_up": 0.8, "souls_up": 0.2, "gold": 3000, "mats": {"amber": 12, "amberorb": 1, "magic": 8}},
	"treasure_ring": {"slot": "accessory", "name": "宝さがしの指輪", "desc": "敵が落とす素材の数が2.5倍（ボスは＋2）", "kind": "ring", "tint": "amber", "drop_up": 1.5, "from": "pirate_ring", "gold": 4200, "mats": {"amber": 10, "thorn": 8, "venomleather": 1, "crystal": 2}},
	"greed_ring": {"slot": "accessory", "name": "強欲の王の指輪", "desc": "敵が落とす素材の数が3倍（ボスは＋2）", "kind": "ring", "tint": "heart", "drop_up": 2.0, "from": "treasure_ring", "gold": 9000, "souls": 6000, "mats": {"leaf": 10, "mist": 8, "amberorb": 2, "goldbar": 2}},
	"heart_charm": {"slot": "accessory", "name": "大樹の護符", "desc": "攻撃力＋60％、受けるダメージ−20％、最大HP＋70", "kind": "charm", "tint": "heart", "atk": 0.6, "def": 0.2, "hp": 70.0, "gold": 10000, "souls": 6000, "mats": {"leaf": 8, "heartstone": 1, "amberorb": 2, "crystal": 3}},
	"mist_dagger": {"slot": "weapon", "name": "霧の短剣", "desc": "攻撃力＋370％、足の速さ＋15％、リーチ−15％", "kind": "dagger", "tint": "mist", "atk": 3.7, "speed": 0.15, "reach": 0.85, "form": "mist_dagger", "gold": 3900, "mats": {"mist": 6, "venom": 10, "sporemed": 1, "steel": 8}},
	"petal_rapier": {"slot": "weapon", "name": "花びらの細剣", "desc": "攻撃力＋355％、魔法の力＋20％、リーチ＋35％", "kind": "rapier", "tint": "petal", "atk": 3.55, "magic": 0.2, "reach": 1.35, "form": "petal_rapier", "gold": 5600, "mats": {"petal": 12, "leaf": 5, "floweroil": 2, "amberorb": 1, "alloy": 3}},
	"amber_sword": {"slot": "weapon", "name": "こはくの剣", "desc": "攻撃力＋370％、もらえる経験値＋15％、リーチ＋15％", "kind": "sword", "tint": "amber", "atk": 3.7, "souls_up": 0.15, "reach": 1.15, "form": "amber_sword", "gold": 5800, "mats": {"amber": 15, "leaf": 4, "amberorb": 2, "thornthread": 1, "alloy": 3}},
	"beetle_greatsword": {"slot": "weapon", "name": "甲虫の大剣", "desc": "攻撃力＋390％、リーチ＋45％", "kind": "greatsword", "tint": "beetle", "atk": 3.9, "reach": 1.45, "form": "beetle_greatsword", "gold": 6800, "mats": {"beetle": 12, "glowstone": 6, "beetlesteel": 2, "thornthread": 1, "alloy": 3}},
	"thorn_armor": {"slot": "armor", "name": "いばらのよろい", "desc": "防御力＋4、受けるダメージ−63％、攻撃力＋20％、守ると20％反撃", "kind": "armor", "tint": "thorn", "defense": 4, "thorns": 0.2, "def": 0.63, "atk": 0.2, "form": "thorn_armor", "gold": 5400, "mats": {"thorn": 18, "beetle": 6, "thornthread": 2, "beetlesteel": 1, "leather": 3}},
	"mist_robe": {"slot": "armor", "name": "霧のローブ", "desc": "防御力＋2、魔力＋5、受けるダメージ−52％、MP回復＋50％、足の速さ＋8％", "kind": "robe", "tint": "mist", "defense": 2, "mind": 5, "def": 0.52, "mregen": 0.5, "speed": 0.08, "form": "mist_robe", "gold": 5600, "mats": {"mist": 9, "spore": 12, "sporemed": 2, "beetlesteel": 1, "leather": 3}},
	"amber_shield": {"slot": "shield", "name": "こはくの盾", "desc": "防御力＋3、守るスタミナ−70％、最大HP＋70、守るとHP＋4", "kind": "shield", "tint": "amber", "defense": 3, "guard_hp": 4, "guard": 0.7, "hp": 70.0, "form": "amber_shield", "gold": 3600, "mats": {"amber": 10, "toadskin": 6, "amberorb": 1, "iron": 8}},
	"heartwood_shield": {"slot": "shield", "name": "大樹の盾", "desc": "防御力＋4、守るスタミナ−90％、受けるダメージ−15％、守るとHP＋6", "kind": "shield", "tint": "heart", "defense": 4, "guard_hp": 6, "guard": 0.9, "def": 0.15, "form": "heartwood_shield", "gold": 9500, "souls": 5000, "mats": {"beetle": 9, "heartstone": 1, "beetlesteel": 2, "alloy": 3}},
	"beetle_helm": {"slot": "helmet", "name": "甲虫のかぶと", "desc": "防御力＋4、最大HP＋235、受けるダメージ−8％", "kind": "helm", "tint": "beetle", "defense": 4, "hp": 235.0, "def": 0.08, "form": "beetle_helm", "gold": 6000, "mats": {"beetle": 12, "mist": 4, "beetlesteel": 2, "venomleather": 1, "hardbone": 3}},
	"toad_boots": {"slot": "shoes", "name": "毒ガエルのブーツ", "desc": "防御力＋3、足の速さ＋20％、毒の沼のダメージ半分", "kind": "boots", "tint": "toad", "defense": 3, "form": "toad_boots", "speed": 0.2, "poison": 0.5, "gold": 3450, "mats": {"toadskin": 12, "spore": 5, "venomleather": 1, "silk": 8}},
	"leaf_shoes": {"slot": "shoes", "name": "精霊の葉のくつ", "desc": "防御力＋1、魔力＋3、足の速さ＋22％、MP回復＋30％", "kind": "shoes", "tint": "leaf", "defense": 1, "mind": 3, "form": "leaf_shoes", "speed": 0.22, "mregen": 0.3, "gold": 5400, "mats": {"leaf": 8, "thorn": 9, "amberorb": 2, "thornthread": 1, "leather": 3}},
	"venom_necklace": {"slot": "accessory", "name": "毒きばの首かざり", "desc": "攻撃力＋50％", "kind": "necklace", "tint": "toad", "atk": 0.5, "gold": 3450, "mats": {"venom": 12, "toadskin": 5, "venomleather": 1, "magic": 8}},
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
	# 絵に合わせた、落ちついた色（2026-12-30）
	"magma": [[44, 28, 32], [104, 72, 66], [168, 122, 104]],
	"wine": [[70, 18, 34], [150, 42, 56], [214, 104, 100]],
	"black": [[28, 24, 38], [68, 60, 86], [128, 118, 150]],
	"crab": [[110, 30, 28], [206, 84, 56], [255, 178, 132]],
	"beetle": [[16, 54, 48], [42, 116, 94], [134, 232, 176]],
	"spore": [[80, 36, 96], [156, 86, 172], [228, 182, 238]],
}
## その装備が、主人公の絵のどの部分の色を変えるか。
## 部分の名前：blade 刃／armor よろい／helm かぶと／plume かぶとの羽／shield 盾／boot くつ／cape マント／cloth 服／trim 金のかざり
const SLOT_PART := {"weapon": "blade", "armor": "armor", "shield": "shield", "helmet": "helm", "shoes": "boot"}
const KIND_PART := {"cape": "cape", "ring": "trim", "bracelet": "trim", "necklace": "cloth", "charm": "cloth"}
## どの敵が、どの素材を落とすか（敵のシーンのファイル名）。ここに無い敵は骨片、ボスは竜のうろこ
## 変えたら python3 tools/gear_check.py で、ボスごとの目安の装備が そこまでの素材で作れるか確かめる
const DROPS := {
	"skeleton": "bone", "hand": "bone",
	"wolf": "fang", "bat": "fang", "crow": "fang", "crawler": "fang",
	"orc": "hide", "troll": "hide", "fishman": "hide", "bloated": "hide",
	"spider": "silk", "centipede": "iron", "rock_beetle": "iron",
	"soldier": "iron", "archer": "iron", "spearman": "iron",
	"heavy_knight": "steel", "paladin": "steel", "ice_knight": "steel", "forge_guard": "steel", "headless": "steel", "jailer": "steel", "assassin": "steel",
	"priest": "spirit", "gazer": "magic", "ooze": "magic",
	"ghost": "spirit", "reaper": "spirit",
	"ember_bat": "ember", "smith": "ember",
	"dragon": "scale", "ice_dragon": "scale",      # ★5は、竜とボスと強敵だけ（ユーザーの希望 2026-12-30）
	# 第2ワールド
	"w2_crab": "crabshell", "w2_pirate": "doubloon", "w2_jelly": "jelly", "w2_eel": "coral", "w2_fishman": "seaweed", "w2_mermaid": "mermaid",
	"w2_clam": "pearl", "w2_shark": "shell", "w2_deepfish": "deeplight", "w2_knight": "doubloon", "w2_serpent": "mermaid", "w2_golem": "abyssiron", "w2_wisp": "deeplight",
	"w2_duelist": "pearl", "w2_den_boss": "pearl",
	# 第3ワールド
	"w3_toad": "toadskin", "w3_snake": "venom", "w3_shroom": "spore", "w3_beetle": "beetle", "w3_flower": "petal", "w3_witch": "leaf",
	"w3_wasp": "thorn", "w3_thorn": "thorn", "w3_mist": "mist", "w3_treant": "amber", "w3_guard": "beetle", "w3_moth": "amber", "w3_hunter": "thorn",
	# 魔法を使う敵3種（どのワールドにも出る）
	"mage": "magic", "nurse": "silk", "summoner": "spirit",
	"w2_fiend": "coral", "w2_orc": "shell", "w2_troll": "doubloon", "w3_fiend": "venom", "w3_orc": "toadskin", "w3_troll": "amber",
	"w2_mage": "pearl", "w2_nurse": "coral", "w2_summoner": "doubloon",
	"w3_mage": "venom", "w3_nurse": "toadskin", "w3_summoner": "thorn",
}
## 上の素材とは別に、もう1つ落とすことがある敵：[素材, 確率]。森では皮が足りなくて、皮のくつより蜘蛛糸のくつが先に作れてしまった（ユーザーの指摘 2027-01-02）
const ALSO_DROPS := {"wolf": ["hide", 0.5]}
## ボスが落とす素材（書いていないボスは 竜のうろこ）
## ボスは、そのステージで初めて出る（いちばん新しい）素材を落とす
const BOSS_DROPS := {
	"red_wolf": "hide", "grave_wolf": "hide", "ash_king": "steel", "drowned_warden": "magic", "bell_bishop": "spirit", "forge_giant": "ember", "first_king": "scale",
	"ghost_captain": "doubloon", "great_octopus": "coral", "mermaid_witch": "mermaid", "sea_idol": "deeplight", "lantern_fish": "abyssiron", "sea_king": "seaking",
	"swamp_toad": "toadskin", "root_worm": "amber", "forest_witch": "leaf", "hollow_knight": "mist", "spore_queen": "glowstone", "heart_of_tree": "heartwood",
}
## 同じ敵でも、このステージでは別の物を落とす。強い装備の素材が 早いステージで取れてしまわないようにするため（ユーザーの希望 2026-12-30）。
## 装備は「いちばん新しい素材」が取れるステージから作れる。強い武器ほど後のステージになるようにそろえてある：
## 森 骨・鉄 → 城 鋼 → 地下牢 魔石 → 大聖堂 霊・騎士 → 鍛冶場 火石 → 王墓 竜 → 浜 海ぞく → さんご 真珠 → 町 さんごの剣 → 神殿 深海 → さけ目 いかり → 玉座 海王
## → 沼 毒牙 → 根の国 いばら → こずえ 花びら・こはく → うろ 霧 → きのこの谷 甲虫 → いただき 大樹。確かめるのは tools/gear_when.py と、テスト craft_order
const STAGE_DROPS := {
	"stage2_castle": {"reaper": "steel", "mage": "steel"},
	"stage3_dungeon": {"reaper": "magic"},
	"stage5_forge": {"dragon": "ember"},      # 竜のうろこは、氷の竜と 初代の王（第6ステージ）から
	"w2_1_beach": {"w2_duelist": "shell"},
	"w2_3_town": {"w2_deepfish": "seaweed"},
	"w3_5_mush": {"w3_shroom": "glowstone"},
	"w3_6_crown": {"w3_treant": "glowstone"},
}


## その敵が、そのステージで落とす素材。stage はステージのファイル名（拡張子なし）
static func drop_of(foe: String, stage: String) -> String:
	return STAGE_DROPS.get(stage, {}).get(foe, DROPS.get(foe, "bone"))


## 前の場所の素材：敵を1体倒すたびに、上の DROPS とは別に、下の確率で1つずつ落とす（強敵は2つ）。中身は game.gd の carry_pools
## stage＝同じワールドの前のステージの素材（1つ前のステージの物は NEAR_STAGE 倍 出やすい）／world＝1つ前のワールドの素材／older＝もっと前のワールドの素材。
## ★5（竜のうろこ・海王の宝珠）は ふつうの敵からは出ない。第2ワールドから先の強敵だけが、前のワールドの★5を必ず1つ落とす。
## 装備を作るのに、前へ戻らなくてよいように（ユーザーの希望 2026-12-30）。
## 選ばれやすさは CARRY_WEIGHT（レア度ごと。★1がいちばん出やすく、★4は なかなか出ない）。
## 数字を変えたら tools/gear_check.py で「何周ぶん足りないか」を見る。
const NEAR_STAGE := 3.0
const CARRY := {"stage": 0.7, "world": 0.8, "older": 0.8}
const CARRY_WEIGHT := {1: 10.0, 2: 8.0, 3: 5.0, 4: 2.5}
const CARRY_MORE := {"iron": 1.7, "steel": 1.7, "ember": 2.0}      # どのワールドの装備にも たくさん要る物だけ、少し出やすく
## ふつうの敵が素材を落とす確率に、レア度でかける数（もとの確率は敵の drop_chance、ふつう 0.6）。強敵とボスは必ず落とす
const RARITY_DROP := {1: 1.35, 2: 1.15, 3: 0.9, 4: 0.65, 5: 0.5}
## 素材ごとに、さらにかける数。火の石は 約39％ → 約75％（ユーザーの希望 2026-12-31）
const DROP_MORE := {"ember": 1.9}
## ステージごとに、さらにかける数。1をこえた分は「もう1つ落とす確率」になる（1.3 なら必ず1つ、30％で2つ）。
## 森は敵を43体 → 26体に減らした（2026-12-31）ので、1周で取れる量を前と同じにする
const STAGE_MORE := {"stage1_forest": 1.6}
