extends Control

signal begin_pressed

const GOLD := Color("#e0b866")

class StaticSky extends Control:
	var s
	func _draw() -> void:
		if s != null:
			s.draw_static_sky(self)

class AnimSky extends Control:
	var s
	func _draw() -> void:
		if s != null:
			s.draw_anim_sky(self)

class Emblem extends Control:
	var s
	func _draw() -> void:
		if s != null:
			s.draw_emblem(self)

class Rule extends Control:
	func _draw() -> void:
		draw_line(Vector2(0, size.y * 0.5), Vector2(size.x * 0.5 - 18.0, size.y * 0.5), GOLD, 1.0)
		draw_line(Vector2(size.x * 0.5 + 18.0, size.y * 0.5), Vector2(size.x, size.y * 0.5), GOLD, 1.0)
		var f: Font = UiKit.font("regular")
		var tw: float = f.get_string_size("✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(f, Vector2(size.x * 0.5 - tw * 0.5, size.y * 0.5 + 7.0), "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)

class FrameLayer extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var edge := Color("#c59b55")
		edge.a = 0.667
		draw_rect(Rect2(10, 10, w - 20, h - 20), edge, false, 2.0)
		var dark := Color("#120c16")
		dark.a = 0.667
		draw_rect(Rect2(12, 12, w - 24, h - 24), dark, false, 4.0)
		var thin := Color("#c59b55")
		thin.a = 0.4
		draw_rect(Rect2(16, 16, w - 32, h - 32), thin, false, 1.0)
		var f: Font = UiKit.font("regular")
		for p in [Vector2(1, 18), Vector2(w - 25, 18), Vector2(1, h - 9), Vector2(w - 25, h - 9)]:
			draw_string(f, p, "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, GOLD)

var still := false
var suspended := false
var t := 0.0
var armed := false
var _stars: Array = []
var _sd := 9
var _static: StaticSky
var _anim: AnimSky
var _emblem: Emblem
var _mid: VBoxContainer
var _kicker: Label
var _title: Label
var _rule: Rule
var _sub: Label
var _begin: Button
var _hint: Label
var _frame: FrameLayer
var _sp: Array = []
var _title_mat: ShaderMaterial
var _fade_tw: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_parse_stars()
	_static = StaticSky.new()
	_static.s = self
	_static.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_static.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_static)
	_anim = AnimSky.new()
	_anim.s = self
	_anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_anim)
	_frame = FrameLayer.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	_build_portraits()
	_build_mid()
	resized.connect(_layout)
	_layout()
	queue_redraw_sky()

func _rnd() -> float:
	_sd = (_sd * 16807) % 2147483647
	return float(_sd) / 2147483647.0

func _parse_stars() -> void:
	_sd = 9
	_stars = []
	for i in 150:
		_stars.append([float(int(_rnd() * 480.0)), float(int(_rnd() * 140.0)), _rnd() * 7.0])

func _view() -> Array:
	var s: float = maxf(size.x / 480.0, size.y / 270.0)
	return [s, (size.x - 480.0 * s) * 0.5, (size.y - 270.0 * s) * 0.70]

