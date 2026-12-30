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

## 卡面：5 星有金粉、4 星有銀粉，會閃動；back＝卡背
const GLITTER := "shader_type canvas_item;
uniform vec3 col; uniform vec3 hi;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float spark(vec2 uv, vec2 n, float seed, float size) {
	vec2 g = uv * n; vec2 c = floor(g); vec2 f = fract(g) - 0.5;
	float r = h(c + seed);
	f -= (vec2(h(c + seed + 3.7), h(c + seed + 9.1)) - 0.5) * 0.6;
	float tw = pow(max(0.0, sin(TIME * (1.1 + r * 2.4) + r * 40.0)), 10.0);
	float d = exp(-dot(f, f) * size) + 0.8 * (exp(-abs(f.x) * 34.0 - abs(f.y) * 7.0) + exp(-abs(f.y) * 34.0 - abs(f.x) * 7.0));
	return d * tw * step(0.45, r);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 q = (UV - vec2(0.5, 0.4)) / vec2(0.5, 0.6);
	float w = smoothstep(0.35, 1.1, dot(q, q)) + 0.05;
	float s = spark(UV, vec2(9.0, 12.0), 1.0, 70.0) + 0.8 * spark(UV, vec2(17.0, 22.0), 5.0, 50.0);
	float b = UV.x + UV.y * 0.55 - fract(TIME * 0.23) * 3.2 + 0.5;
	float band = exp(-b * b * 90.0);
	COLOR = vec4(t.rgb + hi * s * w * 1.1 + col * band * (0.22 + 0.5 * w), t.a);
}"
static var _mats: Dictionary = {}

static func card(id: String) -> TextureRect:
	var t := pic("cards/" + id)
	t.material = foil(int(StoryManager.card(id).get("stars", 0)))
	return t

static func foil(stars: int) -> ShaderMaterial:
	if stars < 4:
		return null
	if not _mats.has(stars):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = GLITTER
		m.set_shader_parameter("col", Vector3(1.0, 0.78, 0.3) if stars == 5 else Vector3(0.8, 0.88, 1.0))
		m.set_shader_parameter("hi", Vector3(1.0, 0.9, 0.55) if stars == 5 else Vector3(0.95, 0.98, 1.0))
		_mats[stars] = m
	return _mats[stars]

## 比較俐落的兩種字（新選單、抽卡大字用）
static func sans() -> Font:
	return load("res://assets/fonts/menu_sans.otf")

static func serif() -> Font:
	return load("res://assets/fonts/menu_serif.otf")

## 標題字：0 是原本的《星光秘密頻道》，1～8 是候選
static func logo() -> TextureRect:
	return pic("ui/logo" + (str(StoryManager.title_id) if StoryManager.title_id > 0 else ""))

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
	parent.add_child(load("res://scripts/alive.gd").make("ui/menu_bg", 0.6))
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
