extends Control
const UI := preload("res://scripts/ui.gd")
var main: Control
var args: Dictionary

func _ready() -> void:
	Au.play("theme", 0.7)
	UI.soft(self)
	var h := UI.label("第一季節目表", 46, Color.WHITE, 16, Color("7a4bd0"))
	h.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	h.offset_top = 14; h.offset_bottom = 84
	add_child(h)
	UI.back(self, func() -> void: main.go("menu"))
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sc.offset_top = 96
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var mid := CenterContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(mid)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 22)
	mid.add_child(g)
	var i := 0
	for e in StoryManager.json("res://data/episodes_index.json").episodes:
		i += 1
		g.add_child(_item(i, e))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 26)
	g.add_child(pad)
	if args.get("done", "") != "":
		var c: Dictionary = StoryManager.cleared[args.done]
		var d := UI.dialog(self, 720, 380)
		var n := 1
		for e in StoryManager.ready_eps():
			if e.id == args.done: n = e.no
		var nx: Dictionary = StoryManager.next_ep()
		d[1].add_child(UI.at(UI.label("第 %d 集　播出成功！" % n, 42, UI.PINK), 30, 36, 660, 60))
		d[1].add_child(UI.at(UI.label("最高收視率 %d%%" % int(round(c.rating)), 44), 30, 108, 660, 64))
		d[1].add_child(UI.at(UI.label("隱藏花絮　已解鎖" if c.secret else "收視率達 85% 就能看到隱藏花絮喔", 28, Color("8d7aa8")), 30, 184, 660, 48))
		if nx.is_empty():
			d[1].add_child(UI.at(UI.button("好耶！", d[0].queue_free), 235, 266, 250, 80))
		else:
			d[1].add_child(UI.at(UI.button("好耶！", d[0].queue_free, Color("9a8fd8")), 90, 266, 220, 80))
			d[1].add_child(UI.at(UI.button("看第 %d 集" % nx.no, func() -> void: main.go("story", {"ep": nx.id, "node": ""})), 350, 266, 280, 80))
		Au.sfx("get")

func _item(no: int, e: Dictionary) -> Control:
	var made: bool = e.get("ready", false)
	var ready: bool = made and StoryManager.playable(e.id)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(590, 176)
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.95) if ready else Color(0.93, 0.9, 0.97, 0.9), 26, 5, UI.GOLD if ready else Color("c9bfda"), 8))
	var th := UI.pic("bg/" + e.bg, true)
	th.modulate = Color.WHITE if ready else Color(0.62, 0.58, 0.72)
	p.add_child(UI.at(th, 12, 12, 238, 152))
	var n := UI.label("第 %d 集" % no, 26, UI.PINK if ready else Color("8d7aa8"))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(UI.at(n, 268, 14, 200, 34))
	var t := UI.label(e.title, 27, UI.INK if ready else Color("8d7aa8"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	p.add_child(UI.at(t, 268, 46, 306, 70))
	if not ready:
		var w := UI.label("看完第 %d 集就能播放" % (no - 1) if made else "製作中，敬請期待", 23, Color("8d7aa8"))
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		p.add_child(UI.at(w, 268, 124, 306, 36))
		return p
	var c: Dictionary = StoryManager.cleared.get(e.id, {})
	var mid: bool = StoryManager.ep_id == e.id and StoryManager.node_id != ""
	p.add_child(UI.at(UI.button("繼續看" if mid else ("再看一次" if c else "播放"), func() -> void: main.go("story", {"ep": e.id, "node": StoryManager.node_id if mid else ""}), UI.PINK, 25), 268, 112, 160, 54))
	if mid:
		p.add_child(UI.at(UI.button("重頭", func() -> void: main.go("story", {"ep": e.id, "node": ""}), Color("9a8fd8"), 23), 440, 112, 120, 54))
	elif c:
		p.add_child(UI.at(UI.label("最高 %d%%" % int(round(c.rating)), 26, Color("d07a10")), 432, 112, 148, 54))
	return p
