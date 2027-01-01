class_name SideWay
extends Interactable
## 背景の小道の入口・ほら穴の入口。調べると、主人公が奥へ歩いて消え、同じステージの中の別の場所（target の SideWay の前）に出る。行き来できる。
## ユーザーが選んだ「案1 小道の入口を調べて奥へ」と「案3 崖の横穴やほら穴に入る」（2027-01-01）。
## 入口の絵は 地面の絵に描きこんである（tools/art3d/nature3.py の SIDES・CAVES）。ここは動きだけ。

@export var way_id := ""
@export var target := ""
@export var label := "奥へ進む"
@export var deep := 20.0            ## 奥へ歩くとき、何ドット上へ（＝奥へ）動くか
@export var view := Rect2()         ## この入口の前に出たときの カメラの範囲。空なら ふつうの範囲（level.gd）

const WALK := 0.75                  ## 奥へ歩く秒
const DARK := 0.28                  ## 暗くなる・明るくなる秒

static var busy := false


func _ready() -> void:
	super._ready()
	add_to_group("side_ways")
	busy = false


func get_prompt() -> String:
	return label


func can_interact() -> bool:
	return not busy


func interact(p: Player) -> void:
	if busy:
		return
	var to: SideWay = null
	for w in get_tree().get_nodes_in_group("side_ways"):
		if w.way_id == target:
			to = w
	if to == null:
		return
	busy = true
	p.cut_walk(global_position.x)
	var vis: Node2D = p.get_node("Visuals")
	var veil := _veil()
	var base := vis.position
	var size := vis.scale
	# 入口のまん前まで歩いてから、奥へ（小さく・暗く）
	for i in 40:
		if absf(p.global_position.x - global_position.x) < 3.0 or not is_inside_tree():
			break
		await get_tree().physics_frame
	Game.sfx("step_armor1", -6.0)
	var t := create_tween().set_parallel()
	t.tween_property(vis, "position", base + Vector2(0, -deep), WALK)
	t.tween_property(vis, "scale", size * 0.80, WALK)
	t.tween_property(vis, "modulate", Color(0.25, 0.25, 0.34, 0.0), WALK).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(veil, "color:a", 1.0, DARK).set_delay(WALK - DARK)
	await t.finished
	# 出口の前へ
	p.velocity = Vector2.ZERO
	p.global_position = to.global_position + Vector2(0, -1)
	p.last_safe_pos = p.global_position
	p._cut_x = p.global_position.x
	var level := get_tree().current_scene as Level
	if level == null:
		level = owner as Level
	if level != null:
		p.camera.set_limits(to.view if to.view.has_area() else level.main_bounds())
	p.camera.reset_smoothing()
	vis.position = base + Vector2(0, -to.deep)
	await get_tree().create_timer(0.15).timeout
	Game.sfx("step_armor2", -6.0)
	t = create_tween().set_parallel()
	t.tween_property(veil, "color:a", 0.0, DARK)
	t.tween_property(vis, "position", base, WALK * 0.8)
	t.tween_property(vis, "scale", size, WALK * 0.8)
	t.tween_property(vis, "modulate", Color.WHITE, WALK * 0.6)
	await t.finished
	veil.get_parent().queue_free()
	p.cut_end()
	busy = false


func _veil() -> ColorRect:
	var l := CanvasLayer.new()
	l.layer = 70
	var r := ColorRect.new()
	r.color = Color(0.02, 0.02, 0.04, 0.0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(r)
	add_child(l)
	return r
