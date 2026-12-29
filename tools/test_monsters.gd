extends "res://tools/test_runner.gd"
## 敵とボスのテスト。【モンスター担当のファイル】
## 使い方は本体と同じ：godot --path . res://tools/test.tscn -- <シナリオ名>
## test_runner.gd の道具（wait・shot・tap・hold・press・tele・player・load_stage・load_world）がそのまま使える。
## ここに func ◯◯() -> void: を足すと、その名前がシナリオになる。最後に get_tree().quit() を呼ぶ。


## 見本：開発者の部屋に敵を1体出して、画像をとる
func monster_sample() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var e: Node2D = load("res://scenes/enemies/skeleton.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(70, -4)
	await wait(1.0)
	await shot("monster_sample")
	print("MONSTER SAMPLE DONE hp=", e.get("hp"))
	get_tree().quit()
