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
	var jump := [false]
	var ks: Array = []
	for i in got.size():
		var st := int(got[i][0].stars)
		var g := UI.pic("ui/burst")          # 四、五星翻開前，卡背後面會發光
		UI.at(g, W / 2 - 550 + (i % 5) * 224 - 48, 40 + (i / 5) * 304 - 14, 300, 300)
		g.pivot_offset = Vector2(150, 150)
		g.self_modulate = Color("ffd860") if st == 5 else Color("dfe8ff")
		g.modulate.a = 0.0
		dim.add_child(g)
		var k := UI.pic("cards/back")
		UI.at(k, W / 2 - 550 + (i % 5) * 224, 40 + (i / 5) * 304, 204, 272)
		dim.add_child(k)
		k.modulate.a = 0.0
		k.pivot_offset = k.size / 2
		ks.append([k, g])
		var t := k.create_tween()
		t.tween_interval(0.06 * i)
		t.tween_property(k, "modulate:a", 1.0, 0.08)
		t.parallel().tween_property(k, "scale", Vector2.ONE, 0.2).from(Vector2(0.4, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sb := UI.button("全部翻開", func() -> void: jump[0] = true, Color("5b4a9c"), 24)
	sb.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	sb.offset_left = -186; sb.offset_right = -20; sb.offset_top = -74; sb.offset_bottom = -14
	dim.add_child(sb)
	await get_tree().create_timer(1.05).timeout
	for i in got.size():
		var c: Dictionary = got[i][0]
		var st := int(c.stars)
		var k: TextureRect = ks[i][0]
		var g: TextureRect = ks[i][1]
		if st >= 4:
			g.create_tween().tween_property(g, "modulate:a", 0.95, 0.25)
			g.create_tween().set_loops(30).tween_property(g, "rotation", TAU, 9.0).from(0.0)
			for j in 6:                          # 卡背先抖動、發光
				k.rotation = 0.05 * (1 if j % 2 else -1)
				await get_tree().create_timer(0.05).timeout
			k.rotation = 0.0
			if got[i][1]:
				var sp: Control = Summon.new()
				parent.add_child(UI.full(sp))
				await sp.special(c, true)
				await _tap_wait(sp, 0.1)
				sp.queue_free()
		var t := k.create_tween()
		t.tween_property(k, "scale", Vector2(0.02, 1.06), 0.09)
		t.tween_callback(func() -> void:
			k.texture = UI.tex("cards/" + c.id)
			k.material = UI.foil(st, c.id)
			Au.sfx("hit%d" % (i % 6) if st < 4 else "get")
			if st >= 4: _dust(dim, k.position + k.size / 2, st)
			if got[i][1]:
				k.add_child(UI.at(UI.label("NEW", 26, Color.WHITE, 10, Color("e8306f")), 120, 4, 80, 38)))
		t.tween_property(k, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not jump[0]:
			await get_tree().create_timer(0.24).timeout
	sb.queue_free()
	await _tap_wait(dim, 0.5)
	dim.queue_free()
