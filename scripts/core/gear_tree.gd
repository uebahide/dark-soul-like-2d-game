class_name GearTree
## 錬成の樹：どの装備から、どの装備へ育つか。【装備・錬成担当のファイル】
## 装備: [前の装備（無ければ ""）, 列（右へ行くほど強い）, 段]。錬成所の画面（smith_menu.gd）が この形で描く。
## 前の装備を持っていると、素材とお金が DISCOUNT だけ安くなる（前の装備は なくならない。素材の数が増える指輪だけは items.gd の from で なくなる）。
## 装備を足したら、ここにも1行足す（無いとテスト forge が知らせる）。
const DISCOUNT := 0.3
const TREE := {
	# ---- 武器
	"bone_sword": ["", 0, 1], "iron_sword": ["bone_sword", 1, 0], "fang_dagger": ["bone_sword", 1, 2], "steel_sword": ["iron_sword", 2, 0], "magic_sword": ["iron_sword", 2, 1],
	"silk_rapier": ["fang_dagger", 2, 2], "knight_sword": ["steel_sword", 3, 0], "ember_sword": ["magic_sword", 3, 1], "spirit_blade": ["silk_rapier", 3, 2], "dragon_sword": ["knight_sword", 4, 0],
	"anchor_blade": ["dragon_sword", 6, 0], "pirate_cutlass": ["ember_sword", 5, 1], "coral_sword": ["pirate_cutlass", 6, 1], "abyss_blade": ["coral_sword", 7, 1], "pearl_rapier": ["spirit_blade", 5, 2],
	"sea_trident": ["pearl_rapier", 7, 2], "shell_dagger": ["spirit_blade", 5, 3], "beetle_greatsword": ["anchor_blade", 8, 0], "heartwood_sword": ["beetle_greatsword", 9, 0], "amber_sword": ["abyss_blade", 8, 1],
	"thorn_rapier": ["sea_trident", 8, 2], "petal_rapier": ["thorn_rapier", 9, 2], "venom_dagger": ["shell_dagger", 8, 3], "mist_dagger": ["venom_dagger", 9, 3],
	# ---- よろい（上＝かたい、下＝魔法の衣）
	"leather_armor": ["", 0, 1], "bone_armor": ["leather_armor", 1, 0], "silk_robe": ["leather_armor", 1, 2], "iron_armor": ["bone_armor", 2, 0], "steel_armor": ["iron_armor", 3, 0], "magic_robe": ["silk_robe", 3, 2],
	"ember_armor": ["steel_armor", 4, 1], "dragon_armor": ["steel_armor", 4, 0], "crab_armor": ["dragon_armor", 5, 0], "pirate_coat": ["ember_armor", 5, 1], "mermaid_robe": ["magic_robe", 5, 2],
	"mermaid_mail": ["crab_armor", 6, 0], "thorn_armor": ["mermaid_mail", 7, 0], "toad_armor": ["pirate_coat", 7, 1], "leaf_robe": ["mermaid_robe", 7, 2], "beetle_armor": ["thorn_armor", 8, 0], "mist_robe": ["leaf_robe", 8, 2],
	# ---- 盾
	"bone_shield": ["", 0, 1], "iron_shield": ["bone_shield", 1, 0], "hide_shield": ["bone_shield", 1, 2], "steel_shield": ["iron_shield", 2, 0], "spirit_shield": ["hide_shield", 2, 2], "dragon_shield": ["steel_shield", 3, 0],
	"ember_shield": ["steel_shield", 3, 1], "shell_shield": ["dragon_shield", 4, 0], "crab_shield": ["ember_shield", 4, 1], "deep_shield": ["shell_shield", 5, 0], "beetle_shield": ["deep_shield", 6, 0],
	"amber_shield": ["spirit_shield", 6, 2], "heartwood_shield": ["beetle_shield", 7, 0],
	# ---- かぶと
	"bone_helm": ["", 0, 1], "iron_helm": ["bone_helm", 1, 0], "hide_hood": ["bone_helm", 1, 2], "steel_helm": ["iron_helm", 2, 0], "magic_crown": ["hide_hood", 2, 2], "dragon_helm": ["steel_helm", 3, 0],
	"spirit_mask": ["magic_crown", 3, 2], "deep_helm": ["dragon_helm", 4, 0], "pirate_hat": ["dragon_helm", 4, 1], "pearl_crown": ["spirit_mask", 4, 2], "beetle_helm": ["deep_helm", 5, 0], "spore_hood": ["pirate_hat", 5, 1],
	"amber_crown": ["pearl_crown", 5, 2],
	# ---- くつ
	"hide_shoes": ["", 0, 1], "iron_boots": ["hide_shoes", 1, 0], "wolf_shoes": ["hide_shoes", 1, 2], "ember_boots": ["iron_boots", 2, 0], "silk_shoes": ["wolf_shoes", 2, 2], "dragon_boots": ["ember_boots", 3, 0],
	"wind_shoes": ["silk_shoes", 3, 2], "deep_boots": ["dragon_boots", 4, 0], "wave_boots": ["dragon_boots", 4, 1], "seaweed_shoes": ["wind_shoes", 4, 2], "toad_boots": ["deep_boots", 5, 0], "mist_shoes": ["wave_boots", 5, 1],
	"leaf_shoes": ["seaweed_shoes", 5, 2],
	# ---- アクセサリー（段ごとに 役目がちがう：攻撃／素材の数／体力と魔法／マント／お金／守り）
	"fang_necklace": ["", 0, 0], "magic_amulet": ["fang_necklace", 1, 0], "dragon_charm": ["magic_amulet", 2, 0], "seaking_amulet": ["dragon_charm", 3, 0], "venom_necklace": ["seaking_amulet", 4, 0], "heart_charm": ["venom_necklace", 5, 0],
	"finder_ring": ["", 0, 1], "grave_ring": ["finder_ring", 1, 1], "pirate_ring": ["grave_ring", 2, 1], "treasure_ring": ["pirate_ring", 3, 1], "greed_ring": ["treasure_ring", 4, 1],
	"bone_charm": ["", 0, 2], "spirit_ring": ["bone_charm", 1, 2], "ember_ring": ["spirit_ring", 2, 2], "pearl_ring": ["ember_ring", 3, 2], "jelly_charm": ["pearl_ring", 4, 2], "deeplight_ring": ["jelly_charm", 5, 2],
	"ash_cape": ["", 0, 3], "silk_cape": ["ash_cape", 1, 3], "petal_cape": ["silk_cape", 2, 3],
	"gold_ring": ["", 0, 4], "doubloon_necklace": ["gold_ring", 1, 4], "amber_ring": ["doubloon_necklace", 2, 4],
	"iron_bracelet": ["", 0, 5],
}


static func parent(id: String) -> String:
	return TREE[id][0] if TREE.has(id) else ""


static func cell(id: String) -> Vector2i:
	return Vector2i(TREE[id][1], TREE[id][2]) if TREE.has(id) else Vector2i.ZERO
