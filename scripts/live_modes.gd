extends Node
## 第 8～10 集的專屬玩法，掛在 live.gd 上（v）。譜面的 mode 決定是哪一種：
## miracle 奇蹟覺醒（左右快搖）、run 奔跑跳作業本、duel 光芒拔河、relay 十人接力

const WHO := {"moe": ["小萌", Color("ff8fbd"), "草莓色的星光，接好囉！"], "mei": ["小芽", Color("7ff0c8"), "薄荷色的星光，飛過去囉！"], "yu": ["悠悠", Color("b6e07a"), "把這顆星星，輕輕夾進繪本裡。"],
	"suzu": ["阿鈴", Color("ff7a4d"), "咚咚咔！全城都聽見了嗎？"], "mieru": ["蜜兒", Color("ffb13d"), "跟緊我的腳步！"], "nagi": ["小凪", Color("8fe6ff"), "冰晶旋律，送達。"],
	"sara": ["紗羅", Color("c79bff"), "讓星光照亮每一顆溫柔的心。"], "lilith": ["莉莉絲", Color("ff4d6a"), "這一棒，可別給我漏接了！"], "rself": ["璃音", Color("6ea8ff"), "不戴墨鏡，我也會大聲唱！"],
	"kself": ["小奏", Color("ff9fe0"), "謝謝大家，讓愛結巴的我站在這裡！"]}
const RAIN := [Color("ff6f8f"), Color("ff9f5a"), Color("ffe066"), Color("7ff0a8"), Color("6fd6ff"), Color("7f9bff"), Color("d08bff")]

var v: Control                     # live.gd
var mode := ""
var hud: Control
# 奇蹟覺醒
var charge := 0.0
var st := 0                        # 0 還沒 1 搖晃中 2 集滿 3 覺醒了
var ok := false
var last_x := 1.0
var step_i := 0
var wing := 0.0
var wall: Label
# 奔跑
var road: Control
var dist := 0.0
# 拔河／接力
var rounds: Array = []             # {a, b, n, hit, st:0 還沒 1 成功 2 沒成功, who}
var now_i := -1
var tug := 0.5
var final := 0.0                   # 彩虹橋（0～1）
var won := 0
var mets: Array = []               # 流星 {p, d, c, t, z}
var met_t := 0.0
var open := 0.0                    # 屋頂打開（0～1）

func setup() -> void:
	match mode:
		"miracle":
			v.tex.wing = v.UI.tex("ui/wing")
			v.tex.ssr = v.UI.tex("cards/card_kanade_ssr")
		"run": v.tex.clap = v.UI.tex("ui/notebook")
		"duel": v.tex.crown = v.UI.tex("ui/crown")
	for r in v.song.get("duel", []):
		rounds.append({"a": r[0], "b": r[1], "who": ""})
	for r in v.song.get("relay", []):
		rounds.append({"a": r[1], "b": r[2], "who": r[0]})
	for r in rounds:
		r.n = maxi(1, v.notes.filter(func(n: Dictionary) -> bool: return n.t >= r.a and n.t < r.b).size())
		r.hit = 0
		r.st = 0

func points() -> float:
	return 6.0 if mode == "miracle" else rounds.size() * (3.0 if mode == "duel" else 1.0)

## 背景（在所有人後面）
func build_back() -> void:
	if mode != "run":
		return
	road = v.UI.full(Control.new())
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	road.draw.connect(_draw_road)
	v.add_child(road)
	v.tex.road0 = v.UI.tex("bg/hallway")
	v.tex.road1 = v.UI.tex("bg/street_sunset")

func build_hud() -> void:
	if mode == "miracle":
		wall = v.UI.label("高牆 99.9%", 30, Color.WHITE, 12, Color("8a1f3c"))
		v.top.add_child(v.UI.at(wall, 104, 152, 240, 48))
	elif mode in ["duel", "relay"]:
		hud = v.UI.full(Control.new())
		hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.draw.connect(_draw_duel if mode == "duel" else _draw_relay)
		v.add_child(hud)

func awake() -> bool:
	return st == 3

func hit() -> void:
	if now_i >= 0 and rounds[now_i].st == 0:
		rounds[now_i].hit += 1

