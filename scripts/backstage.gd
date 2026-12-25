extends Node3D
## 1.23.1: 골목 문화회관의 무대 뒤, 공연자만 쓰는 곳. 문화회관(auditorium.gd)이 다 짓고 나서 만든다. 좌표는 문화회관 것.
## 대강당: 무대 양옆 벽의 방화문 → 서쪽 복도(공연자 화장실 · 분장실), 동쪽 복도(공연 준비실 · 탈의실).
## 소강당: 무대 뒤 벽의 두 문 → 뒤 복도(짐 칸, 준비실 · 탈의실 · 공연자 화장실).
## 바닥은 그 무대와 같은 높이, 천장은 바닥에서 2.8 m. 문은 모두 열고 닫는다 (Floors.doors, 이름 "bdoor:…").
## 방마다 따로 합친다 (Mk.merge): 휴대폰에서 한 덩어리를 비추는 등이 몇 개뿐이게. 문짝과 거울은 합치지 않는다 (_dn).

const F := 1.0
const FS := 0.95
const H := 2.8
const NEUTRAL := Color(1.0, 0.95, 0.88)
const COOL := Color(0.93, 0.96, 1.0)
const WARM := Color(1.0, 0.85, 0.68)

var a  # 문화회관 (auditorium.gd)
var fl: Floors
var O := Vector3(160.0, 0.0, 0.0)
var _dn: Node3D
var _q := 2

var paint: Material
var paint_w: Material
var paint_g: Material
var accent: Material
var ceil_t: Material
var ceil_w: Material
var vinyl: Material
var vinyl_b: Material
var wood_f: Material
var carpet: Material
var tile_f: Material
var tile_w: Material
var veneer: Material
var oak: Material
var walnut: Material
var hpl: Material
var quartz: Material
var lacquer: Material
var frame_m: Material
var fire_m: Material
var ss: Material
var chrome: Material
var alu: Material
var rubber: Material
var ceramic: Material
var white: Material
var black: Material
var dark: Material
var glass: Material
var led: Material
var led_w: Material
var locker_m: Material
var brass: Material
var red: Material
var ink := Color("#24282d")

static var _texs := {}


## 1.24.2: 재료와 문 노드만 먼저 (문화회관 로비 · 강당 · 부조종실이 무대 뒤 부품을 쓴다)
func prep() -> void:
	if _dn != null:
		return
	_q = int(Save.data.quality)
	_mats()
	_dn = Node3D.new()
	add_child(_dn)


func build() -> void:
	prep()
	_west()
	_east()
	_small()
	_stage_small()
	_stage_big()


# --- 재료 -------------------------------------------------------------------------------------------

func _mats() -> void:
	paint = Floors._surf("", 1.0, 0.93, "paper_n", 0.22, "", Color("#dfdbd3"))
	paint_w = Floors._surf("", 1.0, 0.93, "paper_n", 0.22, "", Color("#efebe3"))
	paint_g = Floors._surf("", 1.0, 0.93, "paper_n", 0.22, "", Color("#d2d8da"))
	accent = Floors._surf("", 1.0, 0.93, "paper_n", 0.25, "", Color("#5c7166"))
	ceil_t = _acoustic()
	ceil_w = Floors._surf("", 1.0, 0.6, "paper_n", 0.08, "", Color("#f3f3f0"))
	vinyl = _speckle("bs_vinyl", Color("#b2ada3"), [Color("#8a857c"), Color("#d4d0c8"), Color("#6d6961")])
	vinyl_b = _speckle("bs_vinyl_b", Color("#a3acb0"), [Color("#7d878c"), Color("#c9d0d3"), Color("#5f686d")])
	wood_f = Floors._surf("floor_wood", 0.625, 1.0, "floor_wood_n", 0.7, "floor_wood_r", Color("#efd9bb"), 0.15)
	carpet = _carpet()
	tile_f = WcLook.slab("bs_f", [Color("#8c8d8f"), Color("#939496"), Color("#86878a")], Color("#69696b"))
	tile_w = WcLook.slab("bs_w", [Color("#eeeeea"), Color("#f2f1ed"), Color("#ebebe6")], Color("#d5d4ce"))
	veneer = Floors._surf("wood", 0.9, 0.45, "wood_n", 0.35, "", Color("#c99f72"))
	oak = Floors._surf("wood", 0.9, 0.5, "wood_n", 0.35, "", Color("#b8885c"))
	walnut = Floors._surf("wood", 0.9, 0.5, "wood_n", 0.35, "", Color("#6e4a32"))
	hpl = Floors._surf("wood", 0.9, 0.42, "wood_n", 0.2, "", Color("#ddcdb4"))
	quartz = Floors._surf("marble", 0.834, 0.25, "", 1.0, "", Color("#f1efe9"))
	lacquer = Mk.mat(Color("#f0ede6"), 0.35)
	frame_m = Mk.mat(Color("#646a70"), 0.45, 0.25)
	fire_m = Mk.mat(Color("#3d4247"), 0.42, 0.2)
	ss = Mk.mat(Color("#b8bcc0"), 0.32, 0.85)
	chrome = Mk.chrome()
	alu = Mk.mat(Color("#c9ccd0"), 0.35, 0.7)
	rubber = Mk.mat(Color("#37383a"), 0.8)
	ceramic = Mk.mat(Color("#f4f4f1"), 0.12)
	white = Mk.mat(Color("#f1f1ee"), 0.4)
	black = Mk.mat(Color("#18191b"), 0.5)
	dark = Mk.mat(Color("#2a2c30"), 0.45, 0.2)
	glass = Mk.glass(Color(0.78, 0.86, 0.9, 0.25))
	led = Mk.glow(Color("#f3f5f2"), 1.15)
	led_w = Mk.glow(Color("#fff0da"), 1.05)
	locker_m = Mk.mat(Color("#5d7383"), 0.38, 0.15)
	brass = Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	red = Mk.mat(Color("#c42a32"), 0.35, 0.1)


static func _img_mat(key: String, img: Image, tile: float, rough: float, coat := 0.0) -> StandardMaterial3D:
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = rough
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.35
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_texs[key] = m
	return m


## 천장 흡음 텍스 (60 cm 한 장): 미색 바탕에 잔 구멍과 갈라진 무늬, 둘레는 흰 철 띠
static func _acoustic() -> StandardMaterial3D:
	if _texs.has("acoustic"):
		return _texs["acoustic"]
	var px := 128
	var base := Color("#e8e6e0")
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	img.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for k in 900:
		img.set_pixel(rng.randi_range(3, px - 4), rng.randi_range(3, px - 4), Color("#c2beb5").lerp(base, rng.randf() * 0.5))
	for k in 26:
		var x := rng.randf_range(4.0, px - 4.0)
		var y := rng.randf_range(4.0, px - 4.0)
		var ang := rng.randf() * TAU
		for s in rng.randi_range(3, 7):
			x += cos(ang)
			y += sin(ang)
			ang += rng.randf_range(-0.6, 0.6)
			if x > 3.0 and y > 3.0 and x < px - 4.0 and y < px - 4.0:
				img.set_pixel(int(x), int(y), Color("#cdc9c0"))
	for i in px:
		for e: int in [0, 1, px - 1, px - 2]:
			img.set_pixel(i, e, Color("#f4f4f2"))
			img.set_pixel(e, i, Color("#f4f4f2"))
		img.set_pixel(i, 2, Color("#d2d0ca"))
		img.set_pixel(2, i, Color("#d2d0ca"))
	return _img_mat("acoustic", img, 0.6, 0.95)


## 상업용 비닐 바닥: 바탕 색에 작은 알갱이
static func _speckle(key: String, base: Color, flecks: Array) -> StandardMaterial3D:
	if _texs.has(key):
		return _texs[key]
	var px := 256
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for y in px:
		for x in px:
			var v := rng.randf_range(-0.02, 0.02)
			img.set_pixel(x, y, base.lightened(v) if v > 0.0 else base.darkened(-v))
	for k in 2600:
		var c: Color = flecks[rng.randi_range(0, flecks.size() - 1)]
		var x := rng.randi_range(0, px - 1)
		var y := rng.randi_range(0, px - 1)
		img.set_pixel(x, y, c)
		if rng.randf() < 0.3:
			img.set_pixel((x + 1) % px, y, c)
	return _img_mat(key, img, 1.2, 0.5, 0.12)


## 카펫 타일 (50 cm, 한 장씩 결 방향이 달라 밝기가 조금씩 다르다)
static func _carpet() -> StandardMaterial3D:
	if _texs.has("carpet"):
		return _texs["carpet"]
	var px := 128
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var base := Color("#5a5650")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in px:
		for x in px:
			var tile := (int(x / 64.0) + int(y / 64.0)) % 2
			var c := base.lightened(0.04) if tile == 0 else base.darkened(0.03)
			var v := rng.randf_range(-0.07, 0.07)
			c = c.lightened(v) if v > 0.0 else c.darkened(-v)
			if x % 64 == 0 or y % 64 == 0:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	return _img_mat("carpet", img, 1.0, 1.0)


# --- 돕는 것 ----------------------------------------------------------------------------------------

func _node() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	return n


func _bx(p: Node3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: Material, solid := false) -> void:
	var size := Vector3(x1 - x0, y1 - y0, z1 - z0)
	var c := Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
	Mk.box(p, size, c, m)
	if solid:
		_blk(size, c)


func _blk(size: Vector3, c: Vector3, rot := 0.0) -> StaticBody3D:
	return fl._block(size, O + c, rot)


## 문 · 창 구멍이 난 벽. along "x": z t0..t1 두께, a = x 범위 / "z": x t0..t1 두께, a = z 범위. holes: [a0, a1, y0, y1]
func _wall(p: Node3D, along: String, t0: float, t1: float, a0: float, a1: float, y0: float, y1: float, holes: Array, m: Material, solid := true) -> void:
	var cuts: Array[float] = [a0, a1]
	for h: Array in holes:
		cuts.append(float(h[0]))
		cuts.append(float(h[1]))
	cuts.sort()
	for i in cuts.size() - 1:
		var s0 := cuts[i]
		var s1 := cuts[i + 1]
		if s1 - s0 < 0.001 or s0 < a0 or s1 > a1:
			continue
		var mid := (s0 + s1) / 2.0
		var spans: Array = [[y0, y1]]
		for h: Array in holes:
			if mid > float(h[0]) and mid < float(h[1]):
				var nxt: Array = []
				for sp: Array in spans:
					var lo := float(sp[0])
					var hi := float(sp[1])
					if float(h[2]) > lo:
						nxt.append([lo, minf(hi, float(h[2]))])
					if float(h[3]) < hi:
						nxt.append([maxf(lo, float(h[3])), hi])
				spans = nxt
		for sp: Array in spans:
			if float(sp[1]) - float(sp[0]) < 0.01:
				continue
			if along == "x":
				_bx(p, s0, s1, float(sp[0]), float(sp[1]), t0, t1, m, solid)
			else:
				_bx(p, t0, t1, float(sp[0]), float(sp[1]), s0, s1, m, solid)


## 벽에 붙이는 노드: 노드의 +z가 n (방 쪽), at은 벽 면 위
func _on(p: Node3D, at: Vector3, n: Vector3) -> Node3D:
	var k := Node3D.new()
	k.position = at
	k.rotation.y = atan2(n.x, n.z)
	p.add_child(k)
	return k


## 바닥에 놓는 노드: 앞이 -z, yaw는 라디안
func _put(p: Node3D, at: Vector3, yaw: float) -> Node3D:
	var k := Node3D.new()
	k.position = at
	k.rotation.y = yaw
	p.add_child(k)
	return k


func _ax(d: Vector3, len: float) -> Vector3:
	return d.abs() * len


func _txt(p: Node3D, s: String, at: Vector3, w: float, h: float, c: Color, f: Font = null, lit := true, yaw := 0.0) -> Label3D:
	return Loft.text(p, s, at, w, h, c, f if f != null else Mk.font_b, yaw, lit)


## 왼쪽 맞춤 여러 줄 글 (at은 왼쪽 가운데)
func _txt_l(p: Node3D, s: String, at: Vector3, w: float, h: float, c: Color, f: Font = null) -> Label3D:
	var l := _txt(p, s, at, w, h, c, f)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _light(at: Vector3, rng: float, e: float, c: Color, shadow := false) -> OmniLight3D:
	var om := OmniLight3D.new()
	om.position = at
	om.omni_range = rng
	om.light_energy = e
	om.light_color = c
	add_child(om)
	if shadow:
		om.shadow_enabled = _q >= 2
		om.shadow_bias = 0.05
		fl.shadow_lights.append(om)
	return om


## 앉는 자리 (at: 의자 바닥, seat_h: 방석 위 높이, yaw: 앞이 -z인 노드의 회전, stand: 일어나면 설 곳)
func _sit_at(at: Vector3, seat_h: float, yaw: float, stand: Vector3) -> void:
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	Floors.SEATS.append([O + at + Vector3(0, seat_h + 0.01, 0) + fwd * 0.05, yaw, O + stand])


## Floors가 만든 물건을 이 방으로 데려온다 (문화회관 밖에서는 안 보이게, 방과 함께 합쳐지게)
func _adopt(p: Node3D, before: int) -> void:
	var kids := fl.get_children()
	for i in range(before, kids.size()):
		var k := kids[i] as Node3D
		if k != null and not (k is CollisionObject3D):
			k.reparent(p)


## 벽 면을 따라가는 띠에서 문 · 기둥 자리를 뺀 구간들. cuts: [쪽, a0, a1, (문 위 높이)]
func _segs(side: String, a0: float, a1: float, cuts: Array) -> Array:
	var cs: Array = []
	for d: Array in cuts:
		if str(d[0]) == side:
			cs.append(d)
	cs.sort_custom(func(u: Array, v: Array) -> bool: return float(u[1]) < float(v[1]))
	var out: Array = []
	var s := a0
	for d: Array in cs:
		if float(d[1]) > s + 0.01:
			out.append([s, float(d[1])])
		s = maxf(s, float(d[2]))
	if a1 > s + 0.01:
		out.append([s, a1])
	return out


## 방 안쪽 벽 면을 따라 붙는 띠 (걸레받이, 벽 보호대, 타일, 칠). 문 위 높이가 있으면 그 위는 이어 붙인다
func _band(p: Node3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, d: float, m: Material, cuts: Array, sides := "nswe") -> void:
	for side in sides:
		var ax := side == "n" or side == "s"
		var spans: Array = _segs(side, x0 if ax else z0, x1 if ax else z1, cuts)
		for d2: Array in cuts:
			if str(d2[0]) == side and d2.size() > 3 and float(d2[3]) < y1:
				spans.append([float(d2[1]), float(d2[2]), maxf(y0, float(d2[3]))])
		for sp: Array in spans:
			var s0: float = sp[0]
			var s1: float = sp[1]
			var lo: float = y0
			if sp.size() > 2:
				lo = sp[2]
			match side:
				"n":
					_bx(p, s0, s1, lo, y1, z0, z0 + d, m)
				"s":
					_bx(p, s0, s1, lo, y1, z1 - d, z1, m)
				"w":
					_bx(p, x0, x0 + d, lo, y1, s0, s1, m)
				"e":
					_bx(p, x1 - d, x1, lo, y1, s0, s1, m)


## 방 하나: 바닥, 천장, (벽 마감), 걸레받이
func _room(p: Node3D, x0: float, x1: float, z0: float, z1: float, y: float, floor_m: Material, ceil_m: Material, cuts: Array, wall_m: Material = null) -> void:
	_bx(p, x0, x1, y - 0.1, y, z0, z1, floor_m)
	_bx(p, x0, x1, y + H, y + H + 0.08, z0, z1, ceil_m)
	if wall_m != null:
		_band(p, x0, x1, z0, z1, y, y + H, 0.006, wall_m, cuts)
	var sk: Material = tile_f if wall_m == tile_w else rubber
	var wc := _wide(cuts, 0.056)
	_band(p, x0, x1, z0, z1, y, y + 0.09, 0.016, sk, wc)
	_band(p, x0, x1, z0, z1, y + 0.088, y + 0.094, 0.012, sk, wc)


## 1.24.4: 문 자리(높이가 있는 자르기)를 양쪽으로 m씩 넓힌 것. 문틀이 구멍보다 5 cm 바깥까지 나와서,
## 걸레받이와 벽 보호대는 문틀 바깥에서 끝나야 문틀에 박히지 않는다
func _wide(cuts: Array, m: float) -> Array:
	var out: Array = []
	for d: Array in cuts:
		if d.size() > 3:
			out.append([d[0], float(d[1]) - m, float(d[2]) + m, d[3]])
		else:
			out.append(d)
	return out


## 복도 벽 보호대: 회색 비닐 띠와 가운데 알루미늄 띠 (0.85..0.99 m)
func _rail(p: Node3D, x0: float, x1: float, z0: float, z1: float, y: float, cuts: Array, sides: String) -> void:
	var wc := _wide(cuts, 0.07)
	_band(p, x0, x1, z0, z1, y + 0.85, y + 0.99, 0.026, Mk.mat(Color("#8b8f93"), 0.55), wc, sides)
	_band(p, x0, x1, z0, z1, y + 0.905, y + 0.935, 0.03, alu, wc, sides)


## 복도 벽에서 나온 기둥과 두 모서리의 스테인리스 보호대. at: 벽 면 위 바닥 가운데, n: 복도 쪽
func _pilaster(p: Node3D, at: Vector3, n: Vector3, w: float, dd: float, top: float, m: Material) -> void:
	var tt := Vector3(absf(n.z), 0, absf(n.x))
	var size := tt * w + n.abs() * dd + Vector3(0, top - at.y, 0)
	var c := at + n * (dd / 2.0) + Vector3(0, (top - at.y) / 2.0, 0)
	Mk.box(p, size, c, m)
	_blk(size, c)
	for sd: float in [-1.0, 1.0]:
		var corner := at + n * dd + tt * (sd * w / 2.0)
		Mk.box(p, tt * 0.035 + n.abs() * 0.003 + Vector3(0, 1.4, 0), corner + n * 0.0015 - tt * (sd * 0.0175) + Vector3(0, 0.82, 0), ss)
		Mk.box(p, tt * 0.003 + n.abs() * 0.035 + Vector3(0, 1.4, 0), corner + tt * (sd * 0.0015) - n * 0.0175 + Vector3(0, 0.82, 0), ss)
		Mk.box(p, tt * 0.016 + n.abs() * dd + Vector3(0, 0.094, 0), at + n * (dd / 2.0) + tt * (sd * (w / 2.0 + 0.008)) + Vector3(0, 0.047, 0), rubber)
	Mk.box(p, tt * (w + 0.032) + n.abs() * 0.016 + Vector3(0, 0.094, 0), at + n * (dd + 0.008) + Vector3(0, 0.047, 0), rubber)


# --- 문 ---------------------------------------------------------------------------------------------

## 경첩 노드: at 경첩 자리, tl 경첩에서 손잡이 쪽, o 열리는 쪽. [노드, ry, swing, so] (so: 노드의 +z가 o쪽이면 1)
func _hinge(at: Vector3, tl: Vector3, o: Vector3) -> Array:
	var ry := rad_to_deg(atan2(-tl.z, tl.x))
	var swing := 90.0 if Vector3(tl.z, 0, -tl.x).dot(o) > 0.0 else -90.0
	var zl := Vector3(sin(deg_to_rad(ry)), 0, cos(deg_to_rad(ry)))
	var pv := Node3D.new()
	pv.position = at
	pv.rotation_degrees.y = ry
	_dn.add_child(pv)
	return [pv, ry, swing, 1.0 if zl.dot(o) > 0.0 else -1.0]


## Floors.doors에 올린다: 닫혔을 때는 막는 상자(blk)와 여는 자리, 열렸을 때는 문짝에서 닫는다
func _register(id: String, pv: Node3D, ry: float, swing: float, w: float, h: float, zo: float, blk: StaticBody3D, use_size: Vector3, use_at: Vector3, use_rot := 0.0) -> void:
	var shut := Mk.solid(pv, Vector3(w, h, 0.1), Vector3(w / 2.0, h / 2.0, zo))
	shut.collision_layer = 0
	shut.set_meta("use", "shut:" + id)
	fl.doors[id] = {"pivot": pv, "rot": ry, "swing": swing, "open": false, "block": blk, "shut": shut, "w": w}
	fl._usable(id, use_size, O + use_at, use_rot)


## 열고 닫는 문. c: 구멍 가운데 바닥(벽 두께 가운데), t: 벽을 따라 (+x나 +z), o: 열려 들어가는 쪽, th: 벽 두께,
## hinge: 경첩이 t 쪽 끝이면 1, 반대 끝이면 -1. kind: "fire" 철 방화문(유리창, 미는 막대) · "wood" 나무 문 · "stall" 화장실 칸.
## name: 열리지 않는 쪽 면의 이름판
## frame: false면 문틀은 따로 있다 (1.24.4 대강당 문)
func _door(p: Node3D, id: String, c: Vector3, t: Vector3, o: Vector3, w: float, h: float, th: float, hinge: float, kind: String, name := "", frame := true) -> void:
	var fw := 0.05
	if kind != "stall" and frame:
		for sd: float in [-1.0, 1.0]:
			Mk.box(p, _ax(t, fw) + _ax(o, th + 0.03) + Vector3(0, h + fw, 0), c + t * (sd * (w / 2.0 + fw / 2.0)) + Vector3(0, (h + fw) / 2.0, 0), frame_m)
		Mk.box(p, _ax(t, w + fw * 2.0) + _ax(o, th + 0.03) + Vector3(0, fw, 0), c + Vector3(0, h + fw / 2.0, 0), frame_m)
		# 문이 닿는 턱 (안쪽 둘레의 가는 띠)
		for sd: float in [-1.0, 1.0]:
			Mk.box(p, _ax(t, 0.015) + _ax(o, 0.03) + Vector3(0, h, 0), c + t * (sd * (w / 2.0 - 0.0075)) - o * (th / 2.0 - 0.04) + Vector3(0, h / 2.0, 0), frame_m)
	var hg := _hinge(c + t * (hinge * w / 2.0) + o * (th / 2.0), -t * hinge, o)
	var pv: Node3D = hg[0]
	var ry: float = hg[1]
	var swing: float = hg[2]
	var so: float = hg[3]
	var lt := 0.025 if kind == "stall" else 0.045
	var zo := -so * (lt / 2.0 + 0.008)
	var m: Material = fire_m if kind == "fire" else (hpl if kind == "stall" else veneer)
	var lw := w - 0.012
	if kind == "fire":
		_leaf_holed(pv, lw, h - 0.01, zo, lt, m, Rect2(lw * 0.5 - 0.08, 1.15, 0.16, 0.7))
	else:
		Mk.box(pv, Vector3(lw, h - 0.01, lt), Vector3(0.006 + lw / 2.0, h / 2.0 + 0.005, zo), m)
	if kind == "wood":
		# 문 가장자리 띠 (원목)
		Mk.box(pv, Vector3(0.012, h - 0.01, lt + 0.002), Vector3(lw, h / 2.0 + 0.005, zo), walnut)
	# 경첩
	var hk := 2 if kind == "stall" else 3
	for i in hk:
		var hy := 0.22 + (h - 0.44) * i / (hk - 1.0)
		Mk.cyl(pv, 0.007 if kind == "stall" else 0.009, 0.1, Vector3(0.0, hy, zo + so * (lt / 2.0 + 0.006)), chrome if kind == "stall" else ss, Vector3.ZERO, -1.0, 10)
		Mk.box(pv, Vector3(0.03, 0.09, 0.002), Vector3(0.017, hy, zo + so * (lt / 2.0 + 0.001)), ss)
	if kind == "stall":
		# 바깥: 비어 있음 표시 창과 손잡이, 안: 돌리는 잠금과 옷걸이
		var oz := zo - so * (lt / 2.0)
		var iz := zo + so * (lt / 2.0)
		Mk.box(pv, Vector3(0.05, 0.1, 0.008), Vector3(lw - 0.04, 0.95, oz - so * 0.004), chrome)
		Mk.box(pv, Vector3(0.03, 0.016, 0.002), Vector3(lw - 0.04, 0.97, oz - so * 0.009), Mk.glow(Color("#2f9e55"), 0.6))
		Mk.cyl(pv, 0.016, 0.03, Vector3(lw - 0.04, 0.88, oz - so * 0.015), chrome, Vector3(90, 0, 0), -1.0, 14)
		Mk.cyl(pv, 0.02, 0.008, Vector3(lw - 0.04, 0.95, iz + so * 0.004), chrome, Vector3(90, 0, 0), -1.0, 16)
		Mk.box(pv, Vector3(0.008, 0.032, 0.012), Vector3(lw - 0.04, 0.95, iz + so * 0.012), chrome)
		Mk.cyl(pv, 0.006, 0.05, Vector3(lw / 2.0, 1.6, iz + so * 0.025), chrome, Vector3(90, 0, 0), -1.0, 8)
		Mk.sph(pv, 0.009, Vector3(lw / 2.0, 1.61, iz + so * 0.05), chrome, Vector3.ONE, 8)
	else:
		for sd: float in [-1.0, 1.0]:
			var fz := zo + sd * (lt / 2.0)
			if kind == "fire" and sd * so < 0.0:
				# 미는 쪽: 가로 막대
				Mk.box(pv, Vector3(lw * 0.7, 0.045, 0.05), Vector3(w * 0.52, 1.0, fz + sd * 0.055), ss)
				for bx: float in [w * 0.16, w * 0.88]:
					Mk.box(pv, Vector3(0.06, 0.09, 0.06), Vector3(bx, 1.0, fz + sd * 0.03), dark)
			else:
				# 레버 손잡이: 둥근 받침, 목, 경첩 쪽을 향한 막대
				var hx := lw - 0.06
				Mk.cyl(pv, 0.027, 0.01, Vector3(hx, 1.0, fz + sd * 0.005), ss, Vector3(90, 0, 0), -1.0, 18)
				Mk.cyl(pv, 0.009, 0.055, Vector3(hx, 1.0, fz + sd * 0.0375), ss, Vector3(90, 0, 0), -1.0, 10)
				Mk.box(pv, Vector3(0.12, 0.016, 0.02), Vector3(hx - 0.055, 1.0, fz + sd * 0.065), ss)
				if kind == "wood":
					Mk.cyl(pv, 0.016, 0.008, Vector3(hx, 0.92, fz + sd * 0.004), ss, Vector3(90, 0, 0), -1.0, 14)
					Mk.box(pv, Vector3(0.003, 0.012, 0.002), Vector3(hx, 0.92, fz + sd * 0.009), black)
			# 발판 (스테인리스)
			Mk.box(pv, Vector3(lw - 0.04, 0.22, 0.002), Vector3(w / 2.0, 0.12, fz + sd * 0.001), ss)
		# 도어 클로저 (열리는 쪽 위)
		var cz := zo + so * (lt / 2.0 + 0.03)
		Mk.box(pv, Vector3(0.27, 0.06, 0.055), Vector3(0.22, h - 0.08, cz), dark if kind == "fire" else alu)
		Mk.box(pv, Vector3(0.22, 0.015, 0.02), Vector3(0.42, h - 0.035, cz + so * 0.012), dark if kind == "fire" else alu)
	if name != "":
		var nn := Node3D.new()
		nn.position = Vector3(w / 2.0, 1.55, zo - so * (lt / 2.0 + 0.003))
		nn.rotation_degrees.y = 180.0 if so > 0.0 else 0.0
		pv.add_child(nn)
		var nw := 0.1 + name.length() * 0.05
		Mk.box(nn, Vector3(nw, 0.08, 0.004), Vector3.ZERO, alu)
		_txt(nn, name, Vector3(0, 0, 0.0025), nw - 0.04, 0.045, ink)
	Mk.merge(pv)
	var blk := _blk(_ax(t, w) + _ax(o, 0.06) + Vector3(0, h, 0), c + Vector3(0, h / 2.0, 0))
	_register(id, pv, ry, swing, w, h, zo, blk, _ax(t, w - 0.06) + _ax(o, 0.16) + Vector3(0, h - 0.2, 0), c + Vector3(0, h / 2.0, 0))


## 유리창이 난 문짝 (창 둘레 네 조각, 유리, 양쪽 테)
func _leaf_holed(pv: Node3D, lw: float, lh: float, zo: float, lt: float, m: Material, win: Rect2) -> void:
	var x0 := 0.006
	var wx0 := x0 + win.position.x
	var wx1 := wx0 + win.size.x
	var wy0 := win.position.y
	var wy1 := wy0 + win.size.y
	var y0 := 0.005
	Mk.box(pv, Vector3(lw, wy0 - y0, lt), Vector3(x0 + lw / 2.0, (y0 + wy0) / 2.0, zo), m)
	Mk.box(pv, Vector3(lw, y0 + lh - wy1, lt), Vector3(x0 + lw / 2.0, (wy1 + y0 + lh) / 2.0, zo), m)
	Mk.box(pv, Vector3(wx0 - x0, wy1 - wy0, lt), Vector3((x0 + wx0) / 2.0, (wy0 + wy1) / 2.0, zo), m)
	Mk.box(pv, Vector3(x0 + lw - wx1, wy1 - wy0, lt), Vector3((wx1 + x0 + lw) / 2.0, (wy0 + wy1) / 2.0, zo), m)
	Mk.box(pv, Vector3(win.size.x, win.size.y, 0.008), Vector3((wx0 + wx1) / 2.0, (wy0 + wy1) / 2.0, zo), glass)
	for sd: float in [-1.0, 1.0]:
		var zz := zo + sd * (lt / 2.0 + 0.004)
		Mk.box(pv, Vector3(win.size.x + 0.04, 0.02, 0.008), Vector3((wx0 + wx1) / 2.0, wy0 - 0.01, zz), frame_m)
		Mk.box(pv, Vector3(win.size.x + 0.04, 0.02, 0.008), Vector3((wx0 + wx1) / 2.0, wy1 + 0.01, zz), frame_m)
		Mk.box(pv, Vector3(0.02, win.size.y, 0.008), Vector3(wx0 - 0.01, (wy0 + wy1) / 2.0, zz), frame_m)
		Mk.box(pv, Vector3(0.02, win.size.y, 0.008), Vector3(wx1 + 0.01, (wy0 + wy1) / 2.0, zz), frame_m)


## 열 수 없는 비상구 문 (벽 면에 붙은 철문, 미는 막대, 위에 유도등). at: 벽 면 위 바닥 가운데
func _exit_door(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(1.0, 2.18, 0.03), Vector3(0, 1.09, 0.015), frame_m)
	Mk.box(k, Vector3(0.9, 2.1, 0.03), Vector3(0, 1.05, 0.03), fire_m)
	Mk.box(k, Vector3(0.66, 0.045, 0.05), Vector3(0, 1.0, 0.085), ss)
	for sx: float in [-0.37, 0.37]:
		Mk.box(k, Vector3(0.06, 0.09, 0.05), Vector3(sx, 1.0, 0.07), dark)
	Mk.box(k, Vector3(0.84, 0.2, 0.002), Vector3(0, 0.12, 0.046), ss)
	for hy: float in [0.25, 1.05, 1.85]:
		Mk.cyl(k, 0.009, 0.1, Vector3(-0.452, hy, 0.05), ss, Vector3.ZERO, -1.0, 10)
	Mk.box(k, Vector3(0.27, 0.06, 0.055), Vector3(-0.22, 2.02, 0.07), dark)
	Mk.box(k, Vector3(0.22, 0.12, 0.002), Vector3(0, 1.5, 0.046), Mk.mat(Color("#fbfaf6"), 0.9))
	_txt(k, "비상시에만\n여는 문", Vector3(0, 1.5, 0.048), 0.18, 0.09, Color("#c42a32"))
	_exit_sign(p, at + Vector3(0, 2.38, 0), n)


