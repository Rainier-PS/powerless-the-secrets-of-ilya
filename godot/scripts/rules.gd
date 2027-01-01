class_name Rules

const RIVER := [
	[545.0, 455.0], [430.0, 562.0], [430.0, 628.0], [470.0, 668.0], [580.0, 720.0],
	[720.0, 750.0], [850.0, 795.0], [950.0, 815.0], [1010.0, 775.0],
]

static var story: Dictionary = {}
static var lines: Dictionary = {}
static var meta: Dictionary = {}
static var _grid: Dictionary = {}

static func data() -> void:
	if not story.is_empty():
		return
	story = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/manifest.json"))

static func fresh(hero: String) -> Dictionary:
	return {"v": 1, "hero": hero, "chapter": 0, "clues": [], "links": [], "done": [], "x": 700.0, "y": 380.0}

static func spots_for(s: Dictionary) -> Array:
	data()
	var out: Array = []
	for p in story.chapters[int(s.chapter)].spots:
		if not p.has("only") or p.only == s.hero:
			out.append(p)
	return out

static func resolve(s: Dictionary, p: Dictionary, pick: int = -1) -> bool:
	data()
	if s.has("ending") and s.ending != "":
		return false
	if p.has("puzzle") and pick != int(p.puzzle.answer):
		return false
	if not s.done.has(p.id):
		s.done.append(p.id)
	if p.has("clue") and not s.clues.has(p.clue):
		s.clues.append(p.clue)
	if p.id == "t":
		if s.links.size() < 3:
			s["ending"] = "The Unfinished Case"
		elif pick == 0:
			s["ending"] = "The Truth Revealed"
		else:
			s["ending"] = "The Silent Agreement"
		return true
	var c: Dictionary = story.chapters[int(s.chapter)]
	var all_need := true
	for n in c.need:
		if not s.clues.has(n):
			all_need = false
	if all_need and (int(s.chapter) != 2 or s.done.has("w")):
		s.chapter = int(s.chapter) + 1
	return true

static func connect_pair(s: Dictionary, a: String, b: String) -> bool:
	data()
	var idx := -1
	for i in story.links.size():
		var l = story.links[i]
		if (l[0] == a and l[1] == b) or (l[0] == b and l[1] == a):
			idx = i
			break
	if idx < 0 or not s.clues.has(a) or not s.clues.has(b):
		return false
	if not s.links.has(idx):
		s.links.append(idx)
	return true

static func blocked(x: float, y: float) -> bool:
	if x < 30.0 or y < 30.0 or x > 1370.0 or y > 1090.0:
		return true
	if (absf(x - 430.0) < 48.0 and absf(y - 590.0) < 20.0) or Vector2(x - 950.0, y - 815.0).length() < 45.0:
		return false
	for i in range(1, RIVER.size()):
		var a = RIVER[i - 1]
		var b = RIVER[i]
		var dx: float = b[0] - a[0]
		var dy: float = b[1] - a[1]
		var t: float = clampf(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
		if Vector2(x - a[0] - t * dx, y - a[1] - t * dy).length() < 20.0:
			return true
	return false

static func _build_grid() -> void:
	data()
	_grid.clear()
	for q in meta.solids:
		var l: float = q[0]
		var t: float = q[1]
		var w: float = q[2]
		var h: float = q[3]
		var i0 := int(floor((l - 6.0) / 64.0))
		var i1 := int(floor((l + w + 6.0) / 64.0))
		var j0 := int(floor((t - 12.0) / 64.0))
		var j1 := int(floor((t + h) / 64.0))
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				var k := "%d,%d" % [i, j]
				if _grid.has(k):
					_grid[k].append(q)
				else:
					_grid[k] = [q]

static func hit(x: float, y: float) -> bool:
	data()
	if _grid.is_empty():
		_build_grid()
	if blocked(x, y):
		return true
	var k := "%d,%d" % [int(floor(x / 64.0)), int(floor(y / 64.0))]
	if not _grid.has(k):
		return false
	for q in _grid[k]:
		if x > q[0] - 5.0 and x < q[0] + q[2] + 5.0 and y + 11.0 > q[1] and y + 7.0 < q[1] + q[3]:
			return true
	return false

static func load_state(raw: String) -> Variant:
	data()
	if raw == null or raw.strip_edges() == "":
		return null
	var json := JSON.new()
	if json.parse(raw) != OK:
		return null
	var s = json.data
	if typeof(s) != TYPE_DICTIONARY:
		return null
	if not s.has("v") or not _is_num(s.v) or float(s.v) != 1.0:
		return null
	if not s.has("hero") or not (s.hero == "kai" or s.hero == "paedyn"):
		return null
	if not s.has("chapter") or not _is_num(s.chapter):
		return null
	if int(s.chapter) != float(s.chapter) or float(s.chapter) < 0.0 or int(s.chapter) >= story.chapters.size():
		return null
	for k in ["clues", "links", "done"]:
		if not s.has(k) or typeof(s[k]) != TYPE_ARRAY:
			return null
	if not s.has("x") or not s.has("y") or not _is_num(s.x) or not _is_num(s.y):
		return null
	if not is_finite(float(s.x)) or not is_finite(float(s.y)):
		return null
	return s

static func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

static func walk(p: Array, f: Callable, st: float = 5.0) -> void:
	for i in range(0, p.size() - 2, 2):
		var n: float = Vector2(p[i + 2] - p[i], p[i + 3] - p[i + 1]).length() / st
		var k := 0.0
		while k <= n:
			f.call(float(p[i]) + (float(p[i + 2]) - float(p[i])) * k / n, float(p[i + 1]) + (float(p[i + 3]) - float(p[i + 1])) * k / n)
			k += 1.0

static func wet(x: float, y: float) -> float:
	data()
	var st := [minf(Vector2(x - 155.0, y - 570.0).length() / 2.0, minf(Vector2(x - 715.0, y - 498.0).length(), Vector2(x - 990.0, y - 258.0).length()))]
	for p in meta.rivers:
		walk(p, func(a, b): st[0] = minf(st[0], Vector2(a - x, b - y).length()), 20.0)
	return maxf(0.0, 1.0 - st[0] / 150.0)

static func base36(n: int) -> String:
	const D := "0123456789abcdefghijklmnopqrstuvwxyz"
	if n == 0:
		return "0"
	var out := ""
	while n > 0:
		out = D[n % 36] + out
		n = int(n / 36)
	return out

static func voice_key(who: String, text: String) -> String:
	var h: int = 2166136261
	var s: String = who + "|" + text
	for i in s.length():
		h = ((h ^ s.unicode_at(i)) * 16777619) & 0xFFFFFFFF
	return base36(h)
