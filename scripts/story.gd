extends Control
## 劇情播放器：讀 data/episodes/*.json（由 story/*.txt 轉出）

const UI := preload("res://scripts/ui.gd")
const Dancer := preload("res://scripts/dancer.gd")
const Summon := preload("res://scripts/summon.gd")
const CPS := 30.0
# 說話的人對應的立繪開頭，用來讓說話的人變亮
const WHO := {"小奏": "kanade", "璃音": "rion", "里歐": "rion", "嗶啵": "pipo", "莉莉絲": "lilith", "？？？": "lilith", "蜜兒": "mieru", "小凪": "nagi", "黑桃": "spade", "小萌": "moe", "小芽": "mei", "阿鈴": "suzu", "神樂鈴": "suzu", "悠悠": "yu", "紗羅": "sara", "大姊姊": "sara"}
const NAME_COL := {"小奏": Color("d64f9b"), "璃音": Color("3f74c9"), "嗶啵": Color("e0679a"), "莉莉絲": Color("b0263d"), "蜜兒": Color("d97a14"), "小凪": Color("3c93bd"), "黑桃": Color("4a4258"), "里歐": Color("2456b8"), "小萌": Color("ee5f93"), "小芽": Color("2fa98a"), "小萌＆小芽": Color("c56bc0"), "悠悠": Color("5c8a4a"), "紗羅": Color("7a5bc0"), "阿鈴": Color("cc4a2e"), "神樂鈴": Color("cc4a2e"), "大姊姊": Color("7a5bc0"), "新聞主播": Color("5a6b8c"), "全員": Color("e0679a"), "神秘總製作人": Color("3a3f6e")}
const REAL := {"小奏": "kself", "璃音": "rself"}      # 沒有濾鏡的樣子

var main: Control
var args: Dictionary
var ep: Dictionary
var nodes: Dictionary
var cur := ""
var typing := false
var wait_tap := false
var in_choice := false
var hold := false                # 演出中，暫時不收點擊
var auto := false
var auto_t := 0.0
var secret_seen := false

var world: Control
var bg: TextureRect
var bg2: TextureRect
var layer: Control
var pose_info: Dictionary = {}
var slots: Dictionary = {}       # left/center/right（人）、pet/pet2（飛在上面的吉祥物） → {rect, art, anim, t}
var prop: TextureRect
var danmaku: Control
var dbox: Control
var frame: Control               # 節目牆風格的對話框
var accent := Color("6a6f9c")
var name_plate: PanelContainer
var name_label: Label
var text: RichTextLabel
var nxt: TextureRect
var choices: VBoxContainer
var place: PanelContainer
var place_label: Label
var bar: HBoxContainer
var auto_btn: Button
var flash: ColorRect
var dim: ColorRect                # 停電時整個場景變暗
var rain: Control
var lineup: Control              # 十個人一起站在台上
var crew: Array = []
var tw: Tween
var clock := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	world = UI.full(Control.new())
	world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(world)
	bg = UI.full(UI.pic("", true))
	bg2 = UI.full(UI.pic("", true))
	bg2.modulate.a = 0.0
	layer = UI.full(Control.new())
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	layer.offset_bottom = -96.0      # 對話框下面不露出腳
	world.add_child(bg)
	world.add_child(bg2)
	world.add_child(layer)
	for s in ["left", "right", "center", "pet", "pet2"]:
		var r := UI.pic("")
		r.modulate.a = 0.0
		layer.add_child(r)
		slots[s] = {"rect": r, "art": "", "anim": "", "t": 0.0, "show": false}
	rain = UI.full(Control.new())
	rain.mouse_filter = MOUSE_FILTER_IGNORE
	rain.visible = false
	rain.draw.connect(_draw_rain)
	world.add_child(rain)
	world.move_child(rain, 2)        # 在背景前面、人物後面
	dim = ColorRect.new()
	dim.color = Color(0.015, 0.02, 0.08)
	dim.modulate.a = 0.0
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(UI.full(dim))
	prop = UI.pic("")
	prop.modulate.a = 0.0
	prop.set_anchors_preset(PRESET_CENTER)
	prop.offset_left = -170; prop.offset_right = 170; prop.offset_top = -300; prop.offset_bottom = 40
	add_child(prop)
	danmaku = UI.full(Control.new())
	danmaku.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(danmaku)
	_build_box()
	flash = ColorRect.new()
	flash.color = Color.WHITE
	flash.modulate.a = 0.0
	flash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(UI.full(flash))
	dbox.modulate.a = 0.0
	pose_info = StoryManager.json("res://data/dance.json")
	ep = StoryManager.json("res://data/episodes/%s.json" % args.ep)
	nodes = ep.get("nodes", {})
	var start: String = args.get("node", "")
	StoryManager.ep_id = args.ep
	Au.preload_music("school")
	if start != "" and nodes.has(start):
		_restore(start)
	await get_tree().create_timer(0.25).timeout
	run(start if start != "" and nodes.has(start) else str(ep.start_node))

