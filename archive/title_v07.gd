extends Control
## 開頭畫面：星光巨蛋、流星、旋轉的卡片，小奏跳上舞台
const UI := preload("res://scripts/ui.gd")
const Alive := preload("res://scripts/alive.gd")
const Dancer := preload("res://scripts/dancer.gd")
const NAMES := ["星光秘密頻道", "六點開播！秘密偶像", "翻轉吧！星光偶像", "放學後的星光約定", "叮鈴☆星光放送局", "雙面偶像　星光覺醒", "秘密聲線", "閃耀頻率", "第十道星光"]
var main: Control
var args: Dictionary
var k: Node2D
var lg: TextureRect
var hint: Label
var pick: Button
var t := 0.0

func _ready() -> void:
	add_child(Alive.make("bg/stage_dome", 1.0, true))
	k = Dancer.new()
	k.setup(Dancer.SETS.kanade)
	k.tall = 590.0
	k.busy = true
	add_child(k)
	lg = UI.logo()
	lg.set_anchors_preset(PRESET_CENTER)
	add_child(lg)
	_logo()
	hint = UI.label("點一下開始", 44, Color.WHITE, 14, Color("ff5fa2"))
	hint.set_anchors_preset(PRESET_CENTER)
	hint.offset_left = -560; hint.offset_right = 120; hint.offset_top = 130; hint.offset_bottom = 200
	add_child(hint)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("FS.iphone")):
		var h := UI.label("iPhone 想要全螢幕：用 Safari 的「分享」→「加入主畫面」，再從主畫面打開", 24, Color.WHITE, 9, Color("5b2f8f"))
		h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		h.offset_top = -58; h.offset_bottom = -16
		add_child(h)
	var b := UI.hot(0, 0, 10, 10, func() -> void:
		Au.play("theme", 0.75)
		main.go("menu"), "transform")
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	add_child(UI.full(b))
	# 標題還在挑選：在這裡直接切換看看
	pick = UI.button("", func() -> void:
		StoryManager.title_id = (StoryManager.title_id + 1) % NAMES.size()
		StoryManager.save_game()
		_logo(), Color("8a6be0"), 24)
	pick.set_anchors_preset(PRESET_BOTTOM_LEFT)
	pick.offset_left = 24 + UI.inset(self); pick.offset_right = pick.offset_left + 270; pick.offset_top = -86; pick.offset_bottom = -22
	add_child(pick)
	pick.text = "換標題看看　%d／%d" % [StoryManager.title_id + 1, NAMES.size()]
	Au.preload_music("theme")

func _logo() -> void:
	lg.texture = UI.logo().texture
	if pick: pick.text = "換標題看看　%d／%d" % [StoryManager.title_id + 1, NAMES.size()]
	var tall := StoryManager.title_id > 0
	lg.offset_left = -620; lg.offset_right = 130 if tall else 170
	lg.offset_top = -250 if tall else -180; lg.offset_bottom = 90 if tall else 30
	UI.pop(lg, 0.6)

func _process(d: float) -> void:
	t += d
	hint.modulate.a = 0.86 + 0.14 * sin(t * 4.0)
	hint.pivot_offset = hint.size / 2
	hint.scale = Vector2.ONE * (1.0 + 0.03 * sin(t * 4.0))
	lg.rotation = sin(t * 1.1) * 0.012
	var u := clampf(t / 0.9, 0.0, 1.0)      # 從舞台下方跳上來
	k.position = Vector2(size.x / 2 + 330, size.y - 40 + (1.0 - u) * 520.0 - sin(u * PI) * 190.0)
	k.dance(t * 2.0, d)
