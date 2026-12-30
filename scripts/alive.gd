extends Control
## 會動的背景：畫面緩緩推移、燈光閃爍、光束擺動、星星音符往上飄、彩紙飛舞；開頭多了流星和翻轉的卡片。
const UI := preload("res://scripts/ui.gd")
const SHADER := "shader_type canvas_item;
uniform float amt = 0.5; uniform float glim = 0.0;
void fragment() {
	vec2 uv = (UV - 0.5) * (0.945 - 0.022 * sin(TIME * 0.21)) + 0.5 + vec2(sin(TIME * 0.17) * 0.012, cos(TIME * 0.13) * 0.010);
	vec4 c = texture(TEXTURE, uv);
	float l = max(c.r, max(c.g, c.b));
	float n = sin(uv.x * 430.0 + TIME * 1.9) * sin(uv.y * 270.0 - TIME * 1.5) + 0.6 * sin(uv.x * 210.0 - TIME * 2.6 + 4.0 * sin(uv.y * 90.0 + TIME));
	c.rgb += c.rgb * smoothstep(0.6, 0.98, l) * n * 0.42 * glim * (1.0 - smoothstep(0.66, 0.8, uv.y));   // 螢光棒、燈泡一閃一閃
	vec3 w = sin(vec3(0.0, 2.1, 4.2) + uv.x * 3.4 + uv.y * 2.2 - TIME * 0.7);
	c.rgb += w * 0.045 * (1.0 - glim) * amt;                                                              // 選單：彩虹色慢慢流動
	float b = uv.x + uv.y * 0.35 - fract(TIME * 0.075) * 2.6 + 0.6;
	c.rgb += vec3(1.0, 0.86, 1.0) * exp(-b * b * 26.0) * 0.13 * amt;
	COLOR = c;
}"
var img := "ui/menu_bg"
var power := 1.0
var grand := false                # 開頭畫面：流星、翻轉卡片、比較亮的光束
var t := 0.0
var bits: Array = []
var paper: Array = []
var shine: Control
var front: Control
var star: Texture2D
var icons: Array = []
var faces: Array = []
var meteor := -1.0
var mp := Vector2.ZERO

static func make(p: String, k := 1.0, s := false) -> Control:
	var a: Control = load("res://scripts/alive.gd").new()
	a.img = p
	a.power = k
	a.grand = s
	a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return a

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var p := UI.pic(img, true)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADER
	m.set_shader_parameter("amt", 1.3 if grand else power)
	m.set_shader_parameter("glim", 1.0 if grand else 0.0)
	p.material = m
	add_child(UI.full(p))
	shine = Control.new()
	shine.mouse_filter = MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if grand else CanvasItemMaterial.BLEND_MODE_MIX
	shine.material = add
	shine.draw.connect(_beams)
	add_child(UI.full(shine))
	front = Control.new()
	front.mouse_filter = MOUSE_FILTER_IGNORE
	front.draw.connect(_bits)
	add_child(UI.full(front))
	icons = [UI.tex("ui/ico_star"), UI.tex("ui/ico_note"), UI.tex("ui/ico_heart"), UI.tex("ui/note_star")]
	faces = [UI.tex("cards/back"), UI.tex("cards/card_kanade_01"), UI.tex("cards/g01_magic_tv"), UI.tex("cards/card_kanade_00")]
	for i in int(22 * power):
		bits.append({"x": randf(), "y": randf(), "z": randf_range(14, 44), "v": randf_range(0.03, 0.085), "s": randf() * TAU, "k": i % 4})
	for i in int(26 * power):
		paper.append({"x": randf(), "y": randf(), "v": randf_range(0.05, 0.12), "s": randf() * TAU, "c": Color.from_hsv(randf(), 0.36, 1.0), "z": randf_range(7, 14)})

