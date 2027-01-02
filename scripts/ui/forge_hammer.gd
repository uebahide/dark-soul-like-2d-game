class_name ForgeHammer
extends Control
## 錬成所のハンマー打ち。しまっていく輪が、緑の輪に重なったときに E を押す。3回。【装備・錬成担当のファイル】
## 輪は、途中で止まる・もどる・急に速くなる（_make_path）。3打とも ぴったりで会心。
## 終わると done を出す。grade は打った結果（-1 全部外した・0 外した打がある・1 まずまず・2 会心）。作るときは必ず作れる。打ち直しは下がったり壊れたりする（Game.reforge_result）。
## 1打目の前に D を押すと、やめる（canceled）。

signal done(grade: int)
signal canceled

const HITS := 3
const RING := 24.0                         # 緑の輪の大きさ
const FROM := 74.0                         # 輪の はじめの大きさ
const SPEED: Array[float] = [62.0, 70.0, 78.0]   # 輪が重なる時の速さ（ドット/秒。1打ごとに速くなる）
const PERFECT := 3.1                       # ずれがこれより小さければ ぴったり（ドット。約0.045秒）
const GOOD := 8.0
const C_HOT := Color(1.0, 0.5, 0.16)
const C_OK := Color(0.62, 1.0, 0.55)
const C_GOLD := Color(0.95, 0.78, 0.4)
const AT := Vector2(240, 122)

var icon: Texture2D
var title := ""
var before := -9           # 打ち直しのとき、いまの出来ばえ。-9 は 新しく作るとき
var price := ""            # 打ち直しの値段（字で出す）
var results := {}          # 打った結果（-1〜2）ごとの、できあがりの出来ばえ（Game.BROKEN は 壊れる）
var _path: Array = []      # いまの輪の動き [[秒, 行き先の大きさ], …]
var _last_trick := 0
var _n := 0                 # 何打目か
var _t := -0.45             # 輪の時計（マイナスの間は 待つ）
var _marks: Array[int] = [] # 打った結果 0・1・2
var _swing := 1.0           # ハンマーの動き（0＝打った瞬間）
var _shake := 0.0
var _word := ""
var _word_t := 0.0
var _sparks: Array = []     # [位置, 速さ, のこり秒, 色]
var _end := -1.0            # 仕上げの時計
var _hammer: Texture2D = load("res://assets/icons/sub_hammer.png")


func _ready() -> void:
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_path()


## 輪の動きを決める。1打目はすなお。2打目からは、止まる・もどる・ゆっくりから急に、のどれか（同じ物は続かない）
func _make_path() -> void:
	var v := SPEED[mini(_n, HITS - 1)]
	var trick := 0
	if _n > 0:
		trick = [1, 2, 3].filter(func(k): return k != _last_trick).pick_random()
	_last_trick = trick
	var turn := randf_range(42.0, 56.0)      # しかけが起きる大きさ
	match trick:
		1: _path = [[(FROM - turn) / v, turn], [randf_range(0.22, 0.55), turn]]
		2: _path = [[(FROM - turn) / v, turn], [0.22, turn + 14.0], [0.1, turn + 14.0]]
		3: _path = [[(FROM - turn) / (v * 0.45), turn]]
		_: _path = []
	var from: float = FROM if _path.is_empty() else _path[-1][1]
	_path.append([(from + 6.0) / v, -6.0])   # さいごは同じ速さで 緑の輪を通りすぎる


func radius() -> float:
	var t := maxf(0.0, _t)
	var r := FROM
	for p in _path:
		if t < p[0]:
			return lerpf(r, p[1], t / p[0])
		t -= p[0]
		r = p[1]
	return r


## 3打ともぴったり＝2、3打とも外した＝-1、外した打がある＝0、それ以外は1
func grade() -> int:
	if _marks.all(func(m): return m == 2):
		return 2
	if _marks.all(func(m): return m == 0):
		return -1
	return 0 if _marks.has(0) else 1


## できあがりの出来ばえ
func final_grade() -> int:
	return maxi(0, grade()) if results.is_empty() else results[grade()]


