class_name StageMove
extends CanvasLayer
## ステージを移るときの演出。Game の子なので、ステージを読み直しても消えない（Game.move_stage から呼ぶ）。
## 流れ：主人公が門へ歩いて入り、門の光がふくらむ → 門を中心に画面が丸く閉じる → ステージを読む
##   → 行き先の札（景色が ゆっくり流れる窓・ステージの名前・目安のレベル）→ 主人公を中心に 丸く開く
## 札は、攻撃・ジャンプ・調べる のボタンで早送りできる。札を出している間、ゲームは止まっている。
## テスト（tools/test.tscn）では、ほかの担当のテストが待たずにすむよう 切ってある（enabled）。演出のテストは stage_move。

static var enabled := true


static func _static_init() -> void:
	for a in OS.get_cmdline_args():
		if "res://tools/test" in a:
			enabled = false

const OUT_T := 0.8        # 丸く閉じるまで
const OUT_QUICK := 0.45   # 札なしのとき（錬成所の出入り）
const IN_T := 0.75        # 丸く開くまで
const HOLD := 2.5         # 札を出しておく時間
const CARD_OUT := 0.4
const VIEW_MID := 112.0   # 景色の窓のまん中の高さ
const VIEW_H := 108.0
const DARK := Color(0.07, 0.06, 0.09)

var busy := false
var _phase := ""
var _t := 0.0
var _ct := 0.0            # 札が出てからの時間
var _with_card := true
var _hop := Callable()    # 同じステージの中を移るとき（小道・ほら穴）、画面が まっ暗な間にすること
var _from: Node2D = null
var _hero: Player = null
var _old_scene: Node = null
var _wait := 0
var _freed := false
var _center := Vector2(240, 135)
var _iris: ColorRect
var _mat: ShaderMaterial
var _card: Control
var _view: Control
var _edge: GradientTexture1D      # 窓の左右を 黒へ とかす絵
var _layers: Array = []   # [絵, 流れる速さ, 左のずれ, 上のずれ, 大きさの倍率]
var _tint := Color.WHITE
var _small := ""
var _big := ""
var _below := ""
var _view_y := 70.0       # 景色のどの高さを窓に出すか


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_iris = ColorRect.new()
	_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/iris.gdshader")
	_iris.material = _mat
	_iris.visible = false
	add_child(_iris)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 1))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.35, Color(0, 0, 0, 0.55))
	_edge = GradientTexture1D.new()
	_edge.gradient = g
	_edge.width = 128
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	_card.draw.connect(_paint_card)
	add_child(_card)
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint_view)
	_card.add_child(_view)


## いま、札でステージの名前を見せている（または これから見せる）か。HUD の「ステージ名の知らせ」を出さないために聞く
func shows_name() -> bool:
	return busy and _with_card


## from＝入っていく門（無ければ主人公を中心に閉じる）。with_card＝行き先の札を出すか
func start(from: Node2D, with_card: bool) -> void:
	if busy:
		return
	if not enabled:
		Game.reload_level()
		return
	_hop = Callable()
	_begin(from, with_card)


## 同じステージの中の別の場所へ移る（side_way.gd）。閉じ方・開き方はステージ移動と同じ。暗い間に swap を呼ぶ。札は出さない
func hop(from: Node2D, swap: Callable) -> void:
	if busy:
		return
	_hop = swap
	_begin(from, false)


func _begin(from: Node2D, with_card: bool) -> void:
	busy = true
	_with_card = with_card
	_from = from
	_hero = get_tree().get_first_node_in_group("player") as Player
	if _hero != null:
		_hero.cut_walk(from.global_position.x if from != null else _hero.global_position.x)
	_center = _spot(from if from != null else _hero, _center)
	_phase = "out"
	_t = 0.0
	_freed = false
	_set_iris(400.0, 0.0)
	_iris.visible = true
	_sound("stage_leave", "skill", -9.0)


func _process(delta: float) -> void:
	if not busy:
		return
	_t += delta
	match _phase:
		"out": _step_out()
		"load": _step_load()
		"card": _step_card(delta)
		"in": _step_in()


