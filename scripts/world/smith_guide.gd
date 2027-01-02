class_name SmithGuide
extends Node2D
## はじめて鍛冶場へ来た時の案内。鍛冶屋が呼ぶ → 上に矢じりが出る → 話すと 錬成の画面（smith_menu.gd が 骨の剣へ みちびく）
## → できたら 出口を さす。blacksmith.gd が置く（親＝鍛冶屋）

var _t := 0.0
var _said := false
var _out := false            # 剣ができて、出口をさしている


func _ready() -> void:
	z_index = 30
	_call()


func _call() -> void:
	while Game.mover != null and Game.mover.busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	var p := get_tree().get_first_node_in_group("player") as Player
	while p == null or not p.controllable:
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group("player") as Player
	await _talk(p, [
		"来たか。わしが この鍛冶場の主だ。\nその なまくらでは、いばらは 切れん。",
		"拾った骨を 持って、こっちへ 来い。\n骨の剣の 打ち方を 教えてやる。"])
	_said = true


func _talk(p: Player, lines: Array) -> void:
	p.controllable = false
	p.velocity.x = 0.0
	await TalkBox.say(get_tree().current_scene, "鍛冶屋", lines)
	p.controllable = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _said and not _out and not Game.first_sword_quest() and not get_tree().paused:
		_out = true
		var p := get_tree().get_first_node_in_group("player") as Player
		await _talk(p, ["いい 剣だ。骨の刃は、怨みの いばらに よく効く。", "右手に 持ったな。扉から 篝火へもどって、\nいばらを 切りはらえ。"])


func _draw() -> void:
	if not _said or TalkBox.open > 0 or get_tree().paused:
		return
	var at := Vector2(0, -74)
	if _out:
		var door := get_tree().current_scene.find_child("SmithExit", true, false) as Node2D
		if door == null:
			return
		at = door.global_position - global_position + Vector2(0, -62)
	# 上下にゆれる 金の矢じりと、みじかい言葉
	at.y += sin(_t * 4.0) * 2.5
	var label := "外へ もどる" if _out else "話しかける"
	var w := UiSkin.width(label, UiSkin.FS_S)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.07, 0.9)
	sb.border_color = UiSkin.C_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	draw_style_box(sb, Rect2(at.x - w * 0.5 - 8.0, at.y - 17.0, w + 16.0, 16.0))
	UiSkin.text(self, at + Vector2(-w * 0.5, -17.0), label, UiSkin.C_KEY, UiSkin.FS_S, 0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 2), at + Vector2(7, 2), at + Vector2(0, 11)]), Color(0.05, 0.04, 0.07))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 2), at + Vector2(5, 2), at + Vector2(0, 9)]), UiSkin.C_KEY)
