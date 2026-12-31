extends Control
## 開頭畫面：巨蛋燈光、觀眾席搖晃閃爍的加油棒、繞著標題轉的卡片
## （有小奏、流星和標題切換的舊版收在 archive/title_v07.gd）
const UI := preload("res://scripts/ui.gd")
const IMG := Vector2(1600, 900)
const BG := "shader_type canvas_item;
uniform float t; uniform float zoom; uniform vec2 off;
void fragment() {
	vec2 uv = (UV - 0.5) * zoom + 0.5 + off;
	vec4 c = texture(TEXTURE, uv);
	float l = max(c.r, max(c.g, c.b));
	float far = smoothstep(0.40, 0.42, uv.y) * (1.0 - smoothstep(0.59, 0.61, uv.y)) * smoothstep(0.33, 0.37, uv.x) * (1.0 - smoothstep(0.64, 0.68, uv.x));        // 遠處觀眾席：小光點一閃一閃
	float n = sin(uv.x * 410.0 + t * 3.1) * sin(uv.y * 290.0 - t * 2.3) + 0.6 * sin(uv.x * 230.0 - t * 4.2 + 4.0 * sin(uv.y * 120.0 + t));
	c.rgb += c.rgb * smoothstep(0.45, 0.9, l) * n * 0.42 * far;
	float wave = exp(-pow((uv.x - fract(t * 0.11) * 1.6 + 0.3) * 5.0, 2.0));                  // 一道光慢慢掃過全場
	c.rgb += c.rgb * wave * 0.28;
	COLOR = c;
}"
const FACES := ["cards/card_kanade_01", "cards/g01_magic_tv", "cards/card_rion_01", "cards/card_kanade_00", "cards/card_moe_01", "cards/card_lilith_01", "cards/card_mei_01", "cards/g01_crown"]
var main: Control
var args: Dictionary
var lg: TextureRect
var hint: Label
var t := 0.0
var mat: ShaderMaterial
var shine: Control
var crowd: Control
var behind: Control
var front: Control
var foot: Control
var sticks: Array
var tex: Array = []
var back: Texture2D
var fans: Array = []
var turn := false

func _ready() -> void:
	clip_contents = true
	var p := UI.pic("bg/title_dome", true)
	mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = BG
	p.material = mat
	add_child(UI.full(p))
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/sticks.json"))
	for e in raw:                       # [遠近, x, y, 長, 角度, 粗, r, g, b]
		sticks.append({"k": int(e[0]), "p": Vector2(e[1], e[2]) / IMG, "l": e[3], "a": e[4], "w": e[5], "c": Color(e[6], e[7], e[8]), "s": e[1] * 0.011 + randf() * 1.3, "f": randf() * TAU})
	sticks.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.p.y < y.p.y)
	for f in FACES: tex.append(UI.tex(f))
	back = UI.tex("cards/back")
	crowd = _layer(_draw_crowd, false)
	shine = _layer(_draw_beams, true)
	behind = _layer(_draw_cards.bind(false), false)
	lg = UI.logo()
	lg.set_anchors_preset(PRESET_CENTER)
	lg.offset_left = -400; lg.offset_right = 400; lg.offset_top = -300; lg.offset_bottom = 34
	add_child(lg)
	UI.pop(lg, 0.6)
	front = _layer(_draw_cards.bind(true), false)
	for i in 34:
		fans.append({"x": (i + randf_range(-0.25, 0.25)) / 33.0, "r": i % 2, "z": randf_range(0.88, 1.12), "s": randf() * 1.2, "c": Color.from_hsv([0.92, 0.52, 0.13, 0.78, 0.58][randi() % 5], 0.55, 1.0), "f": randf() * TAU, "two": randf() < 0.3})
	fans.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.r < y.r)
	foot = _layer(_draw_foot, false)
	hint = UI.label("點一下開始", 44, Color.WHITE, 16, Color("ff4f8a"))
	hint.add_theme_color_override("font_outline_color", Color("e83a7c"))
	hint.add_theme_constant_override("outline_size", 14)
	hint.set_anchors_preset(PRESET_CENTER)
	hint.offset_left = -300; hint.offset_right = 300; hint.offset_top = 156; hint.offset_bottom = 222
	add_child(hint)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("FS.iphone")):
		var h := UI.label("iPhone 想要全螢幕：用 Safari 的「分享」→「加入主畫面」，再從主畫面打開", 24, Color.WHITE, 9, Color("5b2f8f"))
		h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		h.offset_top = -58; h.offset_bottom = -16
		add_child(h)
	var b := UI.hot(0, 0, 10, 10, func() -> void:
		Au.play("theme", 0.75)
		main.go("menu"), "transform")
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	add_child(UI.full(b))
	Au.preload_music("theme")

func _layer(cb: Callable, glow: bool) -> Control:
	var c := UI.full(Control.new())
	c.mouse_filter = MOUSE_FILTER_IGNORE
	if glow:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
	c.draw.connect(cb)
	add_child(c)
	return c

