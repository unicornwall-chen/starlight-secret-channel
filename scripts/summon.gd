extends Control
## 給小朋友玩的遊戲：整個畫面的亮閃一秒不超過 3 次，設定裡還可以調成「柔和」。
## 抽卡演出。summon()＝召喚過場；special()＝四星（銀）、五星（金）的專屬特寫。
const UI := preload("res://scripts/ui.gd")
const THEME := {2: Color("8fb8ff"), 3: Color("ff9fd6"), 4: Color("dfe9ff"), 5: Color("ffd257")}
var mode := ""
var t := 0.0
var dur := 1.9
var best := 2
var skip := false
var back: Texture2D
var star: Texture2D
var under: Control          # 卡片後面的光
var over: Control           # 卡片前面的光
var face: TextureRect
var info: Control
var shown := false
var seeds: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	back = UI.tex("cards/back")
	star = UI.tex("ui/ico_star")
	for i in 90:
		seeds.append(Vector4(randf(), randf(), randf(), randf()))
	draw.connect(_dark)
	under = _layer(_draw_under)
	face = UI.pic("cards/back")
	face.visible = false
	add_child(face)
	over = _layer(_draw_over)
	info = UI.full(Control.new())
	info.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(info)

func _layer(cb: Callable) -> Control:
	var c := UI.full(Control.new())
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	c.material = m
	c.draw.connect(cb)
	add_child(c)
	return c

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and t > 0.25:
		skip = true

func _process(d: float) -> void:
	t += d
	if mode == "cut" and shown:
		var k := maxf(0.0, 1.0 - (t - HIT) / (0.7 if best == 5 else 0.35))
		position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * k * (20.0 if best == 5 else 9.0)
	queue_redraw()
	under.queue_redraw()
	over.queue_redraw()

const HIT := 1.15            # 特寫：第幾秒翻開

# ---------- 召喚 ----------
func summon(b: int) -> void:
	mode = "sum"
	best = b
	dur = 1.8 if b < 4 else 2.25
	t = 0.0
	skip = false
	Au.sfx("summon", 0.9)
	while t < dur and not skip:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	mode = "out"
	t = 0.0
	Au.sfx("confirm" if b < 4 else "ready")
	while t < 0.22:
		await get_tree().process_frame

func _dark() -> void:
	var a := 0.0
	match mode:
		"sum": a = minf(0.86, t * 2.4)
		"out": a = 0.86
		"cut": a = 0.94 if t > 0.12 else t * 7.8
	draw_rect(Rect2(-40, -40, size.x + 80, size.y + 80), Color(0.035, 0.02, 0.11, a))
	if mode == "sum":
		_cards()

func _cards() -> void:
	var k := clampf(t / dur, 0.0, 1.0)
	var c := Vector2(size.x / 2, size.y * 0.55)
	var L: Array = []
	for i in 10:
		var a := i * TAU / 10.0 + t * 1.3 + k * k * 9.0
		L.append([sin(a), a, i])
	L.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e in L:
		var r: float = lerpf(430.0, 40.0, pow(k, 2.6)) * minf(1.0, t * 3.0)
		var p: Vector2 = c + Vector2(cos(e[1]) * r, e[0] * r * 0.34 - k * 60.0)
		var h: float = (112.0 + e[0] * 30.0) * minf(1.0, t * 3.2) * (1.0 - pow(k, 6.0) * 0.6)
		draw_set_transform(p, sin(t * 2.0 + e[2]) * 0.2, Vector2(cos(t * 4.2 + e[2] * 1.1), 1.0))
		draw_texture_rect(back, Rect2(-h * 0.375, -h * 0.5, h * 0.75, h), false, Color(1, 1, 1, 0.66 + e[0] * 0.34))
	draw_set_transform(Vector2.ZERO)

func _soft() -> float:
	return 0.3 if StoryManager.soft_flash else 1.0

func _hue(o: float) -> Color:
	return Color.from_hsv(fposmod(t * 0.45 + o, 1.0), 0.55, 1.0)

