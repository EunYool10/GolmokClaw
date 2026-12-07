class_name Upstairs
extends Node3D
## 2층 (1.7): the lounge by the window, the 놀이방 behind the old back wall (capsule corner,
## photo booth, prize counter, punch and rhythm machines) and the staff locker room beside it.
## Everything is placed in 2층's own frame: Floors.O2 + the local position.

## Backdrops of the photo booth: [background, pattern, border of the printed photo].
const BOOTH_BG := [["#f6c3d1", "#fff6f8", "#ffffff"], ["#a9d8f5", "#ffffff", "#fdfbf4"], ["#bfe8d6", "#a6dcc4", "#fff8e8"], ["#26325a", "#ffd65a", "#1d2440"]]
## Whose locker each one is (for the prompt) and the name card on its door.
const LOCKER_WHO := ["내", "점장님", "주말 알바", "청소 도구", "정비 도구", "빈"]
const LOCKER_TAG := ["알바생", "점장", "주말 알바", "청소", "정비", ""]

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
var booth_date: Label3D
var booth_print: MeshInstance3D
var booth_print_mat: StandardMaterial3D
var stool_top := Vector3.ZERO
var big_root: Node3D
var badge_root: Node3D
var badge_items: Array = []
var fig_root: Node3D
var fig_items: Array = []
var lockers: Array = []
var can_out: Node3D
var can_mat: StandardMaterial3D
var _bg_tex: Array = []


static func P(v: Vector3) -> Vector3:
	return Floors.O2 + v


func build() -> void:
	_hall()
	_capsule_corner()
	_booth()
	_counter()
	_punch()
	_rhythm()
	_locker_room()
	_lounge()
	_ceiling()
	refresh()


func refresh() -> void:
	refresh_big()
	_refresh_badges()
	_refresh_figs()
	_lucky_show()


# --- 놀이방 shell -------------------------------------------------------------------------

func _hall() -> void:
	var wall := Mk.mat(Color("#2f4a45"), 0.85)
	var low := Mk.mat(Color("#22352f"), 0.7)
	Mk.box(self, Vector3(0.1, 2.8, 6.05), P(Vector3(-2.65, 1.4, -5.475)), wall)
	Mk.box(self, Vector3(5.4, 2.8, 0.1), P(Vector3(0, 1.4, -8.5)), wall)
	Mk.box(self, Vector3(0.1, 2.8, 1.9), P(Vector3(2.65, 1.4, -7.55)), wall)
	Mk.box(self, Vector3(0.1, 2.8, 3.35), P(Vector3(2.65, 1.4, -4.125)), wall)
	Mk.box(self, Vector3(0.1, 0.75, 0.8), P(Vector3(2.65, 2.425, -6.2)), wall)
	Mk.box(self, Vector3(5.4, 0.06, 6.05), P(Vector3(0, 2.83, -5.475)), Mk.mat(Color("#1b1e24"), 0.9))
	var flm := Mk.tex_mat(Mk.tiles(Color("#a77b4f"), Color("#9a7047"), Color("#6f4e31")), 0.6, Vector3(6, 6, 1))
	flm.uv1_triplanar = true
	flm.uv1_world_triplanar = true
	flm.uv1_scale = Vector3(0.55, 0.55, 0.55)
	Mk.box(self, Vector3(5.2, 0.02, 5.9), P(Vector3(0, -0.01, -5.45)), flm)
	Mk.box(self, Vector3(1.1, 0.02, 0.1), P(Vector3(-1.9, -0.01, -2.45)), flm)
	# low painted band all round
	Mk.box(self, Vector3(0.02, 0.8, 5.92), P(Vector3(-2.59, 0.4, -5.47)), low)
	Mk.box(self, Vector3(5.16, 0.8, 0.02), P(Vector3(0, 0.4, -8.44)), low)
	Mk.box(self, Vector3(0.02, 0.8, 1.83), P(Vector3(2.59, 0.4, -7.515)), low)
	Mk.box(self, Vector3(0.02, 0.8, 3.29), P(Vector3(2.59, 0.4, -4.155)), low)
	Mk.box(self, Vector3(0.13, 0.8, 0.02), P(Vector3(-2.515, 0.4, -2.51)), low)
	Mk.box(self, Vector3(3.93, 0.8, 0.02), P(Vector3(0.615, 0.4, -2.51)), low)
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
	Mk.box(self, Vector3(0.02, 0.26, 1.7), P(Vector3(-2.59, 2.08, -3.9)), Mk.mat(Color("#d8453f"), 0.5))
	var t := fl._text(self, "캡슐 뽑기 코너", P(Vector3(-2.578, 2.08, -3.9)), 150, Color("#fff7ea"), Mk.font_pen, 0.0006, 90.0)
	t.modulate = Color("#fff7ea")
	# a bin for empty capsules: a white body on a dark plinth, a window in front showing the empty
	# halves inside, a blue lid with a round mouth, and its label
	var bx := P(Vector3(-2.4, 0, -5.02))
	var bw := Mk.mat(Color("#eeece6"), 0.45)
	var blue := Mk.mat(Color("#3a78c9"), 0.45)
	Mk.box(self, Vector3(0.3, 0.03, 0.38), bx + Vector3(0, 0.015, 0), Mk.mat(Color("#2a2c31"), 0.7))
	Mk.soft(self, Vector3(0.22, 0.6, 0.4), bx + Vector3(-0.06, 0.33, 0), bw, 0.02)
	Mk.box(self, Vector3(0.1, 0.23, 0.4), bx + Vector3(0.1, 0.515, 0), bw)
	Mk.box(self, Vector3(0.1, 0.06, 0.4), bx + Vector3(0.1, 0.06, 0), bw)
	for sz in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.1, 0.31, 0.06), bx + Vector3(0.1, 0.245, sz * 0.17), bw)
	Mk.box(self, Vector3(0.004, 0.31, 0.28), bx + Vector3(0.048, 0.245, 0), Mk.mat(Color("#c9cdd1"), 0.7))
	var crng := RandomNumberGenerator.new()
	crng.seed = 77
	var pastel := ["#f6c3d1", "#a9d8f5", "#bfe8d6", "#fff1a8", "#d9c8f2", "#ffd0a8"]
	for k in 14:
		var cp2 := bx + Vector3(crng.randf_range(0.075, 0.125), 0.11 + crng.randf_range(0.0, 0.07) + (0.04 if k > 8 else 0.0), crng.randf_range(-0.11, 0.11))
		var half := Mk.sph(self, 0.028, cp2, Mk.mat(Color(pastel[k % pastel.size()]), 0.35), Vector3(1, 0.55, 1), 14)
		half.rotation_degrees = Vector3(crng.randf_range(-60, 60), crng.randf_range(0, 180), crng.randf_range(-60, 60))
	Mk.box(self, Vector3(0.004, 0.31, 0.28), bx + Vector3(0.152, 0.245, 0), Mk.glass(Color(0.85, 0.92, 1.0, 0.22)))
	Mk.soft(self, Vector3(0.36, 0.05, 0.43), bx + Vector3(0, 0.655, 0), blue, 0.02)
	Mk.cyl(self, 0.08, 0.012, bx + Vector3(0.02, 0.684, 0), Mk.mat(Color("#2f62a8"), 0.4), Vector3.ZERO, -1.0, 28)
	Mk.cyl(self, 0.064, 0.004, bx + Vector3(0.02, 0.6905, 0), Mk.mat(Color("#0e0f11"), 0.9), Vector3.ZERO, -1.0, 24)
	Mk.box(self, Vector3(0.003, 0.09, 0.32), bx + Vector3(0.1515, 0.53, 0), Mk.mat(Color("#3a78c9"), 0.5))
	var bl := fl._text(self, "빈 캡슐 수거함", bx + Vector3(0.154, 0.53, 0), 56, Color("#ffffff"), Mk.font_b, 0.0006, 90.0, false)
	bl.modulate = Color("#ffffff")
	Mk.box(self, Vector3(0.01, 0.1, 0.32), P(Vector3(-2.585, 0.95, -5.02)), Mk.mat(Color("#fbfaf6"), 0.9))
	fl._text(self, "빈 캡슐은 여기에", P(Vector3(-2.579, 0.95, -5.02)), 48, Color("#2b2723"), Mk.font_b, 0.0005, 90.0)
	fl._block(Vector3(0.36, 0.7, 0.43), P(Vector3(-2.4, 0.35, -5.02)))
	# cork board of badges
	Mk.box(self, Vector3(0.03, 0.62, 0.9), P(Vector3(-2.585, 1.45, -5.62)), Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(self, Vector3(0.01, 0.56, 0.84), P(Vector3(-2.565, 1.45, -5.62)), Mk.tex_mat(Mk.dots(Color("#c9a675"), Color("#bb9663"), 128), 0.95, Vector3(7, 5, 1)))
	Mk.box(self, Vector3(0.004, 0.09, 0.3), P(Vector3(-2.558, 1.82, -5.62)), Mk.mat(Color("#fbfaf6"), 0.95))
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
	Mk.box(self, Vector3(0.78, 0.06, 0.36), c + Vector3(0, 0.03, 0), Mk.mat(Color("#2a2c31"), 0.6))
	Mk.box(self, Vector3(0.8, 0.68, 0.4), c + Vector3(0, 0.4, 0), lam)
	Mk.box(self, Vector3(0.004, 0.6, 0.002), c + Vector3(0, 0.38, 0.201), Mk.mat(Color("#cfcac0"), 0.6))
	for sx in [-0.06, 0.06]:
		Mk.box(self, Vector3(0.012, 0.08, 0.012), c + Vector3(sx, 0.36, 0.206), alu)
	Mk.box(self, Vector3(0.8, 0.012, 0.4), c + Vector3(0, 0.746, 0), alu)
	Mk.box(self, Vector3(0.76, 0.006, 0.36), c + Vector3(0, 0.755, 0), Mk.fabric(Color("#2a2d3a")))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.box(self, Vector3(0.02, 0.96, 0.02), c + Vector3(sx * 0.39, 1.23, sz * 0.19), alu)
	Mk.box(self, Vector3(0.8, 0.04, 0.4), c + Vector3(0, 1.73, 0), lam)
	Mk.box(self, Vector3(0.8, 0.012, 0.4), c + Vector3(0, 1.704, 0), alu)
	Mk.box(self, Vector3(0.72, 0.008, 0.02), c + Vector3(0, 1.694, 0.12), Mk.glow(Color("#fff3df"), 2.4))
	var cl := OmniLight3D.new()
	cl.position = c + Vector3(0, 1.55, 0.05)
	cl.omni_range = 1.1
	cl.light_energy = 0.35
	cl.light_color = Color(1.0, 0.95, 0.88)
	add_child(cl)
	Mk.box(self, Vector3(0.76, 0.94, 0.004), c + Vector3(0, 1.225, -0.188), Mk.mat(Color("#c9d6dc"), 0.05, 0.9))
	Mirror.make(self, Vector2(0.76, 0.94), c + Vector3(0, 1.225, -0.1855))
	Mk.box(self, Vector3(0.74, 0.01, 0.34), c + Vector3(0, 1.2, 0), Mk.glass(Color(0.85, 0.93, 1.0, 0.25)))
	Mk.box(self, Vector3(0.74, 0.012, 0.006), c + Vector3(0, 1.2, 0.17), alu)
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.004, 0.94, 0.36), c + Vector3(sx * 0.388, 1.225, 0), gl)
	Mk.box(self, Vector3(0.39, 0.94, 0.004), c + Vector3(-0.185, 1.225, 0.192), gl)
	Mk.box(self, Vector3(0.39, 0.94, 0.004), c + Vector3(0.185, 1.225, 0.198), gl)
	Mk.box(self, Vector3(0.01, 0.94, 0.012), c + Vector3(0.0, 1.225, 0.196), alu)
	Mk.cyl(self, 0.008, 0.01, c + Vector3(0, 0.8, 0.205), Mk.chrome(), Vector3(90, 0, 0), -1.0, 12)
	Mk.box(self, Vector3(0.36, 0.07, 0.004), c + Vector3(0, 0.62, 0.202), Mk.mat(Color("#fbfaf6"), 0.95))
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