# --- 천장과 벽에 붙는 것 -------------------------------------------------------------------------------

## LED 평판 등 (60 × 60): 알루미늄 테와 빛나는 판
func _panel(p: Node3D, x: float, z: float, top: float, m: Material, w := 0.6, l := 0.6) -> void:
	_bx(p, x - w / 2.0, x + w / 2.0, top - 0.014, top, z - l / 2.0, z + l / 2.0, Mk.mat(Color("#e9eaeb"), 0.35, 0.3))
	_bx(p, x - w / 2.0 + 0.018, x + w / 2.0 - 0.018, top - 0.017, top - 0.014, z - l / 2.0 + 0.018, z + l / 2.0 - 0.018, m)


## 둥근 매입 등
func _down(p: Node3D, x: float, z: float, top: float, m: Material) -> void:
	Mk.cyl(p, 0.085, 0.01, Vector3(x, top - 0.005, z), white, Vector3.ZERO, -1.0, 24)
	Mk.cyl(p, 0.068, 0.003, Vector3(x, top - 0.0115, z), m, Vector3.ZERO, -1.0, 24)


## 스프링클러 (불이 나면 물이 나오는 자리로 Floors에도 알린다)
func _sprk(p: Node3D, x: float, z: float, top: float) -> void:
	var at := Vector3(x, top, z)
	fl.heads.append(O + at)
	Mk.cyl(p, 0.032, 0.006, at - Vector3(0, 0.003, 0), chrome, Vector3.ZERO, -1.0, 16)
	Mk.cyl(p, 0.011, 0.024, at - Vector3(0, 0.018, 0), brass, Vector3.ZERO, 0.008, 10)
	for sx: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.004, 0.03, 0.004), at + Vector3(sx * 0.011, -0.04, 0), brass)
	Mk.sph(p, 0.0045, at - Vector3(0, 0.038, 0), Mk.glass(Color(0.9, 0.15, 0.12, 0.85)), Vector3(1, 2.2, 1), 8)
	Mk.cyl(p, 0.021, 0.003, at - Vector3(0, 0.057, 0), brass, Vector3.ZERO, -1.0, 14)


## 화재 감지기 (둥근 몸통, 옆 숨구멍, 빨간 불)
func _smoke(p: Node3D, x: float, z: float, top: float) -> void:
	var at := Vector3(x, top, z)
	Mk.cyl(p, 0.062, 0.012, at - Vector3(0, 0.006, 0), white, Vector3.ZERO, -1.0, 24)
	Mk.cyl(p, 0.052, 0.03, at - Vector3(0, 0.027, 0), white, Vector3.ZERO, 0.044, 24)
	Mk.cyl(p, 0.0505, 0.008, at - Vector3(0, 0.026, 0), Mk.mat(Color("#9fa1a0"), 0.6), Vector3.ZERO, 0.047, 24)
	Mk.sph(p, 0.0035, at + Vector3(0.03, -0.042, 0), Mk.glow(Color("#ff3b30"), 1.5), Vector3.ONE, 6)


func _cctv(p: Node3D, x: float, z: float, top: float) -> void:
	var at := Vector3(x, top, z)
	Mk.cyl(p, 0.075, 0.025, at - Vector3(0, 0.0125, 0), white, Vector3.ZERO, -1.0, 24)
	Mk.sph(p, 0.062, at - Vector3(0, 0.025, 0), Mk.glass(Color(0.08, 0.09, 0.1, 0.75)), Vector3(1, 0.9, 1), 20)
	Mk.sph(p, 0.026, at - Vector3(0, 0.05, 0), black, Vector3.ONE, 12)


## 천장 점검구 (알루미늄 테, 판, 열쇠 구멍)
func _hatch(p: Node3D, x: float, z: float, top: float, s := 0.45) -> void:
	_bx(p, x - s / 2.0, x + s / 2.0, top - 0.006, top, z - s / 2.0, z + s / 2.0, alu)
	_bx(p, x - s / 2.0 + 0.02, x + s / 2.0 - 0.02, top - 0.009, top - 0.006, z - s / 2.0 + 0.02, z + s / 2.0 - 0.02, Mk.mat(Color("#eeede9"), 0.8))
	Mk.cyl(p, 0.009, 0.004, Vector3(x + s / 2.0 - 0.05, top - 0.01, z), alu, Vector3.ZERO, -1.0, 12)
	Mk.box(p, Vector3(0.002, 0.001, 0.008), Vector3(x + s / 2.0 - 0.05, top - 0.0122, z), black)


## 둥근 천장 급기구 (Floors 것, 천장 면에 맞춰)
func _diffuser(p: Node3D, x: float, z: float, top: float) -> void:
	Floors.vent_round(p, Vector3(x, top - 0.035, z), 0.9, 0.1, white)


## 흰 벽 판: "sw" 스위치 하나, "sw2" 둘, "out" 콘센트, "usb" 콘센트와 USB 충전
func _plate(p: Node3D, at: Vector3, n: Vector3, kind: String) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.075, 0.12, 0.008), Vector3(0, 0, 0.004), Mk.mat(Color("#f3f2ee"), 0.4))
	if kind == "sw" or kind == "sw2":
		var nb := 2 if kind == "sw2" else 1
		var bw := 0.05 / nb
		for i in nb:
			var bx := -0.025 + bw * (i + 0.5)
			Mk.box(k, Vector3(bw - 0.003, 0.085, 0.006), Vector3(bx, 0, 0.011), Mk.mat(Color("#f8f8f5"), 0.3))
			Mk.box(k, Vector3(0.004, 0.003, 0.001), Vector3(bx, -0.034, 0.0145), Mk.glow(Color("#ffb257"), 0.8))
		return
	var sy := 0.015 if kind == "usb" else 0.0
	Mk.cyl(k, 0.021, 0.006, Vector3(0, sy, 0.009), Mk.mat(Color("#e9e8e3"), 0.45), Vector3(90, 0, 0), -1.0, 20)
	Mk.cyl(k, 0.017, 0.002, Vector3(0, sy, 0.0115), Mk.mat(Color("#cfcec8"), 0.6), Vector3(90, 0, 0), -1.0, 20)
	for sx: float in [-0.0095, 0.0095]:
		Mk.cyl(k, 0.0022, 0.002, Vector3(sx, sy, 0.0128), black, Vector3(90, 0, 0), -1.0, 8)
	if kind == "usb":
		for sx: float in [-0.012, 0.012]:
			Mk.box(k, Vector3(0.012, 0.005, 0.002), Vector3(sx, -0.036, 0.009), black)


## 방 이름판 (문 옆 1.5 m): 흰 판, 아래 파란 띠
func _plaque(p: Node3D, at: Vector3, n: Vector3, s: String, sub := "공연자 전용") -> void:
	var k := _on(p, at, n)
	var w := maxf(0.26, 0.1 + s.length() * 0.055)
	Mk.box(k, Vector3(w, 0.13, 0.01), Vector3(0, 0, 0.005), Mk.mat(Color("#f4f3ef"), 0.35))
	Mk.box(k, Vector3(w, 0.024, 0.011), Vector3(0, -0.053, 0.0055), Mk.mat(Color("#3b5b7a"), 0.4))
	_txt(k, s, Vector3(0, 0.012, 0.0108), w - 0.04, 0.058, ink)
	if sub != "":
		_txt(k, sub, Vector3(0, -0.053, 0.0112), w - 0.08, 0.016, Color("#f4f3ef"), Mk.font_r)


## 피난구 유도등: 초록 판에 흰 글씨
func _exit_sign(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.42, 0.17, 0.05), Vector3(0, 0, 0.025), Mk.mat(Color("#e9eae6"), 0.4))
	Mk.box(k, Vector3(0.38, 0.13, 0.004), Vector3(0, 0, 0.052), Mk.glow(Color("#1f9e4f"), 1.25))
	_txt(k, "비상구", Vector3(0, 0, 0.0545), 0.3, 0.075, Color("#f4fff6"), null, false)


## 복도 통로 유도등 (바닥에서 1 m 아래): 흰 판에 초록 화살표
func _guide(p: Node3D, at: Vector3, n: Vector3, arrow: String) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.34, 0.12, 0.03), Vector3(0, 0, 0.015), Mk.mat(Color("#e9eae6"), 0.4))
	Mk.box(k, Vector3(0.31, 0.095, 0.003), Vector3(0, 0, 0.0315), Mk.glow(Color("#f2fff5"), 0.9))
	_txt(k, arrow + " 비상구" if arrow == "←" else "비상구 " + arrow, Vector3(0, 0, 0.0335), 0.26, 0.055, Color("#1f9e4f"), null, false)


## 소화기 보관함 (붉은 상자, 유리문, 안에 소화기, 위에 표시). at: 벽 면 위 바닥
func _ext_cab(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	var y0 := 0.12
	var d := 0.17
	var w := 0.36
	var hh := 0.7
	Mk.box(k, Vector3(w, hh, 0.01), Vector3(0, y0 + hh / 2.0, 0.005), Mk.mat(Color("#efeeea"), 0.6))
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.012, hh, d), Vector3(sx * (w / 2.0 - 0.006), y0 + hh / 2.0, d / 2.0), red)
	Mk.box(k, Vector3(w, 0.012, d), Vector3(0, y0 + 0.006, d / 2.0), red)
	Mk.box(k, Vector3(w, 0.012, d), Vector3(0, y0 + hh - 0.006, d / 2.0), red)
	Mk.box(k, Vector3(w - 0.05, hh - 0.05, 0.004), Vector3(0, y0 + hh / 2.0, d - 0.004), glass)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.025, hh, 0.012), Vector3(sx * (w / 2.0 - 0.0125), y0 + hh / 2.0, d), red)
	Mk.box(k, Vector3(w, 0.025, 0.012), Vector3(0, y0 + 0.0125, d), red)
	Mk.box(k, Vector3(w, 0.025, 0.012), Vector3(0, y0 + hh - 0.0125, d), red)
	Mk.box(k, Vector3(0.012, 0.08, 0.02), Vector3(w / 2.0 - 0.045, y0 + hh / 2.0, d + 0.012), chrome)
	var e := Vector3(0, y0 + 0.012, 0.085)
	Mk.cyl(k, 0.064, 0.4, e + Vector3(0, 0.2, 0), red, Vector3.ZERO, -1.0, 20)
	Mk.sph(k, 0.064, e + Vector3(0, 0.4, 0), red, Vector3(1, 0.45, 1), 16)
	Mk.cyl(k, 0.0645, 0.13, e + Vector3(0, 0.22, 0), Mk.mat(Color("#f3ead6"), 0.6), Vector3.ZERO, -1.0, 20)
	Mk.cyl(k, 0.02, 0.05, e + Vector3(0, 0.45, 0), brass, Vector3.ZERO, -1.0, 12)
	Mk.box(k, Vector3(0.11, 0.012, 0.03), e + Vector3(0.035, 0.49, 0), black, Vector3(0, 0, -6))
	Mk.tube(k, [e + Vector3(-0.02, 0.46, 0.02), e + Vector3(-0.07, 0.4, 0.035), e + Vector3(-0.075, 0.12, 0.035)], 0.008, black)
	Mk.box(k, Vector3(0.3, 0.1, 0.006), Vector3(0, y0 + hh + 0.12, 0.003), red)
	_txt(k, "소화기", Vector3(0, y0 + hh + 0.12, 0.0065), 0.2, 0.06, Color("#fbfaf6"))
	var c := at + n * (d / 2.0) + Vector3(0, y0 + hh / 2.0, 0)
	_blk(Vector3(absf(n.z), 0, absf(n.x)) * w + n.abs() * d + Vector3(0, hh, 0), c)



## 1.24.4: 안내문을 실제 게시물처럼: 은색 알루미늄 스냅 프레임 (모서리 45° 이음, 앞 투명 덮개) 안에 인쇄한 안내지.
## 안내지 (그려 둔 그림): 색 띠와 i 표시 · 제목, 줄마다 그림 기호 (휴대폰 무음 · 조용히 · 신호 · 손대지 않기 · 사진 금지 · 커튼 · 열쇠 · 줄),
## 아래 작은 글씨 "골목 문화회관 무대 감독"
func _notice(p: Node3D, at: Vector3, n: Vector3, title: String, lines: String, col: Color, w := 0.32, h := 0.42) -> void:
	var k := _on(p, at, n)
	var alu_f := Mk.mat(Color("#c4c8cc"), 0.3, 0.85)
	var fw := 0.02
	var fd := 0.014
	# 뒤판 (벽에서 띄운 얇은 판) · 안내지 · 투명 덮개
	Mk.box(k, Vector3(w + fw * 2.0 - 0.004, h + fw * 2.0 - 0.004, 0.006), Vector3(0, 0, 0.003), Mk.mat(Color("#8a8f94"), 0.5, 0.5))
	var pg: StandardMaterial3D = a._page(Vector2i(int(w * 1600.0), int(h * 1600.0)), _notice_pg.bind(title, lines, col))
	var pm := StandardMaterial3D.new()
	pm.roughness = 0.85
	pm.albedo_texture = pg.albedo_texture
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	Mk.part(k, q, Vector3(0, 0, 0.0075), pm)
	var cover := Mk.glass(Color(0.94, 0.97, 1.0, 0.1))
	var cq := QuadMesh.new()
	cq.size = Vector2(w + 0.004, h + 0.004)
	Mk.part(k, cq, Vector3(0, 0, 0.0095), cover)
	# 프레임: 네 변 (둥근 앞면은 두 단으로), 모서리 이음 선
	for sy: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(w + fw * 2.0, fw, fd), Vector3(0, sy * (h / 2.0 + fw / 2.0), fd / 2.0), alu_f)
		Mk.box(k, Vector3(w + fw, fw * 0.45, 0.003), Vector3(0, sy * (h / 2.0 + fw * 0.4), fd + 0.0012), Mk.mat(Color("#dde0e3"), 0.22, 0.9))
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(fw, h, fd), Vector3(sx * (w / 2.0 + fw / 2.0), 0, fd / 2.0), alu_f)
		Mk.box(k, Vector3(fw * 0.45, h + fw, 0.003), Vector3(sx * (w / 2.0 + fw * 0.4), 0, fd + 0.0012), Mk.mat(Color("#dde0e3"), 0.22, 0.9))
	var seam := Mk.mat(Color("#6f7479"), 0.5, 0.5)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.0015, fw * 1.41, 0.001), Vector3(sx * (w / 2.0 + fw / 2.0), sy * (h / 2.0 + fw / 2.0), fd + 0.0032), seam, Vector3(0, 0, 45.0 * sx * sy))


## 안내지 그림
func _notice_pg(cv: Control, title: String, lines: String, col: Color) -> void:
	var W := cv.size.x
	var H := cv.size.y
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#fbfaf6"))
	var hb := H * 0.17
	cv.draw_rect(Rect2(0, 0, W, hb), col)
	var ic := Vector2(hb * 0.55, hb * 0.5)
	cv.draw_circle(ic, hb * 0.3, Color("#fbfaf6"))
	cv.draw_rect(Rect2(ic.x - hb * 0.035, ic.y - hb * 0.08, hb * 0.07, hb * 0.24), col)
	cv.draw_circle(ic + Vector2(0, -hb * 0.16), hb * 0.045, col)
	# 1.25.1: 제목과 줄 글이 종이 오른쪽 끝을 넘으면 글씨를 줄여 맞춘다
	var tpx := int(hb * 0.42)
	var tw := Mk.font_b.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tpx).x
	var troom := W * 0.95 - hb * 1.02
	if tw > troom:
		tpx = int(tpx * troom / tw)
	a._t(cv, Vector2(hb * 1.02, hb * 0.64), title, tpx, Color("#fbfaf6"))
	var ls := lines.split("\n")
	var y0 := hb + H * 0.05
	var step := (H * 0.86 - y0) / maxf(1.0, ls.size())
	var px := int(minf(step * 0.36, W * 0.064))
	var room := W * 0.73
	for s: String in ls:
		var sw := Mk.font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if sw > room:
			px = int(px * room / sw)
	for i in ls.size():
		var c := Vector2(W * 0.11, y0 + step * (i + 0.5))
		var r := minf(step * 0.34, W * 0.07)
		_pict(cv, c, r, str(ls[i]), col)
		a._t(cv, Vector2(W * 0.22, c.y + px * 0.36), str(ls[i]), px, Color("#23262b"))
		if i < ls.size() - 1:
			cv.draw_line(Vector2(W * 0.05, y0 + step * (i + 1)), Vector2(W * 0.95, y0 + step * (i + 1)), Color("#e2ded3"), 2.0)
	cv.draw_line(Vector2(W * 0.05, H * 0.9), Vector2(W * 0.95, H * 0.9), col, 3.0)
	a._t(cv, Vector2(W * 0.95, H * 0.955), "골목 문화회관 무대 감독", int(H * 0.032), Color("#6d6a62"), 2)


## 안내 줄의 그림 기호 (둥근 판 안): 글에 따라 고른다
func _pict(cv: Control, c: Vector2, r: float, s: String, col: Color) -> void:
	var wh := Color("#fbfaf6")
	var no := Color("#d23b2f")
	cv.draw_circle(c, r, col)
	var lw := maxf(2.0, r * 0.12)
	var slash := false
	if s.contains("휴대폰"):
		cv.draw_rect(Rect2(c.x - r * 0.28, c.y - r * 0.5, r * 0.56, r), wh, false, lw)
		cv.draw_line(Vector2(c.x - r * 0.1, c.y + r * 0.36), Vector2(c.x + r * 0.1, c.y + r * 0.36), wh, lw * 0.8)
		slash = true
	elif s.contains("조용"):
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.18), c + Vector2(-r * 0.25, -r * 0.18), c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.45), c + Vector2(-r * 0.25, r * 0.18), c + Vector2(-r * 0.5, r * 0.18)]), wh)
		cv.draw_arc(c + Vector2(r * 0.05, 0), r * 0.28, -0.8, 0.8, 10, wh, lw * 0.8)
		cv.draw_arc(c + Vector2(r * 0.05, 0), r * 0.5, -0.8, 0.8, 12, wh, lw * 0.8)
		slash = true
	elif s.contains("사진"):
		cv.draw_rect(Rect2(c.x - r * 0.5, c.y - r * 0.28, r, r * 0.62), wh, false, lw)
		cv.draw_circle(c + Vector2(0, r * 0.03), r * 0.17, wh)
		cv.draw_rect(Rect2(c.x - r * 0.18, c.y - r * 0.42, r * 0.36, r * 0.14), wh)
		slash = true
	elif s.contains("손대") or s.contains("풀지"):
		for i in 4:
			cv.draw_line(c + Vector2(-r * 0.3 + i * r * 0.2, r * 0.1), c + Vector2(-r * 0.3 + i * r * 0.2, -r * 0.42 + absf(i - 1.5) * r * 0.08), wh, lw)
		cv.draw_rect(Rect2(c.x - r * 0.4, c.y + r * 0.05, r * 0.76, r * 0.42), wh)
		slash = true
	elif s.contains("신호"):
		cv.draw_line(c + Vector2(-r * 0.3, r * 0.5), c + Vector2(-r * 0.3, -r * 0.5), wh, lw)
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.5), c + Vector2(r * 0.45, -r * 0.3), c + Vector2(-r * 0.3, -r * 0.08)]), wh)
	elif s.contains("커튼"):
		for i in 5:
			cv.draw_line(c + Vector2(-r * 0.45 + i * r * 0.22, -r * 0.45), c + Vector2(-r * 0.4 + i * r * 0.2 + sin(i) * r * 0.05, r * 0.45), wh, lw)
		cv.draw_line(c + Vector2(-r * 0.55, -r * 0.48), c + Vector2(r * 0.55, -r * 0.48), wh, lw)
	elif s.contains("열쇠"):
		cv.draw_arc(c + Vector2(-r * 0.25, 0), r * 0.22, 0, TAU, 14, wh, lw)
		cv.draw_line(c + Vector2(-r * 0.03, 0), c + Vector2(r * 0.5, 0), wh, lw)
		cv.draw_line(c + Vector2(r * 0.35, 0), c + Vector2(r * 0.35, r * 0.2), wh, lw)
		cv.draw_line(c + Vector2(r * 0.5, 0), c + Vector2(r * 0.5, r * 0.22), wh, lw)
	elif s.contains("줄"):
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.5), c + Vector2(r * 0.5, r * 0.4), c + Vector2(-r * 0.5, r * 0.4)]), wh)
		cv.draw_rect(Rect2(c.x - r * 0.05, c.y - r * 0.18, r * 0.1, r * 0.34), col)
		cv.draw_circle(c + Vector2(0, r * 0.26), r * 0.06, col)
	else:
		cv.draw_circle(c, r * 0.22, wh)
	if slash:
		cv.draw_arc(c, r * 0.86, 0, TAU, 24, no, lw * 1.1)
		cv.draw_line(c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(r * 0.6, r * 0.6), no, lw * 1.1)


## 무대 들어가는 문 위: '무대' 판과 공연 중에 켜지는 빨간 등 (부조종실 콘솔의 '공연 중 등'과 함께)
func _stage_sign(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.62, 0.16, 0.05), Vector3(0, 0, 0.025), Mk.mat(Color("#26282c"), 0.45))
	_txt(k, "무대", Vector3(-0.15, 0, 0.0505), 0.22, 0.09, Color("#f2f0ea"))
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color("#3a3d42")
	a._air_m.append(lm)
	Mk.box(k, Vector3(0.24, 0.11, 0.012), Vector3(0.15, 0, 0.056), lm)
	var lb := _txt(k, "공연 중", Vector3(0.15, 0, 0.0625), 0.18, 0.05, Color.WHITE, null, false)
	lb.modulate = Color(1, 1, 1, 0.35)
	a._air_m.append(lb)


## 벽에 단 둥근 시계
func _clock(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.cyl(k, 0.15, 0.04, Vector3(0, 0, 0.02), black, Vector3(90, 0, 0), -1.0, 32)
	Mk.cyl(k, 0.138, 0.002, Vector3(0, 0, 0.0405), Mk.mat(Color("#fbfaf6"), 0.6), Vector3(90, 0, 0), -1.0, 32)
	for i in 12:
		var t := i * TAU / 12.0
		Mk.box(k, Vector3(0.008, 0.022 if i % 3 == 0 else 0.012, 0.002), Vector3(sin(t) * 0.118, cos(t) * 0.118, 0.042), black, Vector3(0, 0, -rad_to_deg(t)))
	for hd: Array in [[0.07, 0.01, 4.6 / 12.0], [0.11, 0.006, 0.66]]:
		var t: float = float(hd[2]) * TAU
		var l: float = hd[0]
		Mk.box(k, Vector3(float(hd[1]), l, 0.002), Vector3(sin(t) * l / 2.0, cos(t) * l / 2.0, 0.044), black, Vector3(0, 0, -rad_to_deg(t)))
	Mk.cyl(k, 0.008, 0.004, Vector3(0, 0, 0.046), black, Vector3(90, 0, 0), -1.0, 12)
	Mk.cyl(k, 0.14, 0.004, Vector3(0, 0, 0.05), Mk.glass(Color(0.9, 0.95, 1.0, 0.1)), Vector3(90, 0, 0), -1.0, 32)


## 천을 씌운 흡음판
func _absorber(p: Node3D, at: Vector3, n: Vector3, w: float, h: float, m: Material) -> void:
	var k := _on(p, at, n)
	Mk.soft(k, Vector3(w, h, 0.05), Vector3(0, 0, 0.025), m, 0.012)


## 벽걸이 모니터. at: 화면 가운데 (벽 면), m: 화면 재질, umd: 아래 이름 띠
func _monitor(p: Node3D, at: Vector3, n: Vector3, w: float, h: float, m: Material, umd := "") -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.36, 0.24, 0.03), Vector3(0, 0, 0.015), dark)
	Mk.soft(k, Vector3(w + 0.03, h + 0.03, 0.045), Vector3(0, 0, 0.0525), black, 0.006)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	Mk.part(k, q, Vector3(0, 0, 0.0755), m)
	Mk.sph(k, 0.003, Vector3(w / 2.0 - 0.02, -h / 2.0 - 0.009, 0.075), Mk.glow(Color("#43d17a"), 1.2), Vector3.ONE, 6)
	if umd != "":
		Mk.box(k, Vector3(0.4, 0.05, 0.012), Vector3(0, -h / 2.0 - 0.07, 0.006), black)
		_txt(k, umd, Vector3(0, -h / 2.0 - 0.07, 0.0125), 0.36, 0.032, Color("#59d68a"), null, false)


## 납작한 거울 (스테인리스 테) — 진짜로 비친다
func _mirror_flat(p: Node3D, at: Vector3, n: Vector3, w: float, h: float) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(w + 0.03, h + 0.03, 0.012), Vector3(0, 0, 0.006), ss)
	var mr := Mirror.make(_dn, Vector2(w, h), at + n * 0.0125, rad_to_deg(atan2(n.x, n.z)))
	mr.depth = 5.0
	mr.reach = 4.5


# --- 가구 -------------------------------------------------------------------------------------------

## 천 소파 (앞이 -z): 나무 다리, 받침, 방석, 등 방석, 팔걸이, 쿠션 둘. 자리마다 앉는다
func _sofa(p: Node3D, at: Vector3, yaw: float, n: int, cloth: Material, pillow: Material, stand_d := 0.55) -> void:
	var k := _put(p, at, yaw)
	var sw := 0.62
	var w := n * sw + 0.32
	var d := 0.88
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.024, 0.1, Vector3(sx * (w / 2.0 - 0.07), 0.05, sz * (d / 2.0 - 0.07)), walnut, Vector3.ZERO, 0.016, 10)
	Mk.soft(k, Vector3(w, 0.2, d), Vector3(0, 0.2, 0), cloth, 0.03)
	for i in n:
		var x := -n * sw / 2.0 + sw * (i + 0.5)
		Mk.soft(k, Vector3(sw - 0.01, 0.14, d - 0.22), Vector3(x, 0.37, -0.09), cloth, 0.045, Vector3.ZERO, 0.012)
		Mk.soft(k, Vector3(sw - 0.02, 0.44, 0.17), Vector3(x, 0.63, 0.21), cloth, 0.05, Vector3(10, 0, 0), 0.015)
	Mk.soft(k, Vector3(w, 0.5, 0.16), Vector3(0, 0.55, d / 2.0 - 0.08), cloth, 0.04)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.16, 0.34, d), Vector3(sx * (w / 2.0 - 0.08), 0.47, 0), cloth, 0.05)
		Mk.soft(k, Vector3(0.4, 0.38, 0.12), Vector3(sx * (n * sw / 2.0 - 0.25), 0.62, 0.08), pillow, 0.06, Vector3(14, sx * -12.0, sx * 6.0), 0.03)
	_blk(Vector3(w, 0.8, d), at + Vector3(0, 0.4, 0), rad_to_deg(yaw))
	var b := Basis(Vector3.UP, yaw)
	for i in n:
		var x := -n * sw / 2.0 + sw * (i + 0.5)
		_sit_at(at + b * Vector3(x, 0, -0.05), 0.44, yaw, at + b * Vector3(x, 0, -d / 2.0 - stand_d))


## 물병 (투명 병, 파란 띠, 뚜껑)
func _bottle(p: Node3D, at: Vector3, col := Color("#3a7bd5")) -> void:
	var cl := Mk.glass(Color(0.8, 0.9, 1.0, 0.45))
	Mk.cyl(p, 0.032, 0.17, at + Vector3(0, 0.085, 0), cl, Vector3.ZERO, -1.0, 16)
	Mk.cyl(p, 0.0325, 0.06, at + Vector3(0, 0.1, 0), Mk.mat(col, 0.5), Vector3.ZERO, -1.0, 16)
	Mk.cyl(p, 0.018, 0.03, at + Vector3(0, 0.185, 0), cl, Vector3.ZERO, 0.032, 12)
	Mk.cyl(p, 0.015, 0.018, at + Vector3(0, 0.209, 0), Mk.mat(Color("#f1f1ee"), 0.4), Vector3.ZERO, -1.0, 12)


## 종이 커피 컵 (띠와 뚜껑)
func _cup(p: Node3D, at: Vector3) -> void:
	Mk.cyl(p, 0.043, 0.12, at + Vector3(0, 0.06, 0), Mk.mat(Color("#f4f1ea"), 0.6), Vector3.ZERO, 0.032, 16)
	Mk.cyl(p, 0.041, 0.045, at + Vector3(0, 0.06, 0), Mk.mat(Color("#9a6a42"), 0.85), Vector3.ZERO, 0.036, 16)
	Mk.cyl(p, 0.046, 0.014, at + Vector3(0, 0.126, 0), Mk.mat(Color("#2a2a2c"), 0.4), Vector3.ZERO, 0.045, 16)


## 낮은 탁자 (나무 상판, 철 다리, 아래 선반): 잡지, 물병, 컵, 과자 그릇
func _coffee(p: Node3D, at: Vector3, yaw: float, l: float, d: float) -> void:
	var k := _put(p, at, yaw)
	Mk.soft(k, Vector3(l, 0.03, d), Vector3(0, 0.415, 0), oak, 0.008)
	Mk.box(k, Vector3(l - 0.12, 0.015, d - 0.1), Vector3(0, 0.14, 0), oak)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.03, 0.4, 0.03), Vector3(sx * (l / 2.0 - 0.05), 0.2, sz * (d / 2.0 - 0.05)), black)
	Mk.box(k, Vector3(0.21, 0.012, 0.28), Vector3(-l * 0.25, 0.154, 0.02), Mk.mat(Color("#c8453c"), 0.5), Vector3(0, 8, 0))
	Mk.box(k, Vector3(0.21, 0.01, 0.28), Vector3(-l * 0.22, 0.165, 0.0), Mk.mat(Color("#2f5d8a"), 0.5), Vector3(0, -5, 0))
	_bottle(k, Vector3(l * 0.2, 0.43, -0.08))
	_bottle(k, Vector3(l * 0.3, 0.43, 0.07))
	_cup(k, Vector3(-l * 0.12, 0.43, 0.1))
	_cup(k, Vector3(-l * 0.25, 0.43, -0.1))
	Mk.part(k, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.09, 0.05), Vector2(0.085, 0.052), Vector2(0.046, 0.006), Vector2(0.0, 0.006)], 24), Vector3(0.03, 0.43, -0.02), Mk.mat(Color("#e8e4dc"), 0.25))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(at.x * 10.0 + at.z))
	var snack := [Color("#d9a441"), Color("#8a4a2a"), Color("#e6c98a")]
	for i in 7:
		var aa := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.045)
		Mk.sph(k, 0.017, Vector3(0.03 + cos(aa) * rr, 0.448 + rng.randf() * 0.01, -0.02 + sin(aa) * rr), Mk.mat(snack[i % 3], 0.6), Vector3(1, 0.7, 1.2), 8)
	_blk(Vector3(l, 0.45, d), at + Vector3(0, 0.225, 0), rad_to_deg(yaw))


