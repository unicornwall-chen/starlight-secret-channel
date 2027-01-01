extends Node2D
## 會跳舞的立繪：單張圖也能踏步、扭腰、甩頭髮；有多個姿勢時跟著拍子切換。
## position＝腳底中心，tall＝身高（像素）

const SHADER := "shader_type canvas_item;
uniform float beat; uniform float energy = 1.0; uniform vec2 box = vec2(300.0, 400.0);
void vertex() {
	float h = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float s = sin(beat * PI);
	float hip = smoothstep(0.06, 0.42, h) * (1.0 - 0.9 * smoothstep(0.5, 0.9, h));
	VERTEX.x += s * box.x * 0.055 * hip * energy;
	VERTEX.x -= sin(beat * PI - 0.55) * box.x * 0.032 * smoothstep(0.55, 1.0, h) * energy;
	VERTEX.y += (1.0 - abs(s)) * box.y * 0.022 * smoothstep(0.02, 0.36, h) * energy;
	float foot = 1.0 - smoothstep(0.05, 0.27, h);
	float side = s > 0.0 ? smoothstep(-0.01, 0.07, x) : smoothstep(-0.01, 0.07, -x);
	VERTEX.y -= foot * side * abs(s) * box.y * 0.034 * energy;
	float e = smoothstep(0.2, 0.5, abs(x));
	VERTEX.y += sin(beat * PI * 2.0 - 1.3) * box.y * 0.016 * e * energy;
	VERTEX.x += sin(beat * PI - 1.1) * box.x * 0.04 * e * smoothstep(0.15, 0.6, h) * energy;
}"
const SETS := {"kanade": ["kanade_d1", "kanade_d2", "kanade_d3", "kanade_d4", "kanade_d5", "kanade_d6", "kanade_d7", "kanade_d8"], "rion": ["rion_d1", "rion_d2", "rion_d3", "rion_d4"],
	"moe": ["moe_idle", "moe_wave", "moe_jump"], "mei": ["mei_idle", "mei_idea", "mei_jump"], "lilith": ["lilith_d1", "lilith_d2", "lilith_d4", "lilith_d3"], "lilith_fes": ["lilith_k3", "lilith_k2", "lilith_k1", "lilith_k4"], "mieru": ["mieru_idle", "mieru_sing", "mieru_jump"], "nagi": ["nagi_d1", "nagi_d2", "nagi_d3", "nagi_d4"], "suzu": ["suzu_idle", "suzu_beat", "suzu_jump"], "yu": ["yu_idle", "yu_read", "yu_step"], "sara": ["sara_idle", "sara_open", "sara_float"], "kself": ["kself_d1", "kself_d2", "kself_d3", "kself_d4"], "rself": ["rself_d1", "rself_d2", "rself_d3", "rself_d4"]}
const NX := 16
const NY := 26

var tall := 400.0
var energy := 1.0
var busy := false                # 副歌：換姿勢快一倍
var tint := Color.WHITE
var _poses: Array = []           # [{tex, mesh}]
var _seq: Array = []             # [[第幾張, 要不要左右翻]]
var _hot: Array = []             # 副歌用的順序
var _cur: Dictionary = {}
static var _info: Dictionary = {}
var _m: MeshInstance2D
var _mat: ShaderMaterial
var _step := -1
var _since := 9.0
var _last := 0.0
# 連續動畫（從跳舞影片做的，見 tools/film.py）：照拍子決定播到第幾格
static var _films: Dictionary = {}
var film: Dictionary = {}
var _fs: Sprite2D
var _ghost: Sprite2D             # 換段時上一格淡出
var _fi := -1
var _fk := ""
var _fade := 9.0
var _hold := 0.0
var shift := 0.0                 # 第幾拍是副歌的第一拍，舞步從這裡對齊

# 整首歌的跳舞影片（網頁版，見 tools/dance_video.py 和 web/shell.html 的 DANCE）；還沒下載好或放不出來時用上面的圖片版
const VIDEO := "shader_type canvas_item;
uniform vec3 tone = vec3(1.0);
void fragment() {
	vec2 u = UV;
	float a = smoothstep(0.06, 0.94, texture(TEXTURE, u + vec2(0.0, 0.5)).r);
	COLOR = vec4(texture(TEXTURE, u).rgb * tone, a * COLOR.a);
}"
static var _vmeta: Dictionary = {}
static var _vjs: JavaScriptObject
static var _vtex: ImageTexture
static var _vsong := ""
var song_t := -1.0               # 歌曲播到第幾秒（還沒開始＝-1）
var _vs: Sprite2D
var _vt := -2.0
var _still := 0.0
var _lead := false               # 同一支影片有好幾個角色時，只由第一個負責更新

