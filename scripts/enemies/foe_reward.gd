class_name FoeReward
extends Node2D
## 強い敵（騎士・魔法使い・大きな獣・強敵）を倒したときの ごほうび（ユーザーの希望 2026-12-31「倒して嬉しいと感じる要素」）。
## ・経験値：たくさんの火の玉が飛び散って、主人公に吸いこまれる（FIRST_SOULS・AGAIN_SOULS）
## ・宝：作るのに手間のかかる錬成素材が★の数だけ、光の柱の中に浮かんで、主人公へ飛んでくる（いつも CHANCE の確率。ユーザーの希望 2026-12-31「確率で入手」）
## ・力：騎士は 回復びん＋1／魔法使いは 魔力が満ちる／獣は 体力が回復する
## 経験値の量は はじめてだけ多い。はじめてかどうかは、敵1体ごとに Game.collected におぼえる。よび出された敵（経験値0）には出ない。
## 宝の中身は TREASURE（そのステージまでの素材で作れる物だけ。装備が早く作れてしまわないように）

## 敵 → [種類, ★の数]。★＝騎士・剣士・魔法使いと、強さ（体力×攻撃）が そのステージのまん中の敵の2倍以上の敵／★★＝5倍以上／★★★＝中ボスと「強敵」（elite）
const KINDS := {
	"heavy_knight": ["knight", 2], "paladin": ["knight", 2], "headless": ["knight", 2], "ice_knight": ["knight", 1], "forge_guard": ["knight", 2], "jailer": ["knight", 2], "assassin": ["knight", 1],
	"w2_knight": ["knight", 1], "w2_duelist": ["knight", 1], "w2_den_boss": ["knight", 3], "w3_hunter": ["knight", 1],
	"mage": ["mage", 1], "nurse": ["mage", 1], "summoner": ["mage", 1], "priest": ["mage", 1], "reaper": ["mage", 2],
	"w2_mage": ["mage", 1], "w2_nurse": ["mage", 1], "w2_summoner": ["mage", 1], "w3_mage": ["mage", 1], "w3_nurse": ["mage", 1], "w3_summoner": ["mage", 1],
	"orc": ["beast", 1], "bloated": ["beast", 1], "ooze": ["beast", 1], "skeleton_fiend": ["beast", 1], "troll": ["beast", 2], "dragon": ["beast", 2], "ice_dragon": ["beast", 2],
	"w2_fiend": ["beast", 1], "w2_orc": ["beast", 1], "w2_troll": ["beast", 2], "w2_golem": ["beast", 1], "w3_fiend": ["beast", 1], "w3_orc": ["beast", 1], "w3_troll": ["beast", 2],
}
## ステージごとの宝 [騎士, 魔法使い, 獣]
const TREASURE := {
	"stage1_forest": ["ingot", "hardbone", "leather"], "stage2_castle": ["alloy", "ingot", "leather"], "stage3_dungeon": ["alloy", "crystal", "leather"],
	"stage4_cathedral": ["alloy", "crystal", "leather"], "stage5_forge": ["alloy", "crystal", "alloy"], "stage6_tomb": ["alloy", "crystal", "alloy"],
	"w2_1_beach": ["goldbar", "crystal", "shellplate"], "w2_2_coral": ["goldbar", "moonpearl", "coralsteel"], "w2_3_town": ["goldbar", "moonpearl", "coralsteel"],
	"w2_4_temple": ["goldbar", "moonpearl", "seacloth"], "w2_5_abyss": ["goldbar", "moonpearl", "coralsteel"], "w2_6_seathrone": ["goldbar", "moonpearl", "coralsteel"],
	"w3_1_swamp": ["venomleather", "moonpearl", "venomleather"], "w3_2_roots": ["thornthread", "moonpearl", "venomleather"], "w3_3_canopy": ["amberorb", "amberorb", "venomleather"],
	"w3_4_hollow": ["amberorb", "amberorb", "thornthread"], "w3_5_mush": ["beetlesteel", "amberorb", "beetlesteel"], "w3_6_crown": ["beetlesteel", "amberorb", "beetlesteel"],
}
## ★の数ごと（0番目は使わない）
const FIRST_SOULS := [0.0, 1.0, 1.5, 1.0]     ## はじめて倒したとき、経験値に足す割合（強敵は もとが4倍）
const AGAIN_SOULS := [0.0, 0.5, 0.75, 0.5]
const CHANCE := [0.0, 0.25, 0.4, 0.6]         ## 宝が出る確率（はじめても同じ）。宝の数は★の数
const COLORS := {"knight": Color(1.0, 0.82, 0.42), "mage": Color(0.62, 0.72, 1.0), "beast": Color(1.0, 0.5, 0.32)}
const FIRE := Color(0.42, 0.68, 1.0)      # 経験値の玉の色
const SHOW := 2.3           ## 文字が出ている秒数

static var luck := 1.0      # テスト用（0＝出ない、9＝必ず）

