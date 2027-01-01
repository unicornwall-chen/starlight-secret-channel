extends Control
## LIVE：按住卡片左右滑，在節拍上接住星光；長軌跟著波浪滑；連點兩下＝星光翻面

const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const Modes := preload("res://scripts/live_modes.gd")
const FAR := 0.26                  # 遠端縮放
const FLIP_SEC := 10.0
const LANE_COL := [Color("ff7fb8"), Color("c79bff"), Color("6cc3ff")]
const WORD := {"perfect": ["PERFECT", Color("ff4f9a")], "great": ["GREAT", Color("2f8fe8")], "good": ["GOOD", Color("2fa97a")], "miss": ["再接再厲", Color("8d7aa8")]}
const TIPS4 := [["star", "里歐來了！", "共鳴時間會出現兩張卡片\n小奏一張、里歐一張"], ["path", "往中間滑", "兩張卡會左右對稱一起動\n也可以用兩根手指各滑一張"], ["burst", "雙卡共鳴！", "在中間「叮！」碰在一起\n收視率大加分"]]
const TIPS5 := [["page_deer", "星空畫冊", "接住掉下來的星星\n畫冊就會一筆一筆畫出來"], ["ico_star", "畫完一頁", "接到越多，線條越完整\n收視率大加分！"], ["page_rabbit", "跳上舞台", "畫好的小動物\n會跳出畫冊跑上舞台！"]]
const TIPS7 := [["taiko", "太鼓連打", "大太鼓出現時\n快速連點畫面任何地方"], ["ico_star", "點燃煙火", "點滿一圈\n煙火就會衝上天空！"], ["cards/card_lilith_01", "共鳴煙火", "副歌時兩張卡片\n一起滑到中間！"]]
const TIPS6 := [["clap", "一起拍手", "小手滑到圈圈時\n點一下畫面任何地方"], ["ico_star", "點亮黑夜", "接到越多，電力越滿\n舞台會慢慢亮起來"], ["note_flip", "電力恢復！", "副歌時快速點兩下\n全場大放光明！"]]
const TIPS8 := [["cards/card_kanade_ssr", "奇蹟覺醒", "樂團安靜下來的時候\n就是喚醒卡片的時刻"], ["ico_note", "左右快搖", "手指左右快速滑動\n把能量集滿！"], ["wing", "星光光翼", "覺醒之後長出光翼\n幫你接住更多星星"]]
const TIPS9 := [["notebook", "跳過作業本", "作業本衝過來時\n點一下畫面跳過去"], ["ico_star", "邊跑邊接", "從走廊跑到商店街\n再一路衝上舞台！"], ["burst", "雙星擊掌", "副歌時兩張卡片\n一起滑到中間擊掌"]]
const TIPS10 := [["crown", "光芒對決", "紅色是皇冠、藍色是星光\n接到越多，推得越遠"], ["ico_star", "大絕招", "大星星出現時\n快速連點蓄力！"], ["burst", "雙星共鳴", "兩張卡片一起\n滑到中間！"]]
const TIPS11 := [["ico_star", "星光接力", "十個人輪流唱\n接住星星，點亮每個人"], ["burst", "全員集合", "一個接一個上台\n最後十人一起跳！"], ["ico_heart", "送出流星", "最後快速點畫面\n把星光送給全城！"]]
const TIPSET := {"duo_tip": ["新玩法：雙卡共鳴", TIPS4], "book_tip": ["新玩法：星空畫冊", TIPS5], "clap_tip": ["新玩法：停電清唱", TIPS6], "drum_tip": ["新玩法：太鼓連打", TIPS7], "miracle_tip": ["新玩法：奇蹟覺醒", TIPS8], "run_tip": ["新玩法：放學衝刺", TIPS9], "duel_tip": ["決戰：光芒對決", TIPS10], "relay_tip": ["壓軸：星光接力", TIPS11]}
const NIGHT := "shader_type canvas_item;
uniform float dark = 0.0; uniform vec2 res = vec2(1280.0, 720.0);
uniform vec4 l0; uniform vec4 l1; uniform vec4 l2; uniform vec4 l3;
vec4 lamp(vec2 p, vec4 l, vec3 c) { vec2 d = (p - l.xy) / max(l.z, 1.0); float g = exp(-dot(d, d)) * l.w; return vec4(c * g, g); }
void fragment() {
	vec2 p = UV * res;
	vec4 s = lamp(p, l0, vec3(1.0, 0.82, 0.5)) + lamp(p, l1, vec3(1.0, 0.80, 0.62)) + lamp(p, l2, vec3(0.45, 0.85, 1.0)) + lamp(p, l3, vec3(1.0, 0.66, 0.25));
	float k = clamp(s.a, 0.0, 1.0);
	COLOR = vec4(mix(vec3(0.015, 0.02, 0.08), s.rgb / max(s.a, 0.01), k), dark * mix(1.0, 0.16, k));
}"
const TIPS := [["note_star", "左右滑動", "按住小奏的卡片\n滑到星光掉下來的軌道"], ["ico_note", "跟著波浪", "看到長長的彩色軌道\n就跟著它一起滑"], ["note_flip", "星光翻面", "副歌時快速點兩下\n收視率大加分！"]]

var main: Control
var args: Dictionary
var song: Dictionary
var chart: Dictionary
var notes: Array = []              # {t, l, st:0 等待 1 接到 2 錯過}
var holds: Array = []              # {p:[[t,l]…], ticks:[{t,l,st}], }
var approach := 2.0
var P := 0.5
var now := -99.0
var state := "tips"                # tips, count, play, pause, end
var card := 1.0                    # 卡片所在軌道（0~2，連續）
var target := 1.0
var card_v := 0.0
var earned := 0.0
var total := 1.0
var combo := 0
var best_combo := 0
var cnt := {"perfect": 0, "great": 0, "good": 0, "miss": 0}
var gauge := 0.0                   # 翻面能量 0~1
var flipped := -999.0               # 上次翻面時間
var flip_used := false
var shown := 30.0
var last_tap := -9.0
var clock := 0.0
var spin := -1.0
var hop := -1.0
var sway := 0.0
var fx: Array = []                 # {k, x, y, t, …}
var said: Dictionary = {}
var tex: Dictionary = {}

var beams: Control
var idol: Node2D
var cast: Array = []                # [{n, x}]，和小奏一起跳舞的夥伴
var info: Dictionary
var flair := ""                     # 第 2 集選的舞台機關：bubble 泡泡、bounce 彈跳地板
var bub_t := 0.0
var fin: Node = null                # 第 8～10 集的專屬玩法（live_modes.gd）
var mate := 1.0                     # 里歐的卡片位置（雙卡共鳴時才出現）
var mate_a := 0.0
var duo: Dictionary = {}            # 現在這一段共鳴
var has_duo := false
var fingers: Dictionary = {}
var reso := 0
var claps: Array = []               # 第 6 集：拍手 {t, st}
var clap_ok := 0
var clap_at := -9.0
var rolls: Array = []               # 第 7 集：太鼓連打 {a, b, n, hit, st:0 還沒 1 點滿 2 沒點滿}
var fws: Array = []                 # 天上的煙火
var fw_ok := 0
var fw_i := 0
var drum_at := -9.0
var drum_n := 0
var FW: Dictionary
var pages: Array = []               # 第 5 集：星空畫冊 {k, a, b, name, line, n, hit, st:0 還沒 1 完成 2 沒畫完, done_at}
var page_ok := 0
var page_i := -1
var ink := 0.0                      # 畫到哪裡了（0~1，慢慢追上）
var book: Control
var sky: Control                    # 舞台上空奔跑的小動物
var dark := false
var night: ColorRect
var night_a := 0.0
var power := 12.0
var pre_n := 1                      # 副歌前總共要接幾個
var pre_ok := 0
var power_l: Label
var lit := -99.0                    # 電力恢復的時間
var cue: Control                    # 右上方的翻面提示
var cue_card: TextureRect
var big: TextureRect                # 翻面時舞台中央的大卡片
var strip: Panel
var strip_l: Label
var track: Control
var top: Control
var gfill: Panel
var rate: Label
var combo_l: Label
var bubble: PanelContainer
var bubble_l: Label
var pet: TextureRect
var flip_btn: Button
var tips: Control
var bubble_until := -1.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	song = StoryManager.json("res://data/charts/%s.json" % args.song)
	chart = song.charts[args.diff]
	info = StoryManager.song(args.song)
	if args.song == "song_02":
		flair = StoryManager.flags.get("candy", "bubble")
	P = 60.0 / song.bpm
	approach = song.approach[args.diff]
	for n in chart.notes:
		notes.append({"t": n[0], "l": n[1], "st": 0})
	for h in chart.holds:
		var ticks: Array = []
		var t: float = h.p[0][0]
		while t <= h.p[-1][0] + 0.01:
			ticks.append({"t": t, "l": path_x(h.p, t), "st": 0})
			t += P / 2.0
		holds.append({"p": h.p, "ticks": ticks, "on": false, "duo": h.has("duo"), "done": false})
		has_duo = has_duo or h.has("duo")
	dark = song.has("dark")
	for t in chart.get("claps", []):
		claps.append({"t": t, "st": 0})
	for r in chart.get("rolls", []):
		rolls.append({"a": r[0], "b": r[1], "n": int(r[2]), "hit": 0, "st": 0})
	pre_n = maxi(1, notes.filter(func(n: Dictionary) -> bool: return n.t < song.flip_at).size() + claps.size())
	if song.has("pages"):
		var K: Dictionary = StoryManager.json("res://data/pages.json")
		for g in song.pages:
			pages.append({"k": g[0], "a": g[1], "b": g[2], "name": K[g[0]].name, "line": K[g[0]].line, "n": notes.filter(func(n: Dictionary) -> bool: return n.t >= g[1] and n.t < g[2]).size(), "hit": 0, "st": 0, "at": 0.0})
			tex[g[0]] = UI.tex("ui/page_" + g[0])
	if song.has("mode"):
		fin = Modes.new()
		fin.v = self
		fin.mode = song.mode
		add_child(fin)
		if not claps.is_empty(): tex.clap = UI.tex("ui/clap")
		fin.setup()
	total = (fin.points() if fin else 0.0) + notes.size() + claps.size() + pages.size() * 3.0 + rolls.size() * 4.0
	for h in holds:
		total += h.ticks.size() * 0.35 + (3.0 if h.duo else 0.0)
	for n in ["note_star", "note_heart", "ico_star", "ring_pink", "ring_white", "ring_blue", "burst", "ico_heart", "ico_note"]:
		tex[n] = UI.tex("ui/" + n)
	if not rolls.is_empty():
		tex.taiko = UI.tex("ui/taiko")
		FW = StoryManager.json("res://data/fireworks.json")
	if not claps.is_empty() and not tex.has("clap"): tex.clap = UI.tex("ui/clap")
	tex.card = UI.tex("cards/" + str(info.get("card", "card_kanade_01")))
	tex.back = UI.tex("cards/back")
	tex.mate = UI.tex("cards/" + str(info.get("mate", "card_rion_01")))
	_build()
	Au.stop(0.5)
	Au.preload_music(args.song)
	if not StoryManager.tutorial_done or _tip_key() != "" and not StoryManager.flags.has(_tip_key()) or args.mode == "story" and args.song == "song_01":
		_show_tips()
	else:
		_count()