# ---------- 每一格 ----------
func step(d: float) -> void:
	var play: bool = v.state in ["play", "end"]
	match mode:
		"miracle": _miracle(d, play)
		"run":
			if v.state == "play": dist += d * 340.0
			road.visible = v.now < v.song.flip_at + 0.5
			road.queue_redraw()
		"duel", "relay":
			_rounds(d, play)
			hud.queue_redraw()
	for m in mets: m.t += d
	mets = mets.filter(func(m: Dictionary) -> bool: return m.t < 1.5)
	if v.sky: v.sky.queue_redraw()

func _miracle(d: float, play: bool) -> void:
	var M: Array = v.song.miracle
	v.flip_btn.visible = false         # 這首歌不用翻面按鈕，改成搖晃卡片
	wing = move_toward(wing, 1.0 if st == 3 else 0.0, d * 1.1)
	if not play:
		return
	if st == 0 and v.now >= M[0]:
		st = 1
		last_x = v.target
		v.say("紗羅：就是現在——喚醒屬於妳自己的星光吧，小奏！", 4.5)
		Au.sfx("harp", 0.7)
	if st == 1:
		var mv: float = absf(v.target - last_x)
		last_x = v.target
		if mv > 0.0:
			charge = minf(1.0, charge + mv * {"EASY": 0.036, "NORMAL": 0.028, "HARD": 0.024}[v.args.diff])
			if randf() < mv * 0.6: v._spark(v.card, 2)
		if int(charge * 10.0) > step_i:                   # 每集滿一格，音階往上爬
			step_i = int(charge * 10.0)
			Au.sfx("hit%d" % mini(5, int(step_i * 0.55)), 0.8, 1.0 + step_i * 0.03)
			Input.vibrate_handheld(15)
		if charge >= 1.0:
			st = 2
			ok = true
			v.earned += 6.0
			Au.sfx("ready", 0.9)
			v.say("嗶啵：卡片醒過來了！它在發光！！", 3.5)
			for i in 3: v._spark(i, 10)
	if st in [1, 2] and v.now >= v.song.flip_at - 0.02:
		st = 3
		v.flipped = v.now
		v.flip_used = ok
		v.tex.card = v.tex.ssr
		v.spin = 0.0
		v.hop = 0.0
		Au.sfx("transform", 0.9)
		Au.sfx("flash5", 0.5)
		Input.vibrate_handheld(150)
		v.fx.append({"k": "flash", "t": 0.0, "d": 0.7})
		v.fx.append({"k": "miracle", "t": 0.0, "d": 2.4})
		for i in 3: v._spark(i, 22)
		wall.text = "奇蹟覺醒 MAX"
		wall.add_theme_color_override("font_outline_color", Color("d07a10"))
		v.say("小奏：照亮夜空的奇蹟星光——全部收下吧！！", 5.0, "kanade")