func _round_table(p: Node3D, at: Vector3, r: float) -> void:
	Mk.cyl(p, r, 0.03, at + Vector3(0, 0.735, 0), oak, Vector3.ZERO, -1.0, 32)
	Mk.cyl(p, r * 0.6, 0.02, at + Vector3(0, 0.71, 0), black, Vector3.ZERO, -1.0, 20)
	Mk.cyl(p, 0.035, 0.7, at + Vector3(0, 0.36, 0), black, Vector3.ZERO, -1.0, 12)
	Mk.cyl(p, 0.24, 0.02, at + Vector3(0, 0.01, 0), black, Vector3.ZERO, 0.25, 24)
	_cup(p, at + Vector3(0.12, 0.75, 0.08))
	_blk(Vector3(r * 1.6, 0.76, r * 1.6), at + Vector3(0, 0.38, 0))


## 나무 등받이 의자 (앞이 -z), 앉는다. stand: 일어나면 설 곳
func _chair(p: Node3D, at: Vector3, yaw: float, cloth: Material, stand: Vector3) -> void:
	var k := _put(p, at, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.012, 0.44, Vector3(sx * 0.19, 0.22, sz * 0.18), black, Vector3(sz * 3.0, 0, -sx * 3.0), -1.0, 8)
	Mk.soft(k, Vector3(0.44, 0.06, 0.42), Vector3(0, 0.46, 0), cloth, 0.02)
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(k, 0.011, 0.36, Vector3(sx * 0.19, 0.66, 0.2), black, Vector3(8, 0, 0), -1.0, 8)
	Mk.soft(k, Vector3(0.42, 0.2, 0.03), Vector3(0, 0.76, 0.215), oak, 0.012, Vector3(8, 0, 0))
	_blk(Vector3(0.44, 0.5, 0.44), at + Vector3(0, 0.25, 0), rad_to_deg(yaw))
	_sit_at(at, 0.49, yaw, stand)


## 둥근 의자 (네 다리, 발 고리)
func _stool(p: Node3D, at: Vector3) -> void:
	Mk.soft(p, Vector3(0.34, 0.05, 0.34), at + Vector3(0, 0.46, 0), Mk.fabric(Color("#3a3d42")), 0.08)
	for i in 4:
		var t := i * TAU / 4.0 + PI / 4.0
		Mk.cyl(p, 0.012, 0.44, at + Vector3(cos(t) * 0.12, 0.22, sin(t) * 0.12), dark, Vector3.ZERO, -1.0, 8)
	var ring: Array = []
	for i in 16:
		var t := i * TAU / 16.0
		ring.append(at + Vector3(cos(t) * 0.125, 0.17, sin(t) * 0.125))
	Mk.tube(p, ring, 0.006, dark, true)
	_blk(Vector3(0.34, 0.48, 0.34), at + Vector3(0, 0.24, 0))


## 높이를 바꾸는 분장 의자 (둥근 받침, 주름 덮개, 가스 기둥, 발 고리, 가죽 방석, 낮은 등받이). 앉는다
func _mk_chair(p: Node3D, at: Vector3, yaw: float, stand: Vector3) -> void:
	var k := _put(p, at, yaw)
	var leather := Mk.mat(Color("#1f2023"), 0.45)
	Mk.cyl(k, 0.27, 0.025, Vector3(0, 0.0125, 0), chrome, Vector3.ZERO, 0.28, 32)
	Mk.cyl(k, 0.05, 0.28, Vector3(0, 0.165, 0), black, Vector3.ZERO, 0.055, 16)
	for i in 5:
		Mk.cyl(k, 0.057, 0.012, Vector3(0, 0.05 + i * 0.05, 0), black, Vector3.ZERO, -1.0, 16)
	Mk.cyl(k, 0.022, 0.3, Vector3(0, 0.43, 0), chrome, Vector3.ZERO, -1.0, 12)
	var ring: Array = []
	for i in 24:
		var t := i * TAU / 24.0
		ring.append(Vector3(cos(t) * 0.2, 0.36, sin(t) * 0.2))
	Mk.tube(k, ring, 0.009, chrome, true)
	for i in 3:
		var t := i * TAU / 3.0
		Mk.tube(k, [Vector3(cos(t) * 0.025, 0.36, sin(t) * 0.025), Vector3(cos(t) * 0.195, 0.36, sin(t) * 0.195)], 0.007, chrome)
	Mk.cyl(k, 0.09, 0.025, Vector3(0, 0.585, 0), dark, Vector3.ZERO, -1.0, 16)
	Mk.soft(k, Vector3(0.46, 0.09, 0.44), Vector3(0, 0.63, 0), leather, 0.04)
	Mk.box(k, Vector3(0.05, 0.3, 0.02), Vector3(0, 0.75, 0.21), chrome, Vector3(6, 0, 0))
	Mk.soft(k, Vector3(0.42, 0.2, 0.06), Vector3(0, 0.92, 0.23), leather, 0.04, Vector3(8, 0, 0))
	Mk.box(k, Vector3(0.14, 0.012, 0.02), Vector3(0.2, 0.57, 0.0), chrome)
	Mk.sph(k, 0.014, Vector3(0.27, 0.57, 0.0), black, Vector3.ONE, 8)
	_blk(Vector3(0.48, 0.7, 0.48), at + Vector3(0, 0.35, 0), rad_to_deg(yaw))
	_sit_at(at, 0.675, yaw, stand)


## 철 사물함 한 줄 (앞이 -z, 등은 +z 벽). 칸마다 문, 숨구멍, 손잡이와 열쇠, 번호판, 이름표, 경첩. ajar 칸은 살짝 열려 속이 보인다
func _lockers(p: Node3D, at: Vector3, yaw: float, count: int, names: Array, no0: int, ajar: int) -> void:
	var k := _put(p, at, yaw)
	var cw := 0.38
	var w := count * cw
	var d := 0.45
	var hh := 1.8
	var base := 0.1
	var inside := Mk.mat(Color("#4c5d69"), 0.6, 0.1)
	var slot := Mk.mat(Color("#1d2328"), 0.7)
	Mk.box(k, Vector3(w - 0.02, base, d - 0.04), Vector3(0, base / 2.0, 0.02), black)
	Mk.box(k, Vector3(w, hh, 0.012), Vector3(0, base + hh / 2.0, d / 2.0 - 0.006), inside)
	for i in count + 1:
		var x := -w / 2.0 + i * cw
		var edge := i == 0 or i == count
		Mk.box(k, Vector3(0.018 if edge else 0.012, hh, d), Vector3(x + (0.009 if i == 0 else (-0.009 if i == count else 0.0)), base + hh / 2.0, 0), locker_m)
	Mk.box(k, Vector3(w, 0.018, d), Vector3(0, base + hh - 0.009, 0), locker_m)
	Mk.box(k, Vector3(w, 0.012, d), Vector3(0, base + 0.006, 0), locker_m)
	for i in count:
		var x := -w / 2.0 + cw * (i + 0.5)
		# 안: 모자 선반과 옷걸이 봉
		Mk.box(k, Vector3(cw - 0.014, 0.01, d - 0.04), Vector3(x, base + 1.45, 0.01), locker_m)
		Mk.cyl(k, 0.007, cw - 0.02, Vector3(x, base + 1.38, 0.02), chrome, Vector3(0, 0, 90), -1.0, 8)
		var dn := Node3D.new()
		dn.position = Vector3(x - cw / 2.0 + 0.008, base + 0.012, -d / 2.0)
		if i == ajar:
			dn.rotation_degrees.y = 38.0
		k.add_child(dn)
		var dw := cw - 0.016
		var dh := hh - 0.03
		Mk.box(dn, Vector3(dw, dh, 0.018), Vector3(dw / 2.0, dh / 2.0, -0.009), locker_m)
		for v in 6:
			var vy: float = (dh - 0.12 - (v % 3) * 0.035) if v < 3 else (0.1 + (v % 3) * 0.035)
			Mk.box(dn, Vector3(dw * 0.55, 0.012, 0.004), Vector3(dw / 2.0, vy, -0.0195), slot)
		Mk.box(dn, Vector3(0.022, 0.11, 0.02), Vector3(dw - 0.045, 1.0, -0.028), chrome)
		Mk.cyl(dn, 0.012, 0.012, Vector3(dw - 0.045, 1.09, -0.024), chrome, Vector3(90, 0, 0), -1.0, 14)
		Mk.box(dn, Vector3(0.002, 0.012, 0.002), Vector3(dw - 0.045, 1.09, -0.0305), black)
		Mk.cyl(dn, 0.035, 0.003, Vector3(dw / 2.0, dh - 0.3, -0.0195), alu, Vector3(90, 0, 0), -1.0, 20)
		_txt(dn, "%02d" % (no0 + i), Vector3(dw / 2.0, dh - 0.3, -0.0215), 0.05, 0.03, ink, null, true, 180.0)
		Mk.box(dn, Vector3(0.12, 0.045, 0.004), Vector3(dw / 2.0, dh - 0.4, -0.0195), chrome)
		Mk.box(dn, Vector3(0.108, 0.034, 0.002), Vector3(dw / 2.0, dh - 0.4, -0.0215), Mk.mat(Color("#fbfaf6"), 0.9))
		if i < names.size() and str(names[i]) != "":
			_txt(dn, str(names[i]), Vector3(dw / 2.0, dh - 0.4, -0.0228), 0.1, 0.022, ink, Mk.font_r, true, 180.0)
		for hy: float in [0.2, dh - 0.2]:
			Mk.cyl(dn, 0.006, 0.06, Vector3(-0.002, hy, -0.018), chrome, Vector3.ZERO, -1.0, 8)
		if i == ajar:
			_hanger(k, Vector3(x, base + 1.38, 0.02), true)
			Mk.soft(k, Vector3(0.3, 0.62, 0.06), Vector3(x, base + 1.02, 0.02), Mk.fabric(Color("#8c1622")), 0.03)
			Mk.soft(k, Vector3(0.26, 0.14, 0.2), Vector3(x, base + 1.53, 0.0), Mk.fabric(Color("#2b2d31")), 0.03)
			_shoes(k, Vector3(x, base + 0.018, 0.02), Color("#e8e4dc"), true)
	_blk(Vector3(w, base + hh, d), at + Vector3(0, (base + hh) / 2.0, 0), rad_to_deg(yaw))


## 탈의실 긴 의자 (나무 널 셋, 철 받침 둘). 길이는 노드 x를 따라
func _bench(p: Node3D, at: Vector3, yaw: float, l: float) -> void:
	var k := _put(p, at, yaw)
	for i in 3:
		Mk.soft(k, Vector3(l, 0.032, 0.1), Vector3(0, 0.44, -0.125 + i * 0.125), oak, 0.01)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (l / 2.0 - 0.25)
		Mk.box(k, Vector3(0.05, 0.025, 0.34), Vector3(x, 0.412, 0), dark)
		Mk.box(k, Vector3(0.05, 0.4, 0.05), Vector3(x, 0.2, 0), dark)
		Mk.box(k, Vector3(0.09, 0.008, 0.3), Vector3(x, 0.004, 0), dark)
		for sz: float in [-0.12, 0.12]:
			Mk.cyl(k, 0.008, 0.006, Vector3(x, 0.011, sz), chrome, Vector3.ZERO, -1.0, 8)
	_blk(Vector3(l, 0.46, 0.36), at + Vector3(0, 0.23, 0), rad_to_deg(yaw))


## 신발 한 켤레 (앞이 -z)
func _shoes(p: Node3D, at: Vector3, col: Color, small := false) -> void:
	var s := 0.8 if small else 1.0
	for sx: float in [-0.055, 0.055]:
		Mk.soft(p, Vector3(0.09, 0.06, 0.25) * s, at + Vector3(sx * s, 0.03 * s, 0), Mk.mat(col, 0.35), 0.025)
		Mk.soft(p, Vector3(0.085, 0.05, 0.1) * s, at + Vector3(sx * s, 0.075 * s, 0.07 * s), Mk.mat(col, 0.35), 0.022)


## 옷걸이 (갈고리와 어깨). top: 걸이 봉 위 자리. across_x: 어깨가 x를 따라 (사물함 안)
func _hanger(k: Node3D, top: Vector3, across_x := false) -> void:
	var m := Mk.mat(Color("#8a6446"), 0.5)
	var u := Vector3(1, 0, 0) if across_x else Vector3(0, 0, 1)
	var v := Vector3(0, 0, 1) if across_x else Vector3(1, 0, 0)
	Mk.tube(k, [top + Vector3(0, -0.06, 0), top + Vector3(0, 0.015, 0), top + Vector3(0, 0.03, 0) - v * 0.015, top + Vector3(0, 0.02, 0) - v * 0.03], 0.003, chrome)
	Mk.tube(k, [top + Vector3(0, -0.1, 0) - u * 0.2, top + Vector3(0, -0.065, 0) - u * 0.05, top + Vector3(0, -0.06, 0), top + Vector3(0, -0.065, 0) + u * 0.05, top + Vector3(0, -0.1, 0) + u * 0.2], 0.007, m)


## 걸린 옷 한 벌 (옷걸이 방향에 수직: 너비는 z, 두께는 x). kind 0 재킷 · 1 원피스 · 2 셔츠 · 3 긴 코트 · 4 옷 덮개
func _garment(k: Node3D, top: Vector3, kind: int, cloth: Material, col: Color) -> void:
	match kind:
		0:
			Mk.soft(k, Vector3(0.09, 0.72, 0.46), top + Vector3(0, -0.44, 0), cloth, 0.04)
			Mk.soft(k, Vector3(0.095, 0.26, 0.1), top + Vector3(0, -0.2, 0), Mk.fabric(col.darkened(0.3)), 0.03)
		1:
			Mk.soft(k, Vector3(0.1, 0.42, 0.32), top + Vector3(0, -0.28, 0), cloth, 0.04)
			var sk := Mk.cyl(k, 0.16, 0.8, top + Vector3(0, -0.88, 0), cloth, Vector3.ZERO, 0.34, 20)
			sk.scale = Vector3(0.35, 1, 1)
		2:
			Mk.soft(k, Vector3(0.06, 0.7, 0.42), top + Vector3(0, -0.42, 0), cloth, 0.03)
			Mk.soft(k, Vector3(0.07, 0.05, 0.16), top + Vector3(0, -0.09, 0), cloth, 0.02)
		3:
			Mk.soft(k, Vector3(0.12, 1.05, 0.5), top + Vector3(0, -0.6, 0), cloth, 0.05)
			Mk.box(k, Vector3(0.125, 0.05, 0.505), top + Vector3(0, -0.64, 0), Mk.fabric(col.darkened(0.3)))
		_:
			Mk.soft(k, Vector3(0.13, 1.1, 0.6), top + Vector3(0, -0.64, 0), Mk.mat(Color("#55585c"), 0.85), 0.04)
			Mk.box(k, Vector3(0.134, 1.0, 0.008), top + Vector3(0, -0.66, 0), black)
	if kind == 0 or kind == 2 or kind == 3:
		for sz: float in [-1.0, 1.0]:
			Mk.soft(k, Vector3(0.07, 0.58, 0.1), top + Vector3(0, -0.42, sz * 0.23), cloth, 0.03, Vector3(sz * 6.0, 0, 0))


## 바퀴 달린 옷걸이 (길이 l이 노드 x를 따라). 옷은 걸이 봉에 수직으로, 아래 봉에는 신발
func _rack(p: Node3D, at: Vector3, yaw: float, l: float, seed: int) -> void:
	var k := _put(p, at, yaw)
	for sx: float in [-1.0, 1.0]:
		var x := sx * l / 2.0
		Mk.cyl(k, 0.016, 1.62, Vector3(x, 0.89, 0), chrome, Vector3.ZERO, -1.0, 10)
		Mk.cyl(k, 0.016, 0.52, Vector3(x, 0.08, 0), chrome, Vector3(90, 0, 0), -1.0, 10)
		for sz: float in [-0.24, 0.24]:
			Mk.cyl(k, 0.03, 0.025, Vector3(x, 0.03, sz), black, Vector3(0, 0, 90), -1.0, 12)
			Mk.box(k, Vector3(0.03, 0.035, 0.03), Vector3(x, 0.065, sz), chrome)
	Mk.cyl(k, 0.014, l, Vector3(0, 1.7, 0), chrome, Vector3(0, 0, 90), -1.0, 10)
	for sz: float in [-0.12, 0.12]:
		Mk.cyl(k, 0.01, l, Vector3(0, 0.2, sz), chrome, Vector3(0, 0, 90), -1.0, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cols := [Color("#8c1622"), Color("#1b1d22"), Color("#f1ece0"), Color("#1f3b66"), Color("#2f6a4a"), Color("#6a3a7a"), Color("#c9a24a")]
	var x := -l / 2.0 + 0.14
	while x < l / 2.0 - 0.1:
		var kind := rng.randi_range(0, 4)
		var ci := rng.randi_range(0, cols.size() - 1)
		var col: Color = cols[ci]
		var cloth: Material = Mk.mat(col, 0.3, 0.65) if ci == 6 else Mk.fabric(col)
		_hanger(k, Vector3(x, 1.7, 0))
		_garment(k, Vector3(x, 1.62, 0), kind, cloth, col)
		x += rng.randf_range(0.1, 0.14)
	var shoe := [Color("#151515"), Color("#7a2a22"), Color("#e9e4da"), Color("#3a2a20")]
	var sx2 := -l / 2.0 + 0.2
	while sx2 < l / 2.0 - 0.2:
		_shoes(k, Vector3(sx2, 0.21, 0), shoe[rng.randi_range(0, 3)])
		sx2 += rng.randf_range(0.3, 0.45)
	_blk(Vector3(l + 0.05, 1.75, 0.55), at + Vector3(0, 0.875, 0), rad_to_deg(yaw))


## 커튼으로 가린 갈아입는 칸. x0..x1에 nb칸, 뒤는 zb 벽, 앞은 zf (zb > zf, 커튼은 -z 쪽).
## lw · rw: 왼쪽 · 오른쪽 끝이 벽이면 true. closed: 칸마다 커튼을 쳤는지
func _booths(p: Node3D, x0: float, x1: float, zf: float, zb: float, y: float, nb: int, lw: bool, rw: bool, closed: Array, cloth: Material) -> void:
	var bw := (x1 - x0) / nb
	for i in nb + 1:
		if (i == 0 and lw) or (i == nb and rw):
			continue
		var x := x0 + bw * i
		_bx(p, x - 0.0125, x + 0.0125, y + 0.12, y + 2.0, zf, zb, hpl)
		_blk(Vector3(0.03, 2.0, zb - zf), Vector3(x, y + 1.0, (zf + zb) / 2.0))
		Mk.box(p, Vector3(0.05, 0.12, 0.04), Vector3(x, y + 0.06, zf + 0.06), chrome)
		Mk.box(p, Vector3(0.012, 0.06, 0.05), Vector3(x, y + 1.95, zb - 0.025), chrome)
	Mk.cyl(p, 0.013, x1 - x0, Vector3((x0 + x1) / 2.0, y + 2.06, zf + 0.04), chrome, Vector3(0, 0, 90), -1.0, 10)
	for x: float in [x0 + 0.02, x1 - 0.02]:
		Mk.box(p, Vector3(0.03, 0.06, 0.06), Vector3(x, y + 2.06, zf + 0.04), chrome)
	for i in nb:
		var bx0 := x0 + bw * i + 0.03
		var bx1 := x0 + bw * (i + 1) - 0.03
		var shut := bool(closed[i])
		var cwid := bx1 - bx0 if shut else 0.3
		Upstairs._curtain(p, Vector3(bx0, y + 2.035, zf + 0.04), cwid, 1.82, 8 if shut else 5, 0.035 if shut else 0.06, cloth)
		var nr := int(cwid / 0.1)
		for r in nr + 1:
			Mk.cyl(p, 0.019, 0.008, Vector3(bx0 + cwid * r / maxf(nr, 1.0), y + 2.06, zf + 0.04), chrome, Vector3(0, 0, 90), -1.0, 12)
		_stool(p, Vector3(bx0 + 0.28, y, zb - 0.3))
		Mk.cyl(p, 0.008, 0.06, Vector3(bx1 - 0.2, y + 1.7, zb - 0.03), chrome, Vector3(90, 0, 0), -1.0, 8)
		Mk.sph(p, 0.012, Vector3(bx1 - 0.2, y + 1.705, zb - 0.06), chrome, Vector3.ONE, 8)
		Mk.box(p, Vector3(0.36, 0.6, 0.006), Vector3((bx0 + bx1) / 2.0 - 0.05, y + 1.4, zb - 0.004), Mk.mat(Color("#c3cacf"), 0.06, 1.0))
		Mk.box(p, Vector3(0.24, 0.08, 0.006), Vector3((bx0 + bx1) / 2.0, y + 2.18, zf + 0.02), Mk.mat(Color("#f4f3ef"), 0.35))
		_txt(p, "탈의 %d" % (i + 1), Vector3((bx0 + bx1) / 2.0, y + 2.18, zf + 0.0165), 0.18, 0.045, ink, null, true, 180.0)


## 걸레 · 청소 도구 넣는 키 큰 장 (앞이 -z, 문 둘)
func _cab(p: Node3D, at: Vector3, yaw: float, w: float, d: float, h: float, m: Material, label: String) -> void:
	var k := _put(p, at, yaw)
	Mk.box(k, Vector3(w, h - 0.08, d), Vector3(0, h / 2.0 + 0.04, 0), m)
	Mk.box(k, Vector3(w - 0.04, 0.08, d - 0.05), Vector3(0, 0.04, 0.02), black)
	Mk.box(k, Vector3(0.004, h - 0.12, 0.004), Vector3(0, h / 2.0 + 0.04, -d / 2.0 - 0.001), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.015, 0.16, 0.025), Vector3(sx * 0.04, h * 0.55, -d / 2.0 - 0.0125), ss)
	if label != "":
		Mk.box(k, Vector3(0.24, 0.07, 0.004), Vector3(0, h - 0.2, -d / 2.0 - 0.002), Mk.mat(Color("#fbfaf6"), 0.6))
		_txt(k, label, Vector3(0, h - 0.2, -d / 2.0 - 0.0045), 0.2, 0.04, ink, null, true, 180.0)
	_blk(Vector3(w, h, d), at + Vector3(0, h / 2.0, 0), rad_to_deg(yaw))


# --- 화장실 -----------------------------------------------------------------------------------------

## 물탱크가 붙은 변기 (앞이 -z, 등이 벽). at: 벽 면 위 바닥
func _wc(p: Node3D, at: Vector3, yaw: float, lid_open: bool) -> void:
	var w := _put(p, at, yaw)
	var n := Node3D.new()
	n.position = Vector3(0, 0, -0.17)
	w.add_child(n)
	var seat_m := Mk.mat(Color("#f4f5f4"), 0.28)
	var ot := WcLook.seat_line(0.37, 0.5)
	var inn := WcLook.seat_line(0.235, 0.3)
	var mv := Vector2(0, -0.3)
	Mk.part(n, WcLook.loft("wcbody", [[ot, 0.0, 0.66, mv + Vector2(0, 0.055)], [ot, 0.012, 0.69, mv + Vector2(0, 0.052)], [ot, 0.05, 0.68, mv + Vector2(0, 0.05)], [ot, 0.17, 0.72, mv + Vector2(0, 0.04)], [ot, 0.28, 0.86, mv + Vector2(0, 0.02)],
		[ot, 0.355, 0.965, mv], [ot, 0.392, 1.0, mv], [ot, 0.402, 0.99, mv], [inn, 0.402, 1.0, mv + Vector2(0, -0.012)], [inn, 0.385, 0.97, mv + Vector2(0, -0.012)], [inn, 0.31, 0.84, mv + Vector2(0, -0.01)], [inn, 0.24, 0.55, mv], [inn, 0.215, 0.25, mv]], true), Vector3.ZERO, ceramic)
	Mk.soft(n, Vector3(0.27, 0.385, 0.2), Vector3(0, 0.1925, -0.1), ceramic, 0.03)
	Mk.part(n, WcLook.loft("wcwater", [[inn, 0.0, 0.62], [inn, 0.001, 0.62]], true), Vector3(0, 0.262, -0.302), Mk.mat(Color("#cfe3ec"), 0.04))
	for q: float in [-1.0, 1.0]:
		Mk.cyl(n, 0.011, 0.008, Vector3(q * 0.1, 0.05, -0.2), Mk.mat(Color("#e9ebec"), 0.3), Vector3(0, 0, 90), -1.0, 12)
	Mk.soft(w, Vector3(0.24, 0.36, 0.2), Vector3(0, 0.2, -0.1), ceramic, 0.04)
	var so := WcLook.seat_line(0.375, 0.475)
	var si := WcLook.seat_line(0.215, 0.285)
	var sv := Vector2(0, -0.325)
	Mk.part(n, WcLook.loft("wcseat", [[so, 0.0, 0.985, sv], [so, 0.012, 1.0, sv], [so, 0.022, 0.985, sv], [so, 0.028, 0.95, sv], [si, 0.027, 1.12, sv], [si, 0.02, 1.03, sv], [si, 0.008, 1.0, sv], [si, 0.0, 1.02, sv]]), Vector3(0, 0.406, 0), seat_m)
	for q: float in [-1.0, 1.0]:
		Mk.cyl(n, 0.012, 0.03, Vector3(q * 0.09, 0.42, -0.06), chrome, Vector3(0, 0, 90), -1.0, 10)
	Mk.part(n, WcLook.lid_mesh(), Vector3(0, 0.434, -0.06), seat_m, Vector3(100, 0, 0) if lid_open else Vector3.ZERO)
	# 물탱크, 뚜껑, 두 칸 물 내림 단추
	var tk := Vector3(0, 0.62, -0.095)
	Mk.soft(w, Vector3(0.42, 0.38, 0.18), tk, ceramic, 0.03)
	Mk.soft(w, Vector3(0.44, 0.035, 0.2), tk + Vector3(0, 0.205, -0.005), ceramic, 0.012)
	Mk.cyl(w, 0.034, 0.008, tk + Vector3(0, 0.226, -0.005), chrome, Vector3.ZERO, -1.0, 20)
	Mk.box(w, Vector3(0.03, 0.006, 0.05), tk + Vector3(-0.0155, 0.231, -0.005), chrome)
	Mk.box(w, Vector3(0.03, 0.006, 0.05), tk + Vector3(0.0155, 0.229, -0.005), Mk.mat(Color("#d8dbde"), 0.3, 0.8))
	# 벽의 앵글 밸브와 물 호스
	Mk.cyl(w, 0.018, 0.05, Vector3(-0.16, 0.2, -0.025), chrome, Vector3(90, 0, 0), -1.0, 12)
	Mk.sph(w, 0.012, Vector3(-0.16, 0.2, -0.055), chrome, Vector3.ONE, 8)
	Mk.tube(w, [Vector3(-0.16, 0.2, -0.05), Vector3(-0.16, 0.32, -0.06), Vector3(-0.15, 0.42, -0.07)], 0.006, chrome)
	_blk(Vector3(0.45, 0.82, 0.72), at + Basis(Vector3.UP, yaw) * Vector3(0, 0.41, -0.36), rad_to_deg(yaw))


## 화장실 칸 줄: x0..x1에 nb칸, 등 벽 zb(작은 z), 앞 zf. 변기는 +z를 보고, 문은 안으로 열린다
func _stalls(p: Node3D, pre: String, x0: float, x1: float, zb: float, zf: float, y: float, nb: int, end_panel: bool) -> void:
	var sw := (x1 - x0) / nb
	var dw := minf(0.62, sw - 0.3)
	var top := y + 2.0
	for i in range(1, nb + 1):
		if i == nb and not end_panel:
			continue
		var x := x0 + sw * i
		_bx(p, x - 0.0125, x + 0.0125, y + 0.15, top, zb, zf, hpl)
		_blk(Vector3(0.03, 2.0, zf - zb), Vector3(x, y + 1.0, (zb + zf) / 2.0))
		Mk.box(p, Vector3(0.012, 0.06, 0.05), Vector3(x, y + 1.9, zb + 0.025), chrome)
		Mk.box(p, Vector3(0.012, 0.06, 0.05), Vector3(x, y + 0.3, zb + 0.025), chrome)
	_bx(p, x0, x1 + (0.0125 if end_panel else 0.0), top, top + 0.045, zf - 0.02, zf + 0.025, alu)
	for i in nb:
		var sx0 := x0 + sw * i
		var cx := sx0 + sw / 2.0
		var lx := sx0 + (0.0125 if i > 0 else 0.0)
		var right_x := sx0 + sw - (0.0125 if (i < nb - 1 or end_panel) else 0.0)
		_bx(p, lx, cx - dw / 2.0, y, top, zf - 0.0125, zf + 0.0125, hpl, true)
		_bx(p, cx + dw / 2.0, right_x, y, top, zf - 0.0125, zf + 0.0125, hpl, true)
		for px: float in [lx + 0.04, right_x - 0.04]:
			Mk.box(p, Vector3(0.06, 0.12, 0.04), Vector3(px, y + 0.06, zf), chrome)
		_door(p, "bdoor:" + pre + str(i), Vector3(cx, y + 0.12, zf), Vector3(1, 0, 0), Vector3(0, 0, -1), dw, 1.78, 0.025, -1.0, "stall")
		_wc(p, Vector3(cx, y, zb), PI, i % 2 == 0)
		_paper(p, Vector3(right_x, y + 0.72, zb + 0.62), Vector3(-1, 0, 0))
		_sbin(p, Vector3(lx + 0.12, y, zb + 0.2))


## 두 롤 휴지걸이 (스테인리스)
func _paper(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	var paper := Mk.mat(Color("#fbfaf6"), 0.95)
	Mk.box(k, Vector3(0.3, 0.05, 0.01), Vector3(0, 0.03, 0.005), ss)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.012, 0.05, 0.09), Vector3(sx * 0.145, 0.0, 0.05), ss)
	for sx: float in [-0.07, 0.07]:
		Mk.cyl(k, 0.055, 0.11, Vector3(sx, -0.02, 0.07), paper, Vector3(0, 0, 90), -1.0, 18)
		Mk.cyl(k, 0.02, 0.1125, Vector3(sx, -0.02, 0.07), Mk.mat(Color("#b59a76"), 0.9), Vector3(0, 0, 90), -1.0, 10)
	Mk.cyl(k, 0.006, 0.29, Vector3(0, -0.02, 0.07), ss, Vector3(0, 0, 90), -1.0, 8)
	Mk.box(k, Vector3(0.1, 0.1, 0.002), Vector3(-0.07, -0.1, 0.126), paper)


