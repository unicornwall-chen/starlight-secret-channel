extends Node
## 進度與存檔。開遊戲就自動讀檔；每次有變動就存。

const SAVE_PATH := "user://starlight_save.json"

var choices: Dictionary = {}          # {集數: {節點: {genki:1}}}，重玩同一題會蓋掉，不會重複加分
var flags: Dictionary = {}
var cleared: Dictionary = {}          # {集數: {rating, secret}}
var points := 600
var stardust := 0
var owned: Dictionary = {}            # {卡片: 張數}
var fresh: Dictionary = {}            # 還沒看過的新卡
var dry: Dictionary = {}              # {集數: 連續幾次沒抽到新卡}
var notice := ""                       # 主選單要告訴玩家的事
var best: Dictionary = {}             # {歌曲_難度: {rating, combo}}
var ep_id := "e01"
var node_id := ""
var volume := {"music": 0.8, "sfx": 0.9}
var offset_ms := 0
var tutorial_done := false
var title_id := 3                      # 定案：放學後的星光約定（0～8，見 archive/README.md）
var menu_style := 2                    # 定案：節目牆（0 夢幻彩虹 1 演唱會海報 2 節目牆 3 星光舞台）
var soft_flash := false                # 設定：閃光柔和一點
var last_live: Dictionary = {}        # 最近一次 LIVE 結果 {rating, resonance, flip}

func _ready() -> void:
	load_game()

func stats() -> Dictionary:
	var s := {"genki": 0, "sync": 0, "surprise": 0}
	for ep in choices.values():
		for e in ep.values():
			for k in e:
				if s.has(k):
					s[k] += int(e[k])
	return s

func choose(ep: String, node: String, effects: Dictionary) -> void:
	if not choices.has(ep):
		choices[ep] = {}
	choices[ep][node] = effects

func secrets() -> int:
	var n := 0
	for c in cleared.values():
		n += 1 if c.get("secret", false) else 0
	return n

## 結局 B：驚喜度最高，或前九集的隱藏花絮全部解鎖；其他是結局 A
## 已經看過其中一個結局，重看第 10 集就會播另一個
func evaluate_season1_ending() -> String:
	var s := stats()
	var e := "B" if s.surprise > maxi(s.genki, s.sync) or secrets() - (1 if cleared.get("e10", {}).get("secret", false) else 0) >= 9 else "A"
	var seen: String = flags.get("endings", "")
	return seen.replace("A", "-").replace("B", "A").replace("-", "B") if seen.length() == 1 and seen == e else e

func saw_ending(e: String) -> void:
	var seen: String = flags.get("endings", "")
	if not e in seen: flags["endings"] = seen + e

func add_card(id: String) -> bool:
	var is_new := not owned.has(id)
	owned[id] = int(owned.get(id, 0)) + 1
	if is_new:
		fresh[id] = true
		_complete()
	else:
		stardust += DUST[int(card(id).get("stars", 2))]
	return is_new

## 全季其他卡片都收齊，就送紀念卡
func _complete() -> void:
	for c in cards():
		if c.src == "complete" and not owned.has(c.id) and count() == cards().size() - 1:
			owned[c.id] = 1
			fresh[c.id] = true
			notice = "恭喜！第一季的卡片全部收齊了！\n得到 5 星紀念卡「%s」" % c.name

func count() -> int:
	return cards().filter(func(c: Dictionary) -> bool: return owned.has(c.id)).size()

# ---------- 卡片：一集一個卡池，看完那一集才開放，不會先抽到還沒登場的角色 ----------
const DUST := {2: 10, 3: 20, 4: 50, 5: 120}          # 重複時換成星塵
const PRICE := {2: 40, 3: 80, 4: 160, 5: 400}        # 用星塵換指定卡片
const RATE := {2: 62.0, 3: 30.0, 4: 8.0}
const GUARD := 5                                      # 每 5 次一定有 1 張新卡

var _cards: Array = []

func cards() -> Array:
	if _cards.is_empty():
		_cards = json("res://data/cards_db.json").cards
	return _cards

func card(id: String) -> Dictionary:
	for c in cards():
		if c.id == id:
			return c
	return {}

## 已經做好的集數 [{no, id, title…}]
func ready_eps() -> Array:
	var r: Array = []
	var i := 0
	for e in json("res://data/episodes_index.json").episodes:
		i += 1
		if e.get("ready", false):
			e["no"] = i
			r.append(e)
	return r

