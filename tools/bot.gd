extends Node
## 自動試玩：-- --bot [--pick=0|1] [--skill=1.0] [--shots=資料夾]
## 從主選單一路玩完所有做好的集數，走不完就以錯誤結束（GitHub 發佈前會先跑一次）

var main: Control
var shots := ""
var skill := 1.0
var pick := 0
var got := {}
var said := 0
var goal := 85.0
var only := ""                   # --ep=e02：只玩這一集

func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--skill="): skill = float(a.substr(8))
		if a.begins_with("--ep="): only = a.substr(5)
		if a.begins_with("--pick="): pick = int(a.substr(7))
	StoryManager.reset_all()
	seed(5)
	run()

func w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	if shots == "":
		return
	RenderingServer.render_loop_enabled = true      # 只在截圖時才畫，搭配 --fixed-fps 60
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, n])
	RenderingServer.render_loop_enabled = false

func go(n: String, a := {}) -> void:
	while main.busy: await get_tree().process_frame
	main.go(n, a)
	while main.busy: await get_tree().process_frame
	await w(0.5)

func idle() -> void:
	for i in 3600:
		if not main.cur.busy: return
		await get_tree().process_frame
	await need(false, "抽卡動畫沒有結束")

func need(ok: bool, m: String) -> void:
	if not ok:
		print("BOT FAIL ", m)
		get_tree().quit(1)
		await w(9)

func run() -> void:
	for s in ["title", "menu", "episodes", "free", "gacha", "album", "wardrobe", "settings"]:
		await go(s)
		await shot("s_" + s)
	for i in 4:                          # 四種選單版型都開一次
		StoryManager.menu_style = i
		StoryManager.title_id = i * 2
		await go("menu")
		main.cur._poke()
		await shot("s_menu%d" % i)
	StoryManager.menu_style = 2
	StoryManager.title_id = 3
	StoryManager.points = 3300
	await go("gacha")
	main.cur.pull(1, 300)
	await need(StoryManager.owned.is_empty() and StoryManager.points == 3300, "第 1 集還沒看完卻能抽卡")
	StoryManager.cleared = {"e01": {"rating": 88.0, "secret": false}}
	await go("gacha")
	main.cur.pull(1, 300)
	await w(1.0)
	await shot("s_gacha1")
	await idle()
	main.cur.pull(10, 2700)
	await w(5.0)
	await shot("s_gacha10")
	await idle()
	var n0 := StoryManager.owned.size()
	StoryManager.owned = {}
	StoryManager.load_game()
	await need(StoryManager.owned.size() == n0 and n0 > 0, "讀檔後卡片不見")
	for id in StoryManager.owned:
		await need(StoryManager.card(id).ep == "e01", "抽到還沒播出的卡片 " + id)
	await go("album")
	await shot("s_album1")
	await go("wardrobe")
	if shots != "":
		StoryManager.cleared = {"e01": {"rating": 88.0, "secret": false}, "e02": {"rating": 88.0, "secret": false}, "e03": {"rating": 88.0, "secret": false}, "e04": {"rating": 88.0, "secret": false}, "e05": {"rating": 88.0, "secret": false}, "e06": {"rating": 88.0, "secret": false}, "e07": {"rating": 88.0, "secret": false}}
		await go("music")
		main.cur._play_id("song_02")
		await w(1.5)
		await need(main.cur.now >= 0 and main.cur.juke.playing(), "音樂播放器沒有播放")
		main.cur.juke.step(1)
		await w(1.0)
		await shot("s_music")
		await go("wardrobe")
		await shot("s_wardrobe3")
		for j in [0, 7, 9]:
			main.cur.show_who(j)
			main.cur._dance()
			for i in 5:
				await w(0.99)
				await shot("d_%d_%d" % [j, i])
		for k in ["e08", "e09", "e10"]: StoryManager.cleared[k] = {"rating": 96.0, "secret": true}
		await go("menu")
		await shot("s_menu_all")
		await go("music")
		main.cur._play_id("song_11")
		await w(1.5)
		await shot("s_music11")
		for i in 11:
			await go("free", {"song": "song_%02d" % (i + 1)})
			await w(0.6)
			await shot("s_free%d" % (i + 1))
		await go("episodes")
		await shot("s_episodes3")
		await go("gacha")
		await shot("s_gacha3")
	StoryManager.cleared = {}
	StoryManager.owned = {}
	var eps := StoryManager.ready_eps()
	await need(not StoryManager.playable("e02"), "還沒看第 1 集就能播第 2 集")
	for e in eps:
		if only != "" and e.id != only:
			StoryManager.clear_episode(e.id, 90.0, not OS.get_cmdline_user_args().has("--plain"))
			continue
		await go("menu")
		await shot("s_menu_" + e.id)
		await need(StoryManager.next_ep().id == e.id, "主選單的下一集不對")
		await episode(e.id)
		await w(0.8)
		await shot("s_done_" + e.id)
		var L := StoryManager.last_live
		var c: Dictionary = StoryManager.cleared[e.id]
		print("BOT 完成 %s 收視率 %.1f 累計台詞 %d 花絮 %s 傾向 %s 卡片 %d" % [e.id, L.rating, said, c.secret, StoryManager.stats(), StoryManager.owned.size()])
		await need(c.secret == (L.rating >= goal), "花絮條件不對 " + e.id)
		for x in StoryManager.of(e.id, "story"):
			await need(StoryManager.owned.has(x.id), "沒有拿到過關卡片 " + x.id)
		if e.id == "e02":
			await need(StoryManager.flags.candy == ["bubble", "bounce"][pick], "舞台機關沒有記住")
		if e.id == "e07":
			await need(skill < 1.0 or L.fireworks == 5 and L.resonance, "煙火沒有全部點燃")
		if e.id == "e05":
			await need(StoryManager.flags.page == ["deer", "band"][pick], "畫冊選項沒有記住")
			await need(skill < 1.0 or L.pages == 6, "畫冊沒有全部畫完")
		if e.id == "e08":
			await need(skill < 1.0 or L.miracle, "奇蹟沒有覺醒")
		if e.id == "e09":
			await need(skill < 1.0 or L.claps == 7, "作業本沒有全部跳過")
		if e.id == "e10":
			await need(skill < 1.0 or L.won == 10, "接力沒有全部點亮")
			await need(StoryManager.flags.endings.length() == 1, "結局沒有記住")
			print("BOT 看到結局 ", StoryManager.flags.endings, "　花絮 ", StoryManager.secrets(), "　收集 ", StoryManager.count())
		if e.id == "e06":
			await need(skill < 1.0 or L.claps == 11, "拍手沒有全部接到")
		if e.id == "e04":
			await need(StoryManager.flags.team == ["星光閃電", "雙星合拍"][pick], "隊名沒有記住")
			await need(L.resonance, "雙卡共鳴沒有成功")
	for e in eps:
		if only != "" and e.id != only:
			continue
		for s0 in StoryManager.json("res://data/songs_db.json").songs:
			if s0.episode != e.id or not s0.has("stage"):
				continue
			for d in ["EASY", "NORMAL", "HARD"]:
				await go("live", {"song": s0.id, "stage": s0.stage, "diff": d, "mode": "free"})
				await play_live(main.cur)
				await w(2.6)
				await shot("l_result_%s_%s" % [s0.id, d])
				print("BOT ", s0.id, " ", d, " 收視率 %.1f %s 最高連擊 %d" % [StoryManager.last_live.rating, main.cur.cnt, main.cur.best_combo])
				await need(skill < 1.0 or StoryManager.last_live.rating > 97.0, "完美玩法拿不到高分 " + d)
	await go("album")
	await shot("s_album2")
	print("BOT OK 結局 ", StoryManager.evaluate_season1_ending())
	get_tree().quit(0)