func _step_out() -> void:
	var total := OUT_T if _with_card or _hop.is_valid() else OUT_QUICK
	var k := clampf(_t / total, 0.0, 1.0)
	if is_instance_valid(_from):
		_center = _spot(_from, _center)
	elif is_instance_valid(_hero):
		_center = _spot(_hero, _center)
	_set_iris(lerpf(380.0, 0.0, k * k * (3.0 - 2.0 * k)), sin(k * PI) * 0.6)
	if is_instance_valid(_hero):
		# 門の奥へ入っていく：暗くなって、少し小さくなって、消える
		var deep := smoothstep(0.2, 0.75, k)
		_hero.visuals.modulate = Color.WHITE.lerp(DARK, deep)
		_hero.visuals.modulate.a = 1.0 - smoothstep(0.6, 0.95, k)
	if k >= 1.0:
		_old_scene = get_tree().current_scene
		_phase = "load"
		_t = 0.0
		_wait = 0
		if _hop.is_valid():
			_old_scene = null          # ステージは そのまま。主人公とカメラだけ動かす
			_hop.call()
		else:
			Game.reload_level()


func _step_load() -> void:
	_set_iris(0.0, 0.0)
	var sc := get_tree().current_scene
	if sc == null or sc == _old_scene or not sc.is_node_ready():
		return
	_wait += 1
	if _wait < 3:          # カメラが主人公の所へ落ち着くまで、少し待つ
		return
	_hero = get_tree().get_first_node_in_group("player") as Player
	if _hero != null:
		_hero.cut_walk(_hero.global_position.x)
		_hero.visuals.modulate = DARK
	if _with_card and sc is Level:
		_read_stage(sc as Level)
		get_tree().paused = true
		_freed = true
		_ct = 0.0
		_card.visible = true
		_phase = "card"
		_sound("stage_title", "bell", -12.0)
	else:
		_phase = "in"
		_t = 0.0


func _step_card(delta: float) -> void:
	_ct += delta
	if _ct > 0.7 and _ct < HOLD:
		for a in ["attack", "jump", "interact", "ui_accept"]:
			if InputMap.has_action(a) and Input.is_action_just_pressed(a):
				_ct = HOLD
	_card.queue_redraw()
	_view.queue_redraw()
	if _ct >= HOLD + CARD_OUT:
		_card.visible = false
		get_tree().paused = false
		_phase = "in"
		_t = 0.0


func _step_in() -> void:
	var k := clampf(_t / IN_T, 0.0, 1.0)
	if is_instance_valid(_hero):
		_center = _spot(_hero, _center)
		# 暗がりから出てくる
		_hero.visuals.modulate = DARK.lerp(Color.WHITE, smoothstep(0.1, 0.8, k))
		if k >= 0.5 and not _hero.controllable:
			_hero.cut_end()
	var e := 1.0 - pow(1.0 - k, 2.0)
	_set_iris(lerpf(0.0, 400.0, e), (1.0 - k) * 0.35 * sin(minf(k * 4.0, 1.0) * PI * 0.5))
	if k >= 1.0:
		if is_instance_valid(_hero):
			_hero.visuals.modulate = Color.WHITE
			_hero.cut_end()
		_iris.visible = false
		_phase = ""
		busy = false


## 専用の音（音楽の担当が作る）があれば それを、まだ無ければ 代わりの音を鳴らす
func _sound(n: String, other: String, db: float) -> void:
	var own := ResourceLoader.exists("res://assets/audio/%s.wav" % n)
	Game.sfx(n if own else other, 0.0 if own else db, 0.0)


func _set_iris(radius: float, glow: float) -> void:
	_mat.set_shader_parameter("center", _center)
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("glow", glow)


## その物が、画面（480×270）のどこに見えているか。体のまん中あたり
func _spot(n: Node2D, fallback: Vector2) -> Vector2:
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		return fallback
	var p := n.get_global_transform_with_canvas().origin + Vector2(0, -16)
	return Vector2(clampf(p.x, -40.0, 520.0), clampf(p.y, -40.0, 310.0))


