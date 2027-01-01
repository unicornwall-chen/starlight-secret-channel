extends RefCounted
## 共用的介面零件

const INK := Color("4a2a6b")
const PINK := Color("ff6fae")
const DEEP := Color("7a4bd0")
const GOLD := Color("e8b04a")
const CREAM := Color("fff8fd")

## 定案的樣子（2026-12-31）：標題與選單版型在 story_manager.gd 的 title_id、menu_style；
## WALL＝其他畫面用節目牆風格（改成 false 就回到原本的粉彩風格）。全部設定集見 archive/README.md
const WALL := true
const NAVY := Color("0c0a24")
const RED := Color("ff4f6f")
const SKY := Color("4fc3ff")
const YEL := Color("ffd27a")
const MINT := Color("6fe0b0")
const VIO := Color("b18cff")
const ROSE := Color("ff8fc8")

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

## 卡面：5 星有金粉，會閃動；back＝卡背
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
## 4 星閃箔卡：遮罩紅＝亮片、綠＝燙金（assets/cards/foil，由 tools/build_foil.py 產生）
const SEQUIN := "shader_type canvas_item;
uniform sampler2D mask : hint_default_black, filter_linear;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
vec3 flake(vec2 uv, vec2 n, float seed) {
	vec2 g = uv * n; g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 c = floor(g); vec2 f = fract(g) - 0.5;
	float r = h(c + seed); float q = h(c + seed + 7.3);
	float on = pow(max(0.0, cos(r * 6.283 + TIME * (0.5 + q * 0.5) + (uv.x + uv.y) * 5.0)), 14.0);
	vec3 hue = 0.62 + 0.38 * cos(6.283 * (q + vec3(0.0, 0.33, 0.67)));
	return hue * on * smoothstep(0.5, 0.36, length(f)) * step(0.35, h(c + seed + 2.1));
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 m = texture(mask, UV).rgb;
	float b = UV.x + UV.y * 0.55 - fract(TIME * 0.2) * 3.2 + 0.5;
	float band = exp(-b * b * 46.0);
	vec3 s = flake(UV, vec2(44.0, 66.0), 1.0) * 0.75 + flake(UV, vec2(23.0, 34.5), 9.0) * 0.45;
	vec3 rain = 0.5 + 0.5 * cos(6.283 * (UV.x * 1.3 + UV.y * 0.9 - TIME * 0.12 + vec3(0.0, 0.33, 0.67)));
	vec3 o = t.rgb + m.r * (s * (0.75 + 1.1 * band) + rain * (0.05 + 0.22 * band));
	o += m.g * vec3(1.0, 0.86, 0.5) * (0.10 + 0.10 * sin(TIME * 1.4 + UV.x * 9.0 - UV.y * 6.0) + 0.75 * band);
	COLOR = vec4(o + vec3(0.10) * band * (1.0 - m.r) * (1.0 - m.g), t.a);
}"
static var _mats: Dictionary = {}

static func card(id: String) -> TextureRect:
	var t := pic("cards/" + id)
	t.material = foil(int(StoryManager.card(id).get("stars", 0)), id)
	return t

static func foil(stars: int, id := "") -> ShaderMaterial:
	if stars < 4:
		return null
	if stars == 4 and id != "":
		if not _mats.has(id):
			var q := ShaderMaterial.new()
			if not _mats.has("sequin"):
				_mats.sequin = Shader.new()
				_mats.sequin.code = SEQUIN
			q.shader = _mats.sequin
			q.set_shader_parameter("mask", load("res://assets/cards/foil/%s.webp" % id))
			_mats[id] = q
		return _mats[id]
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
	var f: FontFile = load("res://assets/fonts/menu_sans.otf")
	if f.fallbacks.is_empty(): f.fallbacks = [body()]
	return f

static func serif() -> Font:
	var f: FontFile = load("res://assets/fonts/menu_serif.otf")
	if f.fallbacks.is_empty(): f.fallbacks = [body()]
	return f

## 標題字：0 是原本的《星光秘密頻道》，1～8 是候選
static func logo() -> TextureRect:
	return pic("ui/logo" + (str(StoryManager.title_id) if StoryManager.title_id > 0 else ""))

## 內文用的粗體（大字用 sans）
static func body() -> Font:
	var f: FontFile = load("res://assets/fonts/menu_body.otf")
	if f.fallbacks.is_empty(): f.fallbacks = [load("res://assets/fonts/huninn.ttf")]     # 「凪」只有圓體有
	return f

## 粉彩版的深色字，放到深色底上要變亮
static func ink(c: Color) -> Color:
	if not WALL or c.get_luminance() > 0.62 or c == NAVY:
		return c
	if c == INK:
		return Color("f2f3ff")
	return Color.from_hsv(c.h, c.s * 0.55, 1.0 if c.s > 0.5 else 0.86, c.a)

static func at(c: Control, x: float, y: float, w: float, h: float) -> Control:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c

