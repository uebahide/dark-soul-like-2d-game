extends "res://tools/build_base.gd"
## 敵とボスのシーン（scenes/enemies/◯◯.tscn）を組み立てる。【モンスター担当のファイル】
## 作り直し：godot --headless --path . res://tools/builder.tscn -- enemies
##   （scenes/enemies/ だけを書き直す。ステージや小物は変わらない）
## 敵の動きの中身は scripts/enemies/enemy.gd と boss.gd、絵は tools/art/chars.py・worlds_chars.py。
## 敵を足す：絵を assets/sprites/ に置き、tools/sprite_meta.json にコマの情報を足して
##   「-- assets」でアニメーションを作ってから、下の make_enemy() の行を足す。


## 敵とボスを全部作り直す
func build_all_enemies() -> void:
	build_enemies()
	build_enemies2()
	build_enemies3()
	build_world_enemies()
	build_unique_enemies()    # かならず最後（下の説明を見る）


# ---------------------------------------------------------------- 敵
func attack(d: Dictionary) -> AttackData:
	var a := AttackData.new()
	for k in d:
		a.set(k, d[k])
	return a


func make_enemy(file: String, frames: String, script: String, sprite_offset: Vector2, body: Vector2, props: Dictionary, attacks: Array) -> void:
	# 見た目の大きさ：tools/enemy_look.json。絵・体・間合いが いっしょに小さくなる（props と attacks の数字は もとの大きさのまま書く）
	var look: float = JSON.parse_string(FileAccess.get_file_as_string("res://tools/enemy_look.json")).get(frames, 1.0)
	sprite_offset = (sprite_offset * look).round()
	body = (body * look).round()
	var e := CharacterBody2D.new()
	e.name = file.capitalize().replace(" ", "")
	e.collision_layer = 4
	e.collision_mask = 9
	e.floor_snap_length = 4.0
	e.set_script(load(script))
	var flying: bool = props.get("flying", false)
	col(e, rect_shape(body), Vector2(0, 0.0 if flying else -body.y / 2.0))
	var v := Node2D.new()
	v.name = "Visuals"
	e.add_child(v)
	var s := anim_sprite(frames, "idle")
	# 絵の細かさ：2倍細かく描いた絵は、半分の大きさで置く（大きさは enemy.gd の _ready）
	var dens: float = JSON.parse_string(FileAccess.get_file_as_string("res://tools/sprite_meta.json")).get(frames, {}).get("dens", 1.0)
	s.offset = sprite_offset * dens
	s.scale = Vector2.ONE / (look * dens)
	s.material = flash_material()
	v.add_child(s)
	var hb := Area2D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 0
	hb.collision_mask = 2
	v.add_child(hb)
	col(hb, rect_shape(Vector2(34, 30), true), Vector2(22, -16))
	var fc := RayCast2D.new()
	fc.name = "FloorCheck"
	fc.position = Vector2(body.x / 2.0 + 8.0, -4)
	fc.target_position = Vector2(0, 16)
	fc.collision_mask = 9
	v.add_child(fc)
	var wc := RayCast2D.new()
	wc.name = "WallCheck"
	wc.position = Vector2(0, -10)
	wc.target_position = Vector2(body.x / 2.0 + 8.0, 0)
	wc.collision_mask = 1
	v.add_child(wc)
	for k in props:
		e.set(k, props[k])
	# ふつうの敵は、全体に少し強くしてある（倍率はここで変えられる）
	var strong := not script.ends_with("boss.gd")
	if strong:
		e.set("max_hp", float(e.get("max_hp")) * 1.3)
		e.set("attack_cooldown", float(e.get("attack_cooldown")) * 0.8)
		if not flying and float(props.get("keep_distance", 0.0)) == 0.0:
			e.set("combo_chance", 0.3)
	e.set("look", look)
	e.set("dens", dens)
	var list: Array[AttackData] = []
	for a in attacks:
		a = a.merged({"use_range": float(a.get("use_range", 40.0)) * look, "min_range": float(a.get("min_range", 0.0)) * look}, true)
		if strong:
			a = a.merged({"damage": float(a["damage"]) * 1.25})
		list.append(attack(a))
	e.set("attacks", list)
	save_scene(e, "res://scenes/enemies/%s.tscn" % file)


