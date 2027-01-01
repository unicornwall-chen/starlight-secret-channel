extends Control
const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const Frame := preload("res://scripts/frame.gd")
const Alive := preload("res://scripts/alive.gd")
const LINES := ["今天也要閃閃發光喔！", "放學後的星光，全部送給你！", "嘿嘿……剛剛沒有結巴吧？", "回家吃布丁，然後開始直播！", "一、二、三，轉個圈圈拍拍手～"]
var main: Control
var args: Dictionary
var k: Node2D
var say: Label
var t := 0.0
var hop := -1.0
var bob: Array = []
var big: TextureRect

const NAVY := Color("0c0a24")
const GOLD := Color("ffd27a")
const ITEMS := [["episodes", "節目表", "PROGRAM", "tv"], ["free", "自由舞台", "FREE LIVE", "mic"], ["gacha", "抽卡", "CARD DRAW", "gacha"], ["album", "卡片收藏", "COLLECTION", "album"], ["wardrobe", "偶像衣櫃", "WARDROBE", "hanger"]]
var nx: Dictionary = {}
var first := false
var others: Array = []           # 一起跳舞的夥伴 [節點, x, 身高]
var ticker: Label
var float_y := 566.0
var anchor := 0.5                # 小奏站的位置（畫面寬度的比例）
var pulse: Array = []
var meter: Control               # 音樂播放器格子上的跳動長條

func _ready() -> void:
	Au.play("theme", 0.7)
	nx = StoryManager.next_ep()
	first = not nx.is_empty()
	[_cute, _poster, _wall, _stage][StoryManager.menu_style].call()
	if StoryManager.notice != "":
		var w := UI.dialog(self, 720, 380)
		w[1].add_child(UI.at(UI.label(StoryManager.notice, 32), 30, 40, 660, 190))
		StoryManager.notice = ""
		StoryManager.save_game()
		w[1].add_child(UI.at(UI.button("知道了", w[0].queue_free), 245, 262, 230, 80))

func _main() -> void:
	if first: start_episode(nx.id)
	else: main.go("free")

func _txt(t: String, size: int, col: Color, f: Font, out := 0) -> Label:
	var l := UI.label(t, size, col, out, NAVY)
	l.add_theme_font_override("font", f)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l

func _flat(cb: Callable, line := GOLD) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var h := StyleBoxFlat.new()
	h.bg_color = Color(1, 1, 1, 0.10)
	h.border_width_left = 6
	h.border_color = line
	var p := h.duplicate()
	p.bg_color = Color(1, 1, 1, 0.26)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.pressed.connect(func() -> void:
		Au.sfx("select")
		cb.call())
	return b

func _shade(cb: Callable) -> Control:
	var c := UI.full(Control.new())
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(cb.bind(c))
	add_child(c)
	return c

## 深色版型共用：右上角的星光、星塵、卡片數、設定
func _hud(f: Control) -> void:
	var x := 700.0
	for e in [["star", str(StoryManager.points)], ["gem", str(StoryManager.stardust)], ["album", "%d／%d" % [StoryManager.count(), StoryManager.cards().size()]]]:
		var p := Panel.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.04, 0.14, 0.72), 6, 2, Color(1, 1, 1, 0.28)))
		f.tr_.add_child(UI.at(p, x, 24, 152, 50))
		p.add_child(UI.at(UI.pic("ui/line_" + e[0]), 10, 8, 34, 34))
		p.add_child(UI.at(_txt(e[1], 24, Color.WHITE, UI.sans()), 54, 2, 94, 46))
		x += 164
	f.tr_.add_child(UI.at(UI.pic("ui/line_gear"), 1206, 26, 46, 46))
	f.tr_.add_child(UI.hot(1196, 16, 66, 66, func() -> void: main.go("settings")))

func _logo(f: Control, x: float, y: float, w: float) -> void:
	var l := UI.logo()
	var h := w * l.texture.get_height() / l.texture.get_width()
	f.tl.add_child(UI.at(l, x, y, w, h))

func _ep_title() -> String:
	return nx.title if first else "選一首歌，自由登台"

func _ep_no() -> String:
	return "第 %d 集" % nx.no if first else "自由舞台"