func _tip_key() -> String:
	if fin: return fin.mode + "_tip"
	return "drum_tip" if not rolls.is_empty() else "duo_tip" if has_duo else ("book_tip" if not pages.is_empty() else ("clap_tip" if dark else ("drum_tip" if not rolls.is_empty() else "")))

func path_x(p: Array, t: float) -> float:
	for i in range(1, p.size()):
		if t <= p[i][0]:
			var k: float = clampf((t - p[i - 1][0]) / (p[i][0] - p[i - 1][0]), 0.0, 1.0)
			return lerpf(p[i - 1][1], p[i][1], k * k * (3.0 - 2.0 * k))
	return p[-1][1]

func _build() -> void:
	add_child(UI.full(UI.pic("bg/" + args.stage, true)))
	if fin: fin.build_back()
	beams = UI.full(Control.new())
	beams.mouse_filter = MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beams.material = add
	beams.draw.connect(_draw_beams)
	add_child(beams)
	if not pages.is_empty() or not rolls.is_empty() or fin:
		sky = UI.full(Control.new())
		sky.mouse_filter = MOUSE_FILTER_IGNORE
		sky.draw.connect(_draw_fireworks if pages.is_empty() else _draw_sky)
		if fin: sky.draw.connect(func() -> void: fin.draw_sky(sky))
		add_child(sky)
	for c in info.get("cast", [["kanade", 0]]):
		var k := Dancer.new()
		k.setup(Dancer.SETS[c[0]], c[0] if info.get("film", false) else "")
		k.shift = roundf((song.flip_at - song.get("phase", 0.0)) * song.get("bpm", 120.0) / 60.0)
		add_child(k)
		k.use_video(str(info.id), c[0])
		if c.size() > 2 and c[2] > 0.0: k.modulate.a = 0.0
		var lead: bool = c[0] in ["kanade", "kself"]
		cast.append({"n": k, "x": float(c[1]), "main": lead, "id": c[0], "in": float(c[2]) if c.size() > 2 else -99.0, "z": float(c[3]) if c.size() > 3 else 1.0, "dy": float(c[4]) if c.size() > 4 else 0.0})
		if lead:
			idol = k
	move_child(idol, -1)
	if dark:
		night = ColorRect.new()
		night.mouse_filter = MOUSE_FILTER_IGNORE
		var nm := ShaderMaterial.new()
		nm.shader = Shader.new()
		nm.shader.code = NIGHT
		night.material = nm
		add_child(UI.full(night))
		night_a = 0.95
	track = UI.full(Control.new())
	track.mouse_filter = MOUSE_FILTER_IGNORE
	track.draw.connect(_draw_track)
	add_child(track)
	top = UI.full(Control.new())
	top.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(top)
	top.offset_left = UI.inset(self)
	top.offset_right = -top.offset_left
	var g := UI.pic("ui/gauge")
	g.stretch_mode = TextureRect.STRETCH_SCALE
	top.add_child(UI.at(g, 18, 10, 380, 85))
	gfill = Panel.new()
	gfill.mouse_filter = MOUSE_FILTER_IGNORE
	gfill.add_theme_stylebox_override("panel", UI.box(Color("ff6fae"), 12))
	top.add_child(UI.at(gfill, 112, 41, 60, 24))
	top.add_child(UI.at(UI.label("收視率", 27, Color.WHITE, 11, Color("7a4bd0")), 108, 98, 100, 50))
	rate = UI.label("30%", 48, Color.WHITE, 16, Color("e8408c"))
	top.add_child(UI.at(rate, 204, 92, 150, 60))
	combo_l = UI.label("", 40, Color.WHITE, 14, Color("7a4bd0"))
	combo_l.set_anchors_preset(PRESET_CENTER_TOP)
	combo_l.offset_left = -500; combo_l.offset_right = -190; combo_l.offset_top = 196; combo_l.offset_bottom = 280
	top.add_child(combo_l)
	if not pages.is_empty():          # 畫冊放在左邊，連擊數移到畫冊下面
		book = Control.new()
		book.mouse_filter = MOUSE_FILTER_IGNORE
		book.draw.connect(_draw_book)
		top.add_child(UI.at(book, 20, 158, 250, 200))
		combo_l.set_anchors_preset(PRESET_TOP_LEFT)
		UI.at(combo_l, 20, 360, 250, 52)
		combo_l.add_theme_font_size_override("font_size", 34)
	if fin: fin.build_hud()
	if dark:
		power_l = UI.label("電力 12%", 32, Color.WHITE, 12, Color("2f62b8"))
		top.add_child(UI.at(power_l, 104, 152, 230, 48))
	var pb := UI.button("暫停", _pause, Color("9a8fd8"), 24)
	pb.set_anchors_preset(PRESET_TOP_RIGHT)
	pb.offset_left = -128; pb.offset_right = -20; pb.offset_top = 18; pb.offset_bottom = 78
	top.add_child(pb)
	pet = UI.pic("chars/pipo_idle")
	pet.set_anchors_preset(PRESET_BOTTOM_LEFT)
	pet.offset_left = 16; pet.offset_right = 176; pet.offset_top = -190; pet.offset_bottom = -20
	top.add_child(pet)
	bubble = PanelContainer.new()
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	bubble.add_theme_stylebox_override("panel", UI.box(Color(0.055, 0.05, 0.16, 0.92), 8, 3, UI.RED, 6) if UI.WALL else UI.box(Color(1, 1, 1, 0.95), 22, 4, UI.PINK, 6))
	bubble_l = UI.label("", 25)
	bubble_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_l.custom_minimum_size = Vector2(250, 0)
	bubble.add_child(bubble_l)
	bubble.set_anchors_preset(PRESET_BOTTOM_LEFT)
	bubble.grow_vertical = GROW_DIRECTION_BEGIN
	bubble.offset_left = 18; bubble.offset_right = 312; bubble.offset_top = -210; bubble.offset_bottom = -196
	bubble.modulate.a = 0.0
	top.add_child(bubble)
	flip_btn = Button.new()
	flip_btn.focus_mode = FOCUS_NONE
	flip_btn.icon = UI.tex("ui/note_flip")
	flip_btn.expand_icon = true
	for k in ["normal", "hover", "pressed", "disabled"]:
		flip_btn.add_theme_stylebox_override(k, UI.box(Color(1, 1, 1, 0.82), 75, 6, UI.PINK, 8))
	flip_btn.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	flip_btn.offset_left = -172; flip_btn.offset_right = -22; flip_btn.offset_top = -176; flip_btn.offset_bottom = -26
	flip_btn.pressed.connect(flip)
	top.add_child(flip_btn)
	_build_cue()
	var fl := UI.label("翻面", 26, Color.WHITE, 10, Color("d0307a"))
	fl.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	fl.offset_top = -40; fl.offset_bottom = -4
	flip_btn.add_child(fl)

## 翻面提示放在畫面右上方，手指再怎麼擋都看得到
func _build_cue() -> void:
	strip = Panel.new()          # 手指滑動區：在卡片下面，手不會蓋住軌道
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.26), 40, 3, Color(1, 1, 1, 0.6)))
	strip.set_anchors_preset(PRESET_CENTER_BOTTOM)
	strip.offset_left = -330; strip.offset_right = 330; strip.offset_top = -96; strip.offset_bottom = -14
	top.add_child(strip)
	strip_l = UI.label("←　手指在這裡滑　→", 27, Color.WHITE, 9, Color("7a4bd0"))
	strip.add_child(UI.full(strip_l))
	cue = Control.new()
	cue.mouse_filter = MOUSE_FILTER_IGNORE
	cue.set_anchors_preset(PRESET_CENTER_TOP)
	cue.offset_left = 210; cue.offset_right = 490; cue.offset_top = 92; cue.offset_bottom = 380
	cue.modulate.a = 0.0
	top.add_child(cue)
	var glow := UI.pic("ui/burst")
	cue.add_child(UI.at(glow, -10, -26, 300, 300))
	cue_card = UI.pic("cards/card_kanade_01")
	cue.add_child(UI.at(cue_card, 62, 14, 156, 208))
	cue.add_child(UI.at(UI.label("快速點兩下！", 40, Color.WHITE, 16, Color("ff3d8f")), -40, 218, 360, 64))
	big = UI.pic("cards/card_kanade_01")
	big.set_anchors_preset(PRESET_CENTER_TOP)
	big.offset_left = -126; big.offset_right = 126; big.offset_top = 22; big.offset_bottom = 358
	big.pivot_offset = Vector2(126, 168)
	big.visible = false
	top.add_child(big)

# ---------- 開始前 ----------
func _show_tips() -> void:
	tips = ColorRect.new()
	tips.color = Color(0.17, 0.07, 0.33, 0.66)
	add_child(UI.full(tips))
	var b := Control.new()
	b.set_anchors_preset(PRESET_CENTER)
	tips.add_child(b)
	var key := _tip_key()
	var T: Array = TIPSET[key][1] if key != "" else TIPS
	if key != "": StoryManager.flags[key] = true
	b.add_child(UI.at(UI.label(TIPSET[key][0] if key != "" else "怎麼玩？", 46, Color.WHITE, 16, Color("7a4bd0")), -300, -300, 600, 70))
	for i in 3:
		var p := UI.panel()
		b.add_child(UI.at(p, -560 + i * 380, -212, 360, 370))
		if key == "duo_tip" and i < 2:
			for j in 2:
				var cp := UI.pic("cards/card_kanade_01" if j == 0 else "cards/card_rion_01")
				p.add_child(UI.at(cp, (62 if j == 0 else 200) + (26 if j == 0 else -26) * i, 34, 98, 131))
				if i == 1:
					cp.create_tween().set_loops().tween_method(func(v: float) -> void: cp.position.x = (52.0 if j == 0 else 210.0) + (1 if j == 0 else -1) * 78.0 * smoothstep(0.2, 0.7, v), 0.0, 1.0, 1.3)
		else:
			p.add_child(UI.at(UI.pic(T[i][0] if "/" in T[i][0] else "ui/" + T[i][0]), 105, 28, 150, 140))
		p.add_child(UI.at(UI.label(T[i][1], 36, UI.PINK), 10, 180, 340, 50))
		p.add_child(UI.at(UI.label(T[i][2], 25), 10, 234, 340, 110))
		UI.pop(p, 0.3 + i * 0.12)
	b.add_child(UI.at(UI.button("開始直播！", func() -> void:
		if tips:
			tips.queue_free()
			tips = null
			_count(), UI.PINK, 38), -170, 192, 340, 96))

