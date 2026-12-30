extends RefCounted
## 共用的介面零件

const INK := Color("4a2a6b")
const PINK := Color("ff6fae")
const DEEP := Color("7a4bd0")
const GOLD := Color("e8b04a")
const CREAM := Color("fff8fd")

static func tex(p: String) -> Texture2D:
	return load("res://assets/%s.webp" % p)

static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

static func pic(p: String, cover := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(p) if p != "" else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func at(c: Control, x: float, y: float, w: float, h: float) -> Control:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c

static func label(t: String, size := 28, col := INK, out := 0, out_col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if out > 0:
		l.add_theme_constant_override("outline_size", out)
		l.add_theme_color_override("font_outline_color", out_col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func box(bg: Color, r := 22, border := 0, bc := Color.WHITE, shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(r)
	s.set_border_width_all(border)
	s.border_color = bc
	s.corner_detail = 10
	if shadow > 0:
		s.shadow_size = shadow
		s.shadow_color = Color(0.3, 0.1, 0.45, 0.28)
		s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func panel(bg := Color(1, 0.985, 1, 0.95), r := 30) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(bg, r, 5, GOLD, 16))
	return p

## 圓角按鈕
static func button(t: String, cb: Callable, col := PINK, size := 28) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.75))
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_color_override("font_outline_color", col.darkened(0.32))
	b.add_theme_stylebox_override("normal", box(col, 28, 4, Color(1, 1, 1, 0.95), 7))
	b.add_theme_stylebox_override("hover", box(col.lightened(0.1), 28, 4, Color.WHITE, 9))
	b.add_theme_stylebox_override("pressed", box(col.darkened(0.12), 28, 4, Color.WHITE, 3))
	b.add_theme_stylebox_override("disabled", box(Color("b9b0c6"), 28, 4, Color(1, 1, 1, 0.8), 3))
	b.pressed.connect(func() -> void:
		Au.sfx("select")
		cb.call())
	return b

## 畫在底圖上的按鈕：只負責點擊範圍與按下的亮光
static func hot(x: float, y: float, w: float, h: float, cb: Callable, snd := "select") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	at(b, x, y, w, h)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.14), int(minf(w, h) / 2.0)))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.38), int(minf(w, h) / 2.0)))
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Au.sfx(snd)
		cb.call())
	return b

## 手機瀏海、圓角要讓開的寬度（左右取大的，畫面才會置中）
static func inset(c: Control) -> float:
	if not OS.has_feature("web") or not c.is_inside_tree():
		return 0.0
	return float(JavaScriptBridge.eval("window.SAFE?SAFE():0")) * c.get_viewport_rect().size.x

## 選單共用的柔和背景
static func soft(parent: Control, veil := 0.4) -> void:
	parent.add_child(full(pic("ui/menu_bg", true)))
	var v := ColorRect.new()
	v.color = Color(1.0, 0.95, 1.0, veil)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(full(v))

static func back(parent: Control, cb: Callable) -> void:
	parent.add_child(at(button("返回", cb, Color("9a8fd8"), 26), 22 + inset(parent), 18, 130, 62))

static func pop(c: Control, d := 0.3) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, d * 0.6)

## 蓋在最上層的小視窗；回傳視窗本體，關閉用 dim.queue_free()
static func dialog(parent: Control, w: float, h: float) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.17, 0.07, 0.3, 0.62)
	full(dim)
	parent.add_child(dim)
	var p := panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -w / 2; p.offset_right = w / 2; p.offset_top = -h / 2; p.offset_bottom = h / 2
	dim.add_child(p)
	pop(p)
	return [dim, p]
