extends Control
const UI := preload("res://scripts/ui.gd")
const D := [["EASY", "簡單"], ["NORMAL", "普通"], ["HARD", "困難"]]
var main: Control
var args: Dictionary
var songs: Array
var diff := 0
var marks: Array = []
var rec: Label

func _ready() -> void:
	Au.play("theme", 0.7)
	songs = StoryManager.json("res://data/songs_db.json").songs
	var s := UI.stage(self, "free")
	s.add_child(UI.hot(18, 20, 96, 96, func() -> void: main.go("menu"), "back"))
	s.add_child(UI.at(UI.label("自由舞台", 40, Color.WHITE, 14, Color("7a4bd0")), 460, 58, 360, 66))
	for i in 4:
		var y := 250.0 + i * 91.0
		var on: bool = i == 0
		var l := UI.label(songs[i].title if on else "第 %d 集登場" % (i + 1), 17, UI.INK if on else Color("a594bd"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
		s.add_child(UI.at(l, 191, y + 6, 138, 42))
	var sel := Panel.new()
	sel.add_theme_stylebox_override("panel", UI.box(Color(1, 0.5, 0.75, 0.12), 14, 5, UI.PINK))
	sel.mouse_filter = MOUSE_FILTER_IGNORE
	s.add_child(UI.at(sel, 52, 246, 284, 86))
	var k := UI.pic("chars/kanade_stage")
	s.add_child(UI.at(k, 520, 226, 240, 270))
	s.add_child(UI.at(UI.label(songs[0].title, 29), 510, 586, 260, 48))
	for i in 3:
		var c := UI.pic("cards/card_kanade_01") if i == 1 else null
		if c: s.add_child(UI.at(c, 1033, 226, 94, 128))
		var x: float = [904, 1026, 1147][i]
		var m := Panel.new()
		m.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0), 24, 6, Color("ff4f9a")))
		m.mouse_filter = MOUSE_FILTER_IGNORE
		s.add_child(UI.at(m, x - 4, 416, 116, 68))
		marks.append(m)
		s.add_child(UI.at(UI.label(D[i][1], 28, Color.WHITE, 10, Color("4a4a9a")), x, 420, 108, 58))
		s.add_child(UI.hot(x, 420, 108, 58, func() -> void: _pick(i)))
	rec = UI.label("", 24, Color("8d5a10"))
	s.add_child(UI.at(rec, 900, 366, 360, 40))
	rec.add_theme_constant_override("outline_size", 8)
	rec.add_theme_color_override("font_outline_color", Color.WHITE)
	s.add_child(UI.at(UI.label("開始", 32, Color.WHITE, 12, Color("c02a68")), 1000, 636, 160, 50))
	s.add_child(UI.hot(960, 504, 240, 190, func() -> void: main.go("live", {"song": "song_01", "stage": "stage_studio", "diff": D[diff][0], "mode": "free"}), "confirm"))
	_pick(int(args.get("diff", 0)))
	Au.preload_music("song_01")

func _pick(i: int) -> void:
	diff = i
	for j in 3:
		marks[j].visible = j == i
	var b: Dictionary = StoryManager.best.get("song_01_" + D[i][0], {})
	rec.text = "最高收視率 %d%%　連擊 %d" % [int(round(b.rating)), b.combo] if b else "還沒有紀錄"
