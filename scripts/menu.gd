extends Control
const UI := preload("res://scripts/ui.gd")
const LINES := ["今天也要閃閃發光喔！", "放學後的星光，全部送給你！", "嘿嘿……剛剛沒有結巴吧？", "回家吃布丁，然後開始直播！", "一、二、三，轉個圈圈拍拍手～"]
var main: Control
var args: Dictionary
var k: TextureRect
var say: Label
var t := 0.0
var hop := -1.0

func _ready() -> void:
	Au.play("theme", 0.7)
	var s := UI.stage(self, "menu")
	var lg := UI.pic("ui/logo")
	s.add_child(UI.at(lg, 14, 0, 520, 128))
	k = UI.pic("chars/kanade_stage")
	s.add_child(UI.at(k, 450, 96, 380, 500))
	var first: bool = not StoryManager.cleared.has("e01")
	for e in [[128, 252, "節目表"], [306, 340, "抽卡"], [128, 424, "偶像衣櫃"], [306, 512, "卡片收藏"]]:
		_tag(s, e[2], e[0], e[1], 25)
	_tag(s, ("繼續第 1 集" if StoryManager.node_id != "" else "開始第 1 集") if first else "自由舞台", 1082, 536, 38)
	s.add_child(UI.at(UI.label(str(StoryManager.points), 28), 656, 30, 100, 44))
	s.add_child(UI.at(UI.label(str(StoryManager.stardust), 28), 856, 30, 96, 44))
	s.add_child(UI.at(UI.label("%d／11" % StoryManager.owned.size(), 26), 1056, 30, 98, 44))
	say = UI.label(LINES[0], 27)
	say.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	s.add_child(UI.at(say, 72, 574, 286, 108))
	s.add_child(UI.hot(40, 144, 184, 116, func() -> void: main.go("episodes")))
	s.add_child(UI.hot(226, 214, 168, 140, func() -> void: main.go("gacha")))
	s.add_child(UI.hot(40, 314, 184, 116, func() -> void: main.go("wardrobe")))
	s.add_child(UI.hot(226, 386, 168, 140, func() -> void: main.go("album")))
	s.add_child(UI.hot(1186, 14, 78, 76, func() -> void: main.go("settings")))
	s.add_child(UI.hot(930, 236, 306, 330, func() -> void:
		if first: start_episode("e01")
		else: main.go("free"), "confirm"))
	s.add_child(UI.hot(500, 130, 280, 440, _poke, "pop"))
	if StoryManager.fresh.size() > 0:
		var n := UI.label("NEW", 22, Color.WHITE, 8, Color("e8306f"))
		s.add_child(UI.at(n, 350, 384, 70, 34))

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
	k.position.y = 96 + sin(t * 2.0) * 4.0 + y
