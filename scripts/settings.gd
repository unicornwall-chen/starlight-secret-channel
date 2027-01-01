extends Control
const UI := preload("res://scripts/ui.gd")
var main: Control
var args: Dictionary
var fl: Button

func _ready() -> void:
	Au.play("theme", 0.7)
	UI.soft(self)
	UI.back(self, func() -> void:
		StoryManager.save_game()
		main.go("menu"))
	var p := UI.panel()
	p.set_anchors_preset(PRESET_CENTER)
	p.offset_left = -400; p.offset_right = 400; p.offset_top = -270; p.offset_bottom = 310
	add_child(p)
	p.add_child(UI.at(UI.label("設定", 44), 0, 20, 800, 60))
	_row(p, 104, "音樂", 0, 1, StoryManager.volume.music, func(v: float) -> String:
		StoryManager.volume.music = v
		Au.volume()
		return "%d" % int(v * 100))
	_row(p, 194, "音效", 0, 1, StoryManager.volume.sfx, func(v: float) -> String:
		StoryManager.volume.sfx = v
		Au.sfx("hit2")
		return "%d" % int(v * 100))
	_row(p, 284, "節拍校正", -200, 200, StoryManager.offset_ms, func(v: float) -> String:
		StoryManager.offset_ms = int(v)
		return "%+d" % int(v))
	p.add_child(UI.at(UI.label("音符比音樂早到就往左調，晚到就往右調（用藍牙耳機時常需要）", 22, Color("8d7aa8")), 40, 356, 720, 40))
	p.add_child(UI.at(UI.button("清除全部進度", _reset, Color("b9a0c8"), 24), 532, 420, 222, 66))
	p.add_child(UI.at(UI.button("全螢幕開／關", _full, Color("5b8def"), 24), 46, 420, 222, 66))
	fl = UI.button("閃光：柔和" if StoryManager.soft_flash else "閃光：一般", func() -> void:
		StoryManager.soft_flash = not StoryManager.soft_flash
		fl.text = "閃光：柔和" if StoryManager.soft_flash else "閃光：一般", Color("e08a3c"), 24)
	p.add_child(UI.at(fl, 289, 420, 222, 66))
	p.add_child(UI.at(UI.label("WALLDY STUDIO　v1.6.2", 21, Color("a594bd")), 0, 516, 800, 40))

func _row(p: Control, y: float, t: String, a: float, b: float, v: float, cb: Callable) -> void:
	p.add_child(UI.at(UI.label(t, 30), 40, y, 170, 60))
	var s := HSlider.new()
	s.focus_mode = FOCUS_NONE
	s.min_value = a
	s.max_value = b
	s.step = (b - a) / 40.0
	s.value = v
	var im := UI.tex("ui/ico_star").get_image()
	im.decompress()
	im.resize(54, 54, Image.INTERPOLATE_LANCZOS)
	var g := ImageTexture.create_from_image(im)
	for k in ["grabber", "grabber_highlight"]: s.add_theme_icon_override(k, g)
	var bar := UI.box(Color(1, 1, 1, 0.20) if UI.WALL else Color("e6daf2"), 10); bar.content_margin_top = 9; bar.content_margin_bottom = 9
	var fil := UI.box(UI.RED if UI.WALL else UI.PINK, 10); fil.content_margin_top = 9; fil.content_margin_bottom = 9
	s.add_theme_stylebox_override("slider", bar)
	for k in ["grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(k, fil)
	p.add_child(UI.at(s, 220, y, 420, 60))
	var n := UI.label("", 28)
	p.add_child(UI.at(n, 660, y, 110, 60))
	n.text = "%d" % int(v * 100) if b <= 1 else "%+d" % int(v)
	s.value_changed.connect(func(x: float) -> void: n.text = cb.call(x))

func _full() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("FS.toggle()")
	else:
		var w := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if w else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _reset() -> void:
	var d := UI.dialog(self, 640, 320)
	d[1].add_child(UI.at(UI.label("真的要清除嗎？\n劇情、卡片、紀錄都會消失", 32), 30, 36, 580, 130))
	d[1].add_child(UI.at(UI.button("不要", d[0].queue_free, Color("5b8def")), 60, 210, 240, 74))
	d[1].add_child(UI.at(UI.button("清除", func() -> void:
		StoryManager.reset_all()
		main.go("title"), Color("b9a0c8")), 340, 210, 240, 74))
