class_name WorldView
extends Control

const W := 1402.0
const H := 1122.0
const WHO := {"g": "guard", "m": "shop", "a": "adena", "s": "elara", "w": "kai", "o": "elara", "k": "kitt", "t": "voss"}
const ARROW_PTS := [Vector2(20, 0), Vector2(-6, -14), Vector2(-1, -4), Vector2(-16, -6), Vector2(-10, 0), Vector2(-16, 6), Vector2(-1, 4), Vector2(-6, 14)]
const HEAD_PTS := [Vector2(14, 0), Vector2(-1, -7), Vector2(3, 0), Vector2(-1, 7)]

var game
var map_tex: Texture2D
var map_q := 4.0
var cloud_tex: Texture2D
var glow_tex: Texture2D
var shade_tex: Texture2D
var puff_tex: Texture2D
var tex_cache: Dictionary = {}
var drops: Array = []
var T := 0.0
var unit := 4.0
var cam := Vector2(700.0, 380.0)
var face := 0
var flip := false
var moving := false
var step_t := 0.0
var amb_t := 0.0
var goal = null
var ptr = null
var tptr = null
var pin_hits: Array = []
var shown := ""
var near_id := ""
var _spots_cache: Array = []
var _last_size: Vector2 = Vector2.ZERO
var overview_mode := true
var active := false
var ov_p := 0.0
var fill_height := false
var suspended := false
var glow_layer: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mobile := OS.has_feature("mobile") or OS.has_feature("web")
	map_tex = load("res://assets/art/map_mobile.png" if mobile else "res://assets/art/map.png")
	map_q = 2.0 if mobile else 4.0
	cloud_tex = load("res://assets/art/clouds.png")
	glow_tex = _soft(Color(1.0, 0.769, 0.431), 0.55)
	shade_tex = _soft(Color(20.0 / 255.0, 14.0 / 255.0, 34.0 / 255.0), 0.3)
	puff_tex = _soft(Color(214.0 / 255.0, 206.0 / 255.0, 212.0 / 255.0), 0.5)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer = Control.new()
	glow_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_layer.material = add_mat
	add_child(glow_layer)
	glow_layer.draw.connect(_draw_glow)
	Rules.data()
	for p in Rules.meta.rivers:
		var i := 0
		while i < p.size() - 2:
			var dx: float = p[i + 2] - p[i]
			var dy: float = p[i + 3] - p[i + 1]
			var L: float = Vector2(dx, dy).length()
			var n: int = int(L / 12.0)
			for k in n:
				drops.append([float(p[i]), float(p[i + 1]), dx, dy, L, float((k * 37 + i * 11) % 25 - 12), float(k) / float(n)])
			i += 2
	unit = _calc_unit()

func _calc_unit() -> float:
	var m: float = minf(maxf(size.x, 1.0), maxf(size.y, 1.0))
	return 2.0 * maxf(2.0, round(m / 450.0))

func _soft(c: Color, a: float) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(c.r, c.g, c.b, a))
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	return gt

func _sprite(id: String, d: int, f: int) -> Texture2D:
	var k := "%s_%d_%d" % [id, d, f]
	if not tex_cache.has(k):
		tex_cache[k] = load("res://assets/art/sprite_%s_%d_%d.png" % [id, d, f])
	return tex_cache[k]

func screen_to_world(p: Vector2) -> Vector2:
	return cam + (p - size * 0.5) / unit

func active_spots() -> Array:
	if game == null or game.s.is_empty():
		return []
	if game.s.has("ending") and game.s.ending != "":
		return []
	return Rules.spots_for(game.s)

func _gui_input(event: InputEvent) -> void:
	if overview_mode or not active or game == null or not game.playing_state() or game.busy():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			for p in pin_hits:
				if p.pos.distance_to(st.position) < 24.0:
					shown = "" if shown == p.id else p.id
					game.synth.sfx_ui()
					return
			goal = null
			tptr = {"ox": st.position.x, "oy": st.position.y, "x": st.position.x, "y": st.position.y}
		elif tptr != null:
			if Vector2(st.position.x - tptr.ox, st.position.y - tptr.oy).length() < 10.0:
				goal = screen_to_world(st.position)
			tptr = null
		return
	if event is InputEventScreenDrag:
		if tptr != null:
			tptr.x = event.position.x
			tptr.y = event.position.y
		return
	if event is InputEventMouseButton:
		if event.device == -1:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				for p in pin_hits:
					if p.pos.distance_to(event.position) < 24.0:
						shown = "" if shown == p.id else p.id
						game.synth.sfx_ui()
						return
				goal = null
				ptr = {"x": event.position.x, "y": event.position.y}
				accept_event()
			else:
				ptr = null
	elif event is InputEventMouseMotion and ptr != null:
		ptr.x = event.position.x
		ptr.y = event.position.y

