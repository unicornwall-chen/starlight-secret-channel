extends Control
## 抽卡機：一集一個卡池，看完那一集才開放
const UI := preload("res://scripts/ui.gd")
const Summon := preload("res://scripts/summon.gd")
const Show := preload("res://scripts/card_show.gd")
const Frame := preload("res://scripts/frame.gd")
var main: Control
var args: Dictionary
var ep := "e01"
var no := 1
var eps: Array
var pts: Label
var dust: Label
var head: Label
var msg: Label
var sub: Label
var one: Button
var ten: Button
var busy := false

func _ready() -> void:
	Au.play("gacha", 0.8)
	eps = StoryManager.ready_eps()
	for e in eps:                    # 先停在最新、還沒收集完的卡池
		if StoryManager.opened(e.id) and (args.get("ep", "") == e.id or args.get("ep", "") == "" and not StoryManager.missing(e.id).is_empty()):
			ep = e.id
			no = e.no
	var s := Control.new()           # 底圖照比例放大，貼著下緣，桌上的星星按鈕一定看得到
	s.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(s)
	var fit := func() -> void:
		var k := maxf(size.x / 1280.0, size.y / 720.0)
		s.scale = Vector2(k, k)
		s.size = Vector2(1280, 720)
		s.position = Vector2((size.x - 1280.0 * k) / 2.0, size.y - 720.0 * k)
	resized.connect(fit)
	fit.call()
	var gp := UI.pic("ui/gacha", true)
	if UI.WALL: gp.modulate = Color(0.80, 0.76, 0.90)
	s.add_child(UI.at(gp, 0, 0, 1280, 720))
	for e in [[562, "抽 1 張", "300 星光", 1, 300, Color("4a7fe0")], [723, "抽 10 張", "2700 星光", 10, 2700, Color("e0478c")]]:
		var left: bool = e[3] == 1
		var x: float = e[0] - 226.0 if left else e[0] + 52.0
		var p := Panel.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UI.box(e[5], 6 if UI.WALL else 26, 3 if UI.WALL else 4, Color("ffe9a8"), 8))
		s.add_child(UI.at(p, x, 584, 174, 84))
		p.add_child(UI.at(UI.label(e[1], 30, Color.WHITE, 8, e[5].darkened(0.4)), 0, 4, 174, 42))
		p.add_child(UI.at(UI.label(e[2], 24, Color("fff3c0"), 7, e[5].darkened(0.4)), 0, 42, 174, 36))
		var b := UI.hot(minf(x, e[0] - 52.0), 574, 278, 104, func() -> void: pull(e[3], e[4]), "curtain")
		s.add_child(b)
		if left: one = b
		else: ten = b
	var f := Frame.new()
	add_child(f)
	UI.back(self, func() -> void: main.go("menu"))
	if UI.WALL:
		UI.head(self, "抽卡", "CARD DRAW", UI.YEL)
		pts = UI.chip(f.tr_, "star", "", 936.0)
		dust = UI.chip(f.tr_, "gem", "", 1100.0)
	for e in ([] if UI.WALL else [["menu_coin", 656], ["menu_dust", 856]]):
		var t := f.put(f.tr_, e[0])
		t.position.x += 200.0
		var l := UI.label("", 28)
		f.tr_.add_child(UI.at(l, e[1] + 200.0, 30, 100, 44))
		if e[0] == "menu_coin": pts = l
		else: dust = l
	var box := UI.panel(Color(1, 1, 1, 0.92), 30)
	f.c.add_child(UI.at(box, 400, 116, 480, 178))
	head = UI.label("", 40, Color.WHITE, 16, Color("7a4bd0"))
	box.add_child(UI.at(head, 70, 6, 340, 56))
	sub = UI.label("", 27, Color("d0307a"))
	box.add_child(UI.at(sub, 20, 62, 440, 36))
	msg = UI.label("", 23)
	box.add_child(UI.at(msg, 10, 98, 460, 72))
	for i in [-1, 1]:
		var b := UI.button("‹" if i < 0 else "›", func() -> void: _turn(i), Color("9a8fd8"), 40)
		f.c.add_child(UI.at(b, 316 if i < 0 else 892, 168, 72, 76))
	var al := UI.button("看卡片", func() -> void: main.go("album"), Color("5b8def"), 26)
	f.r.add_child(UI.at(al, 1086, 606, 170, 72))
	refresh()

func _turn(d: int) -> void:
	if busy:
		return
	var i := 0
	for j in eps.size():
		if eps[j].id == ep: i = j
	var e: Dictionary = eps[posmod(i + d, eps.size())]
	ep = e.id
	no = e.no
	refresh()

func refresh() -> void:
	pts.text = str(StoryManager.points)
	dust.text = str(StoryManager.stardust)
	head.text = "第 %d 集卡池" % no
	var all := StoryManager.of(ep, "gacha").size()
	var left := StoryManager.missing(ep).size()
	sub.text = "已收集 %d／%d" % [all - left, all]
	if not StoryManager.opened(ep):
		sub.text = "尚未開放"
		msg.text = "看完第 %d 集，這個卡池就會打開！" % no
	elif left == 0:
		msg.text = "這一集的卡片全部收集完成！\n看完下一集會有新的卡池"
	else:
		msg.text = "2 星 62%%　3 星 30%%　4 星 8%%\n再抽 %d 次內一定有新卡片" % (StoryManager.GUARD - int(StoryManager.dry.get(ep, 0)))

func pull(n: int, cost: int) -> void:
	if busy:
		return
	if not StoryManager.opened(ep) or StoryManager.missing(ep).is_empty():
		refresh()
		return
	if StoryManager.points < cost:
		msg.text = "星光還差 %d，去玩一場 LIVE 吧！\n每個難度第一次過關都有 600 星光" % (cost - StoryManager.points)
		return
	busy = true
	StoryManager.points -= cost
	var got: Array = []
	for i in n:
		var c := StoryManager.draw(ep)
		got.append([c, StoryManager.add_card(c.id)])
	StoryManager.save_game()
	refresh()
	var sm: Control = Summon.new()
	add_child(UI.full(sm))
	await sm.summon(got.map(func(x: Array) -> int: return int(x[0].stars)).max())
	sm.queue_free()
	var st := Show.new()
	add_child(UI.full(st))
	if n == 1:
		await st.show_card(self, got[0][0], got[0][1])
	else:
		await st.show_ten(self, got)
	st.queue_free()
	busy = false
