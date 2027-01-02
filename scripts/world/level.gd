class_name Level
extends Node2D
## ステージ全体のまとめ役。
## プレイヤーをかがり火に立たせる・カメラの範囲を決める・ボス戦を始める、などを受けもつ。

@export var stage_id := "stage1"
@export var stage_title := "第1ステージ"
@export var stage_subtitle := "暗いお城"
@export var music := "music_castle"
@export var boss_music := "music_boss"
## 画面を暗くする色（白に近いほど明るい）
@export var darkness := Color(0.7, 0.7, 0.86)
## 氷のステージなら true。床がすべる（技「氷渡り」を覚えるとすべらない）
@export var slippery := false
## ふつうの道の右のはし（列）。0 なら全部。これより右は、小道の入口（side_way.gd）から入る 別の場所
@export var main_right := 0
## いくつかの場所に分かれているステージ：場所ごとのカメラの範囲（side_way.gd で行き来する）。主人公のいる所の範囲を使う
@export var areas: Array[Rect2] = []

## ボスごとの戦いの曲（ボスのID → assets/audio の曲の名前）。ここに無いボスは、上の boss_music を使う。
## 曲を作るのは音楽担当（tools/art/music4.py）。
const BOSS_MUSIC := {
	"red_wolf": "music_boss_rush", "grave_wolf": "music_boss_rush", "ghost_captain": "music_boss_rush", "root_worm": "music_boss_rush",
	"drowned_warden": "music_boss_fear", "lantern_fish": "music_boss_fear",
	"forge_giant": "music_boss_might", "great_octopus": "music_boss_might", "swamp_toad": "music_boss_might",
	"mermaid_witch": "music_boss_witch", "forest_witch": "music_boss_witch", "spore_queen": "music_boss_witch",
	"bell_bishop": "music_boss_holy", "sea_idol": "music_boss_holy",
	"hollow_knight": "music_boss_duel",
	"first_king": "music_boss_king", "sea_king": "music_boss_sea", "heart_of_tree": "music_boss_tree",
}

var boss_fight := false

@onready var ground: TileMapLayer = $Ground
@onready var player: Player = $Player
@onready var hud: Hud = $Hud
@onready var canvas_modulate: CanvasModulate = $Darkness

var _bounds := Rect2()
var _area := Rect2()
var _boss: Boss = null


func _ready() -> void:
	Game.level_path = scene_file_path
	canvas_modulate.color = darkness
	TerrainShade.apply(self, ground)      # リアルな地形の影（terrain.gdshader のステージだけ）
	GroundShadows.add_to(self)            # 主人公と敵の 足もとの影（ground_shadows.gd）
	var used := ground.get_used_rect()
	var ts := ground.tile_set.tile_size
	_bounds = Rect2(Vector2(used.position * ts), Vector2(used.size * ts))
	player.camera.set_limits(main_bounds())
	player.slippery = slippery
	player.died.connect(_on_player_died)
	hud.setup(player)

	_boss = get_tree().get_first_node_in_group("boss") as Boss
	if _boss != null:
		if Game.defeated_bosses.has(_boss.boss_id):
			_boss.queue_free()
			_boss = null
		else:
			_boss.died.connect(_on_boss_died)
	Game.slain_setup(self)      # 倒した敵は、門を出入りしても倒れたまま。休む・やられる・移動で復活（game.gd の slain）

	_place_player()
	if not areas.is_empty():
		player.camera.set_limits(main_bounds())
		player.camera.reset_smoothing()
	_spawn_dropped_souls()
	Game.play_music(music)

	if not Game.seen_intro.has(stage_id):
		Game.seen_intro.append(stage_id)
		Game.banner.emit(stage_subtitle, stage_title, Color(0.9, 0.88, 0.8))

	if Game.open_rest_menu:
		Game.open_rest_menu = false
		player.start_rest()
		hud.open_rest_menu()