func _process(d: float) -> void:
	t += d
	for b in bits:
		b.y -= b.v * d
		if b.y < -0.08:
			b.y = 1.08
			b.x = randf()
	for b in paper:
		b.y += b.v * d
		if b.y > 1.05:
			b.y = -0.05
			b.x = randf()
	if grand:
		meteor += d
		if meteor > 2.6:
			meteor = 0.0
			mp = Vector2(randf_range(0.25, 1.0), randf_range(0.0, 0.18))
	shine.queue_redraw()
	front.queue_redraw()

func _beams() -> void:
	var W := size.x
	var H := size.y
	for i in 6:
		var x := W * (0.05 + i * 0.18)
		var a := sin(t * (0.55 + i * 0.09) + i * 1.7) * 0.42
		var c: Color = [Color("ff8fd0"), Color("9fc4ff"), Color("d0a0ff"), Color("ffe29a"), Color("9af0e0"), Color("ffb0dc")][i]
		var k := (0.24 if grand else 0.34 * power) * (0.65 + 0.35 * sin(t * 1.3 + i * 2.1))
		if not grand: c = c.lightened(0.55)
		var e := Vector2(x, -30) + Vector2(sin(a), cos(a)) * H * 1.02
		var n := Vector2(cos(a), -sin(a)) * H * 0.13
		shine.draw_polygon(PackedVector2Array([Vector2(x - 9, -30), Vector2(x + 9, -30), e + n, e - n]), PackedColorArray([Color(c, k), Color(c, k), Color(c, 0), Color(c, 0)]))
	if grand and meteor < 0.8:
		var u := meteor / 0.8
		var p := Vector2(mp.x * W, mp.y * H) + Vector2(-0.42, 0.26) * W * u
		var tail := p + Vector2(0.42, -0.26) * W * minf(u, 0.34) * (1.0 - u * 0.4)
		shine.draw_polygon(PackedVector2Array([p + Vector2(-1.6, -2.6), p + Vector2(1.6, 2.6), tail]), PackedColorArray([Color(1, 1, 1, 1.0 - u), Color(1, 1, 1, 1.0 - u), Color(0.7, 0.8, 1.0, 0.0)]))
		var r := 26.0 * (1.0 - u * 0.5)
		shine.draw_texture_rect(icons[0], Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, 1.0 - u))

func _bits() -> void:
	if grand:
		for i in 6:                      # 卡片在舞台後方繞圈，一邊轉一邊露出卡背
			var a := t * 0.42 + i * TAU / 6.0
			var z := sin(a)
			var p := Vector2(size.x * 0.5 + 178 + cos(a) * size.x * 0.27, size.y * 0.42 + z * 74 + sin(t * 1.4 + i) * 10)
			var q := cos(t * 1.25 + i * 1.3)
			var h := lerpf(104, 168, z * 0.5 + 0.5)
			front.draw_set_transform(p, sin(t * 0.9 + i) * 0.16, Vector2(q, 1.0))
			front.draw_texture_rect(faces[0] if q < 0.0 else faces[1 + i % 3], Rect2(-h * 0.375, -h * 0.5, h * 0.75, h), false, Color(1, 1, 1, 0.62 + 0.38 * (z * 0.5 + 0.5)))
	for b in bits:
		var a: float = (0.55 + 0.45 * sin(t * 2.2 + b.s)) * clampf(b.y * 5.0, 0.0, 1.0) * (0.95 if grand else 0.8 * power)
		front.draw_set_transform(Vector2(b.x * size.x + sin(t * 0.8 + b.s) * 26.0, b.y * size.y), sin(t * 0.7 + b.s) * 0.5)
		front.draw_texture_rect(icons[b.k], Rect2(-b.z / 2, -b.z / 2, b.z, b.z), false, Color(1, 1, 1, a))
	for b in paper:
		front.draw_set_transform(Vector2(b.x * size.x + sin(t * 1.1 + b.s) * 34.0, b.y * size.y), t * 0.8 + b.s, Vector2(1.0, cos(t * 3.2 + b.s)))
		front.draw_rect(Rect2(-b.z / 2, -b.z * 0.3, b.z, b.z * 0.6), Color(b.c, 0.85))
	front.draw_set_transform(Vector2.ZERO)