## 칸 안 작은 휴지통 (뚜껑 달린 흰 통)
func _sbin(p: Node3D, at: Vector3) -> void:
	Mk.soft(p, Vector3(0.18, 0.28, 0.24), at + Vector3(0, 0.14, 0), white, 0.03)
	Mk.soft(p, Vector3(0.19, 0.03, 0.25), at + Vector3(0, 0.29, 0), Mk.mat(Color("#dcdcd8"), 0.4), 0.012)


## 세면대 (앞이 -z, 등은 벽): 석재 상판, 받침쇠, 그릇 세면기, 센서 꼭지, 배수구와 트랩, 물비누 펌프
func _vanity(p: Node3D, at: Vector3, yaw: float, l: float, nb: int) -> void:
	var k := _put(p, at, yaw)
	var d := 0.55
	var top := 0.84
	Mk.soft(k, Vector3(l, 0.03, d), Vector3(0, top - 0.015, -d / 2.0), quartz, 0.006)
	Mk.box(k, Vector3(l, 0.12, 0.02), Vector3(0, top - 0.09, -d + 0.01), quartz)
	Mk.box(k, Vector3(l, 0.1, 0.015), Vector3(0, top + 0.05, -0.0075), quartz)
	for i in nb + 1:
		var bx := -l / 2.0 + 0.1 + (l - 0.2) * i / maxf(nb, 1.0)
		Mk.box(k, Vector3(0.03, 0.22, 0.012), Vector3(bx, top - 0.14, -0.006), ss)
		Mk.box(k, Vector3(0.03, 0.012, d - 0.06), Vector3(bx, top - 0.036, -d / 2.0 + 0.01), ss)
	for i in nb:
		var bx := -l / 2.0 + l * (i + 0.5) / nb
		Mk.part(k, WcLook.basin(0.46, 0.36, 0.14, 0.08), Vector3(bx, top, -0.3), ceramic)
		Mk.cyl(k, 0.021, 0.004, Vector3(bx, top + 0.03, -0.3), chrome, Vector3.ZERO, -1.0, 16)
		Mk.cyl(k, 0.024, 0.03, Vector3(bx, top + 0.015, -0.07), chrome, Vector3.ZERO, -1.0, 16)
		Mk.tube(k, [Vector3(bx, top + 0.02, -0.07), Vector3(bx, top + 0.3, -0.07), Vector3(bx, top + 0.345, -0.11), Vector3(bx, top + 0.335, -0.22), Vector3(bx, top + 0.3, -0.25)], 0.013, chrome)
		Mk.box(k, Vector3(0.016, 0.03, 0.006), Vector3(bx, top + 0.2, -0.084), Mk.mat(Color("#141518"), 0.15))
		Mk.tube(k, [Vector3(bx, top - 0.02, -0.3), Vector3(bx, top - 0.3, -0.3), Vector3(bx, top - 0.38, -0.25), Vector3(bx, top - 0.34, -0.18), Vector3(bx, top - 0.34, -0.01)], 0.018, chrome)
		var sx2 := bx + 0.25
		Mk.cyl(k, 0.02, 0.03, Vector3(sx2, top + 0.015, -0.08), chrome, Vector3.ZERO, -1.0, 14)
		Mk.cyl(k, 0.007, 0.08, Vector3(sx2, top + 0.07, -0.08), chrome, Vector3.ZERO, -1.0, 8)
		Mk.box(k, Vector3(0.012, 0.012, 0.06), Vector3(sx2, top + 0.11, -0.1), chrome)
	_blk(Vector3(l, 0.9, d), at + Basis(Vector3.UP, yaw) * Vector3(0, 0.45, -d / 2.0), rad_to_deg(yaw))


## 손 넣는 칸이 위에 있는 손 건조기 (벽). at: 벽 면 위 바닥
func _dryer(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	var body := Mk.mat(Color("#d9dcdf"), 0.3, 0.55)
	var slot := Mk.mat(Color("#2a2d31"), 0.4)
	Mk.soft(k, Vector3(0.3, 0.66, 0.1), Vector3(0, 1.06, 0.05), body, 0.02)
	Mk.soft(k, Vector3(0.3, 0.42, 0.13), Vector3(0, 0.94, 0.165), body, 0.03)
	Mk.soft(k, Vector3(0.3, 0.08, 0.06), Vector3(0, 1.35, 0.2), body, 0.02)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.02, 0.24, 0.13), Vector3(sx * 0.14, 1.27, 0.165), body, 0.008)
	Mk.box(k, Vector3(0.26, 0.004, 0.12), Vector3(0, 1.152, 0.165), slot)
	Mk.box(k, Vector3(0.26, 0.2, 0.004), Vector3(0, 1.25, 0.102), slot)
	Mk.box(k, Vector3(0.18, 0.006, 0.004), Vector3(0, 1.3, 0.105), Mk.glow(Color("#5fb7ff"), 1.2))
	Mk.soft(k, Vector3(0.12, 0.05, 0.004), Vector3(0, 0.98, 0.232), Mk.mat(Color("#121417"), 0.15), 0.01)
	Mk.sph(k, 0.004, Vector3(0.04, 0.98, 0.236), Mk.glow(Color("#43d17a"), 1.2), Vector3.ONE, 6)
	var c := at + n * 0.12 + Vector3(0, 1.06, 0)
	_blk(Vector3(absf(n.z), 0, absf(n.x)) * 0.3 + n.abs() * 0.24 + Vector3(0, 0.66, 0), c)


## 종이 타월 통 (at: 벽 면, 통 가운데 높이)
func _towel(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.soft(k, Vector3(0.28, 0.36, 0.11), Vector3(0, 0, 0.055), white, 0.02)
	Mk.box(k, Vector3(0.2, 0.012, 0.03), Vector3(0, -0.175, 0.07), black)
	Mk.box(k, Vector3(0.12, 0.07, 0.002), Vector3(0, -0.21, 0.075), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(8, 0, 0))
	Mk.box(k, Vector3(0.06, 0.1, 0.003), Vector3(0, 0.05, 0.111), Mk.glass(Color(0.3, 0.32, 0.35, 0.5)))


## 발로 여는 스테인리스 휴지통
func _bin(p: Node3D, at: Vector3) -> void:
	Mk.cyl(p, 0.15, 0.4, at + Vector3(0, 0.22, 0), ss, Vector3.ZERO, 0.14, 24)
	Mk.sph(p, 0.15, at + Vector3(0, 0.42, 0), ss, Vector3(1, 0.16, 1), 20)
	Mk.cyl(p, 0.142, 0.02, at + Vector3(0, 0.01, 0), black, Vector3.ZERO, -1.0, 24)
	Mk.box(p, Vector3(0.08, 0.015, 0.06), at + Vector3(0, 0.03, -0.16), black)
	_blk(Vector3(0.32, 0.45, 0.32), at + Vector3(0, 0.225, 0))


## 바닥 배수구 (스테인리스 판과 틈)
func _drain(p: Node3D, x: float, z: float, y: float) -> void:
	_bx(p, x - 0.075, x + 0.075, y, y + 0.002, z - 0.075, z + 0.075, ss)
	for i in 5:
		_bx(p, x - 0.05, x + 0.05, y + 0.002, y + 0.0025, z - 0.048 + i * 0.024, z - 0.042 + i * 0.024, black)


# --- 분장 -------------------------------------------------------------------------------------------

## 전구 거울 한 칸 (k: 벽에 붙인 노드, 바닥이 y 0). 흰 뒤판, 위 · 양옆 전구, 진짜로 비치는 거울
func _bulb_mirror(k: Node3D, world_at: Vector3, n: Vector3, w: float, h: float, ym: float) -> void:
	Mk.box(k, Vector3(w + 0.26, h + 0.24, 0.025), Vector3(0, ym + 0.03, 0.0125), lacquer)
	var bulb := Mk.glow(Color("#fff1d6"), 1.35)
	var sock := Mk.mat(Color("#d9d6cf"), 0.35, 0.4)
	var nb := maxi(3, int(round(w / 0.2)))
	for i in nb + 1:
		var bx := -w / 2.0 + w * i / nb
		Mk.cyl(k, 0.014, 0.02, Vector3(bx, ym + h / 2.0 + 0.08, 0.035), sock, Vector3(90, 0, 0), -1.0, 10)
		Mk.sph(k, 0.032, Vector3(bx, ym + h / 2.0 + 0.08, 0.072), bulb, Vector3.ONE, 12)
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			var by := ym - h / 2.0 + 0.08 + (h - 0.1) * i / 3.0
			Mk.cyl(k, 0.014, 0.02, Vector3(sx * (w / 2.0 + 0.085), by, 0.035), sock, Vector3(90, 0, 0), -1.0, 10)
			Mk.sph(k, 0.032, Vector3(sx * (w / 2.0 + 0.085), by, 0.072), bulb, Vector3.ONE, 12)
	var mr := Mirror.make(_dn, Vector2(w, h), world_at + n * 0.026 + Vector3(0, ym, 0), rad_to_deg(atan2(n.x, n.z)))
	mr.depth = 5.5
	mr.reach = 2.8


## 분장대 위 (k: 벽에 붙인 노드, 위가 top, z가 벽에서 나오는 쪽, 깊이 0.55): 팔레트, 붓 통, 병, 립스틱. v마다 다른 것 하나 더
func _cosmetics(k: Node3D, top: float, v: int) -> void:
	var pal := Node3D.new()
	pal.position = Vector3(-0.25, top, 0.32)
	pal.rotation_degrees.y = 8.0 * (v - 1)
	k.add_child(pal)
	Mk.soft(pal, Vector3(0.2, 0.014, 0.13), Vector3(0, 0.007, 0), black, 0.004)
	var pcs := [Color("#e8c3a8"), Color("#d9a88a"), Color("#b97a5a"), Color("#c8323d"), Color("#8a4a6a"), Color("#d9b27a"), Color("#6a4a3a"), Color("#f2d6c8")]
	for i in 8:
		Mk.cyl(pal, 0.019, 0.004, Vector3(-0.07 + (i % 4) * 0.047, 0.015, -0.028 + int(i / 4.0) * 0.056), Mk.mat(pcs[(i + v) % 8], 0.7), Vector3.ZERO, -1.0, 14)
	var cup := Vector3(0.24, top, 0.12)
	Mk.cyl(k, 0.035, 0.11, cup + Vector3(0, 0.055, 0), Mk.mat(Color("#2a2b2e"), 0.4), Vector3.ZERO, -1.0, 16)
	for i in 5:
		var ang := i * 1.3
		var tip := cup + Vector3(cos(ang) * 0.035, 0.2, sin(ang) * 0.035)
		var even := i % 2 == 0
		Mk.tube(k, [cup + Vector3(cos(ang) * 0.01, 0.02, sin(ang) * 0.01), tip], 0.005, Mk.mat(Color("#1d1d20"), 0.4) if even else Mk.mat(Color("#c9a24a"), 0.4, 0.6))
		Mk.sph(k, 0.011, tip + Vector3(cos(ang) * 0.004, 0.012, sin(ang) * 0.004), Mk.mat(Color("#e9dccb") if even else Color("#3a2a22"), 0.9), Vector3(1, 1.8, 1), 8)
	# 파운데이션 병 (둥근 어깨, 검은 뚜껑)
	Mk.part(k, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.028, 0.06), Vector2(0.02, 0.075), Vector2(0.0, 0.075)], 18), Vector3(0.05, top, 0.08), Mk.mat(Color("#d8b48f"), 0.2))
	Mk.cyl(k, 0.013, 0.03, Vector3(0.05, top + 0.09, 0.08), black, Vector3.ZERO, -1.0, 12)
	var lips := [Color("#c8323d"), Color("#b56a7a")]
	for i in 2:
		Mk.cyl(k, 0.009, 0.07, Vector3(-0.05 + i * 0.028, top + 0.035, 0.12), Mk.mat(Color("#1d1d20"), 0.3, 0.4), Vector3.ZERO, -1.0, 10)
		Mk.cyl(k, 0.0085, 0.02, Vector3(-0.05 + i * 0.028, top + 0.08, 0.12), Mk.mat(lips[i], 0.4), Vector3.ZERO, -1.0, 10)
	match v:
		0:
			# 헤어드라이어 (누운 몸통, 입, 손잡이, 선)
			var dr := Vector3(-0.05, top + 0.045, 0.4)
			Mk.cyl(k, 0.045, 0.17, dr, black, Vector3(0, 0, 90), -1.0, 18)
			Mk.cyl(k, 0.03, 0.07, dr + Vector3(-0.115, 0, 0), black, Vector3(0, 0, 90), 0.036, 16)
			Mk.cyl(k, 0.044, 0.004, dr + Vector3(0.086, 0, 0), dark, Vector3(0, 0, 90), -1.0, 18)
			Mk.cyl(k, 0.02, 0.14, dr + Vector3(0.03, -0.03, 0.08), black, Vector3(80, 0, 0), -1.0, 12)
			Mk.tube(k, [dr + Vector3(0.03, -0.04, 0.15), Vector3(0.2, top + 0.005, 0.45), Vector3(0.4, top + 0.005, 0.3), Vector3(0.44, top + 0.14, 0.012)], 0.004, black)
		1:
			# 헤어 스프레이와 둥근 빗
			Mk.cyl(k, 0.03, 0.19, Vector3(0.38, top + 0.095, 0.1), Mk.mat(Color("#7a3a8a"), 0.3, 0.5), Vector3.ZERO, -1.0, 16)
			Mk.cyl(k, 0.031, 0.04, Vector3(0.38, top + 0.21, 0.1), Mk.mat(Color("#e9e4da"), 0.3), Vector3.ZERO, -1.0, 16)
			Mk.cyl(k, 0.012, 0.18, Vector3(0.05, top + 0.012, 0.42), Mk.mat(Color("#2a2b2e"), 0.4), Vector3(0, 0, 90), -1.0, 10)
			Mk.cyl(k, 0.026, 0.09, Vector3(-0.08, top + 0.026, 0.42), Mk.mat(Color("#8a6446"), 0.8), Vector3(0, 0, 90), -1.0, 12)
		_:
			# 휴지 상자와 접은 수건
			Mk.box(k, Vector3(0.24, 0.1, 0.12), Vector3(0.36, top + 0.05, 0.12), Mk.mat(Color("#e7d8c4"), 0.6))
			Mk.soft(k, Vector3(0.06, 0.04, 0.03), Vector3(0.36, top + 0.11, 0.12), Mk.mat(Color("#fbfaf6"), 0.95), 0.012)
			Mk.soft(k, Vector3(0.32, 0.06, 0.22), Vector3(-0.02, top + 0.03, 0.4), Mk.fabric(Color("#f4f1ea")), 0.025)


## 서랍장 (흰 래커 몸통, 나무 서랍 셋, 막대 손잡이, 검은 굽). x가 벽(xw)에서 나온다. 서랍은 top보다 6 cm 아래까지
func _pedestal(p: Node3D, xw: float, z0: float, z1: float, y: float, top: float, d: float) -> void:
	_bx(p, xw, xw + d - 0.03, y + 0.08, top, z0, z1, lacquer)
	_bx(p, xw, xw + d - 0.08, y, y + 0.08, z0 + 0.02, z1 - 0.02, black)
	var dh := (top - y - 0.15) / 3.0
	for k in 3:
		var y0 := y + 0.09 + k * dh
		_bx(p, xw + d - 0.03, xw + d - 0.012, y0 + 0.005, y0 + dh - 0.005, z0 + 0.008, z1 - 0.008, oak)
		_bx(p, xw + d - 0.012, xw + d + 0.012, y0 + dh * 0.62, y0 + dh * 0.62 + 0.012, (z0 + z1) / 2.0 - 0.07, (z0 + z1) / 2.0 + 0.07, ss)
	_bx(p, xw + d - 0.03, xw + d - 0.012, y + 0.09 + 3.0 * dh, top, z0 + 0.008, z1 - 0.008, lacquer)
	_blk(Vector3(d, top - y, z1 - z0), Vector3(xw + d / 2.0, (y + top) / 2.0, (z0 + z1) / 2.0))


## 서쪽 벽(xw, 방은 +x)에 붙은 긴 분장대: 서랍장 넷 사이에 다리 칸 셋, 칸마다 전구 거울 · 화장품 · 분장 의자, 사이 벽에 USB 콘센트
func _makeup_counter(p: Node3D, xw: float, z0: float, z1: float, y: float) -> void:
	var d := 0.55
	var top := y + 0.78
	_bx(p, xw, xw + d, top - 0.03, top, z0, z1, quartz)
	_bx(p, xw + d - 0.02, xw + d, top - 0.065, top - 0.03, z0, z1, quartz)
	var kw := (z1 - z0 - 1.6) / 3.0
	for i in 4:
		var p0 := z0 + i * (0.4 + kw)
		_pedestal(p, xw, p0, p0 + 0.4, y, top - 0.03, d - 0.02)
	for j in range(1, 3):
		_plate(p, Vector3(xw, y + 0.92, z0 + 0.2 + j * (0.4 + kw)), Vector3(1, 0, 0), "usb")
	for i in 3:
		var zc := z0 + 0.4 + kw / 2.0 + i * (0.4 + kw)
		var st := _on(p, Vector3(xw, y, zc), Vector3(1, 0, 0))
		_bulb_mirror(st, Vector3(xw, y, zc), Vector3(1, 0, 0), 0.95, 0.85, 1.455)
		_cosmetics(st, 0.78, i)
		_mk_chair(p, Vector3(xw + 1.02, y, zc), PI / 2.0, Vector3(xw + 1.75, y, zc))


## 가발 받침 (머리 모형과 머리카락)
func _wig(p: Node3D, at: Vector3, hair: Color) -> void:
	var foam := Mk.mat(Color("#ecebe6"), 0.7)
	Mk.cyl(p, 0.06, 0.012, at + Vector3(0, 0.006, 0), black, Vector3.ZERO, -1.0, 16)
	Mk.cyl(p, 0.012, 0.22, at + Vector3(0, 0.12, 0), chrome, Vector3.ZERO, -1.0, 8)
	Mk.cyl(p, 0.04, 0.06, at + Vector3(0, 0.26, 0), foam, Vector3.ZERO, 0.045, 14)
	Mk.sph(p, 0.095, at + Vector3(0, 0.37, 0), foam, Vector3(0.85, 1.1, 0.95), 18)
	Mk.sph(p, 0.105, at + Vector3(0, 0.405, 0.025), Mk.fabric(hair), Vector3(0.92, 0.95, 0.95), 18)
	Mk.soft(p, Vector3(0.18, 0.26, 0.08), at + Vector3(0, 0.3, 0.06), Mk.fabric(hair), 0.04)


## 옷 다리미 (스팀): 물통 받침, 기둥, 호스와 머리
func _steamer(p: Node3D, at: Vector3) -> void:
	Mk.soft(p, Vector3(0.3, 0.26, 0.26), at + Vector3(0, 0.15, 0), white, 0.04)
	Mk.cyl(p, 0.09, 0.14, at + Vector3(0, 0.33, 0), Mk.glass(Color(0.7, 0.85, 0.95, 0.4)), Vector3.ZERO, -1.0, 16)
	for sx: float in [-0.1, 0.1]:
		Mk.cyl(p, 0.025, 0.02, at + Vector3(sx, 0.012, 0.1), black, Vector3(0, 0, 90), -1.0, 10)
	Mk.cyl(p, 0.012, 1.3, at + Vector3(0.1, 1.0, -0.08), chrome, Vector3.ZERO, -1.0, 8)
	Mk.box(p, Vector3(0.32, 0.02, 0.02), at + Vector3(0.1, 1.62, -0.08), chrome)
	Mk.tube(p, [at + Vector3(-0.06, 0.3, -0.12), at + Vector3(-0.12, 0.7, -0.14), at + Vector3(-0.02, 1.2, -0.12), at + Vector3(0.02, 1.4, -0.1)], 0.014, Mk.mat(Color("#2a2b2e"), 0.6))
	Mk.soft(p, Vector3(0.06, 0.16, 0.1), at + Vector3(0.02, 1.46, -0.1), Mk.mat(Color("#3a5b8a"), 0.4), 0.02)
	_blk(Vector3(0.34, 1.7, 0.34), at + Vector3(0, 0.85, 0))


## 작은 탁자 (나무, 다리 넷)
func _table(p: Node3D, at: Vector3, w: float, d: float, h: float) -> void:
	Mk.soft(p, Vector3(w, 0.03, d), at + Vector3(0, h - 0.015, 0), oak, 0.006)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(p, Vector3(0.035, h - 0.03, 0.035), at + Vector3(sx * (w / 2.0 - 0.04), (h - 0.03) / 2.0, sz * (d / 2.0 - 0.04)), walnut)
	_blk(Vector3(w, h, d), at + Vector3(0, h / 2.0, 0))


# --- 준비실 ------------------------------------------------------------------------------------------

## 서서 쓰는 정수기 (앞이 -z): 흰 몸통, 검은 조작판(냉수 · 정수 · 온수), 꼭지, 물받이, 옆 종이컵 통
func _purifier(p: Node3D, at: Vector3, yaw: float, id: String) -> void:
	var k := _put(p, at, yaw)
	Mk.box(k, Vector3(0.3, 0.06, 0.4), Vector3(0, 0.03, 0.01), Mk.mat(Color("#8e9396"), 0.5))
	Mk.soft(k, Vector3(0.3, 1.06, 0.42), Vector3(0, 0.59, 0), Mk.mat(Color("#f2f3f1"), 0.3), 0.02)
	Mk.soft(k, Vector3(0.24, 0.14, 0.01), Vector3(0, 0.99, -0.212), Mk.mat(Color("#121417"), 0.12), 0.006)
	var cols := [Color("#5fb7ff"), Color("#e9f2ff"), Color("#ff6a4d")]
	var names := ["냉수", "정수", "온수"]
	for i in 3:
		var bx := 0.07 - i * 0.07
		Mk.cyl(k, 0.012, 0.003, Vector3(bx, 0.975, -0.218), Mk.glow(cols[i], 0.9), Vector3(90, 0, 0), -1.0, 14)
		_txt(k, str(names[i]), Vector3(bx, 1.025, -0.2185), 0.05, 0.02, Color("#e9eef2"), null, false, 180.0)
	Mk.box(k, Vector3(0.2, 0.17, 0.004), Vector3(0, 0.8, -0.212), Mk.mat(Color("#1e2125"), 0.5))
	for sx: float in [-0.045, 0.045]:
		Mk.cyl(k, 0.01, 0.04, Vector3(sx, 0.86, -0.225), chrome, Vector3.ZERO, -1.0, 10)
	Mk.box(k, Vector3(0.22, 0.025, 0.09), Vector3(0, 0.71, -0.245), Mk.mat(Color("#9aa0a5"), 0.4, 0.4))
	for i in 5:
		Mk.box(k, Vector3(0.2, 0.002, 0.006), Vector3(0, 0.7235, -0.21 - i * 0.017), black)
	Mk.cyl(k, 0.042, 0.3, Vector3(0.19, 0.85, -0.05), Mk.glass(Color(0.85, 0.9, 0.95, 0.4)), Vector3.ZERO, -1.0, 16)
	Mk.cyl(k, 0.036, 0.26, Vector3(0.19, 0.84, -0.05), Mk.mat(Color("#fbfaf6"), 0.8), Vector3.ZERO, 0.03, 16)
	for i in 8:
		Mk.box(k, Vector3(0.004, 0.2, 0.004), Vector3(-0.1 + i * 0.028, 0.35, -0.212), Mk.mat(Color("#c9ccd0"), 0.5))
	var b := Basis(Vector3.UP, yaw)
	_blk(Vector3(0.32, 1.12, 0.44), at + Vector3(0, 0.56, 0), rad_to_deg(yaw))
	fl._usable("water:" + id, Vector3(0.3, 0.5, 0.14), O + at + b * Vector3(0, 0.85, -0.25), rad_to_deg(yaw))


## 작은 냉장고 (앞이 -z): 속이 보이는 통(선반 둘, 등, 캔 · 물병 · 주스), 열고 닫는 문(문 칸, 고무 테, 손잡이)
func _fridge(p: Node3D, at: Vector3, yaw: float, id: String) -> void:
	var k := _put(p, at, yaw)
	var sh := Mk.mat(Color("#3b3e42"), 0.3, 0.55)
	var lin := Mk.mat(Color("#f1f2f0"), 0.35)
	var w := 0.5
	var h := 0.84
	var d := 0.5
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.03, h, d), Vector3(sx * (w / 2.0 - 0.015), h / 2.0 + 0.02, 0.0), sh)
		Mk.box(k, Vector3(0.004, h - 0.18, d - 0.06), Vector3(sx * (w / 2.0 - 0.032), 0.15 + (h - 0.18) / 2.0, 0.0), lin)
	Mk.box(k, Vector3(w, 0.03, d), Vector3(0, h + 0.005, 0), sh)
	Mk.box(k, Vector3(w, 0.12, d), Vector3(0, 0.08, 0), sh)
	Mk.box(k, Vector3(w, h, 0.03), Vector3(0, h / 2.0 + 0.02, d / 2.0 - 0.015), sh)
	Mk.box(k, Vector3(w - 0.064, h - 0.18, 0.004), Vector3(0, 0.15 + (h - 0.18) / 2.0, d / 2.0 - 0.032), lin)
	Mk.box(k, Vector3(w - 0.064, 0.004, d - 0.06), Vector3(0, 0.142, 0.0), lin)
	Mk.box(k, Vector3(w - 0.064, 0.004, d - 0.06), Vector3(0, h - 0.012, 0.0), lin)
	for sy: float in [0.38, 0.6]:
		Mk.box(k, Vector3(w - 0.07, 0.008, d - 0.1), Vector3(0, sy, 0.0), Mk.glass(Color(0.85, 0.93, 0.96, 0.4)))
		Mk.box(k, Vector3(w - 0.07, 0.016, 0.012), Vector3(0, sy, -(d - 0.1) / 2.0), lin)
	Mk.box(k, Vector3(0.08, 0.02, 0.03), Vector3(0, h - 0.035, 0.1), Mk.glow(Color("#f6fbff"), 1.0))
	var cans := [Color("#c8323d"), Color("#2f6a9a"), Color("#e8b83a"), Color("#3a9a5a")]
	for i in 4:
		Mk.cyl(k, 0.033, 0.12, Vector3(-0.15 + i * 0.1, 0.39 + 0.06, 0.05), Mk.mat(cans[i], 0.3, 0.6), Vector3.ZERO, -1.0, 14)
		Mk.cyl(k, 0.028, 0.004, Vector3(-0.15 + i * 0.1, 0.512, 0.05), Mk.mat(Color("#c9ccd0"), 0.3, 0.9), Vector3.ZERO, -1.0, 14)
	for i in 3:
		_bottle(k, Vector3(-0.12 + i * 0.11, 0.146, 0.05))
	var juice := [Color("#f2a33a"), Color("#e9e4da"), Color("#7ab84a")]
	for i in 3:
		Mk.box(k, Vector3(0.07, 0.13, 0.05), Vector3(-0.12 + i * 0.1, 0.61 + 0.065, 0.06), Mk.mat(juice[i], 0.6))
	Mk.box(k, Vector3(w - 0.06, 0.08, 0.004), Vector3(0, 0.08, -d / 2.0 - 0.002), Mk.mat(Color("#18191b"), 0.7))
	for i in 6:
		Mk.box(k, Vector3(w - 0.1, 0.004, 0.003), Vector3(0, 0.05 + i * 0.012, -d / 2.0 - 0.004), Mk.mat(Color("#3b3e42"), 0.5))
	_blk(Vector3(w, h + 0.03, d), at + Vector3(0, (h + 0.03) / 2.0, 0), rad_to_deg(yaw))
	# 문: 경첩은 오른쪽 앞 모서리, 앞으로 열린다
	var b := Basis(Vector3.UP, yaw)
	var dh := h + 0.02 - 0.14
	var hg := _hinge(at + b * Vector3(w / 2.0, 0.14, -d / 2.0), b * Vector3(-1, 0, 0), b * Vector3(0, 0, -1))
	var pv: Node3D = hg[0]
	var so: float = hg[3]
	var zo := so * 0.025
	Mk.soft(pv, Vector3(w - 0.004, dh, 0.05), Vector3(w / 2.0, dh / 2.0, zo), sh, 0.01)
	var inner := zo - so * 0.025
	for sd: float in [-1.0, 1.0]:
		Mk.box(pv, Vector3(0.02, dh - 0.04, 0.006), Vector3(w / 2.0 + sd * (w / 2.0 - 0.03), dh / 2.0, inner - so * 0.003), Mk.mat(Color("#5a5d61"), 0.8))
		Mk.box(pv, Vector3(w - 0.06, 0.02, 0.006), Vector3(w / 2.0, dh / 2.0 + sd * (dh / 2.0 - 0.03), inner - so * 0.003), Mk.mat(Color("#5a5d61"), 0.8))
	for by: float in [0.18, 0.46]:
		Mk.box(pv, Vector3(w - 0.12, 0.07, 0.06), Vector3(w / 2.0, by, inner - so * 0.035), lin)
		for i in 3:
			Mk.cyl(pv, 0.022, 0.13, Vector3(0.12 + i * 0.12, by + 0.06, inner - so * 0.035), Mk.glass(Color(0.85, 0.75, 0.5, 0.55)), Vector3.ZERO, -1.0, 12)
	Mk.box(pv, Vector3(0.025, 0.36, 0.03), Vector3(w - 0.03, dh * 0.5, zo + so * 0.04), Mk.mat(Color("#c9ccd0"), 0.35, 0.8))
	Mk.merge(pv)
	_register(id, pv, float(hg[1]), float(hg[2]), w, dh, zo, null, Vector3(w - 0.04, dh - 0.06, 0.14), at + b * Vector3(0, 0.14 + dh / 2.0, -d / 2.0 - 0.06), rad_to_deg(yaw))


