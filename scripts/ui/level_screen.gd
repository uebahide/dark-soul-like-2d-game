class_name LevelScreen
extends Control
## かがり火の画面「経験値の星座」。
## かがり火から5本の光のすじがのびていて、数字を1つ上げるたびに、経験値が飛んで星が1つともる。
## 星が RING 個そろうと、すじ全体が光って「大きな星」1つにまとまる。
## 出し入れと、えらんだ結果（立ち上がる・かがり火へ移動・ワールド）は hud.gd が受け取る。
## 上げたときの中身（必要な経験値・増える数）は game.gd の try_level_up・max_hp などで、ここは見た目だけ。

signal picked(what: String)      # "leave"（立ち上がる）

## 5つの数字。id は game.gd の STATS と同じ。tip は光のすじの先、label は名前を書く所
const STATS := [
	{"id": "vitality", "name": "生命力", "color": Color(0.84, 0.31, 0.27), "tip": Vector2(70, 124), "label": Vector2(12, 94)},
	{"id": "endurance", "name": "持久力", "color": Color(0.45, 0.78, 0.39), "tip": Vector2(140, 70), "label": Vector2(84, 48)},
	{"id": "strength", "name": "筋力", "color": Color(0.93, 0.61, 0.29), "tip": Vector2(240, 52), "label": Vector2(204, 28)},
	{"id": "defense", "name": "防御力", "color": Color(0.39, 0.61, 0.89), "tip": Vector2(340, 70), "label": Vector2(300, 48)},
	{"id": "magic", "name": "魔力", "color": Color(0.70, 0.46, 0.93), "tip": Vector2(410, 124), "label": Vector2(384, 94)},
]
const TABS := [
	{"id": "grow", "label": "強くなる", "icon": "up", "page": ""},
	{"id": "travel", "label": "かがり火へ移動", "icon": "fire", "page": "res://scripts/ui/travel_menu.gd"},
	{"id": "world", "label": "ワールド", "icon": "all", "page": "res://scripts/ui/world_map.gd"},
]
const PAGE_SCALE := 0.9                 # タブの下（27ドットから下）に ちょうど入る
const RING := 10                       # 1本のすじに ともる星の数
const FIRE := Vector2(240, 194)        # かがり火の足もと
const ORIGIN := Vector2(240, 152)      # 光のすじが出る所（三脚から下がる「残り火のかご」）
const EMBLEM := Vector2(273, 146)      # レベルの丸いかざり
const EMBLEM_BIG := 1.65               # 大きさ（もとの絵の何倍か。ユーザー 2027-01-02「レベルをもっと見やすく」）
const C_GOLD := UiSkin.C_GOLD
const C_TEXT := Color(0.89, 0.87, 0.82)
const C_DIM := Color(0.51, 0.5, 0.55)
const C_GREEN := Color(0.55, 0.92, 0.51)
const C_RED := Color(0.98, 0.42, 0.36)
const INK := Color(0.03, 0.02, 0.05)

var _tab_k := 0.0            # ページを変えた直後の光
var tab := 0                 # 上のページ（TABS の番号）
var on_tabs := false         # いま タブの上にいるか（上で入る・下で中身へ）
var _page: CanvasLayer       # 「かがり火へ移動」「ワールド」の中身
var _own: Array = []         # 「強くなる」だけの物
var index := 0               # えらんでいる数字（STATS の番号）
var _t := 0.0
var _fx: Array = []          # 動いている演出（{"kind", "t", "dur", ...}）
var _pending := [0, 0, 0, 0, 0]     # 飛んでいる途中で、まだ ともっていない星の数
var _flare := 0.0            # 上げた直後、炎が大きくなる残り時間
var _deny := 0.0             # 経験値が足りないとき、字がゆれる残り時間
var _level_t := 0.0          # 「レベルアップ！」を出す残り時間
var _font: Font
var _hero: TextureRect
var _hero_tex: AtlasTexture
var _rest_regions: Array = []
var _canvas: Control
var _glow: Control
var _fire_frames: SpriteFrames
var _tour: Tour              # はじめて開いた時の 画面の見方


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = get_theme_default_font()
	# 暗い幕。まん中は うしろの景色が少しすけ、上と下の字の所は ほぼ真っ暗にする
	for part in [[0, 64, 0.96], [64, 132, 0.92], [196, 74, 0.97]]:
		var back := ColorRect.new()
		back.color = Color(0.03, 0.022, 0.06, part[2])
		back.position = Vector2(0, part[0])
		back.size = Vector2(480, part[1])
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
	# かがり火のそばで ひざをつく主人公（今の装備の姿）
	_hero_tex = AtlasTexture.new()
	_hero_tex.atlas = Game.hero_texture()
	_hero_tex.region = Rect2(0, 0, 128, 96)
	_hero = TextureRect.new()
	_hero.texture = _hero_tex
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.size = Vector2(128, 96)
	_hero.position = Vector2(FIRE.x - 44.0 - 64.0, FIRE.y - 90.0)     # 足もとを かがり火の地面に合わせる
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/player_look.gdshader")
	_hero.material = look
	add_child(_hero)
	_glow = Control.new()
	_glow.size = Vector2(480, 270)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_paint_glow)
	add_child(_glow)
	move_child(_glow, _hero.get_index())      # 明かりは主人公のうしろ
	_own = [_hero, _glow, UiSkin.panel(self, Vector2(6, 198), Vector2(468, 46))]
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	visible = false


