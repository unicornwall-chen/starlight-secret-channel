extends Control
const UI := preload("res://scripts/ui.gd")
const Frame := preload("res://scripts/frame.gd")
const Dancer := preload("res://scripts/dancer.gd")
const D := [["EASY", "簡單"], ["NORMAL", "普通"], ["HARD", "困難"]]
var main: Control
var args: Dictionary
var songs: Array
var diff := 0
var marks: Array = []
var rec: Label
var k: Node2D

func _ready() -> void:
	Au.play("theme", 0.7)
	songs = StoryManager.json("res://data/songs_db.json").songs
	UI.soft(self, 0.3)
	var f := Frame.new()
	add_child(f)
	f.put(f.tl, "free_back")
	f.tl.add_child(UI.hot(18, 20, 96, 96, func() -> void: main.go("menu"), "back"))
	var rb := UI.pic("ui/ribbon")
	rb.stretch_mode = TextureRect.STRETCH_SCALE
	f.c.add_child(UI.at(rb, 430, 26, 420, 128))
	f.c.add_child(UI.at(UI.label("自由舞台", 42, Color.WHITE, 14, Color("7a4bd0")), 460, 46, 360, 66))
	f.put(f.l, "free_songs")
	for i in 4:
		var y := 250.0 + i * 91.0
		var on: bool = i == 0
		var t := UI.label(songs[i].title if on else "第 %d 集登場" % (i + 1), 17, UI.INK if on else Color("a594bd"))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.clip_text = true
		f.l.add_child(UI.at(t, 191, y + 6, 138, 42))
	var sel := Panel.new()
	sel.add_theme_stylebox_override("panel", UI.box(Color(1, 0.5, 0.75, 0.12), 14, 5, UI.PINK))
	sel.mouse_filter = MOUSE_FILTER_IGNORE
	f.l.add_child(UI.at(sel, 52, 246, 284, 86))
	f.put(f.c, "free_screen")
	k = Dancer.new()
	k.setup(["kanade_stage"])
	k.tall = 262.0
	k.position = Vector2(640, 488)
	f.c.add_child(k)
	f.put(f.c, "free_name")
	f.c.add_child(UI.at(UI.label(songs[0].title, 29), 510, 584, 260, 48))
	f.put(f.r, "free_deck")
	f.r.add_child(UI.at(UI.pic("cards/card_kanade_01"), 1033, 226, 94, 128))
	for i in 3:
		var x: float = [904, 1026, 1147][i]
		f.put(f.r, "free_d%d" % (i + 1))
		var m := Panel.new()
		m.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0), 30, 6, Color("ff4f9a")))
		m.mouse_filter = MOUSE_FILTER_IGNORE
		f.r.add_child(UI.at(m, x - 5, 414, 118, 72))
		marks.append(m)
		f.r.add_child(UI.at(UI.label(D[i][1], 28, Color.WHITE, 10, Color("4a4a9a")), x, 420, 108, 58))
		f.r.add_child(UI.hot(x, 420, 108, 58, func() -> void: _pick(i)))
	rec = UI.label("", 24, Color("8d5a10"), 8)
	f.r.add_child(UI.at(rec, 900, 366, 360, 40))
	f.put(f.r, "free_start")
	f.r.add_child(UI.at(UI.label("開始", 34, Color.WHITE, 12, Color("c02a68")), 1000, 636, 160, 50))
	f.r.add_child(UI.hot(944, 504, 272, 190, func() -> void: main.go("live", {"song": "song_01", "stage": "stage_studio", "diff": D[diff][0], "mode": "free"}), "confirm"))
	_pick(int(args.get("diff", 0)))
	Au.preload_music("song_01")

func _pick(i: int) -> void:
	diff = i
	for j in 3:
		marks[j].visible = j == i
	var b: Dictionary = StoryManager.best.get("song_01_" + D[i][0], {})
	rec.text = "最高收視率 %d%%　連擊 %d" % [int(round(b.rating)), b.combo] if b else "還沒有紀錄"

func _process(d: float) -> void:
	k.dance(Au.beat(), d)