func _rays(c: CanvasItem, p: Vector2, n: int, len: float, wid: float, spin: float, col: Color, rainbow := false) -> void:
	for i in n:
		var a := i * TAU / n + spin
		var l := len * (0.72 + 0.28 * sin(i * 2.4 + t * 3.0))
		var q := Color(_hue(float(i) / n), col.a) if rainbow else col
		c.draw_polygon(PackedVector2Array([p, p + Vector2.from_angle(a - wid) * l, p + Vector2.from_angle(a + wid) * l]), PackedColorArray([q, Color(q, 0), Color(q, 0)]))

func _bolt(c: CanvasItem, from: Vector2, to: Vector2, col: Color, w: float, sd: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = sd
	var n := 13
	var pts := PackedVector2Array()
	var side := (to - from).orthogonal().normalized()
	for i in n + 1:
		pts.append(from.lerp(to, float(i) / n) + side * (g.randf_range(-1, 1) * 46.0 if i > 0 and i < n else 0.0))
	c.draw_polyline(pts, Color(col, col.a * 0.35), w * 4.0, true)
	c.draw_polyline(pts, Color(1, 1, 1, col.a), w, true)

func _circle(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.34))
	for e in [[1.0, 6.0], [0.9, 2.5], [0.56, 3.5]]:
		c.draw_arc(Vector2.ZERO, r * e[0], 0, TAU, 72, col, e[1], true)
	for s in 2:
		var P := PackedVector2Array()
		for i in 6:
			P.append(Vector2.from_angle((i * 2 % 5) * TAU / 5.0 + t * (0.9 if s == 0 else -1.4)) * r * (0.9 if s == 0 else 0.56))
		c.draw_polyline(P, Color(col, col.a * 0.9), 3.5, true)
	for i in 30:
		var d := Vector2.from_angle(i * TAU / 30.0 - t * 0.6)
		c.draw_line(d * r * 0.92, d * r * (0.99 if i % 5 else 1.07), col, 3.0, true)
	c.draw_set_transform(Vector2.ZERO)

func _draw_under() -> void:
	var W := size.x
	var H := size.y
	var th: Color = THEME[best]
	if mode == "sum":
		var k := clampf(t / dur, 0.0, 1.0)
		var omen := smoothstep(0.52, 0.62, k)              # 預兆：光柱變成這次最高星等的顏色
		var col := Color("b9a4ff").lerp(th, omen)
		var c := Vector2(W / 2, H * 0.72)
		_circle(under, c, 330.0 * minf(1.0, t * 2.2), Color(col, 0.75))
		var w := lerpf(16.0, 190.0 if best >= 4 else 120.0, k * k)
		for e in [[1.9, 0.20], [1.0, 0.36], [0.42, 0.75]]:
			var q: Color = Color(_hue(e[0] * 0.2), e[1]) if best == 5 and omen > 0.5 else Color(col, e[1])
			q.a *= minf(1.0, t * 1.6)
			for s in [-1.0, 1.0]:
				under.draw_polygon(PackedVector2Array([Vector2(W / 2, -20), Vector2(W / 2 + s * w * e[0], -20), Vector2(W / 2 + s * w * e[0], c.y), Vector2(W / 2, c.y + 20)]), PackedColorArray([q, Color(q, 0), Color(q, 0), q]))
		if best >= 4 and omen > 0.1:
			_rays(under, Vector2(W / 2, H * 0.5), 18, W * 0.8, 0.05, t * 0.8, Color(th, 0.42 * omen), best == 5)
	elif mode == "cut":
		var c := Vector2(W / 2, H * 0.44)
		if not shown:
			var k := clampf(t / HIT, 0.0, 1.0)
			_rays(under, c, 28, W * lerpf(0.2, 0.85, k), 0.018 + 0.02 * k, -t * 0.5, Color(th, 0.55 * k))
			var g := 150.0 + 160.0 * k + 22.0 * sin(t * 26.0) * k
			for i in 5:
				under.draw_circle(c, g * (1.0 - i * 0.16), Color(th, 0.10 * k))
		else:
			var u := t - HIT
			_rays(under, c, 24, W * 0.95, 0.075, t * 0.22, Color(th, 0.50), best == 5)
			for i in (6 if best == 5 else 3):                # 衝擊波（畫在卡片後面，不擋臉）
				var q := u * (0.75 if best == 5 else 1.0) - i * 0.16
				if q > 0.0 and q < 1.0:
					under.draw_arc(c, 90.0 + q * W * 0.62, 0, TAU, 90, Color(_hue(i * 0.17) if best == 5 else th, (1.0 - q) * 0.95), 22.0 * (1.0 - q) + 2.0, true)
			_rays(under, c, 14, W * 0.7, 0.035, -t * 0.35, Color(1, 1, 1, 0.34))
			if best == 5:                                    # 五星：金色流星一直落下
				for i in 16:
					var s: Vector4 = seeds[i]
					var q := fposmod(u * (0.45 + s.z * 0.4) + s.x, 1.0)
					var p := Vector2(W * (s.y * 1.5 - 0.1) - q * W * 0.42, q * H * 1.25 - 90.0)
					under.draw_polygon(PackedVector2Array([p + Vector2(-2, -2.6), p + Vector2(2, 2.6), p + Vector2(150, -215)]), PackedColorArray([Color(1, 0.95, 0.7, 0.95), Color(1, 0.95, 0.7, 0.95), Color(1, 0.7, 0.2, 0)]))