func _idol(tall: float, y: float, a: float, e := 0.8) -> void:
	k = Dancer.new()
	k.setup(Dancer.SETS.kanade)
	k.tall = tall
	k.energy = e
	anchor = a
	float_y = y
	add_child(k)

## 2. 演唱會海報：左邊俐落的文字清單，右邊小奏大特寫
func _poster() -> void:
	add_child(Alive.make("bg/stage_symphony", 0.55))
	_shade(func(c: Control) -> void: c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.05, 0.03, 0.16, 0.34)))
	_idol(1120.0, 1150.0, 0.73, 0.55)
	_shade(func(c: Control) -> void:
		var W := c.size.x
		var H := c.size.y
		var A := Color(NAVY, 0.97)
		c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W * 0.50, 0), Vector2(W * 0.385, H), Vector2(0, H)]), PackedColorArray([A, Color(NAVY, 0.80), Color(NAVY, 0.86), A]))
		for i in 3:
			c.draw_line(Vector2(W * 0.50 + 10 + i * 13, 0), Vector2(W * 0.385 + 10 + i * 13, H), Color(GOLD, [1.0, 0.55, 0.25][i]), [5.0, 2.5, 1.5][i], true)
		c.draw_polygon(PackedVector2Array([Vector2(0, H - 150), Vector2(W, H - 150), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color(NAVY, 0), Color(NAVY, 0), Color(NAVY, 0.9), Color(NAVY, 0.9)])))
	var f := Frame.new()
	add_child(f)
	_logo(f, 40, 18 if StoryManager.title_id == 0 else 4, 420 if StoryManager.title_id == 0 else 290)
	_hud(f)
	f.l.add_child(UI.at(_txt("NEXT ON AIR" if first else "FREE LIVE", 20, GOLD, UI.sans()), 64, 146, 300, 30))
	f.l.add_child(UI.at(_txt(_ep_no(), 58, Color.WHITE, UI.serif()), 62, 168, 400, 74))
	f.l.add_child(UI.at(_txt(_ep_title(), 25, Color("cfd3f5"), UI.sans()), 64, 238, 440, 38))
	var go := Button.new()
	go.focus_mode = FOCUS_NONE
	go.text = "開始播放　▶" if first else "登上舞台　▶"
	go.add_theme_font_override("font", UI.sans())
	go.add_theme_font_size_override("font_size", 28)
	for n in ["font_color", "font_hover_color", "font_pressed_color"]: go.add_theme_color_override(n, NAVY)
	for e in [["normal", GOLD], ["hover", Color("ffe6ae")], ["pressed", Color("e5ac45")]]: go.add_theme_stylebox_override(e[0], UI.box(e[1], 0))
	go.pressed.connect(func() -> void:
		Au.sfx("confirm")
		_main())
	f.l.add_child(UI.at(go, 64, 282, 290, 68))
	pulse.append(go)
	var y := 362.0
	for i in ITEMS.size():
		var e: Array = ITEMS[i]
		var b := _flat(func() -> void: main.go(e[0]))
		f.l.add_child(UI.at(b, 48, y, 420, 68))
		b.add_child(UI.at(_txt("0%d" % (i + 1), 17, GOLD, UI.sans()), 16, 19, 40, 30))
		b.add_child(UI.at(_txt(e[1], 35, Color.WHITE, UI.serif()), 56, 6, 200, 56))
		b.add_child(UI.at(_txt(e[2], 14, Color("8f95cc"), UI.sans()), 242, 22, 170, 26))
		if e[0] == "album" and StoryManager.fresh.size() > 0:
			b.add_child(UI.at(_txt("NEW", 16, Color("ff6f9f"), UI.sans()), 368, 20, 50, 28))
		y += 70

