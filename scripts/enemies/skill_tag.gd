class_name SkillTag
extends CanvasLayer
## 敵の頭の上に出る「技の名前」の小さな札。はじめて見る技のときだけ、左の細い帯に よけ方も出す。
## 使い方：敵のスクリプトで call_out("技の名前", "よけ方", 色)

const FONT := preload("res://assets/fonts/game_font.tres")
const SIZE := UiSkin.FS
const LINE := 16.0          # よけ方の1行の高さ
const NAME_TIME := 1.9      # 名前が出ている秒数
const HINT_TIME := 4.6      # よけ方が出ている秒数
const HINT_Y := 66.0        # 左の帯の高さ（回復びんの下）
const HINT_CHARS := 14      # 1行の文字の数
const DARK := Color(0.03, 0.03, 0.055)

static var told := {}       # もう よけ方を見せた技（ゲームを開いている間 おぼえておく）
static var _now: SkillTag

var _tags := {}             # 敵のID → {foe, text, color, t, at}
var _hint: Array = []       # 帯に出す行
var _hint_color := Color.WHITE
var _hint_t := 99.0
var _hint_owner := 0
var _page: Node2D
var _clock := 0.0
var _last := {}             # 敵と名前 → 最後に出した時こく


static func show_for(foe: Enemy, title: String, hint := "", color := Color(1, 0.85, 0.6), always := false) -> void:
	if not foe.is_inside_tree():
		return
	if not is_instance_valid(_now) or not _now.is_inside_tree() or _now.is_queued_for_deletion():
		_now = SkillTag.new()
		foe.get_tree().current_scene.add_child(_now)
	_now._add(foe, title, hint, color, always)


func _init() -> void:
	layer = 1
	_page = Node2D.new()
	_page.draw.connect(_paint)
	add_child(_page)


func _add(foe: Enemy, title: String, hint: String, color: Color, always: bool) -> void:
	var id := foe.get_instance_id()
	# 毎フレーム呼ばれても、同じ名前は 4秒に1回だけ
	var key := "%d %s" % [id, title]
	if _clock - float(_last.get(key, -99.0)) < 4.0:
		return
	_last[key] = _clock
	_tags[id] = {"foe": foe, "text": title, "color": color, "t": 0.0, "at": Vector2.ZERO}
	_place(_tags[id])
	if hint == "" or (told.has(title) and not always):
		return
	told[title] = true
	_hint = _wrap(hint)
	_hint_color = color
	_hint_t = 0.0
	_hint_owner = id


## 長い説明は、すきま・「。」「、」の所で行を分ける
func _wrap(text: String) -> Array:
	var lines: Array = []
	var line := ""
	var word := ""
	for ch in text:
		word += ch
		if ch in [" ", "。", "、"]:
			if (line + word).strip_edges().length() > HINT_CHARS and line != "":
				lines.append(line.strip_edges())
				line = ""
			line += word
			word = ""
	if (line + word).strip_edges().length() > HINT_CHARS and line != "":
		lines.append(line.strip_edges())
		line = ""
	lines.append((line + word).strip_edges())
	return lines


func _process(delta: float) -> void:
	_clock += delta
	for id: int in _tags.keys():
		var g: Dictionary = _tags[id]
		g.t += delta
		if g.t > NAME_TIME or not is_instance_valid(g.foe) or (g.foe as Enemy).state == Enemy.State.DEAD:
			_tags.erase(id)
			continue
		_place(g)
	_hint_t += delta
	# 言った敵が たおれたら、説明も すぐ引っこめる
	if _hint_t < HINT_TIME - 0.3:
		var foe := instance_from_id(_hint_owner) as Enemy
		if foe == null or foe.state == Enemy.State.DEAD:
			_hint_t = HINT_TIME - 0.3
	_page.queue_redraw()


## 敵の頭の上。画面の外へ出るときは、はしで止める
func _place(g: Dictionary) -> void:
	var foe: Enemy = g.foe
	var top := foe.global_position + Vector2(0, -foe._bar_height() * foe._size - (22.0 if foe is Boss else 20.0))      # ふつうの敵は、名前とHPバーの上
	var at := foe.get_viewport().get_canvas_transform() * top
	var half := _width(g.text) * 0.5 + 12.0
	at.x = clampf(at.x, half + 2.0, 478.0 - half)
	# 左上のHPバーと びん、下のボスのHPには 重ねない
	at.y = clampf(at.y, 82.0 if at.x - half < 150.0 else 46.0, 196.0)
	# よけ方の帯が出ている間は、その下へ
	if _hint_t < HINT_TIME and at.x - half < _hint_width() + 34.0:
		at.y = maxf(at.y, HINT_Y + _hint.size() * LINE + 30.0)
	g.at = at.round()


func _hint_width() -> float:
	var w := 0.0
	for line: String in _hint:
		w = maxf(w, _width(line))
	return w


func _width(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x


func _paint() -> void:
	for g: Dictionary in _tags.values():
		var show := clampf(g.t / 0.14, 0.0, 1.0)
		var a: float = minf(show, clampf((NAME_TIME - g.t) / 0.35, 0.0, 1.0))
		var c: Color = g.color
		var w := _width(g.text)
		var half: float = (w * 0.5 + 12.0) * (0.35 + 0.65 * show)
		var at: Vector2 = g.at
		# 両はしが うすくなる黒い帯と、上下の細い線
		for s: float in [-1.0, 1.0]:
			_band(at + Vector2(0, -18), Vector2(s * half * 0.6, 18), Color(DARK, 0.84 * a), Color(DARK, 0.84 * a))
			_band(at + Vector2(s * half * 0.6, -18), Vector2(s * half * 0.4, 18), Color(DARK, 0.84 * a), Color(DARK, 0.0))
			for y: float in [-19.0, 0.0]:
				_band(at + Vector2(0, y), Vector2(s * half, 1), Color(c, 0.9 * a), Color(c, 0.0))
		_page.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 1), at + Vector2(4, 1), at + Vector2(0, 5)]), Color(c, a))
		_text(at + Vector2(-roundf(w * 0.5), -5.0), g.text, Color(c.lightened(0.25), a))
	if _hint_t < HINT_TIME and not _hint.is_empty():
		var inn := 1.0 - pow(1.0 - clampf(_hint_t / 0.22, 0.0, 1.0), 3.0)
		var a := minf(inn, clampf((HINT_TIME - _hint_t) / 0.3, 0.0, 1.0))
		var w := _hint_width()
		var h: float = _hint.size() * LINE + 4.0
		var at := Vector2(roundf((inn - 1.0) * 60.0), HINT_Y)
		_band(at, Vector2(w * 0.8, h), Color(DARK, 0.8 * a), Color(DARK, 0.8 * a))
		_band(at + Vector2(w * 0.8, 0), Vector2(w * 0.2 + 34.0, h), Color(DARK, 0.8 * a), Color(DARK, 0.0))
		_page.draw_rect(Rect2(at, Vector2(2, h)), Color(_hint_color, a))
		for i in _hint.size():
			_text(at + Vector2(9, 14 + i * LINE), _hint[i], Color(0.88, 0.86, 0.82, a))


func _band(at: Vector2, size: Vector2, from: Color, to: Color) -> void:
	_page.draw_polygon(PackedVector2Array([at, at + Vector2(size.x, 0), at + size, at + Vector2(0, size.y)]), PackedColorArray([from, to, to, from]))


func _text(at: Vector2, text: String, color: Color) -> void:
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_page.draw_string(FONT, at + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(DARK, color.a * 0.9))
	_page.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, color)
