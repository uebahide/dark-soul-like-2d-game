extends Interactable
## 鍛冶屋。話しかけると、錬成の画面が開く。


func _ready() -> void:
	super._ready()
	prompt = "鍛冶屋に 錬成を頼む"


func interact(_player: Player) -> void:
	# はじめの骨の剣に 足りない分は、鍛冶屋が わけてくれる（ほかの物を作って 素材を使いきっても、先へ進めなくならないように）
	var short := Game.first_sword_short()
	if not short.is_empty() and Game.forge_open():
		var money := int(short.get("gold", 0))
		short.erase("gold")
		Game.give_loot(short, money)
		Game.banner.emit("骨とお金を わけてもらった", "「まずは 骨の剣だ。足りん分は 持っていけ」", Color(1.0, 0.86, 0.55))
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/smith_menu.gd"))
	get_tree().current_scene.add_child(menu)