## 화이트보드 (알루미늄 테, 펜 받침과 펜 셋, 지우개, 자석으로 붙인 순서지, 손글씨)
func _whiteboard(p: Node3D, at: Vector3, n: Vector3, w: float, h: float, title: String, lines: String) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(w, h, 0.012), Vector3(0, 0, 0.012), Mk.mat(Color("#f6f7f6"), 0.12))
	for sy: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(w + 0.04, 0.025, 0.028), Vector3(0, sy * (h / 2.0 + 0.0125), 0.014), alu, 0.008)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.025, h + 0.05, 0.028), Vector3(sx * (w / 2.0 + 0.0125), 0, 0.014), alu, 0.008)
	Mk.box(k, Vector3(w * 0.6, 0.02, 0.07), Vector3(0, -h / 2.0 - 0.035, 0.045), alu)
	Mk.box(k, Vector3(w * 0.6, 0.03, 0.006), Vector3(0, -h / 2.0 - 0.025, 0.08), alu)
	var mc := [Color("#1b1c1f"), Color("#1f4fa8"), Color("#c62a2a")]
	for i in 3:
		var mx := -0.12 + i * 0.07
		Mk.cyl(k, 0.009, 0.12, Vector3(mx, -h / 2.0 - 0.016, 0.05), white, Vector3(0, 0, 90), -1.0, 10)
		Mk.cyl(k, 0.0095, 0.03, Vector3(mx - 0.06, -h / 2.0 - 0.016, 0.05), Mk.mat(mc[i], 0.4), Vector3(0, 0, 90), -1.0, 10)
	Mk.box(k, Vector3(0.13, 0.03, 0.05), Vector3(0.18, -h / 2.0 - 0.01, 0.05), Mk.mat(Color("#2a2c30"), 0.6))
	Mk.box(k, Vector3(0.13, 0.008, 0.05), Vector3(0.18, -h / 2.0 - 0.029, 0.05), Mk.fabric(Color("#7d7f83")))
	var sp := Vector3(w / 2.0 - 0.18, h / 2.0 - 0.22, 0.019)
	Mk.box(k, Vector3(0.21, 0.297, 0.002), sp, Mk.mat(Color("#fbfaf6"), 0.9), Vector3(0, 0, 2))
	for i in 9:
		Mk.box(k, Vector3(0.15 - (i % 3) * 0.025, 0.006, 0.001), sp + Vector3(-0.01, 0.1 - i * 0.025, 0.0015), Mk.mat(Color("#8b847a"), 0.9))
	for mx: float in [-0.08, 0.08]:
		Mk.cyl(k, 0.012, 0.008, sp + Vector3(mx, 0.135, 0.004), Mk.mat(Color("#c62a2a") if mx < 0.0 else Color("#1f4fa8"), 0.4), Vector3(90, 0, 0), -1.0, 12)
	_txt_l(k, title, Vector3(-w / 2.0 + 0.06, h / 2.0 - 0.08, 0.0185), w * 0.5, 0.075, Color("#1f4fa8"), Mk.font_hand)
	_txt_l(k, lines, Vector3(-w / 2.0 + 0.06, h / 2.0 - 0.38, 0.0185), w * 0.55, 0.48, Color("#1b1c1f"), Mk.font_hand)


## 옷걸이 고리 줄 (나무 판, 고리 여러 개). hang: 고리마다 걸린 것 ("bag" 옷 덮개, "tote" 가방, "coat" 외투, "" 없음)
func _hooks(p: Node3D, at: Vector3, n: Vector3, l: float, hang: Array) -> void:
	var k := _on(p, at, n)
	Mk.soft(k, Vector3(l, 0.08, 0.02), Vector3(0, 0, 0.01), oak, 0.006)
	for i in hang.size():
		var hx := -l / 2.0 + l * (i + 0.5) / hang.size()
		Mk.cyl(k, 0.007, 0.06, Vector3(hx, 0.0, 0.05), chrome, Vector3(90, 0, 0), -1.0, 8)
		Mk.tube(k, [Vector3(hx, 0.0, 0.08), Vector3(hx, 0.035, 0.09)], 0.006, chrome)
		match str(hang[i]):
			"bag":
				Mk.soft(k, Vector3(0.55, 1.0, 0.12), Vector3(hx, -0.5, 0.1), Mk.mat(Color("#4d5156"), 0.85), 0.04)
				Mk.box(k, Vector3(0.008, 0.92, 0.124), Vector3(hx, -0.52, 0.1), black)
			"tote":
				Mk.soft(k, Vector3(0.34, 0.36, 0.08), Vector3(hx, -0.26, 0.09), Mk.fabric(Color("#d8c7a6")), 0.03)
				Mk.tube(k, [Vector3(hx - 0.1, -0.08, 0.09), Vector3(hx, 0.01, 0.085), Vector3(hx + 0.1, -0.08, 0.09)], 0.008, Mk.fabric(Color("#d8c7a6")))
			"coat":
				Mk.soft(k, Vector3(0.44, 0.8, 0.1), Vector3(hx, -0.42, 0.1), Mk.fabric(Color("#3a4250")), 0.05)


## 무대 순서를 받아 적는 판 (클립보드와 볼펜)
func _clipboard(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.23, 0.32, 0.006), Vector3(0, 0, 0.003), Mk.mat(Color("#8a6446"), 0.6))
	Mk.box(k, Vector3(0.21, 0.28, 0.002), Vector3(0, -0.012, 0.007), Mk.mat(Color("#fbfaf6"), 0.9))
	Mk.box(k, Vector3(0.1, 0.04, 0.016), Vector3(0, 0.14, 0.012), chrome)
	_txt(k, "출연자 도착 확인", Vector3(0, 0.1, 0.0085), 0.17, 0.022, ink)
	for i in 8:
		Mk.box(k, Vector3(0.18, 0.002, 0.001), Vector3(0, 0.07 - i * 0.026, 0.0085), Mk.mat(Color("#8b847a"), 0.9))
		if i < 5:
			Mk.box(k, Vector3(0.018, 0.004, 0.001), Vector3(0.07, 0.08 - i * 0.026, 0.0088), Mk.mat(Color("#1f4fa8"), 0.6), Vector3(0, 0, 30))
	Mk.cyl(k, 0.005, 0.13, Vector3(0.13, -0.05, 0.012), Mk.mat(Color("#1f4fa8"), 0.4), Vector3(0, 0, 8), -1.0, 8)


## 철망 선반 (기둥 넷, 선반 넷) 위에 장비 상자 · 케이블 감개 · 종이 상자
func _wire_shelf(p: Node3D, at: Vector3, yaw: float, l: float, d: float, h: float, seed: int) -> void:
	var k := _put(p, at, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.013, h, Vector3(sx * (l / 2.0 - 0.015), h / 2.0, sz * (d / 2.0 - 0.015)), chrome, Vector3.ZERO, -1.0, 10)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var gap := (h - 0.2) / 3.0
	for lv in 4:
		var sy := 0.12 + lv * gap
		Mk.box(k, Vector3(l, 0.006, d), Vector3(0, sy, 0), Mk.mat(Color("#c9ccd0"), 0.35, 0.8))
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(l, 0.025, 0.006), Vector3(0, sy + 0.01, sz * d / 2.0), chrome)
		if lv == 3:
			continue
		var x := -l / 2.0 + 0.05
		while x < l / 2.0 - 0.2:
			var kind := rng.randi_range(0, 2)
			var bw := rng.randf_range(0.25, 0.42)
			if x + bw > l / 2.0 - 0.03:
				break
			var bh := minf(rng.randf_range(0.18, 0.32), gap - 0.05)
			var bc := Vector3(x + bw / 2.0, sy + 0.003 + bh / 2.0, 0)
			match kind:
				0:
					Mk.box(k, Vector3(bw, bh, d - 0.06), bc, Mk.mat(Color("#1d1e21"), 0.6))
					for ex: float in [-1.0, 1.0]:
						Mk.box(k, Vector3(0.012, bh + 0.004, d - 0.055), bc + Vector3(ex * (bw / 2.0 - 0.006), 0, 0), alu)
					Mk.box(k, Vector3(0.05, 0.03, 0.012), bc + Vector3(0, bh * 0.2, -(d - 0.06) / 2.0 - 0.006), chrome)
				1:
					# 1.24.2: 케이블 릴 (축이 옆으로 누워 앞에서 감긴 줄이 보인다): 양쪽 날개판, 감긴 줄과 홈, 축, 늘어진 끝과 단자
					var rr := minf(bh, 0.28) / 2.0
					var rc := bc + Vector3(0, rr - bh / 2.0, 0)
					var fl_m := Mk.mat(Color("#b8323a") if rng.randf() < 0.5 else Color("#2b5a9a"), 0.5)
					var cab_m := Mk.mat(Color("#e2a531") if rng.randf() < 0.5 else Color("#1b1c1f"), 0.65)
					for fx: float in [-1.0, 1.0]:
						Mk.cyl(k, rr, 0.012, rc + Vector3(fx * 0.066, 0, 0), fl_m, Vector3(0, 0, 90), -1.0, 22)
					Mk.cyl(k, rr - 0.022, 0.12, rc, cab_m, Vector3(0, 0, 90), -1.0, 22)
					for g in 5:
						Mk.cyl(k, rr - 0.021, 0.003, rc + Vector3(-0.048 + g * 0.024, 0, 0), Mk.mat(Color(0, 0, 0, 1).lerp(cab_m.albedo_color, 0.6), 0.7), Vector3(0, 0, 90), -1.0, 22)
					Mk.cyl(k, 0.018, 0.16, rc, chrome, Vector3(0, 0, 90), -1.0, 10)
					Mk.tube(k, [rc + Vector3(0.03, rr - 0.025, 0.0), rc + Vector3(0.04, rr - 0.01, -rr * 0.7), rc + Vector3(0.045, -rr * 0.2, -rr - 0.015), rc + Vector3(0.05, -rr + 0.02, -rr - 0.02)], 0.006, cab_m)
					Mk.cyl(k, 0.011, 0.05, rc + Vector3(0.05, -rr + 0.0, -rr - 0.02), Mk.mat(Color("#2a2b2e"), 0.5), Vector3.ZERO, -1.0, 10)
				_:
					Mk.box(k, Vector3(bw, bh, d - 0.08), bc, Mk.mat(Color("#b98e5e"), 0.85))
					Mk.box(k, Vector3(bw + 0.002, 0.04, d - 0.078), bc + Vector3(0, bh / 2.0 - 0.05, 0), Mk.mat(Color("#cdb48a"), 0.7))
			x += bw + 0.04
	_blk(Vector3(l, h, d), at + Vector3(0, h / 2.0, 0), rad_to_deg(yaw))


