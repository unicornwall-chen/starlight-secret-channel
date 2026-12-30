extends Control
const UI := preload("res://scripts/ui.gd")
const Show := preload("res://scripts/card_show.gd")
const STAR4 := 0.06
var main: Control
var args: Dictionary
var pts: Label
var dust: Label
var msg: Label
var db: Array
var busy := false

func _ready() -> void:
	Au.play("gacha", 0.8)
	db = StoryManager.json("res://data/cards_db.json").cards
	var s := UI.stage(self, "gacha")
	s.add_child(UI.at(UI.button("返回", func() -> void: main.go("menu"), Color("9a8fd8"), 26), 22, 18, 130, 62))
	pts = UI.label("", 26)
	dust = UI.label("", 26)
	s.add_child(UI.at(pts, 300, 34, 96, 40))
	s.add_child(UI.at(dust, 464, 34, 78, 40))
	s.add_child(UI.at(UI.label("星光抽卡機", 50, Color.WHITE, 18, Color("7a4bd0")), 420, 150, 440, 80))
	msg = UI.label("", 25, Color.WHITE, 10, Color("5b2f8f"))
	s.add_child(UI.at(msg, 240, 268, 800, 44))
	s.add_child(UI.at(UI.label("抽 1 張\n300 星光", 28, Color.WHITE, 10, Color("2a63b0")), 430, 604, 158, 74))
	s.add_child(UI.at(UI.label("抽 10 張\n2700 星光", 28, Color.WHITE, 10, Color("b02a68")), 690, 600, 172, 78))
	s.add_child(UI.hot(420, 584, 178, 104, func() -> void: pull(1, 300), "curtain"))
	s.add_child(UI.hot(664, 570, 224, 120, func() -> void: pull(10, 2700), "curtain"))
	refresh()

func refresh() -> void:
	pts.text = str(StoryManager.points)
	dust.text = str(StoryManager.stardust)
	msg.text = "機率：3 星 94%　4 星 6%　　玩 LIVE 就能拿到星光"

static func draw_one(db_: Array) -> Dictionary:
	var star := 4 if randf() < STAR4 else 3
	var pool := db_.filter(func(c: Dictionary) -> bool: return c.stars == star and c.from == "抽卡")
	return pool[randi() % pool.size()]

func pull(n: int, cost: int) -> void:
	if busy:
		return
	if StoryManager.points < cost:
		msg.text = "星光還差 %d，去玩一場 LIVE 吧！" % (cost - StoryManager.points)
		return
	busy = true
	StoryManager.points -= cost
	var got: Array = []
	for i in n:
		var c := draw_one(db)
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
