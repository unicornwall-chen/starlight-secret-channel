extends Node
## 自動試玩：-- --bot [--pick=0|1] [--skill=1.0] [--shots=資料夾]
## 從主選單一路玩完第 1 集，走不完就以錯誤結束（GitHub 發佈前會先跑一次）

var main: Control
var shots := ""
var skill := 1.0
var pick := 0
var got := {}
var said := 0
var speed := 1.0

func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--skill="): skill = float(a.substr(8))
		if a.begins_with("--pick="): pick = int(a.substr(7))
	StoryManager.reset_all()
	seed(5)
	run()

func w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	if shots == "":
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, n])

func go(n: String, a := {}) -> void:
	while main.busy: await get_tree().process_frame
	main.go(n, a)
	while main.busy: await get_tree().process_frame
	await w(0.5)

func need(ok: bool, m: String) -> void:
	if not ok:
		print("BOT FAIL ", m)
		get_tree().quit(1)
		await w(9)

func run() -> void:
	for s in ["title", "menu", "episodes", "free", "gacha", "album", "wardrobe", "settings"]:
		await go(s)
		await shot("s_" + s)
	StoryManager.points = 3300
	await go("gacha")
	main.cur.pull(1, 300)
	await need(StoryManager.owned.is_empty() and StoryManager.points == 3300, "第 1 集還沒看完卻能抽卡")
	StoryManager.cleared = {"e01": {"rating": 88.0, "secret": false}}
	await go("gacha")
	main.cur.pull(1, 300)
	await w(1.2)
	await shot("s_gacha1")
	await w(1.0)
	main.cur.pull(10, 2700)
	await w(1.7)
	await shot("s_gacha10")
	await w(2.5)
	var n0 := StoryManager.owned.size()
	StoryManager.owned = {}
	StoryManager.load_game()
	await need(StoryManager.owned.size() == n0 and n0 > 0, "讀檔後卡片不見")
	for id in StoryManager.owned:
		await need(StoryManager.card(id).ep == "e01", "抽到還沒播出的卡片 " + id)
	await go("album")
	await shot("s_album1")
	await go("wardrobe")
	main.cur.show_who(4)
	main.cur._dance()
	for i in 6:
		await w(0.52)
		await shot("d_mieru%d" % i)
	StoryManager.cleared = {}
	await go("menu")
	main.cur.start_episode("e01")
	var last := ""
	var t0 := Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		if main.busy:
			continue
		var c: Control = main.cur
		if main.cur_name == "story":
			if c.cur != last and c.cur != "":
				last = c.cur
				var ty: String = c.nodes[last].type
				got[ty] = int(got.get(ty, 0)) + 1
				if ty == "say":
					said += 1
					if shots != "":
						await w(0.55)
						c.text.visible_ratio = 1.0
						await shot("e_%03d" % said)
				elif ty == "choice":
					await w(0.6)
					await shot("e_choice%d" % got[ty])
			if c.in_choice:
				c._pick(c.nodes[c.cur].options[pick])
			elif c.hold and shots != "" and not got.has("h" + c.cur):
				got["h" + c.cur] = 1
				await w(1.0)
				await shot("h_%s_%s" % [c.nodes[c.cur].type, c.cur])
			elif not c.hold:
				if c.text.get_visible_line_count() > 3 or c.text.get_content_height() > 142:
					await need(false, "台詞超出對話框 " + c.cur)
				c.tap()
		elif main.cur_name == "live":
			await play_live(c)
			await need(StoryManager.last_live.has("rating"), "LIVE 沒有結算")
			await w(2.6)
			await shot("l_result")
			c.go_on()
			while main.cur_name == "live": await get_tree().process_frame
		elif main.cur_name == "episodes":
			break
	await w(0.8)
	await shot("s_done")
	var L := StoryManager.last_live
	print("BOT 完成 收視率 %.1f 台詞 %d 花絮 %s 傾向 %s 卡片 %d 結局 %s" % [L.rating, said, StoryManager.cleared.e01.secret, StoryManager.stats(), StoryManager.owned.size(), StoryManager.evaluate_season1_ending()])
	await need(StoryManager.cleared.e01.secret == (L.rating >= 85.0), "花絮條件不對")
	await need(StoryManager.owned.has("card_kanade_00") and StoryManager.owned.has("card_kanade_01"), "沒有拿到過關卡片")
	for d in ["NORMAL", "HARD"]:
		await go("live", {"song": "song_01", "stage": "stage_studio", "diff": d, "mode": "free"})
		await play_live(main.cur)
		await w(2.6)
		await shot("l_result_" + d)
		print("BOT ", d, " 收視率 %.1f %s 最高連擊 %d" % [StoryManager.last_live.rating, main.cur.cnt, main.cur.best_combo])
		await need(skill < 1.0 or StoryManager.last_live.rating > 97.0, "完美玩法拿不到高分 " + d)
	await go("album")
	await shot("s_album2")
	print("BOT OK")
	get_tree().quit(0)

func play_live(c: Control) -> void:
	await w(0.7)
	await shot("l_tips_" + c.args.diff)
	if c.tips:
		c.tips.queue_free()
		c.tips = null
		c._count()
	var marks := [2.0, 13.4, 14.0, 14.5, 15.1, 19.5, 22.6, 35.6, 36.3, 36.9, 37.1, 41.0, 55.0]
	while c.state != "end":
		await get_tree().process_frame
		var best := 99.0
		var lane: float = c.target
		for h in c.holds:
			if c.now > h.p[0][0] - 0.3 and c.now < h.p[-1][0]:
				lane = c.path_x(h.p, c.now + 0.03)
				best = -1.0
		if best > 0.0:
			for n in c.notes:
				if n.st == 0 and n.t - c.now < best:
					best = n.t - c.now
					if hash(int(n.t * 1000)) % 100 < skill * 100.0:
						lane = n.l
					else:
						lane = 2.0 if n.l < 1.0 else 0.0
		c.target = lane
		if c.gauge >= 1.0 and c.now > 36.6 and skill > 0.3:
			c.flip()
		if marks.size() > 0 and c.now >= marks[0]:
			await shot("l_%04d_%s" % [int(marks.pop_front() * 100), c.args.diff])