static func label(t: String, size := 28, col := INK, out := 0, out_col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	if WALL:
		l.add_theme_font_override("font", sans() if size >= 34 else body())
		if out == 0:
			col = ink(col)
		elif out_col.get_luminance() < 0.7:
			out = int(out * 0.62)
			out_col = Color(NAVY, 0.92)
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
	if WALL:
		p.add_theme_stylebox_override("panel", box(Color(0.055, 0.05, 0.16, 0.96), 8, 2, Color(1, 1, 1, 0.30), 18))
		p.draw.connect(func() -> void: p.draw_rect(Rect2(0, 0, p.size.x, 5), RED))
		return p
	p.add_theme_stylebox_override("panel", box(bg, r, 5, GOLD, 16))
	return p

## 圓角按鈕
static func button(t: String, cb: Callable, col := PINK, size := 28) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	if WALL:
		_flat(b, col)
		b.pressed.connect(func() -> void:
			Au.sfx("select")
			cb.call())
		return b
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

## 節目牆風格的按鈕：方正、純色；次要按鈕是深底白框
static func _flat(b: Button, col: Color) -> void:
	var m := {PINK: RED, Color("5b8def"): SKY, Color("4a7fe0"): SKY, Color("35b59b"): MINT, Color("e08a3c"): YEL}
	var c: Color = m.get(col, col)
	var ghost: bool = not m.has(col) and col != YEL and col != RED
	var dark: bool = not ghost and c != RED
	b.add_theme_font_override("font", sans())
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(n, NAVY if dark else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.38))
	var bg := Color(0.09, 0.085, 0.24, 0.90) if ghost else c
	var line := Color(1, 1, 1, 0.45)
	b.add_theme_stylebox_override("normal", box(bg, 6, 2 if ghost else 0, line, 5))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.14), 6, 2 if ghost else 0, Color.WHITE, 7))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.16), 6, 2 if ghost else 0, Color.WHITE, 2))
	b.add_theme_stylebox_override("disabled", box(Color(0.10, 0.10, 0.22, 0.75), 6, 2, Color(1, 1, 1, 0.14)))

## 節目牆的底：壓暗的攝影棚＋細格線
static func wall(parent: Control, img := "bg/stage_studio", veil := 0.90) -> void:
	parent.add_child(load("res://scripts/alive.gd").make(img, 0.4))
	var c := full(Control.new())
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.035, 0.035, 0.11, veil))
		for i in int(c.size.x / 46) + 1: c.draw_line(Vector2(i * 46, 0), Vector2(i * 46, c.size.y), Color(0.45, 0.6, 1.0, 0.055), 1.0)
		for i in int(c.size.y / 46) + 1: c.draw_line(Vector2(0, i * 46), Vector2(c.size.x, i * 46), Color(0.45, 0.6, 1.0, 0.055), 1.0))
	parent.add_child(c)

## 每個畫面上方的標題：大字＋英文小標籤
static func head(parent: Control, t: String, en: String, col: Color) -> Label:
	var m := inset(parent)
	var l := label(t, 42, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(at(l, 176 + m, 16, 700, 62))
	var w := l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	parent.add_child(tag(en, col, 176 + m + w + 20, 34))
	return l

## 純色小標籤
static func tag(t: String, col: Color, x: float, y: float, size := 16) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(col, 0))
	var l := label(t, size, NAVY)
	l.add_theme_color_override("font_color", NAVY)
	l.add_theme_font_override("font", sans())
	var w := 22.0 + sans().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at(p, x, y, w, size + 14)
	p.add_child(at(l, 0, -1, w, size + 14))
	return p

## 右上角的數字格（星光、星塵、卡片數）
static func chip(parent: Control, icon: String, t: String, x: float) -> Label:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(Color(0.05, 0.04, 0.14, 0.78), 6, 2, Color(1, 1, 1, 0.28)))
	parent.add_child(at(p, x, 24, 152, 50))
	p.add_child(at(pic("ui/line_" + icon), 10, 8, 34, 34))
	var l := label(t, 24, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(at(l, 54, 2, 94, 46))
	return l

## 圖片底下壓一層漸層，字才看得清楚；底部一條代表色
static func shade(c: Control, col: Color, from := 0.25, k := 0.94) -> void:
	var s := full(Control.new())
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		var H: float = s.size.y
		s.draw_polygon(PackedVector2Array([Vector2(0, H * from), Vector2(s.size.x, H * from), s.size, Vector2(0, H)]), PackedColorArray([Color(NAVY, 0), Color(NAVY, 0), Color(NAVY, k), Color(NAVY, k)]))
		s.draw_rect(Rect2(Vector2.ONE, s.size - Vector2(2, 2)), Color(1, 1, 1, 0.30), false, 2.0)
		s.draw_rect(Rect2(0, H - 5, s.size.x, 5), col))
	c.add_child(s)

## 畫在底圖上的按鈕：只負責點擊範圍與按下的亮光
static func hot(x: float, y: float, w: float, h: float, cb: Callable, snd := "select") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	at(b, x, y, w, h)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var r := 6 if WALL else int(minf(w, h) / 2.0)
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.14), r))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.38), r))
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
	if WALL:
		wall(parent)
		return
	parent.add_child(load("res://scripts/alive.gd").make("ui/menu_bg", 0.6))
	var v := ColorRect.new()
	v.color = Color(1.0, 0.95, 1.0, veil)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(full(v))

static func back(parent: Control, cb: Callable) -> void:
	parent.add_child(at(button("‹ 返回" if WALL else "返回", cb, Color("9a8fd8"), 26), 22 + inset(parent), 18, 130, 62))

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
	dim.color = Color(0.02, 0.02, 0.08, 0.74) if WALL else Color(0.17, 0.07, 0.3, 0.62)
	full(dim)
	parent.add_child(dim)
	var p := panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -w / 2; p.offset_right = w / 2; p.offset_top = -h / 2; p.offset_bottom = h / 2
	dim.add_child(p)
	pop(p)
	return [dim, p]
