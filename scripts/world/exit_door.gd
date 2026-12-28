extends Interactable
## ステージの出口。ボスを倒すと使えるようになる。
## next_level にステージのシーンを入れると、そこへ進む。空なら（ワールドの最後）ワールドを選ぶ画面を出す。

@export_file("*.tscn") var next_level := ""
@export var boss_id := "ash_king"
## 次のステージの入口の「戻る門」から来たとき、この名前を目印に ここへ出る
var door_id := "boss_exit"


func _ready() -> void:
	super._ready()
	prompt = "先へ進む"
	add_to_group("passages")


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
		# ワールドの最後の扉：ワールドを選ぶ画面を出す
		Game.banner.emit("ワールドの道が開いた", "かがり火からも ワールドを選べる", Color(1.0, 0.85, 0.5))
		Game.open_world_map()
