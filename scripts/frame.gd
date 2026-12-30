extends Control
## 滿版畫框：左邊的東西靠左、右邊的靠右、中間的置中，任何比例的螢幕都會填滿。
## 每一組都用 1280×720 的座標擺放；tl、tr 貼著最上緣。
const UI := preload("res://scripts/ui.gd")
static var pos: Dictionary = {}
var l := Control.new()
var c := Control.new()
var r := Control.new()
var tl := Control.new()
var tr_ := Control.new()

func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for g in [c, l, r, tl, tr_]:
		g.size = Vector2(1280, 720)
		g.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(g)
	resized.connect(_place)

func _ready() -> void:
	_place()

func _place() -> void:
	var m := UI.inset(self)
	var y := (size.y - 720.0) / 2.0
	l.position = Vector2(m, y)
	c.position = Vector2((size.x - 1280.0) / 2.0, y)
	r.position = Vector2(size.x - 1280.0 - m, y)
	tl.position = Vector2(m, 0)
	tr_.position = Vector2(size.x - 1280.0 - m, 0)

## 放一個從底圖切出來的元件（位置記在 data/ui_pos.json）
func put(g: Control, n: String) -> TextureRect:
	if pos.is_empty():
		pos = StoryManager.json("res://data/ui_pos.json")
	var p: Array = pos[n]
	var t := UI.pic("ui/" + n)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	g.add_child(UI.at(t, p[0], p[1], p[2], p[3]))
	return t
