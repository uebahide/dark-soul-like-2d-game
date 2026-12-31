class_name Art
## 絵を名前で読む。2倍の細かさで描いた絵（.tres と .ctex。tools/art/hd.py）があればそれを、なければ .png を使う。
## .ctex は「見かけの大きさ」が書いてあるので、get_size() やコマの切り出しは、もとの大きさのまま。


static func path(n: String) -> String:       # n は「props/torch」のように、assets/ の下の名前
	var p := "res://assets/%s.tres" % n
	return p if ResourceLoader.exists(p) else "res://assets/%s.png" % n


static func tex(n: String) -> Texture2D:
	return load(path(n))