func _draw_over() -> void:
	var W := size.x
	var H := size.y
	var th: Color = THEME[best]
	if mode == "sum":
		var k := clampf(t / dur, 0.0, 1.0)
		for i in 60:
			var s: Vector4 = seeds[i]
			var q := fposmod(t * (0.5 + s.z) + s.w, 1.0)
			var p := Vector2(W / 2 + (s.x - 0.5) * 760.0 * (1.0 - q * 0.75), H * 0.78 - q * H * 0.75)
			var z := (8.0 + s.y * 16.0) * (1.0 - q)
			over.draw_texture_rect(star, Rect2(p - Vector2(z, z) / 2, Vector2(z, z)), false, Color(1, 1, 1, (1.0 - q) * minf(1.0, t * 2)))
		if best >= 4 and k > 0.55:                         # 四、五星預兆：閃電
			var sd := int(t * 5.0)
			for i in (0 if StoryManager.soft_flash else (3 if best == 4 else 6)):
				var x := W * fposmod(0.17 + i * 0.373 + sd * 0.271, 1.0)
				_bolt(over, Vector2(x, -10), Vector2(W / 2 + (x - W / 2) * 0.15, H * 0.70), Color(th, 0.9), 3.4, sd * 31 + i)
			over.draw_rect(Rect2(Vector2.ZERO, size), Color(th, 0.30 * (k - 0.55) * _soft()))
		over.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.98, 0.95, smoothstep(0.86, 1.0, k) * 0.9 * _soft()))
	elif mode == "out":
		over.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.98, 0.95, (1.0 - t / 0.22) * 0.9 * _soft()))
	elif mode == "cut":
		var c := Vector2(W / 2, H * 0.44)
		if not shown:
			for i in 60:                                     # 光點往中間集中
				var s: Vector4 = seeds[i]
				var q := fposmod(t * 1.3 + s.w, 1.0)
				var p := c + Vector2.from_angle(s.x * TAU) * (1.0 - q) * (260.0 + s.y * 420.0)
				var z := 5.0 + 15.0 * q * s.z
				over.draw_texture_rect(star, Rect2(p - Vector2(z, z) / 2, Vector2(z, z)), false, Color(th, q))
			if best == 5 and t > 0.45 and not StoryManager.soft_flash:
				var sd := int(t * 5.0)
				for i in 4:
					_bolt(over, c + Vector2.from_angle(sd * 1.7 + i * 1.6) * W * 0.6, c, Color(th, 0.85), 3.0, sd * 17 + i)
			over.draw_rect(Rect2(-40, -40, W + 80, H + 80), Color(1, 0.98, 0.94, smoothstep(HIT - 0.16, HIT, t) * 0.88 * _soft()))
		else:
			var u := t - HIT
			for i in 90:                                     # 亮粉往下灑
				var s: Vector4 = seeds[i]
				var q := fposmod(u * (0.16 + s.z * 0.2) + s.y, 1.0)
				var p := Vector2(s.x * W + sin(u * 1.5 + s.w * 9.0) * 24.0, q * H * 1.1 - 30.0)
				var z := (5.0 + s.w * 17.0) * (0.55 + 0.45 * sin(u * 7.0 + s.x * 30.0))
				over.draw_texture_rect(star, Rect2(p - Vector2(z, z) / 2, Vector2(z, z)), false, Color(th if i % 3 else Color.WHITE, minf(1.0, u * 2.0)))
			if u < 0.5:                                      # 十字閃光
				var a := 1.0 - u / 0.5
				for v in [Vector2(W, 7.0), Vector2(7.0, H)]:
					over.draw_rect(Rect2(c - v * 0.5, v), Color(1, 1, 1, a))
			var fl := maxf(0.0, 1.0 - u / 0.42)
			over.draw_rect(Rect2(-40, -40, W + 80, H + 80), Color(Color(0.95, 0.97, 1.0) if best == 4 else Color(1, 0.93, 0.72), fl * 0.88 * _soft()))