func draw_static_sky(ci: Control) -> void:
	var v := _view()
	ci.draw_set_transform(Vector2(v[1], v[2]), 0.0, Vector2(v[0], v[0]))
	for band in [[0.0, 94.5, Color("#0d0a1c"), Color("#2a1e3e")], [94.5, 157.5, Color("#2a1e3e"), Color("#5b3a58")], [157.5, 210.0, Color("#5b3a58"), Color("#b0705c")]]:
		ci.draw_polygon(PackedVector2Array([Vector2(0, band[0]), Vector2(480, band[0]), Vector2(480, band[1]), Vector2(0, band[1])]), PackedColorArray([band[2], band[2], band[3], band[3]]))
	ci.draw_rect(Rect2(0, 210, 480, 60), Color("#b0705c"))
	for conf in [[52.0, 0.0706], [36.0, 0.1098], [27.0, 0.2]]:
		ci.draw_circle(Vector2(296, 104), conf[0], Color(0.965, 0.906, 0.753, conf[1]))
	ci.draw_circle(Vector2(296, 104), 21.0, Color("#f3e6c4"))
	for c in [[289.0, 98.0, 5.0], [304.0, 111.0, 4.0], [301.0, 94.0, 2.0]]:
		ci.draw_circle(Vector2(c[0], c[1]), c[2], Color("#d8c7a4"))
	_sd = 9
	for i in 150:
		_rnd()
		_rnd()
		_rnd()
	for conf in [[150.0, 34.0, Color("#3d2c4e")], [170.0, 26.0, Color("#2d2140")], [192.0, 18.0, Color("#201830")]]:
		var pts := PackedVector2Array([Vector2(0, 270)])
		var x := 0.0
		while x <= 490.0:
			pts.append(Vector2(x, float(conf[0]) - _rnd() * float(conf[1])))
			x += 14.0
		pts.append(Vector2(480, 270))
		ci.draw_colored_polygon(pts, conf[2])
	_poly(ci, [96, 296, 150, 234, 196, 222, 286, 222, 336, 236, 390, 296], Color("#171022"))
	var towers := [
		[178.0, 168.0, 20.0, 205.0], [302.0, 168.0, 20.0, 205.0],
		[198.0, 150.0, 24.0, 205.0], [282.0, 150.0, 24.0, 205.0],
		[240.0, 140.0, 56.0, 205.0], [216.0, 124.0, 16.0, 170.0],
		[264.0, 124.0, 16.0, 170.0], [240.0, 112.0, 22.0, 150.0],
	]
	for tw in towers:
		_tower(ci, tw[0], tw[1] + 26.0, tw[2], tw[3] + 26.0)
	ci.draw_rect(Rect2(160, 218, 160, 16), Color("#140e20"))
	var x2 := 160.0
	while x2 < 320.0:
		ci.draw_rect(Rect2(int(x2), 213, 6, 6), Color("#140e20"))
		x2 += 10.0
	for e in [[240.0, 234.0, 9.0, 13.0, Color("#f4bd62")]]:
		_ellipse(ci, Vector2(e[0], e[1]), e[2], e[3], e[4])
	ci.draw_rect(Rect2(231, 234, 18, 8), Color("#f4bd62"))
	_poly(ci, [232, 240, 248, 240, 268, 296, 212, 296], Color("#3a2838"))
	var dark_c := Color("#0c0913")
	var dark_c2 := Color("#120d1b")
	for i in 110:
		var bx: float = _rnd() * 480.0
		var near: bool = absf(bx - 240.0) < 70.0
		var bh: float = (12.0 if near else 24.0) + _rnd() * 26.0
		var by: float = 250.0 + _rnd() * 26.0
		for k in 3:
			var fk: float = 1.0 - float(k) * 0.2
			_poly(ci, [bx - bh * 0.28 * fk, by - float(k) * bh * 0.24, bx, by - bh * 0.55 - float(k) * bh * 0.24, bx + bh * 0.28 * fk, by - float(k) * bh * 0.24], dark_c if i % 2 == 1 else dark_c2)

func _tower(ci: Control, x: float, top: float, w: float, b: float) -> void:
	ci.draw_rect(Rect2(int(x - w * 0.5), int(top), int(w), int(b - top)), Color("#1b1328"))
	ci.draw_rect(Rect2(int(x - w * 0.5), int(top), 2, int(b - top)), Color("#5a4466"))
	_poly(ci, [x - w * 0.5 - 4.0, top, x, top - w * 1.5, x + w * 0.5 + 4.0, top], Color("#120c1c"))
	_poly(ci, [x - w * 0.5 - 4.0, top, x, top - w * 1.5, x - w * 0.5 + 1.0, top], Color("#3a2a4c"))
	ci.draw_rect(Rect2(int(x), int(top - w * 1.5 - 9.0), 1, 10), Color("#c59b55"))
	ci.draw_rect(Rect2(int(x + 1.0), int(top - w * 1.5 - 9.0), 7, 4), Color("#8d2f35"))
	var y: float = top + 6.0
	while y < b - 6.0:
		var wx: float = x - w * 0.5 + 4.0
		while wx < x + w * 0.5 - 4.0:
			if _rnd() < 0.65:
				ci.draw_rect(Rect2(int(wx), int(y), 3, 5), Color("#f4bd62"))
				ci.draw_rect(Rect2(int(wx), int(y), 3, 1), Color("#fff0c0"))
			wx += 8.0
		y += 11.0

