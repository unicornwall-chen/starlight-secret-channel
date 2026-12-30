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
var best: Dictionary = {}             # {歌曲_難度: {rating, combo}}
var ep_id := "e01"
var node_id := ""
var volume := {"music": 0.8, "sfx": 0.9}
var offset_ms := 0
var tutorial_done := false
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

## 結局 B：驚喜度最高，或十集隱藏花絮全部解鎖；其他是結局 A
func evaluate_season1_ending() -> String:
	var s := stats()
	return "B" if s.surprise > maxi(s.genki, s.sync) or secrets() >= 10 else "A"

func add_card(id: String) -> bool:
	var is_new := not owned.has(id)
	owned[id] = int(owned.get(id, 0)) + 1
	if is_new:
		fresh[id] = true
	else:
		stardust += 25
	return is_new

func clear_episode(ep: String, rating: float, secret: bool) -> void:
	var c: Dictionary = cleared.get(ep, {})
	cleared[ep] = {"rating": maxf(rating, c.get("rating", 0.0)), "secret": secret or c.get("secret", false)}

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 1, "choices": choices, "flags": flags, "cleared": cleared, "points": points, "stardust": stardust, "owned": owned, "fresh": fresh,
			"best": best, "ep_id": ep_id, "node_id": node_id, "volume": volume, "offset_ms": offset_ms, "tutorial_done": tutorial_done, "last_live": last_live}))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k in ["choices", "flags", "cleared", "owned", "fresh", "best", "last_live"]:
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
	return true

func reset_all() -> void:
	for k in ["choices", "flags", "cleared", "owned", "fresh", "best", "last_live"]:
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