func open(p: Player) -> void:
	visible = true
	tab = 0
	on_tabs = false
	_show_page()
	_fx.clear()
	_pending = [0, 0, 0, 0, 0]
	_flare = 0.0
	_deny = 0.0
	_level_t = 0.0
	_hero_tex.atlas = Game.hero_texture()
	Game.apply_look(_hero.material as ShaderMaterial)
	_rest_regions.clear()
	if p != null and p.sprite != null and p.sprite.sprite_frames.has_animation("rest"):
		var frames := p.sprite.sprite_frames
		for i in frames.get_frame_count("rest"):
			var tex := frames.get_frame_texture("rest", i) as AtlasTexture
			if tex != null:
				_rest_regions.append(tex.region)
	if not Tutor.quiet and not Tutor.seen("fire_tour"):
		start_tour()


## はじめて かがり火の画面を開いた時の説明。［明るくする所, 言葉, 札の場所, 出しておくタブ］。ワールドのタブは、新しいワールドが出た時に別に説明する（ユーザー 2027-01-02）
func start_tour() -> void:
	Game.collected.append("tip_fire_tour")
	var page := func(r: Rect2) -> Rect2:      # 移動の画面の中の場所（タブの下に ちぢめて出る）
		return Rect2(r.position * PAGE_SCALE + Vector2(240.0, 270.0) * (1.0 - PAGE_SCALE), r.size * PAGE_SCALE)
	_tour = Tour.new()
	_tour.who = "篝火"
	_tour.steps = [
		[[Rect2(150, 112, 120, 84)], ["篝火は、旅の途中で体を休める場所。", "休むと、減ったHPが全部回復し、", "使った回復びんの本数も元に戻る。", "ただし、倒した敵も生き返るので気をつけよう。"], Vector2(110, 14), 0],
		[[Rect2(416, 4, 61, 24)], ["この青い玉は「経験値」。右の数字は、いま持っている量。", "敵を倒すと青い玉が落ちるので、近くで E を押して拾おう。", "HPが無くなって倒れると、持っている経験値を全部落とす。", "落とした場所まで戻って触れれば、取り戻せる。"], Vector2(110, 40), 0],
		[[Rect2(4, 30, 472, 116)], ["経験値を使うと、主人公の5つの力を強くできる。", "左右の矢印で強くしたい力を選び、E で1つ上げる。", "1つ上げるたびに、線の上の星が1つ光る。"], Vector2(90, 156), 0],
		[[Rect2(5, 197, 470, 48)], ["ここには、選んだ力の説明が出る。", "左は、力を上げると主人公の数字がどう変わるか。", "右の「必要」は、上げるのに使う経験値の量。", "足りない時は赤い字になる。"], Vector2(70, 98), 0],
		[[Rect2(268, 142, 206, 54)], ["ここに、いまのレベルが出る。", "5つの力のどれかを、合わせて%d回上げるたびに、" % Game.LEVEL_STEP, "レベルが1つ上がる。"], Vector2(90, 58), 0],
		[[Rect2(4, 2, 408, 27)], ["ここで画面を切り替えられる。", "↑ を押すとこの列に移り、左右の矢印で画面を選ぶ。", "次は「かがり火へ移動」の画面を説明する。"], Vector2(70, 46), 0],
		[[page.call(Rect2(2, 50, 170, 200))], ["いままでに火をともした篝火の一覧。", "上下の矢印で行きたい篝火を選び、", "E を押すと、そこへすぐに移動できる。"], Vector2(190, 120), 1],
		[[page.call(Rect2(175, 50, 302, 200))], ["その場所で手に入る、", "素材の一覧。", "右の顔は、その素材を", "落とす敵。", "集めたい素材がある時は、", "ここで、どの敵を", "倒せばいいか調べよう。"], Vector2(2, 74), 1],
		[[page.call(Rect2(0, 0, 480, 49))], ["ここには、選んだ場所の名前と、そこにいるボスが出る。", "「目安」は、ボスと戦う前に上げておきたいレベル。", "右上の数字は、見つけた宝の数と、全部の宝の数。"], Vector2(80, 92), 1],
		[[Rect2(0, 246, 480, 24)], ["その画面で使えるボタンは、いつも下に出ている。", "休み終わったら、D を押して立ち上がろう。"], Vector2(110, 176), 0],
	]
	_tour.moved.connect(func(i: int):
		var want: int = _tour.steps[i][3]
		if tab != want:
			tab = want
			_tab_k = 1.0
			_show_page())
	_tour.finished.connect(func(): _tour = null)
	add_child(_tour)


