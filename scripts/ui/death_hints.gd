class_name DeathHints
extends CanvasLayer
## ゲームオーバーのあと、再開するまで流す「旅のヒント」（動画と文）。
## 出ている間に 後ろでステージを読み直し、時間を止めておく。E で 篝火から再開。
## 動画は tools/film.sh <id>（場面は tools/film.gd の f_hint_…）→ assets/lessons/<id>.ogv

## [動画の id, しるし, 名前, 文]
const STEPS := [
	["hint_kill", "attack", "敵を倒す", ["敵を倒すと、素材とお金、経験値を落とす。", "どの敵が何を落とすかは、篝火の画面で調べられる。"]],
	["hint_loot", "interact", "素材を集める", ["落ちた物の近くで E を押すと、拾うことができる。", "集めた素材は、武器や防具を作る材料になる。"]],
	["hint_forge", "forge", "装備を錬成する", ["鍛冶場では、素材とお金を使って武器や防具を作れる。", "強い装備にすると、敵と戦うのが楽になる。"]],
	["hint_level", "fire", "経験値で強くなる", ["篝火で休むと、経験値を使ってステータスを上げられる。", "ステータスを%d回上げるたびに、レベルも1つ上がる。"]],
]
const SCREEN := Rect2(104, 40, 272, 153)
const SHORT := 5.0         ## 1つのヒントを 最低これだけ見せる（秒）
const WAIT := 0.7          ## 出てすぐの連打で 消えないように

static var now: DeathHints = null     ## 出ている間は hud.gd が キーを受けない
static var _next := 0                 ## 次に倒れた時は、前に見たヒントの つづきから

var i := 0
var ready_to_go := false              ## ステージの読み直しが終わった
var _t := 0.0
var _step_t := 0.0
var _a := 0.0
var _leaving := false
var _c: Control
var _v: VideoStreamPlayer


static func start(tree: SceneTree) -> DeathHints:
	var h := DeathHints.new()
	tree.root.add_child(h)
	return h


func _ready() -> void:
	now = self
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	i = _next % STEPS.size()
	_c = Control.new()
	_c.size = Vector2(480, 270)
	_c.draw.connect(_paint)
	add_child(_c)
	_v = VideoStreamPlayer.new()
	_v.expand = true
	_v.volume_db = -80.0
	_v.position = SCREEN.position
	_v.size = SCREEN.size
	_v.finished.connect(_on_finished)
	add_child(_v)
	# まっ暗なうちに 読み直す
	await get_tree().process_frame
	Game.reload_level()
	await get_tree().scene_changed
	get_tree().paused = true
	get_tree().root.move_child(self, -1)      # キーを いちばん先に受ける
	ready_to_go = true
	_turn(0)


func _exit_tree() -> void:
	if now == self:
		now = null


func _on_finished() -> void:
	if _leaving:
		return
	if _step_t >= SHORT:
		_turn(1)
	else:
		_v.play()


func _turn(step: int) -> void:
	i = posmod(i + step, STEPS.size())
	_next = i + 1
	_step_t = 0.0
	_v.stream = Lessons.clip(STEPS[i][0])
	if _v.stream != null:
		_v.play()


func _process(delta: float) -> void:
	if not ready_to_go:
		_c.queue_redraw()
		return
	_t += delta
	_step_t += delta
	if _v.stream == null and _step_t > SHORT + 1.0:
		_turn(1)
	_a = move_toward(_a, 0.0 if _leaving else 1.0, delta * 3.5)
	_v.modulate.a = _a * clampf(_step_t * 4.0, 0.0, 1.0)
	if _leaving and _a <= 0.0:
		get_tree().paused = false
		queue_free()
	_c.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	if not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if _leaving or not ready_to_go or event.is_echo() or _t < WAIT:
		return
	if event.is_action_pressed("ui_right"):
		_turn(1)
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_left"):
		_turn(-1)
		Game.sfx("ui", -10.0)
	elif ["interact", "ui_accept", "attack"].any(func(k): return event.is_action_pressed(k)):
		_leaving = true
		Game.sfx("ui", -6.0)


func _paint() -> void:
	# 後ろは、消える時まで まっ暗
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.012, 0.01, 0.02, _a if _leaving else 1.0))
	if _a <= 0.0:
		return
	_c.modulate.a = 1.0
	var st: Array = STEPS[i]
	var k := _a
	# 上：強くなるまでの流れ。いま見ている所が光る
	var w := 0.0
	for s in STEPS:
		w += UiSkin.width(s[2], UiSkin.FS_S) + 18.0
	var gap := 16.0
	var x := 240.0 - (w + gap * (STEPS.size() - 1)) * 0.5
	for n in STEPS.size():
		var hot := n == i
		_c.draw_texture_rect(UiSkin.button_art(STEPS[n][1]), Rect2(x, 11, 15, 15), false, Color(1.2, 1.15, 1.05, k) if hot else Color(0.6, 0.6, 0.6, 0.75 * k))
		var tw := UiSkin.width(STEPS[n][2], UiSkin.FS_S)
		UiSkin.text(_c, Vector2(x + 18, 10), STEPS[n][2], Color(UiSkin.C_GOLD, k) if hot else Color(0.66, 0.63, 0.60, 0.8 * k), UiSkin.FS_S, 0)
		if hot:
			_c.draw_rect(Rect2(x, 29, tw + 18.0, 1.5), Color(UiSkin.C_GOLD, k))
		x += tw + 18.0
		if n < STEPS.size() - 1:      # つぎへの矢じり
			var m := Vector2(x + gap * 0.5, 18.5)
			_c.draw_polyline([m + Vector2(-2, -3), m + Vector2(1.5, 0), m + Vector2(-2, 3)], Color(0.72, 0.58, 0.34, 0.8 * k), 1.2, true)
			x += gap
	_c.draw_rect(SCREEN.grow(2.0), Color(0, 0, 0, k))
	_c.draw_rect(SCREEN.grow(2.0), Color(0.72, 0.58, 0.34, k), false, 1.0)
	var y := SCREEN.end.y + 7.0
	for line: String in st[3]:
		UiSkin.text_center(_c, Vector2(240, y), line % Game.LEVEL_STEP if line.contains("%d") else line, Color(0.94, 0.91, 0.85, k), UiSkin.FS_S)
		y += 16.0
	if Game.has_drop:
		UiSkin.text_center(_c, Vector2(240, y + 1.0), "落とした経験値 %d は、倒れた場所に戻って触れれば取り戻せる。" % Game.drop_amount, Color(0.62, 0.80, 1.0, k), UiSkin.FS_S)
	UiSkin.button(_c, Vector2(16, 250), "←→", "ほかのヒント", false, UiSkin.FS_S, "lr", 0.0, k)
	var bw := UiSkin.button_width("E", "篝火から再開する")
	UiSkin.button(_c, Vector2(464 - bw, 250), "E", "篝火から再開する", _t > WAIT, UiSkin.FS_S, "fire", 0.0, k)