## 1.24.4: 방송 장비 선반 (앞이 -z). 기둥 넷 · 철망 선반 넷 위에 칸마다 정해 둔 장비:
## 맨 아래 앰프 상자와 감아 둔 마이크 선 · 테이프 상자, 둘째 칸 무선 마이크 수신기 · 마이크 가방 · DI 상자 넷,
## 셋째 칸 조명 둘 · 조명 신호선 감개 · 무전기 충전대, 맨 위 조명 색지 상자와 라벨 띠
func _gear_shelf(p: Node3D, at: Vector3, yaw: float) -> void:
	var l := 1.2
	var d := 0.45
	var h := 1.8
	var k := _put(p, at, yaw)
	var steel := Mk.mat(Color("#c9ccd0"), 0.35, 0.8)
	var case_m := Mk.mat(Color("#1d1e21"), 0.6)
	var rub := Mk.mat(Color("#141416"), 0.85)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.013, h, Vector3(sx * (l / 2.0 - 0.015), h / 2.0, sz * (d / 2.0 - 0.015)), chrome, Vector3.ZERO, -1.0, 10)
			Mk.cyl(k, 0.02, 0.025, Vector3(sx * (l / 2.0 - 0.015), 0.0125, sz * (d / 2.0 - 0.015)), rub, Vector3.ZERO, -1.0, 10)
	var gap := (h - 0.2) / 3.0
	for lv in 4:
		var sy := 0.12 + lv * gap
		Mk.box(k, Vector3(l - 0.03, 0.006, d - 0.03), Vector3(0, sy, 0), steel)
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(l - 0.03, 0.025, 0.006), Vector3(0, sy + 0.01, sz * (d / 2.0 - 0.015)), chrome)
		for sx: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.006, 0.025, d - 0.03), Vector3(sx * (l / 2.0 - 0.015), sy + 0.01, 0), chrome)
		# 칸 앞의 라벨 띠
		if lv < 3:
			Mk.box(k, Vector3(0.22, 0.03, 0.002), Vector3(-0.4, sy + 0.012, -d / 2.0 + 0.012), Mk.mat(Color("#f4f2ea"), 0.6))
			_txt(k, ["음향 · 앰프", "무선 · DI", "조명 · 무전"][lv], Vector3(-0.4, sy + 0.012, -d / 2.0 + 0.0105), 0.2, 0.02, ink, null, false, 180.0)
	# --- 맨 아래: 앰프 상자 (모서리 쇠 · 나비 잠금 · 손잡이 · 이름표)
	var s0 := 0.123
	var ac := Vector3(-0.27, s0 + 0.19, 0.0)
	Mk.box(k, Vector3(0.5, 0.38, 0.36), ac, case_m)
	for ex: float in [-1.0, 1.0]:
		for ey: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.04, 0.04, 0.364), ac + Vector3(ex * 0.232, ey * 0.172, 0), alu)
	Mk.box(k, Vector3(0.504, 0.012, 0.364), ac + Vector3(0, 0.06, 0), alu)
	for ex: float in [-0.16, 0.16]:
		Mk.box(k, Vector3(0.05, 0.035, 0.008), ac + Vector3(ex, 0.06, -0.184), chrome)
	Mk.box(k, Vector3(0.12, 0.022, 0.03), ac + Vector3(0, -0.05, -0.192), black)
	Mk.box(k, Vector3(0.14, 0.05, 0.002), ac + Vector3(0, 0.12, -0.181), Mk.mat(Color("#f4f2ea"), 0.6))
	_txt(k, "앰프 2", ac + Vector3(0, 0.12, -0.1825), 0.12, 0.03, ink, null, false, 180.0)
	# 감아 둔 마이크 선 둘 (검정 · 파랑), 끝의 단자
	for i in 2:
		var cc := Vector3(0.12 + i * 0.2, s0 + 0.03, -0.02)
		var cm := Mk.mat(Color("#1b1c1f") if i == 0 else Color("#2b4f8a"), 0.6)
		for r in 4:
			var ring: Array = []
			for a in 18:
				var t := TAU * a / 18.0
				ring.append(cc + Vector3(cos(t) * (0.075 + r * 0.004), 0.008 + r * 0.011, sin(t) * (0.075 + r * 0.004)))
			Mk.tube(k, ring, 0.006, cm, true)
		Mk.box(k, Vector3(0.012, 0.012, 0.09), cc + Vector3(0.082, 0.05, -0.03), cm, Vector3(0, 0, 0))
		Mk.cyl(k, 0.011, 0.05, cc + Vector3(0.082, 0.05, -0.095), Mk.mat(Color("#8a8d91"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 10)
	# 테이프 상자: 검은 테이프 · 형광 테이프 · 흰 테이프
	var tb := Vector3(0.43, s0, 0.11)
	Mk.box(k, Vector3(0.24, 0.1, 0.18), tb + Vector3(0, 0.05, 0), Mk.mat(Color("#b98e5e"), 0.85))
	for i in 3:
		Mk.cyl(k, 0.045, 0.048, tb + Vector3(-0.07 + i * 0.07, 0.124, 0), Mk.mat([Color("#18191b"), Color("#d6ef3a"), Color("#eeeeea")][i], 0.6), Vector3(90, 0, 0), -1.0, 18)
		Mk.cyl(k, 0.026, 0.05, tb + Vector3(-0.07 + i * 0.07, 0.124, 0), Mk.mat(Color("#c9b48c"), 0.8), Vector3(90, 0, 0), -1.0, 14)
	# --- 둘째 칸: 무선 마이크 수신기 (앞판 · 화면 둘 · 불 · 안테나 둘), 마이크 가방, DI 상자 넷
	var s1 := 0.12 + gap + 0.003
	var rc := Vector3(-0.3, s1 + 0.045, -0.02)
	Mk.box(k, Vector3(0.44, 0.088, 0.3), rc, Mk.mat(Color("#2a2c30"), 0.45, 0.4))
	Mk.box(k, Vector3(0.44, 0.088, 0.006), rc + Vector3(0, 0, -0.153), Mk.mat(Color("#3a3d42"), 0.4, 0.5))
	for i in 2:
		var px := rc + Vector3(-0.12 + i * 0.22, 0.008, -0.157)
		Mk.box(k, Vector3(0.09, 0.034, 0.002), px, Mk.glow(Color("#59b8ff"), 0.7))
		_txt(k, "CH %d" % (i + 1), px + Vector3(0, 0.0, -0.0015), 0.08, 0.016, Color("#e9f4ff"), null, false, 180.0)
		# 받는 세기 막대 다섯 칸 (셋은 초록, 넷째 노랑, 다섯째는 꺼짐)
		for j in 5:
			var on := j < 4
			Mk.box(k, Vector3(0.006, 0.006 + j * 0.003, 0.002), px + Vector3(-0.058 - j * 0.009, -0.01 + j * 0.0015, 0), Mk.glow(Color("#3ddc84") if j < 3 else Color("#ffb020"), 1.2) if on else Mk.mat(Color("#3a3d42"), 0.5))
	for ax: float in [-0.2, 0.2]:
		Mk.cyl(k, 0.006, 0.2, rc + Vector3(ax, 0.14, 0.1), black, Vector3(-12, 0, ax * 40.0), -1.0, 8)
		Mk.cyl(k, 0.012, 0.03, rc + Vector3(ax, 0.055, 0.1), black, Vector3.ZERO, -1.0, 10)
	Mk.sph(k, 0.004, rc + Vector3(0.19, -0.02, -0.157), Mk.glow(Color("#3ddc84"), 2.0), Vector3.ONE, 6)
	# 마이크 가방 (은색 상자 위 손잡이, 앞 잠금)
	var mc := Vector3(-0.3, s1 + 0.088 + 0.07, 0.0)
	Mk.soft(k, Vector3(0.4, 0.13, 0.26), mc, Mk.mat(Color("#b9bdc2"), 0.35, 0.6), 0.012)
	Mk.box(k, Vector3(0.404, 0.008, 0.264), mc + Vector3(0, 0.02, 0), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.tube(k, [mc + Vector3(-0.06, 0.066, 0), mc + Vector3(-0.05, 0.09, 0), mc + Vector3(0.05, 0.09, 0), mc + Vector3(0.06, 0.066, 0)], 0.009, black)
	for ex: float in [-0.12, 0.12]:
		Mk.box(k, Vector3(0.04, 0.03, 0.01), mc + Vector3(ex, 0.02, -0.133), chrome)
	Mk.box(k, Vector3(0.12, 0.035, 0.002), mc + Vector3(0, -0.03, -0.131), Mk.mat(Color("#f4f2ea"), 0.6))
	_txt(k, "무선 마이크 4", mc + Vector3(0, -0.03, -0.1325), 0.11, 0.022, ink, null, false, 180.0)
	# DI 상자 넷 (파란 쇠 상자, 앞의 단자와 스위치)
	for i in 4:
		var dc := Vector3(0.1 + (i % 2) * 0.13, s1 + 0.03 + floori(i / 2.0) * 0.06, -0.08 + (i % 2) * 0.0)
		Mk.soft(k, Vector3(0.11, 0.058, 0.15), dc, Mk.mat(Color("#2f5d9a"), 0.4, 0.5), 0.008)
		Mk.cyl(k, 0.011, 0.012, dc + Vector3(-0.025, 0.0, -0.078), Mk.mat(Color("#8a8d91"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 12)
		Mk.box(k, Vector3(0.012, 0.018, 0.012), dc + Vector3(0.025, 0.0, -0.078), black)
		_txt(k, "DI", dc + Vector3(0, 0.0295, 0.02), 0.04, 0.02, Color("#e9eef4"), null, false, 0.0).rotation_degrees.x = -90.0
	# 엉킨 줄을 묶은 찍찍이 묶음 (작은 상자)
	Mk.box(k, Vector3(0.16, 0.08, 0.14), Vector3(0.42, s1 + 0.04, 0.1), Mk.mat(Color("#3a3d42"), 0.7))
	for i in 5:
		Mk.box(k, Vector3(0.012, 0.03, 0.12), Vector3(0.36 + i * 0.03, s1 + 0.095, 0.1), Mk.mat([Color("#c8323d"), Color("#2f9e55"), Color("#2b5a9a"), Color("#e2a531"), Color("#18191b")][i], 0.7))
	# --- 셋째 칸: 조명 둘 (몸통 · 앞 렌즈 · 받침 고리 · 손잡이), 조명 신호선 감개, 무전기 충전대
	var s2 := 0.12 + gap * 2.0 + 0.003
	for i in 2:
		var lc := Vector3(-0.42 + i * 0.22, s2 + 0.1, -0.02)
		var lk := Node3D.new()
		lk.position = lc
		lk.rotation_degrees.x = -12.0
		k.add_child(lk)
		Mk.cyl(lk, 0.085, 0.16, Vector3.ZERO, Mk.mat(Color("#1b1c1f"), 0.5, 0.3), Vector3(90, 0, 0), -1.0, 22)
		Mk.cyl(lk, 0.07, 0.006, Vector3(0, 0, -0.083), Mk.mat(Color("#cdd6dc"), 0.1, 0.2), Vector3(90, 0, 0), -1.0, 22)
		for g in 3:
			Mk.cyl(lk, 0.076, 0.004, Vector3(0, 0, 0.02 + g * 0.022), Mk.mat(Color("#2c2e32"), 0.5), Vector3(90, 0, 0), -1.0, 22)
		Mk.tube(lk, [Vector3(-0.095, 0, 0), Vector3(-0.1, -0.08, 0), Vector3(0.1, -0.08, 0), Vector3(0.095, 0, 0)], 0.008, Mk.mat(Color("#2a2c30"), 0.5, 0.4))
		Mk.box(lk, Vector3(0.12, 0.01, 0.06), Vector3(0, -0.095, 0), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	# 조명 신호선 감개 (축이 옆으로 누운 릴)
	var rr := 0.11
	var re := Vector3(0.12, s2 + rr + 0.002, 0.02)
	for fx: float in [-1.0, 1.0]:
		Mk.cyl(k, rr, 0.012, re + Vector3(fx * 0.066, 0, 0), Mk.mat(Color("#b8323a"), 0.5), Vector3(0, 0, 90), -1.0, 22)
	Mk.cyl(k, rr - 0.022, 0.12, re, Mk.mat(Color("#7a3f9a"), 0.65), Vector3(0, 0, 90), -1.0, 22)
	Mk.cyl(k, 0.018, 0.16, re, chrome, Vector3(0, 0, 90), -1.0, 10)
	Mk.box(k, Vector3(0.1, 0.03, 0.002), re + Vector3(0, -0.06, -0.075), Mk.mat(Color("#f4f2ea"), 0.6))
	# 무전기 충전대: 칸 넷에 무전기 셋, 불
	var cg := Vector3(0.39, s2, -0.03)
	Mk.box(k, Vector3(0.26, 0.05, 0.12), cg + Vector3(0, 0.025, 0), Mk.mat(Color("#25272b"), 0.45, 0.2))
	for i in 4:
		var wx := cg + Vector3(-0.09 + i * 0.06, 0.05, 0.0)
		Mk.sph(k, 0.005, wx + Vector3(0, -0.012, -0.061), Mk.glow(Color("#3ddc84") if i != 3 else Color("#ff4a3a"), 2.0), Vector3.ONE, 6)
		if i == 3:
			continue
		Mk.soft(k, Vector3(0.05, 0.15, 0.035), wx + Vector3(0, 0.075, 0), Mk.mat(Color("#1a1b1e"), 0.5), 0.008)
		Mk.box(k, Vector3(0.036, 0.032, 0.002), wx + Vector3(0, 0.11, -0.0185), Mk.glow(Color("#79efdd"), 0.4))
		Mk.cyl(k, 0.006, 0.09, wx + Vector3(0.012, 0.195, 0.005), black, Vector3.ZERO, -1.0, 8)
	# 1.24.4: 여기 무전기도 들고 다닐 수 있다
	var kw := Mk.world_of(k)
	fl._usable("radio:aud_bs", Vector3(0.28, 0.3, 0.2), kw * (cg + Vector3(0, 0.12, 0)), rad_to_deg(kw.basis.get_euler().y))
	# --- 맨 위: 조명 색지 상자 (반투명 통에 색지 여러 장), 종이 상자 하나
	var s3 := 0.12 + gap * 3.0 + 0.003
	var gb := Vector3(-0.2, s3, 0.0)
	Mk.box(k, Vector3(0.46, 0.2, 0.32), gb + Vector3(0, 0.1, 0), Mk.glass(Color(0.85, 0.88, 0.92, 0.35)))
	for i in 8:
		Mk.box(k, Vector3(0.003, 0.17, 0.28), gb + Vector3(-0.18 + i * 0.05, 0.095, 0), Mk.mat([Color("#d9304a"), Color("#f0a21c"), Color("#2b6fd6"), Color("#38b26a"), Color("#a64fd1"), Color("#f2e14a"), Color("#e86c9c"), Color("#58c7e8")][i], 0.5))
	Mk.box(k, Vector3(0.14, 0.04, 0.002), gb + Vector3(0, 0.16, -0.161), Mk.mat(Color("#f4f2ea"), 0.6))
	_txt(k, "조명 색지", gb + Vector3(0, 0.16, -0.1625), 0.12, 0.024, ink, null, false, 180.0)
	var cb := Vector3(0.33, s3, 0.0)
	Mk.box(k, Vector3(0.36, 0.24, 0.32), cb + Vector3(0, 0.12, 0), Mk.mat(Color("#b98e5e"), 0.85))
	Mk.box(k, Vector3(0.362, 0.04, 0.322), cb + Vector3(0, 0.2, 0), Mk.mat(Color("#cdb48a"), 0.7))
	_txt(k, "예비 건전지", cb + Vector3(0, 0.1, -0.1615), 0.16, 0.03, ink, Mk.font_hand, false, 180.0)
	_blk(Vector3(l, h, d), at + Vector3(0, h / 2.0, 0), rad_to_deg(yaw))


## 벽에 기대 둔 접이 의자 몇 개
func _folded_chairs(p: Node3D, at: Vector3, n: Vector3, count: int) -> void:
	var k := _on(p, at, n)
	for i in count:
		var c := Node3D.new()
		c.position = Vector3(0, 0, 0.06 + i * 0.045)
		c.rotation_degrees.x = 8.0
		k.add_child(c)
		for sx: float in [-0.2, 0.2]:
			Mk.box(c, Vector3(0.022, 0.86, 0.018), Vector3(sx, 0.43, 0), Mk.mat(Color("#3a3d42"), 0.4, 0.4))
		Mk.box(c, Vector3(0.38, 0.3, 0.012), Vector3(0, 0.66, 0.01), Mk.mat(Color("#55595f"), 0.5))
		Mk.box(c, Vector3(0.38, 0.36, 0.012), Vector3(0, 0.25, 0.01), Mk.mat(Color("#55595f"), 0.5))
	_blk(Vector3(absf(n.z), 0, absf(n.x)) * 0.46 + n.abs() * (0.12 + count * 0.045) + Vector3(0, 0.9, 0), at + n * (0.06 + count * 0.0225) + Vector3(0, 0.45, 0))


## 무대 바닥 모니터 스피커 (쐐기)
## 서 있는 등 (천 갓이 은은히 빛난다)
func _floor_lamp(p: Node3D, at: Vector3) -> void:
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color("#efe3cc")
	shade.emission_enabled = true
	shade.emission = Color("#ffd9a0")
	shade.emission_energy_multiplier = 0.35
	shade.roughness = 0.9
	Mk.cyl(p, 0.16, 0.02, at + Vector3(0, 0.01, 0), black, Vector3.ZERO, 0.17, 24)
	Mk.cyl(p, 0.012, 1.4, at + Vector3(0, 0.72, 0), black, Vector3.ZERO, -1.0, 10)
	Mk.cyl(p, 0.14, 0.26, at + Vector3(0, 1.52, 0), shade, Vector3.ZERO, 0.19, 24)
	_blk(Vector3(0.34, 1.65, 0.34), at + Vector3(0, 0.82, 0))


## 낮은 장 (위에 전기 주전자 · 종이컵 · 과자 바구니). 앞이 -z
func _pantry(p: Node3D, at: Vector3, yaw: float, w: float) -> void:
	var k := _put(p, at, yaw)
	var d := 0.45
	Mk.box(k, Vector3(w, 0.8, d), Vector3(0, 0.44, 0), lacquer)
	Mk.box(k, Vector3(w - 0.04, 0.04, d - 0.04), Vector3(0, 0.02, 0.01), black)
	Mk.soft(k, Vector3(w + 0.02, 0.03, d + 0.02), Vector3(0, 0.855, 0), oak, 0.006)
	Mk.box(k, Vector3(0.004, 0.74, 0.004), Vector3(0, 0.44, -d / 2.0 - 0.001), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.012, 0.12, 0.02), Vector3(sx * 0.05, 0.62, -d / 2.0 - 0.01), ss)
	var t := 0.87
	var kx := -w / 2.0 + 0.16
	Mk.part(k, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.08, 0.06), Vector2(0.07, 0.18), Vector2(0.05, 0.2), Vector2(0.0, 0.2)], 20), Vector3(kx, t + 0.015, 0.02), Mk.mat(Color("#e9e8e3"), 0.3))
	Mk.cyl(k, 0.09, 0.015, Vector3(kx, t + 0.0075, 0.02), black, Vector3.ZERO, -1.0, 20)
	Mk.box(k, Vector3(0.03, 0.16, 0.05), Vector3(kx, t + 0.12, 0.1), Mk.mat(Color("#2a2b2e"), 0.4))
	Mk.cyl(k, 0.012, 0.05, Vector3(kx, t + 0.17, -0.07), Mk.mat(Color("#e9e8e3"), 0.3), Vector3(-40, 0, 0), -1.0, 10)
	for i in 6:
		Mk.cyl(k, 0.036, 0.022, Vector3(0.0, t + 0.011 + i * 0.016, 0.06), Mk.mat(Color("#fbfaf6"), 0.8), Vector3.ZERO, 0.028, 16)
	Mk.box(k, Vector3(0.28, 0.1, 0.2), Vector3(w / 2.0 - 0.2, t + 0.05, 0.03), Mk.mat(Color("#b08a5a"), 0.85))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(at.z) * 100.0)
	var pk := [Color("#e8b83a"), Color("#c8323d"), Color("#2f6a9a")]
	for i in 6:
		Mk.soft(k, Vector3(0.08, 0.04, 0.12), Vector3(w / 2.0 - 0.28 + (i % 3) * 0.08, t + 0.11, int(i / 3.0) * 0.08), Mk.mat(pk[rng.randi_range(0, 2)], 0.5), 0.015, Vector3(0, rng.randf_range(-20, 20), rng.randf_range(-15, 15)))
	_blk(Vector3(w + 0.02, 0.87, d + 0.02), at + Vector3(0, 0.435, 0), rad_to_deg(yaw))


## 낮은 방송 장비 장 (모니터 아래): 신호 바꾸는 상자, 작은 스피커, 휴대폰 충전대, 케이블. 앞이 -z
func _media(p: Node3D, at: Vector3, yaw: float, w: float) -> void:
	var k := _put(p, at, yaw)
	var d := 0.42
	Mk.box(k, Vector3(w, 0.46, d), Vector3(0, 0.27, 0), walnut)
	Mk.box(k, Vector3(w - 0.04, 0.04, d - 0.04), Vector3(0, 0.02, 0.01), black)
	for i in 2:
		var dx := -w / 4.0 + i * w / 2.0
		Mk.box(k, Vector3(w / 2.0 - 0.01, 0.4, 0.004), Vector3(dx, 0.28, -d / 2.0 - 0.002), oak)
		Mk.box(k, Vector3(0.12, 0.012, 0.02), Vector3(dx, 0.44, -d / 2.0 - 0.012), ss)
	var t := 0.5
	# 신호 바꾸는 상자 (앞에 초록 불)
	Mk.box(k, Vector3(0.2, 0.045, 0.16), Vector3(w / 2.0 - 0.2, t + 0.0225, 0.0), Mk.mat(Color("#2a2c30"), 0.4, 0.5))
	for i in 3:
		Mk.sph(k, 0.0035, Vector3(w / 2.0 - 0.14 - i * 0.02, t + 0.03, -0.081), Mk.glow(Color("#43d17a") if i < 2 else Color("#ffb257"), 1.4), Vector3.ONE, 6)
	_txt(k, "SDI → HDMI", Vector3(w / 2.0 - 0.24, t + 0.025, -0.0815), 0.07, 0.012, Color("#c9ccd0"), null, false, 180.0)
	# 작은 스피커 (무대 소리)
	var spk := Vector3(-w / 2.0 + 0.16, t, 0.02)
	Mk.soft(k, Vector3(0.17, 0.26, 0.2), spk + Vector3(0, 0.13, 0), Mk.mat(Color("#1d1e21"), 0.6), 0.015)
	Mk.cyl(k, 0.06, 0.01, spk + Vector3(0, 0.1, -0.1), Mk.mat(Color("#2f3135"), 0.8), Vector3(90, 0, 0), -1.0, 20)
	Mk.cyl(k, 0.022, 0.01, spk + Vector3(0, 0.21, -0.1), Mk.mat(Color("#2f3135"), 0.5), Vector3(90, 0, 0), -1.0, 14)
	# 휴대폰 충전대와 휴대폰 둘
	var ch := Vector3(0.0, t, -0.02)
	Mk.soft(k, Vector3(0.1, 0.11, 0.06), ch + Vector3(0, 0.055, 0), white, 0.012)
	for i in 4:
		Mk.box(k, Vector3(0.012, 0.005, 0.002), ch + Vector3(0, 0.03 + i * 0.018, -0.031), black)
	for i in 2:
		var ph := ch + Vector3(-0.1 + i * 0.2, 0.004, -0.06 + i * 0.03)
		Mk.soft(k, Vector3(0.075, 0.008, 0.155), ph, Mk.mat(Color("#141518"), 0.2), 0.008, Vector3(0, 12.0 - i * 30.0, 0))
		Mk.tube(k, [ch + Vector3(-0.045 + i * 0.09, 0.03, 0.0), ph + Vector3(0.0, 0.004, 0.07)], 0.0025, white)
	# 벽으로 가는 케이블 덮개: 1.24.4 이름 띠를 가리지 않게 옆으로 비켜서 화면 뒤에서 끝난다
	Mk.box(k, Vector3(0.045, 0.92, 0.016), Vector3(0.3, t + 0.46, d / 2.0 - 0.008), white)
	_blk(Vector3(w, 0.5, d), at + Vector3(0, 0.25, 0), rad_to_deg(yaw))


## 무대 부르는 스피커와 대기 · 입장 등 (공연 중이면 '대기'가 켜진다)
func _cue_box(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.soft(k, Vector3(0.22, 0.3, 0.08), Vector3(0, 0, 0.04), Mk.mat(Color("#2a2c30"), 0.45), 0.01)
	for i in 5:
		Mk.box(k, Vector3(0.14, 0.006, 0.002), Vector3(0, 0.08 - i * 0.02, 0.081), black)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color("#3a3d42")
	a._air_m.append(lm)
	Mk.cyl(k, 0.025, 0.02, Vector3(-0.05, -0.08, 0.085), lm, Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(k, 0.025, 0.02, Vector3(0.05, -0.08, 0.085), Mk.mat(Color("#2d4a36"), 0.4), Vector3(90, 0, 0), -1.0, 16)
	_txt(k, "대기", Vector3(-0.05, -0.125, 0.081), 0.06, 0.02, Color("#e9eef2"), null, false)
	_txt(k, "입장", Vector3(0.05, -0.125, 0.081), 0.06, 0.02, Color("#e9eef2"), null, false)
	_txt(k, "무대 호출", Vector3(0, 0.12, 0.081), 0.14, 0.025, Color("#e9eef2"), null, false)


# --- 대강당 서쪽: 복도 · 공연자 화장실 · 분장실 -----------------------------------------------------------

func _west() -> void:
	var y := F
	var c := y + H
	var cr := _node()
	var wc := _node()
	var mk := _node()
	# 벽: 북 · 남 끝, 바깥 서쪽, 복도와 방 사이(문 둘), 화장실과 분장실 사이, 문화회관 옆 벽의 복도 쪽 칠
	_bx(cr, -17.62, -10.3, y - 0.1, c + 0.1, -12.42, -12.3, paint, true)
	_bx(cr, -17.62, -10.3, y - 0.1, c + 0.1, -3.0, -2.88, paint, true)
	_bx(cr, -17.62, -17.5, y - 0.1, c + 0.1, -12.3, -3.0, paint, true)
	_wall(cr, "z", -12.12, -12.0, -12.3, -3.0, y - 0.1, c + 0.1, [[-9.95, -9.05, y, y + 2.1], [-5.95, -5.05, y, y + 2.1]], paint)
	_bx(cr, -17.5, -12.12, y - 0.1, c + 0.1, -8.66, -8.54, paint, true)
	_wall(cr, "z", -10.306, -10.3, -12.3, -3.0, y, c, [[-10.55, -9.45, y, y + 2.25]], paint, false)
	# 복도
	var cuts := [["e", -10.55, -9.45, y + 2.25], ["w", -9.95, -9.05, y + 2.1], ["w", -8.75, -8.45], ["w", -5.95, -5.05, y + 2.1]]
	_room(cr, -12.0, -10.3, -12.3, -3.0, y, vinyl, ceil_t, cuts)
	_rail(cr, -12.0, -10.3, -12.3, -3.0, y, cuts, "we")
	_pilaster(cr, Vector3(-12.0, y, -8.6), Vector3(1, 0, 0), 0.3, 0.12, c, paint)
	_door(cr, "bdoor:bw_stage", Vector3(-10.15, y, -10.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 1.1, 2.25, 0.3, -1.0, "fire")
	_door(cr, "bdoor:bw_wc", Vector3(-12.06, y, -9.5), Vector3(0, 0, 1), Vector3(-1, 0, 0), 0.9, 2.1, 0.12, 1.0, "wood", "공연자 화장실")
	_door(cr, "bdoor:bw_mk", Vector3(-12.06, y, -5.5), Vector3(0, 0, 1), Vector3(-1, 0, 0), 0.9, 2.1, 0.12, -1.0, "wood", "분장실")
	_stage_sign(cr, Vector3(-10.306, y + 2.55, -10.0), Vector3(-1, 0, 0))
	_notice(cr, Vector3(-10.306, y + 1.45, -8.55), Vector3(-1, 0, 0), "무대 출입 안내", "공연 중에는 조용히 다녀 주세요\n무대 감독의 신호를 받고 들어가요\n휴대폰은 무음으로 바꿔 주세요\n무대 소품은 손대지 말아 주세요", Color("#2f4f6f"))
	_plaque(cr, Vector3(-12.0, y + 1.5, -10.3), Vector3(1, 0, 0), "공연자 화장실")
	_plaque(cr, Vector3(-12.0, y + 1.5, -4.72), Vector3(1, 0, 0), "분장실")
	_plate(cr, Vector3(-10.306, y + 1.2, -9.2), Vector3(-1, 0, 0), "sw2")
	_plate(cr, Vector3(-12.0, y + 0.3, -11.6), Vector3(1, 0, 0), "out")
	_plate(cr, Vector3(-10.306, y + 0.3, -5.0), Vector3(-1, 0, 0), "out")
	_plate(cr, Vector3(-12.0, y + 0.3, -3.6), Vector3(1, 0, 0), "out")
	_ext_cab(cr, Vector3(-10.306, y, -6.6), Vector3(-1, 0, 0))
	_clipboard(cr, Vector3(-12.0, y + 1.4, -6.9), Vector3(1, 0, 0))
	_exit_door(cr, Vector3(-11.15, y, -3.0), Vector3(0, 0, -1))
	_guide(cr, Vector3(-12.0, y + 0.75, -4.2), Vector3(1, 0, 0), "←")
	_guide(cr, Vector3(-10.306, y + 0.75, -7.9), Vector3(-1, 0, 0), "→")
	for z: float in [-11.4, -7.65, -3.9]:
		_panel(cr, -11.15, z, c, led)
	for z: float in [-9.5, -5.8]:
		_sprk(cr, -11.15, z, c)
	_smoke(cr, -11.15, -10.6, c)
	_smoke(cr, -11.15, -4.8, c)
	_cctv(cr, -11.6, -3.45, c)
	_hatch(cr, -11.15, -8.6, c)
	Floors.vent_square(cr, Vector3(-11.15, c, -6.7), 0.4)
	_light(Vector3(-11.15, c - 0.35, -10.3), 4.2, 0.85, NEUTRAL, true)
	_light(Vector3(-11.15, c - 0.35, -5.4), 4.2, 0.8, NEUTRAL)
	# 공연자 화장실: 칸 셋(변기 · 휴지걸이 · 작은 휴지통), 청소 도구장, 세면대 둘과 거울, 종이 타월, 손 건조기, 휴지통, 배수구
	var wcuts := [["e", -9.95, -9.05, y + 2.1]]
	_room(wc, -17.5, -12.12, -12.3, -8.66, y, tile_f, ceil_w, wcuts, tile_w)
	_stalls(wc, "bw_st", -17.494, -14.65, -12.294, -10.75, y, 3, true)
	_cab(wc, Vector3(-14.0, y, -12.065), PI, 0.8, 0.45, 2.0, Mk.mat(Color("#d9dcdc"), 0.4, 0.2), "청소 도구")
	_vanity(wc, Vector3(-16.35, y, -8.666), 0.0, 2.0, 2)
	_mirror_flat(wc, Vector3(-16.35, y + 1.55, -8.666), Vector3(0, 0, -1), 1.9, 0.85)
	_towel(wc, Vector3(-15.0, y + 1.35, -8.666), Vector3(0, 0, -1))
	_bin(wc, Vector3(-15.0, y, -8.88))
	_dryer(wc, Vector3(-14.2, y, -8.666), Vector3(0, 0, -1))
	_drain(wc, -13.6, -10.2, y)
	for x: float in [-17.02, -16.07, -15.12]:
		_down(wc, x, -11.5, c, led)
	for x: float in [-16.4, -14.6, -13.1]:
		_down(wc, x, -9.5, c, led)
	Floors.vent_square(wc, Vector3(-13.3, c, -11.4), 0.36)
	_sprk(wc, -14.9, -10.2, c)
	_smoke(wc, -13.0, -9.3, c)
	_light(Vector3(-16.0, c - 0.4, -11.0), 3.8, 0.85, COOL, true)
	_light(Vector3(-14.0, c - 0.4, -9.6), 3.8, 0.85, COOL)
	# 분장실: 긴 분장대(전구 거울 셋 · 서랍장 · 분장 의자 셋), 옷걸이, 가발 탁자, 스팀다리미, 소파, 시계
	var mcuts := [["e", -5.95, -5.05, y + 2.1]]
	_room(mk, -17.5, -12.12, -8.54, -3.0, y, wood_f, ceil_t, mcuts, paint_w)
	_makeup_counter(mk, -17.494, -7.9, -3.5, y)
	_rack(mk, Vector3(-14.55, y, -8.1), 0.0, 2.6, 11)
	_table(mk, Vector3(-16.75, y, -8.28), 0.85, 0.4, 0.74)
	_wig(mk, Vector3(-17.0, y + 0.74, -8.28), Color("#2a1d16"))
	_wig(mk, Vector3(-16.5, y + 0.74, -8.28), Color("#c9a24a"))
	_steamer(mk, Vector3(-12.75, y, -8.15))
	_sofa(mk, Vector3(-14.6, y, -3.446), 0.0, 2, Mk.fabric(Color("#7a6a5a")), Mk.fabric(Color("#c9a86a")))
	_clock(mk, Vector3(-14.6, y + 2.25, -3.006), Vector3(0, 0, -1))
	_plate(mk, Vector3(-12.126, y + 1.2, -4.8), Vector3(-1, 0, 0), "sw2")
	_plate(mk, Vector3(-12.126, y + 0.3, -7.8), Vector3(-1, 0, 0), "out")
	_plate(mk, Vector3(-13.4, y + 0.3, -3.006), Vector3(0, 0, -1), "out")
	for z: float in [-7.1, -4.6]:
		_panel(mk, -14.6, z, c, led)
	_sprk(mk, -15.8, -5.9, c)
	_sprk(mk, -13.4, -5.9, c)
	_smoke(mk, -14.6, -5.85, c)
	_diffuser(mk, -13.3, -4.0, c)
	_light(Vector3(-14.6, c - 0.35, -5.8), 4.6, 0.95, NEUTRAL, true)
	_light(Vector3(-16.5, y + 1.9, -5.7), 3.0, 0.5, WARM)
	Mk.merge(cr)
	Mk.merge(wc)
	Mk.merge(mk)


# --- 대강당 동쪽: 복도 · 공연 준비실 · 탈의실 -------------------------------------------------------------

func _east() -> void:
	var y := F
	var c := y + H
	var cr := _node()
	var gr := _node()
	var lk := _node()
	_bx(cr, 10.3, 17.62, y - 0.1, c + 0.1, -12.42, -12.3, paint, true)
	_bx(cr, 10.3, 17.5, y - 0.1, c + 0.1, -3.0, -2.88, paint, true)
	_bx(cr, 17.5, 17.62, FS - 0.1, c + 0.1, -12.3, -1.7, paint, true)
	_wall(cr, "z", 12.0, 12.12, -12.3, -3.0, y - 0.1, c + 0.1, [[-9.0, -8.1, y, y + 2.1], [-5.95, -5.05, y, y + 2.1]], paint)
	_bx(cr, 12.12, 17.5, y - 0.1, c + 0.1, -7.46, -7.34, paint, true)
	_wall(cr, "z", 10.3, 10.306, -12.3, -3.0, y, c, [[-10.55, -9.45, y, y + 2.25]], paint, false)
	# 복도
	var cuts := [["w", -10.55, -9.45, y + 2.25], ["e", -9.0, -8.1, y + 2.1], ["e", -7.55, -7.25], ["e", -5.95, -5.05, y + 2.1]]
	_room(cr, 10.3, 12.0, -12.3, -3.0, y, vinyl, ceil_t, cuts)
	_rail(cr, 10.3, 12.0, -12.3, -3.0, y, cuts, "we")
	_pilaster(cr, Vector3(12.0, y, -7.4), Vector3(-1, 0, 0), 0.3, 0.12, c, paint)
	_door(cr, "bdoor:be_stage", Vector3(10.15, y, -10.0), Vector3(0, 0, 1), Vector3(-1, 0, 0), 1.1, 2.25, 0.3, -1.0, "fire")
	_door(cr, "bdoor:be_gr", Vector3(12.06, y, -8.55), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.9, 2.1, 0.12, -1.0, "wood", "공연 준비실")
	_door(cr, "bdoor:be_lk", Vector3(12.06, y, -5.5), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.9, 2.1, 0.12, -1.0, "wood", "탈의실")
	_stage_sign(cr, Vector3(10.306, y + 2.55, -10.0), Vector3(1, 0, 0))
	_notice(cr, Vector3(10.306, y + 1.45, -8.55), Vector3(1, 0, 0), "무대 출입 안내", "공연 중에는 조용히 다녀 주세요\n무대 감독의 신호를 받고 들어가요\n휴대폰은 무음으로 바꿔 주세요\n무대 소품은 손대지 말아 주세요", Color("#2f4f6f"))
	_plaque(cr, Vector3(12.0, y + 1.5, -9.4), Vector3(-1, 0, 0), "공연 준비실")
	_plaque(cr, Vector3(12.0, y + 1.5, -4.72), Vector3(-1, 0, 0), "탈의실")
	_monitor(cr, Vector3(12.0, y + 1.75, -11.1), Vector3(-1, 0, 0), 0.6, 0.34, a._pgm_m, "무대 PGM")
	_plate(cr, Vector3(10.306, y + 1.2, -9.2), Vector3(1, 0, 0), "sw2")
	_plate(cr, Vector3(12.0, y + 0.3, -11.6), Vector3(-1, 0, 0), "out")
	_plate(cr, Vector3(10.306, y + 0.3, -5.0), Vector3(1, 0, 0), "out")
	_ext_cab(cr, Vector3(10.306, y, -6.6), Vector3(1, 0, 0))
	_exit_door(cr, Vector3(11.15, y, -3.0), Vector3(0, 0, -1))
	_guide(cr, Vector3(12.0, y + 0.75, -4.2), Vector3(-1, 0, 0), "→")
	_guide(cr, Vector3(10.306, y + 0.75, -7.9), Vector3(1, 0, 0), "←")
	for z: float in [-11.4, -7.65, -3.9]:
		_panel(cr, 11.15, z, c, led)
	for z: float in [-9.5, -5.8]:
		_sprk(cr, 11.15, z, c)
	_smoke(cr, 11.15, -10.6, c)
	_smoke(cr, 11.15, -4.8, c)
	_cctv(cr, 11.6, -3.45, c)
	_hatch(cr, 11.15, -7.0, c)
	Floors.vent_square(cr, Vector3(11.15, c, -6.2), 0.4)
	_light(Vector3(11.15, c - 0.35, -10.3), 4.2, 0.85, NEUTRAL, true)
	_light(Vector3(11.15, c - 0.35, -5.4), 4.2, 0.8, NEUTRAL)
	# 공연 준비실: 무대 모니터와 방송 장비 장, 무대 호출 스피커, 소파 · 낮은 탁자 · 흡음판, 정수기 · 냉장고 · 간식 장,
	# 둥근 탁자와 의자 둘, 화이트보드, 옷 고리, 서 있는 등, 화분
	var gcuts := [["w", -9.0, -8.1, y + 2.1]]
	_room(gr, 12.12, 17.5, -12.3, -7.46, y, carpet, ceil_t, gcuts)
	_band(gr, 12.12, 17.5, -12.3, -7.46, y + 0.094, c, 0.006, paint_w, gcuts, "nsw")
	_band(gr, 12.12, 17.5, -12.3, -7.46, y + 0.094, c, 0.006, accent, gcuts, "e")
	_monitor(gr, Vector3(14.9, y + 1.62, -12.294), Vector3(0, 0, 1), 1.22, 0.69, a._pgm_m, "PGM · 대강당 무대")
	_media(gr, Vector3(14.9, y, -12.08), PI, 1.5)
	_cue_box(gr, Vector3(16.6, y + 1.9, -12.294), Vector3(0, 0, 1))
	_sofa(gr, Vector3(17.054, y, -10.1), PI / 2.0, 3, Mk.fabric(Color("#4f5f6a")), Mk.fabric(Color("#d9b27a")))
	var felt := [Color("#7d8b84"), Color("#5f6f68"), Color("#8f9a8e")]
	for i in 3:
		_absorber(gr, Vector3(17.494, y + 1.85, -10.75 + i * 0.65), Vector3(-1, 0, 0), 0.6, 1.0, Mk.fabric(felt[i]))
	_coffee(gr, Vector3(15.6, y, -10.1), PI / 2.0, 1.1, 0.55)
	_floor_lamp(gr, Vector3(17.15, y, -11.65))
	_purifier(gr, Vector3(12.34, y, -11.92), -PI / 2.0, "aud1")
	_fridge(gr, Vector3(12.38, y, -11.25), -PI / 2.0, "bdoor:be_fridge")
	_pantry(gr, Vector3(12.35, y, -10.35), -PI / 2.0, 0.9)
	_round_table(gr, Vector3(14.75, y, -8.45), 0.42)
	_chair(gr, Vector3(14.1, y, -8.45), -PI / 2.0, Mk.fabric(Color("#a86a4a")), Vector3(13.5, y, -8.45))
	_chair(gr, Vector3(15.4, y, -8.45), PI / 2.0, Mk.fabric(Color("#a86a4a")), Vector3(16.0, y, -8.45))
	_whiteboard(gr, Vector3(16.2, y + 1.5, -7.466), Vector3(0, 0, -1), 1.2, 0.9, "오늘 순서", "6:30  출연자 모두 도착\n7:00  분장 · 옷 끝\n7:20  무대 뒤 대기\n7:30  공연 시작\n9:00  끝 인사")
	_hooks(gr, Vector3(12.9, y + 1.7, -7.466), Vector3(0, 0, -1), 0.9, ["coat", "", "tote"])
	var before := fl.get_child_count()
	fl._plant(O + Vector3(17.15, y, -7.85))
	_adopt(gr, before)
	_plate(gr, Vector3(12.126, y + 1.2, -7.85), Vector3(1, 0, 0), "sw2")
	_plate(gr, Vector3(15.8, y + 0.3, -12.294), Vector3(0, 0, 1), "out")
	_plate(gr, Vector3(17.494, y + 0.3, -11.4), Vector3(-1, 0, 0), "usb")
	_plate(gr, Vector3(12.126, y + 1.05, -10.8), Vector3(1, 0, 0), "out")
	for x: float in [13.6, 16.0]:
		_panel(gr, x, -9.9, c, led_w)
	_sprk(gr, 13.6, -11.3, c)
	_sprk(gr, 16.0, -8.5, c)
	_smoke(gr, 14.8, -9.9, c)
	_diffuser(gr, 13.4, -8.2, c)
	_light(Vector3(14.8, c - 0.4, -9.9), 4.8, 0.9, WARM, true)
	_light(Vector3(17.1, y + 1.45, -11.6), 2.6, 0.45, WARM)
	# 탈의실: 사물함 여덟, 긴 의자, 커튼 탈의 칸 둘, 옷걸이, 고리 줄, 전신 거울, 사진 안내
	var lcuts := [["w", -5.95, -5.05, y + 2.1]]
	_room(lk, 12.12, 17.5, -7.34, -3.0, y, vinyl_b, ceil_t, lcuts, paint_g)
	_lockers(lk, Vector3(17.269, y, -5.6), PI / 2.0, 8, ["사회", "합창 1", "합창 2", "기타", "피아노", "무용 1", "무용 2", ""], 1, 4)
	_bench(lk, Vector3(16.25, y, -5.6), PI / 2.0, 2.4)
	for dz: float in [-0.6, 0.6]:
		_sit_at(Vector3(16.25, y, -5.6 + dz), 0.46, PI / 2.0, Vector3(15.55, y, -5.6 + dz))
	_booths(lk, 12.126, 14.64, -4.15, -3.006, y, 2, true, false, [true, false], Mk.fabric(Color("#5b6f86")))
	_rack(lk, Vector3(12.47, y, -6.65), PI / 2.0, 1.0, 17)
	_hooks(lk, Vector3(15.6, y + 1.7, -7.334), Vector3(0, 0, 1), 1.6, ["bag", "", "bag", "tote"])
	Mk.box(lk, Vector3(0.6, 1.6, 0.02), Vector3(13.6, y + 1.05, -7.324), alu)
	var mr := Mirror.make(_dn, Vector2(0.54, 1.54), Vector3(13.6, y + 1.05, -7.313), 0.0)
	mr.depth = 5.0
	mr.reach = 4.0
	_notice(lk, Vector3(12.126, y + 1.5, -4.55), Vector3(1, 0, 0), "탈의실 안내", "여기서는 사진을 찍지 말아 주세요\n갈아입을 때는 커튼을 쳐 주세요\n사물함 열쇠는 무대 감독에게", Color("#7a3a4a"), 0.3, 0.32)
	_plate(lk, Vector3(12.126, y + 1.2, -4.8), Vector3(1, 0, 0), "sw")
	_plate(lk, Vector3(14.8, y + 0.3, -3.006), Vector3(0, 0, -1), "out")
	for x: float in [13.6, 16.0]:
		_panel(lk, x, -5.2, c, led)
	_sprk(lk, 14.8, -6.4, c)
	_sprk(lk, 14.8, -4.0, c)
	_smoke(lk, 16.2, -6.6, c)
	Floors.vent_square(lk, Vector3(13.4, c, -6.5), 0.36)
	_light(Vector3(14.8, c - 0.4, -5.2), 4.6, 0.95, NEUTRAL, true)
	Mk.merge(cr)
	Mk.merge(gr)
	Mk.merge(lk)


# --- 소강당 뒤: 복도 · 준비실 · 탈의실 · 공연자 화장실 -------------------------------------------------------

func _small() -> void:
	var y := FS
	var c := y + H
	var cr := _node()
	var gr := _node()
	var lk := _node()
	var wc := _node()
	_wall(cr, "x", -0.206, -0.2, 13.1, 26.9, y, c, [[14.2, 15.1, y, y + 2.1], [24.9, 25.8, y, y + 2.1]], paint, false)
	_wall(cr, "x", -1.82, -1.7, 13.1, 26.9, y - 0.1, c + 0.1, [[18.9, 19.8, y, y + 2.1], [23.1, 23.9, y, y + 2.1], [25.3, 26.1, y, y + 2.1]], paint)
	_bx(cr, 12.9, 13.1, y - 0.1, c + 0.1, -1.82, -0.2, paint, true)
	_bx(cr, 26.9, 27.1, y - 0.1, c + 0.1, -8.12, -0.2, paint, true)
	_bx(cr, 17.62, 27.1, y - 0.1, c + 0.1, -8.12, -8.0, paint, true)
	for x: float in [21.4, 24.2]:
		_bx(cr, x, x + 0.12, y - 0.1, c + 0.1, -8.0, -1.82, paint, true)
	# 복도 (서쪽 끝은 짐 칸)
	var cuts := [["s", 14.2, 15.1, y + 2.1], ["s", 24.9, 25.8, y + 2.1], ["n", 18.9, 19.8, y + 2.1], ["n", 23.1, 23.9, y + 2.1], ["n", 25.3, 26.1, y + 2.1],
		["n", 17.41, 17.71], ["n", 21.31, 21.61], ["n", 24.11, 24.41]]
	_room(cr, 13.1, 26.9, -1.7, -0.2, y, vinyl, ceil_t, cuts)
	_rail(cr, 13.1, 26.9, -1.7, -0.2, y, cuts, "ns")
	for x: float in [17.56, 21.46, 24.26]:
		_pilaster(cr, Vector3(x, y, -1.7), Vector3(0, 0, 1), 0.3, 0.12, c, paint)
	_door(cr, "bdoor:bs_w", Vector3(14.65, y, -0.1), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.9, 2.1, 0.2, -1.0, "fire")
	_door(cr, "bdoor:bs_e", Vector3(25.35, y, -0.1), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.9, 2.1, 0.2, 1.0, "fire")
	_door(cr, "bdoor:bs_gr", Vector3(19.35, y, -1.76), Vector3(1, 0, 0), Vector3(0, 0, -1), 0.9, 2.1, 0.12, -1.0, "wood", "준비실")
	_door(cr, "bdoor:bs_lk", Vector3(23.5, y, -1.76), Vector3(1, 0, 0), Vector3(0, 0, -1), 0.8, 2.1, 0.12, 1.0, "wood", "탈의실")
	_door(cr, "bdoor:bs_wc", Vector3(25.7, y, -1.76), Vector3(1, 0, 0), Vector3(0, 0, -1), 0.8, 2.1, 0.12, 1.0, "wood", "화장실")
	for x: float in [14.65, 25.35]:
		_stage_sign(cr, Vector3(x, y + 2.42, -0.206), Vector3(0, 0, -1))
	_plaque(cr, Vector3(20.2, y + 1.5, -1.7), Vector3(0, 0, 1), "준비실")
	_plaque(cr, Vector3(22.75, y + 1.5, -1.7), Vector3(0, 0, 1), "탈의실")
	_plaque(cr, Vector3(24.86, y + 1.5, -1.7), Vector3(0, 0, 1), "공연자 화장실")
	_notice(cr, Vector3(16.3, y + 1.45, -0.206), Vector3(0, 0, -1), "무대 출입 안내", "강연 중에는 조용히 다녀 주세요\n무대에 오를 때는 신호를 기다려요\n휴대폰은 무음으로 바꿔 주세요", Color("#2f4f6f"), 0.3, 0.36)
	# 1.24.4: 짐 칸: 방송 장비 선반, 그 옆 접이 의자, 선반과 떨어진 바닥 모니터 스피커
	_gear_shelf(cr, Vector3(15.95, y, -1.43), PI)
	_folded_chairs(cr, Vector3(17.0, y, -1.7), Vector3(0, 0, 1), 4)
	_wedge(cr, Vector3(14.75, y, -1.4), PI, false)
	_ext_cab(cr, Vector3(14.1, y, -1.7), Vector3(0, 0, 1))
	_exit_door(cr, Vector3(13.1, y, -0.95), Vector3(1, 0, 0))
	_guide(cr, Vector3(20.6, y + 0.75, -1.7), Vector3(0, 0, 1), "←")
	_plate(cr, Vector3(15.6, y + 1.2, -0.206), Vector3(0, 0, -1), "sw2")
	_plate(cr, Vector3(22.2, y + 0.3, -0.206), Vector3(0, 0, -1), "out")
	_plate(cr, Vector3(18.4, y + 0.3, -1.7), Vector3(0, 0, 1), "out")
	for x: float in [15.0, 19.5, 24.0]:
		_panel(cr, x, -0.95, c, led)
	for x: float in [17.2, 21.8, 26.0]:
		_sprk(cr, x, -0.95, c)
	_smoke(cr, 14.0, -0.95, c)
	_smoke(cr, 23.0, -0.95, c)
	# 1.25.1: 이 복도에는 상황실 카메라 "소강당 무대 뒤" (186.4, -0.95)가 있어서 장식 돔은 뺐다 (두 대가 붙어 보였다)
	_hatch(cr, 20.6, -0.95, c)
	Floors.vent_square(cr, Vector3(16.6, c, -0.95), 0.36)
	_light(Vector3(16.2, c - 0.35, -0.95), 4.4, 0.85, NEUTRAL, true)
	_light(Vector3(23.2, c - 0.35, -0.95), 4.4, 0.8, NEUTRAL)
	# 준비실: 소파 · 낮은 탁자 · 흡음판, 분장 한 칸(전구 거울 · 의자), 소강당 화면 모니터와 장비 장, 냉장고 · 간식 장, 옷 고리
	var gcuts := [["s", 18.9, 19.8, y + 2.1]]
	_room(gr, 17.62, 21.4, -8.0, -1.82, y, carpet, ceil_t, gcuts)
	_band(gr, 17.62, 21.4, -8.0, -1.82, y + 0.094, c, 0.006, paint_w, gcuts, "swe")
	_band(gr, 17.62, 21.4, -8.0, -1.82, y + 0.094, c, 0.006, accent, gcuts, "n")
	_sofa(gr, Vector3(19.3, y, -7.554), PI, 2, Mk.fabric(Color("#6a4f45")), Mk.fabric(Color("#d9c7a6")), 0.6)
	var felt := [Color("#8a6a5a"), Color("#6a5448")]
	for i in 2:
		_absorber(gr, Vector3(18.95 + i * 0.7, y + 1.75, -7.994), Vector3(0, 0, 1), 0.6, 0.9, Mk.fabric(felt[i]))
	_coffee(gr, Vector3(19.3, y, -6.05), 0.0, 1.0, 0.5)
	var sz0 := -4.6
	var sz1 := -3.4
	var zm := (sz0 + sz1) / 2.0
	_bx(gr, 17.626, 18.17, y + 0.75, y + 0.78, sz0, sz1, quartz)
	_pedestal(gr, 17.626, sz0, sz0 + 0.4, y, y + 0.75, 0.53)
	_pedestal(gr, 17.626, sz1 - 0.4, sz1, y, y + 0.75, 0.53)
	var st := _on(gr, Vector3(17.626, y, zm), Vector3(1, 0, 0))
	_bulb_mirror(st, Vector3(17.626, y, zm), Vector3(1, 0, 0), 0.8, 0.75, 1.42)
	_cosmetics(st, 0.78, 1)
	_mk_chair(gr, Vector3(18.6, y, zm), PI / 2.0, Vector3(19.3, y, zm))
	_monitor(gr, Vector3(21.394, y + 1.6, -5.0), Vector3(-1, 0, 0), 0.95, 0.54, a._slide_m, "소강당 화면")
	_media(gr, Vector3(21.18, y, -5.0), PI / 2.0, 1.0)
	_fridge(gr, Vector3(21.14, y, -7.45), PI / 2.0, "bdoor:bs_fridge")
	_pantry(gr, Vector3(21.17, y, -6.55), PI / 2.0, 0.8)
	_hooks(gr, Vector3(20.75, y + 1.7, -1.826), Vector3(0, 0, -1), 0.8, ["coat", "tote"])
	_plate(gr, Vector3(20.05, y + 1.2, -1.826), Vector3(0, 0, -1), "sw2")
	_plate(gr, Vector3(17.626, y + 0.92, -4.0), Vector3(1, 0, 0), "usb")
	_plate(gr, Vector3(18.3, y + 0.3, -7.994), Vector3(0, 0, 1), "out")
	for z: float in [-6.4, -3.4]:
		_panel(gr, 19.5, z, c, led_w)
	_sprk(gr, 19.5, -4.9, c)
	_smoke(gr, 20.6, -4.9, c)
	_diffuser(gr, 18.4, -2.6, c)
	_light(Vector3(19.5, c - 0.4, -5.0), 4.6, 0.9, WARM, true)
	_light(Vector3(18.1, y + 1.8, -4.0), 2.4, 0.4, WARM)
	# 탈의실: 사물함 여섯, 긴 의자, 커튼 탈의 칸, 옷걸이, 전신 거울, 사진 안내
	var lcuts := [["s", 23.1, 23.9, y + 2.1]]
	_room(lk, 21.52, 24.2, -8.0, -1.82, y, vinyl_b, ceil_t, lcuts, paint_g)
	_lockers(lk, Vector3(22.86, y, -7.769), PI, 6, ["강연 1", "강연 2", "사회", "연주", "", ""], 11, 2)
	_bench(lk, Vector3(22.86, y, -6.75), 0.0, 1.8)
	for dx: float in [-0.5, 0.5]:
		_sit_at(Vector3(22.86 + dx, y, -6.75), 0.46, PI, Vector3(22.86 + dx, y, -6.1))
	_booths(lk, 21.526, 22.76, -3.0, -1.826, y, 1, true, false, [true], Mk.fabric(Color("#6a4a5a")))
	_rack(lk, Vector3(21.84, y, -4.75), PI / 2.0, 1.3, 23)
	Mk.box(lk, Vector3(0.02, 1.6, 0.6), Vector3(24.184, y + 1.05, -4.6), alu)
	var mr2 := Mirror.make(_dn, Vector2(0.54, 1.54), Vector3(24.173, y + 1.05, -4.6), -90.0)
	mr2.depth = 4.0
	mr2.reach = 4.0
	_notice(lk, Vector3(24.194, y + 1.5, -2.6), Vector3(-1, 0, 0), "탈의실 안내", "여기서는 사진을 찍지 말아 주세요\n갈아입을 때는 커튼을 쳐 주세요", Color("#7a3a4a"), 0.28, 0.26)
	_plate(lk, Vector3(22.85, y + 1.2, -1.826), Vector3(0, 0, -1), "sw")
	for z: float in [-6.4, -3.6]:
		_panel(lk, 22.86, z, c, led)
	_sprk(lk, 22.86, -5.0, c)
	_smoke(lk, 23.6, -2.6, c)
	_light(Vector3(22.86, c - 0.4, -4.9), 4.4, 0.9, NEUTRAL, true)
	# 공연자 화장실: 칸 둘, 세면대와 거울, 종이 타월, 손 건조기, 휴지통, 배수구
	var wcuts := [["s", 25.3, 26.1, y + 2.1]]
	_room(wc, 24.32, 26.9, -8.0, -1.82, y, tile_f, ceil_w, wcuts, tile_w)
	_stalls(wc, "bs_st", 24.326, 26.894, -7.994, -6.45, y, 2, false)
	_vanity(wc, Vector3(26.894, y, -4.4), PI / 2.0, 0.9, 1)
	_mirror_flat(wc, Vector3(26.894, y + 1.55, -4.4), Vector3(-1, 0, 0), 0.8, 0.8)
	_towel(wc, Vector3(26.894, y + 1.35, -3.55), Vector3(-1, 0, 0))
	_bin(wc, Vector3(26.7, y, -3.55))
	_dryer(wc, Vector3(24.326, y, -4.4), Vector3(1, 0, 0))
	_drain(wc, 25.6, -5.4, y)
	for x: float in [24.97, 26.25]:
		_down(wc, x, -7.3, c, led)
	for z: float in [-4.4, -2.7]:
		_down(wc, 25.6, z, c, led)
	Floors.vent_square(wc, Vector3(25.0, c, -5.6), 0.36)
	_sprk(wc, 26.2, -5.4, c)
	_smoke(wc, 25.0, -3.3, c)
	_light(Vector3(25.6, c - 0.4, -6.2), 3.6, 0.85, COOL, true)
	_light(Vector3(25.6, c - 0.4, -3.4), 3.4, 0.8, COOL)
	Mk.merge(cr)
	Mk.merge(gr)
	Mk.merge(lk)
	Mk.merge(wc)


## 바닥 모니터 스피커 (앞이 -z, 기울어진 앞면이 위를 본다): 옆 모양을 밀어 만든 통, 앞 그릴, 손잡이, 뒤로 빠지는 선
func _wedge(p: Node3D, at: Vector3, yaw: float, cable := true) -> void:
	var k := _put(p, at, yaw)
	var side := PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.21, 0.09), Vector2(-0.06, 0.34), Vector2(-0.21, 0.34), Vector2(-0.21, 0.0)])
	Mk.part(k, Goods.extrude(side, 0.5), Vector3.ZERO, Mk.mat(Color("#1d1e21"), 0.7), Vector3(0, 90, 0))
	var t := Node3D.new()
	t.position = Vector3(0, 0.215, -0.075)
	t.rotation.x = -atan2(0.25, 0.27)
	k.add_child(t)
	Mk.box(t, Vector3(0.44, 0.008, 0.3), Vector3(0, 0.004, 0), Mk.mat(Color("#2c2d30"), 0.9, 0.3))
	for i in 6:
		Mk.box(t, Vector3(0.42, 0.003, 0.006), Vector3(0, 0.009, -0.12 + i * 0.048), Mk.mat(Color("#3a3b3e"), 0.6, 0.4))
	Mk.box(k, Vector3(0.16, 0.025, 0.04), Vector3(0, 0.352, 0.13), rubber)
	if cable:
		Mk.tube(k, [Vector3(0.12, 0.1, 0.212), Vector3(0.12, 0.05, 0.3), Vector3(0.1, 0.008, 0.45), Vector3(0.05, 0.008, 0.75)], 0.007, black)
	_blk(Vector3(0.5, 0.35, 0.42), at + Vector3(0, 0.175, 0), rad_to_deg(yaw))


## 강연대 (앞판이 객석 쪽 +z): 검은 받침, 위가 기운 호두나무 몸통, 테두리 두른 무늬목 앞판과 놋쇠 이름패,
## 읽는 판 (종이 받침턱, 원고), 구즈넥 마이크 (빨간 불), 구즈넥 독서등
func _lectern(p: Node3D, at: Vector3, deg: float) -> void:
	var k := Node3D.new()
	k.position = at
	k.rotation_degrees.y = deg
	p.add_child(k)
	var gm := Mk.mat(Color("#18191c"), 0.4, 0.3)
	Mk.box(k, Vector3(0.62, 0.05, 0.48), Vector3(0, 0.025, 0), black)
	var prof := PackedVector2Array([Vector2(0.21, 0.05), Vector2(-0.19, 0.05), Vector2(-0.19, 1.125), Vector2(0.21, 1.03)])
	Mk.part(k, Goods.extrude(prof, 0.56), Vector3.ZERO, walnut, Vector3(0, 90, 0))
	Mk.box(k, Vector3(0.44, 0.68, 0.01), Vector3(0, 0.56, 0.195), veneer)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.02, 0.72, 0.014), Vector3(sx * 0.23, 0.56, 0.196), walnut)
	for sy: float in [0.21, 0.91]:
		Mk.box(k, Vector3(0.48, 0.02, 0.014), Vector3(0, sy, 0.196), walnut)
	Mk.box(k, Vector3(0.3, 0.075, 0.006), Vector3(0, 0.74, 0.203), brass)
	_txt(k, "골목 문화회관", Vector3(0, 0.74, 0.2065), 0.27, 0.045, Color("#3a2a14"), null, false)
	var top := Node3D.new()
	top.position = Vector3(0, 1.0945, -0.014)
	top.rotation_degrees.x = -14.0
	k.add_child(top)
	Mk.soft(top, Vector3(0.64, 0.035, 0.52), Vector3.ZERO, walnut, 0.008)
	Mk.box(top, Vector3(0.58, 0.03, 0.014), Vector3(0, 0.03, -0.25), walnut)
	Mk.box(top, Vector3(0.21, 0.002, 0.297), Vector3(-0.06, 0.0185, -0.06), white, Vector3(0, 4, 0))
	Mk.box(top, Vector3(0.21, 0.002, 0.297), Vector3(-0.03, 0.0205, -0.05), white, Vector3(0, -3, 0))
	Mk.cyl(top, 0.02, 0.02, Vector3(0.22, 0.027, 0.17), gm, Vector3.ZERO, 0.022, 12)
	Mk.tube(top, [Vector3(0.22, 0.03, 0.17), Vector3(0.22, 0.2, 0.13), Vector3(0.19, 0.33, 0.01), Vector3(0.14, 0.38, -0.11)], 0.006, gm)
	Mk.cyl(top, 0.009, 0.012, Vector3(0.137, 0.382, -0.118), Mk.glow(Color("#ff3a30"), 2.2), Vector3(-75, 0, 0), -1.0, 10)
	Mk.sph(top, 0.022, Vector3(0.13, 0.386, -0.148), Mk.fabric(Color("#202124")), Vector3(1, 1, 1.5), 10)
	Mk.cyl(top, 0.02, 0.02, Vector3(-0.25, 0.027, 0.17), gm, Vector3.ZERO, 0.022, 12)
	Mk.tube(top, [Vector3(-0.25, 0.03, 0.17), Vector3(-0.25, 0.17, 0.12), Vector3(-0.21, 0.23, 0.03)], 0.005, gm)
	Mk.cyl(top, 0.02, 0.09, Vector3(-0.2, 0.232, -0.01), gm, Vector3(90, 0, 0), 0.024, 12)
	Mk.box(top, Vector3(0.03, 0.002, 0.07), Vector3(-0.2, 0.212, -0.015), led_w)
	_blk(Vector3(0.62, 1.12, 0.46), at + Vector3(0, 0.56, 0), deg)