func _count() -> void:
	if state == "count":
		return
	state = "count"
	var w := 0.0
	while not Au.is_ready(args.song):
		w += get_process_delta_time()
		if w > 0.4:
			say("音樂準備中……", 9.0)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	bubble_until = -1.0
	for i in [3, 2, 1]:
		var l := UI.label(str(i), 170, Color.WHITE, 40, UI.PINK)
		l.set_anchors_preset(PRESET_CENTER)
		l.offset_left = -200; l.offset_right = 200; l.offset_top = -170; l.offset_bottom = 90
		add_child(l)
		UI.pop(l, 0.25)
		Au.sfx("count")
		await get_tree().create_timer(0.62).timeout
		if not is_inside_tree():
			return
		l.queue_free()
	Au.sfx("count_go")
	state = "play"
	now = -0.6
	Au.play(args.song, 1.0, 0.0)

# ---------- 時間 ----------
func _process(d: float) -> void:
	clock += d
	if state == "play":
		var a := Au.pos()
		if a >= 0.0:
			a += StoryManager.offset_ms / 1000.0
			now += d
			var e := a - now
			now = a if absf(e) > 0.12 else now + e * 0.12   # 平滑跟上音樂
		elif now < -0.05:
			now += d
		_judge()
		_talk()
		if now > song.length - 0.4:
			_finish()
	var before := card
	card = lerpf(card, target, 1.0 - exp(-d * 26.0))
	_mate(d)
	if not pages.is_empty(): _book(d)
	if dark: _night(d)
	if not rolls.is_empty(): _fireworks(d)
	if fin: fin.step(d)
	card_v = lerpf(card_v, (card - before) / maxf(d, 0.001), 1.0 - exp(-d * 14.0))
	sway = lerpf(sway, card - 1.0, 1.0 - exp(-d * 5.0))
	_idol(d)
	shown = lerpf(shown, rating(), 1.0 - exp(-d * 5.0))
	rate.text = "%d%%" % int(round(shown))
	gfill.size.x = 22.0 + 247.0 * clampf(shown / 100.0, 0.0, 1.0)
	var full := gauge >= 1.0 and not flipping() and _roll().is_empty()
	flip_btn.pivot_offset = flip_btn.size / 2
	flip_btn.scale = Vector2.ONE * (1.0 + (0.09 * sin(clock * 9.0) if full else 0.0))
	flip_btn.modulate = Color.WHITE if full else Color(0.86, 0.84, 0.94, 0.6)
	# 提示：卡片自己翻給你看，上面有兩個點點示範「點兩下」
	cue.modulate.a = move_toward(cue.modulate.a, 1.0 if full and state == "play" else 0.0, d * 5.0)
	cue_card.pivot_offset = cue_card.size / 2
	var q := fposmod(clock, 1.5)
	cue_card.scale = Vector2(cos(clampf((q - 0.62) / 0.55, 0.0, 1.0) * TAU), 1.0) * (1.0 - 0.09 * (exp(-pow((q - 0.12) / 0.05, 2.0)) + exp(-pow((q - 0.38) / 0.05, 2.0))))
	cue_card.texture = tex.back if cue_card.scale.x < 0.0 else tex.card
	big.visible = spin >= 0.0
	if big.visible:
		var u := clampf(spin / 0.9, 0.0, 1.0)
		big.scale = Vector2(cos(u * TAU * 1.5), 1.0) * lerpf(0.75, 1.1, u)
		big.texture = tex.back if big.scale.x < 0.0 else tex.card
		big.modulate.a = 1.0 - smoothstep(0.65, 1.0, u)
	strip.modulate.a = move_toward(strip.modulate.a, 1.0 if now < 14.0 else 0.35, d)
	pet.position.y = size.y - 190 + sin(clock * 3.0) * 7.0
	bubble.modulate.a = move_toward(bubble.modulate.a, 1.0 if clock < bubble_until else 0.0, d * 6.0)
	for i in range(fx.size() - 1, -1, -1):
		fx[i].t += d
		if fx[i].t > fx[i].d:
			fx.remove_at(i)
	beams.queue_redraw()
	track.queue_redraw()

## 停電時翻面能量先留著，等副歌電力恢復再用（才不會跟拍手的點擊搞混）
func _cap() -> float:
	return 0.97 if (not claps.is_empty() and now < song.flip_at - 3.0 or fin and fin.mode == "miracle") else 1.0

func beat() -> float:
	if not song.has("beats"):
		return (now - song.phase) / P
	var B: Array = song.beats          # 速度會浮動的歌：照實際的拍子
	var i := clampi(B.bsearch(now) - 1, 0, B.size() - 2)
	return i + (now - B[i]) / (B[i + 1] - B[i])

func beat_time(b: int) -> float:
	if not song.has("beats"):
		return song.phase + b * P
	return song.beats[clampi(b, 0, song.beats.size() - 1)]

func flipping() -> bool:
	return now >= flipped and (now - flipped < FLIP_SEC or fin != null and fin.awake())

func rating() -> float:
	return 30.0 + 70.0 * clampf(0.94 * earned / total + (0.06 if flip_used else 0.0), 0.0, 1.0)

# ---------- 判定 ----------
func _judge() -> void:
	for n in notes:
		if n.st != 0:
			continue
		var dt: float = now - n.t
		if dt < -0.05:
			break
		var off := absf(card - n.l)
		if off < (0.8 if fin and fin.awake() else 0.52):        # 覺醒後的光翼會幫忙接
			n.st = 1
			_hit("perfect" if dt < 0.03 and off < 0.4 else ("great" if dt < 0.1 else "good"), n.l)
		elif dt > 0.17:
			n.st = 2
			_miss(n.l)
	for r in rolls:
		if r.st == 0 and now > r.b + 0.12:
			r.st = 2
			if r.hit > 0 and not fin:
				_launch("ring", 0.62)
				say("差一點點！下一發再敲快一點！", 2.4)
	for c in claps:
		if c.st == 0 and now - c.t > 0.27:
			c.st = 2
			_miss(1.0)
	for h in holds:
		h.on = false
		if now < h.p[0][0] - 0.05 or now > h.p[-1][0] + 0.2:
			continue
		h.on = _near(h)
		if h.duo and not h.done and now >= h.p[-1][0]:
			h.done = true
			_resonate(h)
		for k in h.ticks:
			if k.st == 0 and now >= k.t:
				if _near(h):
					k.st = 1
					earned += 0.35
					gauge = minf(_cap(), gauge + 0.015)
					combo += 1
					best_combo = maxi(best_combo, combo)
					Au.sfx("tick", 0.6)
					_spark(card, 3)
				elif now - k.t > 0.14:
					k.st = 2
	if now >= song.flip_at - 3.0 and not flip_used and not (fin and fin.mode == "miracle"):
		gauge = 1.0      # 副歌前一定集滿，每個人都能翻面

## 太鼓連打：大太鼓在場的時候，點哪裡都算敲一下
func _roll() -> Dictionary:
	for r in rolls:
		if now > r.a - 0.18 and now < r.b + 0.12:
			return r
	return {}

func _drum() -> bool:
	var r := _roll()
	if r.is_empty():
		return false
	clap_at = clock
	drum_at = clock
	drum_n += 1
	if song.has("roll_skin"):
		Au.sfx("hit%d" % (drum_n % 6), 0.85, 1.0 + 0.02 * (drum_n % 8))
		if fin.mode == "relay": fin.send()
	else:
		Au.sfx("ka" if drum_n % 3 == 0 else "don", 0.95, 1.0 if drum_n % 3 == 1 else 1.08)
	Input.vibrate_handheld(18)
	if r.st == 0:
		r.hit += 1
		earned += 4.0 / r.n
		combo += 1
		best_combo = maxi(best_combo, combo)
		_spark(randf_range(0.2, 1.8), 3)
		if r.hit >= r.n:
			r.st = 1
			fw_ok += 1
			gauge = minf(_cap(), gauge + 0.15)
			hop = 0.0
			if fin:
				fin.roll_done()
				return true
			var kind: String = StoryManager.flags.get("fw", "star")
			_launch(kind, 1.0)
			if r == rolls[-1]:
				_launch("heart", 0.9, 0.35)
				_launch(kind, 1.0, 0.7)
	return true

func _launch(kind: String, z: float, wait := 0.0) -> void:
	fw_i += 1
	var s := -1.0 if fw_i % 2 else 1.0
	var C: Array = [[Color("ffd75e"), Color("ff6f9f")], [Color("7fe3ff"), Color("ffffff")], [Color("ff9a3d"), Color("ffe58a")], [Color("c79bff"), Color("7ff0c8")]][fw_i % 4]
	if kind == "fish": C = [[Color("ff7a3d"), Color("ffd75e")], [Color("ff5f7f"), Color("fff0b0")]][fw_i % 2]
	fws.append({"k": kind, "t": -wait, "x": size.x / 2 + s * minf(size.x * 0.345, 560.0) + randf_range(-16, 16), "y": randf_range(212, 240), "z": z * 176.0, "c": C, "boom": false, "flip": s})

func _fireworks(d: float) -> void:
	for e in fws:
		if e.t < 0.0 and e.t + d >= 0.0: Au.sfx("fw_up", 0.6)
		elif e.t == 0.0: Au.sfx("fw_up", 0.6)
		e.t += d
		if not e.boom and e.t >= 0.62:
			e.boom = true
			Au.sfx("fw_boom", 0.75)
	fws = fws.filter(func(e: Dictionary) -> bool: return e.t < 3.0)
	sky.queue_redraw()

