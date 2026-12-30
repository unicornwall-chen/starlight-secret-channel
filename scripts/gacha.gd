extends Control
## 抽卡機：一集一個卡池，看完那一集才開放
const UI := preload("res://scripts/ui.gd")
const Show := preload("res://scripts/card_show.gd")
var main: Control
var args: Dictionary
var ep := "e01"
var pts: Label
var dust: Label
var msg: Label
var sub: Label
var one: Button
var ten: Button
var busy := false

func _ready() -> void:
	Au.play("gacha", 0.8)
	var s := Control.new()
	s.set_anchors_preset(PRESET_FULL_RECT)
	add_child(s)
	var fit := func() -> void:       # 平板比較方：左右布幕裁掉一點，不把圖拉長
		var w := maxf(size.x, size.y * 1.5)
		s.offset_left = -(w - size.x) / 2.0
		s.offset_right = (w - size.x) / 2.0
	resized.connect(fit)
	fit.call()
	var pic := UI.pic("ui/gacha")
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	s.add_child(UI.full(pic))
	UI.back(self, func() -> void: main.go("menu"))
	pts = UI.label("", 26)
	dust = UI.label("", 26)
	s.add_child(UI.at(pts, 300, 34, 96, 40))
	s.add_child(UI.at(dust, 464, 34, 78, 40))
	s.add_child(UI.at(UI.label("第 1 集卡池", 46, Color.WHITE, 18, Color("7a4bd0")), 420, 144, 440, 62))
	sub = UI.label("", 28, Color.WHITE, 10, Color("d0307a"))
	s.add_child(UI.at(sub, 420, 206, 440, 40))
	msg = UI.label("", 25, Color.WHITE, 10, Color("5b2f8f"))
	s.add_child(UI.at(msg, 190, 270, 900, 70))
	s.add_child(UI.at(UI.label("抽 1 張\n300 星光", 28, Color.WHITE, 10, Color("2a63b0")), 430, 604, 158, 74))
	s.add_child(UI.at(UI.label("抽 10 張\n2700 星光", 28, Color.WHITE, 10, Color("b02a68")), 690, 600, 172, 78))
	one = UI.hot(420, 584, 178, 104, func() -> void: pull(1, 300), "curtain")
	ten = UI.hot(664, 570, 224, 120, func() -> void: pull(10, 2700), "curtain")
	s.add_child(one)
	s.add_child(ten)
	s.add_child(UI.at(UI.button("看卡片", func() -> void: main.go("album"), Color("5b8def"), 26), 1030, 560, 160, 66))
	for c in s.get_children():       # 1280×720 的座標換成比例
		if c != pic:
			var q := Rect2(c.position, c.size)
			c.anchor_left = q.position.x / 1280.0; c.anchor_right = q.end.x / 1280.0
			c.anchor_top = q.position.y / 720.0; c.anchor_bottom = q.end.y / 720.0
			c.offset_left = 0; c.offset_right = 0; c.offset_top = 0; c.offset_bottom = 0
	refresh()

func refresh() -> void:
	pts.text = str(StoryManager.points)
	dust.text = str(StoryManager.stardust)
	var all := StoryManager.of(ep, "gacha").size()
	var left := StoryManager.missing(ep).size()
	sub.text = "已收集 %d／%d" % [all - left, all]
	if not StoryManager.opened(ep):
		sub.text = "尚未開放"
		msg.text = "看完第 1 集，這個卡池就會打開！"
	elif left == 0:
		msg.text = "第 1 集的卡片全部收集完成！\n第 2 集播出後會有新的卡池"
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
	var st := Show.new()
	add_child(UI.full(st))
	if n == 1:
		await st.show_card(self, got[0][0], got[0][1])
	else:
		await st.show_ten(self, got)
	st.queue_free()
	busy = false
