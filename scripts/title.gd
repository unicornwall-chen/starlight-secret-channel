extends Control
const UI := preload("res://scripts/ui.gd")
var main: Control
var args: Dictionary
var k: TextureRect
var hint: Label
var t := 0.0

func _ready() -> void:
	add_child(UI.full(UI.pic("bg/stage_studio", true)))
	k = UI.pic("chars/kanade_stage")
	k.set_anchors_preset(PRESET_CENTER)
	k.offset_left = 120; k.offset_right = 600; k.offset_top = -330; k.offset_bottom = 470
	add_child(k)
	var lg := UI.pic("ui/logo")
	lg.set_anchors_preset(PRESET_CENTER)
	lg.offset_left = -610; lg.offset_right = 170; lg.offset_top = -190; lg.offset_bottom = 20
	add_child(lg)
	UI.pop(lg, 0.6)
	hint = UI.label("點一下開始", 44, Color.WHITE, 14, Color("ff5fa2"))
	hint.set_anchors_preset(PRESET_CENTER)
	hint.offset_left = -560; hint.offset_right = 120; hint.offset_top = 90; hint.offset_bottom = 160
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
	Au.preload_music("theme")

func _process(d: float) -> void:
	t += d
	hint.modulate.a = 0.86 + 0.14 * sin(t * 4.0)
	k.offset_top = -330 + sin(t * 2.0) * 6.0
	k.offset_bottom = 470 + sin(t * 2.0) * 6.0