func _draw_fireworks() -> void:
	var veil := 0.0                          # 煙火升空時夜空先暗下來，光點才亮得起來
	for e in fws:
		if e.t > 0.2: veil = maxf(veil, clampf((e.t - 0.2) * 3.0, 0.0, 1.0) * clampf((2.9 - e.t) * 1.6, 0.0, 1.0))
	if veil > 0.0: sky.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.10, 0.62 * veil))
	for e in fws:
		if e.t < 0.0:
			continue
		if e.t < 0.62:                       # 咻——拖著尾巴往上衝
			for i in 9:
				var k: float = maxf(0.0, e.t / 0.62 - i * 0.045)
				var p := Vector2(e.x + sin(k * 9.0) * 5.0, lerpf(size.y * 0.72, e.y, 1.0 - pow(1.0 - k, 2.0)))
				sky.draw_circle(p, 6.0 - i * 0.55, Color(1.0, 0.92, 0.6, 1.0 - i * 0.1))
			continue
		var t: float = e.t - 0.62
		var R: float = e.z * (1.0 - exp(-t * 6.0)) * (1.0 + 0.05 * t)
		var a := clampf((2.3 - t) / 1.1, 0.0, 1.0)
		sky.draw_circle(Vector2(e.x, e.y), R * 1.25, Color(e.c[0], 0.11 * a * (1.0 + 3.0 * exp(-t * 7.0))))
		var P: Array = FW[e.k]
		for i in P.size():
			var q := Vector2(P[i][0] * e.flip if e.k == "fish" else P[i][0], P[i][1])
			var p := Vector2(e.x, e.y) + q * R + Vector2(0, 16.0 * t * t)
			var c: Color = e.c[0].lerp(e.c[1], clampf(1.3 - q.length() * 1.2, 0.0, 1.0))
			var tw := 0.72 + 0.28 * sin(t * 15.0 + i * 1.9)
			sky.draw_line(p, p - q * 34.0 * exp(-t * 1.6), Color(c, a * 0.55), 3.4)
			sky.draw_circle(p, 9.0, Color(c, a * 0.20 * tw))
			sky.draw_circle(p, 5.2 * (0.75 + 0.35 * tw), Color(c.lightened(0.35), a * minf(1.0, tw + 0.1)))

## 拍手：小手到圈圈時點任何地方都算
func clap() -> bool:
	if state != "play":
		return false
	if _drum():
		return true
	for c in claps:
		var dt: float = absf(now - c.t)
		if c.st == 0 and dt < 0.27:
			c.st = 1
			clap_ok += 1
			pre_ok += 1
			clap_at = clock
			if fin:                                  # 跳過作業本
				hop = 0.0
				Au.sfx("pop", 0.9, 1.15)
			else:
				Au.sfx("clap", 0.9)
				Au.sfx("claps", 0.35)
			Input.vibrate_handheld(30)
			_hit("perfect" if dt < 0.13 else "great", 1.0, true)
			fx.append({"k": "clap", "t": 0.0, "d": 0.55})
			_spark(0.0, 5)
			_spark(2.0, 5)
			return true
	return false

## 星空畫冊：每一段畫一頁
func _book(d: float) -> void:
	if state in ["play", "end"]:
		for i in pages.size():
			var g: Dictionary = pages[i]
			if now >= g.a and now < g.b and page_i != i and g.st == 0:
				page_i = i
				ink = 0.0
				if i > 0: Au.sfx("page", 0.45)
			if g.st == 0 and i == page_i:
				if g.hit >= g.n and g.n > 0 or now >= g.b:
					var ok: bool = g.hit >= g.n * 0.75
					g.st = 1 if ok else 2
					g.at = clock
					if ok:
						page_ok += 1
						earned += 3.0
						gauge = minf(_cap(), gauge + 0.2)
						hop = 0.0
						Au.sfx("page_done", 0.8)
						fx.append({"k": "leap", "p": g.k, "t": 0.0, "d": 1.7})
						say("畫好了！是「%s」！" % g.name, 2.6)
					else:
						say("差一點點就畫好了！下一頁再一起畫！", 2.8)
	if page_i >= 0:
		var g: Dictionary = pages[page_i]
		ink = move_toward(ink, 1.0 if g.st == 1 else float(g.hit) / maxf(1.0, g.n), d * (2.2 if g.st == 1 else 0.6))
	book.queue_redraw()
	sky.queue_redraw()

func _draw_book() -> void:
	var c := book
	var W := c.size.x
	var H := c.size.y
	c.draw_style_box(UI.box(Color("fff3d6"), 20, 0, Color.WHITE, 8), Rect2(-6, -6, W + 12, H + 12))
	c.draw_style_box(UI.box(Color("1d1c52"), 15, 3, Color("e8b04a")), Rect2(0, 0, W, H))
	for i in 16:
		var q := Vector2(fposmod(i * 83.7, W - 24) + 12, fposmod(i * 47.3, H - 60) + 14)
		c.draw_circle(q, 1.6, Color(1, 1, 1, 0.35 + 0.35 * sin(clock * 2.0 + i)))
	if page_i < 0:
		return
	var g: Dictionary = pages[page_i]
	var font := get_theme_default_font()
	var z := H - 46.0
	var mid := Vector2(W / 2, z / 2 + 8)
	var full := clampf((clock - g.at) * 3.0, 0.0, 1.0) if g.st == 1 else 0.0
	var L: Array = g.line
	var pts := PackedVector2Array()
	for q in L:
		pts.append(mid + Vector2(q[0], q[1]) * z)
	c.draw_polyline(pts, Color(1, 1, 1, 0.16), 3.0, true)
	if full > 0.0:
		var r := z * (1.0 + 0.12 * sin(full * PI))
		c.draw_texture_rect(tex[g.k], Rect2(mid - Vector2(r, r) / 2, Vector2(r, r)), false, Color(1, 1, 1, full))
	var n := int(ink * (L.size() - 1))
	if n >= 1 and full < 1.0:
		c.draw_polyline(pts.slice(0, n + 1), Color(1.0, 0.75, 0.4, 0.45), 9.0, true)
		c.draw_polyline(pts.slice(0, n + 1), Color("fff2b8"), 4.0, true)
	if g.st == 0:
		for i in g.hit:                      # 接到的每一顆星星都留在輪廓上
			var q: Vector2 = pts[mini(int(float(i) / g.n * (L.size() - 1)), n)]
			c.draw_circle(q, 3.6, Color.WHITE)
		var tip: Vector2 = pts[n]
		var s := 15.0 + 3.0 * sin(clock * 9.0)
		c.draw_texture_rect(tex.ico_star, Rect2(tip - Vector2(s, s), Vector2(s, s) * 2), false)
	c.draw_string(font, Vector2(0, H - 13), g.name if g.st == 1 else "第 %d 頁　？？？" % (page_i + 1), HORIZONTAL_ALIGNMENT_CENTER, W, 23, Color("ffe9a8"))

## 副歌時，選到的那一頁會跑上舞台上空
func _draw_sky() -> void:
	var a := clampf((now - song.flip_at + 0.2) * 1.2, 0.0, 1.0) * clampf((song.length - now) * 1.0, 0.0, 1.0)
	if a <= 0.0:
		return
	if StoryManager.flags.get("page", "deer") == "band":
		var who := ["squirrel", "bird", "rabbit", "owl"]
		for i in 6:
			var s := -1.0 if i % 2 else 1.0
			var x := size.x / 2 + s * (190.0 + (i >> 1) * minf(210.0, (size.x / 2 - 260.0) / 2.0))
			var y := 150.0 + (i >> 1) * 40.0 - absf(sin((beat() + i * 0.5) * PI)) * 34.0
			sky.draw_set_transform(Vector2(x, y), sin(beat() * PI + i) * 0.14, Vector2(s, 1.0))
			sky.draw_texture_rect(tex[who[i % 4]], Rect2(-84, -84, 168, 168), false, Color(1, 1, 1, a))
			sky.draw_set_transform(Vector2.ZERO)
			var k := fposmod(beat() * 0.5 + i * 0.37, 1.0)
			sky.draw_texture_rect(tex.ico_note, Rect2(x + s * 50.0 - 15 + sin(k * 9.0) * 10.0, y - 40.0 - k * 60.0, 30, 30), false, Color(1, 1, 1, a * (1.0 - k)))
		return
	for i in 6:                              # 小鹿群由右往左，一跳一跳地飛
		var W := size.x + 600.0
		var x := size.x + 160.0 - fposmod((now - song.flip_at) * 190.0 + i * W / 6.0 - 120.0, W)
		var ph := beat() * PI * 0.5 + i * 1.1
		var y: float = 165.0 + [0.0, 95.0, 40.0][i % 3] - absf(sin(ph)) * 62.0
		var z: float = [196.0, 168.0, 182.0][i % 3]
		for j in 6:
			var tx := x + z * 0.4 + j * 28.0
			var ty := y + 26.0 + sin(clock * 5.0 + j * 1.3 + i) * 12.0
			var r := 15.0 - j * 1.8
			sky.draw_texture_rect(tex.ico_star, Rect2(tx - r, ty - r, r * 2, r * 2), false, Color(1, 1, 1, a * (0.9 - j * 0.13)))
		sky.draw_set_transform(Vector2(x, y), cos(ph) * signf(sin(ph)) * 0.2)
		sky.draw_texture_rect(tex.deer, Rect2(-z / 2, -z / 2, z, z), false, Color(1, 1, 1, a))
		sky.draw_set_transform(Vector2.ZERO)
	sky.draw_set_transform(Vector2.ZERO)

## 停電：只有卡片和夥伴身上的微光；接到越多，舞台越亮
func _night(d: float) -> void:
	var f := float(pre_ok) / pre_n
	if lit < 0.0 and now >= song.flip_at - 0.88 and state == "play":
		lit = song.flip_at
		Au.sfx("power_on", 0.8)
	var on: bool = lit > 0.0 and now >= lit
	if on and not said.has("lit"):
		said["lit"] = true
		if not flipping(): fx.append({"k": "flash", "t": 0.0, "d": 0.7, "a": 0.3})
		fx.append({"k": "lit", "t": 0.0, "d": 1.8})
		for i in 3: _spark(i, 14)
		hop = 0.0
	power = 100.0 if on else move_toward(power, 12.0 + 84.0 * f, d * 30.0)
	power_l.text = "電力 %d%%" % int(power)
	power_l.add_theme_color_override("font_outline_color", Color("2f62b8").lerp(Color("e08a1c"), clampf(power / 100.0, 0.0, 1.0)))
	night_a = move_toward(night_a, 0.0 if on else lerpf(0.95, 0.5, clampf((power - 12.0) / 84.0, 0.0, 1.0)), d * (1.6 if on else 0.4))
	var m: ShaderMaterial = night.material
	m.set_shader_parameter("dark", night_a)
	m.set_shader_parameter("res", size)
	var p := pt(card, 0.0)
	m.set_shader_parameter("l0", Vector4(p.x, p.y, 230.0 + 14.0 * sin(clock * 3.0), 0.8))
	for c in cast:
		var at: Vector2 = c.n.position + Vector2(0, -230)
		var k: float = c.n.modulate.a
		var r := 175.0 + 12.0 * sin(clock * 2.3 + c.x)
		m.set_shader_parameter({"kanade": "l1", "nagi": "l2", "mieru": "l3"}.get(c.id, "l1"), Vector4(at.x, at.y, r, 0.85 * k))