func _rounds(d: float, play: bool) -> void:
	for i in rounds.size():
		var r: Dictionary = rounds[i]
		if not play or r.st != 0:
			continue
		if v.now >= r.a and now_i < i:
			now_i = i
			if mode == "relay":
				var w: Array = WHO[r.who]
				v.say("%s：%s" % [w[0], w[2]], 3.6)
		if v.now >= r.b or mode == "relay" and i == now_i and r.hit >= r.n:
			var good: bool = r.hit >= r.n * (0.62 if mode == "duel" else 0.7)
			r.st = 1 if good else 2
			if good:
				won += 1
				v.earned += 3.0 if mode == "duel" else 1.0
				v.hop = 0.0
			if mode == "duel":
				v.fx.append({"k": "round", "s": "星光得分！" if good else "皇冠搶先！", "c": Color("5a6bff") if good else Color("b0263d"), "t": 0.0, "d": 1.5})
				Au.sfx("page_done" if good else "knock", 0.7)
				v.say((["小奏：拾起放學後的星光，跑向屬於我們的明天！", "璃音：就是這個節拍，我們能贏！", "莉莉絲：……哼，這才配當我的對手！"] if good else ["莉莉絲：怎麼了？皇冠可不會停下來等妳們！", "黑桃：喵哈哈！看到皇冠的厲害了吧喵！", "璃音：別急，下一段我們追回來！"])[mini(i, 2)], 3.4)
				if i == rounds.size() - 1:
					final = 0.01
					v.fx.append({"k": "flash", "t": 0.0, "d": 0.5})
			elif good:
				Au.sfx("hit%d" % (i % 6), 0.9)
				meteor(WHO[r.who][1], 1.2)
	if mode == "duel":
		var goal := 0.5
		if now_i >= 0 and rounds[now_i].st == 0:          # 接到六成就打平，全接到就推到底
			var r: Dictionary = rounds[now_i]
			var past: float = clampf((v.now - r.a) / (r.b - r.a), 0.0, 1.0) * r.n
			goal = clampf(0.5 + (r.hit - 0.62 * past) / (r.n * 0.80), 0.04, 0.96)
		tug = lerpf(tug, 0.5 if final > 0.0 else goal, 1.0 - exp(-d * 4.0))
		if final > 0.0: final = minf(1.0, final + d * 0.55)
	elif v.now >= v.song.sky and play:
		if open == 0.0:
			v.say("嗶啵：屋頂打開了！看，是真正的星空——！", 4.0)
			Au.sfx("crystal", 0.7)
		open = minf(1.0, open + d * 0.5)
		met_t -= d
		if met_t < 0.0 and won > 0:                       # 點亮的人越多，流星越多
			met_t = 3.4 / won
			var lit := rounds.filter(func(r: Dictionary) -> bool: return r.st == 1)
			meteor(WHO[lit[randi() % lit.size()].who][1], randf_range(0.6, 1.1))

func meteor(c: Color, z := 1.0) -> void:
	var W: float = v.size.x
	mets.append({"p": Vector2(randf_range(W * 0.15, W * 1.1), randf_range(-50.0, 70.0)), "d": Vector2(-1.0, 0.52) * randf_range(420, 620), "c": c, "t": 0.0, "z": z})

## 點一下，從大星星往夜空射出一顆
func send(z := 1.25) -> void:
	var a := randf_range(-2.75, -0.39)
	mets.append({"p": v.pt(1.0, 0.0) + Vector2(0, -90), "d": Vector2.from_angle(a) * randf_range(620, 860), "c": any_color(), "t": 0.0, "z": z, "up": true})

func any_color() -> Color:
	return WHO.values()[randi() % 10][1]

## 連點集滿時（live.gd 的 rolls）
func roll_done() -> void:
	if mode == "relay":
		for i in 14: send(1.5)
		return
	var f: String = StoryManager.flags.get("final", "genki")
	var K: Array = {"genki": ["heart", "heart", "star"], "sync": ["star", "star", "heart"], "surprise": ["fish", "star", "heart", "ring"]}[f]
	for i in K.size(): v._launch(K[i], 1.0, i * 0.3)
	v.say({"genki": "小奏：元氣全開——送到全城每個角落！", "sync": "小奏＆璃音：這就是我們的默契！", "surprise": "小奏：看我們的超級大絕招——！"}[f], 3.2)

# ---------- 畫面 ----------
func _draw_road() -> void:
	var H: float = road.size.y
	var W: float = road.size.x
	var out := clampf((v.now - v.song.flip_at + 0.3) * 2.0, 0.0, 1.0)
	var k := clampf((v.now - v.song.run + 0.5) * 1.0, 0.0, 1.0)
	for j in 2:
		var a: float = (1.0 if j == 0 else k) * (1.0 - out)
		if a <= 0.0 or j == 0 and k >= 1.0:
			continue
		var t: Texture2D = v.tex["road%d" % j]
		var w: float = t.get_width() * H / t.get_height()
		var i0 := int(floorf(dist / w))
		for i in range(i0, i0 + int(W / w) + 3):          # 一張正、一張反接起來，就是跑不完的路
			var x := i * w - dist
			road.draw_set_transform(Vector2(x + (w if i % 2 else 0.0), 0), 0.0, Vector2(-1.0 if i % 2 else 1.0, 1.0))
			road.draw_texture_rect(t, Rect2(0, 0, w + 1.0, H), false, Color(1, 1, 1, a))
		road.draw_set_transform(Vector2.ZERO)
	if v.state == "play":
		for i in 12:                                     # 速度線
			var y := 90.0 + fposmod(i * 61.8, H * 0.5)
			var x := W - fposmod(dist * (2.2 + i % 3 * 0.5) + i * 237.0, W + 300.0)
			road.draw_line(Vector2(x, y), Vector2(x + 110 + i % 4 * 36, y), Color(1, 1, 1, 0.34 * (1.0 - out)), 3.0, true)