## 3. 節目牆：像電視台的監看螢幕，一格一個功能
func _wall() -> void:
	UI.wall(self)
	var m := UI.inset(self)
	var grid := Control.new()
	grid.mouse_filter = MOUSE_FILTER_IGNORE
	grid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	grid.offset_left = 30 + m; grid.offset_right = -30 - m; grid.offset_top = 162; grid.offset_bottom = -66
	add_child(grid)
	var big := _tile(grid, [0.0, 0.0, 0.545, 0.805], "bg/" + (nx.bg if first else "stage_dome"), _ep_no(), "ON AIR" if first else "FREE LIVE", _main, Color("ff4f6f"), 60)
	k = Dancer.new()
	k.setup(Dancer.SETS.kanade)
	k.tall = 560.0
	k.energy = 0.7
	anchor = -1.0
	big.add_child(k)
	big.move_child(k, 1)
	var tl := _txt(_ep_title(), 25, Color("dfe4ff"), UI.sans(), 8)
	tl.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	tl.offset_left = 26; tl.offset_top = -58; tl.offset_bottom = -16
	big.add_child(tl)
	var play := UI.button(("繼續播放　▶" if StoryManager.node_id != "" and StoryManager.ep_id == nx.id else "開始播放　▶") if first else "登上舞台　▶", _main, UI.YEL, 26)
	play.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	play.offset_left = -236; play.offset_right = -22; play.offset_top = -92; play.offset_bottom = -26
	big.add_child(play)
	pulse.append(play)
	var mu := _tile(grid, [0.0, 0.83, 0.545, 1.0], "bg/stage_dome", "音樂播放器", "MUSIC", func() -> void: main.go("music"), Color("ff9a5a"), 30)
	var got := StoryManager.tracks().filter(StoryManager.has_track).size()
	var ml := _txt("已取得 %d／%d 首" % [got, StoryManager.tracks().size()], 21, Color("dfe4ff"), UI.sans(), 8)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ml.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ml.offset_right = -150; ml.offset_top = 24
	mu.add_child(ml)
	var eq := UI.full(Control.new())
	eq.mouse_filter = MOUSE_FILTER_IGNORE
	eq.draw.connect(func() -> void:
		for i in 9:
			var h := 10.0 + 34.0 * absf(sin(Au.beat() * PI * 0.5 + i * 1.3)) * (0.55 + 0.45 * sin(t * 2.3 + i * 2.1))
			eq.draw_rect(Rect2(eq.size.x - 128.0 + i * 12.0, eq.size.y - 16.0 - maxf(6.0, h), 7, maxf(6.0, h)), Color("ffb47a")))
	mu.add_child(eq)
	meter = eq
	var pics := {"free": "bg/stage_symphony", "gacha": "ui/gacha", "album": "cards/card_kanade_01", "wardrobe": "bg/backstage", "episodes": "bg/stage_candy"}
	var acc := {"free": Color("4fc3ff"), "gacha": GOLD, "album": Color("b18cff"), "wardrobe": Color("ff8fc8"), "episodes": Color("6fe0b0")}
	var L := [["episodes", 0.56, 0.0, 0.775, 0.49], ["free", 0.785, 0.0, 1.0, 0.49], ["gacha", 0.56, 0.51, 0.775, 1.0], ["album", 0.785, 0.51, 1.0, 0.75], ["wardrobe", 0.785, 0.77, 1.0, 1.0]]
	for e in L:
		var it: Array = ITEMS.filter(func(x: Array) -> bool: return x[0] == e[0])[0]
		var tile := _tile(grid, e.slice(1), pics[e[0]], it[1], it[2], func() -> void: main.go(e[0]), acc[e[0]], 34)
		if e[0] == "album" and StoryManager.fresh.size() > 0:
			var nw := UI.tag("NEW", UI.RED, 0, 0, 17)
			nw.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
			nw.offset_left = -62; nw.offset_right = 0; nw.offset_bottom = 31
			tile.add_child(nw)
	var bar := ColorRect.new()
	bar.color = Color("ff4f6f")
	bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -48
	bar.clip_contents = true
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bar)
	ticker = _txt("★　%s　%s　★　每 5 抽一定有新卡片　★　收視率 85%% 以上會解鎖隱藏花絮　★　已收集 %d 張卡片　" % [_ep_no(), _ep_title(), StoryManager.count()], 23, Color.WHITE, UI.sans())
	bar.add_child(UI.at(ticker, 0, 2, 1700, 44))
	var f := Frame.new()
	add_child(f)
	_logo(f, 30, 22 if StoryManager.title_id == 0 else 8, 420 if StoryManager.title_id == 0 else 290)
	_hud(f)

