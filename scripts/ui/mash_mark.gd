class_name MashMark
extends Node2D
## つかまれた時の「A 連打！」のしるし。主人公の頭の上に、押されて へこむ攻撃のボタンと、あとどれくらいかの輪を出す。
## つかんでいる側が、つかんでいる間 毎フレーム MashMark.tell(主人公, 進みぐあい 0〜1) を呼ぶ。呼ばなくなると消える

const SIZE := 24.0             ## ボタンの大きさ
const UP := 64.0               ## 足もとから どれだけ上に出すか
const BEAT := 7.0              ## 1秒に 何回 押す動きを見せるか

static var _now: MashMark = null
var _who: Node2D
var _ratio := 0.0
var _keep := 0.0
var _a := 0.0
var _t := 0.0
var _pop := 0.0


static func tell(who: Node2D, ratio: float) -> void:
	if not is_instance_valid(_now):
		_now = MashMark.new()
		_now.z_index = 50
		_now.process_mode = Node.PROCESS_MODE_PAUSABLE
		who.get_parent().add_child(_now)
	if ratio > _now._ratio:
		_now._pop = 1.0
	_now._who = who
	_now._ratio = clampf(ratio, 0.0, 1.0)
	_now._keep = 0.12


func _process(delta: float) -> void:
	_t += delta
	_keep -= delta
	_pop = maxf(0.0, _pop - delta * 7.0)
	_a = move_toward(_a, 1.0 if _keep > 0.0 else 0.0, delta * 9.0)
	if _a <= 0.0 or not is_instance_valid(_who):
		queue_free()
		return
	global_position = (_who.global_position + Vector2(0, -UP)).round()
	queue_redraw()


func _draw() -> void:
	var down := maxf(0.0, sin(_t * TAU * BEAT))          # 押されて へこむ
	var r := SIZE * 0.5 * (1.0 - 0.14 * down + 0.22 * _pop)
	var c := Vector2(0, down * 1.5)
	# 外へ広がる輪（押せ、の合図）
	var w := fmod(_t * 2.2, 1.0)
	draw_arc(Vector2.ZERO, SIZE * 0.5 + 3.0 + w * 9.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.45, (1.0 - w) * 0.7 * _a), 1.2, true)
	# 進みぐあいの輪
	draw_circle(c, r + 3.4, Color(0.05, 0.04, 0.07, 0.85 * _a), true, -1.0, true)
	draw_arc(c, r + 1.9, 0.0, TAU, 40, Color(0.35, 0.32, 0.36, _a), 2.2, true)
	draw_arc(c, r + 1.9, -PI * 0.5, -PI * 0.5 + TAU * _ratio, 40, Color(0.55, 1.0, 0.5, _a), 2.4, true)
	draw_texture_rect(UiSkin.button_art("attack"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.5, 1.35, 1.15, _a) if down > 0.5 else Color(1, 1, 1, _a))
	# 札
	var f := UiSkin._f()
	var key := "A"
	var word := "連打！"
	var kw := f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var ww := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var total := kw + ww + 11.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.06, 0.05, 0.95 * _a)
	sb.border_color = Color(1.0, 0.62, 0.40, _a)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.anti_aliasing_size = 0.4
	var left := -total * 0.5
	draw_style_box(sb, Rect2(left, r - 1.0, total, 14.0))
	draw_string(f, Vector2(left + 4.0, r + 10.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.89, 0.6, _a))
	draw_string(f, Vector2(left + 7.0 + kw, r + 9.7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, _a))