func draw_sky(c: Control) -> void:
	var W: float = v.size.x
	if mode == "miracle" and wing > 0.0:
		var o: Vector2 = v.idol.position + Vector2(0, -v.idol.tall * 0.60)
		var e := 1.0 - pow(1.0 - wing, 3.0)
		var g := 262.0 + 14.0 * sin(v.clock * 4.0)
		c.draw_set_transform(o, v.clock * 0.25)
		c.draw_texture_rect(v.tex.burst, Rect2(-g, -g, g * 2, g * 2), false, Color(1.0, 0.95, 0.75, 0.5 * e))
		for s in [-1.0, 1.0]:
			var fl := 1.0 + 0.09 * sin(v.beat() * PI)     # 跟著拍子拍動
			c.draw_set_transform(o + Vector2(s * 8.0, 0), s * (-0.55 * (1.0 - e) + 0.05 * sin(v.beat() * PI)), Vector2(s * e * fl, lerpf(0.4, 1.0, e)))
			c.draw_texture_rect(v.tex.wing, Rect2(-40, -282, 345, 454), false, Color(1, 1, 1, e))
		c.draw_set_transform(Vector2.ZERO)
	if mode == "duel":
		if final <= 0.0 and now_i >= 0 and rounds[now_i].st == 0:
			var x: float = W * lerpf(0.14, 0.86, 1.0 - tug)     # 皇冠在左、星光在右；星光越強，往左推得越多
			var y := 196.0
			for i in 3:
				var h: float = [54.0, 32.0, 12.0][i] * (1.0 + 0.12 * sin(v.clock * 17.0 + i))
				var a: float = [0.25, 0.45, 0.95][i]
				c.draw_rect(Rect2(0, y - h / 2, x, h), Color([Color("ff2f4f"), Color("ff7a4d"), Color("ffe9c4")][i], a))
				c.draw_rect(Rect2(x, y - h / 2, W - x, h), Color([Color("7a6bff"), Color("ff8fe0"), Color("f2f7ff")][i], a))
			var g := 110.0 + 22.0 * sin(v.clock * 21.0)
			c.draw_set_transform(Vector2(x, y), v.clock * 3.0)
			c.draw_texture_rect(v.tex.burst, Rect2(-g, -g, g * 2, g * 2), false)
			c.draw_set_transform(Vector2.ZERO)
		elif final > 0.0:                                # 兩邊的光在空中交織成彩虹橋
			var o := Vector2(W / 2, 690.0)
			var R0 := W * 0.46
			for i in 7:
				var col: Color = RAIN[i].lightened(0.1 + 0.1 * sin(v.clock * 4.0 + i))
				var half := (PI * 0.40) * minf(1.0, final * 1.6)
				var R := R0 - i * 15.0
				c.draw_arc(o, R, -PI + 0.28, -PI + 0.28 + half * 1.07, 46, Color(col, 0.72), 16.0, true)
				c.draw_arc(o, R, -0.28 - half * 1.07, -0.28, 46, Color(col, 0.72), 16.0, true)
			for i in 26:
				var a := -PI + 0.3 + fposmod(i * 0.618 + v.clock * 0.07, 1.0) * (PI - 0.6)
				var p := o + Vector2.from_angle(a) * (R0 - 45.0 + 40.0 * sin(i * 2.3 + v.clock))
				var r := 8.0 + 5.0 * sin(v.clock * 5.0 + i)
				c.draw_texture_rect(v.tex.ico_star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, final))
	if open > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.02, 0.02, 0.13, 0.66 * open))
		for i in 90:
			var p := Vector2(fposmod(i * 0.6180339, 1.0) * W, fposmod(i * 0.7548777, 1.0) * v.size.y * 0.5)
			c.draw_circle(p, 1.4 + (i % 3) * 0.7, Color(1, 1, 1, open * (0.45 + 0.45 * sin(v.clock * 2.0 + i * 1.7))))
	_draw_mets(c, false)

