extends SceneTree
## 主人公の動きの表（resources/player_frames.tres）だけを作り直す。
## 絵（assets/sprites/player.png）と並び方（tools/sprite_meta.json の "player"）を入れかえた後に使う：
##   godot --headless --path . --import
##   godot --headless --path . -s tools/hero_frames.gd


func _init() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/sprite_meta.json"))["player"]
	var tex: Texture2D = load("res://assets/sprites/player.png")
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in m["anims"]:
		var a: Dictionary = m["anims"][anim]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, bool(a["loop"]))
		for i in int(a["n"]):
			var idx := int(a["start"]) + i
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(idx % int(m["cols"]) * m["w"], idx / int(m["cols"]) * m["h"], m["w"], m["h"])
			sf.add_frame(anim, at)
	print("player_frames: ", ResourceSaver.save(sf, "res://resources/player_frames.tres"), " ", sf.get_animation_names().size(), " anims")
	quit()