func _build_box() -> void:
	dbox = Control.new()
	dbox.mouse_filter = MOUSE_FILTER_IGNORE
	dbox.set_anchors_preset(PRESET_CENTER_BOTTOM)
	dbox.offset_left = -600; dbox.offset_right = 600; dbox.offset_top = -224; dbox.offset_bottom = -6
	add_child(dbox)
	if UI.WALL:
		var f := UI.full(Control.new())
		f.mouse_filter = MOUSE_FILTER_IGNORE
		f.draw.connect(func() -> void:
			f.draw_style_box(UI.box(Color(0.045, 0.04, 0.14, 0.93), 8, 2, Color(1, 1, 1, 0.34), 10), Rect2(0, 14, f.size.x, f.size.y - 20))
			f.draw_rect(Rect2(0, 14, 9, f.size.y - 20), accent))
		frame = f
		dbox.add_child(f)
	else:
		var f := UI.pic("ui/dialog")
		f.stretch_mode = TextureRect.STRETCH_SCALE
		dbox.add_child(UI.full(f))
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("normal_font_size", 31)
	text.add_theme_color_override("default_color", UI.ink(UI.INK))
	if UI.WALL: text.add_theme_font_override("normal_font", UI.body())
	text.add_theme_constant_override("line_separation", 5)
	UI.at(text, 50 if UI.WALL else 98, 54, 1100 if UI.WALL else 1004, 134)
	dbox.add_child(text)
	name_plate = PanelContainer.new()
	name_plate.mouse_filter = MOUSE_FILTER_IGNORE
	name_label = UI.label("", 27, Color.WHITE)
	name_plate.add_child(name_label)
	name_plate.position = Vector2(34, -10) if UI.WALL else Vector2(118, -14)
	dbox.add_child(name_plate)
	nxt = UI.pic("ui/ico_star")
	UI.at(nxt, 1078, 158, 38, 38)
	dbox.add_child(nxt)
	choices = VBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation", 20)
	choices.set_anchors_preset(PRESET_CENTER)
	choices.offset_left = -470; choices.offset_right = 470; choices.offset_top = -290; choices.offset_bottom = 120
	choices.visible = false
	add_child(choices)
	place = PanelContainer.new()
	place.mouse_filter = MOUSE_FILTER_IGNORE
	place.add_theme_stylebox_override("panel", UI.box(Color(UI.NAVY, 0.80), 4, 2, Color(1, 1, 1, 0.3)) if UI.WALL else UI.box(Color(0.29, 0.16, 0.42, 0.72), 22, 3, Color(1, 1, 1, 0.7)))
	place_label = UI.label("", 24, Color.WHITE)
	place.add_child(place_label)
	place.position = Vector2(22, 20)
	place.modulate.a = 0.0
	add_child(place)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_preset(PRESET_TOP_RIGHT)
	bar.grow_horizontal = GROW_DIRECTION_BEGIN
	bar.offset_top = 16
	bar.offset_right = -18
	add_child(bar)
	bar.offset_right = -18 - UI.inset(self)
	auto_btn = UI.button("自動", _toggle_auto, Color("9a8fd8"), 22)
	bar.add_child(auto_btn)
	bar.add_child(UI.button("跳過", _skip, Color("9a8fd8"), 22))
	bar.add_child(UI.button("離開", _leave, Color("9a8fd8"), 22))

# ---------- 流程 ----------
func run(id: String) -> void:
	while true:
		if id == "" or not nodes.has(id):
			finish()
			return
		cur = id
		var n: Dictionary = nodes[id]
		id = str(n.get("next", ""))
		match str(n.type):
			"bg":
				_bg("bg/" + n.bg_id)
				StoryManager.node_id = cur
				StoryManager.save_game()
			"cg":
				_hide_all()
				_bg("cg/" + n.cg_id)
			"place": _place(n.text)
			"char": _char(n)
			"transform": await _transform(n)
			"prop": _prop(n)
			"flag": StoryManager.flags[n.key] = n.value
			"audio":
				if n.channel == "bgm": Au.play(n.audio_id, float(n.vol))
				else: Au.sfx(n.audio_id)
			"fx": _fx(n)
			"dim": create_tween().tween_property(dim, "modulate:a", float(n.a), 0.12 if float(n.a) > dim.modulate.a else 0.8)
			"rain": rain.visible = n.on
			"danmaku": _danmaku(n.messages)
			"glitch": await _glitch()
			"lineup": _lineup(n.on)
			"fin": await _fin(n)
			"title": await _title(n)
			"secret": await _secret(n)
			"card": await _cards(n.cards)
			"say":
				_say(n)
				return
			"choice":
				_choice(n)
				return
			"branch": id = _branch(n)
			"live":
				StoryManager.node_id = str(n.next)
				StoryManager.save_game()
				main.go("live", {"song": n.song_id, "stage": n.stage_id, "diff": n.difficulty, "mode": "story", "ep": args.ep, "node": n.next, "goal": _goal(str(n.next))})
				return
			"end":
				finish()
				return
		if not is_inside_tree():
			return