func close() -> void:
	visible = false
	if _tour != null:
		_tour.queue_free()
		_tour = null
	if _page != null:
		_page.queue_free()
		_page = null


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_flare = maxf(0.0, _flare - delta)
	_tab_k = maxf(0.0, _tab_k - delta * 3.0)
	_deny = maxf(0.0, _deny - delta)
	_level_t = maxf(0.0, _level_t - delta)
	if not _rest_regions.is_empty():
		_hero_tex.region = _rest_regions[int(_t * 3.0) % _rest_regions.size()]
	var i := 0
	while i < _fx.size():
		var f: Dictionary = _fx[i]
		f["t"] += delta
		if f["t"] >= f["dur"]:
			_fx.remove_at(i)
			_fx_done(f)
		else:
			i += 1
	_canvas.queue_redraw()
	_glow.queue_redraw()


## hud.gd から呼ばれる。キーを1つ受けとる。
## 左右＝ステータス。上＝タブへ。タブの上では 左右で となりのタブへ動き、中身がすぐ出る。下（か E）＝中身へ（ユーザー 2027-01-02）
func handle(event: InputEvent) -> void:
	if not event.is_pressed() or event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if _tour != null:
		_tour.press(event)
		return
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	var ok := event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept")
	var right := event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true)
	var left := event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true)
	var up := event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true)
	var down := event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true)
	if event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		picked.emit("leave")
	elif key == KEY_W or key == KEY_TAB or event.is_action_pressed("guard"):      # Q・W は どこにいても となりのタブへ
		_turn(1)
	elif key == KEY_Q or event.is_action_pressed("heal"):
		_turn(-1)
	elif on_tabs:
		if right or left:
			_turn(1 if right else -1)
		elif (down or ok) and not event.is_echo():
			on_tabs = false
			Game.sfx("ui", -8.0)
	elif up and (_page == null or _page.at_top()):
		if not event.is_echo():
			on_tabs = true
			Game.sfx("ui", -8.0)
	elif _page != null:
		_page._input(event)
	elif ok:
		_raise()
	elif right or left:
		index = posmod(index + (1 if right else -1), STATS.size())
		Game.sfx("ui", -10.0)


func _turn(step: int) -> void:
	tab = posmod(tab + step, TABS.size())
	_tab_k = 1.0
	Game.sfx("ui", -10.0)
	_show_page()