func _process(d: float) -> void:
	t += d
	mat.set_shader_parameter("t", t)
	mat.set_shader_parameter("zoom", _zoom())
	mat.set_shader_parameter("off", _off())
	hint.pivot_offset = hint.size / 2
	hint.scale = Vector2.ONE * (1.0 + 0.035 * sin(t * 4.0))
	hint.modulate.a = 0.93 + 0.07 * sin(t * 4.0)
	lg.rotation = sin(t * 1.1) * 0.010
	for c in [shine, behind, front]: c.queue_redraw()
	turn = not turn                    # 觀眾很多，兩群輪流更新，手機才不會吃力
	(crowd if turn else foot).queue_redraw()

func _zoom() -> float:
	return 0.95 - 0.016 * sin(t * 0.21)

func _off() -> Vector2:
	return Vector2(sin(t * 0.17) * 0.009, cos(t * 0.13) * 0.007)

## 底圖上的位置（0~1）→ 畫面座標，跟著底圖一起緩緩推移
func _at(p: Vector2, k: float) -> Vector2:
	return size / 2.0 + ((p - Vector2(0.5, 0.5) - _off()) / _zoom()) * IMG * k

## 觀眾席：每一支都照自己的節奏左右搖、一明一滅，整片看起來像波浪
func _draw_crowd() -> void:
	var k := maxf(size.x / IMG.x, size.y / IMG.y)
	var z := k / _zoom()
	var P: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var C: Array = [PackedColorArray(), PackedColorArray(), PackedColorArray()]
	for e in sticks:
		var a: float = e.a * 0.35 + sin(t * 3.6 - e.s * 2.0) * [0.62, 0.55, 0.5][e.k]
		var q := _at(e.p, k)
		var tip: Vector2 = q + Vector2(sin(a), -cos(a)) * e.l * z * (1.12 if e.k == 0 else 1.0)
		var br: float = 0.66 + 0.34 * sin(t * (2.2 + fposmod(e.f, 1.0) * 2.4) + e.f)
		var fl: bool = sin(t * 1.3 + e.f * 3.0) > 0.93          # 偶爾亮一下
		P[e.k].append(q); P[e.k].append(tip)
		C[e.k].append(Color(e.c.lightened(0.6) if fl else e.c, minf(1.0, br * [1.0, 0.95, 0.8][e.k])))
	for i in 2:                          # 外圈的光暈
		var G := PackedColorArray()
		for c in C[i]: G.append(Color(c, c.a * 0.20))
		crowd.draw_multiline_colors(P[i], G, [15.0, 9.0][i] * z)
	for i in 3:
		crowd.draw_multiline_colors(P[i], C[i], [5.2, 3.6, 2.0][i] * z)

func _draw_beams() -> void:
	var W := size.x
	var H := size.y
	for i in 7:
		var x := W * (0.04 + i * 0.153)
		var a := sin(t * (0.6 + i * 0.08) + i * 1.7) * 0.46
		var c: Color = [Color("ff6fc0"), Color("7fb4ff"), Color("c08bff"), Color("ffd884"), Color("80efe0"), Color("ff9ad0"), Color("8fa0ff")][i]
		var k := 0.25 * (0.55 + 0.45 * sin(t * 1.5 + i * 2.1))
		var e := Vector2(x, -30) + Vector2(sin(a), cos(a)) * H * 1.05
		var n := Vector2(cos(a), -sin(a)) * H * 0.12
		shine.draw_polygon(PackedVector2Array([Vector2(x - 9, -30), Vector2(x + 9, -30), e + n, e - n]), PackedColorArray([Color(c, k), Color(c, k), Color(c, 0), Color(c, 0)]))
	for i in 4:                          # 從舞台兩側往上打的光
		var s := -1.0 if i < 2 else 1.0
		var o := Vector2(W / 2 + s * W * (0.36 + (i % 2) * 0.1), H * 0.86)
		var a := -s * (0.42 + 0.22 * sin(t * 0.9 + i * 1.4))
		var c: Color = [Color("ffd884"), Color("ff7f9f"), Color("7fd8ff"), Color("ff8fe0")][i]
		var e := o + Vector2(sin(a) * -1.0, -cos(a)) * H * 0.95
		var n := Vector2(cos(a), 0) * H * 0.10
		var k := 0.20 * (0.6 + 0.4 * sin(t * 2.0 + i))
		shine.draw_polygon(PackedVector2Array([o + Vector2(-6, 0), o + Vector2(6, 0), e + n, e - n]), PackedColorArray([Color(c, k), Color(c, k), Color(c, 0), Color(c, 0)]))