func episode(ep: String) -> void:
	main.cur.start_episode(ep)
	var last := ""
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
						await shot("%s_%03d" % [ep, said])
				elif ty == "choice":
					await w(0.6)
					await shot("%s_choice%d" % [ep, got[ty]])
			if c.in_choice:
				c._pick(c.nodes[c.cur].options[pick])
			elif c.hold and shots != "" and not got.has("h" + ep + c.cur):
				got["h" + ep + c.cur] = 1
				await w(1.0)
				await shot("h_%s_%s_%s" % [ep, c.nodes[c.cur].type, c.cur])
			elif not c.hold:
				if c.text.get_visible_line_count() > 3 or c.text.get_content_height() > 142:
					await need(false, "台詞超出對話框 " + c.cur)
				c.tap()
		elif main.cur_name == "live":
			goal = float(c.args.get("goal", 85.0))
			await play_live(c)
			await need(StoryManager.last_live.has("rating"), "LIVE 沒有結算")
			await w(2.6)
			await shot("l_result_" + ep)
			c.go_on()
			while main.cur_name == "live": await get_tree().process_frame
		elif main.cur_name == "episodes":
			break

func play_live(c: Control) -> void:
	await w(0.7)
	await shot("l_tips_" + c.args.diff)
	if c.tips:
		c.tips.queue_free()
		c.tips = null
		c._count()
	var fl: float = c.song.flip_at
	var marks := [2.0, 14.0, 15.0, 19.5, 22.6, fl - 1.2, fl + 0.3, fl + 0.6, fl + 1.4, fl + 2.6, fl + 4.0, fl + 6.0, fl + 14.0]
	if not c.rolls.is_empty(): marks.append_array([13.0, 15.7, 53.3, 54.2, 75.5]); marks.sort()
	if c.fin:
		marks.append_array([8.0, 31.0, 36.0, 41.0, 61.0, 66.0, 70.5, 73.0, 76.5, 79.5, 81.2, 84.0]); marks.sort()
	if not c.claps.is_empty(): marks.append_array([5.0, 6.2, 18.2, 26.5, 44.0]); marks.sort()
	while c.state != "end":
		await get_tree().process_frame
		for q in c.rolls:
			if q.st == 0 and c.now >= q.a and c.now >= q.a + q.hit * (q.b - q.a) / (q.n + 1.0) / minf(1.0, skill * 1.3):
				c.clap()
		if c.fin and c.fin.st == 1:                     # 奇蹟覺醒：左右快搖
			c.target = 2.0 if int(c.now * (8.0 if skill >= 1.0 else 3.0)) % 2 else 0.0
			if marks.size() > 0 and c.now >= marks[0]:
				await shot("l_%s_%s_%04d" % [c.args.song, c.args.diff, int(marks.pop_front() * 100)])
			continue
		for q in c.claps:
			if q.st == 0 and c.now >= q.t and hash(int(q.t * 1000)) % 100 < skill * 100.0:
				c.clap()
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
		if c.gauge >= 1.0 and c.now > c.song.flip_at and skill > 0.3:
			c.flip()
		if marks.size() > 0 and c.now >= marks[0]:
			await shot("l_%s_%s_%04d" % [c.args.song, c.args.diff, int(marks.pop_front() * 100)])