## えらんだタブの中身を出す。「強くなる」は この画面、ほかは travel_menu.gd と world_map.gd を タブの下に ちぢめて置く
func _show_page() -> void:
	if _page != null:
		_page.queue_free()
		_page = null
	var script: String = TABS[tab]["page"]
	for n in _own:
		n.visible = script == ""
	if script == "":
		return
	_page = CanvasLayer.new()
	_page.set_script(load(script))
	_page.host = self
	_page.scale = Vector2(PAGE_SCALE, PAGE_SCALE)
	_page.offset = Vector2(240.0 * (1.0 - PAGE_SCALE), 270.0 * (1.0 - PAGE_SCALE))
	add_child(_page)
	_page.set_process_input(false)      # キーは handle から わたす


## 中身の画面から ほかの かがり火・ワールドへ飛ぶ時に呼ばれる。この画面を とじる（中身は 自分で消える）
func let_go() -> void:
	_page = null
	picked.emit("leave")


## えらんでいる数字を1つ上げる。経験値が飛んで、星がともる
func _raise() -> void:
	var id: String = STATS[index]["id"]
	var level := Game.player_level()
	if not Game.try_level_up(id):
		_deny = 0.35
		Game.sfx("ui", -4.0, 0.0)
		return
	Game.sfx("soul", -4.0)
	_flare = 0.4
	_pending[index] += 1
	var value: int = Game.get(id)
	_fx.append({"kind": "fly", "t": 0.0, "dur": 0.24, "stat": index, "slot": (value - 1) % RING,
		"wrap": value % RING == 0, "level": Game.player_level() > level})


func _fx_done(f: Dictionary) -> void:
	if f["kind"] != "fly":
		return
	var i: int = f["stat"]
	_pending[i] = maxi(0, _pending[i] - 1)
	Game.sfx("loot_gem", -9.0)
	_fx.append({"kind": "pop", "t": 0.0, "dur": 0.4, "at": _slot(i, f["slot"]), "color": STATS[i]["color"]})
	if f["wrap"]:              # 星が10個そろった：すじ全体が光る
		_fx.append({"kind": "beam", "t": 0.0, "dur": 0.6, "stat": i})
	if f["level"]:             # レベルが上がった：丸いかざりから金の輪が広がる
		_fx.append({"kind": "ring", "t": 0.0, "dur": 0.7})
		_level_t = 1.3
		Game.sfx("skill", -3.0, 0.0)


## 光のすじの上の、星を置く場所
func _slot(stat: int, k: int) -> Vector2:
	var tip: Vector2 = STATS[stat]["tip"]
	var start := ORIGIN + (tip - ORIGIN).normalized() * 30.0
	return start.lerp(tip, k / float(RING - 1)).round()


## その数字を上げると何が変わるか。[名前, 今の値] のならび
func _numbers(id: String) -> Array:
	match id:
		"vitality":
			return [["HP", "%d" % roundi(Game.max_hp())]]
		"endurance":
			return [["スタミナ", "%d" % roundi(Game.max_stamina())]]
		"strength":
			return [["攻撃力", "%d" % Game.attack_power()]]
		"defense":
			return [["ダメージ", "−%d％" % Game.defense_power()], ["盾のスタミナ", "−%d％" % roundi((1.0 - Game.guard_cost_mult()) * 100.0)]]
		"magic":
			return [["魔法", "%d" % Game.magic_power()], ["最大MP", "%d" % roundi(Game.max_mp())]]
	return []


## 装備で足されている点（防御力と魔力だけ）
func _bonus(id: String) -> int:
	if id == "defense":
		return Game.defense_total() - Game.defense
	if id == "magic":
		return Game.magic_total() - Game.magic
	return 0


# ------------------------------------------------------------------ 絵
func _paint() -> void:
	if tab > 0:
		_paint_top()
		return
	var a := 1.0
	_paint_fire()
	for i in STATS.size():
		_paint_ray(i, a)
	_paint_emblem(a)
	for i in STATS.size():
		_paint_label(i, a)
	_paint_top()
	_paint_preview()
	_paint_keys()
	_paint_fx()


## かがり火の明かり（よこ長の丸を重ねる）。下のわくに かからないよう、別の層に描く
func _paint_glow() -> void:
	_glow.draw_set_transform(FIRE + Vector2(0, -8), 0.0, Vector2(1.0, 0.62))
	var glow := 1.0 + _flare * 1.5 + sin(_t * 7.0) * 0.06
	for k in 8:
		var r := 84.0 - k * 10.0
		_glow.draw_circle(Vector2.ZERO, r, Color(1.0, 0.56, 0.2, 0.022 * glow * (k + 1)))
	_glow.draw_set_transform(Vector2.ZERO)


