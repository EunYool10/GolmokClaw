class_name Upstairs
extends Node3D
## 2층 (1.7): the lounge by the window, the 놀이방 behind the old back wall (capsule corner,
## photo booth, prize counter, punch and rhythm machines) and the staff locker room beside it.
## Everything is placed in 2층's own frame: Floors.O2 + the local position.

## Backdrops of the photo booth: [background, pattern].
const BOOTH_BG := [["#f6c3d1", "#fff6f8"], ["#a9d8f5", "#ffffff"], ["#bfe8d6", "#a6dcc4"], ["#26325a", "#ffd65a"], ["#f7e2b4", "#f2d493"], ["#d6d2cb", "#d6d2cb"]]
## Whose locker each one is (for the prompt) and the name card on its door.
const LOCKER_WHO := ["내", "점장님", "주말 알바", "청소 도구", "정비 도구", "빈"]
const LOCKER_TAG := ["알바생", "점장", "주말 알바", "청소", "정비", ""]
const Lux := preload("res://scripts/lux.gd")

var fl: Floors
var caps: Array = []
var bag: Node3D
var gauge: Node3D
var punch_l: Label3D
var punch_best_l: Label3D
var rhythm_mat: StandardMaterial3D
var rhythm_btns: Array = []
var rhythm_best_l: Label3D
var booth_bg_mat: StandardMaterial3D
var booth_eye := Vector3.ZERO
var booth_aim := Vector3.ZERO
var punch_lamp: OmniLight3D
var booth_print: MeshInstance3D
var booth_print_mat: StandardMaterial3D
var stool_top := Vector3.ZERO
var big_root: Node3D
var badge_root: Node3D
var badge_items: Array = []
var fig_root: Node3D
var fig_items: Array = []
var lockers: Array = []
var vend_out: MeshInstance3D
var vend_flap: Node3D
var _vend_tw: Tween
var _bg_tex: Array = []


static func P(v: Vector3) -> Vector3:
	return Floors.O2 + v


## 1.24.1: 처음 지을 때 놓고 다시 건드리지 않는 조각은 여기 모았다가 한 메쉬로 합친다 (2층을 덜 그리게)
var _st: Node3D


func build() -> void:
	_st = Node3D.new()
	add_child(_st)
	_hall()
	_capsule_corner()
	_booth()
	_counter()
	_punch()
	_rhythm()
	_locker_room()
	_lounge()
	_ceiling()
	Mk.merge(_st)
	refresh()


func refresh() -> void:
	refresh_big()
	_refresh_badges()
	_refresh_figs()
	_lucky_show()


# --- 놀이방 shell -------------------------------------------------------------------------

func _hall() -> void:
	var wall := Lux.plaster(Color("#2f4a45"))
	Mk.box(_st, Vector3(0.1, 2.8, 6.05), P(Vector3(-2.65, 1.4, -5.475)), wall)
	Mk.box(_st, Vector3(5.4, 2.8, 0.1), P(Vector3(0, 1.4, -8.5)), wall)
	Mk.box(_st, Vector3(0.1, 2.8, 1.9), P(Vector3(2.65, 1.4, -7.55)), wall)
	Mk.box(_st, Vector3(0.1, 2.8, 3.35), P(Vector3(2.65, 1.4, -4.125)), wall)
	Mk.box(_st, Vector3(0.1, 0.75, 0.8), P(Vector3(2.65, 2.425, -6.2)), wall)
	# 1.25.0: 흰 우물 천장, 참나무 헤링본 바닥, 호두나무 판벽 (기계 · 사진관 · 경품 벽 · 소화전함 · 문 뒤는 비운다)
	Mk.box(_st, Vector3(5.4, 0.06, 6.05), P(Vector3(0, 2.83, -5.475)), Lux.plaster(Color("#efebe3")))
	var flm := Floors._surf("floor_herring", 0.9, 0.42, "floor_herring_n", 0.6, "floor_herring_r", Color("#d6c0a4"), 0.35)
	Mk.box(_st, Vector3(5.2, 0.02, 5.9), P(Vector3(0, -0.01, -5.45)), flm)
	Mk.box(_st, Vector3(1.1, 0.02, 0.1), P(Vector3(-1.9, -0.01, -2.45)), flm)
	for w: Array in [[Vector3(-2.6, 0, -2.5), Vector3(-2.46, 0, -2.5), Vector3.FORWARD], [Vector3(-1.34, 0, -2.5), Vector3(-0.14, 0, -2.5), Vector3.FORWARD],
			[Vector3(0.74, 0, -2.5), Vector3(2.6, 0, -2.5), Vector3.FORWARD],
			[Vector3(2.6, 0, -2.545), Vector3(2.6, 0, -3.0), Vector3.LEFT], [Vector3(2.6, 0, -3.9), Vector3(2.6, 0, -4.4), Vector3.LEFT],
			[Vector3(2.6, 0, -5.3), Vector3(2.6, 0, -5.75), Vector3.LEFT], [Vector3(2.6, 0, -6.65), Vector3(2.6, 0, -8.405), Vector3.LEFT],
			[Vector3(1.17, 0, -8.45), Vector3(2.6, 0, -8.45), Vector3.BACK],
			[Vector3(-2.6, 0, -2.545), Vector3(-2.6, 0, -3.0), Vector3.RIGHT], [Vector3(-2.6, 0, -5.25), Vector3(-2.6, 0, -7.0), Vector3.RIGHT]]:
		Lux.wainscot(_st, P(w[0]), P(w[1]), w[2], 0.86, (w[0] as Vector3).distance_to(w[1]) > 0.5)
	Mk.probe(self, P(Vector3(0, 1.45, -5.45)), Vector3(5.2, 2.9, 6.0))
	fl._block(Vector3(0.2, 3.0, 6.2), P(Vector3(-2.7, 1.5, -5.45)))
	fl._block(Vector3(5.6, 3.0, 0.2), P(Vector3(0, 1.5, -8.55)))
	fl._block(Vector3(0.2, 3.0, 2.0), P(Vector3(2.7, 1.5, -7.6)))
	fl._block(Vector3(0.2, 3.0, 3.4), P(Vector3(2.7, 1.5, -4.1)))


# --- 캡슐 뽑기 코너 (left wall, facing the room) ----------------------------------------------

