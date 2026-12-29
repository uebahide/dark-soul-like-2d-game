extends "res://tools/test_runner.gd"
## 装備・錬成のテスト。【装備・錬成担当のファイル】
## 使い方は本体と同じ：godot --path . res://tools/test.tscn -- <シナリオ名>
## test_runner.gd の道具（wait・shot・tap・hold・press・player など）がそのまま使える。
## 錬成メニュー全体のテストは test_runner.gd の forge（`-- forge inv` で持ち物の画面）。
## ここに func ◯◯() -> void: を足すと、その名前がシナリオになる。最後に get_tree().quit() を呼ぶ。


## 見本：データのそろい方を調べる（名前・星・アイコン・材料がそろっているか）
func items_check() -> void:
	var bad := []
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if not ResourceLoader.exists("res://assets/icons/%s.png" % id) or String(it["name"]).length() > 8 or it["mats"].size() > 5:
			bad.append(id)
		if it.has("form") and not ResourceLoader.exists("res://assets/sprites/hero/%s.png" % it["form"]):
			bad.append(id + ":form " + it["form"])
		for m in it["mats"]:
			if not Game.MATERIALS.has(m):
				bad.append(id + ":" + m)
	for id in Game.REFINED:
		if not Game.MATERIALS.has(id) or not Game.RARITY.has(id) or not ResourceLoader.exists("res://assets/icons/%s.png" % id):
			bad.append(id)
	print("ITEMS CHECK equipment=", Game.EQUIPMENT.size(), " refined=", Game.REFINED.size(), " bad=", bad)
	get_tree().quit()


## 第2・第3ワールドの武器を1本ずつ持って、突くところを写真にとる。
## `-- weapon_shapes coral_sword,sea_trident` のように武器を選べる（写真は1枚10秒ほどかかるので、分けて同時に回すと早い）
func weapon_shapes() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[1].split(",") if args.size() > 1 else PackedStringArray()
	await start_level()
	var p := player()
	p.set_physics_process(false)
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if it["slot"] != "weapon" or it.get("form", "") != id or (not only.is_empty() and id not in only):
			continue
		Game.equipped = {"weapon": id}
		Game.equipment_changed.emit()
		p.sprite.play("attack3")
		p.sprite.pause()
		p.sprite.frame = 3
		await shot("w_" + id)
	get_tree().quit()