## かがり火（ステージに置いてあるのと同じ絵。resources/bonfire_frames.tres）
func _paint_fire() -> void:
	var c := _canvas
	if _fire_frames == null:
		_fire_frames = load("res://resources/bonfire_frames.tres")
	var n := _fire_frames.get_frame_count("lit")
	c.draw_texture(_fire_frames.get_frame_texture("lit", int(_t * 11.0) % n), FIRE + Vector2(-32, -62))
	# 上げた直後：かごが明るく光って、火の粉がふき上がる
	if _flare > 0.0:
		var k := _flare / 0.4
		c.draw_circle(ORIGIN, 7.0 + (1.0 - k) * 9.0, Color(1.0, 0.8, 0.4, 0.5 * k))
		c.draw_circle(ORIGIN, 4.0, Color(1.0, 0.97, 0.8, 0.8 * k))
		for s in 8:
			var a := s * 0.785 + 0.3
			var at := FIRE + Vector2(cos(a) * (4.0 + (1.0 - k) * 14.0), -24.0 - (1.0 - k) * (22.0 + s * 3.0))
			c.draw_rect(Rect2(roundf(at.x), roundf(at.y), 1, 1), Color(1.0, 0.85, 0.45, k))


func _paint_ray(i: int, a: float) -> void:
	var c := _canvas
	var st: Dictionary = STATS[i]
	var col: Color = st["color"]
	var sel := i == index and not on_tabs
	var shown: int = Game.get(st["id"]) - _pending[i]
	var lit := shown % RING
	var big := shown / RING
	var first := _slot(i, 0)
	var last := _slot(i, RING - 1)
	# 道すじ。星が1回そろったあとは、色のついた光の線になる
	if big > 0:
		c.draw_line(first, last, Color(col, (0.55 if sel else 0.36) * a), 2.0)
	else:
		c.draw_line(first, last, Color(0.6, 0.6, 0.72, (0.5 if sel else 0.26) * a), 1.0)
	for k in RING:
		var at := _slot(i, k)
		if k < lit:
			var bright := col.lightened(0.25 if big > 0 else 0.0)
			_diamond(at, 4.0, Color(INK, a))
			_diamond(at, 3.0, Color(bright, a))
			c.draw_rect(Rect2(at.x - 1, at.y - 1, 1, 1), Color(1, 1, 1, 0.7 * a))
		elif sel and k == lit and _pending[i] == 0:
			# 次にともる星：白く またたく
			var blink := 0.55 + 0.45 * sin(_t * 6.0)
			c.draw_circle(at, 6.0, Color(col, 0.22 * blink))
			_diamond(at, 4.5, Color(INK, 0.8))
			_diamond(at, 3.0, Color(0.92, 1.0, 0.88, 0.5 + 0.5 * blink))
		else:
			c.draw_rect(Rect2(at.x - 1, at.y - 1, 2, 2), Color(0.66, 0.66, 0.8, (0.95 if sel else 0.6) * a))


func _paint_label(i: int, a: float) -> void:
	var c := _canvas
	var st: Dictionary = STATS[i]
	var sel := i == index and not on_tabs
	var value: int = Game.get(st["id"])
	var shown: int = value - _pending[i]
	var big := shown / RING
	var text := "%s %d" % [st["name"], value + 1]
	var bonus := _bonus(st["id"])
	var bonus_text := "＋%d" % bonus if bonus > 0 else ""
	var stars := mini(big, 3)
	var more := "×%d" % big if big > 3 else ""
	var width := 18.0 + _width(text) + _width(bonus_text) + (stars if more == "" else 1) * 10.0 + _width(more)
	var pos: Vector2 = st["label"]
	pos.x = minf(pos.x, 470.0 - width)
	if sel:
		c.draw_rect(Rect2(pos.x - 3, pos.y + 21, width + 4, 1), Color(C_GOLD, 0.8))
	c.draw_texture(UiSkin.tex("stat_" + st["id"]), pos + Vector2(0, 5), Color(1, 1, 1, a))
	var x := pos.x + 18.0
	x += _txt(Vector2(x, pos.y), text, Color(C_GOLD if sel else C_TEXT, a))
	if bonus_text != "":
		x += _txt(Vector2(x, pos.y), bonus_text, Color(C_GREEN, a))
	# 大きな星（星が10個そろうごとに1つ）
	for k in (stars if more == "" else mini(big, 1)):
		_star(Vector2(x + 6, pos.y + 11), Color(1.0, 0.86, 0.45, a))
		x += 10.0
	if more != "":
		_txt(Vector2(x + 1, pos.y), more, Color(C_GOLD, a))