func _poly(ci: Control, pts: Array, col: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		p.append(Vector2(float(pts[i]), float(pts[i + 1])))
	ci.draw_colored_polygon(p, col)

func _ellipse(ci: Control, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(p, col)

func draw_anim_sky(ci: Control) -> void:
	var v := _view()
	ci.draw_set_transform(Vector2(v[1], v[2]), 0.0, Vector2(v[0], v[0]))
	var m: float = 0.0 if still else t
	for st in _stars:
		ci.draw_rect(Rect2(st[0], st[1], 1, 1), Color(1.0, 0.965, 0.863, 0.25 + 0.6 * absf(sin(m / 900.0 + float(st[2])))))
	for i in 5:
		var cx: float = fposmod(float(i) * 150.0 + m * 0.006 * float(1 + i % 2), 640.0) - 80.0
		_ellipse(ci, Vector2(cx, 188.0 + float(i) * 13.0), 90.0, 7.0, Color(0.788, 0.655, 0.769, 0.078))
	for i in 40:
		var u: float = fposmod(float(i) * 0.137 + m * 0.000035 * float(1 + i % 3), 1.0)
		ci.draw_rect(Rect2(float((i * 83) % 480) + sin(m / 700.0 + float(i)) * 6.0, 262.0 - u * 150.0, 1.0, 1.0 + float(i % 2)), Color(1.0, 0.773, 0.431, 1.0 - u))

func draw_emblem(ci: Control) -> void:
	var c: Vector2 = ci.size * 0.5
	var sc: float = minf(ci.size.x, ci.size.y) / 48.0
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	var col := GOLD
	var rot: float = 0.0 if still else t * 0.00236
	ci.draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 48, col, 1.0)
	for k in 26:
		var a0: float = rot + TAU * float(k) / 26.0
		ci.draw_arc(Vector2.ZERO, 21.0, a0, a0 + 1.0 / 21.0, 4, col, 2.0)
	var star := PackedVector2Array([Vector2(0, -23), Vector2(4, -4), Vector2(23, 0), Vector2(4, 4), Vector2(0, 23), Vector2(-4, 4), Vector2(-23, 0), Vector2(-4, -4)])
	ci.draw_colored_polygon(star, col)
	var inner := PackedVector2Array([Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)])
	ci.draw_colored_polygon(inner, Color("#241a26"))
	var dot := PackedVector2Array()
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		dot.append(Vector2(cos(a), sin(a)) * 2.5)
	ci.draw_colored_polygon(dot, col)

func _build_portraits() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 box_size = vec2(200.0, 233.0);
uniform float border_px = 3.0;
uniform float top_r = 100.0;
uniform float bottom_r = 8.0;
void fragment() {
	vec2 p = UV * box_size;
	vec2 half_s = box_size * 0.5;
	float r = p.y < half_s.y ? min(top_r, half_s.x) : bottom_r;
	vec2 q = abs(p - half_s);
	vec2 d = q - (half_s - vec2(r));
	float dist = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
	float aa = clamp(0.5 - dist, 0.0, 1.0);
	if (aa <= 0.0) { discard; }
	vec3 col = texture(TEXTURE, UV).rgb;
	float b = clamp(-(dist + border_px) + 0.5, 0.0, 1.0);
	col = mix(vec3(0.773, 0.608, 0.333), col, b);
	COLOR = vec4(col, aa);
}
	"""
	for hid in ["paedyn", "kai"]:
		var img := TextureRect.new()
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_SCALE
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var path := "res://assets/art/portrait_%s.png" % hid
		if ResourceLoader.exists(path):
			img.texture = load(path)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		img.material = sm
		img.modulate = Color(1, 1, 1, 0)
		add_child(img)
		_sp.append({"node": img, "mat": sm, "id": hid})

func _build_mid() -> void:
	_mid = VBoxContainer.new()
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mid.alignment = BoxContainer.ALIGNMENT_BEGIN
	_mid.add_theme_constant_override("separation", 4)
	add_child(_mid)
	_emblem = Emblem.new()
	_emblem.s = self
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mid.add_child(_emblem)
	_kicker = Label.new()
	_kicker.text = "A  KINGDOM  OF  SECRETS"
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kicker.add_theme_font_override("font", UiKit.font("regular"))
	_kicker.add_theme_color_override("font_color", Color("#f0e2c4"))
	_kicker.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_kicker.add_theme_constant_override("shadow_offset_y", 2)
	_mid.add_child(_kicker)
	_title = Label.new()
	_title.text = "Powerless"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override("font", UiKit.font("bold"))
	_title.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_title.add_theme_color_override("font_shadow_color", Color("#1a0f14"))
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 3)
	var tsh := Shader.new()
	tsh.code = """