func _draw_mets(c: Control, up: bool) -> void:
	for m in mets:
		if m.has("up") != up:
			continue
		var k: float = m.t / 1.5
		var a := clampf((1.0 - k) * 3.0, 0.0, 1.0) * clampf(k * 8.0, 0.0, 1.0)
		var p: Vector2 = m.p + m.d * m.t
		var n: Vector2 = m.d.normalized()
		for i in 12:
			c.draw_line(p - n * i * 19.0 * m.z, p - n * (i + 1) * 19.0 * m.z, Color(m.c.lightened(0.5 - i * 0.04), a * (1.0 - i / 12.0)), (11.0 - i * 0.65) * m.z, true)
		c.draw_circle(p, 17.0 * m.z, Color(m.c, 0.32 * a))
		var r: float = 17.0 * m.z
		c.draw_texture_rect(v.tex.ico_star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, a))

func draw_front(c: Control) -> void:
	if not (mode == "miracle" and st in [1, 2] and v.state != "end"):
		return
	var font: Font = v.get_theme_default_font()
	var o := Vector2(v.size.x / 2, v.jy() - 176.0)
	var w := 116.0
	var sh := sin(v.clock * 46.0) * (2.0 + 5.0 * charge)
	c.draw_circle(o, w * 1.22, Color(0.05, 0.02, 0.15, 0.50))
	var g := w * (1.3 + 1.1 * charge) + 8.0 * sin(v.clock * 11.0)
	c.draw_set_transform(o, v.clock)
	c.draw_texture_rect(v.tex.burst, Rect2(-g, -g, g * 2, g * 2), false, Color(1, 1, 1, 0.25 + 0.75 * charge))
	c.draw_set_transform(o + Vector2(sh, 0), sh * 0.012)
	c.draw_texture_rect(v.tex.back, Rect2(-57, -76, 114, 152), false)
	c.draw_rect(Rect2(-57, -76, 114, 152), Color(1, 1, 1, 0.55 * charge * (0.7 + 0.3 * sin(v.clock * 14.0))))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_arc(o, w * 1.12, 0, TAU, 60, Color(1, 1, 1, 0.28), 14.0, true)
	if charge > 0.0: c.draw_arc(o, w * 1.12, -PI / 2, -PI / 2 + TAU * charge, 60, Color("ffd75e") if st == 1 else Color("7ff0c8"), 14.0, true)
	var t := "左右快速滑動！" if st == 1 else "要覺醒了——！"
	var s := 1.0 + 0.07 * absf(sin(v.clock * 8.0))
	c.draw_set_transform(o + Vector2(0, -w * 1.34), 0.0, Vector2(s, s))
	c.draw_string_outline(font, Vector2(-400, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 800, 54, 20, Color("5b2fa8"))
	c.draw_string(font, Vector2(-400, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 800, 54, Color("fff3c4"))
	c.draw_set_transform(Vector2.ZERO)
	if st == 1:                                          # 兩邊的箭頭，示範手指要怎麼滑
		for q in [-1.0, 1.0]:
			var x: float = o.x + q * (196.0 + 26.0 * absf(sin(v.clock * 7.0)))
			for i in 2:
				var p := Vector2(x + q * i * 34.0, v.jy() + 20.0)
				c.draw_polyline(PackedVector2Array([p + Vector2(-q * 20, -32), p + Vector2(q * 12, 0), p + Vector2(-q * 20, 32)]), Color("5b2fa8"), 20.0, true)
				c.draw_polyline(PackedVector2Array([p + Vector2(-q * 20, -32), p + Vector2(q * 12, 0), p + Vector2(-q * 20, 32)]), Color("fff3c4"), 11.0, true)

func _draw_duel() -> void:
	var c := hud
	var font: Font = v.get_theme_default_font()
	var W := 430.0
	var o := Vector2(v.size.x / 2 - W / 2 + 40.0, 26.0)
	c.draw_style_box(v.UI.box(Color(0.05, 0.04, 0.15, 0.85), 20, 4, Color.WHITE), Rect2(o - Vector2(5, 5), Vector2(W + 10, 44)))
	if final > 0.0:
		for i in 24:
			c.draw_rect(Rect2(o.x + i * W / 24.0, o.y, W / 24.0 + 1.0, 34), Color.from_hsv(fposmod(i / 24.0 - v.clock * 0.4, 1.0), 0.45, 1.0))
		_text(c, font, "∞ MAX !!", o + Vector2(0, 30), W, 34, Color("7a2fd0"))
	else:
		var x: float = W * (1.0 - tug)
		c.draw_rect(Rect2(o, Vector2(x, 34)), Color("e0304f"))
		c.draw_rect(Rect2(o, Vector2(x, 13)), Color(1, 1, 1, 0.28))
		c.draw_rect(Rect2(o + Vector2(x, 0), Vector2(W - x, 34)), Color("6a7bff"))
		c.draw_rect(Rect2(o + Vector2(x, 0), Vector2(W - x, 13)), Color(1, 1, 1, 0.28))
		c.draw_rect(Rect2(o + Vector2(W / 2 - 1.5, -3), Vector2(3, 40)), Color(1, 1, 1, 0.9))
		c.draw_circle(o + Vector2(x, 17), 15.0 + 3.0 * sin(v.clock * 16.0), Color("fff6c8"))
		if now_i >= 0: _text(c, font, "第 %d 回合" % (now_i + 1), o + Vector2(0, 74), W, 26, Color("5a2f9a"))
		for i in rounds.size():
			var p := o + Vector2(W / 2 + (i - 1) * 30.0, 92)
			c.draw_circle(p, 9.0, Color.WHITE)
			c.draw_circle(p, 6.5, [Color("3a3560"), Color("6a7bff"), Color("e0304f")][rounds[i].st])
	c.draw_texture_rect(v.tex.crown, Rect2(o.x - 42, o.y - 16, 62, 62), false)
	c.draw_texture_rect(v.tex.note_star, Rect2(o.x + W - 20, o.y - 16, 64, 64), false)

func _draw_relay() -> void:
	var c := hud
	_draw_mets(c, true)
	var o := Vector2(v.size.x / 2 - 205.0 + 40.0, 44.0)
	c.draw_style_box(v.UI.box(Color(0.05, 0.04, 0.15, 0.72), 30, 3, Color(1, 1, 1, 0.55)), Rect2(o.x - 38, 12, 470, 64))
	for i in rounds.size():
		var r: Dictionary = rounds[i]
		var col: Color = WHO[r.who][1]
		var p := o + Vector2(i * 44.0, 0)
		var mine: bool = i == now_i and r.st == 0
		var z := 20.0 + (5.0 * absf(sin(v.clock * 6.0)) if mine else 0.0)
		if r.st == 1: c.draw_circle(p, 24.0 + 3.0 * sin(v.clock * 4.0 + i), Color(col, 0.55))
		var P := PackedVector2Array()
		for j in 10: P.append(p + Vector2.from_angle(-PI / 2 + j * PI / 5) * (z if j % 2 == 0 else z * 0.48))
		c.draw_colored_polygon(P, col.lightened(0.25) if r.st == 1 else Color(0.32, 0.31, 0.52) if not mine else col.darkened(0.25))
		P.append(P[0])
		c.draw_polyline(P, Color(1, 1, 1, 0.9 if r.st == 1 or mine else 0.35), 2.5, true)
		if mine: c.draw_arc(p, 27.0, -PI / 2, -PI / 2 + TAU * clampf(float(r.hit) / (r.n * 0.7), 0.0, 1.0), 30, Color("ffe066"), 5.0, true)

func _text(c: Control, f: Font, t: String, p: Vector2, w: float, s: int, out: Color) -> void:
	c.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, w, s, 12, out)
	c.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, w, s, Color.WHITE)

## 結算時多一行成績
func result() -> String:
	match mode:
		"miracle": return "奇蹟覺醒　成功！" if ok else "奇蹟覺醒　下次搖快一點！"
		"run": return "跳過作業本　%d／%d 本" % [v.clap_ok, v.claps.size()]
		"duel": return "光芒對決　贏了 %d／%d 回合" % [won, rounds.size()]
		"relay": return "星光接力　點亮 %d／%d 人" % [won, rounds.size()]
	return ""