func _paint_emblem(a: float) -> void:
	var c := _canvas
	var tex := UiSkin.tex("emblem")
	var mid := EMBLEM + Vector2(14, 14) * EMBLEM_BIG
	for g in 4:       # うしろの ほのかな光
		c.draw_circle(mid, 20.0 + g * 5.0, Color(1.0, 0.76, 0.36, 0.07), true, -1.0, true)
	c.draw_texture_rect(tex, Rect2(EMBLEM, tex.get_size() * EMBLEM_BIG), false)
	var level := "%d" % Game.player_level()
	var size := 26 if level.length() < 3 else 20
	_txt(Vector2(mid.x - _width(level, size) * 0.5, mid.y - 1.0 - _font.get_height(size) * 0.5), level, Color(1.0, 0.95, 0.78), size)
	# 次のレベルまで：小さなますが うまっていく
	var x := EMBLEM.x + 28.0 * EMBLEM_BIG + 6.0
	_txt(Vector2(x, EMBLEM.y - 1), "レベル %s" % level, C_GOLD)
	var done := Game.stat_points() % Game.LEVEL_STEP
	for k in Game.LEVEL_STEP:
		var r := Rect2(x + 1 + k * 15, EMBLEM.y + 21, 12, 5)
		c.draw_rect(r.grow(1.0), Color(INK, a))
		c.draw_rect(r, Color(C_GOLD if k < done else Color(0.34, 0.31, 0.38), a))
	_txt(Vector2(x, EMBLEM.y + 27), "次まで あと%d回" % Game.level_ups_left(), Color(C_TEXT, a))


func _paint_top() -> void:
	var c := _canvas
	UiSkin.tabs(c, 10.0, 412.0, 5.0, TABS.map(func(t): return [t["label"], t["icon"]]), tab, "<", ">", maxf(_tab_k, 0.75 + 0.25 * sin(_t * 5.0) if on_tabs else 0.0), 12)
	var souls := "%d" % Game.souls
	var sx := 468.0 - _width(souls)
	_txt(Vector2(sx, 7), souls, C_TEXT)
	c.draw_texture(UiSkin.tex("ember"), Vector2(sx - 17, 10))


func _paint_preview() -> void:
	var c := _canvas
	var st: Dictionary = STATS[index]
	var id: String = st["id"]
	var value: int = Game.get(id)
	# 1つ上げたときの数字を、ためしに計算する
	var before := _numbers(id)
	Game.set(id, value + 1)
	var after := _numbers(id)
	Game.set(id, value)
	c.draw_texture(UiSkin.tex("stat_" + id), Vector2(16, 206))
	var x := 34.0
	x += _txt(Vector2(x, 201), "%s %d " % [st["name"], value + 1], C_TEXT)
	_txt(Vector2(x, 201), "» %d" % (value + 2), C_GREEN)
	var cost := Game.level_cost()
	var enough := Game.souls >= cost
	var need := "必要 %d" % cost
	var shake := sin(_deny * 70.0) * 3.0 if _deny > 0.0 else 0.0
	_txt(Vector2(462.0 - _width(need) + roundf(shake), 201), need, C_GOLD if enough else C_RED)
	x = 34.0
	for k in before.size():
		x += _txt(Vector2(x, 220), "%s %s " % [before[k][0], before[k][1]], C_TEXT)
		x += _txt(Vector2(x, 220), "» %s" % after[k][1], C_GREEN) + 14.0


func _paint_keys() -> void:
	var x := 10.0
	if on_tabs:
		x = _key(x, "左右", "タブ")
		x = _key(x, "下", "中へ")
	else:
		x = _key(x, "E", "上げる")
		x = _key(x, "左右", "えらぶ")
		x = _key(x, "上", "タブへ")
	_key(x, "D", "立ち上がる")