func _process(delta: float) -> void:
	_swing = minf(1.0, _swing + delta * 3.2)
	_shake = maxf(0.0, _shake - delta * 14.0)
	_word_t = maxf(0.0, _word_t - delta)
	for s in _sparks:
		s[0] += s[1] * delta
		s[1].y += 260.0 * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	if _end >= 0.0:
		_end += delta
		if _end > 1.7:
			_finish()
	elif _n < HITS:
		_t += minf(delta, 0.05)      # 重くて止まっても、輪が飛ばないように
		if radius() < RING - 14.0:
			if _n == 0 and before > -9:     # 打ち直しは、1打目を打つまで何度でも待つ（席を立っても壊れない）
				_t = -0.4
			else:                           # 押さなかったら、鍛冶屋が打つ（外したのと同じ）
				strike()
	queue_redraw()


## 打つ。輪のずれで結果が決まる
func strike() -> void:
	if _n >= HITS or _t < 0.0:
		return
	var off := absf(radius() - RING)
	var r := 2 if off <= PERFECT else (1 if off <= GOOD else 0)
	_marks.append(r)
	_word = ["外した", "おしい！", "ぴったり！"][r]
	_word_t = 0.6
	_swing = 0.0
	_shake = [2.0, 3.0, 5.0][r]
	Game.sfx("clang", [-7.0, -3.0, 0.0][r], 0.03)
	if r == 2:
		Game.sfx("sub_hammer_hit", -8.0, 0.05)
	for i in [10, 22, 44][r]:
		var a := randf_range(-PI, 0.0)
		_sparks.append([AT + Vector2(randf_range(-16, 16), 4), Vector2(cos(a), sin(a)) * randf_range(60, [120, 180, 260][r]), randf_range(0.25, 0.75), [C_HOT, Color(1.0, 0.8, 0.35), Color(1.0, 0.95, 0.75)].pick_random()])
	_n += 1
	_t = -0.4
	_make_path()
	if _n >= HITS:
		_end = 0.0
		if final_grade() == Game.BROKEN or final_grade() < before:
			Game.sfx("clang", -2.0, 0.0)
		else:
			Game.sfx("skill", -4.0)


func _finish() -> void:
	set_process(false)
	done.emit(grade())