func _tile(p: Control, a: Array, img: String, name: String, en: String, cb: Callable, col: Color, size: int) -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.anchor_left = a[0]; c.anchor_top = a[1]; c.anchor_right = a[2]; c.anchor_bottom = a[3]
	p.add_child(c)
	var t := UI.pic(img, true)
	t.modulate = Color(0.82, 0.82, 0.95)
	c.add_child(UI.full(t))
	var s := UI.full(Control.new())
	s.mouse_filter = MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		var H := s.size.y
		s.draw_polygon(PackedVector2Array([Vector2(0, H * 0.25), Vector2(s.size.x, H * 0.25), s.size, Vector2(0, H)]), PackedColorArray([Color(NAVY, 0), Color(NAVY, 0), Color(NAVY, 0.94), Color(NAVY, 0.94)]))
		s.draw_rect(Rect2(Vector2.ONE, s.size - Vector2(2, 2)), Color(1, 1, 1, 0.30), false, 2.0)
		s.draw_rect(Rect2(0, H - 5, s.size.x, 5), col))
	c.add_child(s)
	var up := 58.0 if size > 50 else 0.0
	var n := _txt(name, size, Color.WHITE, UI.sans(), 10)
	n.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	n.offset_left = 26 if size > 50 else 18; n.offset_top = -14 - size * 1.35 - up; n.offset_bottom = -12 - up
	c.add_child(n)
	var tag := Panel.new()
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", UI.box(col, 0))
	var tw := 24.0 + en.length() * 10.5
	c.add_child(UI.at(tag, 0, 0, tw, 30))
	var tl := _txt(en, 16, NAVY, UI.sans())
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_child(UI.at(tl, 0, 0, tw, 28))
	var b := _flat(cb, col)
	c.add_child(UI.full(b))
	return c