## 這集的隱藏花絮要幾 % 才看得到
func _goal(id: String) -> float:
	while nodes.has(id):
		if nodes[id].type == "branch" and nodes[id].has("min_rating"):
			return float(nodes[id].min_rating)
		if nodes[id].type in ["branch", "live"]:
			return 0.0                 # 這首歌沒有花絮門檻
		id = str(nodes[id].get("next", ""))
	return 85.0

func _branch(n: Dictionary) -> String:
	if n.rule == "s1_ending":
		var e := StoryManager.evaluate_season1_ending()
		StoryManager.saw_ending(e)
		return n.route_a_next if e == "A" else n.route_b_next
	var L := StoryManager.last_live
	var ok: bool = float(L.get("rating", 0)) >= float(n.min_rating) and (n.need == "" or bool(L.get(n.need, false)))
	return n.true_next if ok else n.false_next

func finish() -> void:
	StoryManager.clear_episode(args.ep, float(StoryManager.last_live.get("rating", 0)), secret_seen)
	StoryManager.node_id = ""
	StoryManager.save_game()
	main.go("episodes", {"done": args.ep})

func _leave() -> void:
	if in_choice or hold: pass
	var d := UI.dialog(self, 620, 300)
	d[1].add_child(UI.at(UI.label("要先離開嗎？\n進度會存在這個場景的開頭", 32), 30, 34, 560, 120))
	d[1].add_child(UI.at(UI.button("繼續看", d[0].queue_free, Color("9a8fd8")), 60, 190, 230, 72))
	d[1].add_child(UI.at(UI.button("離開", func() -> void: main.go("menu")), 330, 190, 230, 72))

func _toggle_auto() -> void:
	auto = not auto
	auto_t = 0.0
	auto_btn.text = "自動中" if auto else "自動"

## 跳到下一個選項、LIVE、得卡或本集結尾
func _skip() -> void:
	if in_choice or hold:
		return
	if tw: tw.kill()
	prop.visible = false      # 跳過劇情時直接收掉道具
	typing = false
	wait_tap = false
	var id: String = nodes[cur].get("next", "")
	while nodes.has(id):
		var n: Dictionary = nodes[id]
		if n.type in ["choice", "live", "card", "secret", "end", "title", "fin"]:
			break
		match str(n.type):
			"bg": _bg("bg/" + n.bg_id)
			"cg": _bg("cg/" + n.cg_id)
			"char": _char(n, true)
			"transform": _set_art(slots[n.slot], n.slot, n.art, true)
			"place": place_label.text = n.text
			"lineup": _lineup(n.on)
			"flag": StoryManager.flags[n.key] = n.value
			"dim": dim.modulate.a = float(n.a)
			"rain": rain.visible = n.on
			"audio":
				if n.channel == "bgm": Au.play(n.audio_id, float(n.vol))
			"branch":
				id = _branch(n)
				continue
		id = str(n.get("next", ""))
	run(id)

## 從中間接回來：把前面的背景、音樂、立繪補回現在的樣子
func _restore(to: String) -> void:
	for id in nodes:
		if id == to:
			break
		var n: Dictionary = nodes[id]
		match str(n.type):
			"bg": bg.texture = UI.tex("bg/" + n.bg_id)
			"char": _char(n, true)
			"transform": _set_art(slots[n.slot], n.slot, n.art, true)
			"place": place_label.text = n.text
			"dim": dim.modulate.a = float(n.a)
			"rain": rain.visible = n.on
			"audio":
				if n.channel == "bgm" and nodes[to].type != "char": Au.play(n.audio_id, float(n.vol))
	if bg.texture == null:
		bg.texture = UI.tex("bg/hallway")

# ---------- 點擊 ----------
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
		tap()

func tap() -> void:
	if in_choice or hold:
		return
	if typing:
		if tw: tw.kill()
		text.visible_ratio = 1.0
		_typed()
	elif wait_tap:
		wait_tap = false
		Au.sfx("type")
		run(str(nodes[cur].get("next", "")))

func _process(d: float) -> void:
	clock += d
	nxt.position.y = 156 + sin(clock * 5.0) * 5.0
	nxt.rotation = clock * 0.8
	nxt.pivot_offset = nxt.size / 2.0
	nxt.visible = wait_tap
	if auto and wait_tap:
		auto_t += d
		if auto_t > 1.0 + text.get_total_character_count() * 0.055:
			auto_t = 0.0
			tap()
	for s in slots:
		_pose(s, slots[s], d)
	if rain.visible: rain.queue_redraw()
	for i in crew.size():
		crew[i].dance(Au.beat() + (i * 3) % 4, d)