func _near(h: Dictionary) -> bool:
	var x := path_x(h.p, now)
	if not h.duo:
		return absf(card - x) < 0.62
	return absf(card - x) < 0.62 and absf(mate - 2.0 + x) < 0.7 or absf(mate - x) < 0.7 and absf(card - 2.0 + x) < 0.62

## 里歐的卡片：只有共鳴時出現。一根手指時左右對稱跟著動，兩根手指時各控制一張
func _mate(d: float) -> void:
	duo = {}
	for h in holds:
		if h.duo and now > h.p[0][0] - 2.0 and now < h.p[-1][0] + 0.75:
			duo = h
	var want := 2.0 - target
	if not duo.is_empty() and fingers.size() >= 2:
		var xs: Array = fingers.values()
		xs.sort()
		target = _lane(xs[0])
		want = _lane(xs[-1])
	if mate_a <= 0.0:
		mate = want
	mate = lerpf(mate, want, 1.0 - exp(-d * 26.0))
	mate_a = move_toward(mate_a, 0.0 if duo.is_empty() else 1.0, d * 3.5)

func _resonate(h: Dictionary) -> void:
	var n := 0
	for k in h.ticks:
		n += 1 if k.st == 1 else 0
	if n * 2 < h.ticks.size() or absf(card - 1.0) > 0.55 or absf(mate - 1.0) > 0.6:
		say("嗶啵：差一點點！下次把兩張卡片一起滑到中間！", 3.0)
		return
	reso += 1
	earned += 3.0
	gauge = minf(_cap(), gauge + 0.25)
	combo += 5
	best_combo = maxi(best_combo, combo)
	_combo()
	hop = 0.0
	Au.sfx("resonance")
	Input.vibrate_handheld(90)
	fx.append({"k": "reso", "t": 0.0, "d": 1.5})
	fx.append({"k": "flash", "t": 0.0, "d": 0.3})
	_spark(1.0, 40)
	if not rolls.is_empty() and not fin:     # 第 7 集：共鳴會把煙火一起引爆
		_launch(StoryManager.flags.get("fw", "star"), 1.0)
		_launch(StoryManager.flags.get("fw", "star"), 1.0, 0.12)
	var RS: Array = info.get("reso_say", [])
	if not RS.is_empty():
		say(RS[(reso - 1) % RS.size()], 3.2)
		return
	say(["小奏＆里歐：我們的節拍，合而為一——！", "里歐：接住妳了。", "小奏：這就是我們「{team}」的默契！", "嗶啵：共鳴成功！收視率又往上衝啦！"][(reso - 1) % 4], 3.2)

func _hit(w: String, l: float, silent := false) -> void:
	cnt[w] += 1
	if not silent and now < song.flip_at + 0.12:
		pre_ok += 1
	if page_i >= 0 and pages[page_i].st == 0:
		pages[page_i].hit += 1
	if fin and not silent: fin.hit()
	earned += {"perfect": 1.0, "great": 0.9, "good": 0.75}[w]
	combo += 1
	best_combo = maxi(best_combo, combo)
	var was := gauge
	gauge = minf(_cap(), gauge + 0.035)
	if was < 1.0 and gauge >= 1.0:
		Au.sfx("ready")
	if not silent: Au.sfx("hit%d" % (int(l) * 2 + (combo % 2)), 0.8 if flipping() else 0.6)
	fx.append({"k": "ring", "l": l, "t": 0.0, "d": 0.45})
	fx.append({"k": "word", "w": w, "l": l, "t": 0.0, "d": 0.6})
	_spark(l, 8 if flipping() else 5)
	if combo % 10 == 0:
		hop = 0.0
	_combo()

func _miss(l: float) -> void:
	cnt.miss += 1
	if combo >= 5:
		Au.sfx("miss", 0.6)
	combo = 0
	fx.append({"k": "word", "w": "miss", "l": l, "t": 0.0, "d": 0.6})
	_combo()

func _combo() -> void:
	combo_l.text = "%d 連擊" % combo if combo >= 4 else ""
	combo_l.pivot_offset = combo_l.size / 2
	create_tween().tween_property(combo_l, "scale", Vector2.ONE, 0.16).from(Vector2(1.22, 1.22))

func _spark(l: float, n: int) -> void:
	for i in n:
		fx.append({"k": "bit", "l": l, "a": randf() * TAU, "v": randf_range(90, 260), "z": randf_range(14, 34), "c": i % 3, "t": 0.0, "d": randf_range(0.4, 0.75)})

func flip() -> void:
	if state != "play" or gauge < 1.0 or flipping() or now < 3.0 or fin and fin.mode == "miracle":
		return
	flipped = now
	flip_used = true
	gauge = 0.0
	spin = 0.0
	hop = 0.0
	Au.sfx("flip")
	Input.vibrate_handheld(60)
	_spark(card, 26)
	if not dark or now > song.flip_at + 1.2:        # 剛從全黑亮起來時不再疊一次白光
		fx.append({"k": "flash", "t": 0.0, "d": 0.4})
	said["flip_ask"] = true
	say(info.get("flip_say", "小奏：把今晚的星光，全部送給你們——！"), 4.0, "kanade")

# ---------- 操作 ----------
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse and not (fingers.size() >= 2 and not duo.is_empty()):
		_aim(e.position.x)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if clock - clap_at < 0.1 or _tap_soon():   # 手機上「滑鼠」事件比觸控早到，要先看是不是在連打
			last_tap = -9.0      # 這一下是拍手，不算翻面的連點
		elif clock - last_tap < 0.34:
			flip()
			last_tap = -9.0
		else:
			last_tap = clock

## 現在這一下是不是要給連打、拍手用的
func _tap_soon() -> bool:
	return not _roll().is_empty() or claps.any(func(c: Dictionary) -> bool: return c.st == 0 and absf(now - c.t) < 0.27)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		if e is InputEventScreenTouch and not e.pressed:
			fingers.erase(e.index)
		else:
			fingers[e.index] = e.position.x
	var tapped := false
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		tapped = clap()
	if e is InputEventScreenTouch and e.pressed and e.index >= 1 and not has_duo and not tapped and clock - clap_at > 0.1:
		flip()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT, KEY_A: target = maxf(0.0, roundf(target) - 1.0)
			KEY_RIGHT, KEY_D: target = minf(2.0, roundf(target) + 1.0)
			KEY_SPACE, KEY_UP, KEY_W:
				if not clap(): flip()
			KEY_ESCAPE: _pause()

func _aim(x: float) -> void:
	target = _lane(x)

func _lane(x: float) -> float:
	return clampf((x - size.x / 2.0) / lane_w() + 1.0, 0.0, 2.0)

# ---------- 台詞 ----------
func say(t: String, d := 3.6, who := "pipo") -> void:
	bubble_l.text = t.replace("{team}", str(StoryManager.flags.get("team", "星光閃電")))
	bubble.reset_size()
	bubble.offset_top = -196 - bubble.get_combined_minimum_size().y
	bubble_until = clock + d
	if who == "pipo":
		create_tween().tween_property(pet, "scale", Vector2.ONE, 0.25).from(Vector2(1.12, 0.88))

func _talk() -> void:
	var story: bool = args.mode == "story"
	var L: Array = info.get("talk", [])
	if L.is_empty():
		L = [["a", 0.4, "星星掉下來囉！按住小奏的卡片，左右滑到發光的軌道上！", 5.0], ["b", holds[0].p[0][0] - 3.6, "接下來是長長的「舞步長軌」，跟著波浪滑過去！", 4.6], ["c", holds[0].p[-1][0] + 1.4, "小奏：欸？原來跟大家一起打節拍，一點都不會怕耶！", 4.0]]
	var ask: Array = [] if fin and fin.mode == "miracle" else [["flip_ask", song.flip_at - 2.2, "最閃亮的副歌來了！快速點兩下，看右上方的提示！", 6.0]]
	for e in L + ask + [["z", song.end - 1.5, info.get("end_say", "太棒了！最後擺個帥氣的姿勢！"), 5.0 if info.has("end_say") else 3.0]]:
		if not said.has(e[0]) and now >= e[1]:
			said[e[0]] = true
			if story or e[0] == "flip_ask":
				say(e[2], e[3])
	for i in holds.size():
		if holds[i].duo and not said.has("d%d" % i) and now >= holds[i].p[0][0] - 2.3:
			said["d%d" % i] = true
			say("嗶啵：%s！把兩張卡片一起滑到中間！" % info.get("reso", "雙卡共鳴"), 3.4)
	if story and not said.has("60") and rating() >= 60.0:
		said["60"] = true
		if clock > bubble_until - 0.5:
			say("收視率突破 60% 啦！", 2.6)

