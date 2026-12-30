extends Control
## 偶像衣櫃：看過的角色與造型
const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const DANCE := {"星野奏": ["kanade_stage"], "紅蓮莉莉絲": ["lilith_idle"], "琥珀蜜兒": ["mieru_idle", "mieru_sing", "mieru_jump"], "冰室凪": ["nagi_idle", "nagi_sing", "nagi_jump"]}
const L := [["星野奏", "元氣流行 Pop", "五年二班的迷糊女孩。唸課文會結巴，唱歌卻清澈又響亮。最愛焦糖布丁。", [["日常服", "kanade_day"], ["星光打歌服", "kanade_stage"]], ""],
	["白鳥璃音", "五年二班班長", "眼睛比雷達還準的認真班長。放學後總說要去上鋼琴課……", [["制服", "rion_day"]], ""],
	["嗶啵", "王牌導播", "從電視裡彈出來的導播。堅持自己是流線型身材，不是草莓大福。", [["開心", "pipo_idle"], ["生氣", "pipo_angry"], ["慌張", "pipo_panic"], ["吃大福", "pipo_daifuku"]], ""],
	["紅蓮莉莉絲", "華麗搖滾", "皇冠薔薇的隊長。對舞台的要求永遠是滿分。", [["舞台服", "lilith_idle"]], "e01"],
	["琥珀蜜兒", "高速節奏舞曲", "皇冠薔薇的小惡魔，笑嘻嘻地踩出最快的節拍。", [["舞台服", "mieru_idle"]], "e01"],
	["冰室凪", "未來感電音", "話很少，喜歡草莓牛奶和可愛的松鼠。", [["舞台服", "nagi_idle"]], "e01"],
	["黑桃", "皇冠薔薇導播", "戴著皇冠的小黑貓，嘴巴很壞，心其實很軟。", [["端坐", "spade_idle"], ["得意", "spade_smug"]], "e01"]]
var main: Control
var args: Dictionary
var who := 0
var look := 0
var art: TextureRect
var info: Control
var star: Node2D
var dancing := false
var t := 0.0

func _ready() -> void:
	Au.play("theme", 0.7)
	add_child(UI.full(UI.pic("bg/rehearsal_room", true)))
	art = UI.pic("")
	art.set_anchors_preset(PRESET_CENTER)
	art.offset_left = -330; art.offset_right = 130; art.offset_top = -300; art.offset_bottom = 350
	add_child(art)
	star = Dancer.new()
	star.tall = 640.0
	add_child(star)
	var h := UI.label("偶像衣櫃", 46, Color.WHITE, 16, Color("7a4bd0"))
	h.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	h.offset_top = 14; h.offset_bottom = 84
	add_child(h)
	UI.back(self, func() -> void: main.go("menu"))
	info = Control.new()
	info.set_anchors_preset(PRESET_CENTER)
	add_child(info)
	show_who(0)

func show_who(i: int) -> void:
	who = i
	look = 0
	for c in info.get_children():
		c.queue_free()
	for j in L.size():
		var open := unlocked(j)
		var b := UI.button(L[j][0] if open else "？？？", func() -> void: show_who(j), UI.PINK if j == i else Color("9a8fd8"), 24)
		b.disabled = not open
		info.add_child(UI.at(b, -610, -262 + j * 76, 220, 64))
	var p := UI.panel()
	info.add_child(UI.at(p, 170, -200, 440, 460))
	var e: Array = L[i]
	p.add_child(UI.at(UI.label(e[0], 42), 20, 24, 400, 60))
	p.add_child(UI.at(UI.label(e[1], 27, UI.PINK), 20, 84, 400, 40))
	var d := UI.label(e[2], 26)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	p.add_child(UI.at(d, 34, 130, 372, 140))
	for j in e[3].size():
		p.add_child(UI.at(UI.button(e[3][j][0], func() -> void: _look(j), Color("5b8def"), 24), 34 + (j % 2) * 192, 286 + (j / 2) * 78, 180, 64))
	if DANCE.has(e[0]):
		p.add_child(UI.at(UI.button("跳舞", _dance, UI.PINK, 28), 34, 374, 372, 66))
	_look(0)

func _dance() -> void:
	star.setup(DANCE[L[who][0]])
	dancing = true
	art.visible = false
	star.visible = true

func unlocked(j: int) -> bool:
	return L[j][4] == "" or StoryManager.cleared.has(L[j][4])

func _look(j: int) -> void:
	look = j
	dancing = false
	art.visible = true
	star.visible = false
	art.texture = UI.tex("chars/" + L[who][3][j][1])
	UI.pop(art, 0.3)
	Au.sfx("pop")

func _process(d: float) -> void:
	t += d
	art.rotation = sin(t * 1.6) * 0.008
	if dancing:
		star.position = Vector2(size.x / 2 - 100, size.y / 2 + 340)
		star.busy = fposmod(Au.beat(), 32.0) >= 16.0
		star.dance(Au.beat(), d)