func _clamp_cam(v: float, view: float, m: float) -> float:
	if view > m:
		return m * 0.5
	return clampf(v, view * 0.5, m - view * 0.5)

func _process(delta: float) -> void:
	if not visible:
		return
	if suspended:
		return
	if game != null and game.paused and game.playing_state() and not overview_mode:
		return
	T += minf(delta, 0.05) * 1000.0
	var nu := unit
	if size.x != _last_size.x or size.y != _last_size.y:
		nu = _calc_unit()
		_last_size = size
		if absf(nu - unit) > 0.001:
			unit = nu
	if overview_mode:
		glow_layer.visible = false
		queue_redraw()
		return
	if not active or game == null or game.s.is_empty() or not game.playing_state():
		glow_layer.visible = false
		return
	var s: Dictionary = game.s
	var dt: float = minf(50.0, delta * 1000.0)
	var busy: bool = game.busy()
	var dx := 0.0
	var dy := 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dx += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dx -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dy += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dy -= 1.0
	if dx != 0.0 or dy != 0.0:
		goal = null
	if goal != null and ptr == null and tptr == null:
		var gx: float = goal.x - float(s.x)
		var gy: float = goal.y - float(s.y)
		if Vector2(gx, gy).length() < 3.0:
			goal = null
		else:
			dx = gx
			dy = gy
	if tptr != null and dx == 0.0 and dy == 0.0:
		var jx: float = float(tptr.x) - float(tptr.ox)
		var jy: float = float(tptr.y) - float(tptr.oy)
		if Vector2(jx, jy).length() > 8.0:
			dx = jx
			dy = jy
	if ptr != null and dx == 0.0 and dy == 0.0 and not busy:
		var wp: Vector2 = screen_to_world(Vector2(ptr.x, ptr.y))
		var mx: float = wp.x - float(s.x)
		var my: float = wp.y - float(s.y)
		if Vector2(mx, my).length() > 8.0:
			dx = mx
			dy = my
	var len: float = Vector2(dx, dy).length()
	moving = len > 0.0 and not busy
	if moving:
		var v: float = dt * 0.11 / len
		var stuck: bool = Rules.hit(s.x, s.y)
		if stuck or not Rules.hit(s.x + dx * v, s.y):
			s.x = float(s.x) + dx * v
		if stuck or not Rules.hit(s.x, s.y + dy * v):
			s.y = float(s.y) + dy * v
		if goal != null and Rules.hit(s.x + dx * v, s.y) and Rules.hit(s.x, s.y + dy * v):
			goal = null
		face = 2 if absf(dx) > absf(dy) else (1 if dy < 0.0 else 0)
		flip = face == 2 and dx < 0.0
		step_t += dt
		if step_t > 290.0:
			step_t = 0.0
			var surf := "grass"
			if Vector2(s.x - 430.0, s.y - 595.0).length() < 45.0 or Vector2(s.x - 950.0, s.y - 815.0).length() < 45.0:
				surf = "wood"
			elif s.x > 555.0 and s.x < 875.0 and s.y > 260.0 and s.y < 620.0:
				surf = "stone"
			game.synth.sfx_step(surf)
	var vw: float = size.x / unit
	var vh: float = size.y / unit
	var ease: float = 1.0 - pow(0.88, dt / 16.0)
	cam.x = _clamp_cam(cam.x + (float(s.x) - cam.x) * ease, vw, W)
	cam.y = _clamp_cam(cam.y + (float(s.y) - cam.y) * ease, vh, H)
	var spots_arr := active_spots()
	_spots_cache = spots_arr
	var nid := ""
	for q in spots_arr:
		if Vector2(q.at[0] - float(s.x), q.at[1] - float(s.y)).length() < 40.0:
			nid = q.id
	if nid != near_id:
		near_id = nid
		game.near_changed()
	amb_t += dt
	if amb_t > 250.0:
		amb_t = 0.0
		var x: float = s.x
		var y: float = s.y
		var leaf: bool = x < 470.0 and y < 660.0
		var z := "field"
		if leaf:
			z = "forest"
		elif y < 380.0 and x > 860.0 and x < 1120.0:
			z = "garden"
		elif (y < 380.0 and x > 480.0 and x < 880.0) or (x > 1030.0 and y > 640.0):
			z = "palace"
		elif x > 540.0 and x < 890.0 and y > 390.0 and y < 630.0:
			z = "market"
		elif x > 580.0 and x < 880.0 and y > 760.0:
			z = "cave"
		elif x < 460.0 and y > 660.0:
			z = "ruin"
		game.synth.set_key(int(s.chapter))
		game.synth.ambience(z, Rules.wet(x, y))
	queue_redraw()
	glow_layer.visible = game.effects
	if game.effects:
		glow_layer.queue_redraw()