# ---------- 行き先の札 ----------
func _read_stage(lv: Level) -> void:
	var w := Game.world_of(lv.scene_file_path)
	_small = lv.stage_title
	if w >= 0 and w < Game.WORLDS.size() and str(Game.WORLDS[w]["name"]) != lv.stage_subtitle:
		_small = "%s　%s" % [Game.WORLDS[w]["name"], lv.stage_title]
	_big = lv.stage_subtitle
	var goal: Dictionary = Game.stage_goal()
	_below = "目安　レベル %d" % int(goal["level"]) if goal.has("level") else ""
	_tint = lv.darkness.lerp(Color.WHITE, 0.45)
	_layers.clear()
	for row in [["Sky", 1.5, 0.0], ["Far", 5.0, -60.0], ["Near", 10.0, -150.0]]:
		var s := lv.get_node_or_null("Background/%s/Sprite" % row[0]) as Sprite2D
		if s != null and s.texture != null:
			_layers.append([s.texture, row[1], row[2], 0.0, 1.0])
		if row[0] == "Sky":
			# 遠くのお城（castle_view.gd。いまは森だけ）：空のすぐ手前に、小さく置く
			var castle := lv.get_node_or_null("Background/Castle/Sprite") as CastleView
			if castle != null and castle.texture != null:
				var k := castle.small * 1.35
				var size := castle.texture.get_size() * k
				_layers.append([castle.texture, 2.5, 300.0 - size.x * 0.5, 184.0 - size.y, k])


func _paint_card() -> void:
	var c := _card
	var a := clampf(_ct / 0.35, 0.0, 1.0) * (1.0 - clampf((_ct - HOLD) / CARD_OUT, 0.0, 1.0))
	c.draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, 1))
	# 景色の窓：まぶたのように 上下に開く
	var open := 1.0 - pow(1.0 - clampf(_ct / 0.7, 0.0, 1.0), 3.0)
	var has_view := not _layers.is_empty()
	var vh := VIEW_H * open if has_view else 0.0
	_view.position = Vector2(0, VIEW_MID - vh * 0.5)
	_view.size = Vector2(480, vh)
	_view.modulate = Color(1, 1, 1, a)
	var gold := Color(UiSkin.C_GOLD, a)
	if has_view:
		UiSkin.rule_center(c, Vector2(240, VIEW_MID - vh * 0.5 - 2.0), 440.0, open, false, gold)
		UiSkin.rule_center(c, Vector2(240, VIEW_MID + vh * 0.5 + 1.0), 440.0, open, false, gold)
	# 字（少し下から浮かぶ）
	var ta := clampf((_ct - 0.3) / 0.6, 0.0, 1.0) * a
	var slide := (1.0 - clampf((_ct - 0.3) / 0.8, 0.0, 1.0)) * 5.0
	var top := VIEW_MID - VIEW_H * 0.5 if has_view else 100.0
	var bottom := VIEW_MID + VIEW_H * 0.5 if has_view else 112.0
	UiSkin.text_center(c, Vector2(240, top - 22.0), _small, Color(UiSkin.C_GOLD, ta * 0.9), UiSkin.FS_S)
	var size := UiSkin.FS_XL
	while size > UiSkin.FS and UiSkin.width(_big, size) > 440.0:
		size -= 2
	UiSkin.text_center(c, Vector2(240, bottom + 12.0 + slide), _big, Color(1.0, 0.96, 0.84, ta), size, 4)
	UiSkin.rule_center(c, Vector2(240, bottom + 46.0), 150.0, clampf((_ct - 0.5) / 0.7, 0.0, 1.0), true, Color(UiSkin.C_LINE, ta))
	if _below != "":
		UiSkin.text_center(c, Vector2(240, bottom + 52.0), _below, Color(UiSkin.C_DIM, ta), UiSkin.FS_S)


func _paint_view() -> void:
	var v := _view
	var shift := (VIEW_H - v.size.y) * 0.5          # 開いている途中でも、景色は動かさない
	for row in _layers:
		var tex: Texture2D = row[0]
		var x := float(row[2]) - _ct * float(row[1])
		v.draw_texture_rect(tex, Rect2(Vector2(x, float(row[3]) - _view_y - shift), tex.get_size() * float(row[4])), false, _tint)
	# 左右は 黒へ とけこむ
	v.draw_texture_rect(_edge, Rect2(0, 0, 110, v.size.y), false)
	v.draw_set_transform(Vector2(480, 0), 0.0, Vector2(-1, 1))
	v.draw_texture_rect(_edge, Rect2(0, 0, 110, v.size.y), false)
	v.draw_set_transform(Vector2.ZERO)
