extends CanvasLayer
## かがり火へ移動する画面。かがり火の画面の「かがり火へ移動」で開く。
## 一度ともした かがり火だけがならぶ。
## 　上：行き先の景色・手に入る物（宝箱・サブ武器・魔法など。中身は ひみつ）・ボス・目安の強さ
## 　左：ステージごとの かがり火の道のり
## 　右：そこで取れる素材（絵・持っている数）と、落とす敵（顔絵と名前）。金色＝錬成所で「目標」にした装備に足りない素材
## 上下：えらぶ　左右：ワールド　E：飛ぶ　D：もどる（← → の字はブラウザ版のフォントに無いので使わない）
## もとの表：resources/travel.json（tools/list_travel.py）と scripts/core/items.gd の DROPS・BOSS_DROPS。
## 絵：assets/ui/foes/（敵の顔絵）・assets/ui/stages/（景色）。tools/art/travel_art.py が作る。

const SMALL := preload("res://assets/fonts/small.fnt")     # 敵の名前の小さな字（tools/art/small_font.py）
const C_TEXT := Color(0.89, 0.87, 0.82)
const C_GOLD := Color(1.0, 0.84, 0.43)
const C_DIM := Color(0.55, 0.54, 0.62)
const C_GREEN := Color(0.55, 0.92, 0.51)
const C_WARM := Color(1.0, 0.62, 0.3)
const INK := Color(0.03, 0.02, 0.05)
const BANNER_H := 48.0
const LIST := Rect2(4, 72, 166, 176)     # 左の一覧（はみ出た行は切る）
const PITCH := 18.0                      # 一覧の1行の高さ
const RIGHT_X := 180.0                   # 右の素材の左はし
const RIGHT_W := 294.0
const TOP := 52.0                        # 景色の下の、いちばん上の行
const FIND_KINDS := ["sub", "spell", "chest", "flask", "souls", "stone"]      # 手に入る物の種類（ならべる順）
const FIND_COLORS := {"sub": Color(0.8, 0.82, 0.9), "spell": Color(0.6, 0.7, 1.0), "chest": Color(1.0, 0.8, 0.4),
	"flask": Color(1.0, 0.6, 0.3), "souls": Color(1.0, 0.7, 0.4), "stone": Color(0.7, 0.9, 0.8)}

static var want := ""        # はじめに合わせる かがり火（錬成所の「さがしに行く」が入れる）
static var want_mat := ""    # さがしている素材（同じく）。金色で目立たせる

var _spots: Array = []         # ワールドごとの かがり火のならび（Game.travel_spots）
var _worlds: Array[int] = []   # 飛べるかがり火があるワールドの番号
var _w := 0                    # _worlds の中の位置
var _index := 0
var _rows: Array = []          # 一覧の行。{"head": ステージの行, "info"} か {"spot": _list() の番号}
var _mats: Array = []          # 右の行。{"mat", "foes": [敵], "boss": ボスも落とすか}。ボスだけの素材は 上の景色の中
var _past: Array = []          # 前の場所の素材（少し落ちる）
var _need := {}                # 目標の装備に足りない素材 {素材: 足りない数}
var _seek := ""                # さがしている素材
var _scroll := 0.0
var _t := 0.0
var _swap := 1.0               # 行き先が変わってからの時間（0→1。景色と素材が ふわっと出る）
var _shown := ""               # いま出しているステージ
var _font: Font
var _back: TextureRect         # 景色
var _canvas: Control
var _list_box: Control
var _tex := {}                 # 一度読んだ絵（描くたびに読み直さない。持っておかないと白い四角になる）


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("travel_menu")
	UiSkin.backdrop(self)
	_back = TextureRect.new()
	_back.size = Vector2(480, BANNER_H)
	_back.stretch_mode = TextureRect.STRETCH_KEEP
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	_canvas = _layer(Rect2(0, 0, 480, 270), _paint)
	_list_box = _layer(LIST, _paint_list)
	_list_box.clip_contents = true
	_font = _canvas.get_theme_default_font()

	_spots = Game.travel_spots()
	var now := Game.world_of(Game.level_path)
	for i in _spots.size():
		if not _spots[i].is_empty():
			_worlds.append(i)
			if i == now:
				_w = _worlds.size() - 1
	# 最初は、いま休んでいる かがり火に合わせる
	if not _worlds.is_empty():
		var list: Array = _spots[_worlds[_w]]
		for i in list.size():
			if list[i]["here"]:
				_index = i
	if want != "":
		for w in _worlds.size():
			for i in _spots[_worlds[w]].size():
				if _spots[_worlds[w]][i]["id"] == want:
					_w = w
					_index = i
		want = ""
	_seek = want_mat
	want_mat = ""
	if Game.goal_item != "" and Game.EQUIPMENT.has(Game.goal_item):
		_need = Game.craft_plan(Game.craft_cost(Game.goal_item))["short"]
	_refresh()
	_scroll = _scroll_want()
	get_tree().paused = true


