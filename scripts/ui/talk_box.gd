class_name TalkBox
extends CanvasLayer
## 人の声や語りを、画面の下の札に1つずつ出す。E・A で次へ（字が出ている途中なら ぜんぶ出す）。
## 使い方：await TalkBox.say(親, "鍛冶屋の声", ["1つめ", "2つめ"], 行が変わるときに呼ぶ関数)

signal done

static var open := 0           ## いま出ている数（tutor.gd が この間は窓を出さない）

const SPEED := 30.0            ## 1秒に出る字の数
const BOX := Rect2(70, 196, 340, 58)

var who := ""
var lines: Array = []
var on_line := Callable()      ## 何番めの言葉かを渡して呼ぶ（カメラを動かす など）
var _i := -1
var _t := 0.0
var _a := 0.0
var _ending := false
var _c: Control


static func say(parent: Node, name_: String, list: Array, each := Callable()) -> void:
	var b := TalkBox.new()
	b.who = name_
	b.lines = list
	b.on_line = each
	parent.add_child(b)
	await b.done


func _exit_tree() -> void:
	open -= 1


func _ready() -> void:
	open += 1
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = Control.new()
	_c.size = Vector2(480, 270)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_paint)
	add_child(_c)
	_next()


func _next() -> void:
	_i += 1
	_t = 0.0
	if _i >= lines.size():
		_ending = true
		return
	if on_line.is_valid():
		on_line.call(_i)


func _process(delta: float) -> void:
	_t += delta
	_a = move_toward(_a, 0.0 if _ending else 1.0, delta * 5.0)
	if _ending and _a <= 0.0:
		done.emit()
		queue_free()
		return
	_c.queue_redraw()
	if _ending or _t < 0.15:
		return
	if ["interact", "attack", "ui_accept"].any(func(k): return Input.is_action_just_pressed(k)):
		if _t * SPEED < lines[_i].length():
			_t = 1000.0
		else:
			Game.sfx("ui", -10.0)
			_next()


func _paint() -> void:
	# 上下の黒い帯（映画のように）
	_c.draw_rect(Rect2(0, 0, 480, 22.0 * _a), Color(0, 0, 0, 0.92))
	_c.draw_rect(Rect2(0, 270 - 22.0 * _a, 480, 22.0 * _a), Color(0, 0, 0, 0.92))
	var text: String = lines[mini(_i, lines.size() - 1)]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.055, 0.93 * _a)
	sb.border_color = Color(0.72, 0.58, 0.34, _a)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.anti_aliasing_size = 0.4
	_c.draw_style_box(sb, BOX)
	var w := UiSkin.width(who, UiSkin.FS_S)
	_c.draw_rect(Rect2(BOX.position + Vector2(10, -7), Vector2(w + 12, 14)), Color(0.035, 0.03, 0.055, _a))
	UiSkin.text(_c, BOX.position + Vector2(16, -9), who, Color(UiSkin.C_GOLD, _a), UiSkin.FS_S, 0)
	var left := text.length() if _ending else int(_t * SPEED)
	var y := BOX.position.y + 8.0
	for line in text.split("\n"):
		UiSkin.text(_c, Vector2(BOX.position.x + 16, y), line.left(maxi(0, left)), Color(0.94, 0.91, 0.85, _a), UiSkin.FS, 0)
		left -= line.length() + 1
		y += 19.0
	if _t * SPEED >= text.length() and not _ending:
		UiSkin.button(_c, BOX.end + Vector2(-64, -9), "E", "つぎへ" if _i < lines.size() - 1 else "とじる", false, UiSkin.FS_S, "ok")