# ---------- 對話 ----------
# 網頁版會在「中文 空格 數字」的空格硬換行，長句會因此擠出對話框，所以顯示時拿掉這種空格
static var _gap: RegEx
func _fill(t: String) -> String:
	var L := StoryManager.last_live
	if _gap == null: _gap = RegEx.create_from_string("(?<=[\\x{3000}-\\x{9fff}\\x{ff00}-\\x{ffef}]) (?=[0-9A-Za-z])|(?<=[0-9A-Za-z%]) (?=[\\x{3000}-\\x{9fff}])")
	return _gap.sub(t.replace("{rating}", str(int(round(float(L.get("rating", 88)))))).replace("{team}", str(StoryManager.flags.get("team", "星光閃電"))), "", true)

func _say(n: Dictionary) -> void:
	var who: String = n.speaker
	dbox.modulate.a = 1.0
	name_plate.visible = who != ""
	accent = NAME_COL.get(who, Color("8c78b8")) if who != "" else Color("6a6f9c")
	if frame: frame.queue_redraw()
	if who != "":
		name_label.text = who
		name_plate.add_theme_stylebox_override("panel", UI.box(NAME_COL.get(who, Color("8c78b8")), 4 if UI.WALL else 18, 0 if UI.WALL else 4, Color.WHITE, 5))
		name_plate.reset_size()
	text.text = _fill(n.text)
	text.add_theme_color_override("default_color", UI.ink(UI.INK) if who != "" else (Color("c3c9f2") if UI.WALL else Color("6c5a8c")))
	var keys: Array = Array(who.split("＆")).map(func(x: String) -> String: return WHO.get(x, "-"))
	for x in who.split("＆"):
		if REAL.has(x): keys.append(REAL[x])
	var mine := func(a: String) -> bool: return keys.any(func(x: String) -> bool: return a.begins_with(x))
	var found := false
	for s in slots.values():
		found = found or (s.show and mine.call(s.art))
	for s in slots.values():
		if s.show:
			var on: bool = not found or mine.call(s.art)
			create_tween().tween_property(s.rect, "self_modulate", Color.WHITE if on else Color(0.84, 0.81, 0.9), 0.18)
			if on and found:
				s.t = 0.0
				if s.anim == "": s.anim = "talk"
	text.visible_ratio = 0.0
	typing = true
	wait_tap = false
	auto_t = 0.0
	if tw: tw.kill()
	tw = create_tween()
	tw.tween_property(text, "visible_ratio", 1.0, maxf(0.15, n.text.length() / CPS))
	tw.tween_callback(_typed)

func _typed() -> void:
	typing = false
	wait_tap = true

func _choice(n: Dictionary) -> void:
	in_choice = true
	wait_tap = false
	dbox.modulate.a = 1.0
	name_plate.visible = false
	accent = Color("ffd27a")
	if frame: frame.queue_redraw()
	text.visible_ratio = 1.0
	text.text = _fill(n.prompt)
	Au.sfx("ding", 0.6)
	for c in choices.get_children():
		c.queue_free()
	for i in n.options.size():
		var o: Dictionary = n.options[i]
		var b := UI.button(o.label, func() -> void: _pick(o), [Color("ff6fae"), Color("5b8def"), Color("35b59b")][i], 32)
		b.custom_minimum_size = Vector2(940, 96)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # 長選項自動換成兩行
		choices.add_child(b)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.12 * i + 0.1)
	choices.visible = true

func _pick(o: Dictionary) -> void:
	if not in_choice:
		return
	in_choice = false
	Au.sfx("confirm")
	choices.visible = false
	StoryManager.choose(args.ep, cur, o.effects)
	StoryManager.save_game()
	var names := {"genki": ["元氣度", Color("ff6fae")], "sync": ["默契度", Color("5b8def")], "surprise": ["驚喜度", Color("f0a020")]}
	for k in o.effects:
		var l := UI.label("%s ＋%d" % [names[k][0], o.effects[k]], 40, names[k][1], 12)
		add_child(UI.at(l, size.x / 2 - 200, 250, 400, 70))
		UI.pop(l)
		var t := create_tween()
		t.tween_property(l, "position:y", 180.0, 1.3)
		t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.9)
		t.tween_callback(l.queue_free)
	run(str(o.next))

# ---------- 背景與立繪 ----------
func _bg(p: String) -> void:
	for c in danmaku.get_children():      # 換場景時把彈幕清掉
		c.queue_free()
	bg2.texture = bg.texture
	bg2.modulate.a = 1.0 if bg.texture else 0.0
	bg.texture = UI.tex(p)
	create_tween().tween_property(bg2, "modulate:a", 0.0, 0.45)