func _layer(r: Rect2, paint: Callable) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint)
	add_child(c)
	return c


func _list() -> Array:
	return [] if _worlds.is_empty() else _spots[_worlds[_w]]


## いま選んでいる行き先のステージ（travel.json の行）。一覧が空なら {}
func _info() -> Dictionary:
	var list := _list()
	return {} if list.is_empty() else list[_index]["info"]


## いま選んでいる行き先のステージの名前（テストが見る）
func stage_name() -> String:
	return str(_info().get("name", ""))


func _refresh() -> void:
	var list := _list()
	_rows.clear()
	_mats.clear()
	_past.clear()
	if list.is_empty():
		return
	_index = clampi(_index, 0, list.size() - 1)
	for i in list.size():
		if i == 0 or list[i - 1]["level"] != list[i]["level"]:
			_rows.append({"head": true, "info": list[i]["info"]})
		_rows.append({"spot": i})

	var info := _info()
	if str(info["path"]) != _shown:
		_shown = str(info["path"])
		_swap = 0.0
		_back.texture = _pic("res://assets/ui/stages/%s.png" % _shown.get_file().get_basename())
	# 右：素材ごとに、落とす敵をまとめる
	var by := {}
	for foe in info.get("foes", []):
		var m: String = Items.drop_of(foe, str(info["path"]).get_file().get_basename())
		if not by.has(m):
			by[m] = {"mat": m, "foes": [], "boss": false}
			_mats.append(by[m])
		by[m]["foes"].append(foe)
	# ボスの素材は、上の景色の中に出す。ふつうの敵も落とす素材なら、その行にボスの顔も足す
	var boss_mat := Game.stage_boss_material(info)
	if by.has(boss_mat):
		by[boss_mat]["boss"] = true
	# 前の場所の素材（近い場所から）
	var pools := Game.carry_pools(info)
	for key in ["stage", "world", "older", "rare"]:
		for m in pools[key]:
			if not by.has(m) and m != boss_mat and not _past.has(m):
				_past.append(m)


## 一覧の中で、選んでいる かがり火の行の番号
func _row_of_index() -> int:
	for i in _rows.size():
		if _rows[i].get("spot", -1) == _index:
			return i
	return 0