## 4. 星光舞台：人物站在巨蛋中央，功能收在下方的導覽列
func _stage() -> void:
	add_child(Alive.make("bg/stage_dome", 1.0))
	_shade(func(c: Control) -> void:
		var H := c.size.y
		c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(c.size.x, 0), Vector2(c.size.x, 190), Vector2(0, 190)]), PackedColorArray([Color(NAVY, 0.82), Color(NAVY, 0.82), Color(NAVY, 0), Color(NAVY, 0)]))
		c.draw_polygon(PackedVector2Array([Vector2(0, H - 330), Vector2(c.size.x, H - 330), c.size, Vector2(0, H)]), PackedColorArray([Color(NAVY, 0), Color(NAVY, 0), Color(NAVY, 0.95), Color(NAVY, 0.95)])))
	var pals: Array = []
	if StoryManager.cleared.has("e03"): pals.append("rion")
	if StoryManager.cleared.has("e02"): pals += ["moe", "mei"]
	for i in mini(2, pals.size()):
		var d := Dancer.new()
		d.setup(Dancer.SETS[pals[i]])
		d.tall = 470.0
		d.energy = 0.75
		d.tint = Color(0.80, 0.80, 0.95)
		add_child(d)
		others.append([d, 215.0 * (1 if i == 0 else -1)])
	_idol(560.0, 618.0, 0.5)
	var f := Frame.new()
	add_child(f)
	_logo(f, 36, 16, 400 if StoryManager.title_id == 0 else 280)
	_hud(f)
	# 左邊：第一季進度
	var eps := StoryManager.ready_eps()
	var done := StoryManager.cleared.size()
	f.l.add_child(UI.at(_txt("第一季", 24, GOLD, UI.serif()), 40, 392, 200, 36))
	f.l.add_child(UI.at(_txt("%d／10" % done, 54, Color.WHITE, UI.sans(), 8), 38, 420, 260, 74))
	var bar := Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		for i in 10: bar.draw_rect(Rect2(i * 25, 0, 21, 8), GOLD if i < done else Color(1, 1, 1, 0.45 if i < eps.size() else 0.18)))
	f.l.add_child(UI.at(bar, 40, 500, 260, 10))
	# 右邊：像門票的開播按鈕
	var tk := Button.new()
	tk.focus_mode = FOCUS_NONE
	for n in ["normal", "hover", "pressed"]: tk.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	tk.draw.connect(func() -> void:
		var z := tk.size
		var up := 1.12 if tk.is_hovered() else 1.0
		var P := PackedVector2Array()
		for i in 13: P.append(Vector2(0, z.y / 2) + Vector2.from_angle(-PI / 2 + i * PI / 12) * 15)
		var Q := PackedVector2Array([Vector2(0, 0)])
		Q.append_array(P)
		Q.append_array([Vector2(0, z.y), Vector2(z.x, z.y)])
		for i in 13: Q.append(Vector2(z.x, z.y / 2) + Vector2.from_angle(PI / 2 + i * PI / 12) * 15)
		Q.append(Vector2(z.x, 0))
		var C := PackedColorArray()
		for q in Q: C.append(Color("ff4f8a").lerp(Color("7a4bff"), q.x / z.x) * Color(up, up, up))
		tk.draw_polygon(Q, C)
		tk.draw_rect(Rect2(9, 9, z.x - 18, z.y - 18), Color(1, 1, 1, 0.55), false, 2.0)
		for i in 11: tk.draw_line(Vector2(z.x - 74, 14 + i * 12), Vector2(z.x - 74, 20 + i * 12), Color(1, 1, 1, 0.8), 2.5))
	tk.pressed.connect(func() -> void:
		Au.sfx("confirm")
		_main())
	f.r.add_child(UI.at(tk, 924, 404, 332, 150))
	tk.add_child(UI.at(_txt("NOW ON AIR" if first else "FREE LIVE", 17, Color("ffe6b0"), UI.sans()), 26, 18, 220, 24))
	tk.add_child(UI.at(_txt(_ep_no(), 48, Color.WHITE, UI.serif()), 24, 40, 230, 62))
	var et := _txt(_ep_title(), 18, Color("ffeaf6"), UI.sans())
	et.clip_text = true
	tk.add_child(UI.at(et, 26, 104, 226, 28))
	tk.add_child(UI.at(_txt("▶", 40, Color.WHITE, UI.sans()), 274, 42, 50, 62))
	pulse.append(tk)
	# 下方導覽列
	var dock := Panel.new()
	dock.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	dock.offset_top = -112
	var st := StyleBoxFlat.new()
	st.bg_color = Color(NAVY, 0.90)
	st.border_width_top = 3
	st.border_color = GOLD
	dock.add_theme_stylebox_override("panel", st)
	add_child(dock)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 30 + UI.inset(self); row.offset_right = -30 - UI.inset(self); row.offset_top = 3
	row.add_theme_constant_override("separation", 0)
	dock.add_child(row)
	for e in ITEMS:
		var b := _flat(func() -> void: main.go(e[0]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
		var ic := UI.pic("ui/line_" + e[3])
		ic.set_anchors_preset(PRESET_CENTER_TOP)
		ic.offset_left = -24; ic.offset_right = 24; ic.offset_top = 12; ic.offset_bottom = 60
		b.add_child(ic)
		var l := _txt(e[1], 23, Color.WHITE, UI.sans())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		l.offset_top = -44; l.offset_bottom = -10
		b.add_child(l)
		if e[0] == "album" and StoryManager.fresh.size() > 0:
			b.add_child(UI.at(_txt("NEW", 16, Color("ff7fa8"), UI.sans()), 160, 8, 50, 26))

## 1. 夢幻彩虹（原本的版型）
func _cute() -> void:
	add_child(Alive.make("ui/menu_bg", 1.0))
	var f := Frame.new()
	add_child(f)
	f.tl.add_child(UI.at(UI.logo(), 14, 4, 500, 122) if StoryManager.title_id == 0 else UI.at(UI.logo(), 8, 0, 330, 144))
	k = Dancer.new()
	k.setup(Dancer.SETS.kanade)
	k.tall = 500.0
	k.energy = 0.75
	f.c.add_child(k)
	for e in [["menu_tv", "節目表", "episodes", 128, 246], ["menu_capsule", "抽卡", "gacha", 306, 346], ["menu_hanger", "偶像衣櫃", "wardrobe", 128, 414], ["menu_book", "卡片收藏", "album", 306, 516]]:
		var p := f.put(f.l, e[0])
		p.pivot_offset = p.size / 2
		bob.append(p)
		f.l.add_child(UI.hot(p.position.x, p.position.y, p.size.x, p.size.y + 26, func() -> void: main.go(e[2])))
		_tag(f.l, e[1], e[3], e[4], 27)
	var st := f.put(f.r, "menu_star")
	st.pivot_offset = st.size / 2
	big = st
	_tag(f.r, ("繼續第 %d 集" if StoryManager.node_id != "" and StoryManager.ep_id == nx.id else "開始第 %d 集") % nx.no if first else "自由舞台", 1082, 506, 40)
	if first and StoryManager.cleared.has("e01"):      # 有新的一集時，自由舞台放在旁邊
		f.r.add_child(UI.at(UI.button("自由舞台", func() -> void: main.go("free"), Color("5b8def"), 27), 982, 590, 200, 74))
	f.r.add_child(UI.hot(st.position.x, st.position.y, st.size.x, 320, func() -> void:
		if first: start_episode(nx.id)
		else: main.go("free"), "confirm"))
	for e in [["menu_coin", str(StoryManager.points), 656], ["menu_dust", str(StoryManager.stardust), 856], ["menu_ticket", "%d 張" % StoryManager.owned.size(), 1056]]:
		f.put(f.tr_, e[0])
		f.tr_.add_child(UI.at(UI.label(e[1], 28), e[2], 30, 100, 44))
	f.put(f.tr_, "menu_gear")
	f.tr_.add_child(UI.hot(1184, 12, 82, 80, func() -> void: main.go("settings")))
	var bub := UI.panel(Color(1, 1, 1, 0.92), 34)
	f.l.add_child(UI.at(bub, 34, 578, 350, 108))
	say = UI.label(LINES[0], 27)
	say.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	bub.add_child(UI.at(say, 20, 8, 310, 92))
	f.c.add_child(UI.hot(500, 90, 280, 480, _poke, "pop"))
	if StoryManager.fresh.size() > 0:
		f.l.add_child(UI.at(UI.label("NEW", 24, Color.WHITE, 10, Color("e8306f")), 346, 384, 70, 34))

func start_episode(ep: String) -> void:
	main.go("story", {"ep": ep, "node": StoryManager.node_id if StoryManager.ep_id == ep else ""})

func _tag(s: Control, text: String, x: float, y: float, size: int) -> void:
	var l := UI.label(text, size, Color.WHITE, 12, Color("7a4bd0"))
	s.add_child(UI.at(l, x - 200, y - 4, 400, 44))

func _poke() -> void:
	hop = 0.0
	if say: say.text = LINES[randi() % LINES.size()]

func _process(d: float) -> void:
	t += d
	if meter: meter.queue_redraw()
	var y := 0.0
	if hop >= 0.0:
		hop += d
		y = -absf(sin(hop * 7.0)) * 46.0
		if hop > 0.9:
			hop = -1.0
	if StoryManager.menu_style == 0:
		k.position = Vector2(640, 566 + y)
	elif anchor < 0.0:
		var c: Control = k.get_parent()
		k.position = Vector2(c.size.x * 0.68, c.size.y + 150.0)
	else:
		k.position = Vector2(size.x * anchor, size.y - 720.0 + float_y)
	k.dance(Au.beat(), d)
	for i in others.size():
		others[i][0].position = Vector2(size.x / 2 + others[i][1], size.y - 720.0 + 596.0)
		others[i][0].dance(Au.beat() + 2.0 * i + 1.0, d)
	for b in pulse:
		b.pivot_offset = b.size / 2
		b.scale = Vector2.ONE * (1.0 + 0.025 * exp(-fposmod(Au.beat(), 1.0) * 4.0))
	if ticker:
		ticker.position.x -= 90.0 * d
		if ticker.position.x < -ticker.get_minimum_size().x:
			ticker.position.x = size.x
	for i in bob.size():          # 圖示輕輕搖、麥克風跟著拍子跳
		bob[i].rotation = sin(t * 1.6 + i * 1.4) * 0.045
		bob[i].scale = Vector2.ONE * (1.0 + 0.02 * sin(t * 2.3 + i))
	if big: big.scale = Vector2.ONE * (1.0 + 0.045 * exp(-fposmod(Au.beat(), 1.0) * 4.0))
	if big: big.rotation = sin(t * 1.2) * 0.02
