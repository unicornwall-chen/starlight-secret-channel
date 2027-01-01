extends Control
## 自由舞台（節目牆版）：左邊選歌、中間大螢幕試跳、右邊選難度開播。原本的粉彩版在 free.gd
const UI := preload("res://scripts/ui.gd")
const Frame := preload("res://scripts/frame.gd")
const Dancer := preload("res://scripts/dancer.gd")
const D := [["EASY", "簡單", UI.MINT], ["NORMAL", "普通", UI.SKY], ["HARD", "困難", UI.ROSE]]
const PER := 4
var main: Control
var args: Dictionary
var songs: Array
var song: Dictionary
var diff := 0
var page := 0
var rows: Control
var pg: Label
var screen: Control
var bg: TextureRect
var ks: Array = []
var crew: Array = []                # 螢幕上跳舞的人 [角色, 位置]
var title: Label
var style: Label
var marks: Array = []
var recs: Array = []
var go_btn: Button

func _ready() -> void:
	Au.play("theme", 0.7)
	songs = StoryManager.json("res://data/songs_db.json").songs
	UI.wall(self)
	var f := Frame.new()
	add_child(f)
	UI.back(self, func() -> void: main.go("menu"))
	UI.head(self, "自由舞台", "FREE LIVE", UI.SKY)
	rows = Control.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	f.l.add_child(rows)
	for k in 2:
		f.l.add_child(UI.at(UI.button(["‹ 上一頁", "下一頁 ›"][k], func() -> void: _turn(1 if k else -1), Color("9a8fd8"), 22), 28 + k * 204, 630, 138, 58))
	pg = UI.label("", 22, Color.WHITE)
	f.l.add_child(UI.at(pg, 166, 630, 66, 58))
	# 中間的大螢幕：放大到剛好填滿左右兩欄之間
	screen = Control.new()
	screen.clip_contents = true
	screen.mouse_filter = MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var m := UI.inset(self)
	screen.offset_left = 396 + m; screen.offset_right = -346 - m; screen.offset_top = 100; screen.offset_bottom = -32
	add_child(screen)
	bg = UI.pic("", true)
	screen.add_child(UI.full(bg))
	for i in 3:
		var d := Dancer.new()
		screen.add_child(d)
		ks.append(d)
	UI.shade(screen, UI.SKY, 0.55)
	screen.add_child(UI.tag("NOW PLAYING", UI.RED, 0, 0, 18))
	title = UI.label("", 34, Color.WHITE)
	style = UI.label("", 22, Color("c3c9f2"))
	for e in [[title, -108, -56], [style, -58, -18]]:
		e[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		e[0].set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		e[0].offset_left = 22; e[0].offset_top = e[1]; e[0].offset_bottom = e[2]
		screen.add_child(e[0])
	# 右邊：三個難度＋開播
	for i in 3:
		var y := 100.0 + i * 132.0
		var p := Panel.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		f.r.add_child(UI.at(p, 956, y, 296, 120))
		marks.append(p)
		f.r.add_child(UI.tag(D[i][0], D[i][2], 956, y, 16))
		var l := UI.label(D[i][1], 36, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		f.r.add_child(UI.at(l, 978, y + 36, 120, 60))
		var r := UI.label("", 20, Color("c3c9f2"))
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		f.r.add_child(UI.at(r, 1070, y + 34, 164, 66))
		recs.append(r)
		f.r.add_child(UI.hot(956, y, 296, 120, func() -> void: _pick(i)))
	go_btn = UI.button("登上舞台　▶", func() -> void: main.go("live", {"song": song.id, "stage": song.stage, "diff": D[diff][0], "mode": "free"}), UI.PINK, 34)
	f.r.add_child(UI.at(go_btn, 956, 508, 296, 180))
	diff = int(args.get("diff", 0))
	var at := 0
	for i in songs.size():
		if songs[i].id == args.get("song", "") and unlocked(i): at = i
	page = floori(float(at) / PER)
	_song(at)

func unlocked(i: int) -> bool:
	return i == 0 or songs[i].has("stage") and StoryManager.cleared.has(songs[i].episode)

func _turn(d: int) -> void:
	page = posmod(page + d, ceili(songs.size() / float(PER)))
	_rows()

func _rows() -> void:
	for c in rows.get_children():
		c.queue_free()
	pg.text = "%d／%d" % [page + 1, ceili(songs.size() / float(PER))]
	for r in PER:
		var i := page * PER + r
		if i >= songs.size():
			break
		var s: Dictionary = songs[i]
		var on := unlocked(i)
		var made: bool = s.has("stage")
		var no := int(str(s.episode).substr(1))
		var now: bool = s == song
		var c := Control.new()
		c.clip_contents = true
		rows.add_child(UI.at(c, 28, 100 + r * 131, 342, 120))
		if made:
			var t := UI.pic("bg/" + s.stage, true)
			t.modulate = (Color(1, 1, 1) if now else Color(0.62, 0.62, 0.8)) if on else Color(0.22, 0.22, 0.36)
			c.add_child(UI.full(t))
		UI.shade(c, UI.RED if now else (UI.SKY if on else Color("4a4d78")), 0.0, 0.96)
		c.add_child(UI.tag("第 %d 集" % no, UI.RED if now else (UI.SKY if on else Color("6a6f9c")), 0, 0, 16))
		var name: String = s.title if on else ("看完第 %d 集就能登台" % no if made else "製作中，敬請期待")
		var l := UI.label(name, 24 if name.length() <= 12 else 22, Color.WHITE if on else Color("9aa0cc"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(UI.at(l, 18, 62, 316, 44))
		if now:
			var b := Panel.new()
			b.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.0), 0, 5, UI.RED))
			c.add_child(UI.full(b))
		if on:
			c.add_child(UI.hot(0, 0, 342, 120, func() -> void: _song(i)))

func _song(i: int) -> void:
	song = songs[i]
	title.text = song.title
	style.text = song.get("style", "")
	bg.texture = UI.tex("bg/" + song.stage)
	crew = song.cast.map(func(c: Array) -> Array: return [c[0], c[1]])
	if song.has("show"):                 # 人太多的歌，螢幕上只放三位代表
		crew = []
		for j in 3: crew.append([song.show[j], (j - 1) * 215.0])
	for j in 3:
		ks[j].visible = j < crew.size()
		if ks[j].visible:
			ks[j].setup(Dancer.SETS[crew[j][0]])
	_rows()
	_pick(diff)
	Au.preload_music(song.id)

func _pick(i: int) -> void:
	diff = i
	for j in 3:
		var on := j == i
		marks[j].add_theme_stylebox_override("panel", UI.box(Color(D[j][2], 0.30) if on else Color(0.10, 0.10, 0.27, 0.86), 4, 4 if on else 2, D[j][2] if on else Color(1, 1, 1, 0.22)))
		var b: Dictionary = StoryManager.best.get(song.id + "_" + D[j][0], {})
		recs[j].text = "最高 %d%%\n連擊 %d" % [int(round(b.rating)), b.combo] if b else "還沒有紀錄"

func _process(d: float) -> void:
	var H := screen.size.y
	var n: int = crew.size()
	for i in ks.size():
		if ks[i].visible:
			ks[i].tall = H * (0.86 if n == 1 else (0.80 if n == 2 else 0.72))
			ks[i].position = Vector2(screen.size.x / 2 + float(crew[i][1]) * H / 560.0 * (1.15 if n == 2 else 0.92), H * 0.93)
			ks[i].dance(Au.beat() + i * 2.0, d)
	go_btn.pivot_offset = go_btn.size / 2
	go_btn.scale = Vector2.ONE * (1.0 + 0.025 * exp(-fposmod(Au.beat(), 1.0) * 4.0))
