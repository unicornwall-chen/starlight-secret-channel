extends Control
## 音樂播放器：左邊選歌、中間唱片與夥伴、下面控制列。看完那一集就取得那首歌的完整版
const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const Juke := preload("res://scripts/juke.gd")
const COL := Color("ff9a5a")
var main: Control
var args: Dictionary
var juke: Node
var all: Array                # 全部曲目
var own: Array = []           # 已取得（播放清單）
var tab := 0
var tabs: Array = []
var list: VBoxContainer
var rows: Dictionary = {}     # id → 播放中要亮起來的框
var stage: Control
var bg: TextureRect
var disc: Control
var face: Texture2D
var ks: Array = []
var xs: Array = []
var pet: TextureRect
var title: Label
var sub: Label
var time: Label
var bar: Control
var play_btn: Button
var one_btn: Button
var mix_btn: Button
var now := -2
var spin := 0.0
var t := 0.0
var drag := -1.0              # 正在拖進度條（0~1）
var beats: Dictionary

func _ready() -> void:
	Au.stop(0.3)
	all = StoryManager.tracks()
	beats = StoryManager.json("res://data/full.json")
	for e in all:
		if StoryManager.has_track(e):
			var m: Dictionary = Au.meta.get(e.id, {}) if e.kind == "bgm" else {}
			own.append({"id": e.id, "kind": e.kind, "title": e.title, "sub": e.sub, "a": float(m.get("a", 0.0)), "b": float(m.get("b", 0.0)), "len": float(e.len), "art": e.art, "stage": e.stage, "ep": e.ep})
	juke = Juke.new()
	add_child(juke)
	juke.setup(own)
	UI.wall(self)
	UI.back(self, func() -> void: main.go("menu"))
	UI.head(self, "音樂播放器", "MUSIC", COL)
	var m := UI.inset(self)
	# 左邊：分類＋曲目
	for k in 2:
		var b := UI.hot(28 + m + k * 196, 96, 186, 54, func() -> void: _tab(k))
		var p := Panel.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(UI.at(p, 28 + m + k * 196, 96, 186, 54))
		var l := UI.label(["主打歌", "背景音樂"][k], 24, Color.WHITE)
		p.add_child(UI.full(l))
		tabs.append([p, l])
		add_child(b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	sc.offset_left = 28 + m; sc.offset_right = 420 + m; sc.offset_top = 162; sc.offset_bottom = -28
	add_child(sc)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(list)
	# 中間：舞台＋唱片
	stage = Control.new()
	stage.clip_contents = true
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.offset_left = 446 + m; stage.offset_right = -28 - m; stage.offset_top = 96; stage.offset_bottom = -216
	add_child(stage)
	bg = UI.pic("", true)
	bg.modulate = Color(0.62, 0.60, 0.80)
	stage.add_child(UI.full(bg))
	for i in 3:
		var d := Dancer.new()
		stage.add_child(d)
		ks.append(d)
	pet = UI.pic("chars/pipo_idle")
	stage.add_child(pet)
	disc = UI.full(Control.new())
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	disc.draw.connect(_draw_disc)
	stage.add_child(disc)
	# 下面：歌名、進度、按鈕
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(0.055, 0.05, 0.16, 0.94), 0, 2, Color(1, 1, 1, 0.28)))
	box.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	box.offset_left = 446 + m; box.offset_right = -28 - m; box.offset_top = -210; box.offset_bottom = -28
	add_child(box)
	title = UI.label("", 30, Color.WHITE)
	sub = UI.label("", 20, Color("c3c9f2"))
	time = UI.label("", 20, Color("c3c9f2"))
	for e in [[title, 24, -200, 8, 54], [sub, 24, -200, 50, 84], [time, 300, -24, 50, 84]]:
		e[0].set_anchors_preset(PRESET_TOP_WIDE)
		e[0].offset_left = e[1]; e[0].offset_right = e[2]; e[0].offset_top = e[3]; e[0].offset_bottom = e[4]
		e[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if e[0] == time else HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(e[0])
	bar = Control.new()
	bar.set_anchors_preset(PRESET_TOP_WIDE)
	bar.offset_left = 24; bar.offset_right = -24; bar.offset_top = 82; bar.offset_bottom = 116
	bar.draw.connect(_draw_bar)
	bar.gui_input.connect(_bar_input)
	box.add_child(bar)
	mix_btn = UI.button("隨機", func() -> void: _modes(juke.one, not juke.mix), Color("9a8fd8"), 20)
	one_btn = UI.button("單曲循環", func() -> void: _modes(not juke.one, juke.mix), Color("9a8fd8"), 20)
	play_btn = UI.button("播放", func() -> void: juke.toggle(), UI.YEL, 26)
	var pv := UI.button("‹ 上一首", func() -> void: juke.step(-1), Color("5b8def"), 22)
	var nt := UI.button("下一首 ›", func() -> void: juke.step(1), Color("5b8def"), 22)
	for e in [[mix_btn, -370, 120], [pv, -240, 140], [play_btn, -90, 180], [nt, 100, 140], [one_btn, 250, 120]]:
		e[0].set_anchors_preset(PRESET_CENTER_BOTTOM)
		e[0].offset_left = e[1]; e[0].offset_right = e[1] + e[2]; e[0].offset_top = -62; e[0].offset_bottom = -10
		box.add_child(e[0])
	_modes(false, false)
	_tab(0 if StoryManager.cleared.has("e01") else 1)
	_show(-1)

func _modes(o: bool, x: bool) -> void:
	juke.modes(o, x)
	for e in [[one_btn, o], [mix_btn, x]]:
		e[0].add_theme_stylebox_override("normal", UI.box(Color(COL, 0.55) if e[1] else Color(0.09, 0.085, 0.24, 0.9), 6, 2, COL if e[1] else Color(1, 1, 1, 0.4)))

func _tab(k: int) -> void:
	tab = k
	for j in 2:
		tabs[j][0].add_theme_stylebox_override("panel", UI.box(COL if j == k else Color(0.09, 0.085, 0.24, 0.9), 4, 0 if j == k else 2, Color(1, 1, 1, 0.3)))
		tabs[j][1].add_theme_color_override("font_color", UI.NAVY if j == k else Color.WHITE)
	for c in list.get_children():
		c.queue_free()
	rows.clear()
	var n := 0
	for e in all:
		if (e.kind == "song") != (k == 0):
			continue
		n += 1
		list.add_child(_row(n, e))
	_mark()

func _row(n: int, e: Dictionary) -> Control:
	var on := StoryManager.has_track(e)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(380, 74)
	p.mouse_filter = MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", UI.box(Color(0.10, 0.10, 0.27, 0.88 if on else 0.5), 4, 2, Color(1, 1, 1, 0.22 if on else 0.10)))
	var no := UI.label("%02d" % n, 22, COL if on else Color("6a6f9c"))
	p.add_child(UI.at(no, 8, 10, 48, 54))
	var name: String = e.title if on else "？？？"
	var l := UI.label(name, 22 if name.length() <= 12 else 20, Color.WHITE if on else Color("8a8fbc"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(UI.at(l, 62, 8, 316, 34))
	var no_ep := int(str(e.ep).substr(1)) if e.ep != "" else 0
	var s := UI.label(("%s　%d:%02d" % [e.sub, int(e.len) / 60, int(e.len) % 60]) if on else ("看完第 %d 集取得" % no_ep if e.ready else "製作中，敬請期待"), 17, Color("aab2e6") if on else Color("7a80ad"))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(UI.at(s, 62, 40, 316, 28))
	if on:
		var f := Panel.new()
		f.mouse_filter = MOUSE_FILTER_IGNORE
		f.add_theme_stylebox_override("panel", UI.box(Color(COL, 0.20), 4, 4, COL))
		f.visible = false
		p.add_child(UI.full(f))
		rows[e.id] = f
		var b := UI.hot(0, 0, 10, 10, func() -> void: _play_id(e.id))
		b.mouse_filter = MOUSE_FILTER_PASS
		p.add_child(UI.full(b))
	return p

func _play_id(id: String) -> void:
	for i in own.size():
		if own[i].id == id:
			juke.play(i)

func _mark() -> void:
	for id in rows:
		rows[id].visible = now >= 0 and own[now].id == id
		if rows[id].visible:                     # 讓正在播的那一列留在看得到的地方
			var sc: ScrollContainer = list.get_parent()
			sc.ensure_control_visible.call_deferred(rows[id].get_parent())

## 換歌時更新舞台
func _show(i: int) -> void:
	now = i
	_mark()
	var e: Dictionary = own[i] if i >= 0 else own[0]
	title.text = e.title if i >= 0 else "想聽哪一首？"
	sub.text = ("完整版　" + e.sub if e.kind == "song" else e.sub) if i >= 0 else "點左邊的歌，或直接按「播放」"
	bg.texture = UI.tex("bg/" + e.stage)
	face = UI.tex("cards/" + e.art)
	var who: Array = []
	if e.kind == "song":
		for s in StoryManager.json("res://data/songs_db.json").songs:
			if s.id == e.id:
				who = s.get("show", s.cast.map(func(c: Array) -> String: return c[0]))
	xs = who
	for j in 3:
		ks[j].visible = j < who.size()
		if ks[j].visible: ks[j].setup(Dancer.SETS[who[j]])
	pet.visible = who.is_empty()

## 依照實際節拍跳舞（完整版的拍點每 8 拍記一次）
func _beat() -> float:
	if now < 0:
		return t * 1.6
	var p: float = juke.pos()
	if own[now].kind != "song":
		return p * 2.0
	var B: Array = beats[own[now].id].beats
	var lo := 0
	while lo < B.size() - 2 and p >= B[lo + 1]:
		lo += 1
	return lo * 8.0 + (p - B[lo]) / (B[lo + 1] - B[lo]) * 8.0

func _process(d: float) -> void:
	t += d
	if juke.i != now and juke.i >= -1:
		_show(juke.i)
	var on: bool = now >= 0 and juke.playing()
	if on: spin += d * 0.9
	play_btn.text = "暫停" if on else "播放"
	var L: float = own[now].len if now >= 0 else 0.0
	var p: float = drag * L if drag >= 0.0 else minf(juke.pos(), L)
	time.text = "載入中…" if juke.waiting() else ("再點一次「播放」" if juke.failed() else ("%d:%02d／%d:%02d" % [int(p) / 60, int(p) % 60, int(L) / 60, int(L) % 60] if now >= 0 else ""))
	var W := stage.size.x
	var H := stage.size.y
	var b := _beat()
	var n := 0
	for k in ks: n += 1 if k.visible else 0
	for j in n:
		ks[j].tall = H * (0.93 if n < 3 else 0.84)
		ks[j].energy = 0.85 if on else 0.15
		ks[j].position = Vector2(W * 0.70 + (j - (n - 1) / 2.0) * H * (0.40 if n == 3 else 0.5), H * 0.97)
		ks[j].dance(b + j * 2.0, d)
	pet.size = Vector2(230, 230)
	pet.position = Vector2(W * 0.70 - 115, H * 0.5 - 115 - absf(sin(b * PI * 0.5)) * (26.0 if on else 6.0))
	disc.queue_redraw()
	bar.queue_redraw()

func _draw_disc() -> void:
	var H := disc.size.y
	var o := Vector2(disc.size.x * 0.225, H * 0.5)
	var R := minf(H * 0.42, disc.size.x * 0.20)
	var on: bool = now >= 0 and juke.playing()
	var b := _beat()
	for i in 48:                          # 圍著唱片跳動的光條
		var a := i * TAU / 48.0
		var h := (10.0 + 24.0 * absf(sin(b * PI * 0.5 + i * 0.9)) * (0.6 + 0.4 * sin(t * 3.1 + i * 2.3))) if on else 6.0
		var v := Vector2(cos(a), sin(a))
		disc.draw_line(o + v * (R + 10), o + v * (R + 10 + h), Color.from_hsv(fposmod(0.03 + i / 48.0 * 0.5 + 0.55, 1.0), 0.5, 1.0, 0.9), 5.0, true)
	disc.draw_circle(o + Vector2(5, 8), R + 3, Color(0, 0, 0, 0.35))
	disc.draw_circle(o, R, Color("15122c"))
	for i in 7:
		disc.draw_arc(o, R * (0.66 + i * 0.048), 0, TAU, 72, Color(1, 1, 1, 0.07), 1.5, true)
	for s in 2:                           # 唱片反光
		var a := 0.7 + s * PI + sin(spin) * 0.08
		disc.draw_colored_polygon(PackedVector2Array([o, o + Vector2(cos(a - 0.16), sin(a - 0.16)) * R * 0.98, o + Vector2(cos(a), sin(a)) * R * 0.99, o + Vector2(cos(a + 0.16), sin(a + 0.16)) * R * 0.98]), Color(1, 1, 1, 0.10))
	var P := PackedVector2Array()
	var U := PackedVector2Array()
	for i in 60:                          # 中間的圓形貼紙是這首歌的卡片
		var a := i * TAU / 60.0
		P.append(o + Vector2(cos(a + spin), sin(a + spin)) * R * 0.60)
		U.append(Vector2(0.5 + cos(a) * 0.42, 0.40 + sin(a) * 0.42 * 0.75))
	disc.draw_polygon(P, PackedColorArray([Color.WHITE]), U, face)
	disc.draw_arc(o, R * 0.60, 0, TAU, 60, COL, 4.0, true)
	disc.draw_circle(o, 9, Color("15122c"))
	disc.draw_arc(o, 9, 0, TAU, 24, Color(1, 1, 1, 0.7), 2.0, true)

func _draw_bar() -> void:
	var W := bar.size.x
	var y := bar.size.y / 2
	var L: float = own[now].len if now >= 0 else 1.0
	var k: float = drag if drag >= 0.0 else (clampf(juke.pos() / L, 0.0, 1.0) if now >= 0 else 0.0)
	bar.draw_line(Vector2(0, y), Vector2(W, y), Color(1, 1, 1, 0.22), 8.0)
	bar.draw_line(Vector2(0, y), Vector2(W * k, y), COL, 8.0)
	bar.draw_circle(Vector2(W * k, y), 12.0, Color.WHITE)
	bar.draw_circle(Vector2(W * k, y), 7.0, COL)

func _bar_input(e: InputEvent) -> void:
	if now < 0:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = clampf(e.position.x / bar.size.x, 0.0, 1.0)
		elif drag >= 0.0:
			juke.seek(drag * own[now].len)
			drag = -1.0
	elif e is InputEventMouseMotion and drag >= 0.0:
		drag = clampf(e.position.x / bar.size.x, 0.0, 1.0)