## 대담용 1인 소파 (앞이 -z): 낮은 나무 다리, 둥근 팔걸이, 등 쿠션. 앉는다
func _lounge(p: Node3D, at: Vector3, yaw: float, cloth: Material) -> void:
	var k := _put(p, at, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.022, 0.12, Vector3(sx * 0.3, 0.06, sz * 0.28), walnut, Vector3.ZERO, 0.014, 10)
	Mk.soft(k, Vector3(0.74, 0.2, 0.7), Vector3(0, 0.22, 0), cloth, 0.04)
	Mk.soft(k, Vector3(0.53, 0.11, 0.56), Vector3(0, 0.375, -0.05), cloth, 0.045, Vector3.ZERO, 0.015)
	Mk.soft(k, Vector3(0.74, 0.44, 0.14), Vector3(0, 0.53, 0.28), cloth, 0.05, Vector3(8, 0, 0))
	Mk.soft(k, Vector3(0.53, 0.34, 0.12), Vector3(0, 0.57, 0.19), cloth, 0.05, Vector3(12, 0, 0), 0.02)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.1, 0.27, 0.66), Vector3(sx * 0.32, 0.455, 0.01), cloth, 0.05)
	_blk(Vector3(0.74, 0.62, 0.7), at + Vector3(0, 0.31, 0), rad_to_deg(yaw))
	_sit_at(at, 0.44, yaw, at + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.75))


## 손에 드는 무선 마이크 (탁자에 눕혀 둔다): 손잡이, 색 띠, 그물 머리
func _hand_mic(p: Node3D, at: Vector3, deg: float, band: Color) -> void:
	var k := Node3D.new()
	k.position = at
	k.rotation_degrees.y = deg
	p.add_child(k)
	Mk.cyl(k, 0.013, 0.17, Vector3(0, 0.018, 0), Mk.mat(Color("#222326"), 0.35, 0.5), Vector3(0, 0, 90), 0.018, 14)
	Mk.cyl(k, 0.0186, 0.012, Vector3(0.075, 0.018, 0), Mk.mat(band, 0.4), Vector3(0, 0, 90), -1.0, 14)
	Mk.sph(k, 0.027, Vector3(0.11, 0.027, 0), Mk.mat(Color("#5a5d61"), 0.5, 0.6), Vector3.ONE, 12)


## 대담 탁자 (둥근 낮은 탁자): 물병, 물컵 둘, 무선 마이크 둘
func _talk_table(p: Node3D, at: Vector3) -> void:
	Mk.cyl(p, 0.26, 0.03, at + Vector3(0, 0.535, 0), walnut, Vector3.ZERO, -1.0, 32)
	Mk.cyl(p, 0.025, 0.52, at + Vector3(0, 0.26, 0), black, Vector3.ZERO, -1.0, 12)
	Mk.cyl(p, 0.18, 0.015, at + Vector3(0, 0.0075, 0), black, Vector3.ZERO, 0.19, 24)
	var t := at + Vector3(0, 0.55, 0)
	var gl := Mk.glass(Color(0.85, 0.92, 1.0, 0.35))
	var wt := Mk.glass(Color(0.62, 0.8, 0.95, 0.35))
	Mk.part(p, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.055, 0.02), Vector2(0.055, 0.14), Vector2(0.03, 0.2), Vector2(0.026, 0.23), Vector2(0.0, 0.23)], 20), t + Vector3(-0.09, 0, -0.07), gl)
	Mk.cyl(p, 0.05, 0.11, t + Vector3(-0.09, 0.06, -0.07), wt, Vector3.ZERO, -1.0, 16)
	for g: Vector3 in [Vector3(0.1, 0, -0.1), Vector3(0.02, 0, 0.13)]:
		Mk.cyl(p, 0.033, 0.1, t + g + Vector3(0, 0.05, 0), gl, Vector3.ZERO, 0.028, 16)
		Mk.cyl(p, 0.029, 0.05, t + g + Vector3(0, 0.03, 0), wt, Vector3.ZERO, 0.027, 16)
	_hand_mic(p, t + Vector3(0.09, 0, 0.05), -20.0, Color("#2f6fb0"))
	_hand_mic(p, t + Vector3(-0.12, 0, 0.1), 160.0, Color("#c0392b"))
	_blk(Vector3(0.52, 0.56, 0.52), at + Vector3(0, 0.28, 0))


## 벽 스피커 (벽 팔에 걸려 객석 쪽 아래를 본다)
func _wall_spk(p: Node3D, at: Vector3, n: Vector3, look: Vector3) -> void:
	var c := at + n * 0.3
	Mk.box(p, _ax(n, 0.012) + Vector3(0.0, 0.2, 0.0) + _ax(Vector3(n.z, 0, n.x), 0.14), at + n * 0.006, black)
	Mk.box(p, _ax(n, 0.2) + Vector3(0.0, 0.04, 0.0) + _ax(Vector3(n.z, 0, n.x), 0.04), at + n * 0.1, black)
	var k := Node3D.new()
	k.position = c
	k.basis = Basis.looking_at(look - c, Vector3.UP)
	p.add_child(k)
	Mk.soft(k, Vector3(0.32, 0.52, 0.3), Vector3.ZERO, Mk.mat(Color("#1b1c1f"), 0.6), 0.02)
	Mk.box(k, Vector3(0.29, 0.49, 0.008), Vector3(0, 0, -0.152), Mk.mat(Color("#2a2b2e"), 0.9, 0.2))
	Mk.box(k, Vector3(0.36, 0.03, 0.06), Vector3(0, 0.0, 0.0), black)


# --- 소강당 무대 ---------------------------------------------------------------------------------------

## 강연대, 대담 소파 둘과 탁자, 바닥 모니터 스피커, 화면 양옆의 검은 막과 위 가림막, 객석 위 조명 파이프와 조명,
## 벽 스피커
func _stage_small() -> void:
	var y := FS
	var sg := _node()
	# 1.24.4: 윗단 가장자리(r 3.0)에서 안쪽으로 (가운데에서 2.2 m)
	_lectern(sg, Vector3(18.07, y, 2.65), -14.0)
	var cloth := Mk.fabric(Color("#46586a"))
	_lounge(sg, Vector3(21.45, y, 1.9), PI + deg_to_rad(25.0), cloth)
	_lounge(sg, Vector3(23.0, y, 1.1), PI - deg_to_rad(25.0), cloth)
	_talk_table(sg, Vector3(22.22, y, 1.48))
	_wedge(sg, Vector3(18.7, y, 3.75), 0.913)
	_wedge(sg, Vector3(21.75, y, 3.35), -0.246)
	var vel := Mk.fabric(Color("#121214")).duplicate() as StandardMaterial3D
	vel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leg: ArrayMesh = a._folds(8)
	for x: float in [15.3, 23.75]:
		Mk.part(sg, leg, Vector3(x, y + 0.005, 0.16), vel, Vector3.ZERO, Vector3(0.95, 6.44 - y, 0.1))
	Mk.part(sg, a._folds(40), Vector3(13.1, 5.98, 0.24), vel, Vector3.ZERO, Vector3(13.8, 0.52, 0.06))
	var pz := 5.0
	var py := 6.36
	Mk.cyl(sg, 0.024, 9.4, Vector3(20.0, py, pz), black, Vector3(0, 0, 90), -1.0, 10)
	for x: float in [15.6, 20.0, 24.4]:
		Mk.cyl(sg, 0.008, 6.5 - py, Vector3(x, (6.5 + py) / 2.0, pz), alu, Vector3.ZERO, -1.0, 8)
		Mk.cyl(sg, 0.05, 0.01, Vector3(x, 6.495, pz), alu, Vector3.ZERO, -1.0, 12)
	var aim := [[15.6, Vector3(17.8, y + 1.3, 2.7)], [16.6, Vector3(18.4, y + 1.2, 2.3)], [17.6, Vector3(19.8, y + 1.2, 2.5)],
		[22.4, Vector3(20.6, y + 1.2, 2.6)], [23.4, Vector3(21.6, y + 1.1, 2.0)], [24.4, Vector3(22.4, y + 1.0, 1.4)]]
	for f: Array in aim:
		_profile(sg, Vector3(float(f[0]), py, pz), f[1])
	# 1.24.1: 영화 · 인형극 때 객석 등과 함께 어두워진다
	a._small_l.append([a._spot(Vector3(16.6, py - 0.35, pz - 0.1), Vector3(17.7, y + 1.2, 2.75), 8.0, 16.0, 2.6), 2.6])
	a._small_l.append([a._spot(Vector3(23.4, py - 0.35, pz - 0.1), Vector3(22.2, y + 0.9, 1.5), 8.0, 20.0, 2.4), 2.4])
	_wall_spk(sg, Vector3(13.1, 4.5, 0.9), Vector3(1, 0, 0), Vector3(20.0, 1.8, 9.0))
	_wall_spk(sg, Vector3(26.9, 4.5, 0.9), Vector3(-1, 0, 0), Vector3(20.0, 1.8, 9.0))
	Mk.merge(sg)


# --- 대강당 무대 ---------------------------------------------------------------------------------------

## 1.24.4: 조명을 봉에 거는 C자 고리 (봉은 x 쪽으로 누워 있다): 위 턱, 뒤 판, 조이는 나비 볼트, 아래 몸통과 돌아가는 볼트
func _clamp(p: Node3D, at: Vector3, r := 0.03) -> void:
	var cl := Mk.mat(Color("#222327"), 0.45, 0.6)
	Mk.box(p, Vector3(0.045, 0.02, 0.085), at + Vector3(0, r + 0.012, 0.004), cl)
	Mk.box(p, Vector3(0.045, r * 2.0 + 0.05, 0.012), at + Vector3(0, -0.006, -r - 0.012), cl)
	Mk.box(p, Vector3(0.045, 0.03, 0.07), at + Vector3(0, -r - 0.018, 0.0), cl)
	Mk.cyl(p, 0.007, 0.05, at + Vector3(0, -0.004, r + 0.03), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	Mk.box(p, Vector3(0.05, 0.008, 0.008), at + Vector3(0, -0.004, r + 0.056), Mk.chrome())
	Mk.cyl(p, 0.011, 0.035, at + Vector3(0, -r - 0.05, 0), Mk.chrome(), Vector3.ZERO, -1.0, 10)


## 등을 봉에 한 번 더 묶는 안전 줄 (봉을 감고 요크 위로)
func _safety(p: Node3D, at: Vector3, to: Vector3) -> void:
	var pts: Array = []
	for i in 9:
		var t := i * TAU / 8.0
		pts.append(at + Vector3(0.04, sin(t) * 0.045, cos(t) * 0.045))
	pts.append(to)
	Mk.tube(p, pts, 0.003, Mk.chrome())


## 1.24.4: 프로파일 조명 (칼날 넷, 고보 칸, 초점 손잡이, 색판 틀과 색판, 등 뒤 소켓과 선). 렌즈는 lens, 색판은 gel (투명이면 없음)
func _profile(p: Node3D, at: Vector3, look: Vector3, lens: Material = null, gel := Color(0, 0, 0, 0)) -> void:
	var d := look - at
	_clamp(p, at)
	var k := Node3D.new()
	k.position = at
	k.rotation.y = atan2(-d.x, -d.z)
	p.add_child(k)
	Mk.box(k, Vector3(0.3, 0.018, 0.05), Vector3(0, -0.095, 0), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.018, 0.26, 0.05), Vector3(sx * 0.141, -0.22, 0), black)
		Mk.cyl(k, 0.026, 0.02, Vector3(sx * 0.164, -0.32, 0), black, Vector3(0, 0, 90), -1.0, 12)
		Mk.box(k, Vector3(0.012, 0.06, 0.012), Vector3(sx * 0.18, -0.32, 0), Mk.mat(Color("#3a3b3f"), 0.5))
	var bd := Node3D.new()
	bd.position = Vector3(0, -0.32, 0)
	bd.rotation.x = -atan2(-d.y, Vector2(d.x, d.z).length())
	k.add_child(bd)
	var rib := Mk.mat(Color("#232428"), 0.55, 0.3)
	# 등 집 (뒤): 식힘 고리 넷, 뒤 뚜껑, 등 소켓과 손잡이
	Mk.cyl(bd, 0.1, 0.17, Vector3(0, 0, 0.1), black, Vector3(90, 0, 0), -1.0, 18)
	for i in 4:
		Mk.cyl(bd, 0.106, 0.01, Vector3(0, 0, 0.035 + i * 0.04), rib, Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(bd, 0.074, 0.035, Vector3(0, 0, 0.2), black, Vector3(90, 0, 0), 0.09, 16)
	Mk.cyl(bd, 0.03, 0.03, Vector3(0, 0, 0.232), rib, Vector3(90, 0, 0), -1.0, 10)
	Mk.box(bd, Vector3(0.012, 0.05, 0.09), Vector3(0, 0.12, 0.08), black)
	# 칼날 자리: 넷이 조금씩 다른 높이에서 비스듬히 나온다, 위에 고보 · 조리개 칸
	Mk.cyl(bd, 0.096, 0.08, Vector3(0, 0, -0.02), black, Vector3(90, 0, 0), -1.0, 16)
	for i in 4:
		var ang := deg_to_rad(45.0 + i * 90.0 + (i % 2) * 8.0)
		var dir := Vector3(cos(ang), sin(ang), 0)
		var hz := -0.004 - i * 0.012
		Mk.box(bd, Vector3(0.01, 0.045, 0.006), Vector3(0, 0, hz) + dir * 0.112, rib, Vector3(0, 0, rad_to_deg(ang) - 90.0))
		Mk.sph(bd, 0.008, Vector3(0, 0, hz) + dir * 0.136, Mk.mat(Color("#3a3b3f"), 0.5), Vector3.ONE, 8)
	Mk.box(bd, Vector3(0.05, 0.014, 0.022), Vector3(0, 0.1, -0.05), rib)
	# 렌즈 통: 초점 손잡이 (아래), 앞 테, 렌즈
	Mk.cyl(bd, 0.068, 0.25, Vector3(0, 0, -0.185), black, Vector3(90, 0, 0), 0.078, 16)
	Mk.cyl(bd, 0.01, 0.03, Vector3(0, -0.085, -0.16), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	Mk.cyl(bd, 0.016, 0.014, Vector3(0, -0.105, -0.16), Mk.mat(Color("#3a3b3f"), 0.5), Vector3.ZERO, -1.0, 10)
	Mk.cyl(bd, 0.082, 0.016, Vector3(0, 0, -0.318), black, Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(bd, 0.062, 0.004, Vector3(0, 0, -0.327), lens if lens != null else Mk.glow(Color("#fff1d6"), 1.6), Vector3(90, 0, 0), -1.0, 16)
	# 색판 틀: 옆 홈 둘, 위 걸쇠, 틀 (색판이 있으면 끼운다)
	for sx: float in [-1.0, 1.0]:
		Mk.box(bd, Vector3(0.012, 0.18, 0.014), Vector3(sx * 0.088, 0, -0.335), black)
	Mk.box(bd, Vector3(0.05, 0.014, 0.022), Vector3(0, 0.094, -0.335), rib)
	if gel.a > 0.0:
		var fm := Mk.mat(Color("#2a2b2f"), 0.5, 0.4)
		for sy: float in [-1.0, 1.0]:
			Mk.box(bd, Vector3(0.17, 0.022, 0.004), Vector3(0, sy * 0.074, -0.342), fm)
			Mk.box(bd, Vector3(0.022, 0.13, 0.004), Vector3(sy * 0.074, 0, -0.342), fm)
		Mk.box(bd, Vector3(0.128, 0.128, 0.002), Vector3(0, 0, -0.341), Mk.glass(gel))
	# 선: 소켓에서 요크를 따라 봉까지
	Mk.tube(k, [Vector3(0, -0.3, 0.27), Vector3(0, -0.2, 0.2), Vector3(0.05, -0.1, 0.08), Vector3(0.04, -0.03, 0.035)], 0.005, black)
	_safety(p, at, at + Basis(Vector3.UP, k.rotation.y) * Vector3(0.1, -0.09, 0))


## 1.24.4: LED 워시 (프레넬): 식힘 날개, 뒤 조작판과 작은 화면 · 단자, 앞의 겹겹 렌즈, 돌아가는 고리와 덧문 넷
func _wash(p: Node3D, at: Vector3, look: Vector3, lens: Material) -> void:
	var d := look - at
	_clamp(p, at)
	var k := Node3D.new()
	k.position = at
	k.rotation.y = atan2(-d.x, -d.z)
	p.add_child(k)
	Mk.box(k, Vector3(0.36, 0.018, 0.05), Vector3(0, -0.095, 0), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.018, 0.24, 0.05), Vector3(sx * 0.171, -0.21, 0), black)
		Mk.cyl(k, 0.028, 0.02, Vector3(sx * 0.192, -0.3, 0), black, Vector3(0, 0, 90), -1.0, 12)
		Mk.box(k, Vector3(0.012, 0.06, 0.012), Vector3(sx * 0.206, -0.3, 0), Mk.mat(Color("#3a3b3f"), 0.5))
	var bd := Node3D.new()
	bd.position = Vector3(0, -0.3, 0)
	bd.rotation.x = -atan2(-d.y, Vector2(d.x, d.z).length())
	k.add_child(bd)
	var rib := Mk.mat(Color("#232428"), 0.55, 0.3)
	Mk.cyl(bd, 0.125, 0.18, Vector3(0, 0, -0.01), black, Vector3(90, 0, 0), 0.145, 20)
	# 뒤 식힘 날개와 조작판
	Mk.box(bd, Vector3(0.22, 0.22, 0.05), Vector3(0, 0, 0.1), black)
	for i in 9:
		Mk.box(bd, Vector3(0.007, 0.22, 0.045), Vector3(-0.1 + i * 0.025, 0, 0.145), rib)
	Mk.box(bd, Vector3(0.11, 0.075, 0.008), Vector3(0, -0.05, 0.172), Mk.mat(Color("#141518"), 0.4))
	Mk.box(bd, Vector3(0.05, 0.022, 0.002), Vector3(-0.02, -0.035, 0.1768), Mk.glow(Color("#4aa3ff"), 1.4))
	for i in 4:
		Mk.box(bd, Vector3(0.01, 0.01, 0.004), Vector3(0.025 + (i % 2) * 0.016, -0.03 - int(i / 2.0) * 0.016, 0.177), Mk.mat(Color("#5a5c61"), 0.5))
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(bd, 0.011, 0.012, Vector3(sx * 0.03, -0.072, 0.178), Mk.chrome(), Vector3(90, 0, 0), -1.0, 10)
	Mk.box(bd, Vector3(0.012, 0.05, 0.1), Vector3(0, 0.152, 0.0), black)
	# 앞: 테, 렌즈와 겹 무늬, 덧문 고리, 덧문 넷 (위아래 넓고 양옆 좁게, 밖으로 벌어진다)
	Mk.cyl(bd, 0.15, 0.02, Vector3(0, 0, -0.105), black, Vector3(90, 0, 0), -1.0, 20)
	Mk.cyl(bd, 0.122, 0.004, Vector3(0, 0, -0.117), lens, Vector3(90, 0, 0), -1.0, 20)
	var ring := Mk.mat(Color("#33302a"), 0.4)
	for rr: float in [0.045, 0.075, 0.1]:
		var pts: Array = []
		for i in 25:
			var t := i * TAU / 24.0
			pts.append(Vector3(cos(t) * rr, sin(t) * rr, -0.1205))
		Mk.tube(bd, pts, 0.0016, ring)
	for sy: float in [-1.0, 1.0]:
		Mk.box(bd, Vector3(0.32, 0.016, 0.012), Vector3(0, sy * 0.152, -0.124), black)
		Mk.box(bd, Vector3(0.016, 0.32, 0.012), Vector3(sy * 0.152, 0, -0.124), black)
	var leaf := Mk.mat(Color("#121315"), 0.6, 0.4)
	for sy: float in [-1.0, 1.0]:
		var a := deg_to_rad(28.0)
		Mk.box(bd, Vector3(0.3, 0.004, 0.15), Vector3(0, sy * (0.158 + sin(a) * 0.075), -0.13 - cos(a) * 0.075), leaf, Vector3(sy * 28.0, 0, 0))
		var b := deg_to_rad(22.0)
		Mk.box(bd, Vector3(0.004, 0.22, 0.11), Vector3(sy * (0.158 + sin(b) * 0.055), 0, -0.13 - cos(b) * 0.055), leaf, Vector3(0, -sy * 22.0, 0))
	Mk.tube(k, [Vector3(0.0, -0.3, 0.2), Vector3(0.0, -0.22, 0.16), Vector3(0.05, -0.1, 0.07), Vector3(0.04, -0.03, 0.035)], 0.005, black)
	_safety(p, at, at + Basis(Vector3.UP, k.rotation.y) * Vector3(0.12, -0.09, 0))


## 1.24.4: 호리존트 LED 조명 (네 칸): 요크가 상자를 양옆에서 잡고, 앞은 칸막이로 나뉜 발광면, 위아래 반사판, 뒤 날개와 조작판
func _cyc_flood(p: Node3D, at: Vector3, lens: Material) -> void:
	_clamp(p, at)
	var k := Node3D.new()
	k.position = at
	p.add_child(k)
	var rib := Mk.mat(Color("#232428"), 0.55, 0.3)
	Mk.box(k, Vector3(0.52, 0.018, 0.05), Vector3(0, -0.095, 0), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.018, 0.22, 0.05), Vector3(sx * 0.252, -0.2, 0), black)
		Mk.cyl(k, 0.03, 0.02, Vector3(sx * 0.272, -0.3, 0), black, Vector3(0, 0, 90), -1.0, 12)
	var bd := Node3D.new()
	bd.position = Vector3(0, -0.3, 0)
	bd.rotation.x = deg_to_rad(-35.0)
	k.add_child(bd)
	Mk.box(bd, Vector3(0.46, 0.3, 0.2), Vector3(0, 0, -0.02), black)
	for i in 14:
		Mk.box(bd, Vector3(0.006, 0.28, 0.05), Vector3(-0.21 + i * 0.0323, 0, 0.105), rib)
	Mk.box(bd, Vector3(0.1, 0.06, 0.006), Vector3(0.14, -0.1, 0.134), Mk.mat(Color("#141518"), 0.4))
	Mk.box(bd, Vector3(0.045, 0.02, 0.002), Vector3(0.13, -0.09, 0.1375), Mk.glow(Color("#4aa3ff"), 1.4))
	for i in 4:
		Mk.box(bd, Vector3(0.096, 0.24, 0.004), Vector3(-0.162 + i * 0.108, 0, -0.121), lens)
	for i in 5:
		Mk.box(bd, Vector3(0.012, 0.26, 0.014), Vector3(-0.216 + i * 0.108, 0, -0.126), black)
	for sy: float in [-1.0, 1.0]:
		Mk.box(bd, Vector3(0.46, 0.014, 0.014), Vector3(0, sy * 0.127, -0.126), black)
		Mk.box(bd, Vector3(0.46, 0.006, 0.11), Vector3(0, sy * 0.165, -0.17), rib, Vector3(sy * -25.0, 0, 0))
	Mk.tube(k, [Vector3(0.2, -0.36, 0.12), Vector3(0.24, -0.2, 0.08), Vector3(0.05, -0.1, 0.05), Vector3(0.03, -0.03, 0.035)], 0.005, black)


## 1.24.4: 무빙 라이트 (거꾸로 매단): 오메가 고리 둘, 바닥 상자 (화면 · 손잡이 홈 · 통풍), 돌아가는 판과 팔, 둥근 머리와 렌즈
func _mover(p: Node3D, at: Vector3, look: Vector3, lens: Material) -> void:
	for sx: float in [-0.12, 0.12]:
		_clamp(p, at + Vector3(sx, 0, 0))
	var body := Mk.mat(Color("#18191c"), 0.45, 0.35)
	var rib := Mk.mat(Color("#232428"), 0.55, 0.3)
	Mk.soft(p, Vector3(0.42, 0.13, 0.32), at + Vector3(0, -0.155, 0), body, 0.02)
	Mk.box(p, Vector3(0.08, 0.04, 0.003), at + Vector3(0, -0.15, 0.161), Mk.glow(Color("#4aa3ff"), 1.3))
	for i in 4:
		Mk.box(p, Vector3(0.012, 0.012, 0.004), at + Vector3(0.06 + i * 0.02, -0.16, 0.161), Mk.mat(Color("#5a5c61"), 0.5))
	for sx: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.004, 0.035, 0.12), at + Vector3(sx * 0.211, -0.15, 0.07), rib)
		for i in 4:
			Mk.box(p, Vector3(0.004, 0.006, 0.1), at + Vector3(sx * 0.211, -0.19 + i * 0.022, -0.08), rib)
	var d := look - (at + Vector3(0, -0.42, 0))
	var k := Node3D.new()
	k.position = at + Vector3(0, -0.22, 0)
	k.rotation.y = atan2(-d.x, -d.z)
	p.add_child(k)
	Mk.cyl(k, 0.13, 0.03, Vector3(0, -0.005, 0), rib, Vector3.ZERO, -1.0, 22)
	Mk.box(k, Vector3(0.38, 0.03, 0.12), Vector3(0, -0.03, 0), body)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.05, 0.28, 0.13), Vector3(sx * 0.17, -0.17, 0), body, 0.02)
		Mk.cyl(k, 0.04, 0.012, Vector3(sx * 0.2, -0.22, 0), rib, Vector3(0, 0, 90), -1.0, 14)
	var hd := Node3D.new()
	hd.position = Vector3(0, -0.22, 0)
	hd.rotation.x = -atan2(-d.y, Vector2(d.x, d.z).length())
	k.add_child(hd)
	Mk.sph(hd, 0.13, Vector3(0, 0, 0.04), body, Vector3(1.0, 1.0, 1.05), 18)
	Mk.cyl(hd, 0.115, 0.14, Vector3(0, 0, -0.1), body, Vector3(90, 0, 0), 0.13, 20)
	Mk.cyl(hd, 0.105, 0.012, Vector3(0, 0, -0.175), rib, Vector3(90, 0, 0), -1.0, 20)
	Mk.cyl(hd, 0.085, 0.004, Vector3(0, 0, -0.182), lens, Vector3(90, 0, 0), -1.0, 20)
	for i in 6:
		Mk.box(hd, Vector3(0.006, 0.05, 0.08), Vector3(0, 0, 0.06) + Basis(Vector3.BACK, i * TAU / 6.0) * Vector3(0, 0.125, 0), rib, Vector3(0, 0, -i * 60.0))
	Mk.tube(p, [at + Vector3(-0.18, -0.15, -0.16), at + Vector3(-0.22, -0.08, -0.12), at + Vector3(-0.2, -0.03, -0.035)], 0.006, black)