shader_type canvas_item;
uniform float h = 100.0;
varying float ly;
void vertex() { ly = VERTEX.y; }
void fragment() {
	vec4 tc = texture(TEXTURE, UV);
	float u = clamp(ly / h, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.965, 0.847), vec3(0.902, 0.741, 0.416), smoothstep(0.2, 0.55, u));
	c = mix(c, vec3(0.561, 0.384, 0.157), smoothstep(0.55, 0.85, u));
	COLOR = vec4(c, tc.a * COLOR.a);
}
	"""
	_title_mat = ShaderMaterial.new()
	_title_mat.shader = tsh
	_title.material = _title_mat
	_mid.add_child(_title)
	_rule = Rule.new()
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rule.custom_minimum_size = Vector2(300, 24)
	_mid.add_child(_rule)
	_sub = Label.new()
	_sub.text = "The Secrets of Ilya"
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.add_theme_font_override("font", UiKit.font("italic"))
	_sub.add_theme_color_override("font_color", Color("#f0e2c4"))
	_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	_sub.add_theme_constant_override("shadow_offset_y", 2)
	_mid.add_child(_sub)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.add_child(spacer)
	_begin = Button.new()
	_begin.text = "Drawing the kingdom…"
	_begin.disabled = true
	_begin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_begin.add_theme_font_size_override("font_size", 20)
	_begin.add_theme_stylebox_override("normal", UiKit.card(false, false))
	_begin.add_theme_stylebox_override("hover", UiKit.card(true, false))
	_begin.add_theme_stylebox_override("pressed", UiKit.card(true, false))
	_begin.add_theme_stylebox_override("disabled", UiKit.card(false, false))
	_begin.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_begin.pressed.connect(func(): pressed())
	_mid.add_child(_begin)
	_hint = Label.new()
	_hint.text = "Best with sound on"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_override("font", UiKit.font("regular"))
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_mid.add_child(_hint)

func pressed() -> void:
	if armed:
		begin_pressed.emit()

func _short() -> bool:
	return size.y <= 480.0

func _layout() -> void:
	var w: float = size.x
	var h: float = size.y
	var shorty := _short()
	var pad: float = 16.0 if shorty else maxf(22.0, 0.05 * h)
	_mid.offset_left = 16.0
	_mid.offset_right = -16.0
	_mid.offset_top = pad
	_mid.offset_bottom = -pad
	var es: float = 36.0 if shorty else clampf(0.11 * h, 40.0, 92.0)
	_emblem.custom_minimum_size = Vector2(es, es)
	_kicker.visible = not shorty
	_kicker.add_theme_font_size_override("font_size", int(clampf(0.018 * h, 11.0, 15.0)))
	var tfs: int = int(clampf(minf(0.12 * w, 0.15 * h), 44.0, 112.0))
	_title.add_theme_font_size_override("font_size", tfs)
	_rule.custom_minimum_size = Vector2(minf(0.44 * w, 280.0) + 40.0, 24.0)
	_sub.add_theme_font_size_override("font_size", int(clampf(0.036 * h, 19.0, 32.0)))
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.visible = not shorty
	_begin.custom_minimum_size = Vector2(230.0, 44.0 if shorty else 54.0)
	_begin.pivot_offset = Vector2(115.0, 22.0 if shorty else 27.0)
	_title_mat.set_shader_parameter("h", float(tfs) * 1.5)
	var compact_ratio: bool = w <= h
	var sp_bottom: float = (maxf(22.0, 0.05 * h) + 112.0) if compact_ratio else 0.07 * h
	var pw: float = minf(minf(0.36 * w, 0.22 * h), 260.0) if compact_ratio else minf(minf(0.22 * w, 320.0), 0.50 * h)
	var ph: float = pw * 7.0 / 6.0
	var lx: float = 0.09 * w if compact_ratio else 0.04 * w
	var rx: float = w - lx - pw
	if _sp.size() == 2:
		for i in _sp.size():
			var it: Dictionary = _sp[i]
			var img: TextureRect = it.node
			img.position = Vector2(lx if i == 0 else rx, h - sp_bottom - ph)
			img.size = Vector2(pw, ph)
			(it.mat as ShaderMaterial).set_shader_parameter("box_size", Vector2(pw, ph))
			(it.mat as ShaderMaterial).set_shader_parameter("top_r", pw * 0.5)
			(it.mat as ShaderMaterial).set_shader_parameter("bottom_r", 8.0)
	_anim.queue_redraw()
	_static.queue_redraw()
	_frame.queue_redraw()
	_emblem.queue_redraw()
	_rule.queue_redraw()

func set_ready() -> void:
	armed = true
	_begin.disabled = false
	_begin.text = "Begin"
	_begin.grab_focus()
	if still:
		for it in _sp:
			(it.node as TextureRect).modulate = Color(1, 1, 1, 1)
		return
	for i in _sp.size():
		var img: TextureRect = _sp[i].node
		var base: Vector2 = img.position
		img.position = base + Vector2(0, 24)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(img, "modulate:a", 1.0, 1.2)
		tw.tween_property(img, "position", base, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func begin_fade(duration: float) -> void:
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	if duration <= 0.0:
		return
	_fade_tw = create_tween()
	_fade_tw.tween_property(self, "modulate:a", 0.0, duration)

func queue_redraw_sky() -> void:
	if _static != null:
		_static.queue_redraw()
	if _anim != null:
		_anim.queue_redraw()

func _process(delta: float) -> void:
	if suspended:
		return
	if not still:
		t += delta * 1000.0
		if _anim != null:
			_anim.queue_redraw()
		if _emblem != null:
			_emblem.queue_redraw()
	if armed and not still and _begin != null:
		var s: float = 1.0 + 0.05 * (0.5 - 0.5 * cos(TAU * t / 2400.0))
		_begin.scale = Vector2(s, s)
	elif _begin != null:
		_begin.scale = Vector2.ONE
