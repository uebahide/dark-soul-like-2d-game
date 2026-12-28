extends Interactable
## ステージの出口。ボスを倒すと使えるようになる。
## next_level にステージのシーンを入れると、そこへ進む。空ならクリア画面を出す。

@export_file("*.tscn") var next_level := ""
@export var boss_id := "ash_king"


func _ready() -> void:
	super._ready()
	prompt = "先へ進む"


func can_interact() -> bool:
	return boss_id == "" or Game.defeated_bosses.has(boss_id)


func _on_enter(body: Node) -> void:
	super._on_enter(body)


func interact(_player: Player) -> void:
	if next_level != "" and ResourceLoader.exists(next_level):
		Game.level_path = next_level
		Game.checkpoint_id = ""
		Game.arrive_door = ""
		Game.save_game()
		Game.reload_level()
	else:
		var level := get_tree().current_scene as Level
		if level:
			level.hud.show_clear()