func _place(t: String) -> void:
	place_label.text = t
	place.reset_size()
	place.modulate.a = 0.0
	var px := 22.0 + UI.inset(self)
	place.position.x = px - 82
	var k := create_tween().set_parallel()
	k.tween_property(place, "modulate:a", 1.0, 0.4)
	k.tween_property(place, "position:x", px, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _hide_all() -> void:
	for s in slots.values():
		s.show = false
		create_tween().tween_property(s.rect, "modulate:a", 0.0, 0.2)

func _is_pet(a: String) -> bool:
	return a.begins_with("pipo") or a.begins_with("spade")

func _set_art(s: Dictionary, slot: String, art: String, instant := false) -> void:
	var r: TextureRect = s.rect
	var was: bool = s.show
	s.art = art
	s.show = true
	r.texture = UI.tex("chars/" + art)
	r.self_modulate = Color.WHITE
	if was or instant:
		r.modulate.a = 1.0
	else:
		create_tween().tween_property(r, "modulate:a", 1.0, 0.25)
	if art.begins_with("spade") or art.begins_with("pipo"):
		layer.move_child(r, -1)

func _char(n: Dictionary, instant := false) -> void:
	if n.get("hide", false):
		for k in slots if n.slot == "all" else [n.slot]:
			slots[k].show = false
			slots[k].art = ""
			if instant: slots[k].rect.modulate.a = 0.0
			else: create_tween().tween_property(slots[k].rect, "modulate:a", 0.0, 0.2)
		return
	var s: Dictionary = slots[n.slot]
	_set_art(s, n.slot, n.art, instant)
	s.anim = n.anim
	s.t = 0.0

func _pose(slot: String, s: Dictionary, d: float) -> void:
	var r: TextureRect = s.rect
	if r.texture == null:
		return
	s.t += d
	var t: float = s.t
	var pet := _is_pet(s.art) if s.art != "" else r.size.y < 400
	var info: Array = pose_info.get(s.art, [1.0, 0.0, 0.0])
	var high := slot.begins_with("pet")          # 三個人都在台上時，吉祥物飛在上面
	var h: float = (210.0 if high else 300.0) if pet else 800.0 * info[0]
	var w: float = h * r.texture.get_width() / r.texture.get_height()
	r.size = Vector2(w, h)
	r.pivot_offset = Vector2(w / 2, h if not pet else h / 2)
	var spread := minf(size.x * 0.27, 420.0)
	var x: float = size.x / 2.0 + {"left": -spread, "center": 0.0, "right": spread, "pet": spread * 0.52, "pet2": -spread * 0.52}[slot]
	var y: float = (64.0 if high else 176.0) if pet else 846.0 - h - 800.0 * info[1]
	x -= info[2] * w
	var sc := Vector2.ONE
	var rot := 0.0
	if pet:
		y += sin(clock * 2.6 + x) * 12.0
	else:
		sc.y = 1.0 + sin(clock * 1.9 + x) * 0.0035
	match s.anim:
		"bounce", "talk":
			var k := 1.0 if s.anim == "bounce" else 0.3
			if t < 0.4:
				y -= absf(sin(t / 0.4 * PI)) * 26.0 * k
		"jump":
			if t < 1.0:
				y -= absf(sin(t * TAU)) * 60.0
		"shiver":
			if t < 0.7:
				x += sin(t * 70.0) * 7.0 * (1.0 - t / 0.7)
		"fly":
			var k := clampf(1.0 - t / 0.5, 0.0, 1.0)
			x += k * k * 380.0
			rot = k * 1.4
		"spin":
			if t < 1.4:
				sc.x = cos(t / 1.4 * TAU * 2.0)
				rot = sin(t * 12.0) * 0.09
	r.position = Vector2(x - w / 2, y)
	r.scale = sc
	r.rotation = rot

func _transform(n: Dictionary) -> void:
	hold = true
	_glow(Color(1, 0.9, 1), 0.9, 0.5)
	await get_tree().create_timer(0.5).timeout
	_set_art(slots[n.slot], n.slot, n.art, true)
	slots[n.slot].anim = "bounce"
	slots[n.slot].t = 0.0
	_burst(Vector2(size.x / 2, 330), 34)
	await get_tree().create_timer(0.5).timeout
	hold = false

func _prop(n: Dictionary) -> void:
	if n.get("hide", false):
		create_tween().tween_property(prop, "modulate:a", 0.0, 0.2)
		return
	prop.visible = true
	prop.texture = UI.tex("props/" + n.prop_id)
	UI.pop(prop, 0.4)
	_burst(Vector2(size.x / 2, 230), 14)

# ---------- 特效 ----------
func _draw_rain() -> void:
	var k := maxf(size.x / 1600.0, size.y / 900.0)      # 客廳背景圖上兩片窗戶的位置：只有窗外在下雨
	var o := (size - Vector2(1600, 900) * k) / 2.0
	var L := PackedVector2Array()
	for r in [Rect2(1110, 140, 142, 315), Rect2(1280, 122, 152, 333)]:
		for i in 34:
			var v := 620.0 + fposmod(i * 37.7, 380.0)
			var y: float = r.position.y + fposmod(i * 131.3 + clock * v, r.size.y - 26.0)
			var x: float = r.position.x + 8.0 + fposmod(i * 71.9 - clock * 60.0 + 4000.0, r.size.x - 10.0)
			L.append(o + Vector2(x, y) * k)
			L.append(o + Vector2(x - 7.0, y + 26.0) * k)
	rain.draw_multiline(L, Color(0.78, 0.88, 1.0, 0.5), 2.0)

func _glow(c: Color, a: float, d: float) -> void:
	flash.color = c
	if StoryManager.soft_flash: a *= 0.35
	var t := create_tween()
	t.tween_property(flash, "modulate:a", a, d * 0.5)
	t.tween_property(flash, "modulate:a", 0.0, d)

func _fx(n: Dictionary) -> void:
	if n.fx == "flash":
		_glow(Color.WHITE, 1.0 if n.long else 0.75, 0.9 if n.long else 0.28)
	else:
		var t := create_tween()
		for i in 7:
			t.tween_property(world, "position", Vector2(randf_range(-14, 14), randf_range(-10, 10)) * (1.0 - i / 7.0), 0.045)
		t.tween_property(world, "position", Vector2.ZERO, 0.04)

func _burst(p: Vector2, n: int) -> void:
	for i in n:
		var s := UI.pic(["ui/ico_star", "ui/ico_note", "ui/ico_heart"][i % 3])
		var z := randf_range(26, 58)
		UI.at(s, p.x - z / 2, p.y - z / 2, z, z)
		add_child(s)
		var a := randf() * TAU
		var t := create_tween().set_parallel()
		t.tween_property(s, "position", s.position + Vector2.from_angle(a) * randf_range(150, 460), randf_range(0.7, 1.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(s, "rotation", randf_range(-4, 4), 1.1)
		t.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.55)
		t.chain().tween_callback(s.queue_free)

func _danmaku(m: Array) -> void:
	for i in m.size() * 3:
		var l := UI.label(_fill(m[i % m.size()]), 30 + (i * 7) % 12, [Color("ff5fa2"), Color("7a5be0"), Color("1f9fd0")][i % 3], 9)
		l.position = Vector2(size.x + 40 + (i * 271) % 1100, 80 + (i % 7) * 52)
		danmaku.add_child(l)
		var t := create_tween()
		t.tween_property(l, "position:x", -700.0, 5.0 + (i * 13) % 9 * 0.2)
		t.tween_callback(l.queue_free)
	Au.sfx("pop")

## 濾鏡跳電：畫面像壞掉的電視一樣閃幾下
func _glitch() -> void:
	hold = true
	var c := UI.full(Control.new())
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	var soft: float = 0.45 if StoryManager.soft_flash else 1.0
	c.draw.connect(func() -> void:
		for i in 26:
			var y := randf() * c.size.y
			var h := randf_range(3, 46)
			c.draw_rect(Rect2(randf_range(-60, 60), y, c.size.x, h), Color([Color("ff3fa0"), Color("3fe0ff"), Color.WHITE, Color("1a0a30")][i % 4], randf_range(0.10, 0.5) * soft))
		for i in 260:
			c.draw_rect(Rect2(randf() * c.size.x, randf() * c.size.y, randf_range(4, 26), 3), Color(1, 1, 1, randf() * 0.7 * soft)))
	for i in 9:
		c.queue_redraw()
		c.visible = i % 4 != 3
		world.position = Vector2(randf_range(-16, 16), 0)
		await get_tree().create_timer(0.08).timeout
	world.position = Vector2.ZERO
	c.queue_free()
	hold = false

## 十位偶像一起站在台上
func _lineup(on: bool) -> void:
	if not on:
		if lineup:
			var l := lineup
			lineup = null
			crew = []
			var t := create_tween()
			t.tween_property(l, "modulate:a", 0.0, 0.3)
			t.tween_callback(l.queue_free)
		return
	if lineup:
		return
	for c in danmaku.get_children():
		c.queue_free()
	lineup = UI.full(Control.new())
	lineup.mouse_filter = MOUSE_FILTER_IGNORE
	world.add_child(lineup)
	var W := minf(size.x, 1500.0)
	for e in [["moe", -0.415, 0], ["mei", 0.415, 0], ["yu", -0.27, 0], ["suzu", 0.27, 0], ["mieru", -0.09, 0], ["nagi", 0.09, 0], ["lilith", -0.345, 1], ["sara", 0.345, 1], ["rself", 0.115, 1], ["kself", -0.115, 1]]:
		var k := Dancer.new()
		k.setup(Dancer.SETS[e[0]])
		k.tall = 430.0 if e[2] else 372.0
		k.energy = 0.9
		k.position = Vector2(size.x / 2 + W * e[1], size.y - (196.0 if e[2] else 262.0))
		if not e[2]: k.tint = Color(0.9, 0.9, 1.0)
		lineup.add_child(k)
		crew.append(k)
	create_tween().tween_property(lineup, "modulate:a", 1.0, 0.4).from(0.0)
	_burst(Vector2(size.x / 2, 300), 30)

## 結局與「第一季 完」的大字
func _fin(n: Dictionary) -> void:
	hold = true
	if tw: tw.kill()
	create_tween().tween_property(dbox, "modulate:a", 0.0, 0.3)
	place.modulate.a = 0.0
	var c := UI.full(Control.new())
	add_child(c)
	var sh := ColorRect.new()
	sh.color = Color(0.03, 0.02, 0.12, 0.34)
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	c.add_child(UI.full(sh))
	var band := Panel.new()
	band.mouse_filter = MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.04, 0.17, 0.80), 0, 0))
	band.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
	band.offset_top = 10; band.offset_bottom = 232
	c.add_child(band)
	var a := UI.label(n.text, 78, Color("fff0b8"), 20, Color("7a3fc0"))
	a.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	a.offset_top = 24; a.offset_bottom = 134
	band.add_child(a)
	var b := UI.label(n.sub, 36, Color.WHITE)
	b.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	b.offset_top = 140; b.offset_bottom = 200
	band.add_child(b)
	if n.text.begins_with("第一季") and str(StoryManager.flags.get("endings", "")).length() == 1:
		var h := UI.label("再看一次第 10 集，就能看到另一個結局喔！", 27, Color("ffe066"), 9, Color("3a2a70"))
		h.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
		h.offset_top = 240; h.offset_bottom = 288
		c.add_child(h)
	band.modulate.a = 0.0
	create_tween().tween_property(band, "modulate:a", 1.0, 0.8)
	Au.sfx("harp", 0.8)
	_burst(Vector2(size.x / 2, 260), 40)
	await _tap_wait(c, 2.2)
	create_tween().tween_property(c, "modulate:a", 0.0, 0.5)
	await get_tree().create_timer(0.5).timeout
	c.queue_free()
	hold = false

