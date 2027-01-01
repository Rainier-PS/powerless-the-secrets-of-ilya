extends SceneTree

const R = preload("res://scripts/rules.gd")
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", msg)

func run(hero: String, link: bool, pick: int) -> String:
	var s: Dictionary = R.fresh(hero)
	var i := 0
	while i < 20 and not s.has("ending"):
		if link:
			for l in R.story.links:
				R.connect_pair(s, l[0], l[1])
		for p in R.spots_for(s):
			var c: int = int(s.chapter)
			R.resolve(s, p, int(p.puzzle.answer) if p.has("puzzle") else pick)
			if int(s.chapter) != c or s.has("ending"):
				break
		i += 1
	return str(s.get("ending", ""))

func _initialize() -> void:
	R.data()
	for h in ["paedyn", "kai"]:
		check(run(h, true, 0) == "The Truth Revealed", "Truth Revealed for " + h)
		check(run(h, true, 1) == "The Silent Agreement", "Silent Agreement for " + h)
		check(run(h, false, 0) == "The Unfinished Case", "Unfinished Case for " + h)
	check(R.load_state("{") == null, "broken json rejected")
	check(R.load_state('{"v":0}') == null, "wrong version rejected")
	check(R.load_state("") == null, "empty save rejected")
	check(R.load_state('{"v":1,"hero":"x","chapter":0,"clues":[],"links":[],"done":[],"x":0,"y":0}') == null, "bad hero rejected")
	check(R.load_state('{"v":1,"hero":"kai","chapter":99,"clues":[],"links":[],"done":[],"x":0,"y":0}') == null, "bad chapter rejected")
	check(R.load_state('{"v":1,"hero":"kai","chapter":0,"clues":{},"links":[],"done":[],"x":0,"y":0}') == null, "bad clues rejected")
	var s: Dictionary = R.fresh("kai")
	var loaded = R.load_state(JSON.stringify(s))
	check(loaded != null and loaded.hero == "kai" and int(loaded.chapter) == 0 and is_equal_approx(float(loaded.x), 700.0) and is_equal_approx(float(loaded.y), 380.0), "save round trip")
	check(R.resolve(s, R.spots_for(s)[2], 0) == false, "wrong puzzle answer rejected")
	check(R.resolve(s, R.spots_for(s)[2], 1) == true, "right puzzle answer accepted")
	check(R.blocked(580, 720) == true, "river blocks")
	check(R.blocked(430, 595) == false, "bridge is open")
	check(R.blocked(950, 815) == false, "lower bridge is open")
	var bad: Array = []
	for n in R.meta.paths.size():
		var p: Array = R.meta.paths[n]
		var i := 0
		while i < p.size() - 2:
			var dx: float = p[i + 2] - p[i]
			var dy: float = p[i + 3] - p[i + 1]
			var L: float = Vector2(dx, dy).length()
			var d := 0.0
			while d <= L:
				for o in [-10.0, 0.0, 10.0]:
					var x: float = p[i] + dx * d / L - dy / L * o
					var y: float = p[i + 1] + dy * d / L + dx / L * o
					var in_house := false
					for h in R.meta.houses:
						if x > h[0] and x < h[0] + h[2] and y > h[1] and y < h[1] + h[3]:
							in_house = true
							break
					if in_house or R.hit(x, y):
						bad.append("road %d at %d,%d" % [n, int(x), int(y)])
				d += 4.0
			i += 2
	check(bad.is_empty(), "roads clear: " + str(bad.slice(0, 5)))
	var seen: Dictionary = {Vector2i(700, 380): true}
	var q: Array[Vector2i] = [Vector2i(700, 380)]
	var head := 0
	while head < q.size():
		var pt: Vector2i = q[head]
		head += 1
		for d in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
			var np: Vector2i = pt + d
			if not seen.has(np) and not R.hit(np.x, np.y):
				seen[np] = true
				q.append(np)
	var pts: Array = []
	for k in seen.keys():
		pts.append(k)
	var goals: Array = []
	for c in R.story.chapters:
		for p in c.spots:
			goals.append([float(p.at[0]), float(p.at[1])])
	for g in [[700, 330], [990, 310], [715, 575], [1050, 575], [305, 465], [300, 860], [730, 905], [1150, 905]]:
		goals.append([float(g[0]), float(g[1])])
	var unreachable: Array = []
	for g in goals:
		var ok := false
		for pt in pts:
			if Vector2(pt.x - g[0], pt.y - g[1]).length() < 30.0:
				ok = true
				break
		if not ok:
			unreachable.append(g)
	check(unreachable.is_empty(), "all goals reachable: " + str(unreachable))
	if FileAccess.file_exists("res://assets/voice/manifest.json"):
		var man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/manifest.json"))
		var ok_voices := 0
		for k in man.keys():
			if R.voice_key(man[k].who, man[k].text) == k and FileAccess.file_exists("res://assets/voice/%s.mp3" % k):
				ok_voices += 1
		check(ok_voices == man.size() and man.size() > 0, "voice hashes and mp3 files: %d of %d" % [ok_voices, man.size()])
		print("voice files matched: ", ok_voices, " of ", man.size())
	if fails == 0:
		print("ALL RULES TESTS PASSED (placed points: %d)" % pts.size())
	else:
		print("RULES TESTS FAILED: ", fails)
	quit(1 if fails > 0 else 0)