var kind := "knight"
var rank := 1
var title := ""
var treasure := ""
var souls := 0
var _left := 0              # まだ渡していない経験値
var _balls: Array[Dictionary] = []
var _t := 0.0
var _icon: Texture2D
var _gem := Vector2.ZERO    # 宝の位置
var _gem_from := Vector2.ZERO
var _gem_state := 0         # 0 浮かんでいる / 1 飛んでいる / 2 渡した
var _gift_done := false
var _player: Player
var _words := Node2D.new()


## 倒した敵が強い敵なら、ごほうびを出す（enemy.gd の _finish_death から）
static func give(foe: Enemy) -> FoeReward:
	var id := foe.scene_file_path.get_file().get_basename()
	if foe is Boss or foe.souls <= 0 or not (KINDS.has(id) or foe.elite) or not is_instance_valid(foe.player) or foe.get_parent() == null:
		return null
	var stage := Game.level_path.get_file().get_basename()
	var mark := "foe_%s_%s_%d" % [stage, id, roundi(foe.home.x / 16.0)]
	var first := not Game.collected.has(mark)
	if first:
		Game.collected.append(mark)
	var r := FoeReward.new()
	var row: Array = KINDS.get(id, ["beast", 3])
	r.kind = row[0]
	r.rank = 3 if foe.elite else row[1]
	r.title = foe.display_name
	r.souls = roundi(foe.souls * float((FIRST_SOULS if first else AGAIN_SOULS)[r.rank]) * (1.0 + Game.equip("souls_up")) * (0.4 if foe.souls > 5000 else 1.0))
	if TREASURE.has(stage) and randf() < CHANCE[r.rank] * luck:
		r.treasure = TREASURE[stage][["knight", "mage", "beast"].find(r.kind)]
	r._player = foe.player
	r.z_index = 45
	foe.get_parent().add_child(r)
	r.global_position = foe.global_position + Vector2(0, 0.0 if foe.flying else -20.0)
	r._begin()
	return r


func _begin() -> void:
	_left = souls
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow
	_words.draw.connect(_paint)
	add_child(_words)
	var n := clampi(souls / 14, 10, 18 + rank * 9)
	for i in n:
		var a := lerpf(-PI + 0.15, -0.15, (i + randf()) / n)      # 上半分へ、扇の形に
		_balls.append({"at": Vector2.from_angle(a) * 6.0, "v": Vector2.from_angle(a) * randf_range(110.0, 235.0), "wait": 0.55 + 0.75 * randf() + randf() * 0.12, "size": randf_range(1.5, 3.2), "old": [], "share": souls / n + (1 if i < souls % n else 0)})
	if treasure != "":
		_icon = load("res://assets/icons/%s.png" % treasure)
	Game.hitstop(0.09 + 0.05 * rank)
	Game.sfx("bonfire", -3.0, 0.0)
	Game.sfx("bell", -13.0, 0.0)
	_player.shake(2.0 + 2.0 * rank)


func _physics_process(delta: float) -> void:
	_t += delta
	var goal := _goal()
	for b in _balls:
		if b.wait > 0.0:            # 飛び散って、ふわりと止まる
			b.wait -= delta
			b.v = b.v.move_toward(Vector2(0, -8), 330.0 * delta)
		else:                       # 主人公へ、だんだん速く
			b.wait -= delta
			b.v = b.v.lerp((goal - b.at).normalized() * (160.0 - b.wait * 620.0), minf(1.0, 9.0 * delta))
		b.old.append(b.at)
		if b.old.size() > 5:
			b.old.pop_front()
		b.at += b.v * delta
	var here := _balls.size()
	_balls = _balls.filter(func(b: Dictionary) -> bool:
		if b.wait < 0.0 and b.at.distance_to(goal) < 14.0 or b.wait < -1.6:
			_hand(b.share)
			return false
		return true)
	if _balls.size() < here and _balls.size() % 3 == 0:
		Game.sfx("loot_get_coin", -17.0, 0.25)
	if _balls.is_empty() and not _gift_done:
		_gift_done = true
		_gift()
	if _icon != null:
		_move_gem(goal, delta)
	if _t > SHOW and _balls.is_empty() and (_icon == null or _gem_state == 2):
		queue_free()
	queue_redraw()
	_words.queue_redraw()


func _goal() -> Vector2:
	return _player.global_position + Vector2(0, -20) - global_position if is_instance_valid(_player) else Vector2.ZERO


func _move_gem(goal: Vector2, _delta: float) -> void:
	match _gem_state:
		0:
			var k := clampf((_t - 0.15) / 0.5, 0.0, 1.0)
			_gem = Vector2(0, lerpf(0.0, -34.0, 1.0 - pow(1.0 - k, 3.0)) + sin(_t * 4.0) * 1.5)
			if _t > 1.5:
				_gem_state = 1
				_gem_from = _gem
				Game.sfx("loot_gem", -5.0)
		1:
			var k := clampf((_t - 1.5) / 0.35, 0.0, 1.0)
			_gem = _gem_from.lerp(goal, k * k)
			if k >= 1.0:
				_take_gem()


func _take_gem() -> void:
	_gem_state = 2
	Game.give_loot({treasure: rank}, 0)
	Game.sfx("loot_get", -3.0)


