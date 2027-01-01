class_name UiKit
extends RefCounted

const INK := Color("#241a26")
const PARCH := Color("#e9dcc6")
const GOLD := Color("#c59b55")
const HEAD := Color("#3b2414")
const WALL_BG := Color("#6a4a34")
const WALL_EDGE := Color("#3d2a20")
const RED := Color("#a3262f")
const CARD_EDGE := Color("#5b4033")

static var _fonts: Dictionary = {}
static var _tex: Dictionary = {}

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/ui/%s.png" % name)
	return _tex[name]

static func font(kind: String) -> Font:
	if _fonts.is_empty():
		_fonts["regular"] = load("res://assets/fonts/CrimsonText-Regular.ttf")
		_fonts["italic"] = load("res://assets/fonts/CrimsonText-Italic.ttf")
		_fonts["semi"] = load("res://assets/fonts/CrimsonText-SemiBold.ttf")
		_fonts["bold"] = load("res://assets/fonts/CrimsonText-Bold.ttf")
		_fonts["bolditalic"] = load("res://assets/fonts/CrimsonText-BoldItalic.ttf")
	return _fonts[kind]

static func _sbox(sb: StyleBoxTexture, tm: Array, em: Array, cm: Array) -> StyleBoxTexture:
	sb.texture_margin_left = tm[0]
	sb.texture_margin_top = tm[1]
	sb.texture_margin_right = tm[2]
	sb.texture_margin_bottom = tm[3]
	sb.expand_margin_left = em[0]
	sb.expand_margin_top = em[1]
	sb.expand_margin_right = em[2]
	sb.expand_margin_bottom = em[3]
	sb.content_margin_left = cm[0]
	sb.content_margin_top = cm[1]
	sb.content_margin_right = cm[2]
	sb.content_margin_bottom = cm[3]
	return sb

static func card(hover: bool = false, compact: bool = false) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("card_hover" if hover else "card_normal")
	var c := 8.0 if compact else 9.0
	return _sbox(sb, [70, 61, 70, 49], [40, 40, 40, 28], [24, c, 24, c])

static func pin(compact: bool = false) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("card_pin")
	var p := 4.0 if compact else 8.0
	var q := 2.0 if compact else 3.0
	return _sbox(sb, [45, 39, 45, 43], [24, 24, 24, 28], [p, q, p, q])

static func box(compact: bool = false) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("panel_box")
	var p := 14.0 if compact else 22.0
	var q := 14.0 if compact else 30.0
	return _sbox(sb, [94, 94, 94, 124], [70, 70, 70, 100], [q, p, q, p])

static func story(compact: bool = false) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("panel_story")
	var p := 22.0 if compact else 30.0
	var q := 18.0 if compact else 36.0
	return _sbox(sb, [116, 116, 116, 124], [80, 80, 80, 100], [q, p, q, p])

static func card_plain(on: bool = false, hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#ffd98a") if on else (Color("#f0e3cd") if hover else PARCH)
	sb.border_color = CARD_EDGE
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_width_top = 8
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

static func hero(on: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#f4ead8") if on else PARCH
	sb.border_color = CARD_EDGE
	sb.set_border_width_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

static func wall_panel(compact: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WALL_BG
	sb.border_color = WALL_EDGE
	sb.set_border_width_all(6)
	var p := 10.0 if compact else 22.0
	sb.content_margin_left = p
	sb.content_margin_right = p
	sb.content_margin_top = p
	sb.content_margin_bottom = p
	return sb

static func article_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = GOLD
	sb.set_border_width_all(1)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb

static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font("regular")
	th.default_font_size = 19
	th.set_color("font_color", "Label", INK)
	th.set_constant("line_spacing", "Label", 5)
	th.set_color("font_color", "Button", HEAD)
	th.set_color("font_hover_color", "Button", HEAD)
	th.set_color("font_pressed_color", "Button", HEAD)
	th.set_color("font_focus_color", "Button", HEAD)
	th.set_color("font_hover_pressed_color", "Button", HEAD)
	th.set_color("font_disabled_color", "Button", Color(HEAD.r, HEAD.g, HEAD.b, 0.6))
	th.set_font("font", "Button", font("semi"))
	th.set_font_size("font_size", "Button", 19)
	th.set_stylebox("normal", "Button", card(false))
	th.set_stylebox("hover", "Button", card(true))
	th.set_stylebox("pressed", "Button", card(true))
	th.set_stylebox("disabled", "Button", card(false))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var track := StyleBoxTexture.new()
	track.texture = tex("scroll_track")
	track.content_margin_left = 14.0
	track.content_margin_right = 0.0
	th.set_stylebox("scroll", "VScrollBar", track)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxTexture.new()
		g.texture = tex("scroll_grabber_hover" if k != "grabber" else "scroll_grabber")
		g.texture_margin_top = 12.0
		g.texture_margin_bottom = 12.0
		th.set_stylebox(k, "VScrollBar", g)
	var pbg := StyleBoxTexture.new()
	pbg.texture = tex("progress_bg")
	pbg.texture_margin_left = 6.0
	pbg.texture_margin_right = 6.0
	pbg.texture_margin_top = 6.0
	pbg.texture_margin_bottom = 6.0
	var pfill := StyleBoxTexture.new()
	pfill.texture = tex("progress_fill")
	pfill.texture_margin_left = 6.0
	pfill.texture_margin_right = 6.0
	pfill.texture_margin_top = 6.0
	pfill.texture_margin_bottom = 6.0
	th.set_stylebox("background", "ProgressBar", pbg)
	th.set_stylebox("fill", "ProgressBar", pfill)
	th.set_font_size("font_size", "ProgressBar", 0)
	return th
