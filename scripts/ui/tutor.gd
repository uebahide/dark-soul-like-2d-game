class_name Tutor
extends Node
## 初めての時に、時間を止めて 操作の説明の窓を出す（lesson_view.gd）。hud.gd が置く。
## 　初めての敵 → 通常攻撃／初めての落とし物 → 調べる／初めて素材を拾った → 持ち物／初めて傷ついた → 防御
## 　2体めの敵 → 回避／体力を使い切った → 体力ゲージ／弓を手に入れた → 弓矢／弓を持って 遠くのスイッチの前に来た → 遠くのスイッチ／はじめての木の橋 → 橋から降りる／崖のしるし（ledge_tips）のそば → 崖を登る
## 一度出したものは Game.collected に "tip_…" で残る（セーブされる）

static var quiet := false      ## true の間は出さない（テスト。tools/test_boot.gd）

var _wait := 1.5               # 次に出せるまで
var _look := 0.0
var _hp := -1.0
var _hurt := false
var _got := false
var _scene: Node
var _bridges := []
var _met := []                 # 会った敵


func _ready() -> void:
	Game.loot_items.connect(func(list: Array):
		if list.any(func(it): return it.id != "gold" and it.id != "souls"):
			_got = true)


static func seen(id: String) -> bool:
	return Game.collected.has("tip_" + id)


func _process(delta: float) -> void:
	if quiet or get_tree().paused or LessonView.now != null or GetShow.active or TalkBox.open > 0 or (Game.mover != null and Game.mover.busy):
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or not p.controllable or p.state == Player.State.DEAD or p.state == Player.State.REST:
		_hp = -1.0
		return
	if _hp >= 0.0 and p.hp < _hp - 0.5:
		_hurt = true
	_hp = p.hp
	_wait -= delta
	_look -= delta
	if _wait > 0.0 or _look > 0.0:
		return
	_look = 0.12
	var id := _next(p)
	if id == "":
		return
	Game.collected.append("tip_" + id)
	_wait = 2.5
	LessonView.pop(get_parent(), id)


func _next(p: Player) -> String:
	if _hurt and not seen("guard") and p.state != Player.State.HURT and Enemy.holder == null:
		return "guard"
	if p.stamina <= 1.0 and not seen("stamina"):
		return "stamina"
	# 敵が画面に入って、近くまで来た時
	for e: Node2D in get_tree().get_nodes_in_group("enemies"):
		if e in _met or not e is Enemy or not e.visible or e.hp <= 0.0 or e.flying:
			continue
		var d: Vector2 = e.global_position - p.global_position
		if absf(d.x) > 130.0 or absf(d.y) > 50.0:
			continue
		_met.append(e)
		if not seen("attack"):
			return "attack"
		if not seen("roll"):
			return "roll"
	var busy := get_tree().get_nodes_in_group("enemies").any(func(e): return e is Enemy and e.visible and e.hp > 0.0 and e.global_position.distance_to(p.global_position) < 90.0)
	if busy:
		return ""
	if p.interact_target is LootDrop and not seen("look"):
		return "look"
	if not seen("drop") and p.is_on_floor() and _at_bridge(p):
		return "drop"
	if not seen("ledge") and p.is_on_floor():      # 崖を登る：ステージに置いた しるし（グループ ledge_tips の Node2D）の そばに来た時
		for s: Node2D in get_tree().get_nodes_in_group("ledge_tips"):
			if absf(s.global_position.x - p.global_position.x) < 40.0 and absf(s.global_position.y - p.global_position.y) < 40.0:
				return "ledge"
	if _got and not seen("bag"):
		return "bag"
	if Game.subs.has("bow") and not seen("bow"):
		return "bow"
	if Game.subs.has("torch") and not seen("torch"):
		return "torch"
	# 遠くのスイッチ（弓で射ると 木の橋が下りる）が見えた時。弓を持ってから
	if Game.subs.has("bow") and not seen("switch"):
		for s: Node2D in get_tree().get_nodes_in_group("bow_switches"):
			if not s.is_on() and absf(s.global_position.x - p.global_position.x) < 230.0 and absf(s.global_position.y - p.global_position.y) < 90.0:
				return "switch"
	return ""


## すり抜けて降りられる 木の橋（絵 wbridge）の上か、すぐ手前に立っているか
func _at_bridge(p: Player) -> bool:
	if _scene != get_tree().current_scene:
		_scene = get_tree().current_scene
		_bridges = _scene.find_children("Bridge*", "Sprite2D", true, false).filter(func(b): return b.texture != null and b.texture.resource_path.get_file().get_basename() == "wbridge")
	for b: Sprite2D in _bridges:
		if absf(p.global_position.x - b.global_position.x) < b.texture.get_width() * 0.5 * absf(b.scale.x) + 26.0 and absf(p.global_position.y - b.global_position.y) < 24.0:
			return true
	return false
