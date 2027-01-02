extends Interactable
## 錬成所の出口。入ってきた かがり火の前にもどる。


func _ready() -> void:
	super._ready()
	prompt = "かがり火へ もどる"


func interact(player: Player) -> void:
	if Game.first_sword_quest():      # 骨の剣ができるまで、外へは出られない（smith_guide.gd）
		Game.sfx("ui", -4.0, 0.0)
		player.controllable = false
		player.velocity.x = 0.0
		await TalkBox.say(get_tree().current_scene, "鍛冶屋", ["待て。その剣で いばらに いどむ気か。\n骨の剣を 打ってからに しろ。"])
		player.controllable = true
		return
	var back := Game.smith_return_level
	if back == "" or not ResourceLoader.exists(back):
		back = Game.FIRST_LEVEL
	Game.level_path = back
	Game.checkpoint_id = Game.smith_return_bonfire
	Game.arrive_door = ""
	Game.save_game()
	Game.move_stage(self, false)
