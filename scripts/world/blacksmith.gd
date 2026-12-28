extends Interactable
## 鍛冶屋。話しかけると、錬成の画面が開く。


func _ready() -> void:
	super._ready()
	prompt = "鍛冶屋に 錬成を頼む"


func interact(_player: Player) -> void:
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/smith_menu.gd"))
	get_tree().current_scene.add_child(menu)