func _booth() -> void:
	var shell := Mk.mat(Color("#e8665a"), 0.5)
	var cream := Mk.mat(Color("#f4efe4"), 0.6)
	var dark := Mk.mat(Color("#1d1f24"), 0.5)
	var c := P(Vector3(-1.9, 0, -7.7))
	Mk.box(self, Vector3(1.3, 2.15, 0.05), c + Vector3(0, 1.075, -0.625), shell)
	Mk.box(self, Vector3(0.05, 2.15, 1.2), c + Vector3(-0.625, 1.075, 0), shell)
	Mk.box(self, Vector3(0.05, 2.15, 1.2), c + Vector3(0.625, 1.075, 0), shell)
	Mk.box(self, Vector3(1.3, 0.05, 1.3), c + Vector3(0, 2.175, 0), shell)
	Mk.box(self, Vector3(0.22, 2.15, 0.05), c + Vector3(-0.54, 1.075, 0.625), shell)
	Mk.box(self, Vector3(0.22, 2.15, 0.05), c + Vector3(0.54, 1.075, 0.625), shell)
	Mk.box(self, Vector3(0.86, 0.3, 0.05), c + Vector3(0, 2.0, 0.625), shell)
	# white band round the outside
	Mk.box(self, Vector3(0.006, 0.08, 1.3), c + Vector3(0.653, 1.72, 0), cream)
	Mk.box(self, Vector3(0.22, 0.08, 0.006), c + Vector3(-0.54, 1.72, 0.653), cream)
	Mk.box(self, Vector3(0.22, 0.08, 0.006), c + Vector3(0.54, 1.72, 0.653), cream)
	# sign on the roof
	Mk.box(self, Vector3(0.9, 0.22, 0.06), c + Vector3(0, 2.31, 0.58), cream)
	var sl := fl._text(self, "사진 부스", c + Vector3(0, 2.31, 0.611), 150, Color("#e8665a"), Mk.dot_b, 0.0006, 0.0, false)
	sl.modulate = Color("#e8665a")
	# curtain drawn over the camera side of the opening
	Mk.cyl(self, 0.008, 0.88, c + Vector3(0, 1.82, 0.585), Mk.chrome(), Vector3(0, 0, 90))
	var cur := Mk.fabric(Color("#3f4a8a"))
	for k in 7:
		Mk.box(self, Vector3(0.062, 1.22, 0.012), c + Vector3(0.06 + k * 0.058, 1.2, 0.585 + (0.012 if k % 2 == 0 else -0.012)), cur)
	# backdrop, stool, camera
	booth_bg_mat = StandardMaterial3D.new()
	booth_bg_mat.roughness = 0.9
	booth_bg_mat.uv1_scale = Vector3(3, 3, 1)
	set_backdrop(0)
	Mk.box(self, Vector3(0.01, 1.4, 1.2), c + Vector3(-0.595, 1.0, 0), booth_bg_mat)
	booth_date = fl._text(self, "", c + Vector3(-0.588, 0.86, -0.1), 34, Color("#2b2723"), Mk.font_b, 0.0005, 90.0)
	# floor mat and a padded bench in front of the backdrop
	Mk.box(self, Vector3(1.16, 0.008, 1.16), c + Vector3(0, 0.004, 0), Mk.mat(Color("#2a2c31"), 0.9))
	var wood := Mk.mat(Color("#6b4a33"), 0.6)
	Mk.box(self, Vector3(0.34, 0.43, 0.88), c + Vector3(-0.32, 0.215, 0), wood)
	Mk.soft(self, Vector3(0.4, 0.07, 0.92), c + Vector3(-0.3, 0.465, 0), Mk.fabric(Color("#2e3442")), 0.03)
	stool_top = c + Vector3(-0.15, 0.5, 0)
	# the camera unit facing the bench: a touch screen, the lens in a ring light at the sitter's eye
	# height, a speaker grille and the shutter button, and a soft light on either side
	var unit := Mk.mat(Color("#24262b"), 0.45, 0.2)
	Mk.soft(self, Vector3(0.05, 0.98, 0.62), c + Vector3(0.575, 0.97, 0), unit, 0.02)
	Mk.box(self, Vector3(0.004, 0.25, 0.4), c + Vector3(0.549, 1.2, 0), Mk.glow(Color("#cfe6ff"), 0.6))
	Mk.box(self, Vector3(0.003, 0.02, 0.4), c + Vector3(0.549, 1.06, 0), Mk.mat(Color("#3a3d44"), 0.4))
	Mk.cyl(self, 0.042, 0.014, c + Vector3(0.547, 0.66, 0), Mk.mat(Color("#0b0c0e"), 0.15, 0.3), Vector3(0, 0, 90), -1.0, 24)
	var ring: Array = []
	for k in 24:
		var ra := TAU * k / 24.0
		ring.append(c + Vector3(0.545, 0.66 + sin(ra) * 0.08, cos(ra) * 0.08))
	Mk.tube(self, ring, 0.009, Mk.glow(Color("#fff8ee"), 1.6), true)
	Mk.box(self, Vector3(0.003, 0.05, 0.18), c + Vector3(0.549, 0.5, 0), Mk.tex_mat(Mk.dots(Color("#2a2c31"), Color("#0b0c0e"), 64), 0.8, Vector3(6, 2, 1)))
	Mk.cyl(self, 0.03, 0.012, c + Vector3(0.546, 0.56, 0.22), Mk.glow(Color("#ff5a4e"), 0.8), Vector3(0, 0, 90), -1.0, 20)
	Mk.cyl(self, 0.036, 0.006, c + Vector3(0.549, 0.56, 0.22), Mk.chrome(), Vector3(0, 0, 90), -1.0, 20)
	for sz in [-1.0, 1.0]:
		var sb := Node3D.new()
		sb.position = c + Vector3(0.52, 1.15, sz * 0.44)
		sb.rotation_degrees.y = -sz * 30.0
		add_child(sb)
		Mk.soft(sb, Vector3(0.06, 0.62, 0.18), Vector3.ZERO, Mk.mat(Color("#e9e6df"), 0.5), 0.02)
		Mk.box(sb, Vector3(0.004, 0.56, 0.14), Vector3(-0.031, 0, 0), Mk.glow(Color("#fff6ea"), 1.1))
	Mk.box(self, Vector3(1.0, 0.02, 1.0), c + Vector3(0, 2.14, 0), Mk.glow(Color("#fff6ea"), 0.9))
	# a mirror and a rail of props on the back wall
	Mk.box(self, Vector3(0.3, 0.42, 0.004), c + Vector3(-0.1, 1.45, -0.599), Mk.mat(Color("#f4efe4"), 0.6))
	Mk.box(self, Vector3(0.27, 0.39, 0.004), c + Vector3(-0.1, 1.45, -0.596), Mk.mat(Color("#d7dde2"), 0.04, 0.95))
	Mirror.make(self, Vector2(0.27, 0.39), c + Vector3(-0.1, 1.45, -0.5935))
	Mk.cyl(self, 0.008, 0.4, c + Vector3(0.33, 1.64, -0.57), Mk.chrome(), Vector3(0, 0, 90), -1.0, 10)
	for hx in [0.2, 0.33, 0.46]:
		Mk.cyl(self, 0.004, 0.03, c + Vector3(hx, 1.625, -0.57), Mk.chrome(), Vector3.ZERO, -1.0, 6)
	var band: Array = []
	for k in 13:
		var ba := PI * k / 12.0
		band.append(c + Vector3(0.2 + cos(ba) * 0.06, 1.55 + sin(ba) * 0.06, -0.565))
	Mk.tube(self, band, 0.006, Mk.mat(Color("#f29bb4"), 0.5))
	for ex in [-0.028, 0.028]:
		Mk.sph(self, 0.032, c + Vector3(0.2 + ex, 1.64, -0.567), Mk.fabric(Color("#f6f2ee")), Vector3(0.45, 1.0, 0.3), 12)
	for gx in [-0.032, 0.032]:
		var lensr: Array = []
		for k in 16:
			var ga := TAU * k / 16.0
			lensr.append(c + Vector3(0.33 + gx + cos(ga) * 0.027, 1.53 + sin(ga) * 0.027, -0.566))
		Mk.tube(self, lensr, 0.005, Mk.mat(Color("#141518"), 0.4), true)
	Mk.box(self, Vector3(0.012, 0.006, 0.006), c + Vector3(0.33, 1.535, -0.566), Mk.mat(Color("#141518"), 0.4))
	Mk.tube(self, [c + Vector3(0.33, 1.56, -0.566), c + Vector3(0.33, 1.625, -0.568)], 0.002, Mk.mat(Color("#141518"), 0.4))
	var crown: Array = []
	for k in 9:
		crown.append(c + Vector3(0.42 + k * 0.01, 1.52 + (0.035 if k % 2 == 0 else 0.0), -0.566))
	Mk.tube(self, crown, 0.005, Mk.mat(Color("#e8c34a"), 0.3, 0.7))
	Mk.box(self, Vector3(0.09, 0.015, 0.008), c + Vector3(0.46, 1.515, -0.566), Mk.mat(Color("#e8c34a"), 0.3, 0.7))
	Mk.tube(self, [c + Vector3(0.46, 1.555, -0.566), c + Vector3(0.46, 1.625, -0.568)], 0.002, Mk.mat(Color("#e8c34a"), 0.3, 0.7))
	fl._light(c + Vector3(0.2, 1.6, 0), 2.2, 0.9, Color(1.0, 0.97, 0.94))
	# outside, facing the room: sample photos, price and the slot the photo comes out of
	var cols := ["#f6c3d1", "#a9d8f5", "#bfe8d6", "#26325a"]
	for k in 4:
		var sp := c + Vector3(0.655, 1.5 - int(k / 2.0) * 0.21, -0.12 + (k % 2) * 0.24)
		Mk.box(self, Vector3(0.004, 0.18, 0.14), sp, Mk.mat(Color("#ffffff"), 0.6))
		Mk.box(self, Vector3(0.004, 0.13, 0.11), sp + Vector3(0.002, 0.012, 0), Mk.mat(Color(cols[k]), 0.6))
	Mk.box(self, Vector3(0.004, 0.08, 0.36), c + Vector3(0.655, 1.12, 0), cream)
	fl._text(self, "사진 한 장 · 코인 2개", c + Vector3(0.658, 1.12, 0), 50, Color("#2b2723"), Mk.font_b, 0.0005, 90.0)
	Mk.box(self, Vector3(0.012, 0.03, 0.18), c + Vector3(0.656, 0.97, 0), dark)
	Mk.box(self, Vector3(0.08, 0.01, 0.2), c + Vector3(0.69, 0.84, 0), Mk.chrome())
	booth_print_mat = StandardMaterial3D.new()
	booth_print_mat.roughness = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.13)
	booth_print = Mk.part(self, q, c + Vector3(0.664, 0.9, 0), booth_print_mat, Vector3(0, 90, 0))
	booth_print.visible = false
	fl._block(Vector3(1.32, 2.2, 1.32), c + Vector3(0, 1.1, 0))
	fl._usable("booth", Vector3(0.9, 1.7, 0.1), c + Vector3(0, 0.95, 0.66))


