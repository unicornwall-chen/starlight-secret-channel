extends "res://scripts/story.gd"
## 只用劇情播放器裡「得到卡片」的演出

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	pass

func _gui_input(_e: InputEvent) -> void:
	pass

func show_ten(parent: Control, got: Array) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.08, 0.36, 0.82)
	parent.add_child(UI.full(dim))
	var W := parent.size.x
	for i in got.size():
		var c: Dictionary = got[i][0]
		var k := UI.pic("cards/" + c.id)
		UI.at(k, W / 2 - 550 + (i % 5) * 224, 40 + (i / 5) * 304, 204, 272)
		dim.add_child(k)
		k.modulate.a = 0.0
		k.pivot_offset = k.size / 2
		var t := k.create_tween()
		t.tween_interval(0.12 * i)
		t.tween_callback(Au.sfx.bind("hit%d" % (i % 6)))
		t.tween_property(k, "modulate:a", 1.0, 0.1)
		t.parallel().tween_property(k, "scale", Vector2.ONE, 0.25).from(Vector2(0.4, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if got[i][1]:
			k.add_child(UI.at(UI.label("NEW", 26, Color.WHITE, 10, Color("e8306f")), 120, 4, 80, 38))
	await _tap_wait(dim, 1.8)
	dim.queue_free()
