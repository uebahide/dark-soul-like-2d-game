extends Interactable
## 別のステージへ通じる通り道（空・地下などの「もう一つの出口」）。行き来できる。
## 行き先のステージにある、同じ名前（target_door）の通り道の前に出る。

@export var door_id := ""                       ## この通り道の名前
@export_file("*.tscn") var target_level := ""   ## 行き先のステージ
@export var target_door := ""                   ## 行き先の通り道の名前
@export var label := "先へ進む"                  ## 画面に出す言葉（例：「地下牢へ（難しい道）」）
@export var need_skill := ""                    ## この技を覚えていないと通れない（空なら だれでも通れる）
@export var glow := Color(0.6, 0.8, 1.0)


func _ready() -> void:
	super._ready()
	add_to_group("passages")
	$Sprite.self_modulate = glow
	$Light.color = glow


func get_prompt() -> String:
	if need_skill != "" and not Game.has_skill(need_skill):
		return "「%s」を覚えていないと通れない" % Game.SKILLS[need_skill]["name"]
	return label


func interact(_player: Player) -> void:
	if need_skill != "" and not Game.has_skill(need_skill):
		Game.sfx("ui", -4.0)
		return
	if target_level == "" or not ResourceLoader.exists(target_level):
		return
	Game.level_path = target_level
	Game.checkpoint_id = ""
	Game.arrive_door = target_door
	Game.save_game()
	Game.reload_level()
