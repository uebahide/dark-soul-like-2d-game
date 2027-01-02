extends Node
## テスト用の入口。シーンが切りかわっても残るように、実行役を root に付ける。
## シナリオ（テストの名前）は5つのファイルに分かれている。名前で自動的に選ぶ：
##   tools/test_runner.gd   … 本体のテストと、共通の道具（wait・shot・tap など）
##   tools/test_monsters.gd … 敵とボスのテスト【モンスター担当】
##   tools/test_items.gd    … 装備・錬成のテスト【装備・錬成担当】
##   tools/test_stages.gd   … ステージのテスト【ステージ担当】
##   tools/test_dev.gd      … 開発室と開発パネルのテスト【開発室担当】


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scenario: String = args[0] if args.size() > 0 else ""
	var file := "res://tools/test_runner.gd"
	for f in ["res://tools/test_monsters.gd", "res://tools/test_items.gd", "res://tools/test_stages.gd", "res://tools/test_dev.gd"]:
		for m in (load(f) as Script).get_script_method_list():
			if m["name"] == scenario:
				file = f
	if scenario == "film":         # 操作の説明の動画を写す（tools/film.sh）
		file = "res://tools/film.gd"
	Enemy.wits_on = false          # 敵の気まぐれな かけひきを切って、いつも同じ結果にする（enemy.gd）
	Tutor.quiet = true             # 初めての時の説明の窓は、テストでは出さない（tutor_look で ためす）
	var runner := Node.new()
	runner.name = "TestRunner"
	runner.set_script(load(file))
	get_tree().root.add_child.call_deferred(runner)
