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

## arts：立繪檔名；依序是 站、唱、跳（只有一張也可以）；8 張以上就當成完整舞步輪流跳
func setup(arts: Array) -> void:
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
