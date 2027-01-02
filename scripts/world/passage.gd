extends Interactable
## 別のステージへ通じる通り道（空・地下などの「もう一つの出口」）。行き来できる。
## 行き先のステージにある、同じ名前（target_door）の通り道の前に出る。

@export var door_id := ""                       ## この通り道の名前
@export_file("*.tscn") var target_level := ""   ## 行き先のステージ
@export var target_door := ""                   ## 行き先の通り道の名前
@export var label := "先へ進む"                  ## 画面に出す言葉（例：「地下牢へ（難しい道）」）
@export var need_skill := ""                    ## この技を覚えていないと通れない（空なら だれでも通れる）
@export var glow := Color(0.6, 0.8, 1.0)
@export var plain := false                       ## true なら とびらの絵を出さない（橋のたもとなど）

## ボス部屋の出口（boss_exit）へ出る門は、そのステージのボスを倒すまで開かない。
## （別の道から先に来て、倒していないボスの後ろに出てしまうのを防ぐ）
const STAGE_BOSS := {
	"stage1_forest": "red_wolf", "stage2_castle": "ash_king", "stage3_dungeon": "drowned_warden",
	"stage4_cathedral": "bell_bishop", "stage5_forge": "forge_giant", "stage6_tomb": "first_king",
	"w2_1_beach": "ghost_captain", "w2_2_coral": "great_octopus", "w2_3_town": "mermaid_witch",
	"w2_4_temple": "sea_idol", "w2_5_abyss": "lantern_fish", "w2_6_seathrone": "sea_king",
	"w3_1_swamp": "swamp_toad", "w3_2_roots": "root_worm", "w3_3_canopy": "forest_witch",
	"w3_4_hollow": "hollow_knight", "w3_5_mush": "spore_queen", "w3_6_crown": "heart_of_tree",
}


func _sealed() -> bool:
	if target_door != "boss_exit":
		return false
	var boss: String = STAGE_BOSS.get(target_level.get_file().get_basename(), "")
	return boss != "" and not Game.defeated_bosses.has(boss)


func _ready() -> void:
	super._ready()
	add_to_group("passages")
	$Glow.modulate = Color(glow, 0.9)      # 奥からもれる光の色
	$Light.color = glow
	if plain:
		for n in [$Sprite, $Glow, $Light]:
			n.visible = false


func get_prompt() -> String:
	if _sealed():
		return "門は閉ざされている（むこうの主を倒すと開く）"
	if need_skill != "" and not Game.has_skill(need_skill):
		return "「%s」を覚えていないと通れない" % Game.SKILLS[need_skill]["name"]
	if target_level != "" and not Game.stage_open(target_level):
		return "まだ入れない（作り直し中のステージ）"
	return label


func interact(_player: Player) -> void:
	if _sealed():
		Game.sfx("ui", -4.0)
		return
	if need_skill != "" and not Game.has_skill(need_skill):
		Game.sfx("ui", -4.0)
		return
	if target_level == "" or not Game.stage_open(target_level):
		return
	Game.level_path = target_level
	Game.checkpoint_id = ""
	Game.arrive_door = target_door
	Game.save_game()
	Game.move_stage(self)