# ---------- 小奏 ----------
func _idol(d: float) -> void:
	var b := beat() * float(song.get("dance", 1)) if state == "play" and now > 0.0 else clock * 2.0
	var y := 0.0
	if hop >= 0.0:
		hop += d
		y -= sin(clampf(hop / 0.5, 0.0, 1.0) * PI) * (64.0 if fin and fin.mode == "run" else 46.0)
		if hop > 0.5: hop = -1.0
	var sx := 1.0
	if spin >= 0.0:
		spin += d
		sx = cos(clampf(spin / 0.7, 0.0, 1.0) * TAU)
		if spin > 0.9: spin = -1.0
	if state == "end":
		y -= absf(sin(clock * 5.0)) * 16.0
	if flair == "bounce" and flipping():
		y -= absf(sin(b * PI)) * 58.0          # 彩虹彈跳地板
	for c in cast:
		var k: Node2D = c.n
		var out := 1.0                        # 光翼張開時，旁邊的人讓開一點
		if fin: out += 0.42 * fin.wing
		k.tall = (408.0 if c.main else 392.0) * c.z
		k.position = Vector2(size.x / 2 + c.x * out + sway * (70.0 if cast.size() == 1 else 34.0), (432.0 if c.main else 424.0) + c.dy + (size.y - 720.0) * 0.4 + y)
		k.scale = Vector2(sx, 1.0)
		k.rotation = sway * 0.05
		k.busy = flipping()
		k.energy = 0.35 if state in ["tips", "count", "pause"] else (1.35 if flipping() else 1.0)
		k.tint = Color(1.12, 1.1, 1.06) if flipping() else Color.WHITE
		if fin and fin.mode == "run" and now < song.flip_at and state == "play": k.energy = 1.5
		if fin and fin.mode == "relay" and fin.now_i >= 0 and state == "play":   # 輪到誰，誰就最亮
			var mine: bool = fin.rounds[fin.now_i].who == c.id or now > song.sky - 1.0
			k.energy = 1.3 if mine else 0.85
			if not mine and not flipping(): k.tint = Color(0.82, 0.82, 0.95)
		if c.in > 0.0:                         # 中途才登場的夥伴
			if state in ["play", "end"] and now >= c.in and not said.has("in" + c.id):
				said["in" + c.id] = true
				Au.sfx({"nagi": "crystal", "sara": "harp"}.get(c.id, "ready"), 0.55)
				fx.append({"k": "join", "x": k.position.x, "y": k.position.y - 210.0, "t": 0.0, "d": 1.1})
			k.modulate.a = move_toward(k.modulate.a, 1.0 if said.has("in" + c.id) else 0.0, d * 2.5)
			k.position.y -= (1.0 - k.modulate.a) * 90.0
		k.song_t = now if state in ["play", "pause", "end"] else -1.0
		k.dance(b + (0.0 if c.main else 2.0 * signf(c.x)), d)
	if flair == "bubble" and flipping():
		bub_t -= d
		if bub_t < 0.0:
			bub_t = 0.09
			fx.append({"k": "bub", "x": randf(), "z": randf_range(16, 54), "v": randf_range(0.7, 1.3), "c": randf(), "t": 0.0, "d": randf_range(2.2, 3.6)})

func _draw_beams() -> void:
	var W := size.x
	var hot := flipping()
	for i in 6:
		var x := W * (0.08 + i * 0.168)
		var a := sin(clock * (1.1 + i * 0.13) + i * 1.9) * 0.34
		var c: Color = [Color("ff6fae"), Color("7fb8ff"), Color("c08bff"), Color("ffd070"), Color("70e8d0"), Color("ff8fd0")][(i + (int(beat()) if hot else 0)) % 6]
		var k := (1.0 - night_a) * (0.30 if hot else 0.15) * (0.7 + 0.3 * exp(-fposmod(beat(), 1.0) * 3.0))
		var e := Vector2(x, -20) + Vector2(sin(a), cos(a)) * 620.0
		var n := Vector2(cos(a), -sin(a)) * 92.0
		beams.draw_polygon(PackedVector2Array([Vector2(x - 8, -20), Vector2(x + 8, -20), e + n, e - n]), PackedColorArray([Color(c, k), Color(c, k), Color(c, 0), Color(c, 0)]))

# ---------- 軌道 ----------
func lane_w() -> float:
	return 176.0

func jy() -> float:
	return size.y - 214.0      # 判定圈往上移，下面留給手指

func hy() -> float:
	return size.y * 0.35

## 深度 z（1＝剛出現，0＝判定圈）→ [畫面 y, 縮放]
func proj(z: float) -> Vector2:
	var s := 1.0 / (1.0 + maxf(z, -0.22) * (1.0 / FAR - 1.0))
	return Vector2(hy() + (jy() - hy()) * (s - FAR) / (1.0 - FAR), s)

func pt(l: float, z: float) -> Vector2:
	var p := proj(z)
	return Vector2(size.x / 2 + (l - 1.0) * lane_w() * p.y, p.x)

func _draw_track() -> void:
	var c := track
	var hot := flipping()
	var zs := [1.0, 0.7, 0.42, 0.2, 0.0, -0.2]
	for l in 3:
		var col: Color = LANE_COL[l] if not hot else Color.from_hsv(fposmod(clock * 0.25 + l * 0.17, 1.0), 0.38, 1.0)
		for i in zs.size() - 1:
			var a0: float = 0.72 * (1.0 - zs[i]) + (0.06 if hot else 0.0)
			var a1: float = 0.72 * (1.0 - maxf(zs[i + 1], 0.0)) + (0.06 if hot else 0.0)
			c.draw_polygon(PackedVector2Array([pt(l - 0.5, zs[i]), pt(l + 0.5, zs[i]), pt(l + 0.5, zs[i + 1]), pt(l - 0.5, zs[i + 1])]),
				PackedColorArray([Color(col, a0), Color(col, a0), Color(col.lightened(0.25), a1), Color(col.lightened(0.25), a1)]))
	for i in 4:
		for j in zs.size() - 1:
			var e := i == 0 or i == 3
			c.draw_line(pt(i - 0.5, zs[j]), pt(i - 0.5, zs[j + 1]), Color(1.0, 0.86, 0.5, (1.0 - zs[j]) * 0.95 + 0.05) if e else Color(1, 1, 1, (1.0 - zs[j]) * 0.75), 5.0 if e else 2.5, true)
	if state in ["play", "pause", "end"]:
		var b0 := ceili(beat())
		for i in 8:
			var z: float = (beat_time(b0 + i) - now) / approach
			if z < 1.0 and z > 0.0:
				c.draw_line(pt(-0.5, z), pt(2.5, z), Color(1, 1, 1, 0.5 * (1.0 - z)), 2.0, true)
	# 判定圈
	for l in 3:
		var p := pt(l, 0.0)
		var on := 1.0 - clampf(absf(card - l) * 2.0, 0.0, 1.0)
		var r := 74.0 + on * 10.0 + exp(-fposmod(beat(), 1.0) * 4.0) * 5.0
		c.draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
		c.draw_texture_rect(tex[["ring_pink", "ring_white", "ring_blue"][l]], Rect2(-r, -r, r * 2, r * 2), false, Color(1, 1, 1, 0.8 + on * 0.2))
		c.draw_set_transform(Vector2.ZERO)
	for h in holds:
		_draw_hold(h)
		if h.duo:
			_draw_hold(h, true)
	for i in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[i]
		var z: float = (n.t - now) / approach
		if n.st == 1 or z > 1.0 or z < -0.14:
			continue
		var p := pt(n.l, z)
		var s := proj(z).y
		var r := 58.0 * s
		var a := clampf((1.0 - z) * 5.0, 0.0, 1.0) * (0.35 if n.st == 2 else 1.0)
		c.draw_set_transform(p, 0.0, Vector2(1.0, 0.34))
		c.draw_circle(Vector2.ZERO, r * 0.9, Color(0.3, 0.1, 0.5, 0.3 * a))
		c.draw_set_transform(p + Vector2(0, -r * 0.62), sin(clock * 4.0 + i) * 0.12)
		c.draw_texture_rect(tex[["note_star", "ico_star", "note_heart"][int(n.l)]], Rect2(-r, -r, r * 2, r * 2), false, Color(1, 1, 1, a))
		c.draw_set_transform(Vector2.ZERO)
	for r in rolls:                    # 太鼓連打：一長條火紅的軌道
		var z0: float = (r.a - now) / approach
		var z1: float = (r.b - now) / approach
		if z0 > 1.0 or z1 < 0.0:
			continue
		z0 = maxf(z0, 0.0); z1 = minf(z1, 1.0)
		var fire := 0.5 + 0.2 * sin(clock * 10.0)
		c.draw_polygon(PackedVector2Array([pt(-0.46, z1), pt(2.46, z1), pt(2.46, z0), pt(-0.46, z0)]), PackedColorArray([Color(1, 0.55, 0.2, 0.25), Color(1, 0.55, 0.2, 0.25), Color(1, 0.3, 0.2, fire), Color(1, 0.3, 0.2, fire)]))
		for s in [-0.46, 2.46]: c.draw_line(pt(s, z0), pt(s, z1), Color("ffd75e"), 5.0, true)
		if r.a > now:
			var p := pt(1.0, z0)
			var w := 150.0 * proj(z0).y
			c.draw_texture_rect(tex.note_star if fin else tex.taiko, Rect2(p.x - w, p.y - w * 1.5, w * 2, w * 2), false)
	for q in claps:                    # 拍手：一整排發光的長條＋小手
		var z: float = (q.t - now) / approach
		if q.st == 1 or z > 1.0 or z < -0.12:
			continue
		var a := clampf((1.0 - z) * 5.0, 0.0, 1.0) * (0.3 if q.st == 2 else 1.0)
		var w := 0.055
		c.draw_polygon(PackedVector2Array([pt(-0.46, z + w), pt(2.46, z + w), pt(2.46, z - w), pt(-0.46, z - w)]), PackedColorArray([Color(1, 0.86, 0.45, 0.35 * a), Color(1, 0.86, 0.45, 0.35 * a), Color(1, 0.72, 0.3, 0.85 * a), Color(1, 0.72, 0.3, 0.85 * a)]))
		c.draw_line(pt(-0.46, z), pt(2.46, z), Color(1, 0.98, 0.85, a), 6.0 * proj(z).y + 1.0, true)
		var p := pt(1.0, z)
		var r := 72.0 * proj(z).y * (1.0 + 0.1 * sin(clock * 12.0))
		c.draw_texture_rect(tex.clap, Rect2(p.x - r, p.y - r * 1.5, r * 2, r * 2), false, Color(1, 1, 1, a))
	for h in holds:                    # 共鳴的終點：兩條軌道在中間碰頭
		if h.duo and h.p[-1][0] > now - 0.05 and h.p[-1][0] < now + approach:
			var z: float = maxf(0.0, (h.p[-1][0] - now) / approach)
			var p := pt(1.0, z)
			var r := (78.0 + 9.0 * sin(clock * 10.0)) * proj(z).y
			c.draw_set_transform(p, clock * 1.4, Vector2(1.0, 0.7))
			c.draw_texture_rect(tex.burst, Rect2(-r, -r, r * 2, r * 2), false)
			c.draw_set_transform(Vector2.ZERO)
	if mate_a > 0.0:
		var p := pt(mate, 0.0) + Vector2(0, 30 - sin(clock * 5.0) * 2.0) + Vector2(0, 170.0 * (1.0 - mate_a))
		var g := 100.0 + 6.0 * sin(clock * 8.0)
		c.draw_set_transform(p, -clock * 0.9)
		c.draw_texture_rect(tex.burst, Rect2(-g, -g, g * 2, g * 2), false, Color(0.55, 0.75, 1.0, 0.75 * mate_a))
		c.draw_set_transform(p)
		c.draw_texture_rect(tex.mate, Rect2(-57, -76, 114, 152), false, Color(1, 1, 1, mate_a))
		c.draw_set_transform(Vector2.ZERO)
	if dark and night_a > 0.02:        # 接到的星星變成觀眾席的小小星火
		for i in mini(pre_ok, 90):
			var q := Vector2(fposmod(i * 0.6180339 + 0.13, 1.0) * size.x, size.y * (0.1 + 0.5 * fposmod(i * 0.7548777, 1.0)))
			var r := 9.0 + 5.0 * sin(clock * 2.4 + i * 1.7)
			c.draw_circle(q, r * 1.6, Color(1.0, 0.8, 0.4, 0.13 * night_a))
			c.draw_texture_rect(tex.ico_star, Rect2(q - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, 0.85 * night_a))
	if _roll().is_empty(): _draw_card()
	_draw_fx()
	_draw_taiko()
	if fin: fin.draw_front(track)