## 選んでいる行（と、そのステージの見出し）が見える位置
func _scroll_want() -> float:
	var y := _row_of_index() * PITCH
	var most := maxf(0.0, _rows.size() * PITCH - LIST.size.y)
	return clampf(clampf(_scroll, y + PITCH * 2.0 - LIST.size.y, y - PITCH), 0.0, most)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var list := _list()
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		if not list.is_empty():
			_index = (_index + 1) % list.size()
			Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		if not list.is_empty():
			_index = (_index - 1 + list.size()) % list.size()
			Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
		_turn_world(1)
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
		_turn_world(-1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if not list.is_empty() and not list[_index]["here"]:
			Game.sfx("skill", -4.0)
			_go(list[_index]["id"])
			return
		Game.sfx("ui", -4.0, 0.0)
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	_refresh()


func _turn_world(step: int) -> void:
	if _worlds.size() < 2:
		return
	_w = (_w + step + _worlds.size()) % _worlds.size()
	_index = 0
	_scroll = 0.0
	Game.sfx("ui", -8.0)


## とじる。D でとじた その押しで、主人公が回避してしまわないように、少し待ってからゲームを動かす
func _close() -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	get_tree().paused = false
	queue_free()


## 飛ぶ。決定の その押しで、主人公が足もとの かがり火を調べてしまわないように、少し待ってから動かす
## （待たないと「ここで休む」が先に走って、飛んだ先の かがり火が もとの名前にもどる）
func _go(bonfire_id: String) -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	queue_free()
	Game.travel_to(bonfire_id)


func _process(delta: float) -> void:
	_t += delta
	_swap = minf(1.0, _swap + delta * 5.0)
	_scroll = lerpf(_scroll, _scroll_want(), 1.0 - exp(-delta * 16.0))
	_back.modulate = Color(1, 1, 1, 0.35 + 0.65 * _swap)
	_canvas.queue_redraw()
	_list_box.queue_redraw()


# ---------- 絵 ----------

func _pic(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


func _icon(m: String) -> Texture2D:
	return _pic("res://assets/icons/%s.png" % m)


func _face(foe: String) -> Texture2D:
	return _pic("res://assets/ui/foes/%s.png" % foe)


## 金色で目立たせる素材か（目標の装備に足りない／錬成所からさがしに来た）
func _wanted(m: String) -> bool:
	return _need.has(m) or m == _seek


func _width(s: String, size := UiSkin.FS) -> float:
	return 0.0 if s == "" else _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## 字を書く（黒いふちつき）。pos は字の左上。字は そこから3ドットほど下に出る。書いた幅を返す
func _txt(c: Control, pos: Vector2, s: String, col: Color) -> float:
	if s == "":
		return 0.0
	var base := Vector2(roundf(pos.x), roundf(pos.y) + _font.get_ascent(UiSkin.FS))
	c.draw_string_outline(_font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, 4, Color(INK, col.a))
	c.draw_string(_font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, col)
	return _width(s)


## 右はしを合わせて書く
func _txt_right(c: Control, right: Vector2, s: String, col: Color) -> void:
	_txt(c, right - Vector2(_width(s), 0), s, col)


## 小さな字（10ドット。敵の名前用）。pos は字の左上。書いた幅を返す
func _small(c: Control, pos: Vector2, s: String, col: Color) -> float:
	if UiSkin.FS != 16 and UiSkin.FS != 10:      # 試し：なめらかな字のときは、小さな字も同じ書体で
		var b := Vector2(roundf(pos.x), roundf(pos.y) + _font.get_ascent(10) - 1.0)
		c.draw_string_outline(_font, b, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(INK, col.a))
		c.draw_string(_font, b, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var base := Vector2(roundf(pos.x), roundf(pos.y) + 10.0)
	c.draw_string(SMALL, base + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, 0.9 * col.a))
	c.draw_string(SMALL, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	return SMALL.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


func _diamond(c: Control, at: Vector2, r: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)


## キーのしるし（白い四角に黒い字）と、その説明。次に書く x を返す
func _key(x: float, k: String, label: String, col := C_TEXT) -> float:
	var y := 248.0
	var w := _width(k) + 8.0
	_canvas.draw_rect(Rect2(x, y + 3, w, 17), Color(0.89, 0.87, 0.82))
	_canvas.draw_rect(Rect2(x, y + 20, w, 1), Color(0.59, 0.57, 0.53))
	_canvas.draw_string(_font, Vector2(x + 4, y + _font.get_ascent(UiSkin.FS)), k, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, INK)
	x += w + 5.0
	return x + _txt(_canvas, Vector2(x, y), label, col) + 10.0


func _paint() -> void:
	var c := _canvas
	var list := _list()
	# 景色の上：左を暗くして 字を読みやすく、下に金の線
	for k in 12:
		c.draw_rect(Rect2(k * 40.0, 0, 40, BANNER_H), Color(INK, lerpf(0.84, 0.3, k / 11.0)))
	c.draw_rect(Rect2(0, BANNER_H - 1, 480, 1), Color(0.78, 0.62, 0.32))
	c.draw_rect(Rect2(0, BANNER_H, 480, 1), Color(INK, 0.9))
	if list.is_empty():
		_txt_right(c, Vector2(472, 2), "かがり火へ移動", Color(C_GOLD, 0.9))
		_txt(c, Vector2(16, 80), "まだ ともした かがり火が ない", C_TEXT)
		_key(10.0, "D", "もどる")
		return
	_paint_banner(list[_index])
	_paint_world()
	c.draw_rect(Rect2(174, TOP + 2, 1, 194), Color(0.5, 0.42, 0.28, 0.7))
	_paint_mats()
	var x := 10.0
	x = _key(x, "E", "今ここ" if list[_index]["here"] else "飛ぶ", C_DIM if list[_index]["here"] else C_TEXT)
	x = _key(x, "上下", "えらぶ")
	if _worlds.size() > 1:
		x = _key(x, "左右", "ワールド")
	x = _key(x, "D", "もどる")
	if not _need.is_empty() or _seek != "":
		var s := "目標" if not _need.is_empty() else "さがし中"
		_txt_right(c, Vector2(472, 248), s, C_GOLD)
		_diamond(c, Vector2(472 - _width(s) - 8, 259), 4.0, C_GOLD)


## 上の景色の中：行き先の名前、ボス、目安の強さ
func _paint_banner(spot: Dictionary) -> void:
	var c := _canvas
	var info: Dictionary = spot["info"]
	var a := 0.4 + 0.6 * _swap
	var x := 10.0
	x += _txt(c, Vector2(x, 2), str(info["name"]), Color(C_GOLD, a)) + 12.0
	x += _txt(c, Vector2(x, 2), str(spot["label"]), Color(C_TEXT, a)) + 8.0
	_paint_finds(info, x, a)
	var boss := str(info.get("boss", ""))
	if boss == "":
		return
	var beaten: bool = Game.defeated_bosses.has(boss)
	x = 10.0
	x += _txt(c, Vector2(x, 25), "ボス", Color(C_WARM, a)) + 5.0
	var face := _face(boss)
	if face != null:
		c.draw_texture(face, Vector2(x, 23), Color(1, 1, 1, a) if beaten else Color(0.13, 0.11, 0.18, a))
		x += 27.0
	x += _txt(c, Vector2(x, 25), Game.boss_name(boss) if beaten else "？？？", Color(C_TEXT, a)) + 10.0
	# ボスが落とす素材
	var m := Game.stage_boss_material(info)
	var icon := _icon(m)
	if icon != null:
		c.draw_texture(icon, Vector2(x, 23), Color(1, 1, 1, a))
		x += 27.0
		x += _txt(c, Vector2(x, 25), str(Game.MATERIALS.get(m, m)), Color(C_GOLD if _wanted(m) else C_TEXT, a)) + 6.0
		var have := Game.material_count(m)
		if _need.has(m):
			_txt(c, Vector2(x, 25), "%d／%d" % [have, have + int(_need[m])], Color(C_GOLD, a))
		else:
			_txt(c, Vector2(x, 25), "×%d" % have, Color(C_TEXT if have > 0 else C_DIM, a))
	if beaten:
		_txt_right(c, Vector2(472, 25), "倒した", Color(C_GREEN, a))
		return
	var goal: Dictionary = Game.power()["stages"].get(str(info["path"]).get_file().get_basename(), {}).get("goal", {})
	if goal.has("level"):
		var ok: bool = Game.player_level() >= int(goal["level"])
		_txt_right(c, Vector2(472, 25), "目安 レベル%d" % int(goal["level"]), Color(C_GREEN if ok else C_WARM, a))


## 上の景色の1行目の右：このステージで手に入る物（サブ武器・魔法・宝箱・回復びん・残り火・石碑）。
## 何が入っているかは出さない（名前も本当の絵も ひみつ）。種類ごとに しるし1つと「取った数/全部の数」、全部取ったら緑の ✓
## 表は Game.stage_finds(info)（ステージ担当）：[{"kind", "what", "got"}]
func _paint_finds(info: Dictionary, left: float, a: float) -> void:
	var c := _canvas
	var finds: Array = Game.stage_finds(info) if Game.has_method("stage_finds") else []
	if finds.is_empty():
		_txt_right(c, Vector2(472, 2), "かがり火へ移動", Color(C_GOLD, 0.9 * a))
		return
	var groups := []      # [種類, 取った数, 全部の数, まだの物が ボスからだけか]
	for kind in FIND_KINDS:
		var all := 0
		var got := 0
		var left_boss := 0
		for f in finds:
			if str(f.get("kind", "")) == kind:
				all += 1
				got += 1 if f.get("got", false) else 0
				left_boss += 1 if f.get("boss", false) and not f.get("got", false) else 0
		if all > 0:
			groups.append([kind, got, all, left_boss > 0 and left_boss == all - got])
	var x := 472.0
	for i in range(groups.size() - 1, -1, -1):
		var g: Array = groups[i]
		var done: bool = g[1] >= g[2]
		var s := "%d/%d" % [g[1], g[2]]
		var w := SMALL.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		if g[3]:                   # ボスからもらえる物：数の上に「ボス」と書く
			w = maxf(w, 20.0)
		x -= w
		if x - 19.0 < left:        # 入りきらない種類は出さない（左の名前にかぶせない）
			break
		if g[3]:
			_small(c, Vector2(x, 0), "ボス", Color(C_WARM, a))
		_small(c, Vector2(x, 11 if g[3] else 9), s, Color(C_GREEN if done else C_TEXT, a))
		x -= 19.0
		var icon := _pic("res://assets/ui/find_%s.png" % g[0])
		if icon != null:
			c.draw_texture_rect(icon, Rect2(x, 3, 16, 16), false, Color(1, 1, 1, a * (0.55 if done else 1.0)))
		else:
			_diamond(c, Vector2(x + 8, 11), 6.0, Color(FIND_COLORS.get(g[0], C_TEXT), a * (0.55 if done else 1.0)))
		if done:                   # 全部取った：緑の ✓
			var at := Vector2(x + 6, 10)
			for d in [Vector2(1, 1), Vector2.ZERO]:
				var col := Color(INK, a) if d != Vector2.ZERO else Color(C_GREEN, a)
				c.draw_polyline(PackedVector2Array([at + d + Vector2(0, 3), at + d + Vector2(3, 6), at + d + Vector2(9, 0)]), col, 2.0)
		x -= 7.0


## 左の上：ワールドの名前（2つ以上あれば、左右の矢じり）
func _paint_world() -> void:
	var c := _canvas
	var name := str(Game.WORLDS[_worlds[_w]]["name"])
	var w := _width(name)
	var mid := LIST.position.x + LIST.size.x * 0.5
	_txt(c, Vector2(mid - w * 0.5, TOP - 2), name, C_TEXT)
	if _worlds.size() > 1:
		var arrow := UiSkin.tex("cursor")
		var sway := roundf(sin(_t * 5.0) * 1.2)
		c.draw_texture(arrow, Vector2(mid + w * 0.5 + 5 + sway, TOP + 4))
		c.draw_set_transform(Vector2(mid - w * 0.5 - 5 - sway, TOP + 4), 0.0, Vector2(-1, 1))
		c.draw_texture(arrow, Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO)
		for i in _worlds.size():      # いま何番目のワールドか（小さな点）
			_diamond(c, Vector2(mid - (_worlds.size() - 1) * 4.0 + i * 8.0, TOP + 19), 2.0, C_GOLD if i == _w else Color(C_DIM, 0.7))


## 左：かがり火の道のり（ステージの名前の下に、そのステージの かがり火がならぶ）
func _paint_list() -> void:
	var c := _list_box
	var list := _list()
	if list.is_empty():
		return
	var off := -roundf(_scroll)
	# 道の線
	c.draw_rect(Rect2(12, off + 9, 2, (_rows.size() - 1) * PITCH), Color(0.42, 0.34, 0.24, 0.9))
	for i in _rows.size():
		var y := off + i * PITCH
		if y < -PITCH or y > LIST.size.y:
			continue
		var row: Dictionary = _rows[i]
		if row.has("head"):
			var info: Dictionary = row["info"]
			c.draw_rect(Rect2(8, y + 4, 10, 10), INK)
			_diamond(c, Vector2(13, y + 9), 4.0, C_GOLD)
			var w := _txt(c, Vector2(24, y - 2), str(info["name"]), Color(C_GOLD, 0.92))
			c.draw_rect(Rect2(28 + w, y + 9, maxf(0.0, LIST.size.x - 34 - w), 1), Color(0.5, 0.42, 0.28, 0.55))
			if _has_wanted(info):          # 目標の素材が取れるステージ
				c.draw_rect(Rect2(LIST.size.x - 15, y + 3, 12, 12), INK)
				_diamond(c, Vector2(LIST.size.x - 9, y + 9), 4.0 + sin(_t * 6.0) * 0.8, C_GOLD)
			continue
		var k: int = row["spot"]
		var spot: Dictionary = list[k]
		var on := k == _index
		if on:
			c.draw_texture_rect(UiSkin.tex("band"), Rect2(4, y, LIST.size.x - 8, PITCH), false)
			c.draw_texture(UiSkin.tex("cursor"), Vector2(17 + roundf(sin(_t * 6.3) * 1.2), y + 5))
		# 道の上の火：選んでいる所は大きく ゆれる
		var r := 3.0 + (sin(_t * 9.0) * 0.6 + 0.6 if on else 0.0)
		c.draw_circle(Vector2(13, y + 9), r + 1.5, INK)
		c.draw_circle(Vector2(13, y + 9), r, C_WARM if on or spot["here"] else Color(0.62, 0.42, 0.26))
		if on or spot["here"]:
			c.draw_circle(Vector2(13, y + 9), r - 1.5, Color(1.0, 0.93, 0.7))
		_txt(c, Vector2(32, y - 2), str(spot["label"]), C_GOLD if on else C_TEXT)
		if spot["here"]:
			_txt_right(c, Vector2(LIST.size.x - 6, y - 2), "今ここ", C_DIM)
	# 上と下に続きがある しるし
	if _scroll > 1.0:
		c.draw_rect(Rect2(0, 0, LIST.size.x, 3), Color(INK, 0.55))
	if _scroll < _rows.size() * PITCH - LIST.size.y - 1.0:
		c.draw_rect(Rect2(0, LIST.size.y - 3, LIST.size.x, 3), Color(INK, 0.55))
		_diamond(c, Vector2(LIST.size.x * 0.5, LIST.size.y - 4), 3.0, C_DIM)


## そのステージで、金色の素材が取れるか
func _has_wanted(info: Dictionary) -> bool:
	if _need.is_empty() and _seek == "":
		return false
	for m in Game.stage_materials(info) + [Game.stage_boss_material(info)]:
		if _wanted(m):
			return true
	return false


## 右：取れる素材。1行に 絵・名前・持っている数、右はしに落とす敵の顔絵、下に敵の名前
func _paint_mats() -> void:
	var c := _canvas
	var info := _info()
	var boss := str(info.get("boss", ""))
	var beaten: bool = Game.defeated_bosses.has(boss)
	# 上に素材の名前（16ドットの字）、下に敵の名前（10ドットの字）。7行まで そのまま入る。8行以上なら つめて、敵の名前は はぶく（顔絵は出る）
	var pitch := minf(28.0, floorf(196.0 / maxi(1, _mats.size())))
	var show_names := pitch >= 28.0
	var slide := roundf((1.0 - _swap) * 6.0)
	for i in _mats.size():
		var row: Dictionary = _mats[i]
		var m: String = row["mat"]
		var x := RIGHT_X + slide
		var y := TOP + i * pitch
		var gold := _wanted(m)
		var a := clampf(_swap * 1.6 - i * 0.08, 0.0, 1.0)
		if gold:
			c.draw_rect(Rect2(RIGHT_X - 3, y, RIGHT_W + 3, pitch - 1), Color(1.0, 0.78, 0.3, 0.1 * a))
			c.draw_rect(Rect2(RIGHT_X - 3, y, 2, pitch - 1), Color(C_GOLD, a))
		var icon := _icon(m)
		if icon != null:
			c.draw_texture(icon, Vector2(x, y + 2), Color(1, 1, 1, a))
		_txt(c, Vector2(x + 28, y - 3), str(Game.MATERIALS.get(m, m)), Color(C_GOLD if gold else C_TEXT, a))
		var have := Game.material_count(m)
		if _need.has(m):
			_txt(c, Vector2(x + 144, y - 3), "%d／%d" % [have, have + int(_need[m])], Color(C_GOLD, a))
		else:
			_txt(c, Vector2(x + 144, y - 3), "×%d" % have, Color(C_TEXT if have > 0 else C_DIM, a))
		# 落とす敵：右はしに顔絵、下に名前
		var foes: Array = row["foes"]
		var faces := foes.size() + (1 if row["boss"] else 0)
		var step := 25.0 if faces <= 3 else 21.0
		var fx := RIGHT_X + RIGHT_W - faces * step + slide
		var names := "・".join(foes.map(func(f): return Game.foe_name(f)))
		for foe in foes:
			var face := _face(foe)
			if face != null:
				c.draw_texture(face, Vector2(fx, y + 2), Color(1, 1, 1, a))
			fx += step
		var nx := x + 28.0
		if row["boss"]:
			var face := _face(boss)
			var at := Vector2(fx, y + 2)
			c.draw_rect(Rect2(at.x, at.y + 23, 24, 1), Color(C_WARM, a))
			if face != null:
				c.draw_texture(face, at, Color(1, 1, 1, a) if beaten else Color(0.13, 0.11, 0.18, a))
			if show_names:
				nx += _small(c, Vector2(nx, y + 16), "ボス", Color(C_WARM, a)) + 3.0
				if beaten:          # まだ倒していないボスの名前は ひみつ
					nx += _small(c, Vector2(nx, y + 16), Game.boss_name(boss), Color(0.86, 0.8, 0.7, a))
				if names != "":
					nx += _small(c, Vector2(nx, y + 16), "・", Color(C_DIM, a))
		if names != "" and show_names:
			_small(c, Vector2(nx, y + 16), names, Color(0.7, 0.72, 0.8, a))
	# 前の場所の素材（少しだけ落ちる）。行が多いステージでは場所が無いので出さない
	var y := TOP + _mats.size() * pitch + 3.0
	if not _past.is_empty() and y + 24.0 <= 249.0:
		c.draw_rect(Rect2(RIGHT_X, y - 2, RIGHT_W, 1), Color(0.5, 0.42, 0.28, 0.5))
		var x := RIGHT_X + _txt(c, Vector2(RIGHT_X, y), "前の場所の素材も少し", Color(C_DIM, _swap)) + 6.0
		for m in _past:
			if x + 24.0 > RIGHT_X + RIGHT_W:
				break
			var icon := _icon(m)
			if icon != null:
				c.draw_texture(icon, Vector2(x, y), Color(1, 1, 1, (1.0 if _wanted(m) else 0.8) * _swap))
				if _wanted(m):
					c.draw_rect(Rect2(x, y + 23, 24, 1), C_GOLD)
			x += 25.0