## 錬成所の画面から、押したボタンをもらう
func press(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if _end > 0.5:
			_finish()
		elif _end < 0.0:
			strike()
	elif (event.is_action_pressed("roll") or event.is_action_pressed("pause")) and _n == 0:
		set_process(false)
		canceled.emit()


func _text(y: float, s: String, c: Color, font_size := UiSkin.FS) -> void:
	var f := get_theme_font("font", "Label")
	draw_string_outline(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 480, font_size, 4, Color(0, 0, 0, 0.8))
	draw_string(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 480, font_size, c)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.03, 0.94))
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	var cool := clampf(_end * 1.4, 0.0, 1.0)        # 仕上げで 赤くやけた色が さめる
	for i in 7:                                     # 炉の明かり
		draw_circle(AT, 120.0 - i * 15.0, Color(1.0, 0.36, 0.08, 0.028 + 0.012 * sin(Time.get_ticks_msec() * 0.006 + i)) if cool < 1.0 else Color(1.0, 0.8, 0.4, 0.03))
	if _end >= 0.0 and final_grade() > maxi(0, before):                 # 光のすじ
		for i in 12:
			var a := i * TAU / 12.0 + _end * 0.5
			draw_line(AT + Vector2.from_angle(a) * 34.0, AT + Vector2.from_angle(a) * (50.0 + 34.0 * cool), Color(C_GOLD, 0.6 * cool), 3.0 if final_grade() == 2 else 1.0)
	# かなとこ
	var y := AT.y + 34.0
	draw_colored_polygon(PackedVector2Array([Vector2(178, y), Vector2(302, y), Vector2(290, y + 12), Vector2(262, y + 16), Vector2(268, y + 40), Vector2(212, y + 40), Vector2(218, y + 16), Vector2(196, y + 12)]), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(178, y, 124, 3), Color(0.5, 0.48, 0.52) if cool >= 1.0 else Color(0.85, 0.5, 0.3))
	draw_rect(Rect2(212, y + 38, 56, 4), Color(0.12, 0.12, 0.15))
	# 作っている物
	if icon != null and _end > 0.35 and final_grade() == Game.BROKEN:      # 二つに割れて落ちる
		var gap := minf((_end - 0.35) * 40.0, 16.0)
		var fall := minf(pow(_end - 0.35, 2.0) * 60.0, 10.0)
		for k in 2:
			draw_set_transform(AT + Vector2((-1 if k == 0 else 1) * gap, fall), (-1 if k == 0 else 1) * gap * 0.02)
			draw_texture_rect_region(icon, Rect2(-36 + k * 36, -36, 36, 72), Rect2(k * icon.get_width() * 0.5, 0, icon.get_width() * 0.5, icon.get_height()), Color(0.6, 0.55, 0.55))
		draw_set_transform(Vector2.ZERO)
	elif icon != null:
		var hot := Color(2.2, 1.0, 0.45).lerp(Color.WHITE, cool)
		draw_texture_rect(icon, Rect2((AT - Vector2(36, 36) + jolt).round(), Vector2(72, 72)), false, hot)
	for s in _sparks:
		var v: Vector2 = s[1].normalized() * 4.0
		draw_line(s[0], s[0] - v, s[3], 1.0)
	# ハンマー（打つと ふりおろす）
	if _end < 0.4:
		var up := smoothstep(0.0, 1.0, _swing)
		draw_set_transform(AT + Vector2(66, -6 - 26.0 * up), deg_to_rad(-100.0 + 62.0 * up))
		draw_texture_rect(_hammer, Rect2(-20, -68, 72, 72), false)
		draw_set_transform(Vector2.ZERO)
	# 輪
	if _end < 0.0 and _t >= 0.0:
		var r := radius()
		var near := absf(r - RING) <= PERFECT
		draw_arc(AT, RING, 0, TAU, 48, C_OK if not near else Color.WHITE, 3.0)
		draw_arc(AT, maxf(r, 2.0), 0, TAU, 64, Color(1.0, 0.94, 0.75), 2.0)
	_text(24, title, C_GOLD)
	if _end < 0.0:
		var say := "輪が重なったら"
		var wide := UiSkin.width(say) + 6.0 + UiSkin.button_width("E", "打つ", UiSkin.FS)
		UiSkin.text(self, Vector2(240.0 - wide * 0.5, 200), say, Color(0.9, 0.88, 0.8))
		UiSkin.button(self, Vector2(240.0 + wide * 0.5 - UiSkin.button_width("E", "打つ", UiSkin.FS), 200), "E", "打つ", true, UiSkin.FS)
		if _n == 0:
			UiSkin.button(self, Vector2(474.0 - UiSkin.button_width("D", "やめる"), 4), "D", "やめる")
		if _n > 0:
			_text(262, "3打とも ぴったりで 会心の出来", Color(0.7, 0.67, 0.62))
		elif before > -9:
			_text(246, "使う物：" + price, Color(0.9, 0.88, 0.8))
			_text(262, "会心でなければ 下がる　全部外すと 壊れる", Color(1.0, 0.6, 0.53))
		else:
			_text(262, "外しても 必ず作れる", Color(0.7, 0.67, 0.62))
	else:
		var g := final_grade()
		var word := "" if before == -9 else ("上がった！　" if g > before else ("下がった…　" if g < before else "そのまま　"))
		if g == Game.BROKEN:
			_text(214, "壊れてしまった…　素材の半分が もどる", Color(1.0, 0.55, 0.45))
		else:
			_text(214, word + Game.grade_text(g), {-1: Color(1.0, 0.55, 0.45), 0: Color(0.9, 0.88, 0.8), 1: C_OK, 2: C_GOLD}[g])
	for i in HITS:                                  # 3打のしるし
		var c := Vector2(216 + i * 24, 232)
		draw_circle(c, 7.0, Color(0, 0, 0, 0.8))
		draw_circle(c, 5.0, Color(0.25, 0.23, 0.27) if i >= _marks.size() else [Color(0.75, 0.55, 0.4), C_OK, C_GOLD][_marks[i]])
		if i < _marks.size() and _marks[i] == 2:
			draw_circle(c, 2.0, Color.WHITE)
	if _word_t > 0.0:
		_text(62 - (0.6 - _word_t) * 14.0, _word, [Color(0.8, 0.76, 0.7), C_OK, C_GOLD][_marks[-1]], UiSkin.FS_XL)
