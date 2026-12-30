class_name Mage
extends Interactable
## 錬成所の魔導士。話しかけると、魔法を育てる画面が開く。【装備・錬成担当のファイル】
## 絵は assets/sprites/mage.png（描くプログラムは tools/art/npc/mage.py）。絵と明かりは、ここで付ける。

const SIZE := Vector2i(96, 106)
const FOOT := 101                                   # 絵の中の、地面の高さ
const ANIMS := {"idle": [0, 8, 7.0, true], "grow": [8, 8, 9.0, false]}      # [はじめのコマ, コマ数, 1秒のコマ数, くり返すか]
static var _frames: SpriteFrames


func _ready() -> void:
	super._ready()
	prompt = "魔導士に 魔法を教わる"
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = frames()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(0, SIZE.y / 2.0 - FOOT)
	s.flip_h = true
	s.modulate = Color(0.92, 0.9, 0.92)
	add_child(s)
	s.play("idle")
	var l := PointLight2D.new()
	l.texture = preload("res://assets/props/light.png")
	l.color = Color(0.55, 0.65, 1.0)
	l.position = Vector2(20, -72)                   # 杖の水晶
	l.texture_scale = 1.3
	l.set_script(preload("res://scripts/world/flicker_light.gd"))
	l.set("base_energy", 0.55)
	add_child(l)


static func frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	_frames = SpriteFrames.new()
	_frames.remove_animation("default")
	var tex: Texture2D = load("res://assets/sprites/mage.png")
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