## 前一集看完才能播下一集
func playable(ep: String) -> bool:
	var before := ""
	for e in ready_eps():
		if e.id == ep:
			return before == "" or cleared.has(before)
		before = e.id
	return false

## 下一集還沒看的
func next_ep() -> Dictionary:
	for e in ready_eps():
		if not cleared.has(e.id):
			return e
	return {}

func song(id: String) -> Dictionary:
	for s in json("res://data/songs_db.json").songs:
		if s.id == id:
			return s
	return {}

func opened(ep: String) -> bool:
	return cleared.has(ep)

func of(ep: String, src := "") -> Array:
	return cards().filter(func(c: Dictionary) -> bool: return c.ep == ep and (src == "" or c.src == src))

func missing(ep: String) -> Array:
	return of(ep, "gacha").filter(func(c: Dictionary) -> bool: return not owned.has(c.id))

func draw(ep: String) -> Dictionary:
	var left := missing(ep)
	var c: Dictionary
	if left.size() > 0 and int(dry.get(ep, 0)) >= GUARD - 1:
		c = left[randi() % left.size()]
	else:
		var pool := of(ep, "gacha")
		var stars := {}
		var sum := 0.0
		for x in pool:
			if not stars.has(int(x.stars)):
				stars[int(x.stars)] = true
				sum += RATE[int(x.stars)]
		var r := randf() * sum
		var hit := 2
		for s in stars:
			hit = s
			r -= RATE[s]
			if r <= 0.0:
				break
		pool = pool.filter(func(x: Dictionary) -> bool: return int(x.stars) == hit)
		c = pool[randi() % pool.size()]
	dry[ep] = int(dry.get(ep, 0)) + 1 if owned.has(c.id) else 0
	return c

## 舊版會先抽到還沒登場的角色：收回並退還星光
func _refund() -> void:
	var n := 0
	for id in owned.keys():
		var c := card(id)
		if c.is_empty() or not opened(c.ep) and c.src == "story" and c.ep != "e01":
			n += int(owned[id])
			owned.erase(id)
			fresh.erase(id)
	if n > 0:
		points += n * 300
		notice = "抽卡機改成分集卡池了！\n之前先抽到的 %d 張還沒登場的卡片\n已退還 %d 星光" % [n, n * 300]

func clear_episode(ep: String, rating: float, secret: bool) -> void:
	if not cleared.has(ep):
		points += 600        # 第一次看完一集的獎勵
	var c: Dictionary = cleared.get(ep, {})
	cleared[ep] = {"rating": maxf(rating, c.get("rating", 0.0)), "secret": secret or c.get("secret", false)}

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 2, "dry": dry, "choices": choices, "flags": flags, "cleared": cleared, "points": points, "stardust": stardust, "owned": owned, "fresh": fresh,
			"best": best, "ep_id": ep_id, "node_id": node_id, "volume": volume, "offset_ms": offset_ms, "tutorial_done": tutorial_done, "soft_flash": soft_flash, "last_live": last_live}))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k in ["choices", "flags", "cleared", "owned", "fresh", "best", "last_live", "dry"]:
		if typeof(d.get(k)) == TYPE_DICTIONARY:
			set(k, d[k])
	if typeof(d.get("volume")) == TYPE_DICTIONARY:
		volume.merge(d.volume, true)
	points = int(d.get("points", points))
	stardust = int(d.get("stardust", 0))
	offset_ms = int(d.get("offset_ms", 0))
	ep_id = str(d.get("ep_id", "e01"))
	node_id = str(d.get("node_id", ""))
	tutorial_done = bool(d.get("tutorial_done", false))
	soft_flash = bool(d.get("soft_flash", false))
	flags.merge({"candy": "bubble", "team": "星光閃電"})
	if int(d.get("v", 1)) < 2:
		_refund()
	return true

func reset_all() -> void:
	for k in ["choices", "flags", "cleared", "owned", "fresh", "best", "last_live", "dry"]:
		set(k, {})
	points = 600
	stardust = 0
	ep_id = "e01"
	node_id = ""
	tutorial_done = false
	save_game()

static func json(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if typeof(d) == TYPE_DICTIONARY else {}

# ---------- 音樂收藏 ----------
var _tracks: Array = []

func tracks() -> Array:
	if _tracks.is_empty():
		_tracks = json("res://data/tracks.json").tracks
	return _tracks

## 看完那一集才算取得；沒寫集數的（主題曲、抽卡音樂）一開始就有
func has_track(t: Dictionary) -> bool:
	return t.ready and (t.ep == "" or cleared.has(t.ep))