## 八張卡片繞著標題轉，一邊轉一邊露出卡背；near＝轉到標題前面的那半圈
func _draw_cards(near: bool) -> void:
	var c := front if near else behind
	var rx := minf(size.x * 0.40, 640.0)
	for i in 8:
		var a := t * 0.40 + i * TAU / 8.0
		var z := sin(a)
		if (z > 0.0) != near:
			continue
		var p := Vector2(size.x / 2 + cos(a) * rx, size.y / 2 - 70.0 + z * 132.0 + sin(t * 1.4 + i) * 9.0)
		var q := cos(t * 1.15 + i * 1.3)
		var h := lerpf(112, 186, z * 0.5 + 0.5)
		var r := sin(t * 0.9 + i) * 0.14
		c.draw_set_transform(p + Vector2(5, 9), r, Vector2(q, 1.0))
		c.draw_rect(Rect2(-h * 0.37, -h * 0.49, h * 0.74, h * 0.98), Color(0.05, 0.02, 0.2, 0.35))
		c.draw_set_transform(p, r, Vector2(q, 1.0))
		var sh := lerpf(0.62, 1.0, z * 0.5 + 0.5)
		c.draw_texture_rect(back if q < 0.0 else tex[i], Rect2(-h * 0.375, -h * 0.5, h * 0.75, h), false, Color(sh, sh, minf(1.0, sh + 0.1)))
		var g := fposmod(t * 0.5 + i * 0.31, 1.0)              # 卡面掃過一道亮光
		if g < 0.3 and q > 0.0:
			var x := lerpf(-0.375, 0.375, g / 0.3) * h
			var w := h * 0.05
			c.draw_rect(Rect2(clampf(x - w, -h * 0.375, h * 0.375 - w * 2), -h * 0.5, w * 2, h), Color(1, 1, 1, 0.26))
	c.draw_set_transform(Vector2.ZERO)

## 最前排觀眾：背影＋大支的加油棒
func _draw_foot() -> void:
	var W := size.x
	var H := size.y
	for f in fans:
		var z: float = f.z * (1.0 if f.r else 0.82)
		var x: float = f.x * (W + 60.0) - 30.0 + (18.0 if f.r else 0.0)
		var bob: float = absf(sin(t * 3.6 * 0.5 + f.s)) * 7.0
		var y: float = H + (24.0 if f.r else -2.0) - bob
		var col := Color(0.055, 0.04, 0.15) if f.r else Color(0.10, 0.08, 0.24)
		for s in ([-1.0, 1.0] if f.two else [1.0 if int(f.f * 10.0) % 2 else -1.0]):
			var a: float = s * 0.16 + sin(t * 3.6 - f.x * 5.0 - f.s) * 0.42
			var hand: Vector2 = Vector2(x + s * 27.0 * z, y - 74.0 * z)
			var dir: Vector2 = Vector2(sin(a), -cos(a))
			foot.draw_line(Vector2(x + s * 21.0 * z, y - 22.0 * z), hand, col, 13.0 * z, true)
			foot.draw_circle(hand, 8.5 * z, col)
			var br: float = 0.78 + 0.22 * sin(t * (3.0 + s) + f.f)
			var tip: Vector2 = hand + dir * 66.0 * z
			foot.draw_line(hand + dir * 6.0, tip, Color(f.c, 0.16 * br), 30.0 * z)
			foot.draw_line(hand + dir * 6.0, tip, Color(f.c, 0.34 * br), 17.0 * z)
			foot.draw_line(hand + dir * 6.0, tip, Color(f.c, br), 9.0 * z, true)
			foot.draw_line(hand + dir * 12.0, tip - dir * 5.0, Color(1, 1, 1, 0.85 * br), 3.6 * z, true)
		foot.draw_circle(Vector2(x, y - 46.0 * z), 22.0 * z, col)
		match int(f.f * 10.0) % 5:                # 髮型：包包頭、雙馬尾、貓耳
			0:
				for s in [-1.0, 1.0]: foot.draw_circle(Vector2(x + s * 15.0 * z, y - 66.0 * z), 9.0 * z, col)
			1:
				for s in [-1.0, 1.0]: foot.draw_colored_polygon(PackedVector2Array([Vector2(x + s * 16.0 * z, y - 58.0 * z), Vector2(x + s * 38.0 * z, y - 40.0 * z), Vector2(x + s * 31.0 * z, y - 12.0 * z), Vector2(x + s * 18.0 * z, y - 34.0 * z)]), col)
			2:
				for s in [-1.0, 1.0]: foot.draw_colored_polygon(PackedVector2Array([Vector2(x + s * 4.0 * z, y - 65.0 * z), Vector2(x + s * 19.0 * z, y - 80.0 * z), Vector2(x + s * 21.0 * z, y - 52.0 * z)]), col)
		foot.draw_set_transform(Vector2(x, y + 6.0 * z), 0.0, Vector2(1.0, 0.72))
		foot.draw_circle(Vector2.ZERO, 40.0 * z, col)
		foot.draw_set_transform(Vector2.ZERO)
