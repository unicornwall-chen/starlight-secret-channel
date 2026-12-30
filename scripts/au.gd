extends Node
## 音樂與音效。網頁版的音樂交給瀏覽器播（見 web/shell.html 的 BGM），歌曲位置才會準。

const DIR := "res://web/music/"
var meta: Dictionary
var js: JavaScriptObject
var fake := false              # 自動測試：不用真的聲音，照時間走
var cur := ""
var _vol := 1.0
var _p: AudioStreamPlayer
var _t := -1.0                 # fake 用
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _sfx: Dictionary = {}
var _tw: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	meta = StoryManager.json("res://data/music.json")
	fake = OS.get_cmdline_user_args().has("--bot") or DisplayServer.get_name() == "headless"
	if OS.has_feature("web"):
		js = JavaScriptBridge.get_interface("BGM")
	_p = AudioStreamPlayer.new()
	add_child(_p)
	for i in 14:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_pool.append(a)

func _process(d: float) -> void:
	if fake and _t >= 0.0:
		_t += d
	if _p.playing and cur != "" and meta[cur].b > 0.0 and _p.get_playback_position() >= meta[cur].b:
		_p.seek(meta[cur].a)

func _gain() -> float:
	return _vol * float(StoryManager.volume.music)

func preload_music(n: String) -> void:
	if js:
		js.load(n)

func is_ready(n: String) -> bool:
	return bool(js.ready(n)) if js else true

## from：從第幾秒開始（歌曲本身的時間，不含檔頭空白）
func play(n: String, vol := 1.0, from := 0.0) -> void:
	if n == "":
		stop()
		return
	if n == cur and from == 0.0 and meta[n].b > 0.0:
		volume(vol)
		return
	cur = n
	_vol = vol
	var m: Dictionary = meta[n]
	if fake:
		_t = from
	elif js:
		js.play(n, m.a, m.b, m.on, _gain(), from)
	else:
		if _tw: _tw.kill()
		_p.stream = AudioStreamMP3.load_from_file(DIR + n + ".mp3")
		_p.volume_db = linear_to_db(maxf(_gain(), 0.0001))
		_p.play(m.a + from)

func stop(fade := 0.6) -> void:
	cur = ""
	_t = -1.0
	if js:
		js.stop(fade)
	elif _p.playing:
		if _tw: _tw.kill()
		_tw = create_tween()
		_tw.tween_property(_p, "volume_db", -60.0, fade)
		_tw.tween_callback(_p.stop)

func volume(v: float = -1.0) -> void:
	if v >= 0.0:
		_vol = v
	if js:
		js.vol(_gain())
	else:
		_p.volume_db = linear_to_db(maxf(_gain(), 0.0001))

## 耳朵現在聽到的歌曲秒數；還沒開始是 -1
func pos() -> float:
	if fake:
		return _t
	if js:
		return float(js.pos())
	if not _p.playing or cur == "":
		return -1.0
	return _p.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() - meta[cur].a

## 現在是第幾拍（主題曲、主打歌都是 120 拍）
func beat() -> float:
	var p := pos()
	return (p - (0.141 if cur == "theme" else 0.0416)) / 0.4999 if p >= 0.0 else Time.get_ticks_msec() / 500.0

func sfx(n: String, vol := 1.0, pitch := 1.0) -> void:
	if fake or n == "":
		return
	if not _sfx.has(n):
		var p := "res://assets/sfx/%s.wav" % n
		if not ResourceLoader.exists(p):
			push_warning("缺音效 " + n)
			return
		_sfx[n] = load(p)
	var a := _pool[_i]
	_i = (_i + 1) % _pool.size()
	a.stream = _sfx[n]
	a.pitch_scale = pitch
	a.volume_db = linear_to_db(maxf(vol * float(StoryManager.volume.sfx), 0.0001))
	a.play()