## 這首歌有影片、影片裡有這個角色才會用
func use_video(sid: String, id: String) -> void:
	if not OS.has_feature("web"): return
	if _vmeta.is_empty(): _vmeta = StoryManager.json("res://data/dance_video.json")
	var m: Dictionary = _vmeta.get(sid, {})
	if m.is_empty() or not id in m.chars: return
	if _vsong != sid:
		_vjs = JavaScriptBridge.get_interface("DANCE")
		if _vjs == null: return
		_vsong = sid
		_lead = true
		_vjs.open(sid, int(m.v), int(m.w), int(m.h))
		_vtex = ImageTexture.create_from_image(Image.create_empty(int(m.w), int(m.h), false, Image.FORMAT_RGBA8))
	_vs = Sprite2D.new()
	_vs.texture = _vtex
	_vs.centered = false
	_vs.region_enabled = true
	_vs.region_rect = Rect2(m.chars.find(id) * m.cell[0], 0, m.cell[0], m.cell[1])
	_vs.offset = Vector2(-m.cell[0] * 0.5, -m.foot)
	_vs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sh := Shader.new()
	sh.code = VIDEO                # 要先填好程式再掛到材質上，不然透明度不會生效
	var mt := ShaderMaterial.new()
	mt.shader = sh
	_vs.material = mt
	_vs.visible = false
	_vs.set_meta("tall", float(m.tall))
	add_child(_vs)

static var _vok := false
func _video(d: float) -> bool:
	if _lead:
		_still = 0.0 if absf(song_t - _vt) > 0.0001 else _still + d
		_vt = song_t
		_vok = bool(_vjs.tick(song_t, _still < 0.12))
	_vs.visible = _vok
	if _vok:
		_vs.scale = Vector2.ONE * tall / float(_vs.get_meta("tall"))
		_vs.material.set_shader_parameter("tone", Vector3(tint.r, tint.g, tint.b))
	return _vok

func _exit_tree() -> void:
	if _lead and _vjs:
		_vjs.close()
		_vsong = ""
		_vtex = null
		_vok = false

## arts：立繪檔名；依序是 站、唱、跳（只有一張也可以）；8 張以上就當成完整舞步輪流跳
func setup(arts: Array, film_id := "") -> void:
	_film(film_id)
	if _m == null:
		_m = MeshInstance2D.new()
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER
		_m.material = _mat
		add_child(_m)
	_poses.clear()
	_hot = []
	if _info.is_empty():
		_info = StoryManager.json("res://data/dance.json")
	for a in arts:
		var t: Texture2D = load("res://assets/chars/%s.webp" % a)
		var q: Array = _info.get(a, [1.0, 0.0, 0.0])     # [身高比例, 離地, 身體中心偏移]
		_poses.append({"tex": t, "ratio": float(t.get_width()) / t.get_height(), "h": q[0], "lift": q[1], "cx": q[2]})
	match arts.size():
		1: _seq = [[0, 0], [0, 1]]
		2: _seq = [[0, 0], [1, 0], [0, 1], [1, 1]]
		3: _seq = [[0, 0], [1, 0], [2, 0], [1, 1], [0, 1], [1, 0], [2, 1], [1, 1]]
		4:
			_seq = [[0, 0], [1, 0], [0, 1], [3, 0], [1, 1], [3, 1]]
			_hot = [[2, 0], [1, 0], [2, 1], [0, 0], [1, 1], [3, 0]]
		8:
			_seq = [[0, 0], [1, 0], [3, 0], [6, 0], [2, 0], [1, 1], [3, 1], [0, 1]]
			_hot = [[4, 0], [6, 0], [0, 0], [5, 0], [4, 1], [7, 0], [2, 0], [3, 0]]
		_:
			_seq = []
			for i in arts.size(): _seq.append([i, 0])
	if _hot.is_empty():
		_hot = _seq
	_step = -1
	_pick(_seq[0])

func _film(id: String) -> void:
	if _films.is_empty(): _films = StoryManager.json("res://data/films.json")
	film = _films.get(id, {})
	if film.is_empty():
		if _fs:
			_fs.visible = false
			_ghost.visible = false
			_m.visible = true
		return
	if not film.has("tex"):
		film.tex = []
		for i in film.pages: film.tex.append(load("res://assets/films/%s_%d.webp" % [id, i]))
	if _fs == null:
		_ghost = Sprite2D.new()
		_fs = Sprite2D.new()
		for q in [_fs, _ghost]:
			q.centered = false
			q.region_enabled = true
			q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			add_child(q)
	_fs.visible = true