# ---------- 特寫 ----------
func special(c: Dictionary, is_new: bool) -> void:
	best = int(c.stars)
	mode = "cut"
	t = 0.0
	skip = false
	shown = false
	var W := size.x
	face.texture = UI.tex("cards/back")
	face.modulate = Color(0.42, 0.36, 0.62)                 # 先只看到暗暗的卡背
	UI.at(face, W / 2 - 150, size.y * 0.44 - 200, 300, 400)
	face.pivot_offset = Vector2(150, 200)
	face.visible = true
	Au.sfx("curtain", 0.8)
	var beat := 0.0
	while t < HIT and not skip:
		face.scale = Vector2.ONE * (0.82 + 0.16 * t / HIT + 0.035 * absf(sin(t * 9.0)))
		face.rotation = sin(t * 34.0) * 0.012 * t / HIT
		if t - beat > 0.33:
			beat = t
			Au.sfx("count", 0.7)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	t = HIT
	shown = true
	face.texture = UI.tex("cards/" + c.id)
	face.modulate = Color.WHITE
	face.material = UI.foil(best, c.id)
	face.rotation = 0.0
	Au.sfx("flash%d" % best)
	Input.vibrate_handheld(160 if best == 5 else 80)
	var tw := face.create_tween()
	tw.tween_property(face, "scale", Vector2.ONE * 1.06, 0.55).from(Vector2.ONE * 1.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var th: Color = THEME[best]
	for s in [-1.0, 1.0]:                                    # 兩邊滑進來的大字
		var l := UI.label(("奇蹟" if s < 0 else "降臨") if best == 5 else ("特輯" if s < 0 else "登場"), 104, th, 22, Color(0.10, 0.04, 0.26))
		l.add_theme_font_override("font", UI.serif())
		UI.at(l, W / 2 + s * 372 - 170, size.y * 0.44 - 90, 340, 160)
		info.add_child(l)
		var q := l.create_tween().set_parallel()
		q.tween_property(l, "position:x", l.position.x, 0.6).from(l.position.x + s * 700).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		q.tween_property(l, "modulate:a", 1.0, 0.2).from(0.0)
	for i in best:
		var p := UI.pic("ui/ico_star")
		UI.at(p, W / 2 - best * 29 + i * 58, 12, 54, 54)
		p.self_modulate = Color(1.0, 0.86, 0.45) if best == 5 else Color.WHITE
		p.modulate.a = 0.0
		p.pivot_offset = Vector2(27, 27)
		info.add_child(p)
		var q := p.create_tween()
		q.tween_interval(0.35 + i * 0.12)
		q.tween_callback(Au.sfx.bind("hit%d" % (i % 6)))
		q.tween_property(p, "modulate:a", 1.0, 0.05)
		q.parallel().tween_property(p, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 3.0)
	var n := UI.label("%s《%s》" % [c.kind, c.name], 42, Color.WHITE, 14, Color("4a2f9c"))
	info.add_child(UI.at(n, W / 2 - 600, 560, 1200, 58))
	info.add_child(UI.at(UI.label("%s　%s" % [c.who, "新卡片！" if is_new else "已擁有，換成星塵 ＋%d" % StoryManager.DUST[best]], 28, th, 10, Color("2b1766")), W / 2 - 600, 616, 1200, 44))
	UI.pop(n, 0.4)
	await get_tree().create_timer(1.5 if best == 4 else 2.2).timeout
