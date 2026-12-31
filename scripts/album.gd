extends Control
## 卡片收藏：依集數分區。還沒播出的集數只顯示「播出後公開」，不會爆雷
const UI := preload("res://scripts/ui.gd")
var main: Control
var args: Dictionary
var dust: Label

func _ready() -> void:
	Au.play("theme", 0.7)
	UI.soft(self)
	var ht := "卡片收藏　%d／%d" % [StoryManager.count(), StoryManager.cards().size()]
	if UI.WALL:
		UI.head(self, ht, "COLLECTION", UI.VIO)
	else:
		var h := UI.label(ht, 46, Color.WHITE, 16, Color("7a4bd0"))
		h.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		h.offset_top = 14; h.offset_bottom = 84
		add_child(h)
	dust = UI.label("", 27, Color.WHITE, 10, Color("7a4bd0"))
	dust.set_anchors_preset(PRESET_TOP_RIGHT)
	dust.offset_left = -290; dust.offset_right = -30; dust.offset_top = 24; dust.offset_bottom = 76
	add_child(dust)
	UI.back(self, func() -> void:
		StoryManager.fresh = {}
		StoryManager.save_game()
		main.go("menu"))
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sc.offset_top = 96
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var mid := CenterContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	mid.add_child(v)
	dust.text = "星塵　%d" % StoryManager.stardust
	var i := 0
	for e in StoryManager.json("res://data/episodes_index.json").episodes:
		i += 1
		v.add_child(_section(i, e))
	v.add_child(_season())
	var pad := Control.new()
	pad.custom_minimum_size.y = 30
	v.add_child(pad)

func _slab(open: bool) -> StyleBoxFlat:
	if not UI.WALL:
		return UI.box(Color(1, 1, 1, 0.82 if open else 0.45), 26, 4, UI.GOLD if open else Color(1, 1, 1, 0.7))
	var s := UI.box(Color(0.10, 0.10, 0.27, 0.86 if open else 0.5), 4)
	s.border_width_left = 7
	s.border_color = UI.VIO if open else Color("4a4d78")
	return s

func _section(no: int, e: Dictionary) -> Control:
	var open: bool = StoryManager.opened(e.id) or no == 1
	var cs := StoryManager.of(e.id)
	var have := cs.filter(func(c: Dictionary) -> bool: return StoryManager.owned.has(c.id)).size()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _slab(open))
	p.mouse_filter = MOUSE_FILTER_PASS
	p.custom_minimum_size.x = 1140
	var v := VBoxContainer.new()
	p.add_child(v)
	var t := UI.label("第 %d 集　%s" % [no, "%d／%d" % [have, cs.size()] if open else "播出後公開"], 30, UI.INK if open else Color("7d6c99"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.custom_minimum_size.y = 48
	v.add_child(t)
	if open:
		var g := GridContainer.new()
		g.columns = 6
		g.add_theme_constant_override("h_separation", 12)
		v.add_child(g)
		for c in cs:
			g.add_child(_card(c))
	return p

## 集滿全季的紀念卡
func _season() -> Control:
	var c: Dictionary = StoryManager.of("all")[0]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _slab(true))
	p.mouse_filter = MOUSE_FILTER_PASS
	p.custom_minimum_size.x = 1140
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	p.add_child(h)
	h.add_child(_card(c))
	var t := UI.label("第一季紀念卡\n其他 %d 張全部收齊，就會得到" % (StoryManager.cards().size() - 1), 30, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(t)
	return p

func _card(c: Dictionary) -> Control:
	var have: bool = StoryManager.owned.has(c.id)
	var it := Control.new()
	it.custom_minimum_size = Vector2(170, 276)
	it.mouse_filter = MOUSE_FILTER_PASS
	var p := UI.card(c.id) if have else UI.pic("cards/back")
	p.modulate = Color.WHITE if have else Color(0.72, 0.68, 0.84)
	it.add_child(UI.at(p, 0, 4, 170, 227))
	it.add_child(UI.at(UI.label(c.name if have else "？？？", 20, Color.WHITE, 8, Color("7a4bd0")), -8, 234, 186, 34))
	if not have:
		it.add_child(UI.at(UI.label({"story": "過關獲得", "complete": "集滿獲得"}.get(c.src, "抽卡　%d 星" % c.stars), 23, Color.WHITE, 10, Color("4a2f9c")), 0, 172, 170, 40))
	elif StoryManager.fresh.has(c.id):
		it.add_child(UI.at(UI.label("NEW", 24, Color.WHITE, 10, Color("e8306f")), 94, 8, 76, 34))
	if have or c.src == "gacha":
		var b := UI.hot(0, 4, 170, 227, func() -> void:
			if have: _open(c)
			else: _swap(c), "pop")
		b.mouse_filter = MOUSE_FILTER_PASS
		it.add_child(b)
	return it

func _open(c: Dictionary) -> void:
	var d := UI.dialog(self, 880, 600)
	d[1].add_child(UI.at(UI.card(c.id), 34, 40, 390, 520))
	for e in [["%s　%s" % [c.kind, "★".repeat(c.stars)], 30, UI.GOLD, 50], [c.name, 40, UI.INK, 100], [c.who, 28, UI.PINK, 168]]:
		d[1].add_child(UI.at(UI.label(e[0], e[1], e[2]), 436, e[3], 424, 60))
	var t := UI.label(c.text, 29)
	t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d[1].add_child(UI.at(t, 456, 250, 380, 160))
	d[1].add_child(UI.at(UI.label("擁有 %d 張" % int(StoryManager.owned[c.id]), 25, Color("8d7aa8")), 440, 420, 410, 40))
	d[1].add_child(UI.at(UI.button("關閉", d[0].queue_free), 540, 486, 210, 72))

## 用重複卡換來的星塵，直接換想要的那一張
func _swap(c: Dictionary) -> void:
	var cost: int = StoryManager.PRICE[int(c.stars)]
	var can: bool = StoryManager.opened(c.ep) and StoryManager.stardust >= cost
	var d := UI.dialog(self, 640, 340)
	d[1].add_child(UI.at(UI.label("用 %d 星塵換這張 %d 星卡片？" % [cost, c.stars], 32), 20, 44, 600, 56))
	d[1].add_child(UI.at(UI.label("目前有 %d 星塵（抽到重複的卡片會變成星塵）" % StoryManager.stardust, 23, Color("8d7aa8")), 20, 108, 600, 50))
	d[1].add_child(UI.at(UI.button("先不要", d[0].queue_free, Color("9a8fd8")), 60, 214, 240, 78))
	var b := UI.button("兌換", func() -> void:
		StoryManager.stardust -= cost
		StoryManager.add_card(c.id)
		StoryManager.save_game()
		Au.sfx("get")
		main.go("album"))
	b.disabled = not can
	d[1].add_child(UI.at(b, 340, 214, 240, 78))