func _draw_hold(h: Dictionary, mir := false) -> void:
	var a: float = maxf(h.p[0][0], now - 0.02)
	var b: float = minf(h.p[-1][0], now + approach)
	if a >= b:
		return
	var L := PackedVector2Array()
	var R := PackedVector2Array()
	var C := PackedColorArray()
	var n := 26
	for i in n + 1:
		var t := lerpf(a, b, float(i) / n)
		var z := (t - now) / approach
		var x := path_x(h.p, t)
		if mir: x = 2.0 - x
		L.append(pt(x - 0.27, z))
		R.append(pt(x + 0.27, z))
		C.append(Color.from_hsv((0.58 if mir else 0.92) if h.duo else fposmod(t * 0.35 - clock * 0.3, 1.0), 0.45 if h.on else 0.36, 1.0, (0.96 if h.on else 0.8) * clampf((1.0 - z) * 4.0, 0.0, 1.0)))
	for i in n:
		track.draw_polygon(PackedVector2Array([L[i], R[i], R[i + 1], L[i + 1]]), PackedColorArray([C[i], C[i], C[i + 1], C[i + 1]]))
	track.draw_polyline(L, Color(1, 1, 1, 0.95), 4.0, true)
	track.draw_polyline(R, Color(1, 1, 1, 0.95), 4.0, true)
	for k in h.ticks:
		if k.st == 0 and k.t > now and k.t < now + approach:
			var z: float = (k.t - now) / approach
			var p := pt(2.0 - k.l if mir else k.l, z)
			var r := 17.0 * proj(z).y
			track.draw_texture_rect(tex.ico_star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, 1.0 - z * 0.7))

func _draw_taiko() -> void:
	var r := _roll()
	if r.is_empty():
		return
	var font := get_theme_default_font()
	var c := track
	var k := exp(-(clock - drum_at) * 13.0)
	var o := pt(1.0, 0.0) + Vector2(0, -78)
	var w := 148.0 * (1.0 - 0.09 * k) * (1.0 + 0.02 * sin(clock * 14.0))
	c.draw_circle(o, w * 1.16, Color(0.05, 0.02, 0.15, 0.45))
	c.draw_texture_rect(tex.note_star if fin else tex.taiko, Rect2(o.x - w, o.y - w * 0.94, w * 2, w * 2), false)
	if k > 0.05:
		c.draw_arc(o, w * (1.05 + 0.5 * (1.0 - k)), 0, TAU, 48, Color(1, 0.95, 0.7, k), 12.0 * k, true)
	var f: float = clampf(float(r.hit) / r.n, 0.0, 1.0)
	c.draw_arc(o, w * 1.10, 0, TAU, 60, Color(1, 1, 1, 0.28), 15.0, true)
	if f > 0.0: c.draw_arc(o, w * 1.10, -PI / 2, -PI / 2 + TAU * f, 60, Color("ffd75e") if r.st == 0 else Color("7ff0c8"), 15.0, true)
	var t := "連點！" if r.st != 1 else ("點燃了！" if not fin else ("大絕招！" if fin.mode == "duel" else "照亮全城！"))
	if fin and r.st != 1: t = "連點蓄力！" if fin.mode == "duel" else "點畫面送出流星！"
	var s := 1.0 + 0.10 * absf(sin(clock * 9.0))
	c.draw_set_transform(o + Vector2(0, -w * 1.28), 0.0, Vector2(s, s))
	c.draw_string_outline(font, Vector2(-300, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 58, 20, Color("a5203a"))
	c.draw_string(font, Vector2(-300, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 58, Color("fff3c4"))
	c.draw_set_transform(Vector2.ZERO)
	if r.st == 0:
		c.draw_string_outline(font, o + Vector2(-100, 26), "%d" % maxi(0, r.n - r.hit), HORIZONTAL_ALIGNMENT_CENTER, 200, 66, 18, Color("a5203a"))
		c.draw_string(font, o + Vector2(-100, 26), "%d" % maxi(0, r.n - r.hit), HORIZONTAL_ALIGNMENT_CENTER, 200, 66, Color.WHITE)

func _draw_card() -> void:
	var p := pt(card, 0.0) + Vector2(0, 30 + sin(clock * 5.0) * 2.0)
	var hot := flipping()
	var k := 1.0
	if spin >= 0.0:
		k = cos(clampf(spin / 0.7, 0.0, 1.0) * TAU)
	if gauge >= 1.0 or hot:      # 能量滿了，畫面邊緣也發光，視線在哪都看得到
		var g := (0.55 + 0.45 * sin(clock * 9.0)) if not hot else 0.9 * clampf((FLIP_SEC - now + flipped) / 1.5, 0.0, 1.0)
		for i in 3:
			track.draw_rect(Rect2(Vector2.ONE * (5.0 + i * 9.0), size - Vector2.ONE * (10.0 + i * 18.0)), Color(Color.from_hsv(fposmod(clock * 0.4 + i * 0.12, 1.0), 0.45, 1.0), g * (0.9 - i * 0.27)), false, 10.0)
	if hot or gauge >= 1.0:
		var r := 116.0 + sin(clock * 8.0) * 6.0
		track.draw_set_transform(p, clock * 0.9)
		track.draw_texture_rect(tex.burst, Rect2(-r, -r, r * 2, r * 2), false, Color(1, 1, 1, 0.95 if hot else 0.6))
	track.draw_set_transform(p + Vector2(4, 8), card_v * 0.045, Vector2(k, 1.0))
	track.draw_rect(Rect2(-54, -72, 108, 144), Color(0.25, 0.08, 0.4, 0.32))
	track.draw_set_transform(p, clampf(card_v * 0.045, -0.35, 0.35), Vector2(k, 1.0))
	track.draw_texture_rect(tex.back if k < 0.0 else tex.card, Rect2(-57, -76, 114, 152), false, Color(1.15, 1.12, 1.0) if hot else Color.WHITE)
	track.draw_set_transform(Vector2.ZERO)

func _draw_fx() -> void:
	var font := get_theme_default_font()
	for e in fx:
		var k: float = e.t / e.d
		match e.k:
			"ring":
				var r := 60.0 + 80.0 * k
				track.draw_set_transform(pt(e.l, 0.0), 0.0, Vector2(1, 0.62))
				track.draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1, 1, 1, 1.0 - k), 9.0 * (1.0 - k) + 1.0, true)
				track.draw_set_transform(Vector2.ZERO)
			"bit":
				var p: Vector2 = pt(e.l, 0.0) + Vector2.from_angle(e.a) * e.v * k * Vector2(1, 0.8) + Vector2(0, 160.0 * k * k - 60.0 * k)
				var z: float = e.z * (1.0 - k * 0.5)
				track.draw_texture_rect(tex[["ico_star", "ico_heart", "ico_note"][e.c]], Rect2(p - Vector2(z, z) / 2, Vector2(z, z)), false, Color(1, 1, 1, 1.0 - k * k))
			"word":
				var w: Array = WORD[e.w]
				var s := 38
				var p := pt(e.l, 0.0) + Vector2(-140, -84 - 34.0 * k)
				var a := 1.0 - k * k
				track.draw_string_outline(font, p, w[0], HORIZONTAL_ALIGNMENT_CENTER, 280, s, 14, Color(1, 1, 1, a))
				track.draw_string(font, p, w[0], HORIZONTAL_ALIGNMENT_CENTER, 280, s, Color(w[1], a))
			"bub":
				var p := Vector2(size.x * e.x + sin(e.t * 2.0 + e.c * 9.0) * 26.0, size.y * (0.86 - 0.8 * k * e.v))
				var c0 := Color.from_hsv(fposmod(e.c + k * 0.3, 1.0), 0.32, 1.0)
				var a := minf(1.0, (1.0 - k) * 4.0)
				track.draw_circle(p, e.z, Color(c0, 0.26 * a))
				track.draw_arc(p, e.z, 0, TAU, 30, Color(1, 1, 1, 0.8 * a), 2.5, true)
				track.draw_circle(p + Vector2(-0.34, -0.36) * e.z, e.z * 0.17, Color(1, 1, 1, 0.9 * a))
			"reso":
				var p := pt(1.0, 0.0) + Vector2(0, -20)
				for i in 4:
					var q := k * 1.5 - i * 0.14
					if q > 0.0 and q < 1.0:
						track.draw_arc(p, 40.0 + q * 620.0, 0, TAU, 70, Color(Color.from_hsv(fposmod(i * 0.22 + clock * 0.5, 1.0), 0.5, 1.0), 1.0 - q), 20.0 * (1.0 - q) + 2.0, true)
				var s := 1.0 + 0.6 * exp(-k * 16.0)
				track.draw_set_transform(Vector2(size.x / 2, size.y * 0.47), -0.05, Vector2(s, s))
				var a := clampf((1.0 - k) * 4.0, 0.0, 1.0)
				track.draw_string_outline(font, Vector2(-400, 0), str(info.get("reso", "雙卡共鳴")) + "！", HORIZONTAL_ALIGNMENT_CENTER, 800, 92, 30, Color(0.42, 0.2, 0.78, a))
				track.draw_string(font, Vector2(-400, 0), str(info.get("reso", "雙卡共鳴")) + "！", HORIZONTAL_ALIGNMENT_CENTER, 800, 92, Color(1.0, 0.95, 0.7, a))
				track.draw_set_transform(Vector2.ZERO)
			"clap":
				var p := pt(1.0, 0.0) + Vector2(0, -60)
				var r := 78.0 * (1.0 + 0.7 * k)
				track.draw_texture_rect(tex.clap, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, 1.0 - k))
				for i in 2:
					track.draw_set_transform(pt(1.0, 0.0), 0.0, Vector2(1, 0.4))
					track.draw_arc(Vector2.ZERO, 120.0 + (300.0 + i * 160.0) * k, 0, TAU, 60, Color(1.0, 0.85, 0.45, (1.0 - k) * 0.8), 12.0 * (1.0 - k) + 1.0, true)
				track.draw_set_transform(Vector2.ZERO)
			"join":
				var r := 90.0 + 170.0 * k
				track.draw_set_transform(Vector2(e.x, e.y), k * 1.2)
				track.draw_texture_rect(tex.burst, Rect2(-r, -r, r * 2, r * 2), false, Color(1, 1, 1, 0.8 * (1.0 - k)))
				track.draw_set_transform(Vector2.ZERO)
			"leap":          # 畫好的動物從畫冊跳上舞台，飛過天空
				var a := clampf((1.0 - k) * 4.0, 0.0, 1.0)
				var p := Vector2(150, 250).lerp(Vector2(size.x * 0.8, 130), k) + Vector2(0, -230.0 * sin(k * PI) * 0.8 + 60.0 * k)
				var z := lerpf(150.0, 210.0, sin(k * PI))
				for i in 7:
					var u := maxf(0.0, k - 0.03 * (i + 1))
					var q := Vector2(150, 250).lerp(Vector2(size.x * 0.8, 130), u) + Vector2(0, -230.0 * sin(u * PI) * 0.8 + 60.0 * u)
					var r := 20.0 - i * 2.0
					track.draw_texture_rect(tex.ico_star, Rect2(q - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, a * (0.8 - i * 0.1)))
				track.draw_set_transform(p, (k - 0.5) * 0.5, Vector2(-1, 1))
				track.draw_texture_rect(tex[e.p], Rect2(-z / 2, -z / 2, z, z), false, Color(1, 1, 1, a))
				track.draw_set_transform(Vector2.ZERO)
			"lit":
				var a := clampf((1.0 - k) * 4.0, 0.0, 1.0)
				var s := 1.0 + 0.5 * exp(-k * 16.0)
				track.draw_set_transform(Vector2(size.x / 2, size.y * 0.6), -0.05, Vector2(s, s))
				track.draw_string_outline(font, Vector2(-400, 0), "電力恢復！", HORIZONTAL_ALIGNMENT_CENTER, 800, 92, 30, Color(0.85, 0.4, 0.1, a))
				track.draw_string(font, Vector2(-400, 0), "電力恢復！", HORIZONTAL_ALIGNMENT_CENTER, 800, 92, Color(1.0, 0.97, 0.75, a))
				track.draw_set_transform(Vector2.ZERO)
			"miracle":
				var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
				var s := 1.0 + 0.9 * exp(-k * 18.0)
				track.draw_set_transform(Vector2(size.x / 2, size.y * 0.66), -0.05, Vector2(s, s))
				track.draw_string_outline(font, Vector2(-500, 0), "奇蹟覺醒！", HORIZONTAL_ALIGNMENT_CENTER, 1000, 120, 38, Color(0.82, 0.42, 0.08, a))
				track.draw_string_outline(font, Vector2(-500, 0), "奇蹟覺醒！", HORIZONTAL_ALIGNMENT_CENTER, 1000, 120, 14, Color(1, 1, 1, a))
				track.draw_string(font, Vector2(-500, 0), "奇蹟覺醒！", HORIZONTAL_ALIGNMENT_CENTER, 1000, 120, Color(Color.from_hsv(0.12 + 0.03 * sin(clock * 9.0), 0.6, 1.0), a))
				track.draw_set_transform(Vector2.ZERO)
			"round":
				var a := clampf((1.0 - k) * 4.0, 0.0, 1.0)
				var s := 1.0 + 0.5 * exp(-k * 16.0)
				track.draw_set_transform(Vector2(size.x / 2, size.y * 0.5), -0.04, Vector2(s, s))
				track.draw_string_outline(font, Vector2(-400, 0), e.s, HORIZONTAL_ALIGNMENT_CENTER, 800, 78, 28, Color(e.c, a))
				track.draw_string(font, Vector2(-400, 0), e.s, HORIZONTAL_ALIGNMENT_CENTER, 800, 78, Color(1.0, 0.97, 0.8, a))
				track.draw_set_transform(Vector2.ZERO)
			"flash":
				track.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 1, minf(e.get("a", 0.7), 0.25 if StoryManager.soft_flash else 0.7) * (1.0 - k)))

