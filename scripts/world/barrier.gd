class_name Barrier
extends StaticBody2D
## サブ武器や魔法でひらく かべ（幅2マス・高さ3マス）。一度ひらくと、ずっと開いたまま。
## kind："vines"＝つた（火か刃で切れる：たいまつ・火の玉・火の矢・ばくだん・投げナイフ・ブーメラン）
##       "crack"＝ひびのかべ（ばくだん・ハンマーでこわれる）
##       "gate" ＝的（まと）でひらく格子。同じ link の的（shot_target.gd）を撃つと開く

@export_enum("vines", "crack", "gate") var kind := "vines"
@export var barrier_id := ""     ## ゲーム全体で重ならない名前
@export var link := ""           ## kind が "gate" のとき、つながっている的の名前

const HINTS := {
	"vines": ["つたのかべ", "火か刃物なら 切れそうだ（たいまつ・火の玉・投げナイフなど）"],
	"crack": ["ひびのかべ", "ばくだんか ハンマーなら こわせそうだ"],
	"gate": ["格子のとびら", "近くの的（まと）を 弓などで撃つと開く"],
}
var _hint_wait := 0.0


func _ready() -> void:
	if kind == "gate":
		add_to_group("switch_gates")
		barrier_id = link
	if Game.collected.has(barrier_id):
		queue_free()


func _process(delta: float) -> void:
	_hint_wait -= delta
	if kind == "vines":          # 灯した松明で近づくと 燃える
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and p.tools.torch_lit and absf(p.global_position.x - global_position.x) < 32.0 and absf(p.global_position.y - global_position.y) < 40.0:
			fire_hit()


func fire_hit() -> void:
	if kind == "vines":
		_break("つたが 焼けおちた")


func knife_hit() -> void:
	if kind == "vines":
		_break("つたを 切りはらった")


func bomb_hit() -> void:
	if kind == "crack":
		_break("かべが くずれた")


func hammer_hit() -> void:
	bomb_hit()


## 的が撃たれたときに呼ばれる
func open() -> void:
	Game.sfx("clang", -2.0, 0.0)
	queue_free()


func _break(text: String) -> void:
	if is_queued_for_deletion():
		return
	Game.collected.append(barrier_id)
	Game.save_game()
	Game.sfx("slam", -2.0)
	Game.banner.emit(text, "", Color(1.0, 0.85, 0.5))
	queue_free()


## 剣でたたいたとき：こわれない。何が要るかを教える
func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _hint_wait <= 0.0:
		_hint_wait = 5.0
		Game.sfx("clang", -6.0)
		Game.banner.emit(HINTS[kind][0], HINTS[kind][1], Color(0.8, 0.9, 1.0))
	return false


func _draw() -> void:
	var r := Rect2(-16, -48, 32, 48)
	match kind:
		"vines":
			draw_rect(r, Color(0.08, 0.16, 0.1, 0.85))
			for i in 6:
				var x := -14.0 + i * 5.6
				var pts := PackedVector2Array()
				for k in 9:
					pts.append(Vector2(x + sin(k * 1.3 + i * 2.0) * 3.0, -48.0 + k * 6.0))
				draw_polyline(pts, Color(0.2, 0.5, 0.25) if i % 2 == 0 else Color(0.14, 0.38, 0.2), 2.5)
			for i in 7:
				draw_circle(Vector2(-12.0 + (i * 37 % 25), -44.0 + (i * 53 % 40)), 2.0, Color(0.45, 0.75, 0.35))
		"crack":
			draw_rect(r, Color(0.36, 0.34, 0.4))
			draw_rect(r, Color(0.2, 0.19, 0.24), false, 2.0)
			draw_polyline([Vector2(-10, -46), Vector2(-3, -34), Vector2(-8, -24), Vector2(2, -14), Vector2(-4, -2)], Color(0.1, 0.09, 0.12), 2.0)
			draw_polyline([Vector2(-3, -34), Vector2(8, -30), Vector2(12, -20)], Color(0.1, 0.09, 0.12), 1.5)
			draw_polyline([Vector2(2, -14), Vector2(11, -8)], Color(0.1, 0.09, 0.12), 1.5)
		"gate":
			for i in 5:
				draw_rect(Rect2(-14.0 + i * 6.5, -48, 3, 48), Color(0.5, 0.52, 0.6))
			for y in [-40, -22, -6]:
				draw_rect(Rect2(-16, y, 32, 3), Color(0.38, 0.4, 0.48))
