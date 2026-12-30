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
var ks: Array = []
var song: Dictionary
var sel: Panel
var title: Label
var f: Control

func _ready() -> void:
	Au.play("theme", 0.7)
	songs = StoryManager.json("res://data/songs_db.json").songs.slice(0, 4)
	UI.soft(self, 0.3)
	f = Frame.new()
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
		var on := unlocked(i)
		var made: bool = songs[i].has("stage")
		var t := UI.label(songs[i].title if on else ("看完第 %d 集" % (i + 1) if made else "第 %d 集登場" % (i + 1)), 17, UI.INK if on else Color("a594bd"))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.clip_text = true
		if on and songs[i].title.length() > 8:
			t.add_theme_font_size_override("font_size", 14)
		f.l.add_child(UI.at(t, 191, y + 6, 140, 42))
		if on:
			f.l.add_child(UI.hot(52, y - 4, 284, 86, func() -> void: _song(i)))
	sel = Panel.new()
	sel.add_theme_stylebox_override("panel", UI.box(Color(1, 0.5, 0.75, 0.12), 14, 5, UI.PINK))
	sel.mouse_filter = MOUSE_FILTER_IGNORE
	f.l.add_child(UI.at(sel, 52, 246, 284, 86))
	f.put(f.c, "free_screen")
	for i in 3:
		var d := Dancer.new()
		f.c.add_child(d)
		ks.append(d)
	f.put(f.c, "free_name")
	title = UI.label("", 27)
	f.c.add_child(UI.at(title, 500, 584, 280, 48))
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
	f.r.add_child(UI.hot(944, 504, 272, 190, func() -> void: main.go("live", {"song": song.id, "stage": song.stage, "diff": D[diff][0], "mode": "free"}), "confirm"))
	diff = int(args.get("diff", 0))
	var at := 0
	for i in songs.size():
		if songs[i].id == args.get("song", "") and unlocked(i): at = i
	_song(at)

func unlocked(i: int) -> bool:
	return i == 0 or songs[i].has("stage") and StoryManager.cleared.has(songs[i].episode)

func _song(i: int) -> void:
	song = songs[i]
	sel.position.y = 246.0 + i * 91.0
	title.text = song.title
	var cast: Array = song.cast
	for j in 3:
		ks[j].visible = j < cast.size()
		if j < cast.size():
			ks[j].setup(Dancer.SETS[cast[j][0]])
			ks[j].tall = 262.0 if cast.size() == 1 else (238.0 if cast.size() == 2 else 212.0)
			ks[j].position = Vector2(640 + float(cast[j][1]) * (0.6 if cast.size() == 2 else 0.5), 488)
	_pick(diff)
	Au.preload_music(song.id)

func _pick(i: int) -> void:
	diff = i
	for j in 3:
		marks[j].visible = j == i
	var b: Dictionary = StoryManager.best.get(song.id + "_" + D[i][0], {})
	rec.text = "最高收視率 %d%%　連擊 %d" % [int(round(b.rating)), b.combo] if b else "還沒有紀錄"

func _process(d: float) -> void:
	for i in ks.size():
		if ks[i].visible:
			ks[i].dance(Au.beat() + i * 2.0, d)
