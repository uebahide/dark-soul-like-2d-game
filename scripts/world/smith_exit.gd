extends Interactable
## 錬成所の出口。入ってきた かがり火の前にもどる。


func _ready() -> void:
	super._ready()
	prompt = "かがり火へ もどる"


func interact(_player: Player) -> void:
	var back := Game.smith_return_level
	if back == "" or not ResourceLoader.exists(back):
		back = Game.FIRST_LEVEL
	Game.level_path = back
	Game.checkpoint_id = Game.smith_return_bonfire
	Game.arrive_door = ""
	Game.save_game()
	Game.move_stage(self, false)