func _draw_glow() -> void:
	if overview_mode or game == null or not game.playing_state() or not game.effects:
		return
	if not game.effects:
		return
	var ox: float = round(size.x * 0.5 - cam.x * unit)
	var oy: float = round(size.y * 0.5 - cam.y * unit)
	var vw: float = size.x / unit
	var vh: float = size.y / unit
	var x0: float = -ox / unit
	var y0: float = -oy / unit
	for l in Rules.meta.lamps:
		var lx: float = l[0]
		var ly: float = l[1]
		if not _seen(lx, ly, x0, y0, vw, vh, 40.0):
			continue
		var r: float = 44.0 + sin(T / 130.0 + lx) * 3.0 + sin(T / 47.0 + ly) * 2.0
		var sx: float = ox + (lx - r * 0.5) * unit
		var sy: float = oy + (ly - r * 0.5) * unit
		glow_layer.draw_texture_rect(glow_tex, Rect2(sx, sy, r * unit, r * unit), false, Color(1, 1, 1, 0.7))

func _draw() -> void:
	if overview_mode or game == null:
		_draw_overview()
		return
	if not game.playing_state():
		return
	var s: Dictionary = game.s
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0, 0, w, h), Color("#1d1620"))
	var ox: float = round(w * 0.5 - cam.x * unit)
	var oy: float = round(h * 0.5 - cam.y * unit)
	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(unit, unit))
	var vw: float = w / unit
	var vh: float = h / unit
	var x0: float = -ox / unit
	var y0: float = -oy / unit
	var sx: float = maxf(0.0, x0)
	var sy: float = maxf(0.0, y0)
	var sw: float = minf(W - sx, vw + 2.0)
	var sh: float = minf(H - sy, vh + 2.0)
	if sw > 0.0 and sh > 0.0:
		draw_texture_rect_region(map_tex, Rect2(sx, sy, sw, sh), Rect2(sx * map_q, sy * map_q, sw * map_q, sh * map_q))
	var effects: bool = game.effects
	var leaf: bool = float(s.x) < 470.0 and float(s.y) < 660.0
	if effects:
		var drop_col := Color("#cfe8ee")
		drop_col.a = 0.65
		var seg := PackedVector2Array()
		for d in drops:
			var L: float = d[4]
			var u: float = fposmod(float(d[6]) + T * 0.02 / L, 1.0)
			var x: float = float(d[0]) + float(d[2]) * u - float(d[3]) / L * float(d[5])
			var y: float = float(d[1]) + float(d[3]) * u + float(d[2]) / L * float(d[5])
			if _seen(x, y, x0, y0, vw, vh) and (absf(x - 430.0) > 42.0 or absf(y - 595.0) > 36.0) and Vector2(x - 950.0, y - 815.0).length() > 52.0:
				var o5: float = absf(float(d[5]))
				var k: float = 4.0 + fmod(o5, 4.0)
				seg.append(Vector2(x, y))
				seg.append(Vector2(x + float(d[2]) / L * k, y + float(d[3]) / L * k))
		if seg.size() > 0:
			draw_multiline(seg, drop_col, 1.0)
		if _seen(155.0, 540.0, x0, y0, vw, vh, 90.0):
			var wf := Color("#d9eef4")
			for i in 34:
				var rx: float = 139.0 + fposmod(float(i) * 13.0, 40.0)
				var ry: float = 479.0 + fposmod(T * 0.09 + float(i) * 31.0, 92.0)
				draw_rect(Rect2(rx, ry, 1.5, 10.0), wf)
			for i in 14:
				var u: float = fposmod(T / 700.0 + float(i) / 14.0, 1.0)
				var c := wf
				c.a = 1.0 - u
				draw_circle(Vector2(136.0 + fposmod(float(i) * 17.0, 42.0), 576.0 + u * 14.0), 1.5 + u * 3.0, c)
		for fp in [[990.0, 258.0], [715.0, 498.0]]:
			if _seen(fp[0], fp[1], x0, y0, vw, vh, 70.0):
				var fc := Color("#e4f6fa")
				for i in 30:
					var u: float = fposmod(T / 900.0 + float(i) / 30.0, 1.0)
					var sgn: float = 1.0 if i % 2 else -1.0
					draw_rect(Rect2(fp[0] + sgn * u * (12.0 + float(i % 3) * 5.0), fp[1] - 60.0 - u * 18.0 + u * u * 76.0, 1.8, 2.6), fc)
				var u2: float = fposmod(T / 1200.0, 1.0)
				var rc := fc
				rc.a = 1.0 - u2
				_ring(Vector2(fp[0], fp[1]), 10.0 + u2 * 18.0, 6.0 + u2 * 11.0, rc, 1.0)
	var active_list: Array = _spots_cache
	if active_list.is_empty() and game != null and not game.s.is_empty():
		active_list = active_spots()
		_spots_cache = active_list
	var people: Array = []
	var frame: int = (1 + int(T / 150.0) % 2) if moving else 0
	people.append({"sy": float(s.y), "id": s.hero, "x": float(s.x), "y": float(s.y), "d": face, "f": frame, "mirror": flip})
	for q in active_list:
		var id: String = WHO.get(q.id, "")
		if id != "" and not (q.id == "w" and s.hero == "kai"):
			var x: float = float(q.at[0]) + 20.0
			var y: float = float(q.at[1])
			if _seen(x, y, x0, y0, vw, vh):
				people.append({"sy": y, "id": id, "x": x, "y": y + sin(T / 600.0 + x) * 0.5, "d": 0, "f": 0, "mirror": false})
	for g in [[565.0, 432.0, 665.0], [1000.0, 430.0, 840.0]]:
		var u: float = fposmod(T / 6000.0, 2.0)
		var gx: float = g[0] + (g[2] - g[0]) * (u if u < 1.0 else 2.0 - u)
		var gy: float = g[1]
		if _seen(gx, gy, x0, y0, vw, vh):
			people.append({"sy": gy, "id": "guard", "x": gx, "y": gy, "d": 2, "f": 1 + int(T / 220.0) % 2, "mirror": (g[2] < g[0]) == (u < 1.0)})
	people.sort_custom(func(a, b): return a.sy < b.sy)
	for p in people:
		_actor(p.id, p.x, p.y, p.d, p.f, p.mirror)
	if effects:
		for c in Rules.meta.chim:
			var cx: float = c[0]
			var cy: float = c[1]
			if _seen(cx, cy, x0, y0, vw, vh, 50.0):
				for i in 4:
					var u: float = fposmod(T / 3200.0 + float(i) / 4.0 + cx * 0.01, 1.0)
					var r: float = 5.0 + u * 12.0
					draw_texture_rect(puff_tex, Rect2(cx - r * 0.5 + u * 14.0, cy - u * 34.0 - r * 0.5, r, r), false, Color(1, 1, 1, 1.0 - u))
		for i in 6:
			var cx2: float = fposmod(float(i) * 310.0 + T * 0.009, 1800.0) - 300.0
			var cy2: float = float((i * 227) % 1100)
			if _seen(cx2 + 150.0, cy2 + 90.0, x0, y0, vw, vh, 220.0):
				draw_texture_rect(shade_tex, Rect2(cx2, cy2, 300.0, 180.0), false)
		for i in 28:
			var mx: float = x0 + fposmod(float(i) * 137.5 + T * (0.012 if leaf else 0.005) - x0, vw)
			var my: float = y0 + fposmod(float(i) * 89.7 + T * (0.016 if leaf else -0.004) - y0, vh)
			var mc: Color = (Color("#b59a54") if i % 2 else Color("#7f9457")) if leaf else Color("#ffe2a0")
			mc.a = 0.35 + 0.5 * absf(sin(T / 700.0 + float(i)))
			draw_rect(Rect2(mx + sin(T / 500.0 + float(i)) * 3.0, my, 2.5 if leaf else 1.0, 1.0), mc)
		for i in 5:
			var wx: float = fposmod(T * 0.035 + float(i) * 14.0 + float(i % 2) * 6.0, 2200.0) - 200.0
			var wy: float = 250.0 + float(i) * 9.0 + sin(T / 900.0) * 30.0
			var f: float = sin(T / 110.0 + float(i)) * 2.0
			if _seen(wx, wy, x0, y0, vw, vh):
				draw_line(Vector2(wx - 3.0, wy - f), Vector2(wx, wy), Color("#241a26"), 1.0)
				draw_line(Vector2(wx, wy), Vector2(wx + 3.0, wy - f), Color("#241a26"), 1.0)
	var used: Array = []
	pin_hits = []
	for q in active_list:
		var x: float = float(q.at[0])
		var y: float = float(q.at[1])
		var by: float = y - 22.0 + sin(T / 300.0)
		var done: bool = s.done.has(q.id)
		if not done:
			var dark := Color("#241a26")
			var gold := Color("#ffd36b")
			_tri(Vector2(x - 3.0, by), Vector2(x, by - 4.5), Vector2(x + 3.0, by), dark)
			_tri(Vector2(x - 3.0, by), Vector2(x, by + 4.5), Vector2(x + 3.0, by), dark)
			_tri(Vector2(x - 2.0, by), Vector2(x, by - 3.0), Vector2(x + 2.0, by), gold)
			_tri(Vector2(x - 2.0, by), Vector2(x, by + 3.0), Vector2(x + 2.0, by), gold)
			var rc := gold
			rc.a = 0.4 + 0.3 * sin(T / 300.0)
			_ring(Vector2(x, y + 10.0), 9.0 + sin(T / 300.0), 3.5, rc, 1.0)
		var dist: float = Vector2(x - float(s.x), y - float(s.y)).length()
		if dist >= 40.0 and game.arrows and not done and not game.busy() and dist > 130.0:
			_wayfinder(q, used, x0, y0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tptr != null:
		var jx: float = float(tptr.x) - float(tptr.ox)
		var jy: float = float(tptr.y) - float(tptr.oy)
		if Vector2(jx, jy).length() > 10.0:
			var org := Vector2(tptr.ox, tptr.oy)
			draw_arc(org, 48.0, 0.0, TAU, 32, Color("#eadfce"), 2.0)
			var dirv := Vector2(jx, jy).normalized()
			var rr: float = minf(40.0, Vector2(jx, jy).length())
			var kc := Color("#eadfce")
			kc.a = 0.53
			draw_circle(org + dirv * rr, 18.0, kc)

func _seen(x: float, y: float, x0: float, y0: float, vw: float, vh: float, m: float = 30.0) -> bool:
	return x > x0 - m and x < x0 + vw + m and y > y0 - m and y < y0 + vh + m

func _ring(c: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a: float = TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, width, true)

func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), col)

