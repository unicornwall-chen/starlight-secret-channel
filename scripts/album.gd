extends Control
const UI := preload("res://scripts/ui.gd")
var main: Control
var args: Dictionary

func _ready() -> void:
	Au.play("theme", 0.7)
	add_child(UI.full(UI.pic("ui/menu_blur", true)))
	var h := UI.label("卡片收藏　%d／11" % StoryManager.owned.size(), 46, Color.WHITE, 16, Color("7a4bd0"))
	h.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	h.offset_top = 14; h.offset_bottom = 84
	add_child(h)
	add_child(UI.at(UI.button("返回", func() -> void:
		StoryManager.fresh = {}
		StoryManager.save_game()
		main.go("menu"), Color("9a8fd8"), 26), 22, 18, 130, 62))
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sc.offset_top = 100
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var mid := CenterContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(mid)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 20)
	mid.add_child(g)
	for c in StoryManager.json("res://data/cards_db.json").cards:
		var have: bool = StoryManager.owned.has(c.id)
		var it := Control.new()
		it.custom_minimum_size = Vector2(180, 280)
		it.mouse_filter = MOUSE_FILTER_PASS
		var p := UI.pic("cards/" + c.id)
		p.modulate = Color.WHITE if have else Color(0.12, 0.08, 0.2, 0.55)
		it.add_child(UI.at(p, 0, 0, 180, 240))
		it.add_child(UI.at(UI.label(c.name if have else "？？？", 22, Color.WHITE, 8, Color("7a4bd0")), -10, 242, 200, 34))
		if not have:
			it.add_child(UI.at(UI.label(c.from, 24, Color.WHITE), 0, 100, 180, 40))
		else:
			if StoryManager.fresh.has(c.id):
				it.add_child(UI.at(UI.label("NEW", 24, Color.WHITE, 10, Color("e8306f")), 104, 6, 76, 34))
			var b := UI.hot(0, 0, 180, 240, func() -> void: _open(c), "pop")
			b.mouse_filter = MOUSE_FILTER_PASS
			it.add_child(b)
		g.add_child(it)

func _open(c: Dictionary) -> void:
	var d := UI.dialog(self, 880, 600)
	d[1].add_child(UI.at(UI.pic("cards/" + c.id), 34, 40, 390, 520))
	for e in [["%s　%s" % [c.kind, "★".repeat(c.stars)], 30, UI.GOLD, 50], [c.name, 44, UI.INK, 100], [c.who, 30, UI.PINK, 168]]:
		d[1].add_child(UI.at(UI.label(e[0], e[1], e[2]), 440, e[3], 410, 60))
	var t := UI.label(c.text, 29)
	t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d[1].add_child(UI.at(t, 456, 250, 380, 160))
	d[1].add_child(UI.at(UI.label("擁有 %d 張" % int(StoryManager.owned[c.id]), 25, Color("8d7aa8")), 440, 420, 410, 40))
	d[1].add_child(UI.at(UI.button("關閉", d[0].queue_free), 540, 486, 210, 72))
