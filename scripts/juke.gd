extends Node
## 音樂播放器的聲音。網頁版用 web/shell.html 的 JUKE（<audio>），電腦版用 AudioStreamPlayer
var js: JavaScriptObject
var L: Array = []
var i := -1
var one := false
var mix := false
var fake := false
var _p: AudioStreamPlayer
var _t := 0.0
var _on := false

func _ready() -> void:
	fake = Au.fake
	if OS.has_feature("web") and not fake:
		js = JavaScriptBridge.get_interface("JUKE")
	_p = AudioStreamPlayer.new()
	add_child(_p)

## 每首：{id, kind, title, sub, a, b, len}
func setup(list: Array) -> void:
	L = list
	if js:
		js.list(JSON.stringify(L.map(func(e: Dictionary) -> Dictionary: return {"u": _url(e), "t": e.title, "s": e.sub, "a": e.a, "b": e.b})))
	volume()

func _url(e: Dictionary) -> String:
	return ("full/" if e.kind == "song" else "music/") + str(e.id) + ".mp3"

func play(k: int) -> void:
	i = posmod(k, L.size())
	_t = 0.0
	_on = true
	if js: js.play(i)
	elif not fake:
		_p.stream = AudioStreamMP3.load_from_file("res://web/" + _url(L[i]))
		_p.volume_db = linear_to_db(maxf(0.0001, float(StoryManager.volume.music)))
		_p.stream_paused = false
		_p.play(L[i].a)

func step(d: int) -> void:
	if js:
		if d > 0: js.next()
		else: js.prev()
		return
	if d < 0 and pos() > 4.0:
		play(i)
	elif mix and L.size() > 2:
		var k := i
		while k == i: k = randi() % L.size()
		play(k)
	else:
		play(i + d)

func toggle() -> void:
	if js: js.toggle()
	elif i < 0: play(0)
	else:
		_on = not _on
		_p.stream_paused = not _on

func seek(t: float) -> void:
	_t = t
	if js: js.seek(t)
	elif not fake and i >= 0: _p.seek(t + float(L[i].a))

func modes(o: bool, m: bool) -> void:
	one = o
	mix = m
	if js:
		js.one(o)
		js.mix(m)

func volume() -> void:
	if js: js.vol(float(StoryManager.volume.music))

func playing() -> bool:
	return bool(js.on) if js else _on

func waiting() -> bool:
	return bool(js.wait) if js else false

func failed() -> bool:
	return int(js.err) == 1 if js else false

func pos() -> float:
	if js: return float(js.pos)
	if fake or i < 0: return _t
	return maxf(0.0, _p.get_playback_position() - float(L[i].a))

func _process(d: float) -> void:
	if js:
		i = int(js.idx)
		return
	if i < 0 or not _on:
		return
	_t += d
	if pos() >= float(L[i].len) - 0.05:
		play(i) if one else step(1)

func _exit_tree() -> void:
	if js: js.stop()