func _film_dance(b: float, d: float) -> void:
	var T: Array = film.hot if busy else film.verse
	var len: float = T[-1][0]
	var lap := int(floorf(b / len))
	var p := b - lap * len
	var i := T.size() - 2
	while i > 0 and T[i][0] > p: i -= 1
	var u := clampf((p - T[i][0]) / maxf(0.001, T[i + 1][0] - T[i][0]), 0.0, 1.0)
	var at: float = lerpf(T[i][1], T[i + 1][1], u)
	var rate := absf(T[i + 1][1] - T[i][1]) / maxf(0.001, T[i + 1][0] - T[i][0])
	_hold = move_toward(_hold, 1.0 if i < T.size() - 2 and rate < 26.0 and rate > 0.0 and at > 90.0 and not (at > 113.0 and at < 157.0) else 0.0, d * 5.0)
	var flip: int = int(T[i][2]) ^ (lap & 1 if busy else 0)      # 副歌每輪左右交換
	var F: Array = film.frames
	var n := 0
	for j in F.size():
		if absf(F[j][0] - at) <= absf(F[n][0] - at): n = j
	_fade += d
	var key := "%s%d%d" % [busy, lap, flip]
	if _fi >= 0 and key != _fk and not (absf(F[n][0] - 139.0) < 2.0 and absf(F[_fi][0] - 127.0) < 2.0):   # 轉圈中間的翻面不用淡接
		for k in ["texture", "region_rect", "offset", "scale", "skew"]: _ghost.set(k, _fs.get(k))
		_fade = 0.0
	_fk = key
	_fi = n
	var f: Array = F[n]
	var k: float = tall / film.tall
	_fs.texture = film.tex[f[1]]
	_fs.region_rect = Rect2(f[2], f[3], f[4], f[5])
	_fs.offset = Vector2(f[6] - film.foot[0], f[7] - film.foot[1])
	# 停住的姿勢也跟著拍子律動：膝蓋輕壓、身體左右搖
	_fs.scale = Vector2(-k if flip else k, k * (1.0 + 0.006 * sin(b * TAU) - 0.022 * _hold * (0.5 + 0.5 * cos(b * TAU))))
	_fs.skew = 0.045 * _hold * sin(b * PI)
	_fs.self_modulate = tint
	_ghost.visible = _fade < 0.09
	_ghost.self_modulate = Color(tint, 1.0 - _fade / 0.09)

func _pick(q: Array) -> void:
	var p: Dictionary = _poses[q[0]]
	_cur = p
	if not p.has("mesh"):
		p.mesh = _grid(p.ratio)
	_m.mesh = p.mesh
	_m.texture = p.tex
	_mat.set_shader_parameter("box", Vector2(p.ratio, 1.0) * 1000.0)

static func _grid(ratio: float) -> ArrayMesh:
	var v := PackedVector2Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	for y in NY + 1:
		for x in NX + 1:
			var q := Vector2(float(x) / NX, float(y) / NY)
			u.append(q)
			v.append(Vector2((q.x - 0.5) * ratio, q.y - 1.0) * 1000.0)
			if x < NX and y < NY:
				var a := y * (NX + 1) + x
				ix.append_array([a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m

## 每一格呼叫：b＝第幾拍（可以是小數）
func dance(b: float, d: float) -> void:
	if _m == null:
		return
	if _vs and _video(d):
		_m.visible = false
		if _fs:
			_fs.visible = false
			_ghost.visible = false
		return
	if _fs and not film.is_empty(): _fs.visible = true
	elif film.is_empty(): _m.visible = true
	if not film.is_empty():
		_m.visible = false
		_film_dance(b - shift, d)
		return
	var every := 1.0 if busy and _poses.size() > 1 else 2.0
	var i := int(floorf(b / every))
	var sq := _hot if busy else _seq
	var now: Array = sq[posmod(i, sq.size())]
	_since += d
	if i != _step:
		_step = i
		_since = 0.0
		_pick(now)
	var turn := clampf(_since / 0.17, 0.0, 1.0)            # 換姿勢時像轉身一樣縮一下
	var sx := lerpf(0.55, 1.0, 1.0 - pow(1.0 - turn, 3.0))
	var hop := sin(clampf(_since / 0.24, 0.0, 1.0) * PI) * 26.0 * energy
	var mir := -1.0 if now[1] else 1.0
	_mat.set_shader_parameter("beat", b * mir)
	_mat.set_shader_parameter("energy", energy)
	var k: float = tall / 1000.0 * _cur.h
	_m.scale = Vector2(k * sx * mir, k * (1.0 + (1.0 - sx) * 0.12))
	_m.position = Vector2(-_cur.cx * _cur.ratio * 1000.0 * k * sx * mir, -(hop / 400.0 + _cur.lift) * tall)
	_m.rotation = sin(b * PI) * 0.03 * energy
	_m.self_modulate = tint