func _hand(amount: int) -> void:
	amount = mini(amount, _left)
	_left -= amount
	if amount > 0:
		Game.add_souls(amount)
		if _left <= 0:      # ぜんぶ吸いこんだら、いくつ増えたかを 右上に出す
			Game.loot_items.emit([{"id": "souls", "name": "経験値", "n": souls}])


## 倒した相手の種類ごとに、主人公の力がもどる
func _gift() -> void:
	if not is_instance_valid(_player) or _player.state == Player.State.DEAD:
		return
	var color: Color = COLORS[kind]
	match kind:
		"knight":
			if Game.flasks < Game.flasks_max:
				Game.flasks += 1
				Game.stats_changed.emit()
				_player.pop_text("回復びん＋1", color)
			else:
				_heal(0.3, color)
		"mage":
			Game.mp = Game.max_mp()
			Game.stats_changed.emit()
			_player.pop_text("魔力が満ちた", color)
		_:
			_heal(0.4, color)
	Game.sfx("heal", -6.0)
	Game.save_game()


func _heal(part: float, color: Color) -> void:
	_player.hp = minf(Game.max_hp(), _player.hp + Game.max_hp() * part)
	_player.hp_changed.emit()
	_player.pop_text("体力が回復した", color)


## とちゅうでステージを出ても、残りは必ず渡す
func _exit_tree() -> void:
	if _left > 0:
		_hand(_left)
	if _icon != null and _gem_state < 2:
		_gem_state = 2
		Game.give_loot({treasure: rank}, 0)


func _draw() -> void:
	var color: Color = COLORS[kind]
	# 光の輪と、光の柱
	var k := clampf(_t / 0.55, 0.0, 1.0)
	if k < 1.0:
		draw_arc(Vector2.ZERO, 10.0 + (50.0 + 26.0 * rank) * (1.0 - pow(1.0 - k, 3.0)), 0.0, TAU, 48, Color(color, 0.8 * (1.0 - k)), 3.0 * (1.0 - k) + 0.6)
		draw_circle(Vector2.ZERO, 26.0 * (1.0 - k), Color(color, 0.5 * (1.0 - k)))
	var up := clampf(_t / 0.2, 0.0, 1.0) * clampf((2.0 - _t) / 0.5, 0.0, 1.0)
	if up > 0.0:
		for i in 3:
			var w := (13.0 - i * 4.0) * (0.75 + 0.25 * rank) * (1.0 + 0.08 * sin(_t * 9.0 + i))
			draw_polygon([Vector2(-w, 20), Vector2(w, 20), Vector2(w * 0.7, -120), Vector2(-w * 0.7, -120)], [Color(color, 0.16 * up), Color(color, 0.16 * up), Color(color, 0.0), Color(color, 0.0)])
	for b in _balls:
		var last: Vector2 = b.at
		for i in range(b.old.size() - 1, -1, -1):
			draw_line(last, b.old[i], Color(FIRE, 0.12 * (i + 1)), b.size * 0.3 * (i + 1) * 0.6)
			last = b.old[i]
		draw_circle(b.at, b.size * 2.4, Color(FIRE, 0.16))
		draw_circle(b.at, b.size, Color(FIRE, 0.9))
		draw_circle(b.at, b.size * 0.5, Color(0.92, 0.97, 1.0))
	if _icon != null and _gem_state < 2:
		for i in 8:                 # 宝のうしろで回る光のすじ
			var a := _t * 0.8 + i * TAU / 8.0
			var far := (26.0 if i % 2 else 19.0) * clampf((_t - 0.15) / 0.4, 0.0, 1.0)
			draw_polygon([_gem + Vector2.from_angle(a - 0.12) * 5.0, _gem + Vector2.from_angle(a) * far, _gem + Vector2.from_angle(a + 0.12) * 5.0], [Color(color, 0.4), Color(color, 0.0), Color(color, 0.4)])
		draw_circle(_gem, 14.0, Color(color, 0.18))


## 文字と宝の絵（光のまざらない ふつうの絵として、上に重ねる）
func _paint() -> void:
	if _icon != null and _gem_state < 2:
		var s := 20.0 * clampf((_t - 0.1) / 0.25, 0.0, 1.0)
		_words.draw_texture_rect(_icon, Rect2(_gem - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	var a := clampf((_t - 0.15) / 0.25, 0.0, 1.0) * clampf((SHOW - _t) / 0.5, 0.0, 1.0)
	if a <= 0.0:
		return
	var y := -78.0 - 3.0 * clampf(_t / SHOW, 0.0, 1.0)
	UiSkin.text_center(_words, Vector2(0, y), "★".repeat(rank) + " %sを 討ち取った" % title, Color(COLORS[kind].lerp(Color.WHITE, 0.35), a), UiSkin.FS)
	var got := "経験値＋%d" % souls
	if treasure != "":
		got += "　%s＋%d" % [Game.MATERIALS[treasure], rank]
	UiSkin.text_center(_words, Vector2(0, y + 17.0), got, Color(1.0, 0.72, 0.42, a), UiSkin.FS)
