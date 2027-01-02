extends Interactable
## 鍛冶屋。話しかけると、錬成の画面が開く。


func _ready() -> void:
	super._ready()
	prompt = "鍛冶屋に 錬成を頼む"
	if Game.first_sword_quest():      # はじめての時は、案内がつく
		add_child(SmithGuide.new())


func interact(player: Player) -> void:
	# はじめの骨の剣に 足りない分は、鍛冶屋が わけてくれる（先へ進めなくならないように）
	var short := Game.first_sword_short()
	if not short.is_empty() and Game.forge_open():
		var money := int(short.get("gold", 0))
		short.erase("gold")
		Game.give_loot(short, money)
		player.controllable = false      # 話している間の E で、もう一度 話しかけないように
		player.velocity.x = 0.0
		await TalkBox.say(get_tree().current_scene, "鍛冶屋", ["骨と金が 足りんな。\nまあいい、はじめの1本だ。足りん分は 持っていけ。"])
		player.controllable = true
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/smith_menu.gd"))
	get_tree().current_scene.add_child(menu)
