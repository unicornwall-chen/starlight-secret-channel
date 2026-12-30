extends Control
const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const Frame := preload("res://scripts/frame.gd")
const LINES := ["今天也要閃閃發光喔！", "放學後的星光，全部送給你！", "嘿嘿……剛剛沒有結巴吧？", "回家吃布丁，然後開始直播！", "一、二、三，轉個圈圈拍拍手～"]
var main: Control
var args: Dictionary
var k: Node2D
var say: Label
var t := 0.0
var hop := -1.0
var bob: Array = []
var big: TextureRect

func _ready() -> void:
	Au.play("theme", 0.7)
	add_child(load("res://scripts/alive.gd").make("ui/menu_bg", 1.0))
	var f := Frame.new()
	add_child(f)
	f.tl.add_child(UI.at(UI.logo(), 14, 4, 500, 122) if StoryManager.title_id == 0 else UI.at(UI.logo(), 8, 0, 330, 144))
	k = Dancer.new()
	k.setup(Dancer.SETS.kanade)
	k.tall = 500.0
	k.energy = 0.75
	f.c.add_child(k)
	var nx: Dictionary = StoryManager.next_ep()
	var first := not nx.is_empty()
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
	if StoryManager.notice != "":
		var w := UI.dialog(self, 720, 380)
		w[1].add_child(UI.at(UI.label(StoryManager.notice, 32), 30, 40, 660, 190))
		StoryManager.notice = ""
		StoryManager.save_game()
		w[1].add_child(UI.at(UI.button("知道了", w[0].queue_free), 245, 262, 230, 80))
	if StoryManager.fresh.size() > 0:
		f.l.add_child(UI.at(UI.label("NEW", 24, Color.WHITE, 10, Color("e8306f")), 346, 384, 70, 34))

func start_episode(ep: String) -> void:
	main.go("story", {"ep": ep, "node": StoryManager.node_id if StoryManager.ep_id == ep else ""})

func _tag(s: Control, text: String, x: float, y: float, size: int) -> void:
	var l := UI.label(text, size, Color.WHITE, 12, Color("7a4bd0"))
	s.add_child(UI.at(l, x - 200, y - 4, 400, 44))

func _poke() -> void:
	hop = 0.0
	say.text = LINES[randi() % LINES.size()]

func _process(d: float) -> void:
	t += d
	var y := 0.0
	if hop >= 0.0:
		hop += d
		y = -absf(sin(hop * 7.0)) * 46.0
		if hop > 0.9:
			hop = -1.0
	k.position = Vector2(640, 566 + y)
	k.dance(Au.beat(), d)
	for i in bob.size():          # 圖示輕輕搖、麥克風跟著拍子跳
		bob[i].rotation = sin(t * 1.6 + i * 1.4) * 0.045
		bob[i].scale = Vector2.ONE * (1.0 + 0.02 * sin(t * 2.3 + i))
	big.scale = Vector2.ONE * (1.0 + 0.045 * exp(-fposmod(Au.beat(), 1.0) * 4.0))
	big.rotation = sin(t * 1.2) * 0.02
