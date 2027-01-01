class_name SideWay
extends Interactable
## 背景の小道の入口・ほら穴の入口。調べると、ステージ移動と同じ 丸く閉じて開く画面で、同じステージの中の別の場所（target の SideWay の前）に出る。行き来できる。
## ユーザーが選んだ「案1 小道の入口を調べて奥へ」と「案3 崖の横穴やほら穴に入る」（2027-01-01）。
## 入口の絵は 地面の絵に描きこんである（tools/art3d/nature3.py の SIDES・CAVES）。ここは動きだけ。
## ユーザー（2027-01-01 22:05）「小道に消える見え方があまりカッコよくないので、ステージ移動の時と同じ画面遷移でいい」→ 画面は stage_move.gd の hop

@export var way_id := ""
@export var target := ""
@export var label := "奥へ進む"
@export var view := Rect2()         ## この入口の前に出たときの カメラの範囲。空なら ふつうの範囲（level.gd）


func _ready() -> void:
	super._ready()
	add_to_group("side_ways")


func get_prompt() -> String:
	return label


func can_interact() -> bool:
	return Game.mover == null or not Game.mover.busy


func interact(p: Player) -> void:
	if not can_interact():
		return
	for w in get_tree().get_nodes_in_group("side_ways"):
		if w.way_id == target:
			Game.sfx("step_armor1", -6.0)
			Game.move_inside(self, _arrive.bind(p, w))
			return


## 画面が まっ暗な間に、主人公とカメラを 出口の前へ
func _arrive(p: Player, to: SideWay) -> void:
	p.velocity = Vector2.ZERO
	p.global_position = to.global_position + Vector2(0, -1)
	p.last_safe_pos = p.global_position
	p.cut_walk(p.global_position.x)
	var level := get_tree().current_scene as Level
	if level == null:
		level = owner as Level
	if level != null:
		p.camera.set_limits(to.view if to.view.has_area() else level.main_bounds())
	p.camera.reset_smoothing()