func set_backdrop(i: int) -> void:
	if _bg_tex.is_empty():
		for k in BOOTH_BG.size():
			_bg_tex.append(ImageTexture.create_from_image(_backdrop_img(k)))
	booth_bg_mat.albedo_texture = _bg_tex[i]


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
	small.resize(184, 240, Image.INTERPOLATE_BILINEAR)
	booth_print_mat.albedo_texture = ImageTexture.create_from_image(small)
	var c := P(Vector3(-1.9, 0, -7.7))
	booth_print.position = c + Vector3(0.664, 0.97, 0)
	booth_print.visible = true
	var tw := create_tween()
	tw.tween_property(booth_print, "position:y", c.y + 0.9, 0.9).set_trans(Tween.TRANS_SINE)


# --- 경품 교환소 (counter in the middle, big plushes on the shelf behind) -------------------------

func _counter() -> void:
	var wood := Mk.mat(Color("#8a5f3c"), 0.6)
	var c := P(Vector3(0.05, 0, -7.4))
	Mk.box(self, Vector3(1.9, 0.98, 0.5), c + Vector3(0, 0.49, 0), wood)
	Mk.box(self, Vector3(1.96, 0.04, 0.56), c + Vector3(0, 1.0, 0), Mk.mat(Color("#e9e4d8"), 0.45))
	Mk.box(self, Vector3(1.86, 0.62, 0.01), c + Vector3(0, 0.55, 0.255), Mk.mat(Color("#f2c14e"), 0.55))
	fl._text(self, "경품 교환", c + Vector3(0, 0.64, 0.261), 150, Color("#2b2723"), Mk.dot_b, 0.0006)
	fl._text(self, "겹친 인형을 새 인형으로 바꿔 드려요", c + Vector3(0, 0.47, 0.261), 52, Color("#2b2723"), Mk.font_b, 0.0005)
	# bell and a price card
	Mk.cyl(self, 0.045, 0.012, c + Vector3(0.6, 1.026, 0.08), Mk.mat(Color("#2a2c31"), 0.5), Vector3.ZERO, -1.0, 20)
	Mk.sph(self, 0.04, c + Vector3(0.6, 1.034, 0.08), Mk.chrome(), Vector3(1, 0.7, 1), 16)
	Mk.cyl(self, 0.006, 0.02, c + Vector3(0.6, 1.07, 0.08), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	var card := Node3D.new()
	card.position = c + Vector3(-0.55, 1.12, 0.1)
	card.rotation_degrees.x = -12.0
	add_child(card)
	Mk.box(card, Vector3(0.34, 0.2, 0.006), Vector3.ZERO, Mk.mat(Color("#fbfaf6"), 0.9))
	var pl := Mk.label(card, "겹친 인형 3개 → 새 인형\n겹친 인형 10개 → 큰 인형", Vector3(0, 0, 0.0035), 40, Color("#2b2723"), Mk.font_b, 0.0005)
	pl.shaded = true
	fl._block(Vector3(2.0, 1.1, 0.6), c + Vector3(0, 0.55, 0))
	fl._usable("prize", Vector3(1.9, 0.5, 0.1), c + Vector3(0, 0.9, 0.3))
	# shelf for the big plushes against the back wall
	var s := P(Vector3(0.05, 0, -8.17))
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.03, 2.33, 0.48), s + Vector3(sx * 1.065, 1.165, 0), wood)
	Mk.box(self, Vector3(2.1, 1.1, 0.46), s + Vector3(0, 0.55, 0), wood)
	Mk.box(self, Vector3(2.1, 0.025, 0.46), s + Vector3(0, 1.72, 0), wood)
	Mk.box(self, Vector3(2.1, 0.025, 0.46), s + Vector3(0, 2.31, 0), wood)
	Mk.box(self, Vector3(2.1, 2.33, 0.01), s + Vector3(0, 1.165, -0.235), Mk.mat(Color("#f6e7c8"), 0.9))
	Mk.box(self, Vector3(1.6, 0.24, 0.02), P(Vector3(0.05, 2.56, -8.44)), Mk.mat(Color("#fbfaf6"), 0.9))
	var tl := fl._text(self, "경품 교환소", P(Vector3(0.05, 2.56, -8.428)), 150, Color("#e8665a"), Mk.font_pen, 0.0006)
	tl.modulate = Color("#e8665a")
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
		var base := s + Vector3(-0.72 + (i % 4) * 0.48, [1.1, 1.7325][tier], 0.02)
		var nm := "빈 자리"
		if i < shown.size():
			var t := Plush.by_id(str(shown[i]))
			nm = str(t.name)
			var v := Plush.visual(t)
			big_root.add_child(v)
			v.rotation_degrees.y = [-8.0, 4.0, -4.0, 8.0][i % 4]
			var tb := Transform3D(v.basis.orthonormalized(), Vector3.ZERO) * v.get_aabb()
			var room := Vector3(0.44, 0.52, 0.42)
			var k := minf(room.x / maxf(tb.size.x, 0.001), minf(room.y / maxf(tb.size.y, 0.001), room.z / maxf(tb.size.z, 0.001)))
			v.scale = Vector3.ONE * k
			var cc := tb.get_center()
			v.position = base + Vector3(-cc.x * k, -tb.position.y * k + 0.001, -cc.z * k)
		var cy := 1.06 if tier == 0 else 1.68
		Mk.box(big_root, Vector3(0.2, 0.05, 0.004), Vector3(base.x, cy, s.z + 0.232), Mk.mat(Color("#fbfaf6"), 0.95))
		var l := fl._text(big_root, nm, Vector3(base.x, cy, s.z + 0.235), 36, Color("#2b2723") if i < shown.size() else Color("#8b847a"), Mk.font_b, 0.0005)
		l.width = 380.0
		l.autowrap_mode = TextServer.AUTOWRAP_OFF


