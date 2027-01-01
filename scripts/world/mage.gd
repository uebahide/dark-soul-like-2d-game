class_name Mage
extends Interactable
## 魔導士。かがり火のそばの野営（camp.gd）にいて、話しかけると、魔法を育てる画面が開く。【装備・錬成担当のファイル】
## 絵は立体から作った assets/sprites/camp_mage（tools/art3d/npc.py）と、杖 assets/props/camp_staff（camp3.py）。絵と明かりは、ここで付ける。

const SIZE := Vector2i(80, 90)
const FOOT := 81.5                                  # 絵の中の、地面の高さ
const ANIMS := {"idle": [0, 8, 3.2, true], "grow": [8, 8, 16.0, false]}      # [はじめのコマ, コマ数, 1秒のコマ数, くり返すか]
const STAFF_X := 13.0                               # 杖を立てる所（体の後ろ側へ何ドットか）
static var _frames: SpriteFrames

var face_left := true                               ## 左を向くか（野営では 火のほうを向く）


func _ready() -> void:
	super._ready()
	prompt = "魔導士に 魔法を教わる"
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = frames()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(0, SIZE.y / 2.0 - FOOT)
	s.flip_h = face_left
	s.modulate = Color(0.74, 0.72, 0.8)
	add_child(s)
	s.play("idle")
	var side := 1.0 if face_left else -1.0
	var staff := Sprite2D.new()                     # 地面に立てた杖
	staff.name = "Staff"
	staff.texture = Art.tex("props/camp_staff")
	staff.offset = Vector2(0, -(staff.texture.get_height() / 2.0 - 2.0))
	staff.position = Vector2(STAFF_X * side, 0)
	add_child(staff)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/props/light.png")
	l.color = Color(0.55, 0.65, 1.0)
	l.position = Vector2(STAFF_X * side + 4.0, -37)  # 杖の水晶
	l.texture_scale = 1.0
	l.set_script(preload("res://scripts/world/flicker_light.gd"))
	l.set("base_energy", 0.55)
	add_child(l)


static func frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	_frames = SpriteFrames.new()
	_frames.remove_animation("default")
	var tex: Texture2D = load("res://assets/sprites/camp_mage.tres")      # 道を全部書く（ブラウザ版を作る道具が、使う絵を この字で見つける）
	for a in ANIMS:
		_frames.add_animation(a)
		_frames.set_animation_speed(a, ANIMS[a][2])
		_frames.set_animation_loop(a, ANIMS[a][3])
		for i in range(ANIMS[a][0], ANIMS[a][0] + ANIMS[a][1]):
			var t := AtlasTexture.new()
			t.atlas = tex
			t.region = Rect2(i % 8 * SIZE.x, floori(i / 8.0) * SIZE.y, SIZE.x, SIZE.y)
			_frames.add_frame(a, t)
	return _frames


func interact(_player: Player) -> void:
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/mage_menu.gd"))
	get_tree().current_scene.add_child(menu)