# ---------- 大畫面演出 ----------
func _tap_wait(c: Control, least := 0.8) -> void:
	await get_tree().create_timer(least).timeout
	var h := UI.label("點一下繼續", 26, Color.WHITE, 8, Color("7a4bd0"))
	h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	h.offset_top = -64
	h.offset_bottom = -20
	c.add_child(h)
	var done := [false]
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: done[0] = true)
	c.add_child(UI.full(b))
	while not done[0]:
		if auto or Au.fake:
			await get_tree().create_timer(1.4 if auto else 0.05).timeout
			break
		await get_tree().process_frame

func _title(n: Dictionary) -> void:
	hold = true
	var c := UI.full(Control.new())
	add_child(c)
	c.add_child(UI.full(UI.pic("bg/stage_studio", true)))
	var k := UI.pic("chars/" + ["kanade_d1", "kanade_d4", "kanade_d8"][(int(n.no) - 1) % 3])
	c.add_child(k)
	UI.at(k, size.x * 0.5 + 60, 30, 440, 780)
	k.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(k, "modulate:a", 1.0, 0.4)
	t.tween_property(k, "position:x", size.x * 0.5 + 130, 0.7).from(size.x * 0.5 + 420).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var lg := UI.logo()
	UI.at(lg, size.x * 0.5 - 590, 110 if StoryManager.title_id == 0 else 40, 700, 180 if StoryManager.title_id == 0 else 280)
	c.add_child(lg)
	UI.pop(lg, 0.5)
	var no := PanelContainer.new()
	no.add_theme_stylebox_override("panel", UI.box(UI.PINK, 26, 5, Color.WHITE, 8))
	no.add_child(UI.label("第 %d 集" % n.no, 40, Color.WHITE))
	no.position = Vector2(size.x * 0.5 - 540, 330)
	c.add_child(no)
	var tl := UI.label(n.text, 54, Color.WHITE, 18, Color("7a4bd0"))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.add_theme_font_size_override("font_size", 54 if n.text.length() < 12 else 44)
	UI.at(tl, size.x * 0.5 - 540, 420, 760, 90)
	c.add_child(tl)
	for i in 5:   # 飛出來的卡片
		var cd := UI.pic("props/star_card")
		UI.at(cd, size.x * 0.5 + 280, 330, 110, 140)
		c.add_child(cd)
		c.move_child(cd, 1)
		var q := create_tween().set_parallel()
		q.tween_property(cd, "position", Vector2(size.x * 0.5 + 40 + i * 115, 60 + absf(i - 2.0) * 55), 0.9).set_delay(0.3 + i * 0.07).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		q.tween_property(cd, "rotation", (i - 2) * 0.22, 0.9).set_delay(0.3 + i * 0.07)
	Au.sfx("transform", 0.6)
	move_child(c, -1)
	await _tap_wait(c, 1.6)
	create_tween().tween_property(c, "modulate:a", 0.0, 0.35)
	await get_tree().create_timer(0.36).timeout
	c.queue_free()
	hold = false