# ---------- 暫停與結算 ----------
func _pause() -> void:
	if state != "play":
		return
	state = "pause"
	var at := maxf(0.0, now)
	Au.stop(0.05)
	var d := UI.dialog(self, 560, 420)
	d[1].add_child(UI.at(UI.label("暫停中", 44), 30, 28, 500, 64))
	d[1].add_child(UI.at(UI.button("繼續", func() -> void:
		d[0].queue_free()
		# 倒退 1.5 秒讓手指準備好，已經算過的音符不會重算
		now = maxf(0.0, at - 1.5)
		state = "play"
		Au.play(args.song, 1.0, now), UI.PINK, 32), 110, 112, 340, 82))
	d[1].add_child(UI.at(UI.button("重新開始", func() -> void: main.go("live", args), Color("5b8def"), 28), 110, 210, 340, 74))
	d[1].add_child(UI.at(UI.button("離開", func() -> void: main.go("menu" if args.mode == "story" else "free"), Color("9a8fd8"), 28), 110, 300, 340, 74))

func _finish() -> void:
	if state == "end":
		return
	state = "end"
	StoryManager.tutorial_done = true
	var r := rating()
	var res := {"rating": r, "resonance": reso > 0, "flip": flip_used, "pages": page_ok, "claps": clap_ok, "fireworks": fw_ok, "miracle": fin != null and fin.ok, "won": fin.won if fin else 0}
	StoryManager.last_live = res
	var key: String = "%s_%s" % [args.song, args.diff]
	var b: Dictionary = StoryManager.best.get(key, {"rating": 0.0, "combo": 0})
	var record: bool = r > b.rating
	StoryManager.best[key] = {"rating": maxf(r, b.rating), "combo": maxi(best_combo, int(b.combo))}
	var gain := int(r * 2.0) + (cnt.perfect as int)
	var first: bool = b.rating <= 0.0
	if first:
		gain += 600        # 每個難度第一次過關
	StoryManager.points += gain
	StoryManager.save_game()
	Au.stop(0.8)
	Au.sfx("applause")
	for i in 3:
		_spark(i, 20)
	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree():
		return
	var d := UI.dialog(self, 860, 560)
	var p: Control = d[1]
	p.add_child(UI.at(UI.label("直播成功！" if r >= 60.0 else "第一次也很棒！", 46, UI.PINK), 30, 18, 800, 60))
	p.add_child(UI.at(UI.label("收視率", 30, Color("8d7aa8")), 60, 104, 380, 44))
	var big := UI.label("0%", 116, Color("ff4f9a"), 20, Color("ffe0ee"))
	p.add_child(UI.at(big, 40, 140, 420, 150))
	create_tween().tween_method(func(v: float) -> void: big.text = "%d%%" % int(round(v)), 30.0, r, 1.0).set_ease(Tween.EASE_OUT)
	if record:
		p.add_child(UI.at(UI.label("新紀錄！", 32, Color.WHITE, 12, Color("f0a020")), 150, 288, 200, 48))
	var y := 88
	for w in ["perfect", "great", "good", "miss"]:
		p.add_child(UI.at(UI.label(WORD[w][0] if w != "miss" else "MISS", 30, WORD[w][1]), 470, y, 200, 44))
		p.add_child(UI.at(UI.label(str(cnt[w]), 32), 680, y, 120, 44))
		y += 46
	p.add_child(UI.at(UI.label("最高連擊", 28), 470, y + 4, 200, 44))
	p.add_child(UI.at(UI.label(str(best_combo), 32), 680, y + 4, 120, 44))
	p.add_child(UI.at(UI.label(("獲得星光 ＋%d（首次）" if first else "獲得星光 ＋%d") % gain, 28, Color("d07a10")), 470, y + 44, 330, 40))
	if fin:
		p.add_child(UI.at(UI.label(fin.result(), 28, Color("d07a10")), 50, 336, 410, 44))
	elif has_duo and rolls.is_empty():
		p.add_child(UI.at(UI.label("雙卡共鳴　%d 次" % reso, 30, Color("5b6ee0")), 60, 336, 380, 44))
	if not pages.is_empty():
		p.add_child(UI.at(UI.label("完成畫冊　%d／%d 頁" % [page_ok, pages.size()], 30, Color("5b6ee0")), 60, 336, 380, 44))
	if not rolls.is_empty() and not fin:
		p.add_child(UI.at(UI.label("點燃煙火　%d／%d 發　共鳴 %d 次" % [fw_ok, rolls.size(), reso], 30, Color("d07a10")), 60, 336, 380, 44))
	if dark:
		p.add_child(UI.at(UI.label("一起拍手　%d／%d 下" % [clap_ok, claps.size()], 30, Color("d07a10")), 60, 336, 380, 44))
	if args.mode == "story" and args.get("goal", 85.0) > 0.0:
		p.add_child(UI.at(UI.label(("達到 %d%%，隱藏花絮解鎖！" if r >= args.get("goal", 85.0) else "%d%% 可以解鎖隱藏花絮，要再挑戰嗎？") % int(args.get("goal", 85.0)), 26, Color("8d7aa8")), 40, 382, 780, 40))
	p.add_child(UI.at(UI.button("再玩一次", func() -> void: main.go("live", args), Color("5b8def"), 32), 90, 424, 310, 92))
	p.add_child(UI.at(UI.button("繼續" if args.mode == "story" else "回自由舞台", go_on, UI.PINK, 34), 450, 424, 320, 92))

func go_on() -> void:
	if args.mode == "story":
		main.go("story", {"ep": args.ep, "node": args.node})
	else:
		main.go("free", {"diff": ["EASY", "NORMAL", "HARD"].find(args.diff), "song": args.song})
