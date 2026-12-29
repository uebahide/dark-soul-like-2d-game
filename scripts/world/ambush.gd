extends Area2D
## 待ちぶせ。主人公がこの範囲に入ると、かくれていた敵が いっせいに出てくる。
## かくれる敵は、同じ名前のグループ（group_name）に入れておく。
## かがり火で休む・やられる とステージを読みなおすので、敵はまた かくれる。

@export var group_name := ""            ## かくれる敵のグループの名前
@export var text := "待ちぶせだ！"       ## 出てきたとき、主人公の頭の上に出す文字（空なら出さない）
@export var rise_time := 0.45           ## 出てきてから動きだすまでの秒数（この間は たがいに当たらない）

var _done := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2       # 主人公だけを見る
	body_entered.connect(_on_body)
	_hide_all.call_deferred()


func _hide_all() -> void:
	for e in get_tree().get_nodes_in_group(group_name):
		e.visible = false
		e.process_mode = Node.PROCESS_MODE_DISABLED


func _on_body(body: Node) -> void:
	if _done or not body is Player:
		return
	_done = true
	Game.sfx("roar", -10.0)
	(body as Player).shake(3.0)
	if text != "":
		(body as Player).pop_text(text, Color(1.0, 0.5, 0.4))
	for e in get_tree().get_nodes_in_group(group_name):
		if not is_instance_valid(e):
			continue
		var n := e as Node2D
		n.visible = true
		n.modulate.a = 0.0
		var y := n.position.y
		n.position.y = y + 10.0          # 地面の下から、せり上がる
		var tw := create_tween()        # 敵は止めてあるので、この待ちぶせ自身が動かす
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(n, "modulate:a", 1.0, rise_time)
		tw.parallel().tween_property(n, "position:y", y, rise_time)
		tw.tween_callback(func() -> void: n.process_mode = Node.PROCESS_MODE_INHERIT)