func _secret(n: Dictionary) -> void:
	hold = true
	secret_seen = true
	var d := UI.dialog(self, 760, 300)
	d[1].add_child(UI.at(UI.label("隱藏花絮解鎖！" if args.ep != "e10" else "還沒結束喔！", 38, UI.PINK), 30, 40, 700, 60))
	d[1].add_child(UI.at(UI.label(n.text, 46), 30, 112, 700, 70))
	d[1].add_child(UI.at(UI.label(n.get("sub", "") if n.get("sub", "") != "" else "收視率達到目標才看得到喔", 25, Color("8d7aa8")), 30, 196, 700, 50))
	Au.sfx("get")
	_burst(size / 2, 20)
	await _tap_wait(d[0], 0.8)
	d[0].queue_free()
	hold = false

func _cards(ids: Array) -> void:
	hold = true
	for id in ids:
		var is_new := StoryManager.add_card(id)
		await show_card(self, StoryManager.card(id), is_new)
	StoryManager.save_game()
	hold = false

## 得到卡片的演出（抽卡也用這個）
func show_card(parent: Control, c: Dictionary, is_new: bool) -> void:
	if int(c.stars) >= 4:                    # 四、五星：專屬特寫
		var sp: Control = Summon.new()
		parent.add_child(UI.full(sp))
		await sp.special(c, is_new)
		if is_instance_valid(sp) and sp.is_inside_tree():
			await _tap_wait(sp, 0.1)
			sp.queue_free()
		return
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.08, 0.36, 0.78)
	parent.add_child(UI.full(dim))
	var W := parent.size.x
	var ray := UI.pic("ui/burst")
	UI.at(ray, W / 2 - 440, -110, 880, 880)
	ray.pivot_offset = Vector2(440, 440)
	ray.modulate.a = 0.55
	dim.add_child(ray)
	ray.create_tween().set_loops().tween_property(ray, "rotation", TAU, 24.0).from(0.0)
	# 先看到卡背飛進來，再翻到正面；4、5 星翻面前卡背會發出銀光、金光
	var st := int(c.stars)
	ray.self_modulate = Color("ffd860") if st == 5 else (Color("dfe8ff") if st == 4 else Color.WHITE)
	ray.modulate.a = 0.0
	var k := UI.pic("cards/back")
	UI.at(k, W / 2 - 171, 56, 342, 456)
	dim.add_child(k)
	k.pivot_offset = k.size / 2
	var wait := 0.3 + 0.22 * maxi(0, st - 3)
	var t := k.create_tween()
	t.tween_property(k, "scale", Vector2.ONE, 0.32).from(Vector2(0.3, 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(k, "rotation", 0.0, 0.32).from(-0.5)
	t.parallel().tween_property(ray, "modulate:a", 0.95 if st >= 4 else 0.55, 0.4)
	for i in (st - 3) * 3:
		t.tween_property(k, "rotation", 0.035 * (1 if i % 2 else -1), 0.05)
	t.tween_property(k, "rotation", 0.0, 0.05)
	t.tween_interval(wait - 0.1)
	t.tween_property(k, "scale", Vector2(0.02, 1.06), 0.13)
	t.tween_callback(func() -> void:
		k.texture = UI.tex("cards/" + c.id)
		k.material = UI.foil(st, c.id)
		Au.sfx("get")
		if st >= 4: _dust(dim, Vector2(W / 2, 284), st))
	t.tween_property(k, "scale", Vector2(1.08, 1.08), 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(k, "scale", Vector2.ONE, 0.12)
	Au.sfx("flip", 0.6)
	await t.finished
	if not is_instance_valid(dim) or not dim.is_inside_tree():
		return
	dim.add_child(UI.at(UI.label("%s《%s》" % [c.kind, c.name], 40, Color.WHITE, 12, Color("7a4bd0")), W / 2 - 500, 524, 1000, 56))
	dim.add_child(UI.at(UI.label("%s　%s" % [c.who, "新卡片！" if is_new else "已擁有，換成星塵 ＋%d" % StoryManager.DUST[int(c.stars)]], 28, Color("ffe9a8"), 8, Color("5b2f8f")), W / 2 - 500, 584, 1000, 44))
	await _tap_wait(dim, 0.4)
	dim.queue_free()

## 翻出 4、5 星時灑出的銀粉、金粉
func _dust(p: Control, at: Vector2, st: int) -> void:
	for i in 46:
		var s := UI.pic("ui/ico_star")
		var z := randf_range(8, 30)
		UI.at(s, at.x - z / 2, at.y - z / 2, z, z)
		s.modulate = (Color(1.0, 0.82, 0.32) if i % 3 else Color(1.0, 0.96, 0.75)) if st == 5 else (Color(0.86, 0.92, 1.0) if i % 3 else Color.WHITE)
		p.add_child(s)
		var v := Vector2.from_angle(randf() * TAU) * randf_range(190, 560) * Vector2(1.0, 0.7)
		var d := randf_range(0.9, 1.7)
		var t := s.create_tween().set_parallel()
		t.tween_property(s, "position", s.position + v + Vector2(0, 130), d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(s, "rotation", randf_range(-5, 5), d)
		t.tween_property(s, "modulate:a", 0.0, d * 0.5).set_delay(d * 0.5)
		t.chain().tween_callback(s.queue_free)
