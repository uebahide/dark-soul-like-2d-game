class_name Finds
## ステージで手に入る物の しるしを描く道具（かがり火へ移動の画面と、ワールドを選ぶ画面が使う）。
## もとの表は Game.stage_finds()。まだ取っていないサブ武器と魔法は、名前も形も出さずに「？」にする。
## 使い方：for g in Finds.group(Game.stage_finds(info)): Finds.draw(c, Vector2(x, y), g)

const LABEL := {"sub": "サブ武器", "spell": "魔法", "chest": "宝箱", "flask": "回復びん", "souls": "残り火", "stone": "技の石碑"}
const SMALL := preload("res://assets/fonts/small.fnt")
const INK := Color(0.03, 0.02, 0.05)

static var _kept := {}      # 読んだ絵は持っておく（持たないと、描いたときに白い四角になる）


## 種類ごとにまとめる：[{"kind", "what"（1つだけのとき）, "all"（全部の数）, "got"（取った数）, "boss"（ボスから）}]。ならびは stage_finds と同じ
static func group(finds: Array) -> Array:
	var out := []
	for f in finds:
		if out.is_empty() or out[-1]["kind"] != f["kind"] or out[-1]["boss"] != f["boss"]:
			out.append({"kind": f["kind"], "what": f["what"], "all": 0, "got": 0, "boss": f["boss"]})
		out[-1]["all"] += 1
		out[-1]["got"] += 1 if f["got"] else 0
	return out


static func pic(path: String) -> Texture2D:
	if not _kept.has(path):
		_kept[path] = load(path) if ResourceLoader.exists(path) else null
	return _kept[path]


## 1つの種類の絵。全部取っていれば本当の絵
static func icon(g: Dictionary) -> Texture2D:
	var done: bool = g["got"] >= g["all"]
	match g["kind"]:
		"sub":
			return pic("res://assets/icons/sub_%s.png" % g["what"]) if done else pic("res://assets/ui/find_sub_big.png")
		"spell":
			return pic("res://assets/icons/spell_%s.png" % g["what"]) if done else pic("res://assets/icons/book.png")
		"chest":
			return pic("res://assets/icons/chest_open.png" if done else "res://assets/icons/chest.png")
		"flask":
			return pic("res://assets/ui/flask.png")
		"souls":
			return pic("res://assets/ui/ember.png")
	return pic("res://assets/ui/find_stone_big.png")


## 24×24 の中に絵を描く。取っていれば少し暗くして ✓、まだなら サブ武器・魔法・石碑に「？」、いくつもあれば 数（1／2）
static func draw(c: CanvasItem, at: Vector2, g: Dictionary, a := 1.0) -> void:
	var tex := icon(g)
	var done: bool = g["got"] >= g["all"]
	if tex != null:
		var dim := 0.62 if done else 1.0
		c.draw_texture(tex, at + ((Vector2(24, 24) - tex.get_size()) * 0.5).floor(), Color(dim, dim, dim, a))
	if done:
		c.draw_texture(pic("res://assets/ui/find_check.png"), at + Vector2(14, 14), Color(1, 1, 1, a))
	elif g["all"] > 1:
		_edge(c, at + Vector2(9, 15), "%d/%d" % [g["got"], g["all"]], Color(1.0, 0.93, 0.7, a))
	elif g["kind"] in ["sub", "spell", "stone"]:
		_edge(c, at + Vector2(15, 14), "？", Color(1.0, 0.93, 0.7, a))
	if g["boss"] and not done:       # ボスからもらえる物は、さがし回らなくていいように「ボス」と書く
		_edge(c, at + Vector2(2, -4), "ボス", Color(1.0, 0.62, 0.3, a))


## 黒いふちつきの小さな字（10ドット）。pos は字の左上
static func _edge(c: CanvasItem, pos: Vector2, s: String, col: Color) -> void:
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		c.draw_string(SMALL, pos + Vector2(0, 10) + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, col.a))
	c.draw_string(SMALL, pos + Vector2(0, 10), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
