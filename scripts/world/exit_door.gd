extends Interactable
## ステージの出口の大きな門。ボスを倒すと開いて、光がもれる。
## next_level にステージのシーンを入れると、そこへ進む。空なら（ワールドの最後）ワールドを選ぶ画面を出す。

@export_file("*.tscn") var next_level := ""
@export var boss_id := "ash_king"
@export var look := ""              ## "bridge"＝門の絵は出さず、橋のたもと（森の終わり）。倒すまで 霧でかすむ
## 次のステージの入口の「戻る門」から来たとき、この名前を目印に ここへ出る
var door_id := "boss_exit"

const SHUT := preload("res://assets/props/gate_exit.tres")
const OPEN := preload("res://assets/props/gate_exit_open.tres")
var _open := false


func _ready() -> void:
	super._ready()
	prompt = "橋をわたる" if look == "bridge" else "先へ進む"
	add_to_group("passages")
	_open = can_interact()
	_show()


func can_interact() -> bool:
	return boss_id == "" or Game.defeated_bosses.has(boss_id)


func _process(_delta: float) -> void:
	if _open != can_interact():
		_open = not _open
		_show()
		if _open:
			Game.sfx("clang", -4.0, 0.0)


func _show() -> void:
	if look == "bridge":
		$Sprite.visible = false
		$Glow.visible = false
		$Light.visible = false
		return
	$Sprite.texture = OPEN if _open else SHUT
	$Glow.visible = _open
	$Light.visible = _open


func interact(_player: Player) -> void:
	if next_level != "" and not Game.stage_open(next_level):      # 先のステージは いまのデータに無い
		Game.banner.emit("つづきは ただいま作り直し中", "お城の中は 少し待ってね", Color(1.0, 0.85, 0.5))
	elif next_level != "":
		Game.level_path = next_level
		Game.checkpoint_id = ""
		Game.arrive_door = ""
		Game.save_game()
		Game.move_stage(self)
	else:
		# ワールドの最後の扉：ワールドを選ぶ画面を出す
		Game.banner.emit("ワールドの道が開いた", "かがり火からも ワールドを選べる", Color(1.0, 0.85, 0.5))
		Game.open_world_map()
