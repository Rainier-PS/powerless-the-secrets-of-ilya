class_name RoomView
extends Control

var kind := "archive"
var npc := ""
var hero := "paedyn"
var T := 0.0
var effects := true
var calm := false
var frozen := false
var bottom_pad := 0.0
var tex_cache: Dictionary = {}
var flame_data: Dictionary = {}
var glow_tex: Texture2D
var actors_layer: Control
var glow_layer: Control
var fx_layer: Control
var fade := 1.0
var last_kind := ""
var suspended := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Rules.data()
	flame_data = Rules.meta.flames
	glow_tex = _soft(Color("#ff9a3c"), 0.333)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	actors_layer = _layer(false, null, 0)
	glow_layer = _layer(true, add_mat, 1)
	fx_layer = _layer(true, null, 2)

func _layer(redraw_on_process: bool, mat: Material, idx: int) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if idx == 0:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if mat != null:
		c.material = mat
	add_child(c)
	var mode := idx
	c.draw.connect(func(): _draw_layer(c, mode))
	return c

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

func open(kind_name: String, npc_id: String, hero_id: String) -> void:
	if kind_name != last_kind:
		fade = 0.0
		last_kind = kind_name
	kind = kind_name
	npc = npc_id
	hero = hero_id

func _process(delta: float) -> void:
	if not visible:
		return
	if suspended or frozen:
		return
	if not frozen:
		T += delta * 1000.0
		if fade < 1.0:
			fade = minf(1.0, fade + delta / 0.6)
		queue_redraw()
		actors_layer.queue_redraw()
		glow_layer.queue_redraw()
		fx_layer.queue_redraw()

func _bg(kind_name: String) -> Texture2D:
	if not tex_cache.has(kind_name):
		tex_cache[kind_name] = load("res://assets/art/room_%s.png" % kind_name)
	return tex_cache[kind_name]

func _sprite(id: String) -> Texture2D:
	var k := "spr_" + id
	if not tex_cache.has(k):
		tex_cache[k] = load("res://assets/art/sprite_%s_0_0.png" % id)
	return tex_cache[k]

func _view() -> Array:
	var w: float = maxf(size.x, 1.0)
	var h: float = maxf(maxf(size.y - bottom_pad, 1.0), 1.0)
	var s: float = maxf(w / 480.0, h / 270.0)
	var dw: float = 480.0 * s
	var dh: float = 270.0 * s
	return [w, h, s, (w - dw) * 0.5, (h - dh) * 0.6]

func _draw() -> void:
	draw_rect(Rect2(0, 0, maxf(size.x, 1.0), maxf(size.y, 1.0)), Color("#120c16"))
	var v := _view()
	var bg: Texture2D = _bg(kind)
	if bg != null:
		draw_set_transform(Vector2(v[3], v[4]), 0.0, Vector2(v[2], v[2]))
		draw_texture_rect(bg, Rect2(0, 0, 480, 270), false, Color(1, 1, 1, fade))

func _draw_layer(c: Control, mode: int) -> void:
	var v := _view()
	var t: float = T if (effects and not calm) else 0.0
	var s: float = v[2]
	var ox: float = v[3]
	var oy: float = v[4]
	match mode:
		0:
			c.draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))
			var x0: float = 240.0 if npc == "" else 196.0
			_actor(c, hero, x0, 188.0 + (-1.0 if sin(t / 600.0 + x0) > 0.6 else 0.0))
			if npc != "":
				_actor(c, npc, 286.0, 188.0 + (-1.0 if sin(t / 600.0 + 286.0) > 0.6 else 0.0))
		1:
			c.draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))
			var flames: Array = flame_data.get(kind, [])
			for fl in flames:
				var x: float = fl[0]
				var y: float = fl[1]
				var fs: float = fl[2]
				var f: float = sin(t / 90.0 + x) * 1.5 + sin(t / 41.0 + y)
				var r: float = fs * 17.0 + f
				c.draw_texture_rect(glow_tex, Rect2(x - r, y - r, r * 2.0, r * 2.0), false, Color(1, 1, 1, fade))
		2:
			c.draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))
			var flames2: Array = flame_data.get(kind, [])
			for fl in flames2:
				var x2: float = fl[0]
				var y2: float = fl[1]
				var s2: float = fl[2]
				var f2: float = sin(t / 70.0 + x2 + y2)
				_ellipse(c, Vector2(x2 + f2 * 0.4, y2), s2 * 1.4, s2 * 2.6 + f2 * 0.5, Color("#f29a40"))
				_ellipse(c, Vector2(x2, y2 + s2 * 0.6), s2 * 0.7, s2 * 1.3, Color("#ffe9a8"))
			for i in 46:
				var dx: float = fposmod(float(i) * 97.0 + t * 0.006 * float(1 + i % 3), 480.0)
				var dy: float = fposmod(float(i) * 53.0 + 270.0 - fposmod(t * 0.004, 270.0), 200.0)
				var dc: Color = Color(0.408, 0.553, 0.690, 0.4) if i % 3 == 0 else Color(1, 1, 1, 0.333)
				if i % 3 != 0:
					dc = Color(1.0, 0.886, 0.627, 0.4)
				c.draw_rect(Rect2(dx, dy, 1.0, 1.0), dc)

func _actor(c: Control, id: String, x: float, y: float) -> void:
	_ellipse(c, Vector2(x, 184.0), 26.0, 6.0, Color(0, 0, 0, 0.27))
	var tex: Texture2D = _sprite(id)
	if tex != null:
		c.draw_texture_rect(tex, Rect2(x - 42.0, y - 118.0, 84.0, 121.0), false)

func _ellipse(c: Control, pos: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		pts.append(pos + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_colored_polygon(pts, col)
