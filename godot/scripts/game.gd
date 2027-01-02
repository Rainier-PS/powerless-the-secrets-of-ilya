extends Control

const SplashScene = preload("res://scripts/splash.gd")
const SAVE_PATH := "user://ilya-save.json"
const SET_PATH := "user://ilya-settings.json"
const ITEMS := {
	"doc": "Torn royal decree",
	"seal": "Adviser’s seal",
	"letter": "Archive letter",
	"ribbon": "Gold thread",
	"ledger": "Hidden ledger",
	"notes": "Meeting notes",
	"order": "Removal order",
}
const ROOM_OF := {
	"r": "archive", "d": "study", "k": "hall", "s": "storage",
	"o": "ruin", "h": "shrine", "u": "cave", "t": "throne",
}
const PLACES := [
	["Royal Palace", 700, 330, 0],
	["Palace Gardens", 990, 310, 0],
	["Marketplace", 715, 575, 1],
	["Residential Area", 1050, 575, 1],
	["Whispering Forest", 305, 465, 2],
	["Old Archives", 300, 860, 2],
	["Underground Chamber", 730, 905, 3],
	["Throne Room", 1150, 905, 4],
]

var s: Dictionary = {}
var wide := true
var paused := false
var _bg_suspended := false
var effects := true
var calm := false
var arrows := true
var audible := true
var touch_ui := false
var mobile := false
var near_spot: Dictionary = {}
var advance_cb: Callable = Callable()
var cast_names: Dictionary = {}

var world: WorldView
var room_view: RoomView
var synth: Synth
var voice: VoicePlayer
var vig: ColorRect
var splash: Control
var tour_layer: Control
var tour_material: ShaderMaterial
var tour_card: PanelContainer
var tour_step := 0
var tour_rect := Rect2()
var dock_btns: Array = []
var toured := false
var hud: Control
var goal_btn: Button
var goal_title: Label
var goal_span: Label
var goal_wrap: VBoxContainer
var dock: GridContainer
var act_btn: Button
var banner: Control
var banner_card: PanelContainer
var banner_skip: Button
var overlay: Control
var dim_flat: ColorRect
var dim_grad: TextureRect
var dlg: Control
var dlg_root: VBoxContainer
var dlg_h: HBoxContainer
var dlg_v: VBoxContainer
var dlg_portrait: TextureRect
var dlg_box: PanelContainer
var dlg_scroll: ScrollContainer
var dlg_content: VBoxContainer
var dlg_speaker: Label
var dlg_text: Label
var dlg_nav: GridContainer
var goal_info := ""

var sheet_scroll: ScrollContainer
var sheet_panel: PanelContainer
var sheet_content: VBoxContainer
var sheet_box: VBoxContainer
var sheet_inner_w := 600.0
var sheet_ratio := 0.94
var sheet_pad_v := 44.0
var sheet_cls := "box"
var _rebuild: Callable = Callable()
var _compact_now := false
var _rebuild_queued := false

var say_lines: Array = []
var say_i := 0
var say_done: Callable = Callable()
var say_choices: Array = []
var say_text := ""
var typing_active := false
var type_n := 0
var type_t := 0.0
var _say_layout_busy := false

var _cine_token := 0
var _cine_labels: Array = []
var _cine_lines: Array = []
var _cine_enter: Button
var _fly_token := 0
var _fly_skip: Callable = Callable()

func _ready() -> void:
	Rules.data()
	for k in Rules.meta.cast:
		cast_names[k] = Rules.meta.cast[k].n
	mobile = OS.has_feature("mobile")
	touch_ui = DisplayServer.is_touchscreen_available() or mobile
	_configure_window()
	theme = UiKit.make_theme()
	synth = Synth.new()
	add_child(synth)
	load_settings()
	voice = VoicePlayer.new()
	voice.synth = synth
	add_child(voice)
	voice.set_muted(not audible)
	_compact_now = compact()
	_build()
	resized.connect(_on_resized)
	menu()
	_show_splash()

func _configure_window() -> void:
	var w := get_window()
	var sc := 1.0
	if mobile:
		sc = maxf(1.0, DisplayServer.screen_get_scale())
		if sc <= 1.0:
			sc = maxf(1.0, DisplayServer.screen_get_dpi() / 160.0)
	var desktop: bool = not mobile and not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	if desktop:
		sc = maxf(1.0, DisplayServer.screen_get_scale())
		if sc <= 1.0:
			sc = maxf(1.0, DisplayServer.screen_get_dpi() / 96.0)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if DisplayServer.get_name() == "headless":
		w.content_scale_size = Vector2i(1280, 720)
		w.content_scale_factor = 1.0
		return
	w.content_scale_size = Vector2i(0, 0)
	w.content_scale_factor = sc
	if desktop:
		var usable := DisplayServer.screen_get_usable_rect()
		var want := Vector2i(roundi(1280.0 * sc), roundi(720.0 * sc))
		if want.x > usable.size.x or want.y > usable.size.y:
			var k: float = minf(float(usable.size.x) / float(want.x), float(usable.size.y) / float(want.y))
			want = Vector2i(roundi(want.x * k), roundi(want.y * k))
		w.size = want
		w.position = usable.position + (usable.size - want) / 2

func compact() -> bool:
	return mobile or size.x <= 700.0 or size.y <= 520.0

func short_screen() -> bool:
	return mobile and size.x > size.y or size.y <= 520.0

func base_font() -> int:
	return 16 if compact() else 19

func h1_font() -> int:
	if short_screen():
		return 24
	return int(clampf(size.x * 0.04, 28.0, 48.0))

func story_font() -> int:
	if compact():
		return 18
	return int(clampf(size.x * 0.022, 18.0, 23))

func cine_font() -> int:
	if short_screen():
		return 15
	return int(clampf(size.x * 0.022, 17.0, 23))