func _capsule_corner() -> void:
	var series := [["keys", "열쇠고리", 2, "#d8453f"], ["badges", "배지", 2, "#3a78c9"], ["figures", "작은 피규어", 3, "#2f9a6a"]]
	for i in 3:
		var cp := Capsule.new()
		cp.series = series[i][0]
		cp.title = series[i][1]
		cp.price = series[i][2]
		cp.body = Color(series[i][3])
		cp.position = P(Vector3(-2.33, 0, -3.3 - 0.6 * i))
		cp.rotation_degrees.y = 90.0
		add_child(cp)
		cp.build()
		caps.append(cp)
		fl._block(Vector3(0.5, 1.6, 0.56), cp.position + Vector3(0, 0.8, 0))
		fl._usable("cap:%d" % i, Vector3(0.12, 0.9, 0.5), cp.position + Vector3(0.22, 0.6, 0))
	# the corner's name on the wall
	Mk.box(_st, Vector3(0.02, 0.26, 1.7), P(Vector3(-2.59, 2.08, -3.9)), Mk.mat(Color("#d8453f"), 0.5))
	var t := fl._text(self, "캡슐 뽑기 코너", P(Vector3(-2.578, 2.08, -3.9)), 150, Color("#fff7ea"), Mk.font_pen, 0.0006, 90.0)
	t.modulate = Color("#fff7ea")
	# a bin for empty capsules: a white body on a dark plinth, a window in front showing the empty
	# halves inside, a blue lid with a round mouth, and its label
	var bx := P(Vector3(-2.4, 0, -5.02))
	var bw := Mk.mat(Color("#eeece6"), 0.45)
	var blue := Mk.mat(Color("#3a78c9"), 0.45)
	Mk.box(_st, Vector3(0.3, 0.03, 0.38), bx + Vector3(0, 0.015, 0), Mk.mat(Color("#2a2c31"), 0.7))
	Mk.soft(_st, Vector3(0.22, 0.6, 0.4), bx + Vector3(-0.06, 0.33, 0), bw, 0.02)
	Mk.box(_st, Vector3(0.1, 0.23, 0.4), bx + Vector3(0.1, 0.515, 0), bw)
	Mk.box(_st, Vector3(0.1, 0.06, 0.4), bx + Vector3(0.1, 0.06, 0), bw)
	for sz in [-1.0, 1.0]:
		Mk.box(_st, Vector3(0.1, 0.31, 0.06), bx + Vector3(0.1, 0.245, sz * 0.17), bw)
	Mk.box(_st, Vector3(0.004, 0.31, 0.28), bx + Vector3(0.052, 0.245, 0), Mk.mat(Color("#c9cdd1"), 0.7))
	var crng := RandomNumberGenerator.new()
	crng.seed = 77
	var pastel := ["#f6c3d1", "#a9d8f5", "#bfe8d6", "#fff1a8", "#d9c8f2", "#ffd0a8"]
	for k in 14:
		var cp2 := bx + Vector3(crng.randf_range(0.075, 0.125), 0.11 + crng.randf_range(0.0, 0.07) + (0.04 if k > 8 else 0.0), crng.randf_range(-0.11, 0.11))
		var half := Mk.sph(self, 0.028, cp2, Mk.mat(Color(pastel[k % pastel.size()]), 0.35), Vector3(1, 0.55, 1), 14)
		half.rotation_degrees = Vector3(crng.randf_range(-60, 60), crng.randf_range(0, 180), crng.randf_range(-60, 60))
	Mk.box(_st, Vector3(0.004, 0.31, 0.28), bx + Vector3(0.152, 0.245, 0), Mk.glass(Color(0.85, 0.92, 1.0, 0.22)))
	Mk.soft(_st, Vector3(0.36, 0.05, 0.43), bx + Vector3(0, 0.655, 0), blue, 0.02)
	Mk.cyl(_st, 0.08, 0.012, bx + Vector3(0.02, 0.684, 0), Mk.mat(Color("#2f62a8"), 0.4), Vector3.ZERO, -1.0, 28)
	Mk.cyl(_st, 0.064, 0.004, bx + Vector3(0.02, 0.6905, 0), Mk.mat(Color("#0e0f11"), 0.9), Vector3.ZERO, -1.0, 24)
	Mk.box(_st, Vector3(0.003, 0.09, 0.32), bx + Vector3(0.1515, 0.53, 0), Mk.mat(Color("#3a78c9"), 0.5))
	var bl := fl._text(self, "빈 캡슐 수거함", bx + Vector3(0.154, 0.53, 0), 56, Color("#ffffff"), Mk.font_b, 0.0006, 90.0, false)
	bl.modulate = Color("#ffffff")
	Mk.box(_st, Vector3(0.01, 0.1, 0.32), P(Vector3(-2.585, 0.95, -5.02)), Mk.mat(Color("#fbfaf6"), 0.9))
	fl._text(self, "빈 캡슐은 여기에", P(Vector3(-2.579, 0.95, -5.02)), 48, Color("#2b2723"), Mk.font_b, 0.0005, 90.0)
	fl._block(Vector3(0.36, 0.7, 0.43), P(Vector3(-2.4, 0.35, -5.02)))
	# cork board of badges
	Mk.box(_st, Vector3(0.03, 0.62, 0.9), P(Vector3(-2.585, 1.45, -5.62)), Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(_st, Vector3(0.01, 0.56, 0.84), P(Vector3(-2.565, 1.45, -5.62)), Mk.tex_mat(Mk.dots(Color("#c9a675"), Color("#bb9663"), 128), 0.95, Vector3(7, 5, 1)))
	Mk.box(_st, Vector3(0.004, 0.09, 0.3), P(Vector3(-2.558, 1.82, -5.62)), Mk.mat(Color("#fbfaf6"), 0.95))
	fl._text(self, "배지", P(Vector3(-2.555, 1.825, -5.62)), 90, Color("#2b2723"), Mk.font_pen, 0.0006, 90.0)
	badge_root = Node3D.new()
	add_child(badge_root)
	fl._usable("badges", Vector3(0.1, 0.62, 0.9), P(Vector3(-2.52, 1.45, -5.62)))
	# glass showcase of figures by the prize counter: white base with doors, aluminium frame, mirror
	# back, a glass shelf, two sliding fronts with a lock and a light strip under the top
	var c := P(Vector3(1.75, 0, -8.17))
	var lam := Mk.mat(Color("#efece6"), 0.5)
	var alu := Mk.mat(Color("#c3c7cc"), 0.3, 0.75)
	var gl := Mk.glass(Color(0.85, 0.93, 1.0, 0.1))
	Mk.box(_st, Vector3(0.78, 0.06, 0.36), c + Vector3(0, 0.03, 0), Mk.mat(Color("#2a2c31"), 0.6))
	Mk.box(_st, Vector3(0.8, 0.68, 0.4), c + Vector3(0, 0.4, 0), lam)
	Mk.box(_st, Vector3(0.004, 0.6, 0.002), c + Vector3(0, 0.38, 0.201), Mk.mat(Color("#cfcac0"), 0.6))
	for sx in [-0.06, 0.06]:
		Mk.box(_st, Vector3(0.012, 0.08, 0.012), c + Vector3(sx, 0.36, 0.206), alu)
	Mk.box(_st, Vector3(0.8, 0.012, 0.4), c + Vector3(0, 0.746, 0), alu)
	Mk.box(_st, Vector3(0.76, 0.006, 0.36), c + Vector3(0, 0.755, 0), Mk.fabric(Color("#2a2d3a")))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.box(_st, Vector3(0.02, 0.96, 0.02), c + Vector3(sx * 0.39, 1.23, sz * 0.19), alu)
	Mk.box(_st, Vector3(0.8, 0.04, 0.4), c + Vector3(0, 1.73, 0), lam)
	Mk.box(_st, Vector3(0.8, 0.012, 0.4), c + Vector3(0, 1.704, 0), alu)
	Mk.box(_st, Vector3(0.72, 0.008, 0.02), c + Vector3(0, 1.694, 0.12), Mk.glow(Color("#fff3df"), 2.4))
	var cl := OmniLight3D.new()
	cl.position = c + Vector3(0, 1.55, 0.05)
	cl.omni_range = 1.1
	cl.light_energy = 0.35
	cl.light_color = Color(1.0, 0.95, 0.88)
	add_child(cl)
	Mk.box(_st, Vector3(0.76, 0.94, 0.004), c + Vector3(0, 1.225, -0.188), Mk.mat(Color("#c9d6dc"), 0.05, 0.9))
	Mirror.make(self, Vector2(0.76, 0.94), c + Vector3(0, 1.225, -0.1855))
	Mk.box(_st, Vector3(0.74, 0.01, 0.34), c + Vector3(0, 1.2, 0), Mk.glass(Color(0.85, 0.93, 1.0, 0.25)))
	Mk.box(_st, Vector3(0.74, 0.012, 0.006), c + Vector3(0, 1.2, 0.17), alu)
	for sx in [-1.0, 1.0]:
		Mk.box(_st, Vector3(0.004, 0.94, 0.36), c + Vector3(sx * 0.388, 1.225, 0), gl)
	Mk.box(_st, Vector3(0.39, 0.94, 0.004), c + Vector3(-0.185, 1.225, 0.192), gl)
	Mk.box(_st, Vector3(0.39, 0.94, 0.004), c + Vector3(0.185, 1.225, 0.198), gl)
	Mk.box(_st, Vector3(0.01, 0.94, 0.012), c + Vector3(0.0, 1.225, 0.196), alu)
	Mk.cyl(_st, 0.008, 0.01, c + Vector3(0, 0.8, 0.205), Mk.chrome(), Vector3(90, 0, 0), -1.0, 12)
	Mk.box(_st, Vector3(0.36, 0.07, 0.004), c + Vector3(0, 0.62, 0.202), Mk.mat(Color("#fbfaf6"), 0.95))
	fl._text(self, "작은 피규어", c + Vector3(0, 0.62, 0.2045), 70, Color("#2b2723"), Mk.font_pen, 0.0006)
	fig_root = Node3D.new()
	add_child(fig_root)
	fl._block(Vector3(0.84, 1.8, 0.44), c + Vector3(0, 0.9, 0))
	fl._usable("figures", Vector3(0.8, 0.9, 0.1), c + Vector3(0, 1.22, 0.25))


func _refresh_badges() -> void:
	for ch in badge_root.get_children():
		badge_root.remove_child(ch)
		ch.queue_free()
	badge_items.clear()
	var list := Plush.in_set("badges")
	for i in list.size():
		var tp: Dictionary = list[i]
		var p := P(Vector3(-2.556, 1.58 - int(i / 5.0) * 0.26, -5.62 - 0.32 + (i % 5) * 0.16))
		var v := Plush.visual(tp)
		badge_root.add_child(v)
		v.rotation_degrees.y = 90.0
		v.position = p - Vector3(0, 0.04, 0)
		if int(Save.data.owned.get(tp.id, 0)) <= 0:
			Plush.silhouette(v)
		badge_items.append([tp, p - Vector3(0, 0.055, 0)])


func _refresh_figs() -> void:
	for ch in fig_root.get_children():
		fig_root.remove_child(ch)
		ch.queue_free()
	fig_items.clear()
	var list := Plush.in_set("figures")
	for i in list.size():
		var tp: Dictionary = list[i]
		var p := P(Vector3(1.75 - 0.3 + (i % 5) * 0.15, [0.76, 1.206][int(i / 5.0)], -8.17))
		var v := Plush.visual(tp)
		fig_root.add_child(v)
		v.rotation_degrees.y = (i % 5 - 2) * 6.0
		v.position = p + Vector3(0, 0.05, 0)
		if int(Save.data.owned.get(tp.id, 0)) <= 0:
			Plush.silhouette(v)
		fig_items.append([tp, p + Vector3(0, 0.02, 0)])


# --- 사진 부스 (back left corner; the opening faces the room) -----------------------------------

## A surface turned round the y axis. prof: [radius, y] from top to bottom.
static func _lathe(parent: Node3D, prof: Array, m: Material, seg := 28) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		for k in seg:
			var q: Array = []
			for c in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a := TAU * float(c[1] % seg) / seg
				q.append(Vector3(cos(a) * float(prof[c[0]][0]), float(prof[c[0]][1]), sin(a) * float(prof[c[0]][0])))
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.add_vertex(v)
	st.generate_normals()
	return Mk.part(parent, st.commit(), Vector3.ZERO, _two_sided(m))


## A board t thick across x, cut to an outline given as (z, y).
static func _board(parent: Node3D, poly: PackedVector2Array, x: float, t: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tri := Geometry2D.triangulate_polygon(poly)
	for sx in [-0.5, 0.5]:
		for i in tri:
			st.add_vertex(Vector3(x + sx * t, poly[i].y, poly[i].x))
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var q := [Vector3(x - t / 2.0, a.y, a.x), Vector3(x + t / 2.0, a.y, a.x), Vector3(x + t / 2.0, b.y, b.x), Vector3(x - t / 2.0, b.y, b.x)]
		for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
			st.add_vertex(v)
	st.generate_normals()
	return Mk.part(parent, st.commit(), Vector3.ZERO, _two_sided(m))


static func _two_sided(m: Material) -> Material:
	var d := m.duplicate() as StandardMaterial3D
	d.cull_mode = BaseMaterial3D.CULL_DISABLED
	return d


## A hanging curtain: w wide from the parent's x 0 to the right, h down from y 0, in n folds.
static func _curtain(parent: Node3D, pos: Vector3, w: float, h: float, n: int, amp: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := n * 10
	var pt := func(i: int, j: int) -> Vector3:
		var u := float(i) / cols
		var v := float(j) / 8.0
		var ph := TAU * n * u
		return Vector3(u * w + sin(ph * 2.0) * 0.004 * v, -v * h, sin(ph) * amp * (0.55 + 0.45 * v) + sin(u * 7.0 + v * 2.0) * 0.004)
	for j in 8:
		for i in cols:
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.add_vertex(pt.call(c[0], c[1]))
	st.generate_normals()
	return Mk.part(parent, st.commit(), pos, _two_sided(m))


## 1.21.0: 골목 네컷. A rounded ivory booth: a lit name board over the front, a curtained way in on the
## left with the bench and the paper backdrop, and on the right the machine with sample strips outside,
## the slot the photos come out of, and inside the lens in its ring light under the touch screen.
func _booth() -> void:
	var ivory := Mk.mat(Color("#efe8da"), 0.42)
	var coral := Mk.mat(Color("#e2604f"), 0.45)
	var dark := Mk.mat(Color("#1f2125"), 0.5)
	var chr := Mk.chrome()
	var warm := Mk.glow(Color("#fff1d8"), 1.5)
	var ink := Color("#2b2723")
	var c := P(Vector3(-1.88, 0, -7.72))
	# shell
	Mk.soft(_st, Vector3(1.36, 2.2, 0.05), c + Vector3(0, 1.1, -0.675), ivory, 0.018)
	Mk.soft(_st, Vector3(0.05, 2.2, 1.4), c + Vector3(-0.655, 1.1, 0), ivory, 0.018)
	Mk.soft(_st, Vector3(0.05, 2.2, 1.4), c + Vector3(0.655, 1.1, 0), ivory, 0.018)
	Mk.soft(_st, Vector3(1.36, 0.06, 1.4), c + Vector3(0, 2.19, 0), ivory, 0.02)
	Mk.soft(_st, Vector3(0.44, 1.84, 0.05), c + Vector3(0.46, 0.92, 0.675), ivory, 0.014)
	Mk.soft(_st, Vector3(0.08, 1.84, 0.05), c + Vector3(-0.64, 0.92, 0.675), ivory, 0.014)
	Mk.soft(_st, Vector3(1.36, 0.4, 0.06), c + Vector3(0, 2.0, 0.675), coral, 0.016)
	Mk.box(_st, Vector3(0.44, 0.07, 0.006), c + Vector3(0.46, 0.045, 0.702), dark)
	Mk.box(_st, Vector3(0.004, 0.07, 1.36), c + Vector3(0.682, 0.045, 0), dark)
	Mk.box(_st, Vector3(0.004, 1.76, 0.1), c + Vector3(0.6815, 0.92, 0.52), coral)
	# name board
	Mk.soft(_st, Vector3(1.22, 0.27, 0.03), c + Vector3(0, 2.0, 0.715), Mk.glow(Color("#fff6e6"), 1.0), 0.012)
	for k in 4:
		Mk.box(_st, Vector3(0.068, 0.068, 0.004), c + Vector3(-0.475 + (k % 2) * 0.082, 2.041 - int(k / 2.0) * 0.082, 0.733), Mk.mat([Color("#e2604f"), Color("#2b2723"), Color("#2b2723"), Color("#e2604f")][k], 0.5))
	fl._text(self, "골목 네컷", c + Vector3(0.08, 2.005, 0.734), 210, Color("#e2604f"), Mk.font_pen, 0.00095, 0.0, false).modulate = Color("#e2604f")
	# a warm line of light round the way in, the rail and the curtain drawn half across
	for x in [-0.596, 0.236]:
		Mk.box(_st, Vector3(0.01, 1.78, 0.01), c + Vector3(x, 0.9, 0.698), warm)
	Mk.box(_st, Vector3(0.842, 0.01, 0.01), c + Vector3(-0.18, 1.793, 0.698), warm)
	Mk.cyl(_st, 0.008, 0.84, c + Vector3(-0.18, 1.76, 0.63), chr, Vector3(0, 0, 90))
	_curtain(self, c + Vector3(-0.17, 1.742, 0.63), 0.39, 1.2, 6, 0.02, Mk.fabric(Color("#49608c")))
	for k in 7:
		Mk.cyl(_st, 0.014, 0.004, c + Vector3(-0.16 + k * 0.062, 1.757, 0.63), chr, Vector3(0, 0, 90), -1.0, 14)
	# paper backdrop off its roll, the bench, the floor
	booth_bg_mat = StandardMaterial3D.new()
	booth_bg_mat.roughness = 0.9
	booth_bg_mat.uv1_scale = Vector3(4.8, 3.97, 1)  # 무늬 한 장이 가로세로 같은 크기(0.78m)로
	set_backdrop(0)
	Mk.box(_st, Vector3(0.008, 1.55, 1.25), c + Vector3(-0.6, 1.25, 0), booth_bg_mat)
	Mk.cyl(_st, 0.04, 1.27, c + Vector3(-0.585, 2.04, 0), Mk.mat(Color("#f4f1ea"), 0.8), Vector3(90, 0, 0), -1.0, 24)
	for z in [-0.636, 0.636]:
		Mk.cyl(_st, 0.016, 0.03, c + Vector3(-0.585, 2.04, z), dark, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(_st, Vector3(0.86, 0.008, 1.3), c + Vector3(-0.2, 0.004, 0), Mk.mat(Color("#34363c"), 0.95))
	Mk.soft(_st, Vector3(0.42, 0.43, 1.26), c + Vector3(-0.41, 0.215, 0), Mk.mat(Color("#d9cfbd"), 0.6), 0.012)
	Mk.soft(_st, Vector3(0.45, 0.07, 1.26), c + Vector3(-0.395, 0.465, 0), Mk.fabric(Color("#e6ded0")), 0.03, Vector3.ZERO, 0.006)
	stool_top = c + Vector3(-0.36, 0.5, 0)
	booth_eye = c + Vector3(0.66, 0.87, 0)
	booth_aim = c + Vector3(-0.36, 0.79, 0)
	# the machine's inner face: touch screen, lens, lamps, coins, speaker
	Mk.soft(_st, Vector3(0.05, 2.1, 1.3), c + Vector3(0.225, 1.06, 0), Mk.mat(Color("#f5f1e8"), 0.45), 0.012)
	Mk.soft(_st, Vector3(0.024, 0.38, 0.56), c + Vector3(0.194, 1.44, 0), dark, 0.01)
	Mk.box(_st, Vector3(0.004, 0.33, 0.5), c + Vector3(0.181, 1.44, 0), Mk.glow(Color("#fbfaf7"), 0.55))
	fl._text(self, "골목 네컷", c + Vector3(0.1785, 1.5, 0), 120, Color("#e2604f"), Mk.font_pen, 0.0006, -90.0, false).modulate = Color("#e2604f")
	fl._text(self, "화면을 눌러 시작해 주세요", c + Vector3(0.1785, 1.39, 0), 46, ink, Mk.font_b, 0.0005, -90.0, false).modulate = ink
	fl._text(self, "코인 2개", c + Vector3(0.1785, 1.335, 0), 40, ink, Mk.font_r, 0.0005, -90.0, false).modulate = Color("#8b857c")
	Mk.cyl(_st, 0.085, 0.016, c + Vector3(0.194, 0.93, 0), dark, Vector3(0, 0, 90), -1.0, 36)
	Mk.cyl(_st, 0.05, 0.006, c + Vector3(0.184, 0.93, 0), Mk.mat(Color("#0a0b0f"), 0.06, 0.5), Vector3(0, 0, 90), -1.0, 30)
	Mk.cyl(_st, 0.024, 0.004, c + Vector3(0.18, 0.93, 0), Mk.mat(Color("#27314d"), 0.05, 0.7), Vector3(0, 0, 90), -1.0, 24)
	var ring: Array = []
	for k in 36:
		var ra := TAU * k / 36.0
		ring.append(c + Vector3(0.192, 0.93 + sin(ra) * 0.115, cos(ra) * 0.115))
	Mk.tube(_st, ring, 0.01, Mk.glow(Color("#fff8ee"), 1.8), true)
	fl._text(self, "여기를 봐 주세요", c + Vector3(0.198, 0.765, 0), 36, ink, Mk.font_b, 0.0005, -90.0).modulate = Color("#8b857c")
	for sz in [-1.0, 1.0]:
		Mk.soft(_st, Vector3(0.024, 1.2, 0.17), c + Vector3(0.192, 1.22, sz * 0.5), Mk.mat(Color("#dcd5c8"), 0.5), 0.01)
		Mk.box(_st, Vector3(0.004, 1.14, 0.125), c + Vector3(0.179, 1.22, sz * 0.5), Mk.glow(Color("#fff6ea"), 1.25))
	Mk.soft(_st, Vector3(0.012, 0.17, 0.13), c + Vector3(0.196, 0.5, 0.36), chr, 0.006)
	Mk.box(_st, Vector3(0.003, 0.05, 0.007), c + Vector3(0.189, 0.53, 0.36), dark)
	Mk.box(_st, Vector3(0.003, 0.034, 0.07), c + Vector3(0.189, 0.45, 0.36), dark)
	for k in 5:
		Mk.box(_st, Vector3(0.003, 0.006, 0.16), c + Vector3(0.1985, 0.45 + k * 0.022, -0.36), dark)
	Mk.box(_st, Vector3(0.6, 0.02, 1.0), c + Vector3(-0.2, 2.155, 0), Mk.glow(Color("#fff6ea"), 0.9))
	fl._light(c + Vector3(-0.06, 1.55, 0), 2.1, 0.85, Color(1.0, 0.97, 0.94))
	fl._light(c + Vector3(0.1, 1.8, 1.15), 1.7, 0.55, Color(1.0, 0.95, 0.86))
	# a mirror and two things to wear on the back wall
	Mk.box(_st, Vector3(0.3, 0.46, 0.004), c + Vector3(-0.33, 1.42, -0.648), Mk.mat(Color("#8a5f3c"), 0.6))
	Mk.box(_st, Vector3(0.27, 0.43, 0.004), c + Vector3(-0.33, 1.42, -0.645), Mk.mat(Color("#d7dde2"), 0.04, 0.95))
	Mirror.make(self, Vector2(0.27, 0.43), c + Vector3(-0.33, 1.42, -0.6425))
	Mk.cyl(_st, 0.007, 0.28, c + Vector3(0.0, 1.6, -0.62), chr, Vector3(0, 0, 90), -1.0, 10)
	for hx in [-0.13, 0.13]:
		Mk.cyl(_st, 0.005, 0.03, c + Vector3(hx, 1.6, -0.636), chr, Vector3(90, 0, 0), -1.0, 8)
	var band: Array = []
	for k in 13:
		var ba := PI * k / 12.0
		band.append(c + Vector3(-0.065 + cos(ba) * 0.055, 1.54 + sin(ba) * 0.066, -0.62))
	Mk.tube(_st, band, 0.006, Mk.mat(Color("#f29bb4"), 0.5))
	for ex in [-0.026, 0.026]:
		Mk.sph(_st, 0.034, c + Vector3(-0.065 + ex, 1.637, -0.62), Mk.fabric(Color("#f6f2ee")), Vector3(0.42, 1.0, 0.3), 14)
	for gx in [-0.03, 0.03]:
		var lensr: Array = []
		for k in 16:
			var ga := TAU * k / 16.0
			lensr.append(c + Vector3(0.07 + gx + cos(ga) * 0.025, 1.5 + sin(ga) * 0.025, -0.62))
		Mk.tube(_st, lensr, 0.005, Mk.mat(Color("#141518"), 0.4), true)
	Mk.box(_st, Vector3(0.012, 0.006, 0.006), c + Vector3(0.07, 1.505, -0.62), Mk.mat(Color("#141518"), 0.4))
	Mk.tube(_st, [c + Vector3(0.07, 1.53, -0.62), c + Vector3(0.07, 1.6, -0.62)], 0.0016, Mk.mat(Color("#141518"), 0.4))
	# outside, right: real strips from the booth under a frame, how it works, the slot and the service door
	Mk.soft(_st, Vector3(0.392, 0.47, 0.012), c + Vector3(0.46, 1.47, 0.704), Mk.mat(Color("#fbfaf6"), 0.55), 0.006)
	for k in 3:
		var strip: Material
		var pth := "res://assets/booth/s%d.png" % (k + 1)
		if ResourceLoader.exists(pth):
			strip = Mk.tex_mat(load(pth), 0.4)
		else:
			strip = Mk.mat([Color("#f9d3dc"), Color("#bfe0f4"), Color("#222c4d")][k], 0.5)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.112, 0.346)
		var mi := Mk.part(self, qm, c + Vector3(0.338 + k * 0.122, 1.452, 0.7125), strip)
		mi.rotation_degrees.z = [1.4, -0.8, 1.0][k]
	fl._text(self, "이렇게 나와요", c + Vector3(0.46, 1.664, 0.711), 40, ink, Mk.font_pen, 0.0007).modulate = Color("#8b857c")
	fl._text(self, "여섯 장 찍고 네 장 고르기", c + Vector3(0.46, 1.165, 0.7005), 54, ink, Mk.font_b, 0.0005).modulate = ink
	fl._text(self, "코인 2개", c + Vector3(0.46, 1.115, 0.7005), 54, ink, Mk.font_b, 0.0005).modulate = Color("#e2604f")
	Mk.soft(_st, Vector3(0.26, 0.15, 0.014), c + Vector3(0.46, 0.94, 0.704), Mk.mat(Color("#d9cfbd"), 0.5), 0.006)
	Mk.box(_st, Vector3(0.2, 0.075, 0.006), c + Vector3(0.46, 0.94, 0.7105), dark)
	Mk.box(_st, Vector3(0.2, 0.004, 0.004), c + Vector3(0.46, 0.976, 0.714), warm)
	Mk.soft(_st, Vector3(0.22, 0.012, 0.06), c + Vector3(0.46, 0.885, 0.735), chr, 0.005)
	Mk.box(_st, Vector3(0.22, 0.02, 0.006), c + Vector3(0.46, 0.897, 0.763), chr)
	fl._text(self, "사진 나오는 곳", c + Vector3(0.46, 0.998, 0.712), 34, ink, Mk.font_b, 0.0005).modulate = Color("#6f675c")
	for q in [[Vector3(0.36, 0.003, 0.002), Vector3(0.46, 0.76, 0.7005)], [Vector3(0.36, 0.003, 0.002), Vector3(0.46, 0.14, 0.7005)], [Vector3(0.003, 0.62, 0.002), Vector3(0.28, 0.45, 0.7005)], [Vector3(0.003, 0.62, 0.002), Vector3(0.64, 0.45, 0.7005)]]:
		Mk.box(_st, q[0], c + q[1], Mk.mat(Color("#b5ab99"), 0.6))
	Mk.cyl(_st, 0.011, 0.008, c + Vector3(0.605, 0.47, 0.703), chr, Vector3(90, 0, 0), -1.0, 16)
	for k in 6:
		Mk.box(_st, Vector3(0.2, 0.007, 0.003), c + Vector3(0.46, 0.2 + k * 0.022, 0.7005), Mk.mat(Color("#8f8676"), 0.7))
	booth_print_mat = StandardMaterial3D.new()
	booth_print_mat.roughness = 0.45
	booth_print = Mk.part(self, QuadMesh.new(), c + Vector3(0.46, 0.97, 0.74), booth_print_mat, Vector3(-8, 0, 0))
	booth_print.visible = false
	fl._block(Vector3(1.38, 2.2, 1.42), c + Vector3(0, 1.1, 0))
	fl._usable("booth", Vector3(1.3, 1.7, 0.1), c + Vector3(0, 0.95, 0.73))


func backdrops() -> Array:
	if _bg_tex.is_empty():
		for k in BOOTH_BG.size():
			_bg_tex.append(ImageTexture.create_from_image(_backdrop_img(k)))
	return _bg_tex


func set_backdrop(i: int) -> void:
	booth_bg_mat.albedo_texture = backdrops()[i]


func _backdrop_img(k: int) -> Image:
	var bg := Color(BOOTH_BG[k][0])
	var fg := Color(BOOTH_BG[k][1])
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(bg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + k
	match k:
		0:
			for gy in 6:
				for gx in 6:
					_disc(img, Vector2i(gx * 44 + (22 if gy % 2 == 1 else 0) + 10, gy * 44 + 20), 8, fg)
		1:
			for n in 6:
				var cx := rng.randi_range(20, 236)
				var cy := rng.randi_range(20, 236)
				for b in 4:
					_disc(img, Vector2i(cx + b * 13 - 20, cy + (6 if b % 2 == 0 else -4)), 14, fg)
		2:
			for gy in 8:
				for gx in 8:
					if (gx + gy) % 2 == 0:
						img.fill_rect(Rect2i(gx * 32, gy * 32, 32, 32), fg)
		3:
			for n in 70:
				_disc(img, Vector2i(rng.randi_range(0, 255), rng.randi_range(0, 255)), rng.randi_range(1, 3), fg)
		4:
			for gx in 4:
				img.fill_rect(Rect2i(gx * 64, 0, 32, 256), fg)
	img.resize(512, 512, Image.INTERPOLATE_CUBIC)
	img.generate_mipmaps()
	return img


static func _disc(img: Image, c: Vector2i, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var x := posmod(c.x + dx, img.get_width())
				var y := posmod(c.y + dy, img.get_height())
				img.set_pixel(x, y, col)


## The printed photo slides out of the slot beside the booth.
func show_print(img: Image) -> void:
	var small := img.duplicate() as Image
	small.resize(int(440.0 * img.get_width() / img.get_height()), 440, Image.INTERPOLATE_BILINEAR)
	booth_print_mat.albedo_texture = ImageTexture.create_from_image(small)
	var h := 0.2 if img.get_height() > img.get_width() else 0.11
	(booth_print.mesh as QuadMesh).size = Vector2(h * img.get_width() / img.get_height(), h)
	booth_print.position = P(Vector3(-1.88, 0, -7.72)) + Vector3(0.46, 0.892 + h / 2.0, 0.742)
	booth_print.visible = true


# --- 경품 교환소 (counter in the middle, big plushes on the shelf behind) -------------------------

func _counter() -> void:
	var wood := Mk.mat(Color("#8a5f3c"), 0.6)
	var slat := Mk.mat(Color("#b98a5e"), 0.6)
	var dark := Mk.mat(Color("#4a3426"), 0.7)
	var yel := Mk.mat(Color("#f2c14e"), 0.55)
	var cream := Mk.mat(Color("#efe9dc"), 0.45)
	var c := P(Vector3(0.05, 0, -7.4))
	# counter (1.22: 다시 만듦): a recessed plinth, the body with a slatted wooden front, a rounded top,
	# a yellow sign board mounted on the slats
	Mk.box(_st, Vector3(1.84, 0.08, 0.44), c + Vector3(0, 0.04, -0.01), dark)
	Mk.box(_st, Vector3(1.9, 0.9, 0.5), c + Vector3(0, 0.53, 0), wood)
	for k in 15:
		Mk.box(_st, Vector3(0.1, 0.86, 0.014), c + Vector3(-0.875 + k * 0.125, 0.54, 0.257), slat)
	Mk.soft(_st, Vector3(1.98, 0.045, 0.58), c + Vector3(0, 1.0, 0), cream, 0.016)
	Mk.soft(_st, Vector3(1.1, 0.36, 0.024), c + Vector3(0, 0.6, 0.276), yel, 0.02)
	for sx in [-0.5, 0.5]:
		for sy in [0.45, 0.75]:
			Mk.sph(_st, 0.007, c + Vector3(sx, sy, 0.289), Mk.chrome(), Vector3(1, 1, 0.5), 8)
	fl._text(self, "경품 교환", c + Vector3(0, 0.65, 0.2895), 150, Color("#2b2723"), Mk.dot_b, 0.0006)
	fl._text(self, "겹친 인형을 새 인형으로 바꿔 드려요", c + Vector3(0, 0.5, 0.2895), 52, Color("#2b2723"), Mk.font_b, 0.0005)
	# bell, a tent card with the prices on a little wooden stand, a jar of candy
	Mk.cyl(_st, 0.045, 0.012, c + Vector3(0.6, 1.0285, 0.08), Mk.mat(Color("#2a2c31"), 0.5), Vector3.ZERO, -1.0, 20)
	Mk.sph(_st, 0.04, c + Vector3(0.6, 1.036, 0.08), Mk.chrome(), Vector3(1, 0.7, 1), 16)
	Mk.cyl(_st, 0.006, 0.02, c + Vector3(0.6, 1.072, 0.08), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	Mk.box(_st, Vector3(0.36, 0.02, 0.07), c + Vector3(-0.55, 1.032, 0.12), slat)
	var card := Node3D.new()
	card.position = c + Vector3(-0.55, 1.145, 0.115)
	card.rotation_degrees.x = -10.0
	add_child(card)
	Mk.box(card, Vector3(0.34, 0.2, 0.006), Vector3.ZERO, Mk.mat(Color("#fbfaf6"), 0.9))
	Mk.box(card, Vector3(0.34, 0.03, 0.007), Vector3(0, 0.085, 0), Mk.mat(Color("#e8665a"), 0.7))
	var pl := Mk.label(card, "겹친 인형 3개 → 새 인형\n겹친 인형 10개 → 큰 인형", Vector3(0, -0.012, 0.0035), 40, Color("#2b2723"), Mk.font_b, 0.0005)
	pl.shaded = true
	Mk.cyl(_st, 0.05, 0.13, c + Vector3(0.25, 1.088, 0.0), Mk.glass(Color(0.9, 0.95, 1.0, 0.25)), Vector3.ZERO, -1.0, 20).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.cyl(_st, 0.053, 0.02, c + Vector3(0.25, 1.162, 0.0), Mk.mat(Color("#e8665a"), 0.5), Vector3.ZERO, -1.0, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for k in 16:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.036)
		Mk.sph(_st, 0.011, c + Vector3(0.25 + cos(a) * r, 1.035 + k * 0.0045, sin(a) * r), Mk.mat(Color(["#e8665a", "#f2c14e", "#7fb6ff", "#7fcf9a"][k % 4]), 0.35), Vector3(1, 0.8, 1), 8)
	fl._block(Vector3(2.0, 1.1, 0.6), c + Vector3(0, 0.55, 0))
	fl._usable("prize", Vector3(1.9, 0.5, 0.1), c + Vector3(0, 0.9, 0.3))
	# display cabinet for the big plushes against the back wall: a lower cupboard with two doors, two lit
	# tiers with round stands, name strips on the shelf fronts, a crown on top
	var s := P(Vector3(0.05, 0, -8.17))
	for sx in [-1.0, 1.0]:
		Mk.box(_st, Vector3(0.04, 2.36, 0.48), s + Vector3(sx * 1.07, 1.18, 0), wood)
	Mk.box(_st, Vector3(2.1, 1.1, 0.46), s + Vector3(0, 0.55, 0), wood)
	Mk.box(_st, Vector3(2.04, 0.08, 0.02), s + Vector3(0, 0.04, 0.226), dark)
	for sx in [-0.515, 0.515]:
		Mk.box(_st, Vector3(1.0, 0.94, 0.012), s + Vector3(sx, 0.57, 0.236), slat)
		Mk.box(_st, Vector3(0.012, 0.3, 0.016), s + Vector3(signf(sx) * 0.06, 0.72, 0.248), Mk.chrome())
	Mk.box(_st, Vector3(2.1, 0.025, 0.46), s + Vector3(0, 1.72, 0), wood)
	Mk.box(_st, Vector3(2.1, 0.07, 0.02), s + Vector3(0, 1.7, 0.235), wood)
	Mk.box(_st, Vector3(2.1, 0.06, 0.02), s + Vector3(0, 1.075, 0.235), wood)
	Mk.box(_st, Vector3(2.18, 0.05, 0.52), s + Vector3(0, 2.36, 0.01), dark)
	Mk.box(_st, Vector3(2.1, 0.06, 0.02), s + Vector3(0, 2.305, 0.235), wood)
	Mk.box(_st, Vector3(2.1, 2.33, 0.01), s + Vector3(0, 1.165, -0.235), Mk.mat(Color("#f6e7c8"), 0.9))
	for ly in [1.665, 2.27]:
		Mk.box(_st, Vector3(2.0, 0.008, 0.02), s + Vector3(0, ly, 0.2), Mk.glow(Color("#ffe6b8"), 1.6))
	for i in 8:
		var tier := int(i / 4.0)
		Mk.cyl(_st, 0.17, 0.03, s + Vector3(-0.72 + (i % 4) * 0.48, [1.1, 1.7325][tier] + 0.015, 0.02), cream, Vector3.ZERO, -1.0, 32)
	# (1.25.0: 황동 테 나무 간판, 우물 천장 띠 아래로 내림)
	fl._brass_sign(P(Vector3(0.05, 2.545, -8.45)), 0.0, 1.5, 0.2)
	fl._text(self, "경품 교환소", P(Vector3(0.05, 2.545, -8.431)), 130, Color("#d9b36a"), Mk.font_b, 0.0006)
	big_root = Node3D.new()
	add_child(big_root)
	fl._block(Vector3(2.2, 2.4, 0.55), s + Vector3(0, 1.2, 0))


func refresh_big() -> void:
	for ch in big_root.get_children():
		big_root.remove_child(ch)
		ch.queue_free()
	var list: Array = Save.data.get("big", [])
	var shown := list.slice(maxi(0, list.size() - 8))
	var s := P(Vector3(0.05, 0, -8.17))
	for i in 8:
		var tier := int(i / 4.0)
		var base := s + Vector3(-0.72 + (i % 4) * 0.48, [1.1, 1.7325][tier] + 0.03, 0.02)
		var nm := "빈 자리"
		if i < shown.size():
			var t := Plush.by_id(str(shown[i]))
			nm = str(t.name)
			var v := Plush.visual(t)
			big_root.add_child(v)
			v.rotation_degrees.y = [-8.0, 4.0, -4.0, 8.0][i % 4]
			var tb := Transform3D(v.basis.orthonormalized(), Vector3.ZERO) * v.get_aabb()
			var room := Vector3(0.44, 0.5, 0.42)
			var k := minf(room.x / maxf(tb.size.x, 0.001), minf(room.y / maxf(tb.size.y, 0.001), room.z / maxf(tb.size.z, 0.001)))
			v.scale = Vector3.ONE * k
			var cc := tb.get_center()
			v.position = base + Vector3(-cc.x * k, -tb.position.y * k + 0.001, -cc.z * k)
		var cy := 1.075 if tier == 0 else 1.7
		Mk.box(big_root, Vector3(0.3, 0.05, 0.004), Vector3(base.x, cy, s.z + 0.247), Mk.mat(Color("#fbfaf6"), 0.95))
		var l := fl._text(big_root, nm, Vector3(base.x, cy, s.z + 0.25), 44, Color("#2b2723") if i < shown.size() else Color("#a0937f"), Mk.font_b, 0.0005)
		l.width = 380.0
		l.autowrap_mode = TextServer.AUTOWRAP_OFF


# --- 펀치 세기 (right wall, facing the room) -------------------------------------------------

## 1.21.0: a boxing machine. Two shaped side boards with a yellow edge hold the lower cabinet with the burst
## and the coin door, the sloped deck with the start button, the padded back, and the hood with the score.
## The speed ball hangs on a hinge under the hood; it rests tucked up at FOLD and drops down for a play.
const FOLD := 84.0

func _punch() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(2.27, 0, -3.45))
	n.rotation_degrees.y = -90.0
	add_child(n)
	var red := Mk.mat(Color("#b4232d"), 0.3, 0.2)
	var dark := Mk.mat(Color("#17181c"), 0.55)
	var yel := Mk.mat(Color("#f2c14e"), 0.4)
	var chr := Mk.chrome()
	# side boards: (z, y), from the back foot round the front
	var out := PackedVector2Array([Vector2(-0.31, 0.04), Vector2(0.25, 0.04), Vector2(0.25, 0.9)])
	for cv in [[Vector2(0.25, 0.9), Vector2(0.24, 1.1), Vector2(0.04, 1.19)], [Vector2(0.04, 1.19), Vector2(-0.06, 1.24), Vector2(-0.07, 1.4)],
			[Vector2(-0.07, 1.66), Vector2(-0.06, 1.9), Vector2(0.2, 1.95)], [Vector2(0.34, 1.965), Vector2(0.4, 1.975), Vector2(0.41, 2.04)]]:
		for k in 7:
			var t := k / 6.0
			var p: Vector2 = (cv[0] as Vector2).lerp(cv[1], t).lerp((cv[1] as Vector2).lerp(cv[2], t), t)
			if out[out.size() - 1].distance_to(p) > 0.004:
				out.append(p)
	out.append(Vector2(0.39, 2.4))
	out.append(Vector2(-0.31, 2.4))
	for sx in [-1.0, 1.0]:
		_board(n, out, sx * 0.375, 0.026, red)
		var edge: Array = []
		for p in out:
			edge.append(Vector3(sx * 0.375, p.y, p.x))
		Mk.tube(n, edge, 0.0145, yel, true)
		var sl := fl._text(n, "펀치!", Vector3(sx * 0.3895, 0.56, -0.03), 220, Color("#fff3d6"), Mk.dot_b, 0.0009, sx * 90.0)
		sl.modulate = Color("#fff3d6")
		for k in 3:
			Mk.box(n, Vector3(0.002, 0.016, 0.46), Vector3(sx * 0.3885, 0.2 + k * 0.034, -0.03), yel)
		Mk.box(n, Vector3(0.01, 0.62, 0.01), Vector3(sx * 0.352, 1.56, -0.08), Mk.glow(Color("#ff5a3c"), 1.8))
		for fz in [-0.24, 0.18]:
			Mk.cyl(n, 0.022, 0.04, Vector3(sx * 0.33, 0.02, fz), chr, Vector3.ZERO, -1.0, 16)
	# lower cabinet: burst, coin door, speakers
	Mk.box(n, Vector3(0.725, 0.86, 0.5), Vector3(0, 0.49, -0.04), dark)
	var burst := Mk.tex_mat(ImageTexture.create_from_image(_burst_img()), 0.4)
	var bq := QuadMesh.new()
	bq.size = Vector2(0.68, 0.46)
	Mk.part(n, bq, Vector3(0, 0.665, 0.2125), burst)
	fl._text(n, "펀치 세기", Vector3(0, 0.69, 0.214), 150, Color("#b4232d"), Mk.dot_b, 0.0006).modulate = Color("#b4232d")
	fl._text(n, "900점이 넘으면 코인을 돌려받아요", Vector3(0, 0.47, 0.214), 42, Color("#fff3d6"), Mk.font_b, 0.0005).modulate = Color("#fff3d6")
	Mk.soft(n, Vector3(0.27, 0.25, 0.014), Vector3(0, 0.27, 0.212), Mk.mat(Color("#34363c"), 0.4, 0.5), 0.008)
	for x in [-0.06, 0.06]:
		Mk.soft(n, Vector3(0.062, 0.085, 0.012), Vector3(x, 0.325, 0.222), Mk.glow(Color("#e8452f"), 0.9), 0.006)
		Mk.box(n, Vector3(0.006, 0.045, 0.004), Vector3(x, 0.325, 0.229), dark)
		Mk.soft(n, Vector3(0.062, 0.05, 0.01), Vector3(x, 0.215, 0.22), Mk.mat(Color("#0b0c0e"), 0.3), 0.005)
	Mk.cyl(n, 0.01, 0.01, Vector3(0, 0.27, 0.221), chr, Vector3(90, 0, 0), -1.0, 14)
	for x in [-0.25, 0.25]:
		Mk.cyl(n, 0.072, 0.012, Vector3(x, 0.27, 0.213), Mk.mat(Color("#0b0c0e"), 0.8), Vector3(90, 0, 0), -1.0, 28)
		for r in [0.066, 0.045, 0.024]:
			var rg: Array = []
			for k in 24:
				rg.append(Vector3(x + cos(TAU * k / 24.0) * r, 0.27 + sin(TAU * k / 24.0) * r, 0.221))
			Mk.tube(n, rg, 0.003, Mk.mat(Color("#4a4d54"), 0.4, 0.6), true)
	# sloped deck with the start button and how to play
	var deck := Node3D.new()
	deck.position = Vector3(0, 1.035, 0.137)
	deck.rotation_degrees.x = 53.0
	n.add_child(deck)
	Mk.box(deck, Vector3(0.725, 0.02, 0.37), Vector3(0, -0.012, 0), Mk.mat(Color("#25272d"), 0.35, 0.4))
	Mk.cyl(deck, 0.066, 0.014, Vector3(0, 0.004, 0.02), chr, Vector3.ZERO, -1.0, 36)
	Mk.cyl(deck, 0.053, 0.026, Vector3(0, 0.018, 0.02), Mk.glow(Color("#ff4a34"), 0.75), Vector3.ZERO, 0.048, 32)
	for q in [["시작", Vector3(0, 0.0325, 0.02), 56, Color("#fff7ea")], ["코인을 넣으면\n공이 내려와요", Vector3(-0.22, -0.0005, 0.02), 40, Color("#e9e2d2")], ["게이지가 가득할 때\n힘껏 치세요", Vector3(0.22, -0.0005, 0.02), 40, Color("#e9e2d2")]]:
		var dl := fl._text(deck, q[0], q[1], q[2], q[3], Mk.font_b, 0.0005)
		dl.rotation_degrees = Vector3(-90, 0, 0)
		dl.modulate = q[3]
	# the padded back with its seams, the ledge under it
	Mk.box(n, Vector3(0.725, 0.02, 0.36), Vector3(0, 1.185, -0.13), dark)
	Mk.box(n, Vector3(0.725, 1.24, 0.02), Vector3(0, 1.79, -0.3), Mk.mat(Color("#24262c"), 0.7))
	Mk.soft(n, Vector3(0.6, 0.42, 0.06), Vector3(0, 1.42, -0.265), Mk.mat(Color("#2a2325"), 0.42), 0.026, Vector3.ZERO, 0.012)
	var seam := Mk.mat(Color("#8d1b23"), 0.6)
	for x in [-0.15, 0.0, 0.15]:
		Mk.tube(n, [Vector3(x, 1.24, -0.234), Vector3(x, 1.42, -0.229), Vector3(x, 1.6, -0.234)], 0.0032, seam)
	for y in [1.33, 1.51]:
		Mk.tube(n, [Vector3(-0.27, y, -0.234), Vector3(0, y, -0.229), Vector3(0.27, y, -0.234)], 0.0032, seam)
	# the hood: score, gauge in segments, bulbs along its lower edge, the lit name on top
	Mk.box(n, Vector3(0.725, 0.4, 0.66), Vector3(0, 2.19, 0.05), dark)
	Mk.soft(n, Vector3(0.68, 0.36, 0.016), Vector3(0, 2.2, 0.384), Mk.mat(Color("#070809"), 0.12, 0.2), 0.008)
	var ghost := fl._text(n, "888", Vector3(0, 2.222, 0.3935), 250, Color("#2c0f0a"), Mk.dot_b, 0.0006, 0.0, false)
	ghost.modulate = Color("#2c0f0a")
	punch_l = fl._text(n, "000", Vector3(0, 2.222, 0.395), 250, Color("#ff4a2c"), Mk.dot_b, 0.0006, 0.0, false)
	punch_l.modulate = Color("#ff4a2c")
	punch_best_l = fl._text(n, "최고 000", Vector3(0, 2.342, 0.395), 50, Color("#ffb54a"), Mk.dot_b, 0.0006, 0.0, false)
	punch_best_l.modulate = Color("#ffb54a")
	Mk.box(n, Vector3(0.56, 0.05, 0.006), Vector3(0, 2.078, 0.392), Mk.mat(Color("#1d1f24"), 0.4))
	gauge = Node3D.new()
	gauge.position = Vector3(-0.27, 2.078, 0.396)
	gauge.scale.x = 0.02
	n.add_child(gauge)
	Mk.box(gauge, Vector3(0.54, 0.036, 0.004), Vector3(0.27, 0, 0), Mk.glow(Color("#ff8a3c"), 2.0))
	for k in 17:
		Mk.box(n, Vector3(0.005, 0.04, 0.004), Vector3(-0.24 + k * 0.03, 2.078, 0.4), Mk.mat(Color("#0b0c0e"), 0.5))
	for k in 10:
		Mk.sph(n, 0.015, Vector3(-0.315 + k * 0.07, 1.985, 0.386), Mk.glow(Color("#ffe2a0") if k % 2 == 0 else Color("#ff7a5a"), 1.6), Vector3.ONE, 12)
	Mk.soft(n, Vector3(0.78, 0.2, 0.3), Vector3(0, 2.51, -0.02), Mk.glow(Color("#ffd65a"), 0.95), 0.03)
	Mk.box(n, Vector3(0.8, 0.018, 0.32), Vector3(0, 2.412, -0.02), yel)
	fl._text(n, "펀치!", Vector3(0, 2.512, 0.132), 150, Color("#b4232d"), Mk.dot_b, 0.0007, 0.0, false).modulate = Color("#b4232d")
	# hinge and ball
	for x in [-0.05, 0.05]:
		Mk.soft(n, Vector3(0.014, 0.13, 0.07), Vector3(x, 1.93, 0.2), chr, 0.006)
	Mk.cyl(n, 0.013, 0.14, Vector3(0, 1.885, 0.2), chr, Vector3(0, 0, 90), -1.0, 18)
	bag = Node3D.new()
	bag.position = Vector3(0, 1.885, 0.2)
	n.add_child(bag)
	Mk.cyl(bag, 0.024, 0.07, Vector3.ZERO, Mk.mat(Color("#3a3d44"), 0.35, 0.8), Vector3(0, 0, 90), -1.0, 22)
	Mk.cyl(bag, 0.01, 0.12, Vector3(0, -0.075, 0), chr, Vector3.ZERO, -1.0, 16)
	Mk.sph(bag, 0.02, Vector3(0, -0.135, 0), chr, Vector3.ONE, 16)
	var prof := [[0.0, -0.138], [0.02, -0.14], [0.032, -0.155], [0.052, -0.185], [0.08, -0.225], [0.106, -0.27], [0.121, -0.318], [0.124, -0.36], [0.113, -0.405], [0.09, -0.442], [0.055, -0.468], [0.02, -0.479], [0.0, -0.48]]
	_lathe(bag, prof, Mk.mat(Color("#a92a22"), 0.34), 36)
	for k in 6:
		var an := TAU * (k + 0.5) / 6.0
		var mer: Array = []
		for p in prof.slice(1, 12):
			mer.append(Vector3(sin(an) * (float(p[0]) + 0.0006), float(p[1]), cos(an) * (float(p[0]) + 0.0006)))
		Mk.tube(bag, mer, 0.0022, Mk.mat(Color("#e9d9b8"), 0.6))
	# laces down the front
	for k in 5:
		var t := k / 4.0
		var y := lerpf(-0.2, -0.315, t)
		var r := lerpf(0.0665, 0.1235, sqrt(t) * 0.35 + t * 0.65)
		Mk.tube(bag, [Vector3(-0.016, y, r - 0.002), Vector3(0, y - 0.002, r + 0.004), Vector3(0.016, y, r - 0.002)], 0.0028, Mk.mat(Color("#f4efe2"), 0.7))
	bag.rotation_degrees.x = FOLD
	punch_lamp = fl._light(P(Vector3(1.95, 1.75, -3.45)), 1.1, 0.5, Color(1.0, 0.86, 0.7))
	# rubber mat with a hazard edge and where to put your feet
	Mk.box(n, Vector3(0.76, 0.014, 0.44), Vector3(0, 0.007, 0.49), Mk.mat(Color("#2a2c31"), 0.9))
	for k in 10:
		Mk.box(n, Vector3(0.038, 0.0155, 0.036), Vector3(-0.342 + k * 0.076, 0.0078, 0.69), yel)
	for x in [-0.12, 0.12]:
		Mk.sph(n, 0.07, Vector3(x, 0.013, 0.5 - x * 0.35), Mk.mat(Color("#5a5d64"), 0.9), Vector3(0.55, 0.06, 1.2), 20)
	set_punch_best()
	fl._block(Vector3(0.56, 2.6, 0.78), P(Vector3(2.32, 1.3, -3.45)))
	fl._usable("punch", Vector3(0.1, 0.8, 0.7), P(Vector3(2.0, 1.0, -3.45)))


## Rays and a star with many points, for the front of the punch machine.
func _burst_img() -> Image:
	var img := Image.create(272, 184, false, Image.FORMAT_RGB8)
	for y in 184:
		for x in 272:
			var d := Vector2(x - 136, (y - 82) * 1.0)
			var a := d.angle()
			var r := d.length()
			var ray := fposmod(a * 22.0 / TAU, 1.0) < 0.5
			var col := Color("#8d1822") if ray else Color("#c4303a")
			var spike := absf(fposmod(a * 18.0 / TAU, 1.0) * 2.0 - 1.0)
			var lim := (66.0 + spike * 22.0) * (1.0 + 0.42 * absf(cos(a)))
			if r < lim - 5.0:
				col = Color("#ffd65a").lerp(Color("#fff3c4"), clampf(1.0 - r / 90.0, 0.0, 1.0))
			elif r < lim:
				col = Color("#17181c")
			img.set_pixel(x, y, col)
	return img


## A hit: the lamp under the hood and the whole cabinet jump.
func punch_hit(power: float) -> void:
	var n := bag.get_parent() as Node3D
	var tw := create_tween()
	tw.tween_property(n, "rotation_degrees:z", -0.9 * power, 0.04)
	tw.tween_property(n, "rotation_degrees:z", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	punch_lamp.light_energy = 0.5 + 2.4 * power
	create_tween().tween_property(punch_lamp, "light_energy", 0.5, 0.6)


func set_punch_best() -> void:
	punch_best_l.text = "최고 %03d" % int(Save.data.get("punch", 0))


# --- 박자 맞추기 (right wall, after the punch machine) -------------------------------------------

func _rhythm() -> void:
	# an arcade rhythm cabinet: base with speakers and a coin door, a sloped deck with three big dome
	# buttons in chrome rings, the upper cabinet round the screen with lit edges, speakers over the
	# screen and a lit marquee on top. The buttons sit in holders at y 0.05 (press_btn moves them).
	var n := Node3D.new()
	n.position = P(Vector3(2.25, 0, -4.85))
	n.rotation_degrees.y = -90.0
	add_child(n)
	var body := Mk.mat(Color("#23264f"), 0.4, 0.1)
	var side := Mk.mat(Color("#3b3f8f"), 0.35, 0.1)
	var dark := Mk.mat(Color("#121318"), 0.5)
	var chr := Mk.chrome()
	var cols := ["#ff7aa8", "#ffd65a", "#7fd0ff"]
	Mk.box(n, Vector3(0.74, 0.86, 0.6), Vector3(0, 0.51, 0.0), body)
	Mk.box(n, Vector3(0.72, 0.08, 0.56), Vector3(0, 0.04, -0.01), dark)
	Mk.box(n, Vector3(0.74, 0.1, 0.36), Vector3(0, 0.94, 0.13), body)
	Mk.box(n, Vector3(0.74, 1.24, 0.42), Vector3(0, 1.61, -0.1), body)
	for sx in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.022, 0.96, 0.62), Vector3(sx * 0.381, 0.48, 0.0), side)
		Mk.box(n, Vector3(0.022, 1.3, 0.42), Vector3(sx * 0.381, 1.6, -0.1), side)
		Mk.box(n, Vector3(0.022, 0.16, 0.36), Vector3(sx * 0.381, 0.99, 0.25), side, Vector3(12, 0, 0))
		Mk.box(n, Vector3(0.016, 1.2, 0.016), Vector3(sx * 0.372, 1.6, 0.114), Mk.glow(Color(cols[0] if sx < 0.0 else cols[2]), 1.6))
		Mk.box(n, Vector3(0.016, 0.8, 0.016), Vector3(sx * 0.372, 0.5, 0.31), Mk.glow(Color(cols[0] if sx < 0.0 else cols[2]), 1.2))
	# base front: kick plate, two speakers, the coin door
	Mk.box(n, Vector3(0.72, 0.1, 0.01), Vector3(0, 0.05, 0.302), dark)
	var grille := Mk.tex_mat(Mk.dots(Color("#1b1c20"), Color("#050506"), 128), 0.8, Vector3(3, 3, 1))
	for sx in [-0.22, 0.22]:
		Mk.cyl(n, 0.075, 0.006, Vector3(sx, 0.3, 0.303), chr, Vector3(90, 0, 0), -1.0, 28)
		Mk.cyl(n, 0.068, 0.008, Vector3(sx, 0.3, 0.304), grille, Vector3(90, 0, 0), -1.0, 28)
	Mk.box(n, Vector3(0.22, 0.28, 0.01), Vector3(0, 0.5, 0.305), chr)
	for sx in [-0.05, 0.05]:
		Mk.box(n, Vector3(0.03, 0.05, 0.003), Vector3(sx, 0.58, 0.3105), Mk.glow(Color("#ff4a3d"), 1.6))
		Mk.box(n, Vector3(0.006, 0.034, 0.003), Vector3(sx, 0.58, 0.3125), dark)
		Mk.cyl(n, 0.008, 0.006, Vector3(sx, 0.52, 0.311), dark, Vector3(90, 0, 0), -1.0, 12)
	Mk.cyl(n, 0.01, 0.008, Vector3(0, 0.42, 0.311), Mk.mat(Color("#b8923f"), 0.3, 0.8), Vector3(90, 0, 0), -1.0, 12)
	fl._text(n, "코인 1개 · ← ↓ → 로 두드려요", Vector3(0, 0.8, 0.302), 46, Color("#fff7ea"), Mk.font_b, 0.0005).modulate = Color("#fff7ea")
	# sloped deck with the three buttons and two small start buttons
	var pn := Node3D.new()
	pn.position = Vector3(0, 1.0, 0.25)
	pn.rotation_degrees.x = 12.0
	n.add_child(pn)
	Mk.box(pn, Vector3(0.74, 0.06, 0.36), Vector3.ZERO, Mk.mat(Color("#1d1f2e"), 0.5))
	Mk.box(pn, Vector3(0.72, 0.004, 0.34), Vector3(0, 0.031, 0), Mk.mat(Color("#2a2d55"), 0.35))
	Mk.box(pn, Vector3(0.72, 0.006, 0.012), Vector3(0, 0.032, 0.15), Mk.glow(Color(cols[1]), 0.8))
	for i in 3:
		var bx := -0.22 + i * 0.22
		Mk.cyl(pn, 0.078, 0.014, Vector3(bx, 0.037, 0.02), chr, Vector3.ZERO, -1.0, 28)
		Mk.cyl(pn, 0.068, 0.016, Vector3(bx, 0.039, 0.02), dark, Vector3.ZERO, -1.0, 28)
		var b := Node3D.new()
		b.position = Vector3(bx, 0.05, 0.02)
		pn.add_child(b)
		Mk.cyl(b, 0.062, 0.012, Vector3(0, -0.002, 0), Mk.glow(Color(cols[i]), 0.9), Vector3.ZERO, -1.0, 28)
		Mk.sph(b, 0.062, Vector3(0, 0.004, 0), Mk.glow(Color(cols[i]), 0.9), Vector3(1, 0.42, 1), 24)
		rhythm_btns.append(b)
	for sx in [-0.31, 0.31]:
		Mk.cyl(pn, 0.022, 0.012, Vector3(sx, 0.036, -0.12), chr, Vector3.ZERO, -1.0, 18)
		Mk.cyl(pn, 0.017, 0.016, Vector3(sx, 0.04, -0.12), Mk.glow(Color("#9dff9a"), 0.9), Vector3.ZERO, -1.0, 18)
	# the screen and its bezel
	rhythm_mat = StandardMaterial3D.new()
	rhythm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rhythm_mat.albedo_color = Color("#14183a")
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.5)
	Mk.part(n, q, Vector3(0, 1.6, 0.113), rhythm_mat)
	for y in [1.875, 1.325]:
		Mk.box(n, Vector3(0.7, 0.05, 0.012), Vector3(0, y, 0.116), dark)
	for x in [-0.33, 0.33]:
		Mk.box(n, Vector3(0.04, 0.6, 0.012), Vector3(x, 1.6, 0.116), dark)
	for sx in [-0.2, 0.2]:
		Mk.cyl(n, 0.062, 0.006, Vector3(sx, 2.04, 0.112), chr, Vector3(90, 0, 0), -1.0, 28)
		Mk.cyl(n, 0.055, 0.008, Vector3(sx, 2.04, 0.113), grille, Vector3(90, 0, 0), -1.0, 28)
	Mk.box(n, Vector3(0.16, 0.02, 0.006), Vector3(0, 2.04, 0.113), Mk.glow(Color(cols[1]), 1.4))
	# marquee
	Mk.box(n, Vector3(0.78, 0.26, 0.36), Vector3(0, 2.36, -0.07), dark)
	Mk.box(n, Vector3(0.72, 0.2, 0.01), Vector3(0, 2.36, 0.112), Mk.glow(Color(cols[0]), 1.0))
	fl._text(n, "박자 맞추기", Vector3(0, 2.36, 0.119), 130, Color("#22243a"), Mk.dot_b, 0.0006, 0.0, false).modulate = Color("#22243a")
	fl._block(Vector3(0.76, 2.5, 0.8), P(Vector3(2.2, 1.25, -4.85)))
	fl._usable("rhythm", Vector3(0.1, 0.5, 0.8), P(Vector3(1.8, 1.1, -4.85)))


func press_btn(i: int) -> void:
	var b: Node3D = rhythm_btns[i]
	var tw := create_tween()
	tw.tween_property(b, "position:y", 0.038, 0.04)
	tw.tween_property(b, "position:y", 0.05, 0.1)


# --- 직원 사물함 방 (through the door in the 놀이방's right wall) ---------------------------------

func _locker_room() -> void:
	# 1.25.0: 따뜻한 회벽, 참나무 바닥, 크림색 천장에 묻힌 줄 조명, 호두나무 의자
	var wall := Lux.plaster(Color("#d8d0c3"))
	Mk.box(_st, Vector3(0.1, 2.8, 3.1), P(Vector3(5.45, 1.4, -7.0)), wall)
	Mk.box(_st, Vector3(2.8, 2.8, 0.1), P(Vector3(4.1, 1.4, -8.5)), wall)
	Mk.box(_st, Vector3(2.8, 2.8, 0.1), P(Vector3(4.1, 1.4, -5.5)), wall)
	Mk.box(_st, Vector3(0.01, 2.8, 1.85), P(Vector3(2.705, 1.4, -7.525)), wall)
	Mk.box(_st, Vector3(0.01, 2.8, 0.25), P(Vector3(2.705, 1.4, -5.675)), wall)
	Mk.box(_st, Vector3(0.01, 0.75, 0.8), P(Vector3(2.705, 2.425, -6.2)), wall)
	Mk.box(_st, Vector3(2.8, 0.06, 3.1), P(Vector3(4.1, 2.83, -7.0)), Lux.plaster(Color("#efebe3")))
	Mk.box(_st, Vector3(2.7, 0.02, 2.9), P(Vector3(4.05, -0.01, -7.0)), Floors._surf("floor_wood", 0.8, 0.45, "floor_wood_n", 0.5, "floor_wood_r", Color("#e0c9a8"), 0.3))
	Mk.box(_st, Vector3(0.1, 0.02, 0.8), P(Vector3(2.65, -0.009, -6.2)), Lux.brass())
	for x in [3.55, 4.55]:
		Lux.slot_light(_st, P(Vector3(x, 2.8, -7.0)), 1.4, Mk.glow(Color("#fff4e4"), 2.2), 0.06, 90.0)
	fl._light(P(Vector3(4.05, 2.45, -7.0)), 3.6, 0.7, Color(1.0, 0.98, 0.95))
	Mk.probe(self, P(Vector3(4.05, 1.4, -7.0)), Vector3(2.7, 2.8, 2.9))
	fl._block(Vector3(0.2, 3.0, 3.2), P(Vector3(5.5, 1.5, -7.0)))
	fl._block(Vector3(3.0, 3.0, 0.2), P(Vector3(4.1, 1.5, -8.55)))
	fl._block(Vector3(3.0, 3.0, 0.2), P(Vector3(4.1, 1.5, -5.45)))
	# the door from the 놀이방
	var pv := fl._door("locker_door", P(Vector3(2.65, 0, -5.8)), 0.8, 2.05, 90.0, -95.0, Lux.walnut())
	Mk.box(pv, Vector3(0.34, 0.1, 0.004), Vector3(0.4, 1.55, -0.0245), Mk.mat(Color("#2f4a45"), 0.6))
	var dl := Mk.label(pv, "직원 사물함", Vector3(0.4, 1.55, -0.027), 64, Color("#fff7ea"), Mk.font_b, 0.0005)
	dl.rotation_degrees.y = 180.0
	for zz in [-0.04, 0.04]:
		Mk.box(pv, Vector3(0.12, 0.02, 0.02), Vector3(0.7, 1.0, zz), Mk.chrome())
	fl.doors["locker_door"].block = fl._block(Vector3(0.1, 2.1, 0.8), P(Vector3(2.65, 1.05, -6.2)))
	fl._usable("locker_door", Vector3(0.14, 1.6, 0.76), P(Vector3(2.58, 1.0, -6.2)))
	# six lockers on the far wall, a bench, a mirror, aprons on hooks
	var steel := Mk.mat(Color("#3f5149"), 0.45, 0.3)
	var inside := Mk.mat(Color("#2f3a35"), 0.7, 0.2)
	var dmat := Mk.mat(Color("#4a5d54"), 0.45, 0.3)
	var cream := Mk.mat(Color("#fbfaf6"), 0.9)
	for i in 6:
		var zc := -8.15 + 0.42 * i
		var ln := Node3D.new()
		ln.position = P(Vector3(5.15, 0, zc))
		ln.rotation_degrees.y = -90.0
		add_child(ln)
		Mk.box(ln, Vector3(0.36, 1.85, 0.02), Vector3(0, 0.925, -0.24), inside)
		Mk.box(ln, Vector3(0.02, 1.85, 0.5), Vector3(-0.19, 0.925, 0), steel)
		Mk.box(ln, Vector3(0.02, 1.85, 0.5), Vector3(0.19, 0.925, 0), steel)
		Mk.box(ln, Vector3(0.36, 0.02, 0.46), Vector3(0, 1.84, 0), steel)
		Mk.box(ln, Vector3(0.36, 0.1, 0.46), Vector3(0, 0.05, 0), steel)
		Mk.box(ln, Vector3(0.36, 0.015, 0.44), Vector3(0, 1.5, -0.01), inside)
		_locker_things(ln, i)
		var env := Node3D.new()
		ln.add_child(env)
		Mk.box(env, Vector3(0.12, 0.008, 0.08), Vector3(0, 1.512, 0.05), cream)
		Mk.cyl(env, 0.016, 0.004, Vector3(0.02, 1.518, 0.05), Mk.mat(Color("#e2b84a"), 0.3, 0.8), Vector3.ZERO, -1.0, 16)
		env.visible = false
		var dpv := Node3D.new()
		dpv.position = Vector3(-0.185, 0, 0.255)
		ln.add_child(dpv)
		Mk.box(dpv, Vector3(0.37, 1.72, 0.014), Vector3(0.185, 0.97, 0), dmat)
		for k in 4:
			Mk.box(dpv, Vector3(0.2, 0.012, 0.004), Vector3(0.185, 1.66 - k * 0.032, 0.008), Mk.mat(Color("#2a2c31"), 0.6))
		Mk.box(dpv, Vector3(0.13, 0.05, 0.004), Vector3(0.185, 1.38, 0.008), cream)
		if LOCKER_TAG[i] != "":
			var tl := Mk.label(dpv, LOCKER_TAG[i], Vector3(0.185, 1.38, 0.0105), 34, Color("#2b2723"), Mk.font_b, 0.0005)
			tl.shaded = true
		Mk.box(dpv, Vector3(0.02, 0.1, 0.02), Vector3(0.33, 0.95, 0.017), Mk.chrome())
		# 1.15.0: a mirror on the inside of every door, in a thin frame, a magnet and a photo under it
		for fb in [[Vector3(0.226, 0.012, 0.008), Vector3(0.185, 1.655, -0.011)], [Vector3(0.226, 0.012, 0.008), Vector3(0.185, 1.325, -0.011)], [Vector3(0.012, 0.342, 0.008), Vector3(0.078, 1.49, -0.011)], [Vector3(0.012, 0.342, 0.008), Vector3(0.292, 1.49, -0.011)]]:
			Mk.box(dpv, fb[0], fb[1], Mk.mat([Color("#c8323d"), Color("#2a2c31"), Color("#f4f1ea"), Color("#4f9a8a"), Color("#e2b84a"), Color("#8a929a")][i], 0.45))
		Mirror.make(dpv, Vector2(0.202, 0.318), Vector3(0.185, 1.49, -0.0095), 180.0).reach = 2.4
		lockers.append({"door": dpv, "open": false, "env": env})
		fl._usable("locker:%d" % i, Vector3(0.1, 1.7, 0.38), P(Vector3(4.86, 0.97, zc)))
	fl._block(Vector3(0.52, 1.9, 2.54), P(Vector3(5.16, 0.95, -7.1)))
	var wood := Lux.walnut()
	Mk.box(_st, Vector3(0.36, 0.05, 1.5), P(Vector3(4.0, 0.43, -7.1)), wood)
	for z in [-7.75, -6.45]:
		Mk.box(_st, Vector3(0.3, 0.405, 0.05), P(Vector3(4.0, 0.2025, z)), Mk.mat(Color("#2a2c31"), 0.5, 0.5))
	fl._block(Vector3(0.4, 0.5, 1.55), P(Vector3(4.0, 0.25, -7.1)))
	Mk.box(_st, Vector3(0.016, 0.96, 0.56), P(Vector3(2.718, 1.35, -7.7)), Mk.mat(Color("#f4f1ea"), 0.5))
	Mirror.make(self, Vector2(0.5, 0.9), P(Vector3(2.7275, 1.35, -7.7)), 90.0)
	# two aprons hung on wall hooks
	Mk.box(_st, Vector3(1.1, 0.05, 0.02), P(Vector3(3.6, 1.72, -8.44)), wood)
	for t in [[3.3, "#c8323d", 0.4], [3.9, "#3b4a63", 2.2]]:
		var hp := P(Vector3(float(t[0]), 1.72, -8.43))
		Mk.cyl(_st, 0.006, 0.05, hp + Vector3(0, 0, 0.025), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
		Mk.cyl(_st, 0.006, 0.025, hp + Vector3(0, 0.012, 0.05), Mk.chrome(), Vector3.ZERO, -1.0, 8)
		_apron(self, hp + Vector3(0, 0, 0.03), Color(str(t[1])), float(t[2]))
	# this week's shift sheet by the door
	Mk.box(_st, Vector3(0.32, 0.42, 0.004), P(Vector3(3.3, 1.5, -5.552)), cream)
	var sh := fl._text(self, "이번 주 근무표", P(Vector3(3.3, 1.66, -5.5555)), 44, Color("#2b2723"), Mk.font_b, 0.0005, 180.0)
	sh.modulate = Color("#2b2723")
	for k in 6:
		Mk.box(_st, Vector3(0.24, 0.006, 0.002), P(Vector3(3.3, 1.58 - k * 0.05, -5.5548)), Mk.mat(Color("#8b847a"), 0.9))


## What is inside each locker (the locker's own frame: faces +Z, inside x ±0.17, z -0.23..0.24).
func _locker_things(ln: Node3D, i: int) -> void:
	var rod := Mk.chrome()
	match i:
		0:
			Mk.cyl(ln, 0.006, 0.34, Vector3(0, 1.44, 0), rod, Vector3(0, 0, 90), -1.0, 8)
			_apron(ln, Vector3(0, 1.445, -0.03), Color("#c8323d"), 1.3, 0.58)
			Mk.sph(ln, 0.075, Vector3(0, 1.51, -0.05), Mk.fabric(Color("#c8323d")), Vector3(1, 0.6, 1), 16)
			Mk.box(ln, Vector3(0.12, 0.01, 0.07), Vector3(0, 1.512, 0.04), Mk.fabric(Color("#c8323d")))
			Mk.box(ln, Vector3(0.22, 0.08, 0.3), Vector3(0, 0.14, 0), Mk.mat(Color("#f4f1ea"), 0.7))
		1:
			var u := Mk.cyl(ln, 0.022, 0.78, Vector3(-0.08, 0.5, -0.12), Mk.fabric(Color("#2a3550")), Vector3(0, 0, 8), 0.008, 12)
			u.rotation_degrees.x = -6.0
			Mk.box(ln, Vector3(0.24, 0.3, 0.09), Vector3(0.04, 0.25, 0.05), Mk.mat(Color("#4a3428"), 0.5))
			Mk.box(ln, Vector3(0.1, 0.02, 0.02), Vector3(0.04, 0.41, 0.05), Mk.mat(Color("#2a2c31"), 0.5))
			Mk.box(ln, Vector3(0.2, 0.06, 0.26), Vector3(0, 1.54, 0), Mk.mat(Color("#f4f1ea"), 0.8))
		2:
			Mk.cyl(ln, 0.006, 0.34, Vector3(0, 1.44, 0), rod, Vector3(0, 0, 90), -1.0, 8)
			Mk.box(ln, Vector3(0.3, 0.55, 0.06), Vector3(0, 1.12, 0), Mk.fabric(Color("#8a929a")))
			Mk.box(ln, Vector3(0.26, 0.3, 0.16), Vector3(0, 0.25, 0.0), Mk.fabric(Color("#3a6a8a")))
			Mk.box(ln, Vector3(0.2, 0.12, 0.03), Vector3(0, 0.22, 0.095), Mk.fabric(Color("#2f5873")))
		3:
			Mk.cyl(ln, 0.035, 0.18, Vector3(-0.08, 1.6, 0), Mk.mat(Color("#7fc8e8"), 0.3), Vector3.ZERO, -1.0, 16)
			Mk.box(ln, Vector3(0.03, 0.05, 0.06), Vector3(-0.08, 1.71, 0.01), Mk.mat(Color("#f4f1ea"), 0.4))
			for k in 3:
				Mk.box(ln, Vector3(0.18, 0.04, 0.14), Vector3(0.06, 0.12 + k * 0.042, 0), Mk.fabric(Color(["#f4f1ea", "#9fd6c0", "#f2c14e"][k])))
			Mk.box(ln, Vector3(0.1, 0.02, 0.16), Vector3(0.05, 1.52, 0), Mk.mat(Color("#ffd65a"), 0.5))
		4:
			Mk.box(ln, Vector3(0.28, 0.14, 0.16), Vector3(0, 0.17, 0), Mk.mat(Color("#c8323d"), 0.4))
			Mk.box(ln, Vector3(0.12, 0.02, 0.03), Vector3(0, 0.25, 0), Mk.mat(Color("#2a2c31"), 0.5))
			var gold := Mk.mat(Color("#b9bdc2"), 0.3, 0.8)
			Mk.cyl(ln, 0.02, 0.03, Vector3(0.04, 1.6, 0), gold, Vector3.ZERO, -1.0, 12)
			for k in 3:
				var a := TAU * k / 3.0
				var p := Mk.cap(ln, 0.004, 0.09, Vector3(0.04 + sin(a) * 0.02, 1.55, cos(a) * 0.02), gold)
				Mk.aim_y(p, Vector3(sin(a) * 0.35, 1, cos(a) * 0.35).normalized())
		5:
			Mk.box(ln, Vector3(0.14, 0.1, 0.003), Vector3(0, 1.2, -0.228), Mk.mat(Color("#fbfaf6"), 0.9))
			var el := Mk.label(ln, "빈 사물함", Vector3(0, 1.2, -0.226), 34, Color("#2b2723"), Mk.font_b, 0.0005)
			el.shaded = true


func locker_lucky() -> int:
	return posmod(Save.today() * 5 + 2, 6)


func _lucky_show() -> void:
	for i in lockers.size():
		(lockers[i].env as Node3D).visible = i == locker_lucky() and int(Save.data.get("locker", 0)) != Save.today()


# --- 쉼터 (the 2층 room, by the window) -------------------------------------------------------

func _lounge() -> void:
	# 쉼터 along the back wall (1.8): a drink machine, a bottled water cooler, a two-seat sofa under
	# the board, a low table on a rug with two pendant lamps over it, and a slim recycling bin.
	var dark := Mk.mat(Color("#14161a"), 0.6)
	var white := Mk.mat(Color("#f4f6f8"), 0.4)
	var chr := Mk.chrome()
	var steel := Mk.mat(Color("#2a2c31"), 0.4, 0.5)
	# the snack and drink machine (1.14.3): everything in its window is on sale
	var vn := Node3D.new()
	vn.position = P(Vector3(-0.5, 0, -2.04))
	add_child(vn)
	vend_flap = Vendor.combo(fl, vn, [
		["food_barley", "food_barley", "food_barley", "food_soda", "food_soda", "food_soda"],
		["food_apple", "food_apple", "food_apple", "food_rice", "food_rice", "food_rice"],
		["food_berry", "food_berry", "food_berry", "food_choco", "food_choco", "food_choco"],
		["food_chips", "food_chips", "food_cookie", "food_cookie"],
		["food_kimbap", "food_kimbap", "food_cookie", "food_kimbap"]])
	vend_out = MeshInstance3D.new()
	vn.add_child(vend_out)
	vend_out.visible = false
	fl._block(Vector3(0.9, 1.9, 0.74), P(Vector3(-0.5, 0.95, -2.04)))
	fl._usable("vend", Vector3(0.8, 1.2, 0.1), P(Vector3(-0.5, 1.0, -1.64)))
	# the water purifier (1.14.2, in place of the bottle cooler) with a paper-cup tube on its side
	var wn := fl.purifier(self, P(Vector3(0.17, 0, -2.2)))
	Mk.box(wn, Vector3(0.04, 0.03, 0.03), Vector3(-0.15, 0.86, 0.06), Mk.mat(Color("#f2f3f1"), 0.45))
	Mk.cyl(wn, 0.042, 0.24, Vector3(-0.176, 0.74, 0.06), Mk.glass(Color(0.9, 0.92, 0.95, 0.35)), Vector3.ZERO, -1.0, 18)
	Mk.cyl(wn, 0.036, 0.2, Vector3(-0.176, 0.74, 0.06), Mk.mat(Color("#fbfaf6"), 0.8), Vector3.ZERO, 0.03, 18)
	fl._block(Vector3(0.38, 1.5, 0.36), P(Vector3(0.14, 0.75, -2.2)))
	fl._usable("water", Vector3(0.3, 0.4, 0.1), P(Vector3(0.17, 0.8, -1.99)))
	# sofa: base, two seat and two back cushions, rounded arms, short legs, two throw pillows
	# (1.25.0: 짙은 갈색 가죽, 판벽 앞으로 조금 당김)
	var s := P(Vector3(1.02, 0, -1.94))
	var fab := Mk.mat(Color("#7a4a2e"), 0.5)
	var fab2 := Mk.mat(Color("#6a3f27"), 0.52)
	var legm := Lux.brass()
	Mk.soft(_st, Vector3(1.36, 0.2, 0.78), s + Vector3(0, 0.19, 0), fab2, 0.04)
	for x in [-0.29, 0.29]:
		Mk.soft(_st, Vector3(0.57, 0.15, 0.6), s + Vector3(x, 0.36, 0.07), fab, 0.045, Vector3.ZERO, 0.012)
		Mk.soft(_st, Vector3(0.56, 0.44, 0.17), s + Vector3(x, 0.64, -0.2), fab, 0.06, Vector3(-10, 0, 0), 0.02)
	Mk.soft(_st, Vector3(1.36, 0.56, 0.16), s + Vector3(0, 0.55, -0.31), fab2, 0.05)
	for x in [-0.615, 0.615]:
		Mk.soft(_st, Vector3(0.13, 0.34, 0.78), s + Vector3(x, 0.44, 0), fab2, 0.05)
	for x in [-0.6, 0.6]:
		for z in [-0.32, 0.32]:
			Mk.cyl(_st, 0.022, 0.09, s + Vector3(x, 0.045, z), legm, Vector3.ZERO, 0.016, 10)
	# rolled tops on the arms, a wooden plinth rail under the front
	for x in [-0.615, 0.615]:
		Mk.cyl(_st, 0.072, 0.8, s + Vector3(x, 0.6, 0), fab2, Vector3(90, 0, 0), -1.0, 20)
	Mk.box(_st, Vector3(1.24, 0.03, 0.02), s + Vector3(0, 0.105, 0.4), legm)
	var pil := Mk.pillow_mesh(0.34, 0.34, 0.12)
	# 1.22: 쿠션은 등받이 앞에 기대어 앉는다 (전에는 반쯤 등받이와 팔걸이 속에 들어가 있었다)
	Mk.part(_st, pil, s + Vector3(0.36, 0.615, -0.04), Mk.fabric(Color("#d9a441")), Vector3(-12, -8, 4))
	Mk.part(_st, pil, s + Vector3(-0.37, 0.612, -0.042), Mk.fabric(Color("#e8e2d4")), Vector3(-12, 7, -3))
	fl._block(Vector3(1.36, 0.9, 0.82), s + Vector3(0, 0.45, 0))
	fl._usable("sofa", Vector3(1.3, 0.6, 0.7), s + Vector3(0, 0.55, 0))
	# low table, rug, two pendant lamps over the table (on the 2층 switch)
	var t := P(Vector3(1.02, 0, -1.0))
	var oak := Lux.walnut()
	steel = Lux.brass()
	Mk.soft(_st, Vector3(0.9, 0.035, 0.46), t + Vector3(0, 0.4, 0), oak, 0.012)
	Mk.box(_st, Vector3(0.82, 0.018, 0.38), t + Vector3(0, 0.13, 0), oak)
	for x in [-0.42, 0.42]:
		for z in [-0.2, 0.2]:
			Mk.box(_st, Vector3(0.024, 0.377, 0.024), t + Vector3(x, 0.1945, z), steel)
	Mk.box(_st, Vector3(0.21, 0.006, 0.28), t + Vector3(-0.18, 0.4205, 0.02), Mk.mat(Color("#e8665a"), 0.7), Vector3(0, 12, 0))
	Mk.cyl(_st, 0.032, 0.115, t + Vector3(0.24, 0.475, 0.06), Mk.mat(Color("#7fc8e8"), 0.4), Vector3.ZERO, -1.0, 16)
	Mk.cyl(_st, 0.028, 0.004, t + Vector3(0.24, 0.534, 0.06), Mk.mat(Color("#c9ccd2"), 0.3, 0.8), Vector3.ZERO, -1.0, 16)
	Mk.box(_st, Vector3(0.22, 0.008, 0.29), t + Vector3(0.16, 0.143, 0.0), Mk.mat(Color("#3a6a8a"), 0.6), Vector3(0, 8, 0))
	Mk.box(_st, Vector3(0.2, 0.006, 0.27), t + Vector3(-0.17, 0.142, 0.02), Mk.mat(Color("#e8e2d4"), 0.7), Vector3(0, -6, 0))
	Mk.cyl(_st, 0.045, 0.004, t + Vector3(0.24, 0.4195, 0.06), Mk.mat(Color("#6b4a32"), 0.8), Vector3.ZERO, -1.0, 20)
	fl._block(Vector3(0.92, 0.45, 0.48), t + Vector3(0, 0.22, 0))
	Mk.box(_st, Vector3(1.5, 0.006, 1.25), P(Vector3(0.95, 0.003, -1.35)), Mk.tex_mat(Mk.dots(Color("#d9c6a3"), Color("#c4ad86"), 128), 0.95, Vector3(3, 3, 1)))
	var edge := Mk.mat(Color("#3a2a21"), 0.9)
	for r: Array in [[Vector3(1.5, 0.002, 0.05), Vector3(0.95, 0.0065, -1.95)], [Vector3(1.5, 0.002, 0.05), Vector3(0.95, 0.0065, -0.75)],
			[Vector3(0.05, 0.002, 1.15), Vector3(0.225, 0.0065, -1.35)], [Vector3(0.05, 0.002, 1.15), Vector3(1.675, 0.0065, -1.35)]]:
		Mk.box(_st, r[0], r[1], edge)
	var pm := Mk.glow(Color("#ffe2b0"), 2.4).duplicate() as StandardMaterial3D
	fl.lamp_add("f2", pm)
	for x in [0.8, 1.24]:
		var pp := P(Vector3(x, 0, -1.0))
		Mk.cyl(_st, 0.03, 0.012, pp + Vector3(0, 2.794, 0), steel, Vector3.ZERO, -1.0, 14)
		Mk.cyl(_st, 0.002, 0.99, pp + Vector3(0, 2.295, 0), Mk.mat(Color("#111111"), 0.6), Vector3.ZERO, -1.0, 6)
		Mk.cyl(_st, 0.045, 0.16, pp + Vector3(0, 1.72, 0), Lux.brass(), Vector3.ZERO, 0.13, 24)
		Mk.cyl(_st, 0.125, 0.004, pp + Vector3(0, 1.638, 0), pm, Vector3.ZERO, -1.0, 24)
		var om := OmniLight3D.new()
		om.position = pp + Vector3(0, 1.5, 0)
		om.omni_range = 2.6
		om.light_energy = 0.45
		om.light_color = Color(1.0, 0.85, 0.65)
		add_child(om)
		fl.lamp_add("f2", om)
	# a slim pair of recycling bins next to it (1.14.3)
	var bn := Node3D.new()
	bn.position = P(Vector3(-1.146, 0, -2.38))
	add_child(bn)
	Vendor.bins(fl, bn, 0.184, 0.88, 0.3)
	fl._block(Vector3(0.38, 0.9, 0.32), P(Vector3(-1.146, 0.45, -2.23)))
	# sign over the drink machine
	fl._brass_sign(P(Vector3(-0.5, 2.22, -2.4)), 0.0, 0.46, 0.17)
	fl._text(self, "쉼터", P(Vector3(-0.5, 2.22, -2.381)), 130, Color("#d9b36a"), Mk.font_b, 0.0006)


## What you bought drops behind the machine's flap, the flap is pushed in for a moment, then it is in
## your hand.
func vend_drop(id: String) -> void:
	if _vend_tw != null:
		_vend_tw.kill()
	var t := Food.by_id(id)
	var lie := Food.is_drink(t)
	vend_out.mesh = Food.mesh(id)
	vend_out.visible = true
	vend_out.scale = Vector3.ONE * (0.8 if id == "food_chips" else 1.0)
	vend_out.rotation_degrees = Vector3(0, 0, 90) if lie else Vector3(-80, 8, 0)
	vend_out.position = Vector3(-0.06 if lie else -0.115, 0.34, 0.17 if lie else 0.25)
	_vend_tw = create_tween()
	_vend_tw.tween_property(vend_out, "position:y", 0.238 if lie else 0.232, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_vend_tw.tween_property(vend_flap, "rotation_degrees:x", 64.0, 0.28).set_trans(Tween.TRANS_SINE)
	_vend_tw.tween_interval(1.1)
	_vend_tw.tween_callback(func() -> void: vend_out.visible = false)
	_vend_tw.tween_property(vend_flap, "rotation_degrees:x", -5.0, 0.2).set_trans(Tween.TRANS_SINE)
	_vend_tw.tween_property(vend_flap, "rotation_degrees:x", 0.0, 0.15)


# --- 2층 open ceiling (1.8) --------------------------------------------------------------------

## Like downstairs: a supply duct down the left side into the 놀이방, red sprinkler pipes with heads,
## a cable tray on the right, hung LED lights on a two-gang switch by the stair door (2층 · 놀이방),
## smoke detectors, and a cassette air conditioner in each room run by one controller.
func _ceiling() -> void:
	var white := Mk.mat(Color("#eceae4"), 0.55)
	# 1.25.0: 드러난 덕트 · 배관 · 전선 받침을 걷고 놀이방도 홀처럼 우물 천장으로. 스프링클러는 흰 덮개만 보인다
	Lux.cove(_st, self, P(Vector3.ZERO).x - 2.6, P(Vector3.ZERO).x + 2.6, -8.45, -2.5, 2.8, 0.4, fl.lamp_glow("play", Color("#ffe6c4"), 2.2), Lux.wash_mat(fl.lamp_glow("play", Color("#ffe2bc"), 0.55)))
	var cover := Mk.mat(Color("#f1eee8"), 0.5)
	for z in [-0.35, -3.85, -6.65]:
		for x in [-1.45, 0.1, 1.65]:
			fl.heads.append(P(Vector3(x, 2.79, z)))
			Mk.cyl(_st, 0.04, 0.004, P(Vector3(x, 2.798, z)), cover, Vector3.ZERO, -1.0, 20)
	# lights in the ceiling (1.25.0: 묻힌 줄 조명, 자리는 그대로)
	for z in [1.62, -1.25]:
		_led_fixture(P(Vector3(-0.85, 2.8, z)), "f2", 0.85)
		_led_fixture(P(Vector3(0.85, 2.8, z)), "f2", 9.0)
	for z in [-3.2, -5.6]:
		_led_fixture(P(Vector3(-0.85, 2.8, z)), "play", 0.85)
		_led_fixture(P(Vector3(0.85, 2.8, z)), "play", 9.0)
	_led_fixture(P(Vector3(0.05, 2.8, -7.35)), "play")
	# smoke detectors
	for p in [Vector3(0.0, 2.785, -1.75), Vector3(-1.0, 2.785, -5.0)]:
		Mk.cyl(_st, 0.055, 0.03, P(p), white, Vector3.ZERO, -1.0, 24)
		Mk.sph(_st, 0.004, P(p) + Vector3(0.03, -0.017, 0), Mk.glow(Color("#ff3b30"), 2.0), Vector3.ONE, 6)
	# air conditioning: one cassette in each room, set into the ceiling (1.25.0), one controller by the stair door (zone 2)
	fl.ac_new_zone()
	fl._ac_unit(P(Vector3(0.5, 0, 0.6)), 0.0725)
	fl._ac_unit(P(Vector3(1.1, 0, -4.6)), 0.0725)
	fl._ac_controller(P(Vector3(2.6, 1.53, 1.05)), -90.0, "ac2")
	fl.ac_zone_set(0)
	# the two-gang light switch under it: 2층 and 놀이방
	var rk: Array = fl._plate(P(Vector3(2.6, 1.25, 1.05)), "switch2", 90.0)
	fl.lamp_rocker("f2", rk[0])
	fl.lamp_rocker("play", rk[1])
	fl._usable("sw_f2", Vector3(0.06, 0.12, 0.026), P(Vector3(2.57, 1.25, 1.036)))
	fl._usable("sw_play", Vector3(0.06, 0.12, 0.026), P(Vector3(2.57, 1.25, 1.064)))


## 1.8 ~ 1.24: 드러난 천장 (덕트 · 빨간 스프링클러 배관 · 전선 받침). 1.25.0부터 쓰지 않는다.
func _old_ceiling() -> void:
	var galv := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
	var red := Mk.mat(Color("#b8322e"), 0.45, 0.2)
	var black := Mk.mat(Color("#1c1d20"), 0.45, 0.5)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	# supply duct z 2.3 → -7.8, seams every metre, straps, round diffusers under it
	Mk.cyl(_st, 0.12, 10.1, P(Vector3(-2.2, 2.62, -2.75)), galv, Vector3(90, 0, 0), -1.0, 24)
	for i in 11:
		Mk.cyl(_st, 0.126, 0.025, P(Vector3(-2.2, 2.62, 2.2 - i * 1.0)), galv, Vector3(90, 0, 0), -1.0, 24)
	for z in [-2.36, -2.54]:
		Mk.cyl(_st, 0.16, 0.025, P(Vector3(-2.2, 2.62, z)), galv, Vector3(90, 0, 0), -1.0, 24)
	for z in [1.6, 0.1, -1.4, -3.4, -4.9, -6.4, -7.6]:
		Mk.box(_st, Vector3(0.27, 0.006, 0.03), P(Vector3(-2.2, 2.497, z)), black)
		for sx in [-0.132, 0.132]:
			Mk.box(_st, Vector3(0.006, 0.31, 0.03), P(Vector3(-2.2 + sx, 2.65, z)), black)
	for z in [1.2, -0.9, -4.2, -6.75]:
		Floors.vent_round(self, P(Vector3(-2.2, 2.4, z)), 0.82, 0.11, galv)
	# sprinkler mains across each room with heads, hung from the slab
	# (1.21.0: three heads in each row, evenly, clear of the lamps and the air conditioners)
	for z in [-0.35, -3.85, -6.65]:
		# ends with a cap short of the cable tray on the right
		Mk.cyl(_st, 0.025, 3.88, P(Vector3(0.04, 2.76, z)), red, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(_st, 0.029, 0.03, P(Vector3(1.995, 2.76, z)), red, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(_st, 0.025, 0.06, P(Vector3(-1.9, 2.79, z)), red, Vector3.ZERO, -1.0, 12)
		for x in [-1.45, 0.1, 1.65]:
			Mk.cyl(_st, 0.012, 0.03, P(Vector3(x, 2.725, z)), red, Vector3.ZERO, -1.0, 10)
			fl._sprinkler(P(Vector3(x, 2.71, z)), brass)
		for x in [-1.6, 0.9, 1.6]:
			Mk.box(_st, Vector3(0.004, 0.05, 0.004), P(Vector3(x, 2.8, z)), black)
			Mk.box(_st, Vector3(0.012, 0.012, 0.06), P(Vector3(x, 2.785, z)), black)
	# cable tray on the right, on trapeze hangers
	var tray := Mk.mat(Color("#8d9196"), 0.4, 0.6)
	Mk.box(_st, Vector3(0.3, 0.008, 10.6), P(Vector3(2.2, 2.7, -3.0)), tray)
	for sx in [-0.146, 0.146]:
		Mk.box(_st, Vector3(0.008, 0.05, 10.6), P(Vector3(2.2 + sx, 2.722, -3.0)), tray)
	for k in 4:
		Mk.cyl(_st, [0.011, 0.008, 0.012, 0.009][k], 10.6, P(Vector3(2.12 + k * 0.05, 2.716, -3.0)), Mk.mat([Color("#1d1e21"), Color("#7d8187"), Color("#2f4f8a"), Color("#1d1e21")][k], 0.6), Vector3(90, 0, 0), -1.0, 8)
	for z in [1.9, 0.4, -1.1, -3.6, -5.1, -6.6, -8.0]:
		Mk.box(_st, Vector3(0.36, 0.01, 0.025), P(Vector3(2.2, 2.691, z)), black)
		for sx in [-0.17, 0.17]:
			Mk.cyl(_st, 0.004, 0.11, P(Vector3(2.2 + sx, 2.745, z)), black, Vector3.ZERO, -1.0, 6)


## light_x: 불빛의 중심을 등 옆으로 옮긴 만큼 (9보다 크거나 같으면 등만 달고 불빛은 만들지 않는다)
## (1.25.0: 천장에 묻힌 줄 조명. p.y는 천장 아래면, 불빛은 전처럼 2.2 높이)
func _led_fixture(p: Vector3, grp: String, light_x := 0.0) -> void:
	var gm: StandardMaterial3D = fl.lamp_glow(grp, Color("#fff4e4"), 2.4)
	Lux.slot_light(_st, p, 1.2, gm, 0.06)
	if light_x >= 9.0:
		return
	var om := OmniLight3D.new()
	om.position = Vector3(p.x + light_x, 2.2, p.z)
	om.omni_range = 4.5
	om.light_energy = 0.6
	om.light_color = Color(1.0, 0.94, 0.86)
	add_child(om)
	fl.lamp_add(grp, om)


# --- aprons (1.8) ------------------------------------------------------------------------------

## A hanging apron, one cloth sheet: the bib, sides cut in to the waist, a wider skirt with soft
## folds, a neck strap over the hook, waist ties and a front pocket. Faces +Z of par; k scales it.
func _apron(par: Node3D, hook: Vector3, col: Color, sd: float, k := 1.0) -> void:
	var m := (Mk.fabric(col) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var seam := Mk.fabric(col.darkened(0.3))
	var L := 0.84 * k
	var top := hook.y - 0.17 * k
	var nu := 12
	var nv := 26
	var pts: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			row.append(_apron_pt(hook, top, L, k, sd, float(i) / nu, float(j) / nv, 0.0))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv:
		for i in nu:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_uv(Vector2(float(q[0]) / nu, float(q[1]) / nv * 2.0))
				st.add_vertex(pts[q[1]][q[0]])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	par.add_child(mi)
	# pocket: a smaller sheet just in front of the skirt, with a stitched top and a middle seam
	var pk: Array = []
	for j in 5:
		var row: Array = []
		for i in 7:
			row.append(_apron_pt(hook, top, L, k, sd, 0.22 + 0.56 * i / 6.0, 0.54 + 0.17 * j / 4.0, 0.004))
		pk.append(row)
	var sp := SurfaceTool.new()
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		for i in 6:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				sp.set_uv(Vector2(float(q[0]) / 6.0, float(q[1]) / 4.0))
				sp.add_vertex(pk[q[1]][q[0]])
	sp.generate_normals()
	var pm := MeshInstance3D.new()
	pm.mesh = sp.commit()
	pm.material_override = m
	par.add_child(pm)
	Mk.tube(par, pk[0], 0.003 * k, seam)
	Mk.tube(par, [pk[0][3], pk[2][3], pk[4][3]], 0.0022 * k, seam)
	# hem and bib binding, neck strap over the hook, waist ties
	var hem: Array = []
	for i in nu + 1:
		hem.append(pts[nv][i])
	Mk.tube(par, hem, 0.004 * k, seam)
	Mk.tube(par, [pts[0][0], pts[0][6], pts[0][nu]], 0.004 * k, seam)
	var a: Vector3 = pts[0][0]
	var b: Vector3 = pts[0][nu]
	Mk.tube(par, [a, hook + Vector3(-0.06 * k, -0.07 * k, 0.012), hook + Vector3(0, 0.01, -0.004), hook + Vector3(0.06 * k, -0.07 * k, 0.012), b], 0.005 * k, m)
	for u in [0.0, 1.0]:
		var w := _apron_pt(hook, top, L, k, sd, u, 0.36, 0.002)
		var sx := -1.0 if u < 0.5 else 1.0
		Mk.tube(par, [w, w + Vector3(sx * 0.03 * k, -0.1 * k, 0.012 * k), w + Vector3(sx * 0.02 * k, -0.24 * k, 0.016 * k), w + Vector3(sx * 0.035 * k, -0.32 * k, 0.012 * k)], 0.006 * k, m)
	# a name tag on the bib
	var tg := _apron_pt(hook, top, L, k, sd, 0.68, 0.1, 0.003)
	Mk.box(par, Vector3(0.06 * k, 0.022 * k, 0.002), tg, Mk.mat(Color("#fbfaf6"), 0.7))


func _apron_pt(hook: Vector3, top: float, L: float, k: float, sd: float, u: float, v: float, lift: float) -> Vector3:
	var w := 0.2
	if v >= 0.36:
		w = 0.5 + 0.07 * (v - 0.36) / 0.64
	elif v > 0.12:
		var t := (v - 0.12) / 0.24
		w = 0.2 + 0.3 * t * t
	var uc := u * 2.0 - 1.0
	var hang := smoothstep(0.3, 1.0, v)
	var z := 0.03 + 0.012 * sin(uc * 7.0 + sd) * hang + 0.006 * sin(uc * 13.0 + sd * 2.1) * v - 0.026 * uc * uc * smoothstep(0.36, 1.0, v)
	var x := (u - 0.5) * w + 0.006 * sin(v * 4.0 + sd)
	return Vector3(hook.x + x * k, top - v * L, hook.z + z * k + lift)