func build_enemies() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	make_enemy("soldier", "soldier", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "亡者の兵", "max_hp": 55.0, "souls": 40, "move_speed": 46.0, "poise_max": 2.0},
		[{"anim": "attack", "damage": 16.0, "use_range": 36.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(22, -17), "hit_size": Vector2(38, 34), "lunge": 60.0},
		 {"anim": "attack2", "damage": 13.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}])
	make_enemy("archer", "archer", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "亡者の弓兵", "max_hp": 34.0, "souls": 50, "move_speed": 40.0, "poise_max": 1.0, "sight_range": 210.0, "sight_height": 90.0,
		 "keep_distance": 120.0, "attack_cooldown": 1.5, "projectile": load("res://scenes/props/arrow.tscn")},
		[{"anim": "attack", "damage": 14.0, "use_range": 210.0, "total": 1.0, "hit_from": 0.67, "hit_to": 0.7, "ranged": true, "sfx": "arrow"}])
	make_enemy("heavy_knight", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "黒鉄の重騎士", "max_hp": 190.0, "souls": 180, "move_speed": 30.0, "poise_max": 4.0, "attack_cooldown": 1.1, "sight_range": 170.0},
		[{"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}])
	make_enemy("bat", "bat", enemy, Vector2.ZERO, Vector2(12, 10),
		{"display_name": "城のコウモリ", "max_hp": 18.0, "souls": 15, "move_speed": 72.0, "poise_max": 1.0, "flying": true, "sight_range": 130.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0},
		[{"anim": "attack", "damage": 9.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.3, "hit_to": 0.65, "hit_offset": Vector2(0, 0), "hit_size": Vector2(18, 16), "lunge": 190.0, "knockback": 90.0, "sfx": ""}])
	make_enemy("boss_ash_king", "boss", "res://scripts/enemies/boss.gd", Vector2(0, -85), Vector2(26, 62),
		{"display_name": "灰冠の王", "max_hp": 700.0, "souls": 1500, "move_speed": 42.0, "poise_max": 14.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "reward_skill": "plunge", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 30.0, "use_range": 78.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(46, -46), "hit_size": Vector2(84, 92), "lunge": 60.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 24.0, "use_range": 88.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(28, -38), "hit_size": Vector2(124, 76), "lunge": 40.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 28.0, "use_range": 175.0, "min_range": 70.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(64, -52), "hit_size": Vector2(100, 24), "lunge": 520.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 34.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(116, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])


# ================================================================ 追加の敵とボス
func build_enemies2() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	var boss := "res://scripts/enemies/boss.gd"
	var sword1 := {"anim": "attack", "damage": 15.0, "use_range": 36.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(22, -17), "hit_size": Vector2(38, 34), "lunge": 60.0}
	var sword2 := {"anim": "attack2", "damage": 12.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}
	var heavy1 := {"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"}
	var heavy2 := {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}
	var swoop := {"anim": "attack", "damage": 9.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.3, "hit_to": 0.65, "hit_offset": Vector2(0, 0), "hit_size": Vector2(18, 16), "lunge": 190.0, "knockback": 90.0, "sfx": ""}
	var fly := {"poise_max": 1.0, "flying": true, "sight_range": 130.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0}

	# ---- 第1ステージ：枯れ森と墓地 ----
	make_enemy("skeleton", "skeleton", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "墓場の骸骨", "max_hp": 38.0, "souls": 35, "move_speed": 42.0, "poise_max": 1.0, "revives": 1},
		[sword1.merged({"damage": 13.0}), sword2.merged({"damage": 11.0})])
	make_enemy("crow", "crow", enemy, Vector2.ZERO, Vector2(12, 10),
		fly.merged({"display_name": "墓場のカラス", "max_hp": 14.0, "souls": 15, "move_speed": 80.0}), [swoop.merged({"damage": 8.0})])
	make_enemy("wolf", "wolf", enemy, Vector2(0, -18), Vector2(20, 14),
		{"display_name": "飢えた狼", "max_hp": 36.0, "souls": 45, "move_speed": 92.0, "poise_max": 1.0, "sight_range": 170.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 14.0, "use_range": 62.0, "min_range": 0.0, "total": 0.66, "hit_from": 0.3, "hit_to": 0.48, "hit_offset": Vector2(14, -10), "hit_size": Vector2(26, 20), "lunge": 250.0, "knockback": 150.0, "sfx": "swing"}])
	make_enemy("boss_grave_wolf", "boss_wolf", boss, Vector2(0, -65), Vector2(64, 44),
		{"display_name": "墓守の大狼", "boss_id": "grave_wolf", "max_hp": 520.0, "souls": 900, "move_speed": 64.0, "poise_max": 11.0, "attack_cooldown": 1.15,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大狼は土に還った", "reward_skill": "double_jump",
		 "summon": load("res://scenes/enemies/wolf.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 22.0, "use_range": 84.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(56, -30), "hit_size": Vector2(64, 50), "lunge": 150.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 18.0, "use_range": 70.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(40, -30), "hit_size": Vector2(90, 60), "lunge": 40.0, "knockback": 180.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 24.0, "use_range": 220.0, "min_range": 90.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.66, "hit_offset": Vector2(40, -26), "hit_size": Vector2(80, 44), "lunge": 520.0, "knockback": 240.0, "sfx": "roar"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 130.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 26.0, "use_range": 0.0, "total": 0.6, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(20, -22), "hit_size": Vector2(110, 44), "knockback": 240.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第3ステージ：地下牢と水路 ----
	make_enemy("fishman", "fishman", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "水路の魚人", "max_hp": 70.0, "souls": 70, "move_speed": 50.0, "poise_max": 2.0},
		[sword1.merged({"damage": 19.0, "use_range": 44.0, "hit_size": Vector2(48, 34), "hit_offset": Vector2(26, -17)}), sword2.merged({"damage": 15.0, "use_range": 38.0})])
	make_enemy("jailer", "jailer", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "鎖の獄卒", "max_hp": 210.0, "souls": 220, "move_speed": 30.0, "poise_max": 4.0, "attack_cooldown": 1.1, "sight_range": 170.0},
		[heavy1.merged({"damage": 38.0}), heavy2.merged({"damage": 16.0})])
	make_enemy("boss_warden", "boss_warden", boss, Vector2(0, -85), Vector2(28, 62),
		{"display_name": "溺れた獄長", "boss_id": "drowned_warden", "max_hp": 820.0, "souls": 2200, "move_speed": 38.0, "poise_max": 16.0, "attack_cooldown": 1.05,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "獄長は水底に沈んだ", "reward_skill": "air_dash",
		 "shockwave": load("res://scenes/props/water_wave.tscn"), "shockwave_from_phase": 1, "summon": load("res://scenes/enemies/fishman.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 34.0, "use_range": 80.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -46), "hit_size": Vector2(88, 92), "lunge": 50.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 27.0, "use_range": 90.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(28, -38), "hit_size": Vector2(128, 76), "lunge": 40.0, "knockback": 210.0, "sfx": "swing_heavy"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 110.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 38.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(120, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第4ステージ：灰の大聖堂 ----
	make_enemy("priest", "priest", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "灰の司祭", "max_hp": 46.0, "souls": 90, "move_speed": 36.0, "poise_max": 1.0, "sight_range": 220.0, "sight_height": 100.0,
		 "keep_distance": 110.0, "attack_cooldown": 2.0, "projectile": load("res://scenes/props/orb.tscn")},
		[{"anim": "attack", "damage": 18.0, "use_range": 220.0, "total": 1.0, "hit_from": 0.6, "hit_to": 0.63, "ranged": true, "sfx": "magic"}])
	make_enemy("paladin", "paladin", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "白銀の聖騎士", "max_hp": 200.0, "souls": 260, "move_speed": 32.0, "poise_max": 4.0, "attack_cooldown": 1.0, "sight_range": 170.0, "front_guard": 0.8},
		[heavy1.merged({"damage": 36.0}), heavy2.merged({"damage": 18.0})])
	make_enemy("boss_bishop", "boss_bishop", boss, Vector2(0, -85), Vector2(24, 60),
		{"display_name": "鐘の司教", "boss_id": "bell_bishop", "max_hp": 860.0, "souls": 3000, "move_speed": 40.0, "poise_max": 13.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "鐘の音が止んだ", "reward_skill": "light_blade",
		 "projectile": load("res://scenes/props/orb.tscn"), "volley": 2, "teleports": true, "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 32.0, "use_range": 84.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -44), "hit_size": Vector2(92, 88), "lunge": 60.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 26.0, "use_range": 92.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(30, -36), "hit_size": Vector2(130, 72), "lunge": 40.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 20.0, "use_range": 420.0, "min_range": 96.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "magic"},
		 {"anim": "leap", "damage": 0.0, "use_range": 300.0, "min_range": 150.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 34.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(110, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第5ステージ：溶鉱の鍛冶場 ----
	make_enemy("smith", "smith", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "煤の鍛冶兵", "max_hp": 85.0, "souls": 110, "move_speed": 48.0, "poise_max": 2.0},
		[sword1.merged({"damage": 23.0}), sword2.merged({"damage": 18.0})])
	make_enemy("ember_bat", "bat", enemy, Vector2.ZERO, Vector2(12, 10),
		fly.merged({"display_name": "火の粉コウモリ", "max_hp": 24.0, "souls": 40, "move_speed": 84.0, "tint": Color(1.7, 0.85, 0.45)}), [swoop.merged({"damage": 14.0})])
	make_enemy("forge_guard", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "溶鉄の番人", "max_hp": 250.0, "souls": 320, "move_speed": 30.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 170.0, "tint": Color(1.35, 0.78, 0.62)},
		[heavy1.merged({"damage": 42.0}), heavy2.merged({"damage": 20.0})])
	make_enemy("boss_giant", "boss_giant", boss, Vector2(0, -105), Vector2(34, 78),
		{"display_name": "火床の巨人", "boss_id": "forge_giant", "max_hp": 1050.0, "souls": 4000, "move_speed": 36.0, "poise_max": 18.0, "attack_cooldown": 1.1,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "巨人の火は消えた", "reward_skill": "flame_sword",
		 "projectile": load("res://scenes/props/fireball.tscn"), "rain": load("res://scenes/props/fireball.tscn"), "rain_count": 4,
		 "shockwave": load("res://scenes/props/shockwave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "slash", "damage": 40.0, "use_range": 96.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(58, -54), "hit_size": Vector2(104, 108), "lunge": 50.0, "knockback": 250.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 32.0, "use_range": 106.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(34, -44), "hit_size": Vector2(150, 88), "lunge": 40.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 22.0, "use_range": 420.0, "min_range": 130.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "arrow"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 42.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(30, -26), "hit_size": Vector2(136, 52), "knockback": 280.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第6ステージ：凍った王墓 ----
	make_enemy("spearman", "spearman", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "氷の槍兵", "max_hp": 95.0, "souls": 140, "move_speed": 50.0, "poise_max": 2.0},
		[sword1.merged({"damage": 25.0, "use_range": 46.0, "hit_size": Vector2(50, 34), "hit_offset": Vector2(27, -17)}), sword2.merged({"damage": 20.0, "use_range": 40.0})])
	make_enemy("ghost", "ghost", enemy, Vector2.ZERO, Vector2(12, 16),
		fly.merged({"display_name": "王墓の亡霊", "max_hp": 34.0, "souls": 60, "move_speed": 58.0, "ghost": true, "sight_range": 160.0}), [swoop.merged({"damage": 17.0, "lunge": 150.0})])
	make_enemy("ice_knight", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "凍てつく近衛", "max_hp": 280.0, "souls": 380, "move_speed": 30.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 170.0, "tint": Color(0.72, 1.0, 1.5)},
		[heavy1.merged({"damage": 46.0}), heavy2.merged({"damage": 22.0})])
	make_enemy("boss_first_king", "boss_first_king", boss, Vector2(0, -90), Vector2(26, 64),
		{"display_name": "最初の王", "boss_id": "first_king", "max_hp": 1250.0, "souls": 6000, "move_speed": 46.0, "poise_max": 16.0, "attack_cooldown": 0.95,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "最初の王は眠りについた", "phase3_ratio": 0.28,
		 "projectile": load("res://scenes/props/ice_shard.tscn"), "volley": 3, "rain": load("res://scenes/props/ice_shard.tscn"), "rain_count": 5,
		 "shockwave": load("res://scenes/props/ice_wave.tscn"), "summon": load("res://scenes/enemies/ghost.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 40.0, "use_range": 82.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -48), "hit_size": Vector2(88, 96), "lunge": 60.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 32.0, "use_range": 92.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(30, -40), "hit_size": Vector2(130, 80), "lunge": 40.0, "knockback": 210.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 36.0, "use_range": 185.0, "min_range": 70.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(66, -54), "hit_size": Vector2(104, 26), "lunge": 540.0, "knockback": 250.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 22.0, "use_range": 420.0, "min_range": 110.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "arrow"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 42.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(120, 48), "knockback": 270.0, "unblockable": true, "sfx": "slam"}])



# ---------------------------------------------------------------- 追加の敵（禍々しい敵・オーク・トロール・竜・死神）
func build_enemies3() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	var fly := {"poise_max": 1.0, "flying": true, "sight_range": 150.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0}
	var bite := {"anim": "attack", "damage": 14.0, "use_range": 58.0, "total": 0.64, "hit_from": 0.3, "hit_to": 0.46, "hit_offset": Vector2(16, -8), "hit_size": Vector2(28, 18), "lunge": 240.0, "knockback": 140.0, "sfx": "swing"}
	var club1 := {"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"}
	var club2 := {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}
	# 見つめる肉塊：ふわふわ飛び、追いかけてくる呪いの弾をうつ
	make_enemy("gazer", "gazer", enemy, Vector2(0, 4), Vector2(18, 16),
		fly.merged({"display_name": "見つめる肉塊", "max_hp": 46.0, "souls": 90, "move_speed": 34.0, "attack_cooldown": 2.0, "sight_range": 190.0,
		 "projectile": load("res://scenes/props/orb.tscn"), "shot_offset": Vector2(4, 2)}),
		[{"anim": "attack", "damage": 15.0, "use_range": 150.0, "total": 0.9, "hit_from": 0.38, "hit_to": 0.4, "ranged": true, "sfx": "magic"}])
	# 這いずる屍：低い姿勢で、とびかかってくる
	make_enemy("crawler", "crawler", enemy, Vector2(2, -18), Vector2(24, 14),
		{"display_name": "這いずる屍", "max_hp": 44.0, "souls": 60, "move_speed": 66.0, "poise_max": 1.5, "sight_range": 160.0, "attack_cooldown": 1.0},
		[bite.merged({"damage": 17.0, "total": 0.64, "hit_from": 0.3, "hit_to": 0.48, "hit_size": Vector2(34, 20)})])
	# 墓蜘蛛：すばやい。むれで来る
	make_enemy("spider", "spider", enemy, Vector2(2, -18), Vector2(22, 14),
		{"display_name": "墓蜘蛛", "max_hp": 26.0, "souls": 40, "move_speed": 96.0, "poise_max": 1.0, "sight_range": 170.0, "attack_cooldown": 0.9},
		[bite.merged({"damage": 12.0, "lunge": 270.0, "use_range": 66.0})])
	# つかむ手：地面から生えて動かない。近づくと つかみかかる
	make_enemy("hand", "hand", enemy, Vector2(0, -28), Vector2(10, 22),
		{"display_name": "つかむ手", "bar_height": 46.0, "max_hp": 50.0, "souls": 55, "move_speed": 0.0, "poise_max": 6.0, "sight_range": 70.0, "attack_cooldown": 0.8, "leash": 10.0},
		[{"anim": "attack", "damage": 22.0, "use_range": 40.0, "total": 0.9, "hit_from": 0.4, "hit_to": 0.62, "hit_offset": Vector2(14, -22), "hit_size": Vector2(40, 46), "lunge": 0.0, "knockback": 200.0, "sfx": "swing"}])
	# 溶けた者：鍛冶場のどろどろ。おそいが、しぶとい
	make_enemy("ooze", "ooze", enemy, Vector2(2, -22), Vector2(30, 18),
		{"display_name": "溶けた者", "max_hp": 150.0, "souls": 170, "move_speed": 22.0, "poise_max": 6.0, "sight_range": 150.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 28.0, "use_range": 46.0, "total": 0.9, "hit_from": 0.42, "hit_to": 0.66, "hit_offset": Vector2(30, -12), "hit_size": Vector2(44, 22), "lunge": 30.0, "knockback": 180.0, "sfx": "splash"}])
	# 首なしの騎士：盾で正面をふせぐ
	make_enemy("headless", "headless", enemy, Vector2(0, -44), Vector2(16, 38),
		{"display_name": "首なしの騎士", "max_hp": 230.0, "souls": 300, "move_speed": 36.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 180.0, "front_guard": 0.6},
		[club1.merged({"damage": 40.0}), club2.merged({"damage": 20.0})])
	# 膨れ屍
	make_enemy("bloated", "bloated", enemy, Vector2(0, -30), Vector2(16, 26),
		{"display_name": "膨れ屍", "max_hp": 120.0, "souls": 110, "move_speed": 30.0, "poise_max": 3.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 26.0, "use_range": 38.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(24, -18), "hit_size": Vector2(42, 36), "lunge": 50.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 18.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}])
	# 死神：壁をすりぬけて追ってくる。大鎌は広くて痛い
	make_enemy("reaper", "reaper", enemy, Vector2(4, 0), Vector2(16, 34),
		fly.merged({"display_name": "死神", "bar_height": 36.0, "max_hp": 170.0, "souls": 480, "move_speed": 46.0, "poise_max": 4.0, "ghost": true, "sight_range": 210.0, "sight_height": 150.0, "attack_cooldown": 1.5, "leash": 520.0}),
		[{"anim": "attack", "damage": 34.0, "use_range": 70.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.6, "hit_offset": Vector2(16, 4), "hit_size": Vector2(64, 60), "lunge": 150.0, "knockback": 220.0, "sfx": "swing_heavy"}])
	# オーク：力まかせに連続で なぐってくる
	make_enemy("orc", "orc", enemy, Vector2(0, -39), Vector2(14, 32),
		{"display_name": "オークの戦士", "bar_height": 52.0, "max_hp": 105.0, "souls": 120, "move_speed": 54.0, "poise_max": 2.5, "attack_cooldown": 0.9, "sight_range": 170.0},
		[{"anim": "attack", "damage": 24.0, "use_range": 42.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(26, -20), "hit_size": Vector2(46, 40), "lunge": 80.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 18.0, "use_range": 34.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(22, -22), "hit_size": Vector2(40, 42), "lunge": 60.0}])
	# トロール：大きくて、とても しぶとい。こん棒は防御できない
	make_enemy("troll", "troll", enemy, Vector2(0, -65), Vector2(30, 56),
		{"display_name": "洞窟トロール", "bar_height": 78.0, "max_hp": 360.0, "souls": 600, "move_speed": 30.0, "poise_max": 9.0, "attack_cooldown": 1.2, "sight_range": 200.0, "sight_height": 80.0},
		[{"anim": "attack", "damage": 46.0, "use_range": 70.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(48, -30), "hit_size": Vector2(72, 64), "lunge": 60.0, "knockback": 280.0, "unblockable": true, "sfx": "slam"},
		 {"anim": "attack2", "damage": 30.0, "use_range": 60.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(40, -34), "hit_size": Vector2(70, 60), "lunge": 40.0, "knockback": 240.0, "sfx": "swing_heavy"}])
	# 火竜：かみつきと、火の息
	make_enemy("dragon", "dragon", enemy, Vector2(12, -52), Vector2(56, 34),
		{"display_name": "火竜", "max_hp": 520.0, "souls": 1200, "move_speed": 36.0, "poise_max": 10.0, "attack_cooldown": 1.1, "sight_range": 260.0, "sight_height": 90.0,
		 "projectile": load("res://scenes/props/fireball.tscn"), "shot_offset": Vector2(64, -44), "bar_height": 104.0},
		[{"anim": "attack", "damage": 38.0, "use_range": 84.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(60, -30), "hit_size": Vector2(60, 50), "lunge": 90.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 24.0, "use_range": 230.0, "min_range": 70.0, "total": 1.25, "hit_from": 0.5, "hit_to": 0.52, "ranged": true, "sfx": "roar"}])
	# 氷の竜：王墓の番人
	make_enemy("ice_dragon", "dragon_ice", enemy, Vector2(12, -52), Vector2(56, 34),
		{"display_name": "氷の竜", "max_hp": 600.0, "souls": 1200, "move_speed": 36.0, "poise_max": 10.0, "attack_cooldown": 1.1, "sight_range": 260.0, "sight_height": 90.0,
		 "projectile": load("res://scenes/props/ice_shard.tscn"), "shot_offset": Vector2(64, -44), "bar_height": 104.0},
		[{"anim": "attack", "damage": 38.0, "use_range": 84.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(60, -30), "hit_size": Vector2(60, 50), "lunge": 90.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 24.0, "use_range": 230.0, "min_range": 70.0, "total": 1.25, "hit_from": 0.5, "hit_to": 0.52, "ranged": true, "sfx": "roar"}])


# ================================================================ 第2・第3ワールド
## 新しいワールドの敵は、いまいる敵の「色ちがい・強さちがい」で作る。
## hp・souls はもとの敵にかける倍率。props は enemy.gd の数字（tint＝色、power＝攻撃の倍率、
## counter＝反撃する確率、magic_only＝魔法しか効かない、front_guard＝正面の守り）
func variant(src: String, dst: String, hp: float, souls: float, props: Dictionary, extra_attacks: Array = []) -> void:
	var e: Node = inst("res://scenes/enemies/%s.tscn" % src)
	e.scene_file_path = ""
	e.name = dst.capitalize().replace(" ", "")
	e.set("max_hp", float(e.get("max_hp")) * hp)
	e.set("souls", int(float(e.get("souls")) * souls))
	# 専用の絵（tools/art/worlds_chars.py が描いた assets/sprites/◯◯.png）に差しかえる
	if ResourceLoader.exists("res://resources/%s_frames.tres" % dst):
		(e.get_node("Visuals/Sprite") as AnimatedSprite2D).sprite_frames = load("res://resources/%s_frames.tres" % dst)
	for k in props:
		e.set(k, props[k])
	if not extra_attacks.is_empty():
		var list: Array[AttackData] = []
		for a in e.get("attacks"):
			list.append(a)
		for a in extra_attacks:
			list.append(attack(a))
		e.set("attacks", list)
	save_scene(e, "res://scenes/enemies/%s.tscn" % dst)


func build_world_enemies() -> void:
	var orb: PackedScene = load("res://scenes/props/orb.tscn")
	var spit := {"anim": "attack2", "damage": 16.0, "use_range": 170.0, "min_range": 50.0, "total": 0.9, "hit_from": 0.45, "hit_to": 0.5, "ranged": true, "sfx": "magic"}
	# ---- 第2ワールド：沈んだ海の都（難易度2）。体力1.8倍・攻撃1.5倍。
	# [もとの敵, ファイル名, 名前, 特別な力（enemy.gd の数字）, 足す攻撃]
	var w2 := [
		["crawler", "w2_crab", "岩がに", {"front_guard": 0.7}],
		["skeleton", "w2_pirate", "海ぞくの亡霊", {"dodge": 0.45}],
		["bat", "w2_jelly", "電気くらげ", {"move_speed": 30.0, "aura": 12.0, "death_cloud": Color(0.7, 0.9, 1.0, 1.0)}],
		["spider", "w2_eel", "うつぼ", {}],
		["fishman", "w2_fishman", "魚人の槍兵", {}],
		["priest", "w2_mermaid", "人魚の歌い手", {}],
		["bloated", "w2_clam", "大貝", {"front_guard": 0.8, "projectile": orb, "shot_offset": Vector2(12, -14)}, [spit]],
		["wolf", "w2_shark", "陸ざめ", {"leap": 150.0}],
		["gazer", "w2_deepfish", "深海の目", {}],
		["heavy_knight", "w2_knight", "おぼれた騎士", {"counter": 0.45}],
		["spearman", "w2_serpent", "海へびの衛兵", {"counter": 0.3, "dodge": 0.3}],
		["troll", "w2_golem", "さんごのゴーレム", {"spike_attack": true}, [spit.merged({"damage": 26.0, "use_range": 190.0, "min_range": 80.0, "total": 1.1, "sfx": "slam"})]],
		["ghost", "w2_wisp", "海の鬼火", {"magic_only": true, "aura": 10.0}],
	]
	for v in w2:
		variant(v[0], v[1], 1.8, 2.2, {"display_name": v[2], "power": 1.5}.merged(v[3], true), v[4] if v.size() > 4 else [])
	# ---- 第3ワールド：毒の沼と大樹の森（難易度3）。体力2.6倍・攻撃2倍。
	var w3 := [
		["bloated", "w3_toad", "毒ガエル", {"leap": 210.0, "move_speed": 44.0, "death_cloud": Color(0.6, 0.3, 0.8, 1.0)}],
		["crawler", "w3_snake", "沼へび", {"dodge": 0.5, "leap": 120.0}],
		["skeleton", "w3_shroom", "きのこの兵", {"revives": 2, "death_cloud": Color(1.0, 0.5, 0.85, 1.0)}],
		["heavy_knight", "w3_beetle", "よろい虫", {"front_guard": 0.9}],
		["orc", "w3_flower", "食人花", {"counter": 0.55}],
		["priest", "w3_witch", "森の魔女", {"dodge": 0.5}],
		["bat", "w3_wasp", "毒ばち", {"move_speed": 62.0}],
		["spearman", "w3_thorn", "いばらの番人", {"counter": 0.5}],
		["ghost", "w3_mist", "霧の精霊", {"magic_only": true, "aura": 14.0}],
		["troll", "w3_treant", "動く古木", {"spike_attack": true}, [spit.merged({"damage": 30.0, "use_range": 200.0, "min_range": 80.0, "total": 1.1, "sfx": "slam"})]],
		["paladin", "w3_guard", "森の守り手", {"counter": 0.5}],
		["gazer", "w3_moth", "りんぷんの蛾", {}],
	]
	for v in w3:
		variant(v[0], v[1], 2.6, 3.5, {"display_name": v[2], "power": 2.0}.merged(v[3], true), v[4] if v.size() > 4 else [])
	# ---- ボス。[もとのボス, ファイル名, 名前, boss_id, 体力の倍率, 攻撃の倍率, 倒したときの言葉, 特別な力]
	# moves＝新しい動き（boss.gd）、reward_skill＝倒すと覚える技、summon＝形態が変わるときに呼ぶ手下
	var bosses := [
		["boss_ash_king", "boss_w2_captain", "海ぞく船長の亡霊", "ghost_captain", 1.9, 1.4, "船長は 波に消えた",
			{"moves": PackedStringArray(["charge", "ring"]), "hazard_color": Color(0.5, 1.0, 0.95), "summon": load("res://scenes/enemies/w2_pirate.tscn"), "summon_count": 2}],
		["boss_giant", "boss_w2_octopus", "大ダコ", "great_octopus", 1.5, 1.4, "大ダコは 海の底へ沈んだ",
			{"moves": PackedStringArray(["spikes", "clouds"]), "hazard_color": Color(0.85, 0.4, 0.5)}],
		["boss_bishop", "boss_w2_witch", "人魚の魔女", "mermaid_witch", 1.7, 1.5, "魔女の歌が やんだ",
			{"moves": PackedStringArray(["ring", "pull"]), "hazard_color": Color(0.5, 0.9, 1.0), "reward_skill": "mermaid_breath"}],
		["boss_warden", "boss_w2_idol", "石の海神像", "sea_idol", 1.8, 1.5, "海神像は くずれおちた",
			{"moves": PackedStringArray(["spikes", "ward"]), "hazard_color": Color(0.4, 0.85, 0.9), "front_guard": 0.5}],
		["boss_grave_wolf", "boss_w2_lantern", "ちょうちんの大魚", "lantern_fish", 3.0, 1.7, "深海の光が 消えた",
			{"moves": PackedStringArray(["dive", "charge"]), "hazard_color": Color(1.0, 0.95, 0.6)}],
		["boss_first_king", "boss_w2_king", "沈んだ都の王", "sea_king", 1.6, 1.5, "海の王は 泡になった",
			{"moves": PackedStringArray(["pull", "spikes", "ward"]), "hazard_color": Color(0.4, 0.8, 1.0), "counter": 0.25, "reward_skill": "parry"}],
		["boss_grave_wolf", "boss_w3_toad", "沼の主の大ガエル", "swamp_toad", 4.2, 2.1, "沼の主は 泥に沈んだ",
			{"moves": PackedStringArray(["charge", "clouds"]), "hazard_color": Color(0.6, 0.3, 0.8)}],
		["boss_warden", "boss_w3_worm", "根をはむ大虫", "root_worm", 2.7, 1.9, "大虫は 動かなくなった",
			{"moves": PackedStringArray(["dive", "spikes"]), "hazard_color": Color(0.7, 0.5, 0.3), "reward_skill": "wall_kick"}],
		["boss_bishop", "boss_w3_witch", "森の大魔女", "forest_witch", 2.6, 2.0, "魔女は 木の葉になって散った",
			{"moves": PackedStringArray(["ring", "clouds"]), "hazard_color": Color(0.6, 1.0, 0.4), "reward_skill": "poison_ward"}],
		["boss_ash_king", "boss_w3_knight", "うろの騎士", "hollow_knight", 3.2, 2.0, "騎士は うろへ還った",
			{"moves": PackedStringArray(["charge", "ward"]), "hazard_color": Color(1.0, 0.8, 0.4), "counter": 0.35}],
		["boss_giant", "boss_w3_queen", "胞子の女王", "spore_queen", 2.4, 2.0, "女王は 胞子になって散った",
			{"moves": PackedStringArray(["clouds", "ring"]), "hazard_color": Color(1.0, 0.5, 0.85), "summon": load("res://scenes/enemies/w3_shroom.tscn"), "summon_count": 3}],
		["boss_first_king", "boss_w3_heart", "大樹の心臓", "heart_of_tree", 2.4, 2.1, "大樹は 静かに眠りについた",
			{"moves": PackedStringArray(["spikes", "ring", "ward"]), "hazard_color": Color(0.5, 0.9, 0.4), "counter": 0.3, "summon": load("res://scenes/enemies/w3_thorn.tscn"), "summon_count": 2, "reward_skill": "tree_blessing"}],
	]
	for b in bosses:
		variant(b[0], b[1], b[4], b[4] * 1.5, {"display_name": b[2], "boss_id": b[3], "power": b[5], "death_text": b[6], "reward_skill": "", "tint": Color.WHITE,
			"move_damage": 16.0}.merged(b[7], true))


# ================================================================ 1体ずつ作り直した敵
## 専用の絵（tools/art/monsters/）と専用の動き（scripts/enemies/◯◯.gd）を持つ敵。
## 第2・第3ワールドの敵は「作り直す前の敵」を土台にしているので、土台ができたあと、ここで上書きする。
func build_unique_enemies() -> void:
	# 墓場の骸骨：土からはい出る・のびる腕・頭なげ・組み上がり
	make_enemy("skeleton", "bone_digger", "res://scripts/enemies/skeleton.gd", Vector2(30, -45), Vector2(12, 30),
		{"display_name": "墓場の骸骨", "max_hp": 38.0, "souls": 35, "move_speed": 40.0, "poise_max": 1.0, "revives": 99, "revive_time": 3.2,
		 "attack_cooldown": 1.2, "bar_height": 54.0},
		[{"anim": "attack", "damage": 14.0, "use_range": 76.0, "min_range": 26.0, "total": 1.1, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(52, -22), "hit_size": Vector2(64, 42), "lunge": 0.0, "knockback": 150.0, "sfx": "swing"},
		 {"anim": "attack2", "damage": 10.0, "use_range": 30.0, "total": 0.65, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -24), "hit_size": Vector2(26, 26), "lunge": 70.0, "knockback": 110.0, "sfx": "hit"},
		 {"anim": "throw", "damage": 11.0, "use_range": 150.0, "min_range": 70.0, "total": 0.85, "hit_from": 0.62, "hit_to": 0.66, "ranged": true, "sfx": ""}])
	# 血ぬれの怨骨：墓場の骸骨の、強くて凶悪な なかま。土の下から追ってくる・とびかかり・往復の斬りつけ・追いかける頭
	make_enemy("skeleton_fiend", "bone_fiend", "res://scripts/enemies/skeleton_fiend.gd", Vector2(30, -54), Vector2(12, 36),
		{"display_name": "血ぬれの怨骨", "max_hp": 92.0, "souls": 160, "move_speed": 58.0, "poise_max": 2.0, "revives": 99, "revive_time": 2.2,
		 "attack_cooldown": 0.9, "bar_height": 62.0, "sight_range": 190.0, "wake_range": 150.0, "headless_damage": 1.3,
		 "skull_texture": load("res://assets/sprites/fiend_skull.png"), "skull_height": 42.0, "skull_chase": 3.2, "skull_time": 1.7},
		[{"anim": "attack", "damage": 20.0, "use_range": 84.0, "min_range": 26.0, "total": 1.05, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(56, -24), "hit_size": Vector2(72, 46), "lunge": 0.0, "knockback": 160.0, "sfx": "swing_heavy"},
		 {"anim": "attack3", "damage": 17.0, "use_range": 84.0, "min_range": 26.0, "total": 0.75, "hit_from": 0.27, "hit_to": 0.44, "hit_offset": Vector2(52, -34), "hit_size": Vector2(76, 60), "lunge": 40.0, "knockback": 190.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 16.0, "use_range": 30.0, "total": 0.6, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -28), "hit_size": Vector2(28, 32), "lunge": 90.0, "knockback": 120.0, "sfx": "hit"},
		 {"anim": "pounce", "damage": 24.0, "use_range": 170.0, "min_range": 60.0, "total": 9.0, "hit_from": 9.0, "hit_to": 9.0, "knockback": 210.0, "sfx": ""},
		 {"anim": "throw", "damage": 15.0, "use_range": 170.0, "min_range": 70.0, "total": 0.85, "hit_from": 0.62, "hit_to": 0.66, "ranged": true, "sfx": ""}])
	# 飢えた狼：うろつく・低くかまえて とびかかる・よけられると すべる・遠ぼえで仲間を呼ぶ
	make_enemy("wolf", "hungry_wolf", "res://scripts/enemies/wolf.gd", Vector2(4, -30), Vector2(30, 24),
		{"display_name": "飢えた狼", "max_hp": 46.0, "souls": 45, "move_speed": 58.0, "poise_max": 1.0, "hurt_time": 0.22, "sight_range": 190.0, "leash": 340.0, "bar_height": 46.0},
		[{"anim": "attack", "damage": 9.0, "use_range": 34.0, "total": 0.55, "hit_from": 0.28, "hit_to": 0.4, "hit_offset": Vector2(28, -22), "hit_size": Vector2(34, 26), "lunge": 60.0, "knockback": 130.0, "sfx": "foe_bite"}])
	# 墓蜘蛛：天井から落ちる・走って止まる・前足でつきさす・糸をはく・強く斬られると ひっくり返る
	make_enemy("spider", "grave_spider", "res://scripts/enemies/spider.gd", Vector2(3, -36), Vector2(30, 22),
		{"display_name": "墓蜘蛛", "max_hp": 46.0, "souls": 45, "move_speed": 60.0, "poise_max": 1.0, "hurt_time": 0.16, "sight_range": 180.0, "leash": 320.0, "attack_cooldown": 0.8, "bar_height": 40.0},
		[{"anim": "attack", "damage": 14.0, "use_range": 44.0, "total": 1.0, "hit_from": 0.6, "hit_to": 0.74, "hit_offset": Vector2(30, -12), "hit_size": Vector2(36, 26), "lunge": 60.0, "knockback": 140.0, "sfx": "foe_thrust"},
		 {"anim": "spit", "damage": 5.0, "use_range": 165.0, "min_range": 70.0, "total": 0.85, "hit_from": 0.5, "hit_to": 0.54, "ranged": true, "sfx": ""}])
	# 這いずる屍：死んだふり・足首をつかんで かみつく・外すと つめがささる・倒しても一度だけ はね起きる
	make_enemy("crawler", "torn_corpse", "res://scripts/enemies/crawler.gd", Vector2(8, -30), Vector2(34, 16),
		{"display_name": "這いずる屍", "max_hp": 44.0, "souls": 60, "move_speed": 40.0, "poise_max": 2.0, "hurt_time": 0.3, "sight_range": 170.0, "leash": 320.0, "attack_cooldown": 0.9, "bar_height": 40.0},
		[{"anim": "attack", "damage": 7.0, "use_range": 58.0, "total": 0.86, "hit_from": 0.52, "hit_to": 0.68, "hit_offset": Vector2(38, -6), "hit_size": Vector2(36, 12), "lunge": 130.0, "knockback": 0.0, "unblockable": true, "sfx": "foe_claw"}])
	# つかむ手：土にかくれて待つ・たたきつけ・つかんで投げる・手のひらの目が弱点・もぐって別の場所から出る
	make_enemy("hand", "grave_hand", "res://scripts/enemies/hand.gd", Vector2(15, -50), Vector2(16, 58),
		{"display_name": "つかむ手", "max_hp": 72.0, "souls": 70, "move_speed": 0.0, "poise_max": 5.0, "hurt_time": 0.35, "sight_range": 150.0, "sight_height": 70.0, "leash": 400.0, "attack_cooldown": 1.1, "bar_height": 100.0},
		[{"anim": "slam", "damage": 18.0, "use_range": 84.0, "min_range": 20.0, "total": 0.74, "hit_from": 0.52, "hit_to": 0.64, "hit_offset": Vector2(46, -13), "hit_size": Vector2(62, 26), "lunge": 0.0, "knockback": 170.0, "sfx": "foe_rush"},
		 {"anim": "grab", "damage": 6.0, "use_range": 58.0, "total": 1.0, "hit_from": 0.58, "hit_to": 0.74, "hit_offset": Vector2(32, -24), "hit_size": Vector2(44, 40), "lunge": 0.0, "knockback": 0.0, "unblockable": true, "sfx": "foe_claw"}])
	# 骨の弓の射手（弓兵）：ねらい撃ち・矢の雨・近づかれると刺して とびのく・背中の矢がなくなると すきだらけ
	make_enemy("archer", "bone_archer", "res://scripts/enemies/archer.gd", Vector2(9, -40), Vector2(12, 36),
		{"display_name": "骨の弓の射手", "max_hp": 38.0, "souls": 55, "move_speed": 34.0, "poise_max": 1.0, "hurt_time": 0.3, "sight_range": 230.0, "sight_height": 95.0, "attack_cooldown": 0.8, "bar_height": 58.0,
		 "projectile": load("res://scenes/props/arrow.tscn"), "shot_offset": Vector2(20, -39)},
		[{"anim": "stab", "damage": 12.0, "use_range": 36.0, "total": 0.7, "hit_from": 0.4, "hit_to": 0.54, "hit_offset": Vector2(30, -26), "hit_size": Vector2(34, 22), "lunge": 70.0, "knockback": 140.0, "sfx": "foe_thrust"}])
	# 人面鴉（カラス）：地面で死肉をつつく・仲間といっしょに飛び立つ・急降下（外すと くちばしがささる）・羽をとばす
	make_enemy("crow", "face_crow", "res://scripts/enemies/crow.gd", Vector2(0, -1), Vector2(22, 18),
		{"display_name": "人面鴉", "max_hp": 20.0, "souls": 25, "move_speed": 95.0, "poise_max": 1.0, "hurt_time": 0.3, "flying": true, "sight_range": 170.0, "sight_height": 130.0, "attack_cooldown": 2.0, "leash": 420.0, "bar_height": 30.0,
		 "projectile": load("res://scenes/props/arrow.tscn")}, [])
	# 肉切りのオーク：包丁の横なぎ・たたき切り（地面にささる）・くさりの鉤で引きよせる・肉を食べて体力をもどす
	make_enemy("orc", "butcher_orc", "res://scripts/enemies/orc.gd", Vector2(15, -53), Vector2(24, 42),
		{"display_name": "肉切りのオーク", "bar_height": 70.0, "max_hp": 105.0, "souls": 120, "move_speed": 44.0, "poise_max": 3.0, "hurt_time": 0.4, "attack_cooldown": 1.1, "sight_range": 200.0},
		[{"anim": "chop", "damage": 26.0, "use_range": 64.0, "total": 0.74, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(48, -24), "hit_size": Vector2(50, 48), "lunge": 90.0, "knockback": 190.0, "sfx": "foe_cleaver"},
		 {"anim": "swing", "damage": 18.0, "use_range": 66.0, "total": 0.74, "hit_from": 0.42, "hit_to": 0.56, "hit_offset": Vector2(46, -32), "hit_size": Vector2(60, 34), "lunge": 70.0, "knockback": 150.0, "sfx": "foe_cleaver"}])
	# 墓背負い（トロール）：たたきつけの衝撃波・なぎはらい・背中の墓石を投げる（投げると背中が弱点になる）
	make_enemy("troll", "grave_troll", "res://scripts/enemies/troll.gd", Vector2(13, -74), Vector2(36, 66),
		{"display_name": "墓背負いのトロール", "bar_height": 104.0, "max_hp": 310.0, "souls": 600, "move_speed": 30.0, "poise_max": 9.0, "hurt_time": 0.5, "attack_cooldown": 1.3, "sight_range": 230.0, "sight_height": 90.0,
		 "projectile": load("res://scenes/props/arrow.tscn"), "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slam", "damage": 38.0, "use_range": 92.0, "total": 0.84, "hit_from": 0.58, "hit_to": 0.7, "hit_offset": Vector2(66, -26), "hit_size": Vector2(76, 52), "lunge": 60.0, "knockback": 260.0, "unblockable": true, "sfx": "foe_club"},
		 {"anim": "sweep", "damage": 26.0, "use_range": 96.0, "total": 0.84, "hit_from": 0.5, "hit_to": 0.64, "hit_offset": Vector2(66, -40), "hit_size": Vector2(92, 40), "lunge": 50.0, "knockback": 230.0, "sfx": "foe_club"}])
	# 墓守の大狼（第1ステージのボス）：かみつき・なぎはらい・突進・とびかかり・かねと死人のうで・やみにまぎれる
	make_enemy("boss_grave_wolf", "grave_wolf", "res://scripts/enemies/grave_wolf.gd", Vector2(11, -76), Vector2(84, 56),
		{"display_name": "墓守の大狼", "boss_id": "grave_wolf", "max_hp": 520.0, "souls": 900, "move_speed": 56.0, "poise_max": 11.0, "attack_cooldown": 1.15,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大狼は土に還った", "reward_skill": "double_jump", "move_damage": 24.0,
		 "summon": load("res://scenes/enemies/wolf.tscn"), "summon_count": 2, "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 22.0, "use_range": 118.0, "total": 0.85, "hit_from": 0.4, "hit_to": 0.52, "hit_offset": Vector2(82, -38), "hit_size": Vector2(72, 52), "lunge": 170.0, "knockback": 200.0, "sfx": "foe_bite"},
		 {"anim": "sweep", "damage": 18.0, "use_range": 98.0, "total": 0.75, "hit_from": 0.4, "hit_to": 0.54, "hit_offset": Vector2(68, -18), "hit_size": Vector2(76, 36), "lunge": 60.0, "knockback": 180.0, "sfx": "foe_claw"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 130.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 26.0, "use_range": 0.0, "total": 0.6, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(34, -22), "hit_size": Vector2(150, 44), "knockback": 240.0, "unblockable": true, "sfx": "slam"}])
	# 赤眼の人喰い狼（第1ステージのボス。2027-01-02、ユーザーの注文で 墓守の大狼から入れかえ）：かみつき・突進・とびかかり の3つだけ。どれも あとに長い すき
	# 墓守の大狼（boss_grave_wolf）は、あとで別のステージに出すので残してある
	make_enemy("boss_red_wolf", "red_wolf", "res://scripts/enemies/red_wolf.gd", Vector2(11, -76), Vector2(84, 56),
		{"display_name": "赤眼の人喰い狼", "boss_id": "red_wolf", "max_hp": 520.0, "souls": 900, "move_speed": 52.0, "poise_max": 9.0, "attack_cooldown": 1.4,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "人喰い狼は息絶えた", "reward_skill": "double_jump", "move_damage": 24.0,
		 "summon": load("res://scenes/enemies/wolf.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 20.0, "use_range": 118.0, "total": 1.3, "hit_from": 0.56, "hit_to": 0.68, "hit_offset": Vector2(82, -36), "hit_size": Vector2(68, 50), "lunge": 150.0, "knockback": 200.0, "sfx": "foe_bite"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 130.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 24.0, "use_range": 0.0, "total": 0.5, "hit_from": 0.0, "hit_to": 0.12, "hit_offset": Vector2(34, -22), "hit_size": Vector2(110, 44), "knockback": 220.0, "sfx": "slam"}])
	# ---- 第2ステージ：暗いお城 ----
	# ろうそくの衛兵（亡者の兵）：引きずり斬り・捨て身のふりおろし・角ぶえで仲間をふるい立たせる・強攻撃で火が消えると目が見えない
	make_enemy("soldier", "candle_guard", "res://scripts/enemies/soldier.gd", Vector2(12, -42), Vector2(12, 38),
		{"display_name": "ろうそくの衛兵", "bar_height": 68.0, "max_hp": 55.0, "souls": 40, "move_speed": 40.0, "poise_max": 2.0, "hurt_time": 0.32, "attack_cooldown": 0.9, "sight_range": 170.0},
		[{"anim": "swing", "damage": 15.0, "use_range": 56.0, "total": 0.86, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(34, -28), "hit_size": Vector2(50, 50), "lunge": 80.0, "knockback": 150.0, "sfx": "swing"},
		 {"anim": "chop", "damage": 21.0, "use_range": 74.0, "min_range": 30.0, "total": 0.74, "hit_from": 0.5, "hit_to": 0.6, "hit_offset": Vector2(38, -20), "hit_size": Vector2(48, 40), "lunge": 190.0, "knockback": 180.0, "sfx": "swing_heavy"}])
	# 皮ばりコウモリ（城のコウモリ）：天じょうにぶら下がる・音の輪でさがす（止まれば見つからない）・すいついて血をすう
	make_enemy("bat", "skin_bat", "res://scripts/enemies/bat.gd", Vector2(0, 0), Vector2(20, 20),
		{"display_name": "皮ばりコウモリ", "max_hp": 18.0, "souls": 15, "move_speed": 80.0, "poise_max": 1.0, "hurt_time": 0.3, "flying": true, "sight_range": 150.0, "sight_height": 130.0, "attack_cooldown": 2.0, "leash": 400.0, "bar_height": 30.0}, [])
	# ---- 第2ステージの洞窟 ----
	# 百本指の大ムカデ：天井にはりつく・真上から ぶら下がって かみつく・落ちてくる・斬られると ひっくり返る
	make_enemy("centipede", "hundred_finger", "res://scripts/enemies/centipede.gd", Vector2(0, -55), Vector2(34, 13),
		{"display_name": "百本指の大ムカデ", "max_hp": 104.0, "souls": 60, "move_speed": 62.0, "poise_max": 3.0, "hurt_time": 0.34, "sight_range": 170.0, "leash": 380.0, "attack_cooldown": 1.9},
		[{"anim": "attack", "damage": 15.0, "use_range": 58.0, "total": 1.9, "hit_from": 0.62, "hit_to": 0.74, "hit_offset": Vector2(38, -14), "hit_size": Vector2(44, 28), "lunge": 50.0, "knockback": 130.0, "sfx": "foe_bite"}])
	# 岩かつぎの甲虫：岩に化ける・角で突進・かべに ぶつかると ひっくり返る
	make_enemy("rock_beetle", "rock_beetle", "res://scripts/enemies/rock_beetle.gd", Vector2(2, -25), Vector2(36, 22),
		{"display_name": "岩かつぎの甲虫", "max_hp": 58.0, "souls": 70, "move_speed": 34.0, "poise_max": 3.0, "hurt_time": 0.3, "sight_range": 180.0, "leash": 340.0, "attack_cooldown": 2.4, "bar_height": 44.0},
		[{"anim": "attack", "damage": 12.0, "use_range": 46.0, "total": 1.5, "hit_from": 0.54, "hit_to": 0.68, "hit_offset": Vector2(30, -18), "hit_size": Vector2(38, 36), "lunge": 70.0, "knockback": 190.0, "sfx": "foe_thrust"}])
	# 鉄の処女の騎士（黒鉄の重騎士）：ふりおろし・なぎはらい・胸の扉を開いて主人公を とじこめる・閉じている間は よろいが かたい
	make_enemy("heavy_knight", "maiden_knight", "res://scripts/enemies/heavy.gd", Vector2(14, -67), Vector2(22, 56),
		{"display_name": "鉄の処女の騎士", "bar_height": 88.0, "max_hp": 170.0, "souls": 180, "move_speed": 32.0, "poise_max": 5.0, "hurt_time": 0.45, "attack_cooldown": 1.1, "sight_range": 180.0},
		[{"anim": "cleave", "damage": 32.0, "use_range": 84.0, "total": 1.0, "hit_from": 0.58, "hit_to": 0.7, "hit_offset": Vector2(52, -26), "hit_size": Vector2(70, 56), "lunge": 110.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 22.0, "use_range": 88.0, "total": 0.78, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(54, -38), "hit_size": Vector2(80, 44), "lunge": 60.0, "knockback": 190.0, "sfx": "swing_heavy"}])
	# 首なしの騎士：自分の首をくさりでふりまわす・遠くまでのびる たたきつけ・首のさけび（背を向ければ平気）
	make_enemy("headless", "headless_knight", "res://scripts/enemies/headless.gd", Vector2(25, -63), Vector2(16, 46),
		{"display_name": "首なしの騎士", "bar_height": 78.0, "max_hp": 200.0, "souls": 300, "move_speed": 40.0, "poise_max": 5.0, "hurt_time": 0.4, "attack_cooldown": 1.0, "sight_range": 210.0, "front_guard": 0.0},
		[{"anim": "slam", "damage": 34.0, "use_range": 136.0, "min_range": 60.0, "total": 0.84, "hit_from": 0.56, "hit_to": 0.68, "hit_offset": Vector2(82, -22), "hit_size": Vector2(100, 44), "lunge": 30.0, "knockback": 220.0, "unblockable": true, "sfx": "foe_chain"},
		 {"anim": "swing", "damage": 21.0, "use_range": 78.0, "total": 0.76, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -30), "hit_size": Vector2(76, 44), "lunge": 60.0, "knockback": 170.0, "sfx": "foe_chain"}])
	# 死神（魂刈り）：消えて後ろに あらわれる・大鎌・長い三本目のうでで 経験値をうばう
	make_enemy("reaper", "soul_reaper", "res://scripts/enemies/reaper.gd", Vector2(9, 2), Vector2(18, 48),
		{"display_name": "魂刈りの死神", "bar_height": 50.0, "max_hp": 170.0, "souls": 480, "move_speed": 60.0, "poise_max": 4.0, "hurt_time": 0.35, "flying": true, "ghost": true, "sight_range": 220.0, "sight_height": 150.0, "attack_cooldown": 1.3, "leash": 520.0},
		[{"anim": "reap", "damage": 32.0, "use_range": 78.0, "total": 0.86, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(44, 6), "hit_size": Vector2(86, 66), "lunge": 90.0, "knockback": 190.0, "sfx": "swing_heavy"}])
	# 灰冠の王（第2ステージのボス）：玉座が背中にとけついている・すわりこみの衝撃波・第2形態で玉座がくだけ、火の剣になる
	make_enemy("boss_ash_king", "ash_king", "res://scripts/enemies/ash_king.gd", Vector2(28, -91), Vector2(30, 80),
		{"display_name": "灰冠の王", "max_hp": 700.0, "souls": 1500, "move_speed": 42.0, "poise_max": 14.0, "attack_cooldown": 1.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "reward_skill": "plunge", "shockwave": load("res://scenes/props/shockwave.tscn"), "hazard_color": Color(1.0, 0.45, 0.12), "move_damage": 26.0},
		[{"anim": "slash", "damage": 30.0, "use_range": 122.0, "total": 0.92, "hit_from": 0.42, "hit_to": 0.56, "hit_offset": Vector2(78, -44), "hit_size": Vector2(118, 88), "lunge": 70.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 24.0, "use_range": 126.0, "total": 0.72, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(74, -40), "hit_size": Vector2(132, 60), "lunge": 40.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 28.0, "use_range": 210.0, "min_range": 90.0, "total": 0.86, "hit_from": 0.42, "hit_to": 0.6, "hit_offset": Vector2(82, -34), "hit_size": Vector2(124, 40), "lunge": 520.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 130.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 34.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(56, -24), "hit_size": Vector2(150, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])
	# ここから第3ステージ（地下牢と水路）
	# 鍵穴の獄卒：鍵を回すと おりが落ちてくる・長いつき・体勢をくずすと腹の牢が開く
	make_enemy("jailer", "keyhole_jailer", "res://scripts/enemies/jailer.gd", Vector2(19, -61), Vector2(24, 50),
		{"display_name": "鍵穴の獄卒", "bar_height": 82.0, "max_hp": 210.0, "souls": 220, "move_speed": 32.0, "poise_max": 5.0, "hurt_time": 0.4, "attack_cooldown": 1.1, "sight_range": 200.0},
		[{"anim": "smash", "damage": 34.0, "use_range": 74.0, "total": 0.92, "hit_from": 0.46, "hit_to": 0.58, "hit_offset": Vector2(50, -26), "hit_size": Vector2(76, 58), "lunge": 60.0, "knockback": 220.0, "unblockable": true, "sfx": "foe_club"},
		 {"anim": "thrust", "damage": 24.0, "use_range": 104.0, "min_range": 40.0, "total": 0.78, "hit_from": 0.34, "hit_to": 0.5, "hit_offset": Vector2(56, -36), "hit_size": Vector2(92, 40), "lunge": 170.0, "knockback": 160.0, "sfx": "foe_thrust"}])
	# またたかぬ目：見ている間は動かない・背を向けると近づいて かみつく・見つめあうと光を出す
	make_enemy("gazer", "staring_eye", "res://scripts/enemies/gazer.gd", Vector2(2, 20), Vector2(30, 30),
		{"display_name": "またたかぬ目", "bar_height": 34.0, "max_hp": 78.0, "souls": 90, "move_speed": 40.0, "poise_max": 1.5, "flying": true, "sight_range": 200.0, "sight_height": 130.0, "attack_cooldown": 1.0, "leash": 420.0},
		[{"anim": "bite", "damage": 19.0, "use_range": 46.0, "total": 0.72, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(18, 4), "hit_size": Vector2(44, 40), "lunge": 150.0, "knockback": 130.0, "sfx": "foe_bite"}])
	# 水ぶくれの屍：水をはいて流す・腹からたおれこむ・体力がへると ふくらんで走ってきて はれつ
	make_enemy("bloated", "water_corpse", "res://scripts/enemies/bloated.gd", Vector2(5, -43), Vector2(24, 42),
		{"display_name": "水ぶくれの屍", "bar_height": 66.0, "max_hp": 120.0, "souls": 110, "move_speed": 28.0, "poise_max": 3.5, "hurt_time": 0.4, "attack_cooldown": 1.2, "sight_range": 190.0},
		[{"anim": "flop", "damage": 30.0, "use_range": 66.0, "total": 0.76, "hit_from": 0.52, "hit_to": 0.62, "hit_offset": Vector2(22, -16), "hit_size": Vector2(66, 34), "lunge": 0.0, "knockback": 200.0, "unblockable": true, "sfx": ""},
		 {"anim": "vomit", "damage": 14.0, "use_range": 84.0, "min_range": 30.0, "total": 0.9, "hit_from": 0.42, "hit_to": 0.74, "hit_offset": Vector2(48, -26), "hit_size": Vector2(62, 52), "knockback": 330.0, "sfx": "foe_rush"}])
	# 誘い灯の魚人：灯りで引きよせる・大かみつき（外すと歯がささる）・腹すべり・つめ2回
	make_enemy("fishman", "lure_fishman", "res://scripts/enemies/fishman.gd", Vector2(9, -40), Vector2(18, 34),
		{"display_name": "誘い灯の魚人", "bar_height": 60.0, "max_hp": 84.0, "souls": 80, "move_speed": 58.0, "poise_max": 2.5, "hurt_time": 0.35, "attack_cooldown": 0.9, "sight_range": 200.0},
		[{"anim": "chomp", "damage": 28.0, "use_range": 50.0, "total": 0.72, "hit_from": 0.35, "hit_to": 0.46, "hit_offset": Vector2(38, -24), "hit_size": Vector2(48, 38), "lunge": 170.0, "knockback": 150.0, "unblockable": true, "sfx": "foe_bite"},
		 {"anim": "claw", "damage": 12.0, "use_range": 44.0, "total": 0.78, "hit_from": 0.34, "hit_to": 0.68, "hit_offset": Vector2(26, -24), "hit_size": Vector2(42, 42), "lunge": 60.0, "knockback": 60.0, "sfx": "foe_claw"}])
	# 溺れた獄長（第3ステージのボス）：いかり投げ・水門で部屋に水を入れる・水にもぐって つき上げる・第2形態で首からウナギ
	make_enemy("boss_warden", "drowned_warden", "res://scripts/enemies/drowned_warden.gd", Vector2(25, -97), Vector2(28, 84),
		{"display_name": "溺れた獄長", "boss_id": "drowned_warden", "max_hp": 820.0, "souls": 2200, "move_speed": 44.0, "poise_max": 15.0, "attack_cooldown": 0.95,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "獄長は水底に沈んだ", "reward_skill": "air_dash",
		 "shockwave": load("res://scenes/props/water_wave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "slash", "damage": 29.0, "use_range": 104.0, "total": 0.86, "hit_from": 0.45, "hit_to": 0.62, "hit_offset": Vector2(66, -44), "hit_size": Vector2(110, 84), "lunge": 70.0, "knockback": 230.0, "sfx": "foe_chain"},
		 {"anim": "slam", "damage": 36.0, "use_range": 108.0, "total": 1.0, "hit_from": 0.54, "hit_to": 0.68, "hit_offset": Vector2(70, -30), "hit_size": Vector2(92, 66), "lunge": 40.0, "knockback": 250.0, "unblockable": true, "sfx": "foe_chain"}])
	# ここから第4ステージ（灰の大聖堂）
	# 百手の司祭：いのりで仲間を守る・光の手を3回落とす・近づくと おしかえして消える
	make_enemy("priest", "hundred_priest", "res://scripts/enemies/priest.gd", Vector2(5, -53), Vector2(14, 40),
		{"display_name": "百手の司祭", "bar_height": 100.0, "max_hp": 52.0, "souls": 110, "move_speed": 34.0, "poise_max": 2.0, "sight_range": 220.0, "sight_height": 100.0, "keep_distance": 120.0, "attack_cooldown": 2.4},
		[{"anim": "push", "damage": 12.0, "use_range": 46.0, "total": 0.6, "hit_from": 0.3, "hit_to": 0.44, "hit_offset": Vector2(26, -30), "hit_size": Vector2(56, 60), "knockback": 300.0, "sfx": "foe_rush"}])
	# 硝子の聖騎士：大盾（強攻撃3回でくだける・弱い攻撃3回で光を放つ）・くだけたあとは速い
	make_enemy("paladin", "glass_paladin", "res://scripts/enemies/paladin.gd", Vector2(15, -55), Vector2(20, 50),
		{"display_name": "硝子の聖騎士", "bar_height": 82.0, "max_hp": 190.0, "souls": 280, "move_speed": 32.0, "poise_max": 4.0, "attack_cooldown": 1.1, "sight_range": 180.0},
		[{"anim": "stab", "damage": 26.0, "use_range": 84.0, "total": 0.82, "hit_from": 0.44, "hit_to": 0.58, "hit_offset": Vector2(52, -34), "hit_size": Vector2(84, 32), "lunge": 90.0, "knockback": 170.0, "sfx": "swing"},
		 {"anim": "bash", "damage": 20.0, "use_range": 58.0, "total": 0.74, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(30, -34), "hit_size": Vector2(44, 58), "lunge": 230.0, "knockback": 280.0, "unblockable": true, "sfx": "foe_rush"},
		 {"anim": "rush_1", "damage": 26.0, "use_range": 150.0, "min_range": 50.0, "total": 0.74, "hit_from": 0.32, "hit_to": 0.54, "hit_offset": Vector2(56, -36), "hit_size": Vector2(84, 30), "lunge": 430.0, "knockback": 190.0, "sfx": "swing_heavy"},
		 {"anim": "claw_1", "damage": 15.0, "use_range": 60.0, "total": 0.68, "hit_from": 0.28, "hit_to": 0.6, "hit_offset": Vector2(36, -34), "hit_size": Vector2(62, 54), "lunge": 90.0, "knockback": 90.0, "sfx": "foe_claw"}])
	# 鐘の司教（第4ステージのボス）：鐘にこもって音の輪・ころがる・第2形態で鐘がくだけ、まぼろしと落ちる鐘
	make_enemy("boss_bishop", "bell_bishop", "res://scripts/enemies/bell_bishop.gd", Vector2(10, -106), Vector2(64, 72),
		{"display_name": "鐘の司教", "boss_id": "bell_bishop", "max_hp": 880.0, "souls": 3000, "move_speed": 46.0, "poise_max": 15.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "鐘の音が止んだ", "reward_skill": "light_blade",
		 "shockwave": load("res://scenes/props/shockwave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "slash", "damage": 28.0, "use_range": 122.0, "total": 0.86, "hit_from": 0.45, "hit_to": 0.6, "hit_offset": Vector2(76, -36), "hit_size": Vector2(122, 72), "lunge": 70.0, "knockback": 220.0, "sfx": "foe_rush"},
		 {"anim": "slam", "damage": 34.0, "use_range": 92.0, "total": 0.95, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(16, -32), "hit_size": Vector2(180, 64), "lunge": 90.0, "knockback": 260.0, "unblockable": true, "sfx": "slam"}])
	# ここから第5ステージ（溶鉱の鍛冶場）
	# 炉腹の鍛冶：槌を腹の火で焼いて強くなる（焼いている間に斬ると大きなすき）
	make_enemy("smith", "furnace_smith", "res://scripts/enemies/smith.gd", Vector2(11, -52), Vector2(26, 46),
		{"display_name": "炉腹の鍛冶", "bar_height": 70.0, "max_hp": 130.0, "souls": 150, "move_speed": 40.0, "poise_max": 3.5, "hurt_time": 0.35, "attack_cooldown": 1.0, "sight_range": 190.0},
		[{"anim": "smash", "damage": 28.0, "use_range": 74.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.6, "hit_offset": Vector2(48, -22), "hit_size": Vector2(66, 48), "lunge": 70.0, "knockback": 210.0, "unblockable": true, "sfx": "foe_club"},
		 {"anim": "swing", "damage": 23.0, "use_range": 76.0, "total": 0.74, "hit_from": 0.37, "hit_to": 0.5, "hit_offset": Vector2(46, -34), "hit_size": Vector2(78, 34), "lunge": 60.0, "knockback": 190.0, "sfx": "foe_club"}])
	# 溶けた者：流れてくる・おおいかぶさる・そのあと岩になる（強攻撃でわる）
	make_enemy("ooze", "molten_ones", "res://scripts/enemies/ooze.gd", Vector2(7, -43), Vector2(40, 28),
		{"display_name": "溶けた者", "bar_height": 52.0, "max_hp": 135.0, "souls": 170, "move_speed": 24.0, "poise_max": 5.0, "sight_range": 180.0, "attack_cooldown": 1.2},
		[{"anim": "wave", "damage": 24.0, "use_range": 60.0, "total": 0.8, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(32, -16), "hit_size": Vector2(84, 34), "lunge": 40.0, "knockback": 170.0, "unblockable": true, "sfx": "splash"}])
	# 火の粉コウモリ：火の粉を落とす・急降下・たおすと火だるまで落ちてくる
	make_enemy("ember_bat", "cinder_bat", "res://scripts/enemies/ember_bat.gd", Vector2(0, -2), Vector2(20, 16),
		{"display_name": "火の粉コウモリ", "bar_height": 30.0, "max_hp": 30.0, "souls": 50, "move_speed": 84.0, "poise_max": 1.0, "flying": true, "sight_range": 150.0, "sight_height": 130.0, "attack_cooldown": 1.6, "leash": 400.0},
		[{"anim": "swoop", "damage": 15.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.32, "hit_to": 0.6, "hit_offset": Vector2(4, 2), "hit_size": Vector2(26, 22), "lunge": 230.0, "knockback": 90.0, "sfx": "foe_light"}])
	# るつぼ頭の番人：とけた鉄をこぼす・空になると速くて やわらかい・金とこは遠くまで
	make_enemy("forge_guard", "crucible_guard", "res://scripts/enemies/forge_guard.gd", Vector2(18, -63), Vector2(26, 62),
		{"display_name": "るつぼ頭の番人", "bar_height": 108.0, "max_hp": 230.0, "souls": 340, "move_speed": 30.0, "poise_max": 6.0, "hurt_time": 0.4, "attack_cooldown": 1.1, "sight_range": 200.0},
		[{"anim": "punch", "damage": 25.0, "use_range": 58.0, "total": 0.76, "hit_from": 0.38, "hit_to": 0.52, "hit_offset": Vector2(38, -40), "hit_size": Vector2(58, 44), "lunge": 150.0, "knockback": 210.0, "sfx": "foe_club"},
		 {"anim": "anvil", "damage": 33.0, "use_range": 112.0, "min_range": 40.0, "total": 0.94, "hit_from": 0.48, "hit_to": 0.6, "hit_offset": Vector2(74, -20), "hit_size": Vector2(56, 44), "lunge": 40.0, "knockback": 230.0, "unblockable": true, "sfx": "foe_chain"}])
	# 鎖の火竜：かみつき・火をはく（あとで ぐったり）・つばさで ふきとばす
	make_enemy("dragon", "chained_dragon", "res://scripts/enemies/dragon.gd", Vector2(10, -84), Vector2(84, 52),
		{"display_name": "鎖の火竜", "bar_height": 112.0, "max_hp": 500.0, "souls": 1200, "move_speed": 38.0, "poise_max": 11.0, "hurt_time": 0.5, "attack_cooldown": 1.1, "sight_range": 270.0, "sight_height": 90.0},
		[{"anim": "bite", "damage": 32.0, "use_range": 128.0, "total": 0.88, "hit_from": 0.48, "hit_to": 0.6, "hit_offset": Vector2(96, -36), "hit_size": Vector2(78, 50), "lunge": 110.0, "knockback": 220.0, "sfx": "foe_bite"}])
	# 火床の巨人（第5ステージのボス）：煙突から火の玉・すいこんで炎・第2形態で床わりと大とび
	make_enemy("boss_giant", "forge_giant", "res://scripts/enemies/forge_giant.gd", Vector2(14, -102), Vector2(44, 104),
		{"display_name": "火床の巨人", "boss_id": "forge_giant", "max_hp": 1060.0, "souls": 4000, "move_speed": 42.0, "poise_max": 18.0, "attack_cooldown": 1.05,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "巨人の火は消えた", "reward_skill": "flame_sword",
		 "shockwave": load("res://scenes/props/shockwave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "slash", "damage": 34.0, "use_range": 118.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(76, -44), "hit_size": Vector2(110, 84), "lunge": 80.0, "knockback": 250.0, "sfx": "foe_club"},
		 {"anim": "slam", "damage": 40.0, "use_range": 108.0, "total": 1.0, "hit_from": 0.6, "hit_to": 0.72, "hit_offset": Vector2(66, -30), "hit_size": Vector2(100, 60), "lunge": 60.0, "knockback": 270.0, "unblockable": true, "sfx": "slam"}])
	# ここから第6ステージ（凍った王墓）
	# 氷串の兵：凍って立っている・長い槍・槍を投げたら 胸から つぎの槍をぬく（すき）・床を走る氷のとげ
	make_enemy("spearman", "ice_spearman", "res://scripts/enemies/spearman.gd", Vector2(16, -47), Vector2(12, 42),
		{"display_name": "氷串の兵", "bar_height": 78.0, "max_hp": 95.0, "souls": 140, "move_speed": 50.0, "poise_max": 2.5, "hurt_time": 0.32, "attack_cooldown": 1.1, "sight_range": 200.0},
		[{"anim": "thrust", "damage": 22.0, "use_range": 96.0, "min_range": 34.0, "total": 0.74, "hit_from": 0.37, "hit_to": 0.52, "hit_offset": Vector2(62, -28), "hit_size": Vector2(78, 20), "lunge": 150.0, "knockback": 170.0, "sfx": "foe_thrust"},
		 {"anim": "flurry", "damage": 13.0, "use_range": 74.0, "total": 0.96, "hit_from": 0.17, "hit_to": 0.7, "hit_offset": Vector2(52, -28), "hit_size": Vector2(70, 24), "lunge": 60.0, "knockback": 50.0, "sfx": "foe_thrust"}])
	# 背中あわせの近衛：前は大剣、後ろは鉾・回転斬りのあとが すき・体力がへると はがれて ひとりになる
	make_enemy("ice_knight", "twin_guard", "res://scripts/enemies/ice_knight.gd", Vector2(2, -59), Vector2(34, 60),
		{"display_name": "背中あわせの近衛", "bar_height": 104.0, "max_hp": 270.0, "souls": 380, "move_speed": 27.0, "poise_max": 6.0, "hurt_time": 0.4, "attack_cooldown": 1.0, "sight_range": 200.0},
		[{"anim": "cleave", "damage": 29.0, "use_range": 88.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(62, -32), "hit_size": Vector2(84, 66), "lunge": 50.0, "knockback": 210.0, "sfx": "swing_heavy"},
		 {"anim": "back", "damage": 24.0, "use_range": 104.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.55, "hit_offset": Vector2(-74, -32), "hit_size": Vector2(92, 26), "knockback": 190.0, "sfx": "swing"},
		 {"anim": "spin", "damage": 34.0, "use_range": 112.0, "total": 0.74, "hit_from": 0.36, "hit_to": 0.62, "hit_offset": Vector2(0, -36), "hit_size": Vector2(216, 40), "knockback": 240.0, "unblockable": true, "sfx": "swing_heavy"},
		 {"anim": "chain_1", "damage": 20.0, "use_range": 96.0, "total": 0.84, "hit_from": 0.25, "hit_to": 0.72, "hit_offset": Vector2(54, -34), "hit_size": Vector2(90, 62), "lunge": 110.0, "knockback": 90.0, "sfx": "swing_heavy"}])
	# 泣く侍女：見ている間は泣いて動かない・背中を向けると飛びかかる・ふり向けば うずくまる（すき）
	make_enemy("ghost", "weeping_maid", "res://scripts/enemies/ghost.gd", Vector2(7, 4), Vector2(18, 44),
		{"display_name": "泣く侍女", "bar_height": 52.0, "max_hp": 46.0, "souls": 70, "move_speed": 88.0, "poise_max": 1.5, "hurt_time": 0.4, "flying": true, "ghost": true, "sight_range": 170.0, "sight_height": 120.0, "attack_cooldown": 1.0, "leash": 420.0},
		[{"anim": "lunge", "damage": 17.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.38, "hit_to": 0.62, "hit_offset": Vector2(20, 0), "hit_size": Vector2(40, 36), "lunge": 260.0, "knockback": 110.0, "sfx": "foe_light"}])
	# 氷底の竜：床から半身を出す・氷のとげを走らせる・つらら・もぐって泳ぎ、真下から飛び出す（そのあとが すき）
	make_enemy("ice_dragon", "under_ice_dragon", "res://scripts/enemies/ice_dragon.gd", Vector2(35, -78), Vector2(56, 78),
		{"display_name": "氷底の竜", "bar_height": 156.0, "max_hp": 560.0, "souls": 1200, "move_speed": 36.0, "poise_max": 11.0, "attack_cooldown": 1.05, "sight_range": 270.0, "sight_height": 100.0},
		[{"anim": "bite", "damage": 32.0, "use_range": 160.0, "total": 0.9, "hit_from": 0.45, "hit_to": 0.58, "hit_offset": Vector2(88, -38), "hit_size": Vector2(120, 62), "knockback": 210.0, "sfx": "foe_bite"},
		 {"anim": "claw", "damage": 30.0, "use_range": 160.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.6, "hit_offset": Vector2(80, -22), "hit_size": Vector2(90, 46), "knockback": 220.0, "unblockable": true, "sfx": "foe_claw"}])
	# 最初の王（第6ステージのボス）：歩く玉座 → 立ち上がる → 冠のとげが つばさになる
	make_enemy("boss_first_king", "first_king", "res://scripts/enemies/first_king.gd", Vector2(10, -99), Vector2(44, 100),
		{"display_name": "最初の王", "boss_id": "first_king", "max_hp": 1250.0, "souls": 6000, "move_speed": 44.0, "poise_max": 18.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "最初の王は眠りについた", "phase2_ratio": 0.64, "phase3_ratio": 0.32,
		 "shockwave": load("res://scenes/props/ice_wave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "swipe", "damage": 28.0, "use_range": 142.0, "total": 0.84, "hit_from": 0.4, "hit_to": 0.58, "hit_offset": Vector2(86, -30), "hit_size": Vector2(124, 58), "lunge": 60.0, "knockback": 220.0, "sfx": "foe_rush"},
		 {"anim": "stomp", "damage": 36.0, "use_range": 104.0, "total": 0.95, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(16, -30), "hit_size": Vector2(150, 60), "lunge": 60.0, "knockback": 250.0, "unblockable": true, "sfx": "slam"},
		 {"anim": "slash_2", "damage": 26.0, "use_range": 128.0, "total": 1.12, "hit_from": 0.4, "hit_to": 0.94, "hit_offset": Vector2(74, -44), "hit_size": Vector2(130, 86), "lunge": 100.0, "knockback": 130.0, "sfx": "swing_heavy"},
		 {"anim": "thrust_2", "damage": 32.0, "use_range": 260.0, "min_range": 70.0, "total": 0.92, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(94, -30), "hit_size": Vector2(136, 26), "lunge": 520.0, "knockback": 230.0, "sfx": "swing_heavy"}])
	# ここから第2ワールド・ステージ1（難破船の浜）。power＝攻撃の倍率（第2ワールドは1.5）
	# 舟を背おう岩がに：船の残がいに化ける・正面は大ばさみで守る・たたきつけると はさみが砂にささる（すき）・泡・突進
	make_enemy("w2_crab", "rock_crab", "res://scripts/enemies/rock_crab.gd", Vector2(8, -46), Vector2(44, 46),
		{"display_name": "舟を背おう岩がに", "bar_height": 88.0, "max_hp": 105.0, "souls": 140, "power": 1.5, "move_speed": 40.0, "poise_max": 3.0, "hurt_time": 0.35, "attack_cooldown": 0.9, "sight_range": 190.0},
		[{"anim": "snap", "damage": 14.0, "use_range": 74.0, "total": 0.74, "hit_from": 0.37, "hit_to": 0.5, "hit_offset": Vector2(48, -22), "hit_size": Vector2(56, 26), "lunge": 90.0, "knockback": 150.0, "sfx": "foe_claw"},
		 {"anim": "slam", "damage": 20.0, "use_range": 70.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.6, "hit_offset": Vector2(44, -24), "hit_size": Vector2(56, 50), "lunge": 70.0, "knockback": 210.0, "unblockable": true, "sfx": "foe_club"}])
	# しばり首の海ぞく：往復の2回斬り・短筒（うったあと弾をこめる＝すき）・霧になって うしろへ回る
	make_enemy("w2_pirate", "hanged_pirate", "res://scripts/enemies/hanged_pirate.gd", Vector2(7, -46), Vector2(12, 44),
		{"display_name": "しばり首の海ぞく", "bar_height": 80.0, "max_hp": 82.0, "souls": 90, "power": 1.5, "move_speed": 54.0, "poise_max": 2.0, "hurt_time": 0.32, "attack_cooldown": 1.0, "sight_range": 200.0},
		[{"anim": "slash", "damage": 12.0, "use_range": 62.0, "total": 0.98, "hit_from": 0.35, "hit_to": 0.82, "hit_offset": Vector2(38, -26), "hit_size": Vector2(56, 44), "lunge": 60.0, "knockback": 90.0, "sfx": "swing"}])
	# 人のみ陸ざめ：砂の中を泳ぐ・弧をえがいて飛びかかる・落ちると じたばたする（すき）・人の手ではって かみつく
	make_enemy("w2_shark", "land_shark", "res://scripts/enemies/land_shark.gd", Vector2(2, -47), Vector2(40, 34),
		{"display_name": "人のみ陸ざめ", "bar_height": 66.0, "max_hp": 100.0, "souls": 105, "power": 1.5, "move_speed": 46.0, "poise_max": 2.0, "hurt_time": 0.3, "attack_cooldown": 0.8, "sight_range": 210.0, "leash": 340.0},
		[{"anim": "bite", "damage": 16.0, "use_range": 66.0, "total": 0.74, "hit_from": 0.37, "hit_to": 0.5, "hit_offset": Vector2(46, -22), "hit_size": Vector2(44, 30), "lunge": 130.0, "knockback": 140.0, "sfx": "foe_bite"}])
	# ねむり首の海月：真下へ いなずま・光っている間に斬ると しびれる・落としたあと しずむ（すき）・仲間と いなずまをつなぐ
	make_enemy("w2_jelly", "sleeper_jelly", "res://scripts/enemies/sleeper_jelly.gd", Vector2(0, 24), Vector2(36, 40),
		{"display_name": "ねむり首の海月", "bar_height": 34.0, "max_hp": 48.0, "souls": 50, "power": 1.5, "move_speed": 46.0, "poise_max": 1.5, "hurt_time": 0.35, "flying": true, "sight_range": 180.0, "sight_height": 150.0, "attack_cooldown": 1.4, "leash": 420.0}, [])
	# 錨を引く船長（第2ワールド・ステージ1のボス）：なぎはらい・ふりおろし（錨がささる＝すき）・錨なげ（行きと帰り）・大砲 → いっせい砲撃・海の霧
	make_enemy("boss_w2_captain", "anchor_captain", "res://scripts/enemies/anchor_captain.gd", Vector2(19, -95), Vector2(36, 96),
		{"display_name": "錨を引く船長", "boss_id": "ghost_captain", "max_hp": 1330.0, "souls": 4300, "power": 1.4, "move_speed": 58.0, "poise_max": 17.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "船長は 波に消えた", "reward_skill": "",
		 "summon": load("res://scenes/enemies/w2_pirate.tscn"), "summon_count": 1, "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "sweep", "damage": 24.0, "use_range": 112.0, "total": 0.92, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(72, -42), "hit_size": Vector2(116, 76), "lunge": 90.0, "knockback": 230.0, "sfx": "foe_chain"},
		 {"anim": "smash", "damage": 30.0, "use_range": 106.0, "total": 1.2, "hit_from": 0.6, "hit_to": 0.72, "hit_offset": Vector2(74, -34), "hit_size": Vector2(88, 68), "lunge": 70.0, "knockback": 250.0, "unblockable": true, "sfx": "foe_chain"}])
	# ここから第2ワールド・ステージ2（さんごの洞くつ）
	# どくろ宿のうつぼ：骨に化ける・遠くまでのびる かみつき（低い・高い）・のびた体が弱点・弱ると骨がくだけて はい出す
	make_enemy("w2_eel", "skull_eel", "res://scripts/enemies/skull_eel.gd", Vector2(44, -46), Vector2(38, 38),
		{"display_name": "どくろ宿のうつぼ", "bar_height": 62.0, "max_hp": 95.0, "souls": 100, "power": 1.5, "move_speed": 0.0, "poise_max": 2.0, "hurt_time": 0.3, "attack_cooldown": 0.9, "sight_range": 170.0, "leash": 320.0},
		[{"anim": "low", "damage": 15.0, "use_range": 132.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.55, "hit_offset": Vector2(78, -13), "hit_size": Vector2(116, 20), "knockback": 140.0, "sfx": "foe_rush"},
		 {"anim": "high", "damage": 13.0, "use_range": 126.0, "total": 0.62, "hit_from": 0.4, "hit_to": 0.54, "hit_offset": Vector2(72, -35), "hit_size": Vector2(108, 28), "knockback": 120.0, "sfx": "foe_rush"},
		 {"anim": "freebite", "damage": 13.0, "use_range": 68.0, "total": 0.72, "hit_from": 0.37, "hit_to": 0.52, "hit_offset": Vector2(48, -14), "hit_size": Vector2(56, 24), "lunge": 210.0, "knockback": 110.0, "sfx": "foe_bite"}])
	# 針ふぐの銛兵：銛でつく・つづけて斬られると ふくらんで針を立てる・針の玉で転がる・空気がぬけて ひっくり返る（すき）
	make_enemy("w2_fishman", "puffer_guard", "res://scripts/enemies/puffer_guard.gd", Vector2(10, -52), Vector2(24, 46),
		{"display_name": "針ふぐの銛兵", "bar_height": 80.0, "max_hp": 118.0, "souls": 125, "power": 1.5, "move_speed": 48.0, "poise_max": 2.5, "hurt_time": 0.3, "attack_cooldown": 1.0, "sight_range": 200.0},
		[{"anim": "thrust", "damage": 15.0, "use_range": 82.0, "total": 0.74, "hit_from": 0.37, "hit_to": 0.52, "hit_offset": Vector2(54, -32), "hit_size": Vector2(70, 22), "lunge": 120.0, "knockback": 150.0, "sfx": "foe_thrust"}])
	# 顔真珠の大貝：光る真珠でさそって はさむ・真珠をはく（打ち返せる）・はねて近づく・殻がとじている間は斬れない
	make_enemy("w2_clam", "pearl_clam", "res://scripts/enemies/pearl_clam.gd", Vector2(4, -52), Vector2(54, 38),
		{"display_name": "顔真珠の大貝", "bar_height": 62.0, "max_hp": 150.0, "souls": 130, "power": 1.5, "move_speed": 0.0, "poise_max": 9.0, "hurt_time": 0.3, "attack_cooldown": 1.0, "sight_range": 230.0},
		[{"anim": "snap", "damage": 18.0, "use_range": 62.0, "total": 0.7, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(38, -24), "hit_size": Vector2(56, 40), "lunge": 170.0, "knockback": 170.0, "sfx": "clang"}])
	# 溺れ首の大ダコ（ボス）：足のたたきつけ（斬り落とせる）・墨の水たまり・床から足・水夫なげ・天井からの落下（第2形態）
	make_enemy("boss_w2_octopus", "drowned_octopus", "res://scripts/enemies/drowned_octopus.gd", Vector2(6, -81), Vector2(58, 84),
		{"display_name": "溺れ首の大ダコ", "boss_id": "great_octopus", "max_hp": 1480.0, "souls": 4800, "power": 1.4, "move_speed": 40.0, "poise_max": 20.0, "attack_cooldown": 1.15, "stagger_time": 2.6,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大ダコは 海の底へ沈んだ", "reward_skill": "", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "bite", "damage": 20.0, "use_range": 92.0, "total": 0.92, "hit_from": 0.43, "hit_to": 0.58, "hit_offset": Vector2(52, -34), "hit_size": Vector2(72, 60), "lunge": 150.0, "knockback": 210.0, "sfx": "foe_bite"}])
	# ここから第2ワールド・ステージ3（沈んだ町）
	# 戸をかかえた水死騎士：扉で守る（斬ると手が出てくる）・強攻撃で はじける・街灯で2種・扉をかまえて突進
	make_enemy("w2_knight", "door_knight", "res://scripts/enemies/door_knight.gd", Vector2(20, -74), Vector2(28, 62),
		{"display_name": "戸をかかえた水死騎士", "bar_height": 88.0, "max_hp": 175.0, "souls": 190, "power": 1.5, "move_speed": 36.0, "poise_max": 5.0, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 220.0},
		[{"anim": "swing", "damage": 15.0, "use_range": 82.0, "total": 0.78, "hit_from": 0.34, "hit_to": 0.5, "hit_offset": Vector2(52, -34), "hit_size": Vector2(76, 60), "lunge": 80.0, "knockback": 160.0, "sfx": "foe_club"},
		 {"anim": "smash", "damage": 21.0, "use_range": 88.0, "total": 1.15, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(58, -28), "hit_size": Vector2(72, 56), "lunge": 90.0, "knockback": 200.0, "sfx": "slam"}])
	# 裂け顔の花嫁人魚：歌で引きよせる（斬ると むせる）・顔を裂いて かみつく・尾で足ばらい
	make_enemy("w2_mermaid", "bride_mermaid", "res://scripts/enemies/bride_mermaid.gd", Vector2(8, -63), Vector2(26, 60),
		{"display_name": "裂け顔の花嫁人魚", "bar_height": 90.0, "max_hp": 105.0, "souls": 150, "power": 1.5, "move_speed": 30.0, "poise_max": 2.5, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 230.0},
		[{"anim": "bite", "damage": 19.0, "use_range": 56.0, "total": 0.8, "hit_from": 0.39, "hit_to": 0.52, "hit_offset": Vector2(38, -40), "hit_size": Vector2(60, 56), "lunge": 130.0, "knockback": 150.0, "unblockable": true, "sfx": "foe_bite"},
		 {"anim": "slap", "damage": 14.0, "use_range": 86.0, "total": 0.8, "hit_from": 0.39, "hit_to": 0.5, "hit_offset": Vector2(56, -11), "hit_size": Vector2(84, 20), "knockback": 170.0, "sfx": "foe_rush"}])
	# 大口の影魚：影にとけて回りこむ・あらわれて のみこみに来る・外すと腹がふくれて動けない
	make_enemy("w2_deepfish", "shadow_gulper", "res://scripts/enemies/shadow_gulper.gd", Vector2(-18, 6), Vector2(48, 36),
		{"display_name": "大口の影魚", "bar_height": 34.0, "max_hp": 78.0, "souls": 110, "power": 1.5, "move_speed": 62.0, "poise_max": 2.0, "hurt_time": 0.35, "flying": true, "sight_range": 200.0, "sight_height": 150.0, "attack_cooldown": 1.4, "leash": 460.0}, [])
	# 百の喉の魔女（ボス）：つめ・音の糸・声のびん・もぐって波・大合唱（第2形態。そのあと声がかれる＝すき）
	make_enemy("boss_w2_witch", "throat_witch", "res://scripts/enemies/throat_witch.gd", Vector2(4, -89), Vector2(44, 92),
		{"display_name": "百の喉の魔女", "boss_id": "mermaid_witch", "max_hp": 1560.0, "souls": 5300, "power": 1.4, "move_speed": 46.0, "poise_max": 18.0, "attack_cooldown": 1.25, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "魔女の歌が やんだ", "reward_skill": "mermaid_breath", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "claw", "damage": 19.0, "use_range": 104.0, "total": 0.85, "hit_from": 0.38, "hit_to": 0.54, "hit_offset": Vector2(66, -42), "hit_size": Vector2(100, 80), "lunge": 130.0, "knockback": 200.0, "sfx": "foe_claw"}])
	# ここから第2ワールド・ステージ4（海底の神殿）
	# 双頭の輪へび：前と後ろの頭で かみつく・輪になって転がる（とびこえる。かべで はねかえり、目が回る）
	make_enemy("w2_serpent", "twin_serpent", "res://scripts/enemies/twin_serpent.gd", Vector2(0, -54), Vector2(54, 44),
		{"display_name": "双頭の輪へび", "bar_height": 86.0, "max_hp": 150.0, "souls": 170, "power": 1.5, "move_speed": 44.0, "poise_max": 3.5, "hurt_time": 0.3, "attack_cooldown": 0.95, "sight_range": 230.0},
		[{"anim": "bite", "damage": 16.0, "use_range": 96.0, "total": 0.75, "hit_from": 0.37, "hit_to": 0.52, "hit_offset": Vector2(72, -28), "hit_size": Vector2(76, 40), "knockback": 150.0, "sfx": "foe_bite"},
		 {"anim": "back", "damage": 16.0, "use_range": 0.0, "total": 0.75, "hit_from": 0.37, "hit_to": 0.52, "hit_offset": Vector2(-72, -28), "hit_size": Vector2(76, 40), "knockback": 150.0, "sfx": "foe_bite"}])
	# 三つ顔の海神像：前を向いた顔で技がきまる（怒り＝たたきつけ、悲しみ＝涙の光、笑い＝とげ）。大技のあと 胸の戸がひらく
	make_enemy("boss_w2_idol", "stone_idol", "res://scripts/enemies/stone_idol.gd", Vector2(2, -98), Vector2(58, 104),
		{"display_name": "三つ顔の海神像", "boss_id": "sea_idol", "max_hp": 1600.0, "souls": 6000, "power": 1.4, "move_speed": 34.0, "poise_max": 24.0, "attack_cooldown": 1.15, "stagger_time": 2.4,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "海神像は くずれおちた", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "sweep", "damage": 19.0, "use_range": 104.0, "total": 0.85, "hit_from": 0.38, "hit_to": 0.54, "hit_offset": Vector2(62, -30), "hit_size": Vector2(112, 60), "lunge": 60.0, "knockback": 220.0, "sfx": "foe_club"}])
	# ここから第2ワールド・ステージ5（深海のさけ目）
	# くじら骨のゴーレム：頭の骨の うでで たたきつけ・のばして かみつく（外すと ささる）・床から あばら骨
	make_enemy("w2_golem", "whale_golem", "res://scripts/enemies/whale_golem.gd", Vector2(30, -90), Vector2(40, 44),
		{"display_name": "くじら骨のゴーレム", "bar_height": 140.0, "max_hp": 210.0, "souls": 230, "power": 1.5, "move_speed": 30.0, "poise_max": 5.0, "hurt_time": 0.5, "attack_cooldown": 1.6, "sight_range": 240.0, "magic_only": false},
		[{"anim": "slam", "damage": 18.0, "use_range": 118.0, "total": 0.95, "hit_from": 0.5, "hit_to": 0.64, "hit_offset": Vector2(82, -28), "hit_size": Vector2(130, 60), "knockback": 130.0, "sfx": "slam"}])
	# 水死火のランタン：魔法でしか傷つかない。火のしずく・火だけになって突きぬける。剣で斬ると 火が吹き消える
	make_enemy("w2_wisp", "drowned_lamp", "res://scripts/enemies/drowned_lamp.gd", Vector2(0, -8), Vector2(30, 44),
		{"display_name": "水死火のランタン", "bar_height": 44.0, "max_hp": 62.0, "souls": 130, "power": 1.5, "move_speed": 54.0, "poise_max": 2.0, "hurt_time": 0.35, "flying": true, "magic_only": true, "aura": 0.0, "sight_range": 210.0, "sight_height": 160.0, "attack_cooldown": 1.4, "leash": 460.0}, [])
	# 迷い灯の大口（ボス）：かみつき・引きよせる灯・とびこみ・のみこんだ灯・まっくらやみ（第2形態。赤くまたたく灯から来る）
	make_enemy("boss_w2_lantern", "abyss_angler", "res://scripts/enemies/abyss_angler.gd", Vector2(24, -104), Vector2(112, 84),
		{"display_name": "迷い灯の大口", "boss_id": "lantern_fish", "max_hp": 1780.0, "souls": 6800, "power": 1.4, "move_speed": 42.0, "poise_max": 22.0, "attack_cooldown": 1.0, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "深海の光が 消えた", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "bite", "damage": 19.0, "use_range": 132.0, "total": 0.86, "hit_from": 0.42, "hit_to": 0.57, "hit_offset": Vector2(88, -30), "hit_size": Vector2(104, 62), "lunge": 90.0, "knockback": 200.0, "sfx": "foe_bite"}])
	# 沈んだ都の王（第2ワールドの最後のボス）：塔の大剣・はじき返すかまえ・潮の剣・町の鐘、第2形態で 水ばしら・大うず
	make_enemy("boss_w2_king", "drowned_king", "res://scripts/enemies/drowned_king.gd", Vector2(24, -111), Vector2(48, 104),
		{"display_name": "沈んだ都の王", "boss_id": "sea_king", "max_hp": 2050.0, "souls": 8500, "power": 1.45, "move_speed": 48.0, "poise_max": 22.0, "attack_cooldown": 1.1, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "海の王は 泡になった", "reward_skill": "parry", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "cut", "damage": 20.0, "use_range": 128.0, "total": 0.86, "hit_from": 0.43, "hit_to": 0.58, "hit_offset": Vector2(84, -40), "hit_size": Vector2(150, 80), "lunge": 90.0, "knockback": 180.0, "sfx": "swing_heavy"},
		 {"anim": "up", "damage": 17.0, "use_range": 0.0, "total": 0.8, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(84, -50), "hit_size": Vector2(140, 96), "lunge": 110.0, "knockback": 200.0, "sfx": "swing_heavy"}])
	# ここから第3ワールド・ステージ1（毒の沼）
	# 背卵のひきがえる：舌で引きよせて かみつく・とびあがって のしかかる・半分をきると 子ガエルを出す
	make_enemy("w3_toad", "brood_toad", "res://scripts/enemies/brood_toad.gd", Vector2(30, -58), Vector2(54, 42),
		{"display_name": "背卵のひきがえる", "bar_height": 82.0, "max_hp": 170.0, "souls": 250, "power": 1.8, "move_speed": 40.0, "poise_max": 3.5, "hurt_time": 0.35, "attack_cooldown": 1.0, "sight_range": 230.0}, [])
	# うで継ぎの沼へび：助けをもとめる手のふり・つかみかかる・もぐって足もとから つき出る（そのあと たおれて攻めどき）
	make_enemy("w3_snake", "arm_serpent", "res://scripts/enemies/arm_serpent.gd", Vector2(30, -63), Vector2(44, 40),
		{"display_name": "うで継ぎの沼へび", "bar_height": 92.0, "max_hp": 115.0, "souls": 220, "power": 1.8, "move_speed": 58.0, "poise_max": 2.5, "hurt_time": 0.35, "attack_cooldown": 1.0, "sight_range": 220.0},
		[{"anim": "strike", "damage": 14.0, "use_range": 118.0, "total": 0.85, "hit_from": 0.38, "hit_to": 0.55, "hit_offset": Vector2(84, -30), "hit_size": Vector2(112, 44), "lunge": 60.0, "knockback": 140.0, "sfx": "foe_claw"}])
	# 菌にのられた兵：きのこの こん棒・胞子の雲・たおすと 頭のきのこが走ってきて はじける
	make_enemy("w3_shroom", "spore_soldier", "res://scripts/enemies/spore_soldier.gd", Vector2(11, -58), Vector2(26, 44),
		{"display_name": "菌にのられた兵", "bar_height": 96.0, "max_hp": 125.0, "souls": 210, "power": 1.8, "move_speed": 36.0, "poise_max": 3.0, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 200.0},
		[{"anim": "club", "damage": 15.0, "use_range": 74.0, "total": 0.95, "hit_from": 0.43, "hit_to": 0.58, "hit_offset": Vector2(48, -30), "hit_size": Vector2(74, 56), "lunge": 50.0, "knockback": 180.0, "sfx": "foe_club"}])
	# 首巣のはち：針をつき出して落ちてくる（外すと ささって攻めどき）・幼虫をはき出す
	make_enemy("w3_wasp", "skull_wasp", "res://scripts/enemies/skull_wasp.gd", Vector2(3, 8), Vector2(38, 44),
		{"display_name": "首巣のはち", "bar_height": 62.0, "max_hp": 80.0, "souls": 190, "power": 1.8, "move_speed": 84.0, "poise_max": 2.0, "hurt_time": 0.35, "flying": true, "sight_range": 220.0, "sight_height": 170.0, "attack_cooldown": 1.7, "leash": 420.0}, [])
	# 村を背おう沼の主（ボス）：前足・舌の女・とびのり・毒の雨・すいこみ・なき声、第2形態で 沼にもぐって足もとから
	make_enemy("boss_w3_toad", "swamp_lord", "res://scripts/enemies/swamp_lord.gd", Vector2(24, -109), Vector2(116, 84),
		{"display_name": "村を背おう沼の主", "boss_id": "swamp_toad", "max_hp": 2250.0, "souls": 9500, "power": 1.6, "move_speed": 36.0, "poise_max": 24.0, "attack_cooldown": 1.0, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "沼の主は 泥に沈んだ", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "claw", "damage": 19.0, "use_range": 122.0, "total": 0.86, "hit_from": 0.43, "hit_to": 0.58, "hit_offset": Vector2(98, -28), "hit_size": Vector2(92, 58), "lunge": 80.0, "knockback": 210.0, "sfx": "foe_claw"}])
	# ここから第3ワールド・ステージ2（根の国）
	# 棺を背おう虫：正面は かたい。角でつきあげる・うしろには死人の手・つっこんで かべに当たると ひっくり返る
	make_enemy("w3_beetle", "coffin_beetle", "res://scripts/enemies/coffin_beetle.gd", Vector2(9, -61), Vector2(70, 44),
		{"display_name": "棺を背おう虫", "bar_height": 88.0, "max_hp": 150.0, "souls": 260, "power": 1.8, "move_speed": 38.0, "poise_max": 5.0, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 230.0, "front_guard": 0.8},
		[{"anim": "toss", "damage": 15.0, "use_range": 88.0, "total": 0.9, "hit_from": 0.43, "hit_to": 0.58, "hit_offset": Vector2(68, -36), "hit_size": Vector2(70, 72), "lunge": 70.0, "knockback": 190.0, "sfx": "foe_rush"}])
	# いばら磔の番人：長いむち・足もとから とげ・いばらのかご（斬ると はじける。待てば しおれて攻めどき）
	make_enemy("w3_thorn", "bramble_warden", "res://scripts/enemies/bramble_warden.gd", Vector2(20, -74), Vector2(36, 46),
		{"display_name": "いばら磔の番人", "bar_height": 118.0, "max_hp": 140.0, "souls": 250, "power": 1.8, "move_speed": 34.0, "poise_max": 3.5, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 230.0},
		[{"anim": "whip", "damage": 14.0, "use_range": 132.0, "total": 0.95, "hit_from": 0.43, "hit_to": 0.6, "hit_offset": Vector2(86, -34), "hit_size": Vector2(124, 60), "knockback": 150.0, "sfx": "foe_rush"}])
	# 泣き顔の蛾：りんぷんをまく・羽の目が光るとき 背を向ける・つかれて おりてくる
	make_enemy("w3_moth", "weeping_moth", "res://scripts/enemies/weeping_moth.gd", Vector2(0, 9), Vector2(40, 46),
		{"display_name": "泣き顔の蛾", "bar_height": 62.0, "max_hp": 85.0, "souls": 200, "power": 1.8, "move_speed": 66.0, "poise_max": 2.0, "hurt_time": 0.35, "flying": true, "sight_range": 220.0, "sight_height": 180.0, "attack_cooldown": 1.5, "leash": 420.0}, [])
	# 根をはむ大虫（ボス）：とびこえて落ちる・はう・立ってかみつく（外すと ささって攻めどき）・根のとげ、第2形態で 2匹に ちぎれる
	make_enemy("boss_w3_worm", "root_worm", "res://scripts/enemies/root_worm.gd", Vector2(16, 0), Vector2(46, 44),
		{"display_name": "根をはむ大虫", "boss_id": "root_worm", "max_hp": 2100.0, "souls": 10000, "power": 1.35, "move_speed": 0.0, "poise_max": 26.0, "attack_cooldown": 1.0, "stagger_time": 2.3, "flying": true,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大虫は 動かなくなった", "reward_skill": "wall_kick"}, [])
	# ここから第3ワールド・ステージ3（こずえ）
	# 子守り花の口：歩かない。首をのばして かみつく・すいこんで のみこむ（ひらいた口に 魔法や飛び道具で むせる）・毒の種
	make_enemy("w3_flower", "lullaby_flower", "res://scripts/enemies/lullaby_flower.gd", Vector2(24, -76), Vector2(44, 46),
		{"display_name": "子守り花の口", "bar_height": 124.0, "max_hp": 150.0, "souls": 260, "power": 1.8, "move_speed": 0.0, "poise_max": 5.0, "hurt_time": 0.35, "attack_cooldown": 1.0, "sight_range": 250.0},
		[{"anim": "bite", "damage": 15.0, "use_range": 112.0, "total": 0.62, "hit_from": 0.38, "hit_to": 0.5, "hit_offset": Vector2(82, -30), "hit_size": Vector2(84, 58), "knockback": 170.0, "sfx": "foe_bite"}])
	# わら人形の魔女：鎌・鎌を投げる・わら人形に くぎを打つ（ころがってよける。斬れば とまる）・木の葉になって うしろへ
	make_enemy("w3_witch", "doll_witch", "res://scripts/enemies/doll_witch.gd", Vector2(6, -64), Vector2(28, 46),
		{"display_name": "わら人形の魔女", "bar_height": 134.0, "max_hp": 115.0, "souls": 270, "power": 1.8, "move_speed": 40.0, "poise_max": 3.0, "hurt_time": 0.35, "attack_cooldown": 1.1, "sight_range": 230.0},
		[{"anim": "slash", "damage": 14.0, "use_range": 62.0, "total": 0.85, "hit_from": 0.43, "hit_to": 0.57, "hit_offset": Vector2(42, -28), "hit_size": Vector2(66, 56), "lunge": 60.0, "knockback": 140.0, "sfx": "swing"}])
	# 小屋を着た大魔女（ボス）：けり・かまどの火・焼き人形・大きな のろい・木の葉おとし、第2形態で 燃えながら かけぬける
	make_enemy("boss_w3_witch", "hut_witch", "res://scripts/enemies/hut_witch.gd", Vector2(13, -86), Vector2(54, 78),
		{"display_name": "小屋を着た大魔女", "boss_id": "forest_witch", "max_hp": 2200.0, "souls": 11000, "power": 1.5, "move_speed": 44.0, "poise_max": 25.0, "attack_cooldown": 1.0, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "魔女は 木の葉になって散った", "reward_skill": "poison_ward", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "kick", "damage": 18.0, "use_range": 96.0, "total": 0.86, "hit_from": 0.3, "hit_to": 0.46, "hit_offset": Vector2(68, -24), "hit_size": Vector2(80, 50), "lunge": 60.0, "knockback": 220.0, "sfx": "foe_claw"}])
	# ここから第3ワールド・ステージ4（うろ）
	# 年輪の盾の番兵：斧（地面にささって攻めどき）・盾でおす・盾は4回たたくと われて、怒って ふりまわす
	make_enemy("w3_guard", "ring_guard", "res://scripts/enemies/ring_guard.gd", Vector2(22, -72), Vector2(38, 46),
		{"display_name": "年輪の盾の番兵", "bar_height": 134.0, "max_hp": 165.0, "souls": 300, "power": 1.8, "move_speed": 42.0, "poise_max": 5.0, "hurt_time": 0.35, "attack_cooldown": 0.9, "sight_range": 230.0},
		[{"anim": "chop", "damage": 17.0, "use_range": 92.0, "total": 0.7, "hit_from": 0.43, "hit_to": 0.57, "hit_offset": Vector2(66, -32), "hit_size": Vector2(72, 68), "lunge": 50.0, "knockback": 200.0, "sfx": "foe_cleaver"},
		 {"anim": "bash", "damage": 12.0, "use_range": 46.0, "total": 0.62, "hit_from": 0.26, "hit_to": 0.38, "hit_offset": Vector2(42, -30), "hit_size": Vector2(50, 50), "lunge": 130.0, "knockback": 240.0, "sfx": "clang"}])
	# みの虫の古木：木のふり・みのの枝をふりまわす・みのを頭の上に落とす（そのあと つかれる）
	make_enemy("w3_treant", "cocoon_tree", "res://scripts/enemies/cocoon_tree.gd", Vector2(20, -76), Vector2(48, 46),
		{"display_name": "みの虫の古木", "bar_height": 150.0, "max_hp": 210.0, "souls": 330, "power": 1.8, "move_speed": 26.0, "poise_max": 7.0, "hurt_time": 0.35, "attack_cooldown": 1.2, "sight_range": 230.0},
		[{"anim": "swing", "damage": 16.0, "use_range": 118.0, "total": 0.95, "hit_from": 0.43, "hit_to": 0.6, "hit_offset": Vector2(84, -34), "hit_size": Vector2(104, 62), "knockback": 220.0, "sfx": "foe_club"}])
	# 霧の子ら：魔法だけ効く。3つに分かれて回り、順番につっこむ（火の芯が本物）・手ではさむ・斬ると ちって うしろに集まる
	make_enemy("w3_mist", "mist_children", "res://scripts/enemies/mist_children.gd", Vector2(4, 6), Vector2(36, 48),
		{"display_name": "霧の子ら", "bar_height": 66.0, "max_hp": 80.0, "souls": 280, "power": 1.8, "move_speed": 62.0, "poise_max": 2.0, "hurt_time": 0.4, "flying": true, "magic_only": true, "sight_range": 220.0, "sight_height": 170.0, "attack_cooldown": 1.5, "leash": 420.0}, [])
	# 糸引きの騎士（ボス）：斬る・振り子・ぐったりのわな・大回り・糸の雨、第2形態は よつんばい（しっぽの大剣・とびかかり・足ばらい・根のとげ）
	make_enemy("boss_w3_knight", "puppet_knight", "res://scripts/enemies/puppet_knight.gd", Vector2(18, -78), Vector2(44, 72),
		{"display_name": "糸引きの騎士", "boss_id": "hollow_knight", "max_hp": 2250.0, "souls": 12000, "power": 1.35, "move_speed": 56.0, "poise_max": 25.0, "attack_cooldown": 1.15, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "騎士は うろへ還った", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 18.0, "use_range": 94.0, "total": 0.85, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(66, -38), "hit_size": Vector2(100, 78), "lunge": 80.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "btail", "damage": 16.0, "use_range": 128.0, "total": 0.85, "hit_from": 0.36, "hit_to": 0.5, "hit_offset": Vector2(92, -28), "hit_size": Vector2(96, 60), "lunge": 40.0, "knockback": 180.0, "sfx": "foe_rush"}])
	# 胞子の女王（ボス）：おうぎ・はね返せる胞子の玉・おじぎ・舞い・妖精の輪、第2形態は 墨にとける（つめ・墨の雨・もぐる）
	make_enemy("boss_w3_queen", "spore_queen", "res://scripts/enemies/spore_queen.gd", Vector2(5, -79), Vector2(40, 84),
		{"display_name": "胞子の女王", "boss_id": "spore_queen", "max_hp": 2300.0, "souls": 13000, "power": 1.3, "move_speed": 52.0, "poise_max": 25.0, "attack_cooldown": 1.3, "stagger_time": 2.3,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "女王は 胞子になって散った", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "fan", "damage": 15.0, "use_range": 88.0, "total": 0.9, "hit_from": 0.32, "hit_to": 0.47, "hit_offset": Vector2(56, -36), "hit_size": Vector2(92, 74), "lunge": 70.0, "knockback": 200.0, "sfx": "foe_rush"}])
	# 大樹の心臓（さいごのボス）：第1形態は動かない。左右の根のこぶを両方つぶすと あばらがひらく。第2形態は あばらを足にして歩く（ダッシュ・はさむ・ふき出す）
	make_enemy("boss_w3_heart", "heart_of_tree", "res://scripts/enemies/heart_of_tree.gd", Vector2(0, -79), Vector2(50, 84),
		{"display_name": "大樹の心臓", "boss_id": "heart_of_tree", "max_hp": 2500.0, "souls": 20000, "power": 1.4, "move_speed": 74.0, "poise_max": 30.0, "attack_cooldown": 1.2, "stagger_time": 2.3, "phase2_ratio": 0.55,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大樹は 静かに眠りについた", "reward_skill": "tree_blessing", "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "swipe", "damage": 16.0, "use_range": 120.0, "total": 1.0, "hit_from": 0.34, "hit_to": 0.5, "hit_offset": Vector2(74, -34), "hit_size": Vector2(110, 70), "lunge": 0.0, "knockback": 200.0, "sfx": "foe_rush"}])
	# ---------- すばやい敵・細身で強い敵（ユーザーの希望。大きい敵が続かないように まぜて置く） ----------
	# 黒羽の刺客（第1ワールド）：かけぬけ斬り・連続斬り・羽のナイフ・消えて うしろから刺す
	make_enemy("assassin", "feather_assassin", "res://scripts/enemies/feather_assassin.gd", Vector2(6, -34), Vector2(14, 34),
		{"display_name": "黒羽の刺客", "bar_height": 62.0, "max_hp": 70.0, "souls": 110, "move_speed": 112.0, "poise_max": 2.0, "hurt_time": 0.3, "attack_cooldown": 0.8, "sight_range": 230.0, "leash": 420.0}, [])
	# 波乗りの双剣士（第2ワールド）：間をずらす連続斬り・受け流し・波のり・とびこみ
	make_enemy("w2_duelist", "surf_duelist", "res://scripts/enemies/surf_duelist.gd", Vector2(8, -38), Vector2(14, 42),
		{"display_name": "波乗りの双剣士", "bar_height": 70.0, "max_hp": 135.0, "souls": 220, "power": 1.4, "move_speed": 66.0, "poise_max": 3.5, "hurt_time": 0.3, "attack_cooldown": 0.8, "sight_range": 240.0, "leash": 420.0}, [])
	# 木の葉の狩人（第3ワールド）：矢・空中からの矢・弓の刃・葉になって消える・分身
	make_enemy("w3_hunter", "leaf_hunter", "res://scripts/enemies/leaf_hunter.gd", Vector2(6, -40), Vector2(14, 40),
		{"display_name": "木の葉の狩人", "bar_height": 74.0, "max_hp": 150.0, "souls": 300, "power": 1.6, "move_speed": 96.0, "poise_max": 3.0, "hurt_time": 0.3, "attack_cooldown": 0.85, "sight_range": 260.0, "leash": 460.0}, [])
	# ---------- 骸骨・オーク・トロールの、第2・第3ワールドの なかま（ユーザーの希望：弱いものをもとに 少しずつ凶悪に）。技は同じスクリプトの rank で強くなる ----------
	# 珊瑚食いの怨骨（W2）・根まといの鬼骨（W3）
	make_enemy("w2_fiend", "coral_fiend", "res://scripts/enemies/skeleton_fiend.gd", Vector2(30, -60), Vector2(12, 40),
		{"rank": 2, "display_name": "珊瑚食いの怨骨", "bar_height": 78.0, "max_hp": 130.0, "souls": 260, "move_speed": 60.0, "poise_max": 3.0, "wake_range": 155.0, "skull_texture": load("res://assets/sprites/coral_skull.png"), "skull_height": 46.0, "revives": 99, "revive_time": 2.0, "attack_cooldown": 0.85, "sight_range": 200.0, "headless_damage": 1.3, "skull_chase": 3.4, "skull_time": 1.7},
		[{"anim": "attack", "damage": 20.0, "use_range": 84.0, "min_range": 26.0, "total": 1.05, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(56, -24), "hit_size": Vector2(72, 46), "lunge": 0.0, "knockback": 160.0, "sfx": "swing_heavy"},
		 {"anim": "attack3", "damage": 17.0, "use_range": 84.0, "min_range": 26.0, "total": 0.75, "hit_from": 0.27, "hit_to": 0.44, "hit_offset": Vector2(52, -34), "hit_size": Vector2(76, 60), "lunge": 40.0, "knockback": 190.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 16.0, "use_range": 30.0, "total": 0.6, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -28), "hit_size": Vector2(28, 32), "lunge": 90.0, "knockback": 120.0, "sfx": "hit"},
		 {"anim": "pounce", "damage": 24.0, "use_range": 170.0, "min_range": 60.0, "total": 9.0, "hit_from": 9.0, "hit_to": 9.0, "knockback": 210.0, "sfx": ""},
		 {"anim": "throw", "damage": 15.0, "use_range": 170.0, "min_range": 70.0, "total": 0.85, "hit_from": 0.62, "hit_to": 0.66, "ranged": true, "sfx": ""}])
	make_enemy("w3_fiend", "root_fiend", "res://scripts/enemies/skeleton_fiend.gd", Vector2(30, -69), Vector2(14, 44),
		{"rank": 3, "display_name": "根まといの鬼骨", "bar_height": 92.0, "max_hp": 175.0, "souls": 380, "power": 1.25, "move_speed": 66.0, "poise_max": 4.0, "wake_range": 165.0, "tunnel_speed": 100.0, "skull_texture": load("res://assets/sprites/root_skull.png"), "skull_height": 52.0, "revives": 99, "revive_time": 2.0, "attack_cooldown": 0.85, "sight_range": 200.0, "headless_damage": 1.3, "skull_chase": 3.4, "skull_time": 1.7},
		[{"anim": "attack", "damage": 20.0, "use_range": 84.0, "min_range": 26.0, "total": 1.05, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(56, -24), "hit_size": Vector2(72, 46), "lunge": 0.0, "knockback": 160.0, "sfx": "swing_heavy"},
		 {"anim": "attack3", "damage": 17.0, "use_range": 84.0, "min_range": 26.0, "total": 0.75, "hit_from": 0.27, "hit_to": 0.44, "hit_offset": Vector2(52, -34), "hit_size": Vector2(76, 60), "lunge": 40.0, "knockback": 190.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 16.0, "use_range": 30.0, "total": 0.6, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -28), "hit_size": Vector2(28, 32), "lunge": 90.0, "knockback": 120.0, "sfx": "hit"},
		 {"anim": "pounce", "damage": 24.0, "use_range": 170.0, "min_range": 60.0, "total": 9.0, "hit_from": 9.0, "hit_to": 9.0, "knockback": 210.0, "sfx": ""},
		 {"anim": "throw", "damage": 15.0, "use_range": 170.0, "min_range": 70.0, "total": 0.85, "hit_from": 0.62, "hit_to": 0.66, "ranged": true, "sfx": ""}])
	# 鮫あごのオーク（W2）・百面のオーク（W3）
	make_enemy("w2_orc", "shark_orc", "res://scripts/enemies/orc.gd", Vector2(15, -53), Vector2(24, 42),
		{"rank": 2, "display_name": "鮫あごのオーク", "bar_height": 78.0, "max_hp": 160.0, "souls": 320, "power": 1.0, "move_speed": 48.0, "poise_max": 4.0, "hurt_time": 0.4, "attack_cooldown": 1.0, "sight_range": 210.0, "hook_wait": 3.5},
		[{"anim": "chop", "damage": 26.0, "use_range": 64.0, "total": 0.74, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(48, -24), "hit_size": Vector2(50, 48), "lunge": 90.0, "knockback": 190.0, "sfx": "foe_cleaver"},
		 {"anim": "swing", "damage": 18.0, "use_range": 66.0, "total": 0.74, "hit_from": 0.42, "hit_to": 0.56, "hit_offset": Vector2(46, -32), "hit_size": Vector2(60, 34), "lunge": 70.0, "knockback": 150.0, "sfx": "foe_cleaver"}])
	make_enemy("w3_orc", "face_orc", "res://scripts/enemies/orc.gd", Vector2(15, -53), Vector2(24, 42),
		{"rank": 3, "display_name": "百面のオーク", "bar_height": 84.0, "max_hp": 210.0, "souls": 460, "power": 1.25, "move_speed": 54.0, "poise_max": 5.0, "hurt_time": 0.4, "attack_cooldown": 0.9, "sight_range": 220.0, "hook_wait": 3.0, "stuck_time": 1.0},
		[{"anim": "chop", "damage": 26.0, "use_range": 64.0, "total": 0.74, "hit_from": 0.5, "hit_to": 0.62, "hit_offset": Vector2(48, -24), "hit_size": Vector2(50, 48), "lunge": 90.0, "knockback": 190.0, "sfx": "foe_cleaver"},
		 {"anim": "swing", "damage": 18.0, "use_range": 66.0, "total": 0.74, "hit_from": 0.42, "hit_to": 0.56, "hit_offset": Vector2(46, -32), "hit_size": Vector2(60, 34), "lunge": 70.0, "knockback": 150.0, "sfx": "foe_cleaver"}])
	# 樽背負いの海トロール（W2）・森を背おうトロール（W3）。とてもしぶとい、ステージに1体だけの敵
	make_enemy("w2_troll", "barrel_troll", "res://scripts/enemies/troll.gd", Vector2(13, -74), Vector2(36, 46),
		{"rank": 2, "display_name": "樽背負いの海トロール", "bar_height": 112.0, "max_hp": 330.0, "souls": 1000, "power": 0.95, "move_speed": 32.0, "poise_max": 10.0, "hurt_time": 0.5, "attack_cooldown": 1.2, "grave_texture": load("res://assets/sprites/troll_barrel.png"), "sight_range": 240.0, "sight_height": 90.0, "projectile": load("res://scenes/props/arrow.tscn"), "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slam", "damage": 38.0, "use_range": 92.0, "total": 0.84, "hit_from": 0.58, "hit_to": 0.7, "hit_offset": Vector2(66, -26), "hit_size": Vector2(76, 52), "lunge": 60.0, "knockback": 260.0, "unblockable": true, "sfx": "foe_club"},
		 {"anim": "sweep", "damage": 26.0, "use_range": 96.0, "total": 0.84, "hit_from": 0.5, "hit_to": 0.64, "hit_offset": Vector2(66, -40), "hit_size": Vector2(92, 40), "lunge": 50.0, "knockback": 230.0, "sfx": "foe_club"}])
	make_enemy("w3_troll", "forest_troll", "res://scripts/enemies/troll.gd", Vector2(13, -74), Vector2(36, 46),
		{"rank": 3, "display_name": "森を背おうトロール", "bar_height": 126.0, "max_hp": 420.0, "souls": 1500, "power": 1.15, "move_speed": 34.0, "poise_max": 11.0, "hurt_time": 0.5, "attack_cooldown": 1.1, "grave_texture": load("res://assets/sprites/troll_rune.png"), "sight_range": 240.0, "sight_height": 90.0, "projectile": load("res://scenes/props/arrow.tscn"), "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slam", "damage": 38.0, "use_range": 92.0, "total": 0.84, "hit_from": 0.58, "hit_to": 0.7, "hit_offset": Vector2(66, -26), "hit_size": Vector2(76, 52), "lunge": 60.0, "knockback": 260.0, "unblockable": true, "sfx": "foe_club"},
		 {"anim": "sweep", "damage": 26.0, "use_range": 96.0, "total": 0.84, "hit_from": 0.5, "hit_to": 0.64, "hit_offset": Vector2(66, -40), "hit_size": Vector2(92, 40), "lunge": 50.0, "knockback": 230.0, "sfx": "foe_club"}])
	# ---------- 魔法を使う敵3種（ユーザーの希望）。1・2・3＝ワールド。rank が上がるほど 技が強くなる ----------
	var off := Vector2(3, -46)
	for w in 3:
		var pre: String = ["", "w2_", "w3_"][w]
		var strong_: float = [1.0, 1.15, 1.08][w]     # ステージの倍率が大きいので、1発は 4〜5回で負けるくらいに
		# 血糸の看護尼：赤い糸で 仲間のHPをもどす。糸か本人を斬ると止まる
		make_enemy(pre + "nurse", "blood_nurse", "res://scripts/enemies/blood_nurse.gd", off, Vector2(14, 42),
			{"rank": w + 1, "display_name": "血糸の看護尼", "bar_height": 66.0, "max_hp": [95.0, 190.0, 215.0][w], "souls": [190, 380, 510][w], "power": strong_, "move_speed": 70.0, "poise_max": 4.0, "hurt_time": 0.35, "attack_cooldown": 0.8, "sight_range": 240.0, "leash": 420.0}, [])
		# 門を背おう召喚士：鈴を鳴らして、そのステージの敵の影を呼ぶ
		make_enemy(pre + "summoner", "gate_summoner", "res://scripts/enemies/gate_summoner.gd", off, Vector2(16, 42),
			{"rank": w + 1, "display_name": "門を背おう召喚士", "bar_height": 74.0, "max_hp": [125.0, 245.0, 280.0][w], "souls": [240, 460, 610][w], "power": strong_, "move_speed": 44.0, "poise_max": 5.0, "hurt_time": 0.4, "attack_cooldown": 0.95, "sight_range": 240.0, "leash": 420.0}, [])
		# 三つ火の魔導師：ワールドごとに 衣と名前と魔法がかわる
		make_enemy(pre + "mage", ["three_fire_mage", "three_fire_sage", "three_fire_king"][w], "res://scripts/enemies/three_fire_mage.gd", off, Vector2(14, 42),
			{"rank": w + 1, "display_name": ["三つ火の魔導師", "三つ火の賢者", "三つ火の大賢者"][w], "bar_height": [80.0, 80.0, 88.0][w], "max_hp": [100.0, 200.0, 230.0][w], "souls": [210, 420, 580][w], "power": strong_, "move_speed": 52.0, "poise_max": 4.0, "hurt_time": 0.4, "attack_cooldown": 1.0, "sight_range": 260.0, "leash": 440.0}, [])
	# 海鳴りの剣聖（第2ワールド「沈んだ町」のわき道の中ボス。2個目のアクセサリーの番人）：居合・四連・受け流し・波の刃・落月・千本
	make_enemy("w2_den_boss", "tide_saint", "res://scripts/enemies/tide_saint.gd", Vector2(16, -44), Vector2(16, 46),
		{"display_name": "海鳴りの剣聖", "bar_height": 92.0, "max_hp": 1150.0, "souls": 5200, "power": 1.45, "move_speed": 52.0, "poise_max": 14.0, "hurt_time": 0.9, "steady_time": 2.5, "attack_cooldown": 0.6, "sight_range": 250.0, "sight_height": 150.0, "leash": 900.0, "wits": 0.9}, [])
