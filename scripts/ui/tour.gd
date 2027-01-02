class_name Tour
extends CanvasLayer
## 画面の見方：まわりを暗くして、見てほしい所だけ明るく囲み、言葉の札を1つずつ出す。E で次へ、左で前へ。
## 使うのは かがり火の画面（level_screen.gd）。錬成の画面（smith_menu.gd）は 絵の paint だけ使う。
## steps の1つ＝[明るくする所（Rect2）のならび, 言葉（行）のならび, 札の左上]

signal moved(n: int)      ## n 番めに来た（後ろの画面を変えたい時）
signal finished

const WAIT := 0.35        ## 出てすぐの 連打を受けない秒

var who := ""
var steps: Array = []
var n := 0
var _t := 0.0
var _no := 0.0
var _c: Control


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = Control.new()
	_c.size = Vector2(480, 270)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(func():
		if n < steps.size():
			paint(_c, steps[n][0], steps[n][1], steps[n][2], who, _t, n, steps.size(), _no > 0.0))
	add_child(_c)


func _process(delta: float) -> void:
	_t += delta
	_no = maxf(0.0, _no - delta)
	_c.queue_redraw()


## キーを1つ受けとる（持ち主の画面が わたす）
func press(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed() or _t < WAIT:
		return
	if event.is_action_pressed("ui_left") and n > 0:
		_go(n - 1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		_go(n + 1)
	else:
		_no = 0.5
		Game.sfx("ui", -6.0, 0.0)


func _go(to: int) -> void:
	n = to
	_t = 0.0
	Game.sfx("ui", -8.0)
	if n >= steps.size():
		finished.emit()
		queue_free()
	else:
		moved.emit(n)


## 明るい所を のこして暗くする（横の帯に分けて、その中の すきまだけを ぬる）
static func shade(c: CanvasItem, holes: Array, a: float) -> void:
	var dark := Color(0.01, 0.01, 0.02, 0.66 * a)
	var ys := [0.0, 270.0]
	for h: Rect2 in holes:
		ys.append_array([h.position.y, minf(h.end.y, 270.0)])
	ys.sort()
	for i in ys.size() - 1:
		if ys[i + 1] - ys[i] < 0.01:
			continue
		var mid: float = (ys[i] + ys[i + 1]) * 0.5
		var spans := holes.filter(func(h): return h.position.y < mid and h.end.y > mid)
		spans.sort_custom(func(p, q): return p.position.x < q.position.x)
		var x := 0.0
		for h: Rect2 in spans:
			c.draw_rect(Rect2(x, ys[i], maxf(0.0, h.position.x - x), ys[i + 1] - ys[i]), dark)
			x = h.end.x
		c.draw_rect(Rect2(x, ys[i], 480.0 - x, ys[i + 1] - ys[i]), dark)


## 言葉の札（左上に 話す人の名前）
static func card(c: CanvasItem, box: Rect2, name_: String, words: Array, a: float, bad := false) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.055, 0.97 * a)
	sb.border_color = Color(1.0, 0.45, 0.35, a) if bad else Color(0.72, 0.58, 0.34, a)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	c.draw_style_box(sb, box)
	var w := UiSkin.width(name_, UiSkin.FS_S)
	c.draw_rect(Rect2(box.position + Vector2(8, -6), Vector2(w + 10, 12)), Color(0.035, 0.03, 0.055, a))
	UiSkin.text(c, box.position + Vector2(13, -9), name_, Color(UiSkin.C_GOLD, a), UiSkin.FS_S, 0)
	for i in words.size():
		UiSkin.text(c, box.position + Vector2(12, 8 + i * 18), words[i], Color(0.94, 0.91, 0.85, a), UiSkin.FS_S, 0)


static func paint(c: CanvasItem, holes: Array, words: Array, at: Vector2, name_: String, t: float, i: int, total: int, bad: bool) -> void:
	var a := clampf(t * 4.0, 0.0, 1.0)
	shade(c, holes, a)
	for h: Rect2 in holes:
		c.draw_rect(h.grow(1.0), Color(1.0, 0.80, 0.40, a * (0.6 + 0.4 * sin(t * 5.0))), false, 3.0 if bad else 1.5)
	var wide := 0.0
	for line in words:
		wide = maxf(wide, UiSkin.width(line, UiSkin.FS_S) + (34.0 if line == words[0] else 0.0))      # 1行目の右は「1／8」
	var box := Rect2(at, Vector2(maxf(wide + 24.0, 150.0), 22.0 + words.size() * 18.0))
	card(c, box, name_, words, a, bad)
	var bx := box.end.x - UiSkin.button_width("E", "つぎへ") - 4.0
	UiSkin.button(c, Vector2(bx, box.end.y - 9), "E", "つぎへ", t > WAIT, UiSkin.FS_S, "ok")
	if i > 0:
		UiSkin.button(c, Vector2(bx - UiSkin.button_width("←", "まえへ") - 5.0, box.end.y - 9), "←", "まえへ", false, UiSkin.FS_S, "lr")
	var s := "%d／%d" % [i + 1, total]
	UiSkin.text(c, Vector2(box.end.x - 10 - UiSkin.width(s, UiSkin.FS_S), box.position.y + 1), s, Color(UiSkin.C_GOLD, 0.8 * a), UiSkin.FS_S, 0)
