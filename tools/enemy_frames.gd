extends SceneTree
## 名前を書いた敵の動きの表（resources/<名前>_frames.tres）だけを作り直す。全部を作り直す builder より速い。
## 絵（assets/sprites/<名前>.png）と tools/sprite_meta.json を書きかえた後に：
##   godot --headless --path . --import
##   godot --headless --path . -s tools/enemy_frames.gd -- bone_digger bone_digger_l


func _init() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/sprite_meta.json"))
	for n in OS.get_cmdline_user_args():
		var m: Dictionary = meta[n]
		var tex: Texture2D = load("res://assets/sprites/%s.png" % n)
		if tex == null:
			push_error("絵が読めないので、表は書きかえない: " + n)      # 絵を書いている途中に --import すると、こわれたまま おぼえてしまう（.import の valid=false を消して読みこみ直す）
			continue
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		for anim in m["anims"]:
			var a: Dictionary = m["anims"][anim]
			sf.add_animation(anim)
			sf.set_animation_speed(anim, a["fps"])
			sf.set_animation_loop(anim, bool(a["loop"]))
			for i in int(a["n"]):
				var r: Array = m["rects"][int(a["start"]) + i]
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(r[0], r[1], r[2], r[3])
				at.margin = Rect2(r[4], r[5], m["w"] - r[2], m["h"] - r[3])
				sf.add_frame(anim, at)
		print(n, ": ", error_string(ResourceSaver.save(sf, "res://resources/%s_frames.tres" % n)), " ", sf.get_animation_names().size(), " anims")
	quit()