func main_bounds() -> Rect2:
	for a in areas:
		if a.has_point(player.global_position + Vector2(0, -8)):
			return a
	if main_right <= 0:
		return _bounds
	return Rect2(_bounds.position, Vector2(main_right * 16.0 - _bounds.position.x, _bounds.size.y))


func _process(_delta: float) -> void:
	if not areas.is_empty() and not boss_fight:          # 場所が変わったら、カメラの範囲も変える
		var at := main_bounds()
		if at != _area:
			_area = at
			player.camera.set_limits(at)
	# 穴に落ちたら、やられる
	if player.state != Player.State.DEAD and player.global_position.y > _bounds.end.y + 40.0:
		player.kill()


func _place_player() -> void:
	# 別のステージの通り道から来たときは、その通り道の前に出る
	if Game.arrive_door != "":
		for d in get_tree().get_nodes_in_group("passages"):
			if d.door_id == Game.arrive_door:
				if d is Interactable and not d.can_interact():
					break    # まだ開いていない出口（ボスが生きている）には出さない。入口から始める
				player.global_position = d.global_position + Vector2(0, -1)
				player.last_safe_pos = player.global_position
				player.camera.reset_smoothing()
				return
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == Game.checkpoint_id:
			player.global_position = b.global_position + Vector2(-18, 0)
			player.last_safe_pos = player.global_position
			player.camera.reset_smoothing()
			return


func _spawn_dropped_souls() -> void:
	if Game.has_drop and Game.drop_level == scene_file_path:
		var drop: Node2D = load("res://scenes/props/soul_drop.tscn").instantiate()
		add_child(drop)
		drop.global_position = Game.drop_pos + Vector2(0, -12)
		# 地形を作り直したあとの古いセーブ：石の中にうまる時は、いまのかがり火の横に置く
		await get_tree().physics_frame
		var q := PhysicsPointQueryParameters2D.new()
		q.position = drop.global_position
		q.collision_mask = 1
		if not get_world_2d().direct_space_state.intersect_point(q).is_empty() or not _bounds.has_point(q.position):
			drop.global_position = player.last_safe_pos + Vector2(30, -12)


func _on_player_died() -> void:
	Game.player_died(player.last_safe_pos)
	Game.play_music("")
	hud.show_death()
	await get_tree().create_timer(3.2, true, false, true).timeout
	if Tutor.quiet:      # テスト
		Game.reload_level()
	else:
		DeathHints.start(get_tree())      # ヒントを流しながら 読み直す


# ---------- ボス戦 ----------
## 霧の門から呼ばれる。arena はボス部屋の範囲
func start_boss_fight(arena: Rect2) -> void:
	if _boss == null or boss_fight:
		return
	boss_fight = true
	_boss.arena_left = arena.position.x + 24.0
	_boss.arena_right = arena.end.x - 24.0
	# 下は 地面の中まで映す。部屋の下のはしで止めると、主人公が画面の下のボタンに かくれてしまう
	player.camera.set_limits(Rect2(arena.position, Vector2(arena.size.x, minf(arena.size.y + 72.0, _bounds.end.y - arena.position.y))))
	hud.show_boss(_boss)
	Game.play_music(BOSS_MUSIC.get(_boss.boss_id, boss_music))
	_boss.start_fight()


func _on_boss_died(_enemy: Enemy) -> void:
	boss_fight = false
	Game.defeated_bosses.append(_boss.boss_id)
	Game.save_game()
	Game.play_music("")
	Game.sfx("victory", 0.0, 0.0)
	Game.hitstop(0.25)
	hud.hide_boss()
	Game.banner.emit(_boss.death_text, "", Color(1.0, 0.85, 0.5))
	Game.learn_skill(_boss.reward_skill, 3.8, true)
	player.camera.set_limits(main_bounds())
	get_tree().call_group("boss_gates", "open")
	get_tree().call_group("boss_rewards", "appear")
	# 手下が残っていたら消す
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != _boss and e.get("souls") == 0 and e.has_method("take_hit"):
			e.take_hit(99999.0, e.global_position.x, 0.0, 0.0)