func _actor(id: String, x: float, y: float, d: int, f: int, mirror: bool) -> void:
	var tex: Texture2D = _sprite(id, d, f)
	if tex == null:
		return
	if mirror:
		draw_texture_rect(tex, Rect2(x - 8.0, y - 11.5, -16.0, 23.0), false)
	else:
		draw_texture_rect(tex, Rect2(x - 8.0, y - 11.5, 16.0, 23.0), false)

func _wayfinder(q: Dictionary, used: Array, _x0: float, _y0: float) -> void:
	var s: Dictionary = game.s
	var w: float = size.x
	var h: float = size.y
	var hx: float = (float(s.x) - cam.x) * unit + w * 0.5
	var hy: float = (float(s.y) - cam.y) * unit + h * 0.5
	var a: float = atan2(float(q.at[1]) - float(s.y), float(q.at[0]) - float(s.x))
	var near_count := 0
	for u in used:
		if absf(atan2(sin(a - float(u)), cos(a - float(u)))) < 0.6:
			near_count += 1
	var r: float = 68.0 + 24.0 * near_count + sin(T / 220.0) * 3.0
	used.append(a)
	var ax: float = hx + cos(a) * r
	var ay: float = hy + sin(a) * r
	pin_hits.append({"pos": Vector2(ax, ay), "id": q.id})
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var outline := PackedVector2Array()
	var fillp := PackedVector2Array()
	for p in ARROW_PTS:
		var rp: Vector2 = p.rotated(a) * 0.6
		outline.append(Vector2(ax, ay) + rp)
		fillp.append(Vector2(ax, ay) + p.rotated(a) * 0.55)
	outline.append(outline[0])
	var dark := Color("#3b2414")
	dark.a = 0.55
	draw_polyline(outline, dark, 4.0, true)
	draw_colored_polygon(fillp, Color("#f3e4c2"))
	var headp := PackedVector2Array()
	for p in HEAD_PTS:
		headp.append(Vector2(ax, ay) + p.rotated(a) * 0.6)
	draw_colored_polygon(headp, Color("#b8862f"))
	if shown == q.id:
		var font: Font = UiKit.font("bold")
		var text: String = "✦ " + str(q.name)
		var tsize: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var tw: float = tsize * 0.5 + 9.0
		var tx: float = clampf(hx + cos(a) * (r + 28.0 + absf(cos(a)) * tw), tw + 12.0, w - tw - 12.0)
		var ty: float = clampf(hy + sin(a) * (r + 32.0), 84.0, h - 130.0)
		var tag := PackedVector2Array([
			Vector2(tx - tw, ty - 12.0), Vector2(tx - tw * 0.5, ty - 14.0), Vector2(tx, ty - 14.0), Vector2(tx + tw * 0.5, ty - 14.0),
			Vector2(tx + tw, ty - 12.0), Vector2(tx + tw + 9.0, ty), Vector2(tx + tw, ty + 12.0), Vector2(tx + tw * 0.5, ty + 14.0),
			Vector2(tx, ty + 14.0), Vector2(tx - tw * 0.5, ty + 14.0), Vector2(tx - tw, ty + 12.0), Vector2(tx - tw - 9.0, ty),
		])
		draw_colored_polygon(tag, Color("#f0dfba"))
		var tagline := tag.duplicate()
		tagline.append(tag[0])
		draw_polyline(tagline, Color("#3b2414"), 2.0, true)
		draw_string(font, Vector2(tx - tsize * 0.5, ty + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#3b2414"))
	draw_set_transform(Vector2(round(w * 0.5 - cam.x * unit), round(h * 0.5 - cam.y * unit)), 0.0, Vector2(unit, unit))

func _cloud_tiles(w: float, h: float, tile: float, offset: float, alpha: float) -> void:
	if cloud_tex == null or alpha <= 0.0:
		return
	var cc := Color(1, 1, 1, alpha)
	var yy: float = -tile
	while yy < h + tile:
		var xx: float = -tile - fposmod(offset, tile)
		while xx < w + tile:
			draw_texture_rect(cloud_tex, Rect2(xx, yy, tile, tile), false, cc)
			xx += tile
		yy += tile

func _draw_overview() -> void:
	var w: float = maxf(size.x, 1.0)
	var h: float = maxf(size.y, 1.0)
	draw_rect(Rect2(0, 0, w, h), Color("#2b2335"))
	var calm: bool = game != null and game.calm
	var drift: float = 0.0 if calm else fposmod(T * 0.010, 900.0)
	_cloud_tiles(w, h, minf(900.0, maxf(w, h) * 1.2), drift, 1.0)
	if map_tex == null:
		return
	var ov_scale: float = minf(0.96 * w, 0.94 * h * 1.249) / W
	if fill_height:
		ov_scale = 1.04 * h / H
	var sc: float = ov_scale
	var cx: float = W * 0.5
	var cy: float = H * 0.5
	var p := 0.0
	if game != null and not game.s.is_empty() and not fill_height:
		p = clampf(ov_p, 0.0, 1.0)
		sc = lerpf(ov_scale, unit, p)
		cx = lerpf(W * 0.5, float(game.s.x), p)
		cy = lerpf(H * 0.5, float(game.s.y), p)
	var mw: float = W * sc
	var mh: float = H * sc
	var rect := Rect2(round(w * 0.5 - cx * sc), round(h * 0.5 - cy * sc), mw, mh)
	var fade := 1.0 - p
	if fade > 0.0:
		for g in 3:
			var e: float = 10.0 + float(g) * 16.0
			var ga: float = 0.16 * fade
			draw_rect(Rect2(rect.position - Vector2(e, e), rect.size + Vector2(e, e) * 2.0), Color(18.0 / 255.0, 12.0 / 255.0, 22.0 / 255.0, ga))
	draw_texture_rect(map_tex, rect, false)
	if fade > 0.0:
		var bw: float = 6.0 * (sc / ov_scale) * fade
		var gold := Color("#c59b55")
		gold.a = fade
		var outer := rect.grow(bw)
		draw_rect(outer, gold, false, maxf(1.0, bw * 0.33))
		draw_rect(rect.grow(bw * 0.45), gold, false, maxf(1.0, bw * 0.33))