# --- 펀치 세기 (right wall, facing the room) -------------------------------------------------

func _punch() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(2.27, 0, -3.45))
	n.rotation_degrees.y = -90.0
	add_child(n)
	var red := Mk.mat(Color("#c8323d"), 0.45)
	var dark := Mk.mat(Color("#1d1f24"), 0.5)
	var yel := Mk.mat(Color("#f2c14e"), 0.5)
	Mk.box(n, Vector3(0.7, 0.9, 0.55), Vector3(0, 0.45, -0.025), red)
	Mk.box(n, Vector3(0.7, 1.5, 0.25), Vector3(0, 1.65, -0.175), dark)
	Mk.box(n, Vector3(0.64, 0.06, 0.006), Vector3(0, 0.78, 0.253), yel)
	Mk.box(n, Vector3(0.64, 0.06, 0.006), Vector3(0, 0.12, 0.253), yel)
	fl._text(n, "펀치 세기", Vector3(0, 0.5, 0.252), 130, Color("#fff7ea"), Mk.dot_b, 0.0006).modulate = Color("#fff7ea")
	fl._text(n, "코인 1개 · 900점이 넘으면 코인을 돌려받아요", Vector3(0, 0.34, 0.252), 40, Color("#fff7ea"), Mk.font_b, 0.0005).modulate = Color("#fff7ea")
	Mk.box(n, Vector3(0.08, 0.12, 0.02), Vector3(0.22, 0.64, 0.26), Mk.chrome())
	Mk.box(n, Vector3(0.008, 0.06, 0.004), Vector3(0.22, 0.645, 0.272), dark)
	Mk.box(n, Vector3(0.7, 0.012, 0.41), Vector3(0, 0.006, 0.48), Mk.mat(Color("#2a2c31"), 0.9))
	Mk.box(n, Vector3(0.7, 0.013, 0.04), Vector3(0, 0.0065, 0.705), yel)
	# score screen, power gauge and the lit sign on top
	Mk.box(n, Vector3(0.56, 0.3, 0.012), Vector3(0, 2.02, -0.044), Mk.mat(Color("#08090b"), 0.3))
	punch_l = fl._text(n, "000", Vector3(0, 2.05, -0.036), 220, Color("#ff5a3c"), Mk.dot_b, 0.0006, 0.0, false)
	punch_l.modulate = Color("#ff5a3c")
	punch_best_l = fl._text(n, "최고 000", Vector3(0, 1.92, -0.036), 52, Color("#ffb54a"), Mk.dot_b, 0.0006, 0.0, false)
	punch_best_l.modulate = Color("#ffb54a")
	Mk.box(n, Vector3(0.52, 0.06, 0.008), Vector3(0, 2.25, -0.046), Mk.mat(Color("#2a2c31"), 0.5))
	gauge = Node3D.new()
	gauge.position = Vector3(-0.245, 2.25, -0.04)
	gauge.scale.x = 0.02
	n.add_child(gauge)
	Mk.box(gauge, Vector3(0.49, 0.04, 0.004), Vector3(0.245, 0, 0), Mk.glow(Color("#ff8a3c"), 2.0))
	Mk.box(n, Vector3(0.74, 0.18, 0.3), Vector3(0, 2.49, -0.15), Mk.glow(Color("#ffd65a"), 1.1))
	fl._text(n, "펀치!", Vector3(0, 2.49, 0.002), 140, Color("#c8323d"), Mk.dot_b, 0.0006, 0.0, false).modulate = Color("#c8323d")
	# the pad on its arm; it rests folded up and swings down for a play
	Mk.box(n, Vector3(0.06, 0.06, 0.36), Vector3(0, 1.4, 0.13), Mk.chrome())
	bag = Node3D.new()
	bag.position = Vector3(0, 1.4, 0.3)
	n.add_child(bag)
	Mk.box(bag, Vector3(0.04, 0.22, 0.04), Vector3(0, -0.1, 0.04), dark)
	Mk.sph(bag, 0.13, Vector3(0, -0.32, 0.12), Mk.mat(Color("#d8453f"), 0.35), Vector3(1.0, 1.2, 0.85), 20)
	Mk.sph(bag, 0.07, Vector3(0, -0.32, 0.215), Mk.mat(Color("#f4f1ea"), 0.4), Vector3(1, 1, 0.25), 16)
	bag.rotation_degrees.x = -190.0
	set_punch_best()
	fl._block(Vector3(0.56, 2.6, 0.72), P(Vector3(2.32, 1.3, -3.45)))
	fl._usable("punch", Vector3(0.1, 0.8, 0.7), P(Vector3(2.0, 1.0, -3.45)))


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
	var wall := Mk.mat(Color("#cfd3d1"), 0.9)
	Mk.box(self, Vector3(0.1, 2.8, 3.1), P(Vector3(5.45, 1.4, -7.0)), wall)
	Mk.box(self, Vector3(2.8, 2.8, 0.1), P(Vector3(4.1, 1.4, -8.5)), wall)
	Mk.box(self, Vector3(2.8, 2.8, 0.1), P(Vector3(4.1, 1.4, -5.5)), wall)
	Mk.box(self, Vector3(0.01, 2.8, 1.85), P(Vector3(2.705, 1.4, -7.525)), wall)
	Mk.box(self, Vector3(0.01, 2.8, 0.25), P(Vector3(2.705, 1.4, -5.675)), wall)
	Mk.box(self, Vector3(0.01, 0.75, 0.8), P(Vector3(2.705, 2.425, -6.2)), wall)
	Mk.box(self, Vector3(2.8, 0.06, 3.1), P(Vector3(4.1, 2.83, -7.0)), Mk.mat(Color("#e4e6e3"), 0.9))
	Mk.box(self, Vector3(2.7, 0.02, 2.9), P(Vector3(4.05, -0.01, -7.0)), Mk.tex_mat(Mk.tiles(Color("#a4abae"), Color("#9aa1a4"), Color("#7d8487")), 0.7, Vector3(5, 5, 1)))
	Mk.box(self, Vector3(0.1, 0.02, 0.8), P(Vector3(2.65, -0.009, -6.2)), Mk.mat(Color("#b9bdc2"), 0.35, 0.8))
	Mk.box(self, Vector3(0.6, 0.03, 0.6), P(Vector3(4.05, 2.785, -7.0)), Mk.glow(Color("#f4f7ff"), 2.0))
	fl._light(P(Vector3(4.05, 2.45, -7.0)), 3.6, 0.7, Color(1.0, 0.98, 0.95))
	Mk.probe(self, P(Vector3(4.05, 1.4, -7.0)), Vector3(2.7, 2.8, 2.9))
	fl._block(Vector3(0.2, 3.0, 3.2), P(Vector3(5.5, 1.5, -7.0)))
	fl._block(Vector3(3.0, 3.0, 0.2), P(Vector3(4.1, 1.5, -8.55)))
	fl._block(Vector3(3.0, 3.0, 0.2), P(Vector3(4.1, 1.5, -5.45)))
	# the door from the 놀이방
	var pv := fl._door("locker_door", P(Vector3(2.65, 0, -5.8)), 0.8, 2.05, 90.0, -95.0, Mk.mat(Color("#e3ded2"), 0.6))
	Mk.box(pv, Vector3(0.34, 0.1, 0.004), Vector3(0.4, 1.55, -0.0245), Mk.mat(Color("#2f4a45"), 0.6))
	var dl := Mk.label(pv, "직원 사물함", Vector3(0.4, 1.55, -0.027), 64, Color("#fff7ea"), Mk.font_b, 0.0005)
	dl.rotation_degrees.y = 180.0
	for zz in [-0.04, 0.04]:
		Mk.box(pv, Vector3(0.12, 0.02, 0.02), Vector3(0.7, 1.0, zz), Mk.chrome())
	fl.doors["locker_door"].block = fl._block(Vector3(0.1, 2.1, 0.8), P(Vector3(2.65, 1.05, -6.2)))
	fl._usable("locker_door", Vector3(0.14, 1.6, 0.76), P(Vector3(2.58, 1.0, -6.2)))
	# six lockers on the far wall, a bench, a mirror, aprons on hooks
	var steel := Mk.mat(Color("#7d8f99"), 0.45, 0.3)
	var inside := Mk.mat(Color("#55626a"), 0.7, 0.2)
	var dmat := Mk.mat(Color("#8a9ca6"), 0.45, 0.3)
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
		lockers.append({"door": dpv, "open": false, "env": env})
		fl._usable("locker:%d" % i, Vector3(0.1, 1.7, 0.38), P(Vector3(4.86, 0.97, zc)))
	fl._block(Vector3(0.52, 1.9, 2.54), P(Vector3(5.16, 0.95, -7.1)))
	var wood := Mk.mat(Color("#b07e4f"), 0.6)
	Mk.box(self, Vector3(0.36, 0.05, 1.5), P(Vector3(4.0, 0.43, -7.1)), wood)
	for z in [-7.75, -6.45]:
		Mk.box(self, Vector3(0.3, 0.405, 0.05), P(Vector3(4.0, 0.2025, z)), Mk.mat(Color("#2a2c31"), 0.5, 0.5))
	fl._block(Vector3(0.4, 0.5, 1.55), P(Vector3(4.0, 0.25, -7.1)))
	Mk.box(self, Vector3(0.016, 0.96, 0.56), P(Vector3(2.718, 1.35, -7.7)), Mk.mat(Color("#f4f1ea"), 0.5))
	Mk.box(self, Vector3(0.01, 0.9, 0.5), P(Vector3(2.731, 1.35, -7.7)), Mk.mat(Color("#c9d6dc"), 0.12, 0.35))
	# two aprons hung on wall hooks
	Mk.box(self, Vector3(1.1, 0.05, 0.02), P(Vector3(3.6, 1.72, -8.44)), wood)
	for t in [[3.3, "#c8323d", 0.4], [3.9, "#3b4a63", 2.2]]:
		var hp := P(Vector3(float(t[0]), 1.72, -8.43))
		Mk.cyl(self, 0.006, 0.05, hp + Vector3(0, 0, 0.025), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
		Mk.cyl(self, 0.006, 0.025, hp + Vector3(0, 0.012, 0.05), Mk.chrome(), Vector3.ZERO, -1.0, 8)
		_apron(self, hp + Vector3(0, 0, 0.03), Color(str(t[1])), float(t[2]))
	# this week's shift sheet by the door
	Mk.box(self, Vector3(0.32, 0.42, 0.004), P(Vector3(3.3, 1.5, -5.552)), cream)
	var sh := fl._text(self, "이번 주 근무표", P(Vector3(3.3, 1.66, -5.5555)), 44, Color("#2b2723"), Mk.font_b, 0.0005, 180.0)
	sh.modulate = Color("#2b2723")
	for k in 6:
		Mk.box(self, Vector3(0.24, 0.006, 0.002), P(Vector3(3.3, 1.58 - k * 0.05, -5.5548)), Mk.mat(Color("#8b847a"), 0.9))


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
	# drink machine: white cabinet, lit window of samples with select buttons, coin column, take-out port
	var vn := Node3D.new()
	vn.position = P(Vector3(-0.6, 0, -2.04))
	add_child(vn)
	var shell := Mk.mat(Color("#e9ebec"), 0.35, 0.1)
	Mk.box(vn, Vector3(0.86, 1.83, 0.62), Vector3(0, 0.945, -0.04), shell)
	Mk.box(vn, Vector3(0.866, 0.06, 0.626), Vector3(0, 0.62, -0.04), Mk.mat(Color("#b8322e"), 0.4, 0.1))
	for sx in [-0.39, 0.39]:
		for sz in [-0.3, 0.26]:
			Mk.cyl(vn, 0.025, 0.03, Vector3(sx, 0.015, sz), steel, Vector3.ZERO, -1.0, 10)
	Mk.box(vn, Vector3(0.06, 1.83, 0.08), Vector3(-0.4, 0.945, 0.31), shell)
	Mk.box(vn, Vector3(0.2, 1.83, 0.08), Vector3(0.33, 0.945, 0.31), shell)
	Mk.box(vn, Vector3(0.6, 0.22, 0.08), Vector3(-0.07, 1.75, 0.31), shell)
	Mk.box(vn, Vector3(0.6, 0.17, 0.08), Vector3(-0.07, 0.115, 0.31), shell)
	Mk.box(vn, Vector3(0.6, 0.24, 0.08), Vector3(-0.07, 0.5, 0.31), shell)
	for x in [-0.35, 0.21]:
		Mk.box(vn, Vector3(0.04, 0.18, 0.08), Vector3(x, 0.29, 0.31), shell)
	Mk.box(vn, Vector3(0.52, 0.18, 0.01), Vector3(-0.07, 0.29, 0.21), dark)
	Mk.box(vn, Vector3(0.52, 0.01, 0.12), Vector3(-0.07, 0.205, 0.27), dark)
	Mk.box(vn, Vector3(0.52, 0.17, 0.006), Vector3(-0.07, 0.29, 0.345), Mk.glass(Color(0.1, 0.1, 0.12, 0.6)))
	fl._text(vn, "꺼내는 곳", Vector3(-0.07, 0.41, 0.351), 34, Color("#55595e"), Mk.font_b, 0.0005)
	# the lit window: three shelves of samples
	Mk.box(vn, Vector3(0.58, 1.0, 0.004), Vector3(-0.07, 1.13, 0.2), Mk.glow(Color("#eaf4ff"), 0.7))
	for r in 3:
		var by := 0.68 + r * 0.32
		Mk.box(vn, Vector3(0.58, 0.012, 0.1), Vector3(-0.07, by - 0.006, 0.25), white)
		Mk.box(vn, Vector3(0.58, 0.035, 0.01), Vector3(-0.07, by - 0.024, 0.3), white)
		for k in 5:
			var d: Array = Arcade.DRINKS[(r * 5 + k) % Arcade.DRINKS.size()]
			var x := -0.31 + k * 0.12
			if r < 2:
				Mk.cyl(vn, 0.032, 0.115, Vector3(x, by + 0.0575, 0.25), Mk.mat(d[2], 0.35, 0.2), Vector3.ZERO, -1.0, 18)
				Mk.cyl(vn, 0.0325, 0.03, Vector3(x, by + 0.06, 0.25), white, Vector3.ZERO, -1.0, 18)
				Mk.cyl(vn, 0.027, 0.005, Vector3(x, by + 0.117, 0.25), Mk.mat(Color("#c9ccd2"), 0.3, 0.8), Vector3.ZERO, -1.0, 18)
			else:
				Mk.cyl(vn, 0.03, 0.15, Vector3(x, by + 0.075, 0.25), Mk.glass(Color(d[2].r, d[2].g, d[2].b, 0.55)), Vector3.ZERO, -1.0, 18)
				Mk.cyl(vn, 0.012, 0.04, Vector3(x, by + 0.17, 0.25), Mk.glass(Color(0.9, 0.95, 1.0, 0.4)), Vector3.ZERO, 0.03, 14)
				Mk.cyl(vn, 0.013, 0.018, Vector3(x, by + 0.199, 0.25), Mk.mat(d[2], 0.5), Vector3.ZERO, -1.0, 14)
				Mk.cyl(vn, 0.0305, 0.05, Vector3(x, by + 0.08, 0.25), white, Vector3.ZERO, -1.0, 18)
			Mk.box(vn, Vector3(0.035, 0.014, 0.004), Vector3(x, by - 0.024, 0.306), Mk.glow(Color("#7fe08a"), 1.2))
	Mk.box(vn, Vector3(0.6, 1.02, 0.004), Vector3(-0.07, 1.13, 0.352), Mk.glass(Color(0.85, 0.92, 1.0, 0.12)))
	Mk.box(vn, Vector3(0.58, 0.18, 0.004), Vector3(-0.07, 1.75, 0.351), Mk.glow(Color("#2f6fb3"), 0.8))
	fl._text(vn, "시원한 음료", Vector3(-0.07, 1.75, 0.354), 110, Color("#fff7ea"), Mk.dot_b, 0.0006).modulate = Color("#fff7ea")
	# coin column: price screen, coin slot, return lever, card pad, return cup
	Mk.box(vn, Vector3(0.12, 0.05, 0.004), Vector3(0.33, 1.5, 0.352), Mk.mat(Color("#1e3b2a"), 0.3))
	fl._text(vn, "코인 1개", Vector3(0.33, 1.5, 0.355), 30, Color("#9dff9a"), Mk.dot_b, 0.0005, 0.0, false).modulate = Color("#9dff9a")
	Mk.box(vn, Vector3(0.07, 0.11, 0.01), Vector3(0.33, 1.32, 0.355), chr)
	Mk.box(vn, Vector3(0.006, 0.05, 0.004), Vector3(0.33, 1.325, 0.361), dark)
	Mk.box(vn, Vector3(0.03, 0.012, 0.03), Vector3(0.33, 1.2, 0.365), chr)
	Mk.box(vn, Vector3(0.1, 0.07, 0.004), Vector3(0.33, 1.04, 0.352), Mk.mat(Color("#2a2c31"), 0.4))
	Mk.box(vn, Vector3(0.08, 0.05, 0.01), Vector3(0.33, 0.85, 0.352), dark)
	# the cabinet's finish (1.8.1): a cap over the top, blue side panels, the door lock, a vented kick plate
	Mk.box(vn, Vector3(0.89, 0.035, 0.72), Vector3(0, 1.8775, 0.0), Mk.mat(Color("#d9dcdf"), 0.35, 0.2))
	var side := Mk.mat(Color("#2f6fb3"), 0.45)
	for sx in [-1.0, 1.0]:
		Mk.box(vn, Vector3(0.004, 1.1, 0.5), Vector3(sx * 0.4322, 1.24, -0.06), side)
		Mk.box(vn, Vector3(0.004, 0.02, 0.5), Vector3(sx * 0.4322, 0.67, -0.06), side)
	Mk.cyl(vn, 0.014, 0.012, Vector3(0.39, 0.72, 0.356), chr, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(vn, Vector3(0.003, 0.012, 0.002), Vector3(0.39, 0.72, 0.3625), dark)
	for i in 5:
		Mk.box(vn, Vector3(0.46, 0.008, 0.003), Vector3(-0.07, 0.07 + i * 0.022, 0.3515), dark)
	can_out = Node3D.new()
	vn.add_child(can_out)
	can_mat = Mk.mat(Color.WHITE, 0.4).duplicate() as StandardMaterial3D
	Mk.cyl(can_out, 0.03, 0.11, Vector3.ZERO, can_mat, Vector3(0, 0, 90), -1.0, 16)
	can_out.position = Vector3(-0.07, 0.24, 0.27)
	can_out.visible = false
	fl._block(Vector3(0.9, 1.9, 0.74), P(Vector3(-0.6, 0.95, -2.04)))
	fl._usable("vend", Vector3(0.8, 1.2, 0.1), P(Vector3(-0.6, 1.0, -1.64)))
	# water cooler with an 18.9 L bottle upside down, hot and cold taps, drip tray, cup tube
	var wn := Node3D.new()
	wn.position = P(Vector3(0.12, 0, -2.2))
	add_child(wn)
	var wc := Mk.mat(Color("#f2f3f1"), 0.45)
	Mk.soft(wn, Vector3(0.32, 0.96, 0.34), Vector3(0, 0.5, 0), wc, 0.025)
	Mk.box(wn, Vector3(0.33, 0.02, 0.35), Vector3(0, 0.01, 0), Mk.mat(Color("#9aa0a6"), 0.5, 0.3))
	Mk.box(wn, Vector3(0.22, 0.25, 0.006), Vector3(0, 0.78, 0.171), Mk.mat(Color("#2a2c31"), 0.6))
	for t in [[-0.05, "#d8453f"], [0.05, "#3a78c9"]]:
		Mk.box(wn, Vector3(0.034, 0.05, 0.04), Vector3(float(t[0]), 0.865, 0.19), Mk.mat(Color(str(t[1])), 0.4))
		Mk.cyl(wn, 0.008, 0.02, Vector3(float(t[0]), 0.83, 0.19), Mk.mat(Color("#d9dcdf"), 0.3, 0.6), Vector3.ZERO, -1.0, 10)
		Mk.sph(wn, 0.006, Vector3(float(t[0]), 0.935, 0.172), Mk.glow(Color(str(t[1])), 2.0), Vector3.ONE, 8)
	Mk.box(wn, Vector3(0.22, 0.014, 0.09), Vector3(0, 0.665, 0.205), Mk.tex_mat(Mk.tiles(Color("#c4c8cc"), Color("#c4c8cc"), Color("#5a5e63"), 64), 0.4, Vector3(10, 4, 1)))
	Mk.cyl(wn, 0.075, 0.03, Vector3(0, 0.995, 0), Mk.mat(Color("#dfe2e4"), 0.4), Vector3.ZERO, -1.0, 24)
	var pet := Mk.glass(Color(0.62, 0.8, 1.0, 0.28))
	var water := Mk.glass(Color(0.35, 0.6, 0.95, 0.32))
	Mk.cyl(wn, 0.028, 0.05, Vector3(0, 1.025, 0), pet, Vector3.ZERO, -1.0, 16)
	Mk.cyl(wn, 0.135, 0.07, Vector3(0, 1.085, 0), pet, Vector3.ZERO, 0.03, 28)
	Mk.cyl(wn, 0.135, 0.33, Vector3(0, 1.285, 0), pet, Vector3.ZERO, -1.0, 28)
	Mk.sph(wn, 0.135, Vector3(0, 1.45, 0), pet, Vector3(1, 0.3, 1), 24)
	for y in [1.2, 1.29, 1.38]:
		Mk.cyl(wn, 0.138, 0.01, Vector3(0, y, 0), pet, Vector3.ZERO, -1.0, 28)
	Mk.cyl(wn, 0.125, 0.26, Vector3(0, 1.25, 0), water, Vector3.ZERO, -1.0, 28)
	Mk.cyl(wn, 0.125, 0.065, Vector3(0, 1.088, 0), water, Vector3.ZERO, 0.026, 28)
	Mk.box(wn, Vector3(0.04, 0.03, 0.03), Vector3(-0.175, 0.86, 0.06), wc)
	Mk.cyl(wn, 0.042, 0.24, Vector3(-0.2, 0.74, 0.06), Mk.glass(Color(0.9, 0.92, 0.95, 0.35)), Vector3.ZERO, -1.0, 18)
	Mk.cyl(wn, 0.036, 0.2, Vector3(-0.2, 0.74, 0.06), Mk.mat(Color("#fbfaf6"), 0.8), Vector3.ZERO, 0.03, 18)
	# side vents, the lower cabinet door and its handle, feet
	for sx in [-1.0, 1.0]:
		for i in 5:
			Mk.box(wn, Vector3(0.003, 0.012, 0.16), Vector3(sx * 0.1615, 0.22 + i * 0.035, -0.02), dark)
	Mk.box(wn, Vector3(0.24, 0.42, 0.003), Vector3(0, 0.33, 0.1715), Mk.mat(Color("#e4e6e3"), 0.5))
	Mk.box(wn, Vector3(0.1, 0.012, 0.012), Vector3(0, 0.5, 0.179), Mk.mat(Color("#c9ccd2"), 0.4, 0.4))
	Mk.box(wn, Vector3(0.05, 0.018, 0.002), Vector3(-0.05, 0.925, 0.1715), Mk.mat(Color("#d8453f"), 0.5))
	fl._text(wn, "뜨거운 물", Vector3(-0.05, 0.925, 0.173), 16, Color("#fbfaf6"), Mk.dot_b, 0.0006)
	fl._block(Vector3(0.4, 1.5, 0.36), P(Vector3(0.1, 0.75, -2.2)))
	fl._usable("water", Vector3(0.3, 0.4, 0.1), P(Vector3(0.12, 0.8, -1.99)))
	# sofa: base, two seat and two back cushions, rounded arms, short legs, two throw pillows
	var s := P(Vector3(1.02, 0, -1.98))
	var fab := Mk.fabric(Color("#6f7b86"))
	var fab2 := Mk.fabric(Color("#5f6a74"))
	var legm := Mk.mat(Color("#4a3428"), 0.5)
	Mk.soft(self, Vector3(1.36, 0.2, 0.78), s + Vector3(0, 0.19, 0), fab2, 0.04)
	for x in [-0.29, 0.29]:
		Mk.soft(self, Vector3(0.57, 0.15, 0.6), s + Vector3(x, 0.36, 0.07), fab, 0.045, Vector3.ZERO, 0.012)
		Mk.soft(self, Vector3(0.56, 0.44, 0.17), s + Vector3(x, 0.64, -0.2), fab, 0.06, Vector3(-10, 0, 0), 0.02)
	Mk.soft(self, Vector3(1.36, 0.56, 0.16), s + Vector3(0, 0.55, -0.31), fab2, 0.05)
	for x in [-0.615, 0.615]:
		Mk.soft(self, Vector3(0.13, 0.34, 0.78), s + Vector3(x, 0.44, 0), fab2, 0.05)
	for x in [-0.6, 0.6]:
		for z in [-0.32, 0.32]:
			Mk.cyl(self, 0.022, 0.09, s + Vector3(x, 0.045, z), legm, Vector3.ZERO, 0.016, 10)
	# rolled tops on the arms, a wooden plinth rail under the front
	for x in [-0.615, 0.615]:
		Mk.cyl(self, 0.072, 0.8, s + Vector3(x, 0.6, 0), fab2, Vector3(90, 0, 0), -1.0, 20)
	Mk.box(self, Vector3(1.24, 0.03, 0.02), s + Vector3(0, 0.105, 0.4), legm)
	var pil := Mk.pillow_mesh(0.34, 0.34, 0.12)
	Mk.part(self, pil, s + Vector3(0.4, 0.6, -0.08), Mk.fabric(Color("#d9a441")), Vector3(-14, -18, 6))
	Mk.part(self, pil, s + Vector3(-0.42, 0.58, -0.09), Mk.fabric(Color("#e8e2d4")), Vector3(-12, 16, -5))
	fl._block(Vector3(1.4, 0.9, 0.82), s + Vector3(0, 0.45, 0))
	fl._usable("sofa", Vector3(1.3, 0.6, 0.7), s + Vector3(0, 0.55, 0))
	# low table, rug, two pendant lamps over the table (on the 2층 switch)
	var t := P(Vector3(1.02, 0, -1.0))
	var oak := Mk.mat(Color("#a7774a"), 0.5)
	Mk.soft(self, Vector3(0.9, 0.035, 0.46), t + Vector3(0, 0.4, 0), oak, 0.012)
	Mk.box(self, Vector3(0.82, 0.018, 0.38), t + Vector3(0, 0.13, 0), oak)
	for x in [-0.42, 0.42]:
		for z in [-0.2, 0.2]:
			Mk.box(self, Vector3(0.024, 0.377, 0.024), t + Vector3(x, 0.1945, z), steel)
	Mk.box(self, Vector3(0.21, 0.006, 0.28), t + Vector3(-0.18, 0.4205, 0.02), Mk.mat(Color("#e8665a"), 0.7), Vector3(0, 12, 0))
	Mk.cyl(self, 0.032, 0.115, t + Vector3(0.24, 0.475, 0.06), Mk.mat(Color("#7fc8e8"), 0.4), Vector3.ZERO, -1.0, 16)
	Mk.cyl(self, 0.028, 0.004, t + Vector3(0.24, 0.534, 0.06), Mk.mat(Color("#c9ccd2"), 0.3, 0.8), Vector3.ZERO, -1.0, 16)
	Mk.box(self, Vector3(0.22, 0.008, 0.29), t + Vector3(0.16, 0.143, 0.0), Mk.mat(Color("#3a6a8a"), 0.6), Vector3(0, 8, 0))
	Mk.box(self, Vector3(0.2, 0.006, 0.27), t + Vector3(-0.17, 0.142, 0.02), Mk.mat(Color("#e8e2d4"), 0.7), Vector3(0, -6, 0))
	Mk.cyl(self, 0.045, 0.004, t + Vector3(0.24, 0.4195, 0.06), Mk.mat(Color("#6b4a32"), 0.8), Vector3.ZERO, -1.0, 20)
	fl._block(Vector3(0.92, 0.45, 0.48), t + Vector3(0, 0.22, 0))
	Mk.box(self, Vector3(1.5, 0.006, 1.25), P(Vector3(0.95, 0.003, -1.35)), Mk.tex_mat(Mk.dots(Color("#d9c6a3"), Color("#c4ad86"), 128), 0.95, Vector3(3, 3, 1)))
	var pm := Mk.glow(Color("#ffe2b0"), 2.4).duplicate() as StandardMaterial3D
	fl.lamp_add("f2", pm)
	for x in [0.8, 1.24]:
		var pp := P(Vector3(x, 0, -1.0))
		Mk.cyl(self, 0.03, 0.012, pp + Vector3(0, 2.794, 0), steel, Vector3.ZERO, -1.0, 14)
		Mk.cyl(self, 0.002, 0.99, pp + Vector3(0, 2.295, 0), Mk.mat(Color("#111111"), 0.6), Vector3.ZERO, -1.0, 6)
		Mk.cyl(self, 0.045, 0.16, pp + Vector3(0, 1.72, 0), Mk.mat(Color("#2b2e33"), 0.5, 0.4), Vector3.ZERO, 0.13, 24)
		Mk.cyl(self, 0.125, 0.004, pp + Vector3(0, 1.638, 0), pm, Vector3.ZERO, -1.0, 24)
		var om := OmniLight3D.new()
		om.position = pp + Vector3(0, 1.5, 0)
		om.omni_range = 2.6
		om.light_energy = 0.45
		om.light_color = Color(1.0, 0.85, 0.65)
		add_child(om)
		fl.lamp_add("f2", om)
	# slim recycling bin next to the drink machine
	var bn := P(Vector3(-1.2, 0, -2.2))
	Mk.soft(self, Vector3(0.24, 0.7, 0.3), bn + Vector3(0, 0.36, 0), Mk.mat(Color("#5a7d9a"), 0.5), 0.02)
	Mk.box(self, Vector3(0.25, 0.03, 0.31), bn + Vector3(0, 0.72, 0), Mk.mat(Color("#3f5b73"), 0.5))
	Mk.cyl(self, 0.045, 0.004, bn + Vector3(0, 0.736, 0.04), dark, Vector3.ZERO, -1.0, 20)
	Mk.box(self, Vector3(0.18, 0.12, 0.004), bn + Vector3(0, 0.5, 0.151), Mk.mat(Color("#fbfaf6"), 0.8))
	fl._text(self, "캔 · 페트", bn + Vector3(0, 0.5, 0.1535), 50, Color("#2b2723"), Mk.font_b, 0.0006)
	fl._block(Vector3(0.26, 0.75, 0.32), bn + Vector3(0, 0.37, 0))
	# sign over the drink machine
	Mk.box(self, Vector3(0.5, 0.16, 0.012), P(Vector3(-0.6, 2.2, -2.394)), Mk.mat(Color("#fbfaf6"), 0.9))
	fl._text(self, "쉼터", P(Vector3(-0.6, 2.2, -2.386)), 150, Color("#2b2723"), Mk.font_pen, 0.0006)


## A can rolls into the drink machine's tray, then is gone (you drank it).
func drop_can(col: Color) -> void:
	can_mat.albedo_color = col
	can_out.visible = true
	can_out.position = Vector3(-0.07, 0.36, 0.27)
	var tw := create_tween()
	tw.tween_property(can_out, "position:y", 0.24, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void: can_out.visible = false)


# --- 2층 open ceiling (1.8) --------------------------------------------------------------------

## Like downstairs: a supply duct down the left side into the 놀이방, red sprinkler pipes with heads,
## a cable tray on the right, hung LED lights on a two-gang switch by the stair door (2층 · 놀이방),
## smoke detectors, and a cassette air conditioner in each room run by one controller.
func _ceiling() -> void:
	var galv := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
	var red := Mk.mat(Color("#b8322e"), 0.45, 0.2)
	var black := Mk.mat(Color("#1c1d20"), 0.45, 0.5)
	var white := Mk.mat(Color("#eceae4"), 0.55)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	# supply duct z 2.3 → -7.8, seams every metre, straps, round diffusers under it
	Mk.cyl(self, 0.12, 10.1, P(Vector3(-2.2, 2.62, -2.75)), galv, Vector3(90, 0, 0), -1.0, 24)
	for i in 11:
		Mk.cyl(self, 0.126, 0.025, P(Vector3(-2.2, 2.62, 2.2 - i * 1.0)), galv, Vector3(90, 0, 0), -1.0, 24)
	for z in [-2.36, -2.54]:
		Mk.cyl(self, 0.16, 0.025, P(Vector3(-2.2, 2.62, z)), galv, Vector3(90, 0, 0), -1.0, 24)
	for z in [1.6, 0.1, -1.4, -3.4, -4.9, -6.4, -7.6]:
		Mk.box(self, Vector3(0.27, 0.006, 0.03), P(Vector3(-2.2, 2.497, z)), black)
		for sx in [-0.132, 0.132]:
			Mk.box(self, Vector3(0.006, 0.31, 0.03), P(Vector3(-2.2 + sx, 2.65, z)), black)
	for z in [1.2, -0.9, -4.2, -6.75]:
		Mk.cyl(self, 0.05, 0.08, P(Vector3(-2.2, 2.47, z)), galv, Vector3.ZERO, -1.0, 16)
		Mk.cyl(self, 0.16, 0.025, P(Vector3(-2.2, 2.42, z)), white, Vector3.ZERO, -1.0, 28)
		Mk.cyl(self, 0.11, 0.028, P(Vector3(-2.2, 2.418, z)), Mk.mat(Color("#55595e"), 0.6), Vector3.ZERO, -1.0, 24)
		Mk.cyl(self, 0.06, 0.03, P(Vector3(-2.2, 2.416, z)), white, Vector3.ZERO, -1.0, 20)
	# sprinkler mains across each room with heads, hung from the slab
	for z in [-0.3, -4.0, -6.9]:
		# ends with a cap short of the cable tray on the right
		Mk.cyl(self, 0.025, 3.88, P(Vector3(0.04, 2.76, z)), red, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(self, 0.029, 0.03, P(Vector3(1.995, 2.76, z)), red, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(self, 0.025, 0.06, P(Vector3(-1.9, 2.79, z)), red, Vector3.ZERO, -1.0, 12)
		for x in [-1.2, 0.3, 1.8]:
			Mk.cyl(self, 0.012, 0.03, P(Vector3(x, 2.725, z)), red, Vector3.ZERO, -1.0, 10)
			fl._sprinkler(P(Vector3(x, 2.71, z)), brass)
		for x in [-1.6, 0.9, 1.6]:
			Mk.box(self, Vector3(0.004, 0.05, 0.004), P(Vector3(x, 2.8, z)), black)
			Mk.box(self, Vector3(0.012, 0.012, 0.06), P(Vector3(x, 2.785, z)), black)
	# cable tray on the right, on trapeze hangers
	var tray := Mk.mat(Color("#8d9196"), 0.4, 0.6)
	Mk.box(self, Vector3(0.3, 0.008, 10.6), P(Vector3(2.2, 2.7, -3.0)), tray)
	for sx in [-0.146, 0.146]:
		Mk.box(self, Vector3(0.008, 0.05, 10.6), P(Vector3(2.2 + sx, 2.722, -3.0)), tray)
	for k in 4:
		Mk.cyl(self, [0.011, 0.008, 0.012, 0.009][k], 10.6, P(Vector3(2.12 + k * 0.05, 2.716, -3.0)), Mk.mat([Color("#1d1e21"), Color("#7d8187"), Color("#2f4f8a"), Color("#1d1e21")][k], 0.6), Vector3(90, 0, 0), -1.0, 8)
	for z in [1.9, 0.4, -1.1, -3.6, -5.1, -6.6, -8.0]:
		Mk.box(self, Vector3(0.36, 0.01, 0.025), P(Vector3(2.2, 2.691, z)), black)
		for sx in [-0.17, 0.17]:
			Mk.cyl(self, 0.004, 0.11, P(Vector3(2.2 + sx, 2.745, z)), black, Vector3.ZERO, -1.0, 6)
	# hung LED lights
	for p in [Vector3(-0.9, 2.45, 1.2), Vector3(-0.9, 2.45, -0.9)]:
		_led_fixture(P(p), "f2")
	for z in [-3.6, -5.5, -7.3]:
		_led_fixture(P(Vector3(0, 2.45, z)), "play")
	# smoke detectors
	for p in [Vector3(0.0, 2.785, -1.75), Vector3(-1.0, 2.785, -5.0)]:
		Mk.cyl(self, 0.055, 0.03, P(p), white, Vector3.ZERO, -1.0, 24)
		Mk.sph(self, 0.004, P(p) + Vector3(0.03, -0.017, 0), Mk.glow(Color("#ff3b30"), 2.0), Vector3.ONE, 6)
	# air conditioning: one cassette in each room, one controller by the stair door (zone 2)
	fl.ac_new_zone()
	fl._ac_unit(P(Vector3(0.5, 0, 0.6)), -0.2)
	fl._ac_unit(P(Vector3(1.1, 0, -4.6)), -0.2)
	fl._ac_controller(P(Vector3(2.6, 1.53, 1.05)), -90.0, "ac2")
	fl.ac_zone_set(0)
	# the two-gang light switch under it: 2층 and 놀이방
	var rk: Array = fl._plate(P(Vector3(2.6, 1.25, 1.05)), "switch2", 90.0)
	fl.lamp_rocker("f2", rk[0])
	fl.lamp_rocker("play", rk[1])
	fl._usable("sw_f2", Vector3(0.06, 0.12, 0.026), P(Vector3(2.57, 1.25, 1.036)))
	fl._usable("sw_play", Vector3(0.06, 0.12, 0.026), P(Vector3(2.57, 1.25, 1.064)))


func _led_fixture(p: Vector3, grp: String) -> void:
	var gm: StandardMaterial3D = fl.lamp_glow(grp, Color("#f4f7ff"), 2.4)
	Mk.box(self, Vector3(1.2, 0.045, 0.07), p, Mk.mat(Color("#2a2c31"), 0.4, 0.5))
	Mk.box(self, Vector3(1.18, 0.01, 0.055), p + Vector3(0, -0.027, 0), gm)
	for sx in [-0.5, 0.5]:
		Mk.cyl(self, 0.0015, 2.8 - p.y, p + Vector3(sx, (2.8 - p.y) / 2.0, 0), Mk.mat(Color("#9ea4a8"), 0.3, 0.8), Vector3.ZERO, -1.0, 6)
		Mk.cyl(self, 0.02, 0.01, Vector3(p.x + sx, 2.795, p.z), Mk.mat(Color("#dfe2e4"), 0.4), Vector3.ZERO, -1.0, 12)
	var om := OmniLight3D.new()
	om.position = p + Vector3(0, -0.25, 0)
	om.omni_range = 4.5
	om.light_energy = 0.6
	om.light_color = Color(1.0, 0.97, 0.92)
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