func _label(text: String, fs: int = 19, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, kind: String = "regular", color: Color = UiKit.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", UiKit.font(kind))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	return l

func _para(text: String, fs: int, width: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, kind: String = "regular") -> Label:
	var l := _label(text, fs, align, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(maxf(width, 80.0), 0)
	return l

func _is_back(text: String) -> bool:
	for p in ["Back", "Close", "Resume", "Step away", "Skip"]:
		if text.begins_with(p):
			return true
	return false

func _btn(text: String, cb: Callable, cls: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	var c := compact()
	b.add_theme_font_size_override("font_size", 16 if c else 19)
	b.add_theme_stylebox_override("normal", UiKit.card(false, c))
	b.add_theme_stylebox_override("hover", UiKit.card(true, c))
	b.add_theme_stylebox_override("pressed", UiKit.card(true, c))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func():
		if synth != null:
			synth.sfx_hover())
	b.pressed.connect(func():
		if synth != null:
			synth.start()
			if _is_back(text):
				synth.sfx_back()
			else:
				synth.sfx_ui()
		cb.call())
	if cls == "quiet":
		b.add_theme_font_override("font", UiKit.font("italic"))
	elif cls == "card":
		b.add_theme_font_size_override("font_size", 13 if c else 16)
		b.add_theme_stylebox_override("normal", UiKit.card_plain(false))
		b.add_theme_stylebox_override("hover", UiKit.card_plain(false, true))
		b.add_theme_stylebox_override("pressed", UiKit.card_plain(true))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 100.0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif cls == "main":
		b.text = "✦ " + text + " ✦"
	return b

func _wide_btn(text: String, cb: Callable, cls: String = "") -> Button:
	var b := _btn(text, cb, cls)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _flow(btns: Array) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.alignment = FlowContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 10)
	for b in btns:
		r.add_child(b)
	return r

func _grid(btns: Array, cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, cols)
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for b in btns:
		if b is Control:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	return g

func _portrait(id: String) -> Texture2D:
	var path := "res://assets/art/portrait_%s.png" % id
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _icon_rect(name: String, w: float, h: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiKit.tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(w, h)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _build() -> void:
	world = WorldView.new()
	world.game = self
	world.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(world)

	vig = _make_vignette()
	add_child(vig)

	room_view = RoomView.new()
	room_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	room_view.visible = false
	add_child(room_view)

	_build_hud()
	_build_banner()
	_build_dialogue()
	_build_overlay()
	_build_tour()

func _make_vignette() -> ColorRect:
	var v := ColorRect.new()
	v.color = Color(1, 1, 1, 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 res = vec2(1280.0, 720.0);
uniform vec4 tint : source_color = vec4(0.0706, 0.0471, 0.0863, 1.0);
float phi(float z) {
	float x = abs(z) * 0.70710678;
	float t = 1.0 / (1.0 + 0.3275911 * x);
	float y = 1.0 - (((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t) * exp(-x * x);
	return 0.5 * (1.0 + (z >= 0.0 ? y : -y));
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = UV * res;
	float dx = min(p.x, res.x - p.x);
	float dy = min(p.y, res.y - p.y);
	float fx = phi((dx - 38.0) / 58.0);
	float fy = phi((dy - 38.0) / 58.0);
	float a = 0.45 * (1.0 - fx * fy) + (hash(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(tint.rgb, clamp(a, 0.0, 1.0));
}
	"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	v.material = mat
	return v

func _sync_vignette() -> void:
	if vig != null:
		(vig.material as ShaderMaterial).set_shader_parameter("res", Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0)))
func _show_splash() -> void:
	if DisplayServer.get_name() == "headless":
		return
	splash = SplashScene.new()
	splash.set("still", calm)
	add_child(splash)
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.begin_pressed.connect(_begin_game)
	splash.set_ready()
	_sync_vignette()

func _begin_game() -> void:
	if splash == null or not is_instance_valid(splash):
		return
	synth.start()
	synth.sfx_chapter()
	var sp: Control = splash
	splash = null
	sp.call("begin_fade", 0.0 if calm else 0.7)
	if calm:
		sp.queue_free()
	else:
		var t := get_tree().create_timer(0.7)
		t.timeout.connect(func():
			if is_instance_valid(sp):
				sp.queue_free())
	if overlay != null and overlay.visible:
		var b := _first_button(overlay)
		if b != null:
			b.grab_focus()

func _first_button(n: Node) -> Button:
	if n is Button and n.visible and not n.disabled:
		return n
	for c in n.get_children():
		var b := _first_button(c)
		if b != null:
			return b
	return null

func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	goal_btn = Button.new()
	goal_btn.focus_mode = Control.FOCUS_NONE
	goal_btn.text = ""
	goal_btn.add_theme_stylebox_override("normal", UiKit.card(false, true))
	goal_btn.add_theme_stylebox_override("hover", UiKit.card(true, true))
	goal_btn.add_theme_stylebox_override("pressed", UiKit.card(true, true))
	goal_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	goal_btn.mouse_entered.connect(func():
		if synth != null:
			synth.sfx_hover())
	goal_btn.pressed.connect(func():
		if synth != null:
			synth.start()
			synth.sfx_ui()
		goal_span.visible = not goal_span.visible
		_layout_hud())
	hud.add_child(goal_btn)
	goal_wrap = VBoxContainer.new()
	goal_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_wrap.add_theme_constant_override("separation", 0)
	goal_btn.add_child(goal_wrap)
	goal_title = _label("", 19, HORIZONTAL_ALIGNMENT_LEFT, "bold", UiKit.HEAD)
	goal_title.clip_text = true
	goal_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_wrap.add_child(goal_title)
	goal_span = _label("", 17, HORIZONTAL_ALIGNMENT_LEFT, "regular", UiKit.HEAD)
	goal_span.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_span.visible = false
	goal_span.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_wrap.add_child(goal_span)

	dock = GridContainer.new()
	dock.columns = 4
	dock.add_theme_constant_override("h_separation", 6)
	dock.add_theme_constant_override("v_separation", 6)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dock)
	_build_dock()

	act_btn = _btn("", func():
		if synth != null:
			synth.start()
			synth.sfx_ui()
		if not near_spot.is_empty() and not busy():
			examine(near_spot))
	act_btn.focus_mode = Control.FOCUS_NONE
	act_btn.visible = false
	hud.add_child(act_btn)

func _build_dock() -> void:
	for c in dock.get_children():
		c.queue_free()
	dock_btns = []
	var c := compact()
	dock.add_theme_constant_override("h_separation", 4 if c else 6)
	for item in [
		["Map", "icon_map", func(): atlas()],
		["Evidence", "icon_board", func(): board()],
		["Satchel", "icon_bag", func(): satchel()],
		["Menu", "icon_menu", func(): pause_menu()],
	]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = ""
		b.add_theme_stylebox_override("normal", UiKit.card(false, c))
		b.add_theme_stylebox_override("hover", UiKit.card(true, c))
		b.add_theme_stylebox_override("pressed", UiKit.card(true, c))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.mouse_entered.connect(func():
			if synth != null:
				synth.sfx_hover())
		b.pressed.connect(func():
			if synth != null:
				synth.start()
				synth.sfx_ui()
			item[2].call())
		var holder: BoxContainer = VBoxContainer.new() if c else HBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", 3 if c else 7)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.offset_left = 24.0
		holder.offset_right = -24.0
		holder.offset_top = 8.0 if c else 9.0
		holder.offset_bottom = -8.0 if c else -9.0
		var ic := _icon_rect(item[1], 21.0, 21.0)
		holder.add_child(ic)
		var fs: int = 14 if c else 19
		var lab := _label(item[0], fs, HORIZONTAL_ALIGNMENT_CENTER, "semi", UiKit.HEAD)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lab)
		b.add_child(holder)
		var tw: float = UiKit.font("semi").get_string_size(item[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var th: float = UiKit.font("semi").get_height(fs)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if c else Control.SIZE_SHRINK_BEGIN
		if c:
			b.custom_minimum_size = Vector2(0, 21.0 + 3.0 + th + 18.0)
		else:
			b.custom_minimum_size = Vector2(21.0 + 7.0 + tw + 48.0, maxf(21.0, th) + 20.0)
		dock.add_child(b)
		dock_btns.append(b)

func _build_banner() -> void:
	banner = Control.new()
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.visible = false
	add_child(banner)
	banner_card = PanelContainer.new()
	banner_card.add_theme_stylebox_override("panel", _banner_style())
	banner_card.position = Vector2(51.0, 36.0)
	banner.add_child(banner_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	banner_card.add_child(v)
	var h1 := _label("Ilya", 48, HORIZONTAL_ALIGNMENT_CENTER, "bold", UiKit.HEAD)
	v.add_child(h1)
	var sub := _label("Kingdom Map", 19, HORIZONTAL_ALIGNMENT_CENTER, "regular", UiKit.HEAD)
	v.add_child(sub)
	banner_skip = _btn("Skip", func(): _skip_flyover())
	banner_skip.custom_minimum_size = Vector2(0, 36)
	banner_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(banner_skip)

func _banner_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiKit.tex("card_normal")
	sb.texture_margin_left = 70
	sb.texture_margin_top = 61
	sb.texture_margin_right = 70
	sb.texture_margin_bottom = 49
	sb.expand_margin_left = 40
	sb.expand_margin_top = 40
	sb.expand_margin_right = 40
	sb.expand_margin_bottom = 28
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

func _build_dialogue() -> void:
	dlg = Control.new()
	dlg.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg.visible = false
	add_child(dlg)
	dlg_root = VBoxContainer.new()
	dlg_root.add_theme_constant_override("separation", 0)
	dlg_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg.add_child(dlg_root)
	dlg_h = HBoxContainer.new()
	dlg_h.alignment = BoxContainer.ALIGNMENT_END
	dlg_h.add_theme_constant_override("separation", 14)
	dlg_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_root.add_child(dlg_h)
	dlg_v = VBoxContainer.new()
	dlg_v.alignment = BoxContainer.ALIGNMENT_END
	dlg_v.add_theme_constant_override("separation", 8)
	dlg_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_v.visible = false
	dlg_root.add_child(dlg_v)

	dlg_portrait = TextureRect.new()
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	dlg_portrait.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dlg_portrait.size_flags_vertical = Control.SIZE_SHRINK_END
	dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 box_size = vec2(330.0, 385.0);
uniform float border_px = 3.0;
void fragment() {
	vec2 p = UV * box_size;
	vec2 half_s = box_size * 0.5;
	float r = p.y < half_s.y ? min(120.0, half_s.x) : 4.0;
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
	var sm := ShaderMaterial.new()
	sm.shader = sh
	dlg_portrait.material = sm
	dlg_h.add_child(dlg_portrait)

	dlg_box = PanelContainer.new()
	dlg_box.add_theme_stylebox_override("panel", UiKit.box(false))
	dlg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_box.size_flags_vertical = Control.SIZE_SHRINK_END
	dlg_box.custom_minimum_size = Vector2(0, 170)
	dlg_h.add_child(dlg_box)
	dlg_scroll = ScrollContainer.new()
	dlg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dlg_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dlg_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_box.add_child(dlg_scroll)
	dlg_content = VBoxContainer.new()
	dlg_content.add_theme_constant_override("separation", 6)
	dlg_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_scroll.add_child(dlg_content)
	dlg_speaker = _label("", 28, HORIZONTAL_ALIGNMENT_LEFT, "bold", UiKit.HEAD)
	dlg_content.add_child(dlg_speaker)
	dlg_text = _label("", 19, HORIZONTAL_ALIGNMENT_LEFT, "regular", UiKit.INK)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_content.add_child(dlg_text)
	dlg_nav = GridContainer.new()
	dlg_nav.columns = 4
	dlg_nav.add_theme_constant_override("h_separation", 10)
	dlg_nav.add_theme_constant_override("v_separation", 10)
	dlg_content.add_child(dlg_nav)

func _build_tour() -> void:
	tour_layer = Control.new()
	tour_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	tour_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	tour_layer.visible = false
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 layer_size = vec2(1280.0, 720.0);
uniform vec4 hole = vec4(0.0, 0.0, 100.0, 100.0);
uniform float radius = 10.0;
uniform vec4 dim_color = vec4(0.0627, 0.0392, 0.0784, 0.7216);
uniform vec4 ring_color = vec4(1.0, 0.8275, 0.4196, 1.0);
uniform float ring_width = 2.0;
uniform float glow = 18.0;
float rrect(vec2 p, vec2 s, float r) {
	vec2 q = abs(p) - s + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}
void fragment() {
	vec2 p = UV * layer_size;
	vec2 c = hole.xy + hole.zw * 0.5;
	float d = rrect(p - c, hole.zw * 0.5, radius);
		float inside = 1.0 - smoothstep(-1.0, 0.0, d);
	float outside = 1.0 - inside;
	float ring = clamp(ring_width * 0.5 + 0.5 - abs(d), 0.0, 1.0);
	float halo = exp(-abs(d) / glow * 3.0) * 0.45;
	vec3 col = dim_color.rgb * outside;
	col = mix(col, ring_color.rgb, ring);
	col = mix(col, ring_color.rgb, halo);
	float a = dim_color.a * outside + ring + halo;
	if (a > 1.0) a = 1.0;
	COLOR = vec4(col, a);
}
	"""
	tour_material = ShaderMaterial.new()
	tour_material.shader = sh
	tour_layer.material = tour_material
	tour_layer.draw.connect(_draw_tour)
	add_child(tour_layer)

func _draw_tour() -> void:
	if tour_layer == null or tour_material == null:
		return
	tour_material.set_shader_parameter("layer_size", size)
	var hr: Rect2 = tour_rect.grow(6.0)
	tour_material.set_shader_parameter("hole", Vector4(hr.position.x, hr.position.y, hr.size.x, hr.size.y))
	tour_layer.draw_rect(Rect2(0.0, 0.0, maxf(size.x, 1.0), maxf(size.y, 1.0)), Color.WHITE)

func _tour_steps() -> Array:
	return [
		[
			"hero", "Your investigator",
			("Tap the ground to walk there, or drag for a joystick." if touch_ui
			 else "Walk with WASD or the arrow keys, or hold the mouse. Press E at a gold diamond."),
		],
		["goal", "Your chapter", "Tap this plaque to see the objective and the leads still open."],
		["map", "Map", "See the kingdom and travel to places you have unlocked."],
		["board", "Evidence", "Connect related clues. Three connections are needed to prove the case."],
		["bag", "Satchel", "Documents and objects you have collected."],
		["menu", "Menu", "Pause, review your Timeline, or change Settings. Gold arrows around you point to distant leads."],
	]

func tour(force: bool = false) -> void:
	if s.is_empty() or tour_layer == null:
		return
	if not force and toured:
		return
	toured = true
	save_settings()
	close()
	tour_step = 0
	_show_tour_step()

func _tour_target(id: String) -> Rect2:
	if id == "hero":
		var u: float = world.unit
		var mid: Vector2 = size * 0.5
		return Rect2((float(s.x) - world.cam.x) * u + mid.x - 46.0, (float(s.y) - world.cam.y) * u + mid.y - 58.0, 92.0, 110.0)
	if id == "goal":
		return goal_btn.get_global_rect()
	var idx: int = {"map": 0, "board": 1, "bag": 2, "menu": 3}.get(id, 0)
	if idx < dock_btns.size() and is_instance_valid(dock_btns[idx]):
		return (dock_btns[idx] as Control).get_global_rect()
	return Rect2(size * 0.5, Vector2(80, 40))

func _show_tour_step() -> void:
	if tour_layer == null or s.is_empty():
		return
	var steps: Array = _tour_steps()
	tour_step = clampi(tour_step, 0, steps.size() - 1)
	var cur: Array = steps[tour_step]
	var title: String = str(cur[1])
	var text: String = str(cur[2])
	var last: bool = tour_step == steps.size() - 1
	tour_rect = _tour_target(str(cur[0]))
	var hr: Rect2 = tour_rect.grow(6.0)
	if tour_material != null:
		tour_material.set_shader_parameter("layer_size", size)
		tour_material.set_shader_parameter("hole", Vector4(hr.position.x, hr.position.y, hr.size.x, hr.size.y))
		tour_material.set_shader_parameter("radius", 10.0)
	for c in tour_layer.get_children():
		c.queue_free()
	var cw: float = minf(330.0, size.x - 20.0)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(false))
	card.custom_minimum_size = Vector2(cw, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var base: int = base_font()
	v.add_child(_label("%d of %d" % [tour_step + 1, steps.size()], 13 if compact() else 16, HORIZONTAL_ALIGNMENT_CENTER, "regular", Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.75)))
	v.add_child(_label(title, int(round(base * 1.5)), HORIZONTAL_ALIGNMENT_CENTER, "bold", UiKit.HEAD))
	v.add_child(_para(text, base, cw - 50.0, HORIZONTAL_ALIGNMENT_CENTER))
	var next_btn := _btn("Start exploring" if last else "Next", func():
		if last:
			close()
		else:
			tour_step += 1
			_show_tour_step())
	var btns: Array = []
	if not last:
		btns.append(_btn("Skip tour", func(): close(), "quiet"))
	btns.append(next_btn)
	v.add_child(_flow(btns))
	tour_layer.add_child(card)
	tour_card = card
	tour_layer.visible = true
	tour_layer.queue_redraw()
	call_deferred("_layout_tour_card", next_btn)

func _layout_tour_card(next_btn: Button = null) -> void:
	if tour_card == null or not is_instance_valid(tour_card) or tour_layer == null or not tour_layer.visible:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if tour_card == null or not is_instance_valid(tour_card) or not tour_layer.visible:
		return
	var cw: float = minf(330.0, size.x - 20.0)
	var sz: Vector2 = tour_card.get_combined_minimum_size()
	sz.x = maxf(sz.x, cw)
	tour_card.size = sz
	var r: Rect2 = tour_rect
	var want_y: float = r.end.y + 16.0 if r.position.y < size.y * 0.5 else r.position.y - 16.0 - sz.y
	var top: float = clampf(want_y, 10.0, maxf(10.0, size.y - sz.y - 10.0))
	var left: float = clampf(r.position.x + r.size.x * 0.5 - cw * 0.5, 10.0, maxf(10.0, size.x - cw - 10.0))
	tour_card.position = Vector2(left, top)
	tour_layer.queue_redraw()
	if next_btn != null and is_instance_valid(next_btn):
		next_btn.grab_focus()



func _build_overlay() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	dim_flat = ColorRect.new()
	dim_flat.color = Color(22.0 / 255.0, 15.0 / 255.0, 26.0 / 255.0, 0.72)
	dim_flat.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_flat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim_flat)
	dim_grad = TextureRect.new()
	dim_grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim_grad.stretch_mode = TextureRect.STRETCH_SCALE
	dim_grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim_grad.visible = false
	overlay.add_child(dim_grad)

func set_dim(mode: String) -> void:
	dim_flat.visible = mode == "flat"
	dim_grad.visible = mode == "cine"
	if mode == "cine":
		dim_grad.texture = load("res://assets/ui/dim_cine.png")

func busy() -> bool:
	return overlay.visible or dlg.visible or (tour_layer != null and tour_layer.visible)

func playing_state() -> bool:
	return not wide and not s.is_empty()

func save() -> void:
	if s.is_empty():
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(s))

func read_save() -> Dictionary:
	var raw := ""
	if FileAccess.file_exists(SAVE_PATH):
		raw = FileAccess.get_file_as_string(SAVE_PATH)
	var v = Rules.load_state(raw)
	if v == null:
		return {}
	return v

func load_settings() -> void:
	if FileAccess.file_exists(SET_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SET_PATH))
		if typeof(d) == TYPE_DICTIONARY:
			arrows = bool(d.get("arrows", true))
			effects = bool(d.get("fx", true))
			calm = bool(d.get("calm", false))
			toured = bool(d.get("toured", false))
			if synth != null:
				synth.ui_on = bool(d.get("ui", true))
				synth.buzz_on = bool(d.get("buzz", true))

func save_settings() -> void:
	var f := FileAccess.open(SET_PATH, FileAccess.WRITE)
	if f != null:
		var ui_pref := true
		var buzz_pref := true
		if synth != null:
			ui_pref = synth.ui_on
			buzz_pref = synth.buzz_on
		f.store_string(JSON.stringify({"arrows": arrows, "fx": effects, "calm": calm, "ui": ui_pref, "buzz": buzz_pref, "toured": toured}))

func has_haptics() -> bool:
	return touch_ui and (mobile or OS.has_feature("web"))

func set_frozen(on: bool) -> void:
	paused = on
	if room_view != null:
		room_view.frozen = on
	_sync_hold()

func _sync_hold() -> void:
	var h: bool = paused or _bg_suspended
	synth.hold(h)
	voice.voice_pause(h)

func _suspend_bg() -> void:
	if _bg_suspended:
		return
	_bg_suspended = true
	if world != null:
		world.suspended = true
	if room_view != null:
		room_view.suspended = true
	if splash != null and is_instance_valid(splash):
		splash.set("suspended", true)
	_sync_hold()

func _resume_bg() -> void:
	if not _bg_suspended:
		return
	_bg_suspended = false
	if world != null:
		world.suspended = false
	if room_view != null:
		room_view.suspended = false
	if splash != null and is_instance_valid(splash):
		splash.set("suspended", false)
	_sync_hold()

func set_overview() -> void:
	wide = true
	room_view.visible = false
	world.overview_mode = true
	world.fill_height = false
	world.ov_p = 0.0
	world.shown = ""
	world.goal = null
	world.ptr = null
	world.tptr = null
	world.active = false

func set_play() -> void:
	wide = false
	world.overview_mode = false
	world.fill_height = false
	world.cam = Vector2(float(s.x), float(s.y))
	world.ptr = null
	world.tptr = null
	world.goal = null
	world.shown = ""

func near_changed() -> void:
	near_spot = {}
	if world.near_id == "":
		return
	for q in Rules.spots_for(s):
		if q.id == world.near_id:
			near_spot = q
			return

func _clear_overlay() -> void:
	for c in overlay.get_children():
		if c != dim_flat and c != dim_grad:
			c.queue_free()
	sheet_scroll = null
	sheet_panel = null
	sheet_content = null
	sheet_box = null

func _sheet_width(cls: String) -> float:
	var w: float = size.x
	var c := compact()
	match cls:
		"wide":
			return minf(980.0, 0.94 * w)
		"title":
			return minf(760.0, 0.94 * w)
		"story":
			return minf(680.0, 0.86 * w)
		"cine":
			return minf(680.0, 0.86 * w)
		"main":
			if short_screen():
				return minf(560.0, 0.94 * w)
			return minf(360.0, 0.86 * w)
		_:
			return minf(680.0, 0.94 * w) if not c else minf(680.0, 0.94 * w)

func _sheet_begin(cls: String, dim_mode: String = "flat") -> VBoxContainer:
	_clear_overlay()
	voice.hush()
	typing_active = false
	advance_cb = Callable()
	dlg.visible = false
	unpause_audio()
	get_viewport().gui_release_focus()
	sheet_cls = cls
	set_dim(dim_mode)
	overlay.visible = true
	banner.visible = false
	var story_like: bool = cls == "story" or cls == "cine"
	sheet_ratio = 0.84 if story_like else 0.94
	var style: StyleBoxTexture = UiKit.story(compact()) if story_like else UiKit.box(compact())
	var width: float = _sheet_width(cls)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	sheet_panel = PanelContainer.new()
	sheet_panel.add_theme_stylebox_override("panel", style)
	center.add_child(sheet_panel)
	var cm_l: float = style.content_margin_left
	var cm_r: float = style.content_margin_right
	sheet_pad_v = style.content_margin_top + style.content_margin_bottom
	sheet_inner_w = width - cm_l - cm_r
	var box := VBoxContainer.new()
	box.name = "SheetBox"
	box.add_theme_constant_override("separation", 8)
	sheet_panel.add_child(box)
	sheet_box = box
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sheet_scroll.custom_minimum_size = Vector2(sheet_inner_w, 10.0)
	box.add_child(sheet_scroll)
	sheet_content = VBoxContainer.new()
	sheet_content.add_theme_constant_override("separation", 8)
	sheet_content.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	sheet_scroll.add_child(sheet_content)
	call_deferred("_fit_sheet")
	return sheet_content

func _fit_sheet() -> void:
	if sheet_scroll == null or not is_instance_valid(sheet_scroll) or sheet_content == null or not is_instance_valid(sheet_content):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if sheet_scroll == null or not is_instance_valid(sheet_scroll) or sheet_content == null or not is_instance_valid(sheet_content):
		return
	var ch: float = sheet_content.get_combined_minimum_size().y
	var footer_h := 0.0
	if sheet_box != null and is_instance_valid(sheet_box):
		var first_footer := true
		for c in sheet_box.get_children():
			if c == sheet_scroll:
				continue
			if not first_footer:
				footer_h += 8.0
			first_footer = false
			footer_h += c.get_combined_minimum_size().y
	var max_h: float = maxf(60.0, size.y * sheet_ratio - sheet_pad_v - 30.0 - footer_h)
	sheet_scroll.custom_minimum_size.y = minf(ch + 4.0, max_h)

func _sheet_title(text: String, fs: int = 0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var t := _label(text, fs if fs > 0 else h1_font(), align, "bold", UiKit.HEAD)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	sheet_content.add_child(t)
	return t

func close() -> void:
	unpause_audio()
	get_viewport().gui_release_focus()
	voice.hush()
	typing_active = false
	advance_cb = Callable()
	if tour_layer != null:
		tour_layer.visible = false
	_clear_overlay()
	overlay.visible = false
	dlg.visible = false
	_rebuild = Callable()
	room_view.bottom_pad = 0.0

func unpause_audio() -> void:
	set_frozen(false)

func _ui_menu() -> void:
	_rebuild = func(): _ui_menu()
	var c := compact()
	var short := short_screen()
	_sheet_begin("main", "menu")
	var t := _sheet_title("Powerless", 30 if short else (40 if c else 60))
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	var sub := _label("The Secrets of Ilya", 25, HORIZONTAL_ALIGNMENT_CENTER, "italic", UiKit.INK)
	sheet_content.add_child(sub)
	var old := read_save()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	if short:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 8)
		var right := VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_theme_constant_override("separation", 8)
		row.add_child(left)
		row.add_child(right)
		var list: Array = []
		if not old.is_empty():
			list.append(["Continue", func():
				s = old
				set_play()
				if s.has("ending") and s.ending != "":
					ending()
				else:
					close()])
		list.append(["New investigation", func(): choose()])
		list.append(["About", func(): help(func(): menu())])
		list.append(["Settings", func(): settings(func(): menu(), false)])
		for i in list.size():
			var b := _btn(list[i][0], list[i][1], "main")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(left if i % 2 == 0 else right).add_child(b)
	else:
		var list2: Array = []
		if not old.is_empty():
			list2.append(["Continue", func():
				s = old
				set_play()
				if s.has("ending") and s.ending != "":
					ending()
				else:
					close()])
		list2.append(["New investigation", func(): choose()])
		list2.append(["About", func(): help(func(): menu())])
		list2.append(["Settings", func(): settings(func(): menu(), false)])
		for it in list2:
			var b := _btn(it[0], it[1], "main")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(b)
	sheet_content.add_child(col)
	call_deferred("_fit_sheet")

func menu() -> void:
	if not s.is_empty():
		save()
	s = {}
	set_overview()
	_ui_menu()

func _ui_choose() -> void:
	_rebuild = func(): _ui_choose()
	_sheet_begin("title", "flat")
	var c := compact()
	_sheet_title("Choose your investigator")
	var pick := HBoxContainer.new()
	pick.add_theme_constant_override("separation", 8 if c else 18)
	pick.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	pick.alignment = BoxContainer.ALIGNMENT_CENTER
	sheet_content.add_child(pick)
	pick.add_child(_hero_button("paedyn"))
	pick.add_child(_hero_button("kai"))
	sheet_content.add_child(_wide_btn("Back", func(): menu(), "quiet"))
	call_deferred("_fit_sheet")

func choose() -> void:
	_ui_choose()

func _hero_button(h: String) -> Button:
	var c := compact()
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", UiKit.hero(false))
	b.add_theme_stylebox_override("hover", UiKit.hero(true))
	b.add_theme_stylebox_override("pressed", UiKit.hero(true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func():
		if synth != null:
			synth.sfx_hover())
	b.pressed.connect(func():
		if synth != null:
			synth.start()
			synth.sfx_ui()
		s = Rules.fresh(h)
		save()
		cinema())
	var inner_w: float = (sheet_inner_w - 22.0 - (8.0 if c else 18.0)) * 0.5 - 26.0
	var img_h: float = minf(inner_w * 560.0 / 480.0, (0.34 if short_screen() else 0.36) * size.y)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 13.0
	v.offset_right = -13.0
	v.offset_top = 13.0
	v.offset_bottom = -13.0
	b.add_child(v)
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(holder)
	var img := TextureRect.new()
	img.texture = _portrait(h)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(inner_w, img_h)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(img)
	var name_fs: int = int(round(base_font() * 1.5))
	var name_l := _label(str(cast_names.get(h, h)), name_fs, HORIZONTAL_ALIGNMENT_CENTER, "bold", UiKit.HEAD)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	var name_h: float = UiKit.font("bold").get_height(name_fs)
	var desc_h := 0.0
	if not c:
		var desc_txt: String = "Royal access. Guards and courtiers answer to him." if h == "kai" else "Sharp eyes. She finds what others overlook."
		var desc_fs: int = 17
		var desc := _label(desc_txt, desc_fs, HORIZONTAL_ALIGNMENT_CENTER, "regular", UiKit.INK)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(inner_w, 0)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(desc)
		desc_h = UiKit.font("regular").get_multiline_string_size(desc_txt, HORIZONTAL_ALIGNMENT_CENTER, inner_w, desc_fs).y
	var need_h: float = 26.0 + img_h + 6.0 + name_h + (0.0 if c else 6.0 + desc_h)
	b.custom_minimum_size = Vector2(0, need_h)
	return b

func cinema() -> void:
	_rebuild = Callable()
	_cine_token += 1
	var tok := _cine_token
	_clear_overlay()
	dlg.visible = false
	unpause_audio()
	voice.hush()
	synth.start()
	synth.sfx_chapter()
	set_overview()
	world.fill_height = true
	world.ov_p = 0.0
	world.overview_mode = true
	overlay.visible = true
	set_dim("cine")
	var cls := "cine"
	sheet_cls = cls
	sheet_ratio = 0.84
	var style: StyleBoxTexture = UiKit.story(compact())
	sheet_pad_v = style.content_margin_top + style.content_margin_bottom
	var width: float = _sheet_width(cls)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	sheet_panel = PanelContainer.new()
	sheet_panel.add_theme_stylebox_override("panel", style)
	center.add_child(sheet_panel)
	sheet_inner_w = width - style.content_margin_left - style.content_margin_right
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sheet_scroll.custom_minimum_size = Vector2(sheet_inner_w, 10.0)
	sheet_panel.add_child(sheet_scroll)
	sheet_content = VBoxContainer.new()
	sheet_content.add_theme_constant_override("separation", 6)
	sheet_content.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	sheet_scroll.add_child(sheet_content)
	_cine_lines = str(Rules.lines.prologue).split("|")
	_cine_labels = []
	for line in _cine_lines:
		var p := _para(str(line), cine_font(), sheet_inner_w - 22.0, HORIZONTAL_ALIGNMENT_CENTER, "semi")
		p.modulate = Color(1, 1, 1, 0)
		sheet_content.add_child(p)
		_cine_labels.append(p)
	var enter := _btn("Enter Ilya", func():
		if tok != _cine_token:
			return
		_cine_token += 1
		close()
		synth.sfx_chapter()
		flyover(func(): narrate("Chapter 1: %s" % str(Rules.story.chapters[0].title), str(Rules.lines.open[0]), func():
			close()
			tour())))
	enter.modulate = Color(1, 1, 1, 0)
	_cine_enter = enter
	var enter_wrap := _flow([enter])
	sheet_content.add_child(enter_wrap)
	call_deferred("_fit_sheet")
	var t0 := get_tree().create_timer(0.3)
	t0.timeout.connect(func(): _cine_step(0, tok))
	var t1 := get_tree().create_timer(3.0)
	t1.timeout.connect(func():
		if tok == _cine_token and is_instance_valid(_cine_enter):
			create_tween().tween_property(_cine_enter, "modulate:a", 1.0, 2.0))

func _cine_step(i: int, tok: int) -> void:
	if tok != _cine_token or i >= _cine_labels.size():
		return
	var lab = _cine_labels[i]
	if not is_instance_valid(lab):
		return
	var nxt_i: int = i + 1
	lab.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lab, "modulate:a", 1.0, 2.0)
	voice.speak("narrator", str(_cine_lines[i]), func():
		if tok != _cine_token:
			return
		var t := get_tree().create_timer(0.35)
		t.timeout.connect(func(): _cine_step(nxt_i, tok)))

func flyover(done: Callable) -> void:
	_fly_token += 1
	var tok := _fly_token
	wide = true
	overlay.visible = false
	_clear_overlay()
	world.overview_mode = true
	world.fill_height = false
	world.ov_p = 0.0
	banner.visible = true
	_layout_banner()
	var end_fly := func():
		if tok != _fly_token:
			return
		_fly_token += 1
		banner.visible = false
		set_play()
		if done.is_valid():
			done.call()
	_fly_skip = end_fly
	var t1 := get_tree().create_timer(2.8)
	t1.timeout.connect(func():
		if tok != _fly_token:
			return
		if calm:
			end_fly.call()
		else:
			var tw := create_tween()
			tw.tween_property(world, "ov_p", 1.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	var t2 := get_tree().create_timer(7.4)
	t2.timeout.connect(func():
		if tok == _fly_token:
			end_fly.call())

func _skip_flyover() -> void:
	if _fly_skip.is_valid():
		_fly_skip.call()

func _ui_narrate(title: String, text: String, next: Callable) -> void:
	_rebuild = func(): _ui_narrate(title, text, next)
	_sheet_begin("story", "flat")
	_sheet_title(title)
	sheet_content.add_child(_para(text, story_font(), sheet_inner_w - 22.0, HORIZONTAL_ALIGNMENT_CENTER))
	sheet_content.add_child(_wide_btn("Continue", next))
	call_deferred("_fit_sheet")

func narrate(title: String, text: String, next: Callable, spoken: String = "") -> void:
	synth.start()
	synth.sfx_chapter()
	_ui_narrate(title, text, next)
	voice.speak("narrator", text if spoken == "" else spoken)

func intro() -> void:
	var i: int = clampi(int(s.chapter), 0, Rules.story.chapters.size() - 1)
	narrate("Chapter %d: %s" % [i + 1, Rules.story.chapters[i].title], str(Rules.lines.open[i]), func(): close())

func ending() -> void:
	var e: String = str(s.ending)
	var t: String = str(Rules.lines.endings.get(e, ""))
	var extra := " The secrets you kept between yourselves are the one thing no court can take."
	if int(s.get("pact", -1)) == 0:
		extra = " The palace, trusted early, remembers who brought it the first pages."
	narrate(e, t + extra, func(): menu(), t)

func _ui_help(next: Callable) -> void:
	var was_paused := paused
	_rebuild = func(): _ui_help(next)
	_sheet_begin("story", "flat")
	var about_title := _label("About", h1_font(), HORIZONTAL_ALIGNMENT_CENTER, "bold", UiKit.HEAD)
	about_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_title.custom_minimum_size = Vector2(maxf(sheet_inner_w - 22.0, 80.0), 0)
	sheet_box.add_child(about_title)
	sheet_box.move_child(about_title, 0)
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var fs: int = base_font()
	var head_col := UiKit.HEAD
	sheet_content.add_child(_label("HOW TO PLAY", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	var move_txt: String
	if touch_ui:
		move_txt = "Tap a spot on the ground to walk there. Drag on the screen for a joystick."
	else:
		move_txt = "WASD or arrow keys to walk. Hold the mouse button to walk toward the cursor."
	sheet_content.add_child(_label("Movement", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	sheet_content.add_child(_para(move_txt, fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	var examine_txt: String
	if touch_ui:
		examine_txt = "Tap the Examine button when a lead is near."
	else:
		examine_txt = "Press E, Space, or Enter to examine a nearby lead."
	sheet_content.add_child(_label("Examine", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	sheet_content.add_child(_para(examine_txt, fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	sheet_content.add_child(_label("Leads and clues", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	sheet_content.add_child(_para("Gold diamonds mark leads. Gold arrows point to distant ones; tap or click an arrow to see its name. Optional leads close with the chapter, so visit them early.", fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	sheet_content.add_child(_label("Evidence board", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	sheet_content.add_child(_para("Click or tap a clue, then a related one. Make three connections before facing Lord Voss, or the case stays unfinished.", fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	sheet_content.add_child(_label("Travel and items", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	var travel_txt: String
	if touch_ui:
		travel_txt = "Map button: travel to unlocked places. Satchel button: view collected items."
	else:
		travel_txt = "Map (M): travel to unlocked places. Satchel (I): view collected items."
	sheet_content.add_child(_para(travel_txt, fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	sheet_content.add_child(_label("Menus", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	var menus_txt: String
	if touch_ui:
		menus_txt = "Menu button: Pause, Timeline, Settings, About."
	else:
		menus_txt = "Pause (Esc or Menu): Timeline, Settings, About."
	sheet_content.add_child(_para(menus_txt + " H opens this About screen.", fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	sheet_content.add_child(_label("Saving", fs, HORIZONTAL_ALIGNMENT_LEFT, "bold", head_col))
	sheet_content.add_child(_para("The game saves automatically.", fs, inner, HORIZONTAL_ALIGNMENT_LEFT))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	sheet_box.add_child(spacer)
	var legal := _para("© 2027 Rainier Pearson Saputra. All rights reserved.\nUnofficial fan project. Not affiliated with the author or publisher of the source material.", 14, inner, HORIZONTAL_ALIGNMENT_CENTER)
	legal.modulate = Color(1, 1, 1, 0.7)
	sheet_box.add_child(legal)
	var btns: Array = ["Got it"]
	if not s.is_empty():
		btns.append("Take the tour")
	var i := 0
	for label in btns:
		var idx := i
		var b := _wide_btn(str(label), func():
			if idx == 0:
				next.call()
			else:
				close()
				tour(true))
		sheet_box.add_child(b)
		i += 1
	if was_paused:
		set_frozen(true)
	call_deferred("_fit_sheet")

func help(next: Callable) -> void:
	var was_paused := paused
	_ui_help(next)
	if was_paused:
		set_frozen(true)

func _ui_settings(back: Callable, from_pause: bool) -> void:
	var was_paused := paused
	_rebuild = func(): _ui_settings(back, from_pause)
	var cls := "story" if from_pause else "main"
	_sheet_begin(cls, "flat")
	_sheet_title("Settings")
	var c := compact()
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var btns: Array = []
	var snd := Button.new()
	snd.text = " "
	snd.tooltip_text = "Sound on or off"
	snd.focus_mode = Control.FOCUS_ALL
	snd.add_theme_stylebox_override("normal", UiKit.card(false, c))
	snd.add_theme_stylebox_override("hover", UiKit.card(true, c))
	snd.add_theme_stylebox_override("pressed", UiKit.card(true, c))
	snd.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var snd_holder := CenterContainer.new()
	snd_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	snd_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snd_holder.add_child(_icon_rect("icon_speaker_on" if audible else "icon_speaker_off", 27.0, 24.0))
	snd.add_child(snd_holder)
	snd.mouse_entered.connect(func():
		if synth != null:
			synth.sfx_hover())
	snd.pressed.connect(func():
		if synth != null:
			synth.start()
			synth.sfx_ui()
		audible = synth.mute()
		voice.set_muted(not audible)
		_rebuild.call())
	btns.append(snd)
	var pref := "✦ " if not from_pause else ""
	var suf := " ✦" if not from_pause else ""
	var motion := _btn(pref + ("Motion: reduced" if calm else "Motion: full") + suf, func():
		calm = not calm
		room_view.calm = calm
		save_settings()
		_rebuild.call(), "quiet" if false else "")
	btns.append(motion)
	if from_pause:
		btns.append(_btn(pref + ("Effects: on" if effects else "Effects: off") + suf, func():
			effects = not effects
			room_view.effects = effects
			save_settings()
			_rebuild.call()))
	btns.append(_btn(pref + (("Button sounds: on" if synth.ui_on else "Button sounds: off")) + suf, func():
		synth.ui_on = not synth.ui_on
		save_settings()
		synth.sfx_ui()
		_rebuild.call()))
	if has_haptics():
		btns.append(_btn(pref + (("Vibration: on" if synth.buzz_on else "Vibration: off")) + suf, func():
			synth.buzz_on = not synth.buzz_on
			save_settings()
			synth.sfx_ui()
			_rebuild.call()))
	btns.append(_btn(pref + ("Hint arrows: on" if arrows else "Hint arrows: off") + suf, func():
		arrows = not arrows
		save_settings()
		_rebuild.call()))
	btns.append(_btn(pref + "Back" + suf, back))
	if from_pause:
		var cols := maxi(1, int(floor((inner + 8.0) / (150.0 + 8.0))))
		sheet_content.add_child(_grid(btns, cols))
	else:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.custom_minimum_size = Vector2(inner, 0)
		for b in btns:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(b)
		sheet_content.add_child(col)
	if from_pause or was_paused:
		set_frozen(true)
	call_deferred("_fit_sheet")

func settings(back: Callable, from_pause: bool) -> void:
	var was_paused := paused
	_ui_settings(back, from_pause)
	if was_paused or from_pause:
		set_frozen(true)

func _ui_pause() -> void:
	_rebuild = func(): _ui_pause()
	set_frozen(true)
	_sheet_begin("story", "flat")
	set_frozen(true)
	_sheet_title("Paused")
	sheet_content.add_child(_para("Sound and animation are stopped while you are here.", story_font(), sheet_inner_w - 22.0, HORIZONTAL_ALIGNMENT_CENTER))
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var cols := maxi(1, int(floor((inner + 8.0) / (150.0 + 8.0))))
	sheet_content.add_child(_grid([
		_btn("Resume", func(): close()),
		_btn("About", func(): help(func(): pause_menu())),
		_btn("Timeline", func(): timeline()),
		_btn("Settings", func(): settings(func(): pause_menu(), true)),
		_btn("Main menu", func(): menu()),
	], cols))
	call_deferred("_fit_sheet")

func pause_menu() -> void:
	if s.is_empty() or wide:
		return
	_ui_pause()

func _ui_timeline() -> void:
	_rebuild = func(): _ui_timeline()
	var was_paused := paused
	_sheet_begin("wide", "flat")
	_sheet_title("Your investigation")
	var over: bool = s.has("ending") and s.ending != ""
	var part := 0.0
	var found := ""
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var fs := base_font()
	var rows: Array = []
	for i in Rules.story.chapters.size():
		var ch: Dictionary = Rules.story.chapters[i]
		var past: bool = over or i < int(s.chapter)
		var now: bool = not over and i == int(s.chapter)
		var title_txt := "Chapter %d: %s%s%s" % [i + 1, (str(ch.title) if (past or now) else "Sealed"), (" · complete" if past else ""), (" · in progress" if now else "")]
		var body := "This part of the story has not unfolded yet."
		if past:
			if i < Rules.lines.shut.size():
				body = str(Rules.lines.shut[i])
			else:
				body = "The story closed with: " + str(s.ending) + "."
		elif now:
			body = str(Rules.lines.open[i])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.custom_minimum_size = Vector2(inner, 0)
		var left := Control.new()
		left.custom_minimum_size = Vector2(18, 0)
		left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := ColorRect.new()
		line.color = Color("#8a6236")
		line.anchor_left = 0.5
		line.anchor_right = 0.5
		line.anchor_bottom = 1.0
		line.offset_left = -1.5
		line.offset_right = 1.5
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.add_child(line)
		var glyph := _label("✦", fs, HORIZONTAL_ALIGNMENT_CENTER, "regular", UiKit.HEAD)
		glyph.offset_left = -8.0
		glyph.offset_right = 26.0
		glyph.offset_bottom = float(fs) + 8.0
		var gsb := StyleBoxFlat.new()
		gsb.bg_color = UiKit.PARCH
		gsb.content_margin_left = 0.0
		gsb.content_margin_right = 0.0
		gsb.content_margin_top = 0.0
		gsb.content_margin_bottom = 0.0
		glyph.add_theme_stylebox_override("normal", gsb)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.add_child(glyph)
		row.add_child(left)
		var right := VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_theme_constant_override("separation", 2)
		row.add_child(right)
		var rmb := MarginContainer.new()
		rmb.add_theme_constant_override("margin_bottom", 10)
		rmb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rmb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.remove_child(right)
		rmb.add_child(right)
		row.add_child(rmb)
		var head := _label(title_txt, int(round(fs * 1.15)), HORIZONTAL_ALIGNMENT_LEFT, "bold", UiKit.HEAD)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.custom_minimum_size = Vector2(inner - 30.0, 0)
		right.add_child(head)
		var body_l := _para(body, fs, inner - 30.0, HORIZONTAL_ALIGNMENT_LEFT, "italic" if (past or now) else "italic")
		if past or now:
			body_l.add_theme_font_override("font", UiKit.font("regular"))
		right.add_child(body_l)
		if past or now:
			var shown: Array = []
			if now:
				shown = Rules.spots_for(s)
			else:
				for q in ch.spots:
					if s.done.has(q.id):
						shown.append(q)
			var main_count := 0
			var got := 0
			for q in shown:
				var key: bool = i == 4 or q.id == "w" or ch.need.has(str(q.get("clue", "")))
				var mark: String = "✓" if s.done.has(q.id) else "○"
				var lab := _label("%s %s%s" % [mark, str(q.name), ("" if key else " (optional)")], fs, HORIZONTAL_ALIGNMENT_LEFT, "regular", UiKit.INK)
				lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lab.custom_minimum_size = Vector2(inner - 30.0, 0)
				right.add_child(lab)
				if now and key:
					main_count += 1
					if s.done.has(q.id):
						got += 1
			if now and main_count > 0:
				part = float(got) / float(main_count)
				found = "%d of %d main leads followed" % [got, main_count]
		rows.append(row)
	var bar := ProgressBar.new()
	bar.max_value = 5.0
	bar.value = 5.0 if over else float(int(s.chapter)) + part
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(inner, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pct: int = int(round(bar.value * 20.0))
	var summary := _para("%d%% of the story · %s · %d clues · %d of 3 connections needed" % [pct, ("case closed" if over else found), s.clues.size(), s.links.size()], fs, inner)
	sheet_content.add_child(summary)
	sheet_content.add_child(bar)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list.custom_minimum_size = Vector2(inner, 0)
	for r in rows:
		list.add_child(r)
	sheet_content.add_child(list)
	sheet_content.add_child(_wide_btn("Back", func(): pause_menu()))
	call_deferred("_fit_sheet")
	if was_paused:
		set_frozen(true)

func timeline() -> void:
	_ui_timeline()

func _ui_board(first: String) -> void:
	_rebuild = func(): _ui_board(first)
	_sheet_begin("wide", "flat")
	var c := compact()
	_sheet_title("Investigation board")
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var fs := base_font()
	var intro_txt: String = "Choose the clue it connects to." if first != "" else "Choose two related clues. %d deductions found; three prove the case." % s.links.size()
	sheet_content.add_child(_para(intro_txt, fs, inner))
	if s.clues.is_empty():
		sheet_content.add_child(_para("No evidence yet. Follow the gold markers.", fs, inner))
	else:
		var wall := PanelContainer.new()
		wall.add_theme_stylebox_override("panel", UiKit.wall_panel(c))
		wall.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet_content.add_child(wall)
		var area := Control.new()
		area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		area.custom_minimum_size = Vector2(0, 60.0)
		wall.add_child(area)
		var grid := GridContainer.new()
		grid.add_theme_constant_override("h_separation", 20 if c else 34)
		grid.add_theme_constant_override("v_separation", 20 if c else 34)
		area.add_child(grid)
		var pad: float = 0.0
		var wall_inner: float = 0.0
		if is_instance_valid(sheet_scroll) and sheet_scroll.size.x > 0.0:
			wall_inner = sheet_scroll.size.x - 22.0 - 12.0 - (20.0 if c else 44.0)
		if wall_inner <= 0.0:
			wall_inner = inner - 12.0 - (20.0 if c else 44.0)
		grid.columns = 2 if c else maxi(1, int(floor((wall_inner + 34.0) / (200.0 + 34.0))))
		var cards: Dictionary = {}
		for clue in s.clues:
			var cid: String = str(clue)
			var label: String = str(Rules.story.clues[cid])
			var b := _btn(label, func(): _board_pick(first, cid), "card")
			var strip := ColorRect.new()
			strip.color = Color("#a3262f")
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.anchor_left = 0.0
			strip.anchor_right = 1.0
			strip.offset_left = 12.0
			strip.offset_right = -12.0
			strip.offset_top = 6.0
			strip.offset_bottom = 13.0
			b.add_child(strip)
			if cid == first:
				b.add_theme_stylebox_override("normal", UiKit.card_plain(true))
				b.add_theme_stylebox_override("hover", UiKit.card_plain(true, true))
			cards[cid] = b
			grid.add_child(b)
		var lines_ctl := BoardLines.new()
		area.add_child(lines_ctl)
		lines_ctl.pairs = []
		for idx in s.links:
			var l = Rules.story.links[int(idx)]
			if cards.has(l[0]) and cards.has(l[1]):
				lines_ctl.pairs.append([cards[l[0]], cards[l[1]]])
		call_deferred("_layout_board", area, grid, lines_ctl)
	if not s.links.is_empty():
		var ul := VBoxContainer.new()
		ul.add_theme_constant_override("separation", 6)
		ul.custom_minimum_size = Vector2(inner, 0)
		for idx in s.links:
			var l2 = Rules.story.links[int(idx)]
			ul.add_child(_para("• " + str(l2[2]), fs, inner - 30.0))
		var ind := MarginContainer.new()
		ind.add_theme_constant_override("margin_left", 30)
		ind.add_child(ul)
		sheet_content.add_child(ind)
	sheet_content.add_child(_wide_btn("Close", func(): close()))
	call_deferred("_fit_sheet")

func board(first: String = "") -> void:
	synth.start()
	_ui_board(first)

func _layout_board(area: Control, grid: GridContainer, lines_ctl: BoardLines) -> void:
	for i in 3:
		await get_tree().process_frame
		if not is_instance_valid(area) or not is_instance_valid(grid):
			return
	grid.position = Vector2.ZERO
	grid.size.x = area.size.x
	await get_tree().process_frame
	if not is_instance_valid(area) or not is_instance_valid(grid):
		return
	var h := 0.0
	for ch in grid.get_children():
		if is_instance_valid(ch) and ch is Control:
			h = maxf(h, ch.position.y + ch.size.y)
	h = maxf(h, 40.0)
	area.custom_minimum_size.y = h
	lines_ctl.position = Vector2.ZERO
	lines_ctl.size = Vector2(area.size.x, h)
	lines_ctl.queue_redraw()
	if sheet_scroll != null and is_instance_valid(sheet_scroll):
		call_deferred("_fit_sheet")

func _board_pick(first: String, c: String) -> void:
	if first == "":
		board(c)
	elif Rules.connect_pair(s, first, c):
		save()
		synth.sfx_connect()
		board()
	else:
		synth.sfx_bad()
		board()

func _ui_atlas() -> void:
	_rebuild = func(): _ui_atlas()
	_sheet_begin("wide", "flat")
	var c := compact()
	_sheet_title("The kingdom of Ilya")
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var mw: float = minf(inner - 16.0, size.y * 0.77)
	var mh: float = mw * 1122.0 / 1402.0
	var wrap := CenterContainer.new()
	wrap.custom_minimum_size = Vector2(inner, 0)
	sheet_content.add_child(wrap)
	var area := Control.new()
	area.custom_minimum_size = Vector2(mw + 16.0, mh + 16.0)
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	wrap.add_child(area)
	var border := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color("#b89a6c")
	sb.set_border_width_all(8)
	sb.draw_center = false
	border.add_theme_stylebox_override("panel", sb)
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(border)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/map_mobile.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.position = Vector2(8, 8)
	bg.size = Vector2(mw, mh)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(bg)
	var pins: Array = []
	var z := 1
	for pl in PLACES:
		var pname: String = str(pl[0])
		var px: float = float(pl[1])
		var py: float = float(pl[2])
		var req: int = int(pl[3])
		var unlocked: bool = int(s.chapter) >= req
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", UiKit.font("semi"))
		b.add_theme_font_size_override("font_size", 9 if c else 15)
		b.add_theme_stylebox_override("normal", UiKit.pin(c))
		b.add_theme_stylebox_override("hover", UiKit.pin(c))
		b.add_theme_stylebox_override("pressed", UiKit.pin(c))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.mouse_entered.connect(func():
			if synth != null:
				synth.sfx_hover())
		var center := Vector2(8.0 + px / 1402.0 * mw, 8.0 + py / 1122.0 * mh)
		b.set_meta("center", center)
		b.set_meta("name", pname)
		b.set_meta("open", unlocked)
		if unlocked:
			b.text = "✦ %s ✦" % pname
			b.tooltip_text = pname
		else:
			b.icon = UiKit.tex("icon_lock")
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_constant_override("icon_max_width", 11)
			b.add_theme_constant_override("h_separation", 6)
			b.text = ""
			b.custom_minimum_size = Vector2(24 if c else 28, 26 if c else 30)
			b.tooltip_text = ""
		b.pressed.connect(func():
			if synth != null:
				synth.start()
				synth.sfx_ui()
			_pin_pressed(b, pins))
		area.add_child(b)
		pins.append(b)
	sheet_content.add_child(_wide_btn("Close", func(): close()))
	call_deferred("_place_pins", pins)
	call_deferred("_fit_sheet")

func _place_pins(pins: Array) -> void:
	await get_tree().process_frame
	for b in pins:
		if not is_instance_valid(b):
			continue
		var mins: Vector2 = b.get_combined_minimum_size()
		b.size = mins
		b.position = (b.get_meta("center") as Vector2) - mins * 0.5

func _pin_pressed(b: Button, pins: Array) -> void:
	if bool(b.get_meta("open")):
		b.z_index += 1
		for pl in PLACES:
			if str(pl[0]) == str(b.get_meta("name")):
				s.x = float(pl[1])
				s.y = float(pl[2])
				break
		save()
		world.cam = Vector2(float(s.x), float(s.y))
		close()
		return
	var was_shown: bool = b.text != ""
	for o in pins:
		if not is_instance_valid(o) or bool(o.get_meta("open")):
			continue
		o.text = ""
		o.z_index = 0
	if not was_shown:
		b.text = str(b.get_meta("name"))
		b.z_index = 1
	call_deferred("_place_pins", pins)

func atlas() -> void:
	if s.is_empty():
		return
	synth.sfx_map()
	_ui_atlas()

func _ui_satchel() -> void:
	_rebuild = func(): _ui_satchel()
	_sheet_begin("wide", "flat")
	var c := compact()
	_sheet_title("Satchel")
	var inner: float = maxf(sheet_inner_w - 22.0, 80.0)
	var fs := base_font()
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 18)
	flow.add_theme_constant_override("v_separation", 18)
	flow.custom_minimum_size = Vector2(inner, 0)
	var any := false
	var cols: int = maxi(1, int(floor((inner + 18.0) / (240.0 + 18.0))))
	var cell: float = (inner - float(cols - 1) * 18.0) / float(cols)
	for clue in s.clues:
		if ITEMS.has(clue):
			any = true
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UiKit.article_panel())
			card.custom_minimum_size = Vector2(cell, 0)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 6)
			card.add_child(v)
			v.add_child(_label(str(ITEMS[clue]), int(round(fs * 1.5)), HORIZONTAL_ALIGNMENT_LEFT, "bold", UiKit.HEAD))
			v.add_child(_para(str(Rules.story.clues[clue]), fs, cell - 24.0))
			flow.add_child(card)
	if any:
		sheet_content.add_child(flow)
	else:
		sheet_content.add_child(_para("Nothing collected yet.", fs, inner))
	sheet_content.add_child(_wide_btn("Close", func(): close()))
	call_deferred("_fit_sheet")

func satchel() -> void:
	if s.is_empty():
		return
	_ui_satchel()

func say(lines_arr: Array, done: Callable, choices: Array = []) -> void:
	_clear_overlay()
	overlay.visible = false
	banner.visible = false
	voice.hush()
	unpause_audio()
	synth.sfx_page()
	say_lines = lines_arr
	say_i = 0
	say_done = done
	say_choices = choices
	_place_dialogue()
	_say_show()

func _place_dialogue() -> void:
	var c := compact()
	var target: BoxContainer = dlg_v if c else dlg_h
	var other: BoxContainer = dlg_h if c else dlg_v
	for ch in other.get_children():
		other.remove_child(ch)
	if dlg_portrait.get_parent() != target:
		if dlg_portrait.get_parent() != null:
			dlg_portrait.get_parent().remove_child(dlg_portrait)
		if dlg_box.get_parent() != null:
			dlg_box.get_parent().remove_child(dlg_box)
		target.add_child(dlg_portrait)
		target.add_child(dlg_box)
	dlg_h.visible = not c
	dlg_v.visible = c
	var pw: float = 88.0 if c else minf(330.0, size.x * 0.30)
	var ph: float = pw * 560.0 / 480.0
	dlg_portrait.visible = (dlg_portrait.texture != null) and not short_screen()
	dlg_portrait.custom_minimum_size = Vector2(pw, ph)
	(dlg_portrait.material as ShaderMaterial).set_shader_parameter("box_size", Vector2(pw, ph))
	dlg_box.add_theme_stylebox_override("panel", UiKit.box(c))
	dlg_box.custom_minimum_size = Vector2(0, 0 if c else 170.0)
	dlg_speaker.add_theme_font_size_override("font_size", 24 if c else 28)
	dlg_text.add_theme_font_size_override("font_size", 16 if c else 19)
	dlg_content.add_theme_constant_override("separation", 4 if c else 6)
	_layout_dialogue()

func _layout_dialogue() -> void:
	if not dlg.visible:
		return
	var c := compact()
	var w: float = minf(1000.0, size.x * 0.95)
	var bottom: float = 8.0 if c else 22.0
	dlg_root.size.x = w
	var mh: float = dlg_root.get_combined_minimum_size().y
	dlg_root.position = Vector2((size.x - w) * 0.5, maxf(0.0, size.y - bottom - mh))
	dlg_root.size = Vector2(w, mh)

func _say_show() -> void:
	var raw: String = str(say_lines[say_i])
	var idx: int = raw.find("|")
	var w: String = raw.substr(0, idx) if idx >= 0 else raw
	var text: String = raw.substr(idx + 1) if idx >= 0 else ""
	var id := ""
	if w == "H":
		id = str(s.hero)
	elif w == "O":
		id = "paedyn" if s.hero == "kai" else "kai"
	else:
		id = w
	var who: Dictionary = {}
	if id != "" and Rules.meta.cast.has(id):
		who = Rules.meta.cast[id]
	dlg_speaker.text = str(who.n) if not who.is_empty() else "Investigation"
	var tex: Texture2D = _portrait(id) if not who.is_empty() else null
	dlg_portrait.texture = tex
	dlg_portrait.visible = tex != null
	say_text = text
	dlg_text.text = say_text
	dlg_text.visible_characters = 0
	for ch in dlg_nav.get_children():
		ch.queue_free()
	dlg_nav.visible = false
	type_n = 0
	type_t = 0.0
	typing_active = true
	advance_cb = _say_finish
	_place_dialogue()
	voice.speak(id if id != "" else "narrator", text)
	_refresh_dialogue_fit()
	dlg.visible = true

func _refresh_dialogue_fit() -> void:
	if _say_layout_busy:
		return
	_say_layout_busy = true
	var c := compact()
	var w: float = minf(1000.0, size.x * 0.95)
	var pw: float = 88.0 if c else minf(330.0, size.x * 0.30)
	var sw: float = w - pw - 14.0
	if sw < 10.0:
		sw = dlg_scroll.size.x
	if sw > 10.0:
		dlg_content.custom_minimum_size.x = maxf(80.0, sw - (14.0 if c else 0.0) - 2.0)
	var ch: float = dlg_content.get_combined_minimum_size().y
	var pad_v: float = 28.0 if c else 44.0
	var max_h: float = maxf(40.0, size.y * ((0.70 if short_screen() else 0.52)) - pad_v) if c else 2000.0
	dlg_scroll.custom_minimum_size.y = minf(ch, max_h)
	_layout_dialogue()
	_say_layout_busy = false

func _say_finish() -> void:
	if typing_active:
		typing_active = false
		type_n = say_text.length()
		dlg_text.visible_characters = -1
	_say_buttons()
	_refresh_dialogue_fit()

func _say_buttons() -> void:
	for ch in dlg_nav.get_children():
		ch.queue_free()
	var c := compact()
	var last: bool = say_i == say_lines.size() - 1
	var has_choices: bool = last and not say_choices.is_empty()
	dlg_nav.columns = 1
	dlg_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if has_choices:
		advance_cb = Callable()
		for ch2 in say_choices:
			var cb: Callable = ch2[1]
			var b := _btn(str(ch2[0]), cb)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dlg_nav.add_child(b)
		var away := _btn("Step away", func(): close(), "quiet")
		away.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dlg_nav.add_child(away)
	else:
		advance_cb = _say_next
		var cont := _btn("Continue", func(): _say_next())
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL if c else Control.SIZE_SHRINK_BEGIN
		dlg_nav.add_child(cont)
	dlg_nav.visible = true

func _say_next() -> void:
	var last: bool = say_i == say_lines.size() - 1
	if last:
		var d: Callable = say_done
		close()
		if d.is_valid():
			d.call()
	else:
		say_i += 1
		_say_show()

func examine(p: Dictionary) -> void:
	var rid: String = ROOM_OF.get(p.id, "")
	if rid != "":
		room_view.open(rid, WorldView.WHO.get(p.id, ""), str(s.hero))
		room_view.effects = effects
		room_view.calm = calm
		room_view.visible = true
	else:
		room_view.visible = false
	if p.id == "t" and s.links.size() < 3:
		var was_paused := paused
		_sheet_begin("story", "flat")
		_rebuild = func(): _ui_thin_case(p)
		set_frozen(false)
		_sheet_title("Your case is thin")
		sheet_content.add_child(_para("You have %d of the 3 deductions needed. Confronting Voss now ends the story unresolved." % s.links.size(), story_font(), sheet_inner_w - 22.0, HORIZONTAL_ALIGNMENT_CENTER))
		sheet_content.add_child(_flow([_btn("Return to the board", func(): board()), _btn("Confront him anyway", func(): _examine_go(p), "quiet")]))
		call_deferred("_fit_sheet")
		if was_paused:
			set_frozen(true)
	else:
		_examine_go(p)

func _ui_thin_case(p: Dictionary) -> void:
	_rebuild = func(): _ui_thin_case(p)
	_sheet_begin("story", "flat")
	_sheet_title("Your case is thin")
	sheet_content.add_child(_para("You have %d of the 3 deductions needed. Confronting Voss now ends the story unresolved." % s.links.size(), story_font(), sheet_inner_w - 22.0, HORIZONTAL_ALIGNMENT_CENTER))
	sheet_content.add_child(_flow([_btn("Return to the board", func(): board()), _btn("Confront him anyway", func(): _examine_go(p), "quiet")]))
	call_deferred("_fit_sheet")

func _examine_go(p: Dictionary) -> void:
	var opts: Array = []
	if p.has("puzzle"):
		opts = p.puzzle.options
	elif p.has("choice"):
		opts = p.choice
	var prefix := ""
	if p.id != "s" and p.id != "w":
		prefix = str(p.get("who", ""))
	var last_line: String = prefix + "|" + str(p.text)
	if p.has("puzzle"):
		last_line += " " + str(p.puzzle.q)
	var lines_arr: Array = []
	for t in Rules.lines.talk.get(p.id, []):
		lines_arr.append(t)
	lines_arr.append(last_line)
	var choices: Array = []
	for i in opts.size():
		var idx: int = i
		choices.append([str(opts[i]), func(): _act(p, idx)])
	say(lines_arr, func(): _act(p, -1), choices)

func _act(p: Dictionary, n: int) -> void:
	var before: int = int(s.chapter)
	if p.id == "w":
		s["pact"] = n
	if not Rules.resolve(s, p, n):
		synth.sfx_bad()
		say(["|That does not fit. Read the clue again."], func(): examine(p))
		return
	save()
	synth.sfx_clue()
	var after := func():
		if s.has("ending") and s.ending != "":
			ending()
		elif int(s.chapter) > before:
			narrate("%s, closed" % str(Rules.story.chapters[before].title), str(Rules.lines.shut[before]), func(): intro())
		else:
			close()
	var text := "You agree on a course, for now."
	if p.has("clue"):
		text = "Evidence recorded. " + str(Rules.story.clues[p.clue])
	elif p.id == "t":
		text = "The court has heard you."
	say(["|" + text], after)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
		if not synth.started:
			synth.start()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if splash != null and is_instance_valid(splash):
		return
	var k: int = ke.keycode
	if banner.visible:
		if k == KEY_ESCAPE or k == KEY_E or k == KEY_SPACE or k == KEY_ENTER:
			_skip_flyover()
			accept_event()
		return
	if s.is_empty() or wide:
		return
	var fo := get_viewport().gui_get_focus_owner()
	var on_button: bool = fo is Button
	if k == KEY_E or k == KEY_SPACE or k == KEY_ENTER:
		if on_button and k != KEY_E:
			return
		if advance_cb.is_valid():
			advance_cb.call()
			accept_event()
		elif not busy() and not near_spot.is_empty():
			examine(near_spot)
			accept_event()
	elif k == KEY_ESCAPE:
		if busy():
			close()
		else:
			pause_menu()
		accept_event()
	elif not busy():
		if k == KEY_H:
			help(func(): close())
		elif k == KEY_M:
			atlas()
		elif k == KEY_J:
			board()
		elif k == KEY_I:
			satchel()

func _notification(what: int) -> void:
	if synth == null or voice == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_suspend_bg()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_resume_bg()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not s.is_empty():
			save()

func _on_resized() -> void:
	_sync_vignette()
	if tour_layer != null and tour_layer.visible:
		_show_tour_step()
	var c := compact()
	if c != _compact_now:
		_compact_now = c
		_build_dock()
		_layout_banner()
		if not s.is_empty() and not overlay.visible:
			_place_dialogue()
	if dlg.visible:
		_place_dialogue()
		_refresh_dialogue_fit()
	_layout_hud()
	if overlay.visible and _rebuild.is_valid() and not _rebuild_queued:
		_rebuild_queued = true
		call_deferred("_rebuild_after_resize")

func _rebuild_after_resize() -> void:
	_rebuild_queued = false
	if not overlay.visible or not _rebuild.is_valid():
		return
	var was := paused
	_rebuild.call()
	if was:
		set_frozen(true)

func _layout_banner() -> void:
	if banner_card == null:
		return
	var sc: float = 0.7 if compact() else 1.0
	banner_card.scale = Vector2(sc, sc)
	banner_card.position = Vector2(size.x * 0.04, size.y * 0.05)

func _layout_hud() -> void:
	if goal_btn == null or dock == null:
		return
	var c := compact()
	var tfs: int = 14 if c else 19
	var sfs: int = 12 if c else 17
	goal_title.add_theme_font_size_override("font_size", tfs)
	goal_span.add_theme_font_size_override("font_size", sfs)
	var title_w: float = UiKit.font("bold").get_string_size(goal_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
	var title_h: float = UiKit.font("bold").get_height(tfs)
	var max_w: float = (0.92 * size.x) if c else minf(440.0, 0.70 * size.x)
	var gw: float = clampf(title_w + 50.0, 130.0, max_w)
	goal_span.custom_minimum_size = Vector2(maxf(gw - 48.0, 60.0), 0)
	var span_h: float = goal_span.get_combined_minimum_size().y if goal_span.visible else 0.0
	var gh: float = title_h + span_h + 22.0
	goal_btn.custom_minimum_size = Vector2(gw, gh)
	goal_btn.size = Vector2(gw, gh)
	goal_wrap.position = Vector2(24.0, 11.0)
	goal_wrap.size = Vector2(maxf(gw - 48.0, 40.0), gh - 22.0)
	goal_btn.position = Vector2(8.0 if c else 16.0, 8.0 if c else 10.0)
	var dh: float = dock.get_combined_minimum_size().y
	if c:
		dock.size = Vector2(size.x - 16.0, dh)
		dock.position = Vector2(8.0, size.y - 8.0 - dh)
	else:
		var dw: float = dock.get_combined_minimum_size().x
		dock.size = Vector2(dw, dh)
		dock.position = Vector2(size.x - 16.0 - dw, 10.0)
	if act_btn != null:
		var aw: float = act_btn.get_combined_minimum_size().x
		var ah: float = act_btn.get_combined_minimum_size().y
		act_btn.size = Vector2(aw, ah)
		var max_aw: float = 0.92 * size.x if c else size.x
		if aw > max_aw:
			aw = max_aw
			act_btn.size.x = aw
		act_btn.position = Vector2((size.x - aw) * 0.5, size.y - (100.0 if c else 44.0) - ah)

func _process(delta: float) -> void:
	if typing_active and dlg.visible:
		type_t += delta * 1000.0
		while type_t >= 18.0 and typing_active:
			type_t -= 18.0
			type_n += 2
			if type_n >= say_text.length():
				type_n = say_text.length()
				dlg_text.visible_characters = -1
				_say_finish()
			else:
				dlg_text.visible_characters = type_n
	if room_view.visible and not dlg.visible and not overlay.visible:
		room_view.visible = false
	if dlg.visible:
		_layout_dialogue()
		if not _say_layout_busy:
			_refresh_dialogue_fit()
	if room_view.visible:
		room_view.effects = effects
		room_view.calm = calm
		room_view.bottom_pad = (dlg_box.size.y + 26.0) if dlg.visible else 0.0
	var playing: bool = playing_state()
	world.active = playing and not room_view.visible and not paused
	hud.visible = playing and not room_view.visible
	if not hud.visible:
		act_btn.visible = false
		return
	var c := compact()
	goal_title.add_theme_font_size_override("font_size", 14 if c else 19)
	var info := ""
	if not s.is_empty():
		var ch: Dictionary = Rules.story.chapters[int(s.chapter)]
		var left: Array = []
		for q in world.active_spots():
			if not s.done.has(q.id):
				left.append(str(q.name))
		info = "Chapter %d: %s|%s Leads: %s." % [int(s.chapter) + 1, str(ch.title), str(ch.goal), (", ".join(left) if not left.is_empty() else "none")]
	if info != goal_info:
		goal_info = info
		var sp: PackedStringArray = info.split("|")
		goal_title.text = (sp[0] + " ▾") if sp.size() > 0 else ""
		goal_span.text = sp[1] if sp.size() > 1 else ""
		_layout_hud()
	dock.visible = not (c and dlg.visible)
	var show_act: bool = not near_spot.is_empty() and not busy() and world.active
	act_btn.visible = show_act
	if show_act:
		var t: String = "Examine: %s%s" % [str(near_spot.name), ("" if touch_ui else " (E)")]
		if act_btn.text != t:
			act_btn.text = t
			act_btn.custom_minimum_size = Vector2(0, 0)
			_layout_hud()
