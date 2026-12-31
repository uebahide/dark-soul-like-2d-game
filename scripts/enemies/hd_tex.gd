class_name HdTex
extends RefCounted
## 2倍細かく描いた小さな絵（武器・飛ぶ物・部品）を、もとの大きさの絵として使う道具。
## 置く側のスクリプトは、大きさ・位置・コマの切りとりを 1倍の数字のまま書ける

const DENS := 2             ## tools/art/monsters/realistic.py の HD と同じ

static var _made := {}


static func of(tex: Texture2D) -> Texture2D:
	if _made.has(tex):
		return _made[tex]
	var im := tex.get_image()
	if im == null:
		return tex
	if im.is_compressed():
		im.decompress()
	var t := ImageTexture.create_from_image(im)
	t.set_size_override(Vector2i(tex.get_width() / DENS, tex.get_height() / DENS))
	_made[tex] = t
	return t