func _paint_fx() -> void:
	var c := _canvas
	for f in _fx:
		var p: float = f["t"] / f["dur"]
		match f["kind"]:
			"fly":             # 経験値が、かがり火から星の場所へ飛ぶ
				var to := _slot(f["stat"], f["slot"])
				var at := ORIGIN.lerp(to, ease(p, 0.5)) + Vector2(0, -sin(p * PI) * 10.0)
				var col: Color = STATS[f["stat"]]["color"]
				c.draw_circle(at, 5.0, Color(col, 0.35))
				_diamond(at, 3.0, Color(1.0, 0.95, 0.8))
				for k in 3:
					var back := ORIGIN.lerp(to, ease(maxf(0.0, p - 0.06 * (k + 1)), 0.5))
					c.draw_rect(Rect2(back.x - 1, back.y - 1, 2, 2), Color(1.0, 0.8, 0.4, 0.6 - k * 0.18))
			"pop":             # 星がともる：白い ひし形が広がって、火花が飛ぶ
				var at: Vector2 = f["at"]
				var col: Color = f["color"]
				_diamond(at, 3.0 + (1.0 - p) * 5.0, Color(1, 1, 1, (1.0 - p) * 0.9))
				c.draw_arc(at, 4.0 + p * 12.0, 0.0, TAU, 16, Color(col.lightened(0.4), (1.0 - p) * 0.8), 1.0)
				for k in 6:
					var d := Vector2.from_angle(k * TAU / 6.0 + 0.4) * (4.0 + p * 14.0)
					c.draw_rect(Rect2(at.x + d.x - 1, at.y + d.y - 1, 2, 2), Color(1.0, 0.92, 0.7, 1.0 - p))
			"beam":            # 星が10個そろった：すじ全体が光る
				var i: int = f["stat"]
				c.draw_line(_slot(i, 0), _slot(i, RING - 1), Color(1, 1, 1, (1.0 - p) * 0.9), 3.0 + (1.0 - p) * 3.0)
				c.draw_circle(_slot(i, RING - 1), 6.0 + p * 16.0, Color(1.0, 0.9, 0.6, (1.0 - p) * 0.5))
			"ring":            # レベルアップ：金の輪が広がる
				var mid := EMBLEM + Vector2(14, 14) * EMBLEM_BIG
				c.draw_arc(mid, 12.0 + p * 70.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.46, (1.0 - p) * 0.9), 2.0)
				c.draw_arc(mid, 12.0 + p * 44.0, 0.0, TAU, 32, Color(1.0, 0.96, 0.8, (1.0 - p) * 0.6), 1.0)
	if _level_t > 0.0:
		var show := clampf(_level_t / 0.3, 0.0, 1.0)
		var rise := (1.3 - _level_t) * 6.0
		var text := "レベルアップ！"
		_txt(Vector2(240.0 - _width(text, 32) * 0.5, 96.0 - roundf(rise)), text, Color(1.0, 0.9, 0.55, show), 32)


# ------------------------------------------------------------------ 小さな道具
func _width(s: String, size := UiSkin.FS) -> float:
	if s == "":
		return 0.0
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## 字を書く（黒いふちつき）。pos は字の左上。書いた幅を返す
func _txt(pos: Vector2, s: String, col: Color, size := UiSkin.FS) -> float:
	if s == "":
		return 0.0
	var base := Vector2(roundf(pos.x), roundf(pos.y) + _font.get_ascent(size))
	_canvas.draw_string_outline(_font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(INK, col.a))
	_canvas.draw_string(_font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return _width(s, size)


func _key(x: float, k: String, label: String) -> float:
	return UiSkin.button(_canvas, Vector2(x, 249), k, label)


func _diamond(at: Vector2, r: float, col: Color) -> void:
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)


## 大きな星（金色の ひし形。まん中が白く光る）
func _star(at: Vector2, col: Color) -> void:
	_diamond(at, 6.0, Color(INK, col.a))
	_diamond(at, 4.5, col)
	_diamond(at, 2.0, Color(1.0, 0.98, 0.86, col.a))
