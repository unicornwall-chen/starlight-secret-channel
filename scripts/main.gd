extends Control
## 畫面切換

const SCREENS := {"title": preload("res://scripts/title.gd"), "menu": preload("res://scripts/menu.gd"), "episodes": preload("res://scripts/episodes.gd"), "story": preload("res://scripts/story.gd"),
	"live": preload("res://scripts/live.gd"), "free": preload("res://scripts/free.gd"), "gacha": preload("res://scripts/gacha.gd"), "album": preload("res://scripts/album.gd"),
	"wardrobe": preload("res://scripts/wardrobe.gd"), "settings": preload("res://scripts/settings.gd"), "music": preload("res://scripts/music.gd")}
const UI := preload("res://scripts/ui.gd")
const FreeWall := preload("res://scripts/free_wall.gd")
const Splash := preload("res://scripts/walldy_splash.gd")

var cur: Control
var cur_name := ""
var busy := false
var veil: ColorRect

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("ffe6ef"))
	get_window().title = "放學後的星光約定"     # 專案內部名稱不能改：瀏覽器的存檔位置跟著它走
	veil = ColorRect.new()
	veil.color = Color("0c0a24")
	veil.z_index = 100
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 0.0
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var args := OS.get_cmdline_user_args()
	if args.has("--bot"):
		add_child(load("res://tools/bot.gd").new())
		return
	var sp := Splash.new()
	sp.style = "dream"
	add_child(sp)
	sp.finished.connect(func() -> void:
		go("title")
		await get_tree().create_timer(0.3).timeout
		sp.queue_free())

func go(n: String, args := {}) -> void:
	if busy:
		return
	busy = true
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	move_child(veil, -1)
	var t := create_tween()
	t.tween_property(veil, "modulate:a", 1.0, 0.22)
	await t.finished
	if cur:
		cur.queue_free()
		await get_tree().process_frame
	cur_name = n
	cur = FreeWall.new() if n == "free" and UI.WALL else SCREENS[n].new()
	cur.set("main", self)
	cur.set("args", args)
	cur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cur)
	move_child(veil, -1)
	t = create_tween()
	t.tween_property(veil, "modulate:a", 0.0, 0.28)
	await t.finished
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
