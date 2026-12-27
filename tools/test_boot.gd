extends Node
## テスト用の入口。シーンが切りかわっても残るように、実行役を root に付ける。


func _ready() -> void:
	var runner := Node.new()
	runner.name = "TestRunner"
	runner.set_script(load("res://tools/test_runner.gd"))
	get_tree().root.add_child.call_deferred(runner)