## 무대 감독 자리의 높은 의자 (둥근 받침, 가스 기둥, 발 고리, 낮은 등받이). 앉는다
func _tall_stool(p: Node3D, at: Vector3, yaw: float, stand: Vector3) -> void:
	var k := _put(p, at, yaw)
	var leather := Mk.mat(Color("#1f2023"), 0.45)
	Mk.cyl(k, 0.19, 0.02, Vector3(0, 0.01, 0), chrome, Vector3.ZERO, 0.2, 24)
	Mk.cyl(k, 0.022, 0.68, Vector3(0, 0.36, 0), chrome, Vector3.ZERO, -1.0, 12)
	var ring: Array = []
	for i in 24:
		var t := i * TAU / 24.0
		ring.append(Vector3(cos(t) * 0.18, 0.34, sin(t) * 0.18))
	Mk.tube(k, ring, 0.008, chrome, true)
	for i in 3:
		var t := i * TAU / 3.0 + 0.5
		Mk.tube(k, [Vector3(cos(t) * 0.025, 0.34, sin(t) * 0.025), Vector3(cos(t) * 0.175, 0.34, sin(t) * 0.175)], 0.006, chrome)
	Mk.soft(k, Vector3(0.38, 0.07, 0.36), Vector3(0, 0.72, 0), leather, 0.035)
	Mk.box(k, Vector3(0.04, 0.22, 0.02), Vector3(0, 0.83, 0.18), chrome, Vector3(8, 0, 0))
	Mk.soft(k, Vector3(0.34, 0.12, 0.045), Vector3(0, 0.95, 0.2), leather, 0.02, Vector3(8, 0, 0))
	_blk(Vector3(0.4, 0.76, 0.4), at + Vector3(0, 0.38, 0), rad_to_deg(yaw))
	_sit_at(at, 0.755, yaw, stand)


## 무대 감독 책상 (프롬프트 데스크, 앞이 -z = 무대 쪽): 서서 쓰는 높이, 위 선반의 모니터 둘 (무대 화면 · 적외선 카메라),
## 큐 등 판, 인터컴과 구즈넥 마이크, 파란 구즈넥 등, 펼친 대본 철, 헤드셋, 초시계. 높은 의자
func _sm_desk(p: Node3D, at: Vector3, yaw: float) -> void:
	var k := _put(p, at, yaw)
	var body := Mk.mat(Color("#1e1f22"), 0.55)
	Mk.soft(k, Vector3(1.12, 0.04, 0.56), Vector3(0, 0.98, 0), Mk.mat(Color("#2a2b2f"), 0.45), 0.008)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.03, 0.96, 0.54), Vector3(sx * 0.535, 0.48, 0), body)
	Mk.box(k, Vector3(1.04, 0.88, 0.02), Vector3(0, 0.5, -0.26), body)
	Mk.box(k, Vector3(1.04, 0.02, 0.5), Vector3(0, 0.25, 0), body)
	Mk.box(k, Vector3(1.12, 0.3, 0.2), Vector3(0, 1.15, -0.18), body)
	Mk.box(k, Vector3(1.12, 0.02, 0.24), Vector3(0, 1.31, -0.16), body)
	var ir := (a._pgm_m as StandardMaterial3D).duplicate() as StandardMaterial3D
	ir.albedo_color = Color(0.55, 0.66, 0.58)
	var scr := [[-0.25, a._pgm_m, "무대"], [0.25, ir, "적외선"]]
	for sc: Array in scr:
		var mx := float(sc[0])
		Mk.box(k, Vector3(0.44, 0.27, 0.03), Vector3(mx, 1.47, -0.17), black, Vector3(-8, 0, 0))
		var q := QuadMesh.new()
		q.size = Vector2(0.4, 0.225)
		Mk.part(k, q, Vector3(mx, 1.472, -0.153), sc[1], Vector3(-8, 0, 0))
		Mk.box(k, Vector3(0.06, 0.16, 0.04), Vector3(mx, 1.32 + 0.0, -0.2), black)
		_txt(k, str(sc[2]), Vector3(mx, 1.26, -0.0795), 0.1, 0.022, Color("#8fd7a6"), null, false)
	# 큐 등 판: 줄마다 빨강(대기) · 초록(가) 등과 스위치, 이름
	var cue := Node3D.new()
	cue.position = Vector3(-0.38, 1.0, 0.06)
	cue.rotation_degrees.x = -12.0
	k.add_child(cue)
	Mk.box(cue, Vector3(0.3, 0.03, 0.2), Vector3(0, 0.015, 0), Mk.mat(Color("#2f3136"), 0.4, 0.2))
	var names := ["조명", "음향", "막", "왼쪽", "오른쪽", "영상"]
	for i in 6:
		var cx := -0.125 + i * 0.05
		Mk.cyl(cue, 0.009, 0.006, Vector3(cx, 0.033, -0.06), Mk.glow(Color("#ff3b30"), 1.6 if i % 3 == 0 else 0.4), Vector3.ZERO, -1.0, 10)
		Mk.cyl(cue, 0.009, 0.006, Vector3(cx, 0.033, -0.03), Mk.glow(Color("#34c759"), 1.6 if i == 1 else 0.3), Vector3.ZERO, -1.0, 10)
		Mk.box(cue, Vector3(0.012, 0.022, 0.012), Vector3(cx, 0.042, 0.02), ss, Vector3(-20, 0, 0))
		_txt(cue, names[i], Vector3(cx, 0.031, 0.07), 0.046, 0.013, Color("#e9eef2"), null, false).rotation_degrees.x = -90.0
	# 인터컴 (버튼 넷, 음량 손잡이, 구즈넥 마이크)
	Mk.soft(k, Vector3(0.2, 0.06, 0.16), Vector3(0.44, 1.03, 0.04), Mk.mat(Color("#2b2d31"), 0.4), 0.008)
	for i in 4:
		Mk.box(k, Vector3(0.03, 0.012, 0.025), Vector3(0.38 + i * 0.04, 1.065, 0.07), Mk.glow(Color("#ffb340"), 0.9) if i == 0 else Mk.mat(Color("#55585d"), 0.4))
	Mk.cyl(k, 0.016, 0.02, Vector3(0.5, 1.07, 0.0), Mk.mat(Color("#101113"), 0.4), Vector3.ZERO, -1.0, 12)
	Mk.tube(k, [Vector3(0.37, 1.06, 0.0), Vector3(0.37, 1.2, 0.02), Vector3(0.33, 1.27, 0.1), Vector3(0.29, 1.27, 0.18)], 0.005, black)
	Mk.sph(k, 0.018, Vector3(0.28, 1.27, 0.2), Mk.fabric(Color("#202124")), Vector3(1, 1, 1.4), 10)
	# 펼친 대본 철 (검은 표지, 흰 종이, 색 붙임표)
	var bk := Node3D.new()
	bk.position = Vector3(0.03, 1.0, 0.1)
	bk.rotation_degrees.y = 3.0
	k.add_child(bk)
	Mk.box(bk, Vector3(0.44, 0.012, 0.25), Vector3(0, 0.006, 0), black)
	for sx: float in [-1.0, 1.0]:
		Mk.box(bk, Vector3(0.205, 0.016, 0.23), Vector3(sx * 0.108, 0.018, 0), white, Vector3(0, 0, sx * 2.0))
		for ln in 7:
			Mk.box(bk, Vector3(0.15, 0.001, 0.004), Vector3(sx * 0.108, 0.0275, -0.08 + ln * 0.026), Mk.mat(Color("#8a8f96"), 0.6))
	var tabs := [Color("#f2c14e"), Color("#e4572e"), Color("#4c9be8")]
	for i in 3:
		Mk.box(bk, Vector3(0.02, 0.003, 0.035), Vector3(0.225, 0.02, -0.08 + i * 0.05), Mk.mat(tabs[i], 0.5))
	Mk.cyl(bk, 0.004, 0.14, Vector3(-0.02, 0.03, 0.14), Mk.mat(Color("#f2c14e"), 0.5), Vector3(0, 0, 90), -1.0, 6)
	# 파란 구즈넥 등 (어두운 무대 옆에서 대본만 비춘다)
	Mk.cyl(k, 0.035, 0.02, Vector3(-0.51, 1.33, -0.2), black, Vector3.ZERO, 0.04, 14)
	Mk.tube(k, [Vector3(-0.51, 1.34, -0.2), Vector3(-0.51, 1.5, -0.14), Vector3(-0.46, 1.52, -0.02)], 0.006, black)
	var sh := Node3D.new()
	sh.position = Vector3(-0.43, 1.5, 0.02)
	sh.rotation_degrees = Vector3(-30, 0, -40)
	k.add_child(sh)
	Mk.cyl(sh, 0.018, 0.07, Vector3.ZERO, black, Vector3.ZERO, 0.035, 14)
	Mk.cyl(sh, 0.032, 0.003, Vector3(0, -0.037, 0), Mk.glow(Color("#3a5fe0"), 1.1), Vector3.ZERO, -1.0, 14)
	# 초시계 (빨간 숫자)
	Mk.box(k, Vector3(0.16, 0.06, 0.01), Vector3(0.0, 1.2, -0.075), black)
	_txt(k, "00:12:40", Vector3(0.0, 1.2, -0.0695), 0.14, 0.03, Color("#ff4a3d"))
	# 옆 고리에 건 헤드셋
	Mk.box(k, Vector3(0.012, 0.05, 0.012), Vector3(0.56, 0.86, 0.1), ss)
	var hs: Array = []
	for i in 13:
		var t := PI * i / 12.0
		hs.append(Vector3(0.585, 0.86 - sin(t) * 0.09, 0.1 + cos(t) * 0.08))
	Mk.tube(k, hs, 0.008, black)
	for sz: float in [-1.0, 1.0]:
		Mk.cyl(k, 0.04, 0.025, Vector3(0.585, 0.86, 0.1 + sz * 0.085), Mk.mat(Color("#2a2b2e"), 0.6), Vector3(90, 0, 0), -1.0, 14)
	Mk.tube(k, [Vector3(0.585, 0.86, 0.19), Vector3(0.6, 0.8, 0.22), Vector3(0.6, 0.75, 0.18)], 0.004, black)
	_blk(Vector3(1.12, 1.6, 0.56), at + Vector3(0, 0.8, 0), rad_to_deg(yaw))
	_tall_stool(p, at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.62), yaw, at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.25))


## 장비 운반 상자 (검은 합판, 알루미늄 테두리, 모서리 공, 손잡이, 잠금쇠, 바퀴, 이름 테이프). 앞이 -z
func _road_case(p: Node3D, at: Vector3, yaw: float, s: Vector3, label: String) -> void:
	var k := _put(p, at, yaw)
	var y0 := 0.1
	var yc := y0 + s.y / 2.0
	Mk.box(k, s, Vector3(0, yc, 0), Mk.mat(Color("#1c1d1f"), 0.65))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.028, s.y, 0.028), Vector3(sx * (s.x / 2.0 - 0.008), yc, sz * (s.z / 2.0 - 0.008)), alu)
			for yy: float in [y0 + 0.01, y0 + s.y - 0.01]:
				Mk.sph(k, 0.022, Vector3(sx * (s.x / 2.0 - 0.006), yy, sz * (s.z / 2.0 - 0.006)), chrome, Vector3.ONE, 8)
			Mk.cyl(k, 0.04, 0.03, Vector3(sx * (s.x / 2.0 - 0.08), 0.045, sz * (s.z / 2.0 - 0.08)), rubber, Vector3(0, 0, 90), -1.0, 12)
			Mk.box(k, Vector3(0.07, 0.03, 0.07), Vector3(sx * (s.x / 2.0 - 0.08), 0.085, sz * (s.z / 2.0 - 0.08)), ss)
	for yy: float in [y0 + 0.012, y0 + s.y * 0.72, y0 + s.y - 0.012]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(s.x, 0.024, 0.01), Vector3(0, yy, sz * (s.z / 2.0 + 0.002)), alu)
		for sx: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.01, 0.024, s.z), Vector3(sx * (s.x / 2.0 + 0.002), yy, 0), alu)
	for lx: float in [-s.x * 0.28, s.x * 0.28]:
		Mk.box(k, Vector3(0.06, 0.07, 0.014), Vector3(lx, y0 + s.y * 0.72, -s.z / 2.0 - 0.006), chrome)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.012, 0.06, 0.14), Vector3(sx * (s.x / 2.0 + 0.004), y0 + s.y * 0.45, 0), dark)
		Mk.box(k, Vector3(0.02, 0.015, 0.1), Vector3(sx * (s.x / 2.0 + 0.012), y0 + s.y * 0.45, 0), chrome)
	Mk.box(k, Vector3(minf(0.3, s.x * 0.5), 0.05, 0.002), Vector3(0, y0 + s.y * 0.4, -s.z / 2.0 - 0.001), Mk.mat(Color("#ecebe4"), 0.7))
	_txt(k, label, Vector3(0, y0 + s.y * 0.4, -s.z / 2.0 - 0.003), minf(0.28, s.x * 0.46), 0.036, Color("#1c1d20"), null, false, PI)
	_blk(Vector3(s.x, s.y + y0, s.z), at + Vector3(0, (s.y + y0) / 2.0, 0), rad_to_deg(yaw))


## 줄 거는 자리 (플라이 레일): 잠금 레일과 기둥, 줄마다 잠금 손잡이 · 번호, 위로 올라가는 줄 두 가닥, 바닥 도르래 띠, 안내판
func _fly_rail(p: Node3D, z0: float, z1: float) -> void:
	var x := 9.5
	var steel := Mk.mat(Color("#2d2f33"), 0.45, 0.5)
	var rope := Mk.mat(Color("#b9a27a"), 0.85)
	_bx(p, x - 0.06, x + 0.06, F + 0.9, F + 1.0, z0, z1, steel)
	_bx(p, x - 0.066, x - 0.06, F + 0.915, F + 0.985, z0 + 0.05, z1 - 0.05, white)
	for zc: float in [z0 + 0.1, (z0 + z1) / 2.0, z1 - 0.1]:
		_bx(p, x - 0.03, x + 0.03, F, F + 0.9, zc - 0.03, zc + 0.03, steel)
	_bx(p, x + 0.08, x + 0.34, F, F + 0.14, z0, z1, steel)
	_bx(p, 9.96, 10.0, F + 0.2, 10.6, z0, z1, Mk.mat(Color("#232528"), 0.6, 0.3))
	var n := int((z1 - z0 - 0.1) / 0.3)
	for i in n:
		var z := z0 + 0.2 + i * 0.3
		Mk.box(p, Vector3(0.025, 0.14, 0.04), Vector3(x - 0.07, F + 1.06, z), red if i % 4 == 0 else black, Vector3(0, 0, 22))
		Mk.cyl(p, 0.02, 0.008, Vector3(x, F + 1.004, z), steel, Vector3.ZERO, -1.0, 10)
		_txt(p, str(i + 1), Vector3(x - 0.068, F + 0.95, z), 0.05, 0.04, ink, null, false, -PI / 2.0)
		for dx: float in [0.14, 0.24]:
			Mk.cyl(p, 0.009, 10.6 - F, Vector3(x + dx, (F + 10.6) / 2.0, z), rope, Vector3.ZERO, -1.0, 6)
	_notice(p, Vector3(9.96, F + 1.95, (z0 + z1) / 2.0), Vector3(-1, 0, 0), "줄 거는 자리", "무대 감독의 신호 없이\n줄을 풀지 마세요\n줄 번호는 막 순서예요", Color("#7a2a2a"), 0.32, 0.34)
	_blk(Vector3(0.44, 1.05, z1 - z0), Vector3(x + 0.16, F + 0.525, (z0 + z1) / 2.0))


## 무대 옆 파란 작업등 (벽에 집게로, 아래를 비춘다)
func _blue_lamp(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k := _on(p, at, n)
	Mk.box(k, Vector3(0.08, 0.06, 0.02), Vector3(0, 0, 0.01), black)
	Mk.box(k, Vector3(0.015, 0.015, 0.06), Vector3(0, 0, 0.04), black)
	var sh := Node3D.new()
	sh.position = Vector3(0, -0.02, 0.08)
	sh.rotation_degrees.x = -35.0
	k.add_child(sh)
	Mk.cyl(sh, 0.025, 0.08, Vector3.ZERO, black, Vector3.ZERO, 0.045, 14)
	Mk.cyl(sh, 0.04, 0.003, Vector3(0, -0.041, 0), Mk.glow(Color("#3f6dff"), 2.4), Vector3.ZERO, -1.0, 14)


## 텅 빈 대강당 무대: 표시 테이프와 앞 끝 흰 띠, 바닥 콘센트, 주름진 검은 다리막 · 위 가림막과 봉, 조명 봉 둘과 조명,
## 호리존트 조명과 아래 가림판, 무대 감독 책상, 줄 거는 자리, 장비 상자, 파란 작업등, 비상구 표시, 소화기
func _stage_big() -> void:
	var sg := _node()
	var ty := F + 0.0012
	_bx(sg, -10.0, 10.0, F - 0.004, ty, -3.055, -3.03, white)
	var tape := Mk.mat(Color("#f3f1ea"), 0.7)
	for z: float in [-3.4, -6.0, -9.0, -11.0]:
		_bx(sg, -0.06, 0.06, F, ty, z - 0.012, z + 0.012, tape)
		_bx(sg, -0.012, 0.012, F, ty, z - 0.06, z + 0.06, tape)
	var spikes := [[-3.5, -5.2, Color("#f2c14e")], [2.8, -7.4, Color("#4c9be8")], [-1.2, -9.6, Color("#e85d9a")], [4.6, -5.8, Color("#f2c14e")], [-4.8, -8.2, Color("#7bd389")]]
	for sp: Array in spikes:
		var sx := float(sp[0])
		var sz := float(sp[1])
		var sm := Mk.mat(sp[2], 0.6)
		_bx(sg, sx, sx + 0.1, F, ty, sz, sz + 0.022, sm)
		_bx(sg, sx, sx + 0.022, F, ty, sz, sz + 0.1, sm)
	for fp: Vector2 in [Vector2(-8.2, -5.2), Vector2(8.2, -5.2), Vector2(-8.2, -9.0), Vector2(8.2, -8.0)]:
		_bx(sg, fp.x - 0.18, fp.x + 0.18, F - 0.002, F + 0.006, fp.y - 0.12, fp.y + 0.12, ss)
		_bx(sg, fp.x - 0.16, fp.x + 0.16, F + 0.006, F + 0.007, fp.y - 0.003, fp.y + 0.003, dark)
		_bx(sg, fp.x - 0.06, fp.x + 0.06, F + 0.006, F + 0.008, fp.y + 0.05, fp.y + 0.09, dark)
	# 검은 다리막 (주름), 위 가림막, 막을 거는 봉과 위로 올라가는 줄
	var vel := Mk.fabric(Color("#101012")).duplicate() as StandardMaterial3D
	vel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leg: ArrayMesh = a._folds(7)
	var bord: ArrayMesh = a._folds(36)
	var steel := Mk.mat(Color("#3a3a3a"), 0.4, 0.6)
	for z: float in [-6.6, -8.8, -10.8]:
		for sx: float in [-1.0, 1.0]:
			Mk.part(sg, leg, Vector3(5.6 if sx > 0.0 else -6.8, F, z), vel, Vector3.ZERO, Vector3(1.2, 9.5 - F, 0.12))
		Mk.part(sg, bord, Vector3(-7.0, 8.0, z), vel, Vector3.ZERO, Vector3(14.0, 1.5, 0.08))
		Mk.cyl(sg, 0.024, 14.6, Vector3(0, 9.53, z), steel, Vector3(0, 0, 90), -1.0, 8)
		for lx: float in [-6.0, -2.0, 2.0, 6.0]:
			Mk.cyl(sg, 0.004, 1.4, Vector3(lx, 10.25, z), steel, Vector3.ZERO, -1.0, 6)
	# 조명 봉 둘: 앞은 프로파일과 워시를 번갈아 (무대 앞쪽), 뒤는 워시 (무대 가운데). 렌즈는 콘솔 밝기를 따른다
	var par: StandardMaterial3D = a._gm(Color("#fff0d0"), 2.0, a._glow_s)
	for e in 2:
		var z := -5.4 if e == 0 else -7.6
		Mk.cyl(sg, 0.03, 13.4, Vector3(0, 8.05, z), steel, Vector3(0, 0, 90), -1.0, 8)
		_bx(sg, -6.4, 6.4, 8.1, 8.22, z + 0.04, z + 0.14, dark)
		for k in 13:
			Mk.box(sg, Vector3(0.05, 0.05, 0.004), Vector3(-6.0 + k, 8.16, z + 0.142), black)
		for lx: float in [-6.4, -2.2, 2.2, 6.4]:
			Mk.cyl(sg, 0.004, 2.5, Vector3(lx, 9.33, z), steel, Vector3.ZERO, -1.0, 6)
		for k in 8:
			var lx := -5.6 + k * 1.6
			var at := Vector3(lx, 8.05, z)
			if e == 0 and k % 2 == 0:
				_profile(sg, at, Vector3(lx * 0.55, F + 1.5, -3.6), par, [Color(1.0, 0.78, 0.55, 0.35), Color(0.7, 0.82, 1.0, 0.35)][int(k / 2.0) % 2])
			elif e == 0:
				_wash(sg, at, Vector3(lx * 0.6, F + 1.4, -3.9), par)
			elif k == 1 or k == 6:
				_mover(sg, at, Vector3(lx * 0.5, F, -5.0), par)
			else:
				_wash(sg, at, Vector3(lx * 0.8, F + 1.2, -6.6), par)
	# 호리존트: 위 봉의 네모 조명 다섯, 아래 가림판
	Mk.cyl(sg, 0.03, 13.4, Vector3(0, 8.7, -10.3), steel, Vector3(0, 0, 90), -1.0, 8)
	for k in 5:
		_cyc_flood(sg, Vector3(-5.6 + k * 2.8, 8.7, -10.3), par)
	_bx(sg, -7.4, 7.4, F, F + 0.5, -11.32, -11.26, Mk.mat(Color("#151517"), 0.85), true)
	_bx(sg, -7.4, 7.4, F, F + 0.06, -11.5, -11.32, Mk.mat(Color("#151517"), 0.85))
	# 서쪽 날개: 무대 감독 책상, 장비 상자, 소화기 / 동쪽 날개: 줄 거는 자리, 장비 상자, 소화기
	_sm_desk(sg, Vector3(-8.0, F, -5.0), -PI / 2.0)
	_road_case(sg, Vector3(-8.8, F, -7.6), PI / 2.0, Vector3(1.0, 0.62, 0.6), "음향 1")
	_road_case(sg, Vector3(-8.75, F, -8.6), PI / 2.0, Vector3(0.8, 0.9, 0.6), "조명 예비")
	_fly_rail(sg, -8.9, -4.9)
	_road_case(sg, Vector3(8.3, F, -11.35), PI, Vector3(1.0, 0.7, 0.6), "무대 소품")
	_road_case(sg, Vector3(7.25, F, -11.35), PI, Vector3(0.7, 0.5, 0.55), "마이크")
	_ext_cab(sg, Vector3(-10.0, F, -8.0 - 1.0), Vector3(1, 0, 0))
	_ext_cab(sg, Vector3(10.0, F, -11.25), Vector3(-1, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_exit_sign(sg, Vector3(sx * 10.0, F + 2.55, -10.0), Vector3(-sx, 0, 0))
		for z: float in [-4.75, -9.1, -11.3]:
			_blue_lamp(sg, Vector3(sx * 10.0, F + 2.2, z), Vector3(-sx, 0, 0))
	a._om(Vector3(-8.8, F + 2.0, -8.0), 4.5, 0.35, Color(0.4, 0.5, 1.0))
	a._om(Vector3(8.8, F + 2.0, -8.0), 4.5, 0.35, Color(0.4, 0.5, 1.0))
	Mk.merge(sg)
