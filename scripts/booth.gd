class_name PhotoBooth
extends Gear
## 1.21.0: 골목 네컷 (2층 사진 부스). The booth's own screen: pick who sits beside you, the backdrop and
## something for your head while the camera shows the bench live, take six pictures with a countdown and
## a pose of your choice, choose four of them, a paper and a tone, and the strip is printed and saved.
## The bench is the real one in the booth (upstairs.gd): the live picture is a second camera behind its lens.

const CORAL := Color("#e2604f")
const PAGE := Color("#fbfaf7")
const TXT := Color("#24211e")
const SUB := Color("#8b857c")
const LINE := Color("#dedad2")
const LIVE := Vector2i(960, 720)
const SHOTS := 6
const COUNT := 3.6
const POSES := ["가만히", "갸우뚱", "폴짝", "꼭 붙기", "얼굴 가까이", "옆모습", "뒷모습"]
const HATS := ["없음", "왕관", "고깔", "토끼 귀", "리본", "새싹"]
const TONES := ["그대로", "흑백", "따뜻하게", "맑게"]
const LAYOUTS := ["한 줄", "두 줄"]
## paper: [name, colour, ink]
const PAPERS := [["하양", "#fbfaf6", "#2b2723"], ["검정", "#17181b", "#f4f1ea"], ["분홍 체크", "#f9d3dc", "#a4415a"],
	["구름", "#bfe0f4", "#2c5878"], ["골목 밤", "#222c4d", "#ffe3a1"], ["달걀", "#ffe08a", "#7a4a1c"]]
const PER := 9

var step := ""  # pick · shoot · choose · done
var friends: Array = []  # chosen ids: "t:<plush>" or "p:<peer>"
var bg := 0
var hat := 0
var pose := 0
var shots: Array = []  # ImageTexture
var bw: Array = []
var chosen: Array = []
var layout := 0
var paper := 0
var tone := 0
var last_path := ""
var _set := 0
var _pg := 0
var _cnt := 0.0
var _flash := 0.0
var _snap := false
var _out := 0.0
var _warn := 0.0
var _fpose: Array = []
var _cur := ""
var _live: SubViewport
var _cam: Camera3D
var _set_root: Node3D
var _acts: Array = []
var _hat_n: Node3D
var _paper_vp: SubViewport
var _paper: StripPaper
var _bg_tex: Array = []


## The printed paper, drawn at full size: the preview on the screen and the saved picture are the same thing.
class StripPaper:
	extends Control
	var b: PhotoBooth

	func _draw() -> void:
		b.draw_paper(self)


func _main() -> Node:
	return hud.get_parent()


func _up() -> Upstairs:
	return _main().arcade.up


func open(k: String) -> void:
	if visible and step != "":
		return
	super(k)
	if _live == null:
		_live = SubViewport.new()
		_live.size = LIVE
		_live.msaa_3d = Viewport.MSAA_2X if Save.mobile() else Viewport.MSAA_4X
		add_child(_live)
		_cam = Camera3D.new()
		_cam.fov = 38.5
		_cam.near = 0.5
		_cam.far = 4.0
		_live.add_child(_cam)
		_cam.current = true
		_paper_vp = SubViewport.new()
		_paper_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_paper_vp)
		_paper = StripPaper.new()
		_paper.b = self
		_paper_vp.add_child(_paper)
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var up := _up()
	_cam.look_at_from_position(up.booth_eye, up.booth_aim)
	_bg_tex = up.backdrops()
	step = "pick"
	_set = 0
	_pg = 0
	_cur = ""
	_warn = 0.0
	_fresh()
	var keep: Array = []
	for f in friends:
		if str(f).begins_with("t:") and int(Save.data.owned.get(str(f).substr(2), 0)) > 0:
			keep.append(f)
	friends = keep
	if friends.is_empty():
		var first := _list()
		if not first.is_empty():
			friends = [str(first[0][0])]
	up.set_backdrop(bg)
	_seat()


func close() -> void:
	super()
	if _live != null:
		_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _set_root != null and is_instance_valid(_set_root):
		_set_root.queue_free()
	_set_root = null
	_acts = []
	step = ""


func _fresh() -> void:
	shots = []
	bw = []
	chosen = []
	_cnt = 0.0
	_out = 0.0
	_snap = false


# --- who can come along -------------------------------------------------------------------------

## Sets with plushes of yours (the first one is the people in the room while playing together).
func _sets() -> Array:
	var out: Array = []
	var tg: Together = _main().together
	if tg != null and tg.in_room():
		var l: Array = []
		for id in tg.peers:
			if id != tg.my_id:
				l.append(["p:%d" % int(id), str(tg.peers[id].get("n", "손님"))])
		if not l.is_empty():
			out.append(["같이 노는 친구", l])
	for s in Plush.SETS:
		if s in ["keys", "badges"]:
			continue
		var l2: Array = []
		for t in Plush.in_set(s):
			if int(Save.data.owned.get(t.id, 0)) > 0:
				l2.append(["t:" + str(t.id), str(t.name)])
		if not l2.is_empty():
			out.append([str(Plush.SETS[s]), l2])
	return out


func _list() -> Array:
	var s := _sets()
	return [] if s.is_empty() else s[posmod(_set, s.size())][1]


func _peer(id: String) -> Dictionary:
	return _main().together.peers.get(int(id.substr(2)), {})


func _my_look() -> String:
	var l: String = _main().together.look()
	return l if l != "" else "cat"


# --- the bench ------------------------------------------------------------------------------------

func _seat() -> void:
	var up := _up()
	if _set_root != null and is_instance_valid(_set_root):
		_set_root.queue_free()
	_set_root = Node3D.new()
	_set_root.position = up.stool_top
	up.add_child(_set_root)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.62, 0.55, 0)
	lamp.omni_range = 1.7
	lamp.light_energy = 0.55
	lamp.light_color = Color(1.0, 0.97, 0.94)
	_set_root.add_child(lamp)
	_acts = []
	var zs: Array = [[0.0], [0.17, -0.22], [0.0, -0.33, 0.33]][friends.size()]
	_actor(Plush.avatar_mesh(_my_look()), 0.44, float(zs[0]), true)
	_fpose = []
	for i in friends.size():
		var id := str(friends[i])
		var person := id.begins_with("p:")
		var m: Mesh = Plush.avatar_mesh(str(_peer(id).get("a", "cat"))) if person else Plush.mesh(Plush.by_id(id.substr(2)))
		_actor(m, 0.42 if person else 0.3, float(zs[i + 1]), false)
		_fpose.append(0)
	_wear()


func _actor(m: Mesh, tall: float, z: float, me: bool) -> void:
	var a := Node3D.new()
	_set_root.add_child(a)
	a.position = Vector3(0, 0, z)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var bb := m.get_aabb()
	var k := minf(tall / maxf(bb.size.y, 0.001), (0.46 if me else 0.34) / maxf(bb.size.x, 0.001))
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(-bb.get_center().x * k, -bb.position.y * k, -bb.get_center().z * k)
	a.add_child(mi)
	a.rotation_degrees.y = 90.0
	_acts.append({"n": a, "mi": mi, "z": z, "h": bb.size.y * k, "yaw": 90.0, "lean": 0.0})


## Something for my head, put where the head really is: the highest point in the middle of the mesh.
func _wear() -> void:
	if _hat_n != null and is_instance_valid(_hat_n):
		_hat_n.queue_free()
	_hat_n = null
	if hat == 0 or _acts.is_empty():
		return
	var a: Dictionary = _acts[0]
	var mi: MeshInstance3D = a.mi
	var bb := mi.mesh.get_aabb()
	var top := Vector3(0, -1e9, 0)
	var half := bb.size.x * 0.07
	var cx := bb.get_center().x
	for s in mi.mesh.get_surface_count():
		var vs: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in vs:
			if absf(v.x - cx) < half and v.y > top.y:
				top = v
	var h := Node3D.new()
	h.position = mi.transform * Vector3(cx, top.y, top.z)
	h.scale = Vector3.ONE * clampf(float(a.h) / 0.42, 0.6, 1.2)
	(a.n as Node3D).add_child(h)
	_hat_n = h
	match hat:
		1:
			var gold := Mk.mat(Color("#e8b93c"), 0.28, 0.85)
			Mk.cyl(h, 0.062, 0.03, Vector3(0, 0.004, 0), gold, Vector3.ZERO, -1.0, 30)
			for i in 8:
				var an := TAU * i / 8.0
				var p := Vector3(cos(an) * 0.054, 0.034, sin(an) * 0.054)
				Mk.cone(h, 0.02, 0.045, p, gold)
				Mk.sph(h, 0.0075, p + Vector3(0, 0.025, 0), Mk.mat(Color("#d8453f") if i % 2 == 0 else Color("#4f8fd0"), 0.2), Vector3.ONE, 12)
			Mk.sph(h, 0.05, Vector3(0, 0.012, 0), Mk.fabric(Color("#a5343c")), Vector3(1, 0.6, 1), 18)
		2:
			Mk.cone(h, 0.062, 0.15, Vector3(0, 0.062, 0), Mk.mat(Color("#3f8fc7"), 0.55))
			for i in 4:
				Mk.cyl(h, 0.0605 - i * 0.0145, 0.009, Vector3(0, 0.006 + i * 0.036, 0), Mk.mat(Color("#ffd65a"), 0.5), Vector3.ZERO, 0.0568 - i * 0.0145, 26)
			Mk.sph(h, 0.02, Vector3(0, 0.142, 0), Mk.fabric(Color("#ffffff")), Vector3.ONE, 16)
		3:
			var band: Array = []
			for i in 15:
				var an2 := PI * i / 14.0
				band.append(Vector3(cos(an2) * 0.085, sin(an2) * 0.05 - 0.045, 0))
			Mk.tube(h, band, 0.008, Mk.fabric(Color("#f29bb4")))
			for sx in [-1.0, 1.0]:
				var ear := Node3D.new()
				ear.position = Vector3(sx * 0.036, 0.0, 0)
				ear.rotation_degrees = Vector3(0, 0, -sx * 12.0)
				h.add_child(ear)
				Mk.sph(ear, 0.07, Vector3(0, 0.06, 0), Mk.fabric(Color("#fbf7f2")), Vector3(0.36, 1.05, 0.22), 18)
				Mk.sph(ear, 0.056, Vector3(0, 0.055, 0.0065), Mk.fabric(Color("#f5b3c4")), Vector3(0.24, 0.98, 0.2), 16)
		4:
			var red := Mk.fabric(Color("#d9475f"))
			for sx in [-1.0, 1.0]:
				Mk.soft(h, Vector3(0.085, 0.06, 0.03), Vector3(sx * 0.05, 0.02, 0.012), red, 0.014, Vector3(0, 0, sx * 16.0), 0.01)
				Mk.soft(h, Vector3(0.028, 0.07, 0.008), Vector3(sx * 0.024, -0.026, 0.02), red, 0.003, Vector3(0, 0, sx * 20.0))
			Mk.sph(h, 0.02, Vector3(0, 0.018, 0.02), Mk.fabric(Color("#b8324a")), Vector3(1, 1.1, 0.8), 14)
		5:
			var gr := Mk.mat(Color("#5da646"), 0.6)
			Mk.tube(h, [Vector3(0, -0.01, 0), Vector3(0.003, 0.03, 0), Vector3(0, 0.062, 0)], 0.005, gr)
			for sx in [-1.0, 1.0]:
				Mk.sph(h, 0.04, Vector3(sx * 0.036, 0.074, 0), gr, Vector3(1.0, 0.28, 0.55), 16)


## Where everyone is at this moment. The bench faces +x (the lens), so leaning to the side is a turn about x.
func _act_now(dt: float) -> void:
	var e := 1.0 - exp(-dt * 9.0)
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var p := 0
		if step == "shoot":
			p = pose if i == 0 else int(_fpose[i - 1])
		var z: float = a.z
		var toward := 0.0 if absf(z) < 0.05 else -signf(z)
		var pos := Vector3(0, 0, z)
		var yaw := 90.0
		var lean := sin(_t * 1.7 + i * 2.1) * 1.6
		match p:
			1:
				lean = (toward if toward != 0.0 else 1.0) * 13.0
			2:
				pos.y = 0.085 * absf(cos(PI * _cnt / 0.62))
			3:
				pos.z = z + toward * 0.055
				lean = toward * 9.0
			4:
				pos.x = 0.22
			5:
				yaw = 90.0 - (toward if toward != 0.0 else 1.0) * 58.0
			6:
				yaw = 246.0
		a.yaw = lerpf(a.yaw, yaw, e)
		a.lean = lerpf(a.lean, lean, e)
		var n: Node3D = a.n
		n.position = Vector3(lerpf(n.position.x, pos.x, e), pos.y if p == 2 else lerpf(n.position.y, 0.0, e), lerpf(n.position.z, pos.z, e))
		n.basis = Basis(Vector3.RIGHT, deg_to_rad(a.lean)) * Basis(Vector3.UP, deg_to_rad(a.yaw))


# --- steps ------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	dt = minf(dt, 0.1)
	_t += dt
	_down_t = maxf(0.0, _down_t - dt)
	_flash = maxf(0.0, _flash - dt * 2.6)
	_warn = maxf(0.0, _warn - dt)
	if step == "shoot" and not _snap:
		var b0 := ceili(_cnt)
		_cnt -= dt
		if _cnt <= 0.0:
			_cnt = 0.0
			_take()
		elif ceili(_cnt) != b0 and ceili(_cnt) <= 3:
			Sfx.play("tick", -2.0, 1.2)
	elif step == "done":
		_out = minf(1.0, _out + dt / 1.6)
	if not _snap:
		_act_now(dt)
	queue_redraw()


func start() -> void:
	if step != "pick":
		return
	if not Save.pay(Arcade.BOOTH_PRICE):
		Sfx.play("fail")
		_warn = 2.5
		return
	Sfx.play("coin")
	_fresh()
	step = "shoot"
	_cur = ""
	pose = 0
	_next_shot()
	_cnt = COUNT + 0.8


func _next_shot() -> void:
	_cnt = COUNT
	for i in _fpose.size():
		_fpose[i] = [0, 1, 2, 3, 5, 1, 2][randi() % 7]


func _take() -> void:
	_snap = true
	_act_now(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if step != "shoot":
		_snap = false
		return
	var img := _live.get_texture().get_image()
	Sfx.play("shutter")
	_flash = 1.0
	img.convert(Image.FORMAT_RGB8)
	var g := img.duplicate() as Image
	g.adjust_bcs(1.04, 1.08, 0.0)
	shots.append(ImageTexture.create_from_image(img))
	bw.append(ImageTexture.create_from_image(g))
	await get_tree().create_timer(0.75, true).timeout
	_snap = false
	if step != "shoot":
		return
	if shots.size() >= SHOTS:
		step = "choose"
		_cur = ""
		_repaint()
		Sfx.play("chime")
	else:
		_next_shot()


func _toggle_shot(i: int) -> void:
	if i >= shots.size():
		return
	if chosen.has(i):
		chosen.erase(i)
	elif chosen.size() < 4:
		chosen.append(i)
	Sfx.play("click")
	_repaint()


func _repaint() -> void:
	var sz := _paper_size()
	_paper_vp.size = Vector2i(sz)
	_paper.size = sz
	_paper.queue_redraw()
	_paper_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func print_it() -> void:
	if step != "choose" or chosen.size() < 4 or _snap:
		return
	_snap = true
	_repaint()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_snap = false
	if step != "choose":
		return
	var img := _paper_vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var main := _main()
	var dir: String = main._photo_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var tm := Time.get_datetime_dict_from_system()
	last_path = dir.path_join("골목네컷_%04d%02d%02d_%02d%02d%02d.png" % [tm.year, tm.month, tm.day, tm.hour, tm.minute, tm.second])
	if img.save_png(last_path) != OK:
		last_path = ""
	main.arcade.last_photo = last_path
	_up().show_print(img)
	step = "done"
	_out = 0.0
	_cur = ""
	Sfx.play("print")
	if last_path != "":
		main._card("photo")


# --- the paper ---------------------------------------------------------------------------------------

func _paper_size() -> Vector2:
	return Vector2(720, 2226) if layout == 0 else Vector2(1384, 1200)


func draw_paper(cv: Control) -> void:
	var sz := _paper_size()
	var pc := Color(str(PAPERS[paper][1]))
	var ink := Color(str(PAPERS[paper][2]))
	cv.draw_rect(Rect2(Vector2.ZERO, sz), pc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + paper
	match paper:
		2:
			for i in int(sz.x / 56.0) + 1:
				cv.draw_rect(Rect2(i * 56, 0, 28, sz.y), Color(1, 1, 1, 0.34))
			for i in int(sz.y / 56.0) + 1:
				cv.draw_rect(Rect2(0, i * 56, sz.x, 28), Color(1, 1, 1, 0.34))
		3:
			for i in 26:
				var p := Vector2(rng.randf() * sz.x, rng.randf() * sz.y)
				for b in [[-34, 6, 22], [-8, -8, 30], [26, 2, 24], [48, 10, 15]]:
					cv.draw_circle(p + Vector2(b[0], b[1]), b[2], Color(1, 1, 1, 0.92), true, -1.0, true)
		4:
			for i in 120:
				cv.draw_circle(Vector2(rng.randf() * sz.x, rng.randf() * sz.y), rng.randf_range(1.5, 4.2), Color(1.0, 0.9, 0.66, rng.randf_range(0.5, 1.0)), true, -1.0, true)
		5:
			for i in 30:
				var e := Vector2(rng.randf() * sz.x, rng.randf() * sz.y)
				cv.draw_circle(e, 27, Color("#fffaf0"), true, -1.0, true)
				cv.draw_circle(e + Vector2(17, 11), 19, Color("#fffaf0"), true, -1.0, true)
				cv.draw_circle(e + Vector2(2, -1), 12, Color("#f5a623"), true, -1.0, true)
	for i in 4:
		var r := Rect2(40, 40 + i * 504, 640, 480) if layout == 0 else Rect2(40 + (i % 2) * 664, 40 + int(i / 2.0) * 504, 640, 480)
		if i < chosen.size():
			var tx: Texture2D = (bw if tone == 1 else shots)[int(chosen[i])]
			cv.draw_texture_rect(tx, r, false, [Color.WHITE, Color.WHITE, Color(1.0, 0.94, 0.83), Color(1.07, 1.07, 1.09)][tone])
		else:
			cv.draw_rect(r, pc.lerp(ink, 0.12))
			_foot(cv, r.get_center(), str(i + 1), Mk.font_b, 72, Color(ink, 0.45))
	# the foot of the paper: the name of the booth and the day
	if paper >= 2:
		cv.draw_rect(Rect2(40, sz.y - 162, sz.x - 80, 130), Color(pc, 0.95))
	var d := Time.get_date_dict_from_system()
	var day := "%04d. %02d. %02d" % [d.year, d.month, d.day]
	if layout == 0:
		_foot(cv, Vector2(sz.x / 2.0, sz.y - 120), "골목 네컷", Mk.font_pen, 70, ink)
		_foot(cv, Vector2(sz.x / 2.0, sz.y - 62), "골목 뽑기방 2층   " + day, Mk.font_b, 26, Color(ink, 0.85))
	else:
		_foot(cv, Vector2(sz.x * 0.27, sz.y - 97), "골목 네컷", Mk.font_pen, 80, ink)
		_foot(cv, Vector2(sz.x * 0.73, sz.y - 95), "골목 뽑기방 2층   " + day, Mk.font_b, 30, Color(ink, 0.85))


func _foot(cv: Control, c: Vector2, s: String, f: Font, px: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	cv.draw_string(f, Vector2(c.x - w / 2.0, c.y + (f.get_ascent(px) - f.get_descent(px)) / 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


# --- input -------------------------------------------------------------------------------------------

func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	if id == "close":
		_leave()
	elif id == "bye":
		Sfx.play("click")
		hud.act.emit("resume")
	elif id == "start":
		start()
	elif id == "now":
		if step == "shoot" and not _snap:
			_cnt = minf(_cnt, 0.02)
	elif id == "again":
		step = "pick"
		_cur = ""
		_fresh()
		_seat()
		Sfx.play("click")
	elif id == "print":
		print_it()
	elif id == "set-" or id == "set+":
		_set = posmod(_set + (1 if id == "set+" else -1), maxi(1, _sets().size()))
		_pg = 0
		Sfx.play("tick", -8.0)
	elif id == "pg-" or id == "pg+":
		_pg = posmod(_pg + (1 if id == "pg+" else -1), maxi(1, ceili(_list().size() / float(PER))))
		Sfx.play("tick", -8.0)
	elif id.begins_with("who:"):
		var w := id.substr(4)
		if friends.has(w):
			friends.erase(w)
		else:
			friends.append(w)
			if friends.size() > 2:
				friends.remove_at(0)
		Sfx.play("rustle", -6.0)
		_seat()
	elif id.begins_with("bg:"):
		bg = int(id.substr(3))
		_up().set_backdrop(bg)
		Sfx.play("click")
	elif id.begins_with("hat:"):
		hat = int(id.substr(4))
		_wear()
		Sfx.play("click")
	elif id.begins_with("pose:"):
		pose = int(id.substr(5))
		Sfx.play("tick", -8.0)
	elif id.begins_with("shot:"):
		_toggle_shot(int(id.substr(5)))
	elif id.begins_with("lay:"):
		layout = int(id.substr(4))
		Sfx.play("click")
		_repaint()
	elif id.begins_with("paper:"):
		paper = int(id.substr(6))
		Sfx.play("click")
		_repaint()
	elif id.begins_with("tone:"):
		tone = int(id.substr(5))
		Sfx.play("click")
		_repaint()
	queue_redraw()


## Esc and the X: pictures that are paid for are not thrown away by one slip.
func _leave() -> void:
	if (step == "shoot" or step == "choose") and _warn <= 0.0:
		_warn = 3.0
		Sfx.play("tick", -4.0)
		return
	Sfx.play("click")
	hud.act.emit("resume")


func _move(d: int) -> void:
	if step == "pick":
		_press("pg+" if d > 0 else "pg-")
	elif step == "shoot":
		_press("pose:%d" % posmod(pose + d, POSES.size()))


## The nearest button that way (arrow keys, gamepad).
func _step(d: Vector2) -> void:
	var from := Rect2()
	var found := false
	for h in _hits:
		if str(h[0]) == _cur:
			from = h[1]
			found = true
	var best := ""
	var bd := 1e9
	for h in _hits:
		var id := str(h[0])
		if id == _cur or id == "close":
			continue
		if not found:
			best = id
			break
		var v: Vector2 = (h[1] as Rect2).get_center() - from.get_center()
		var along := v.dot(d)
		var off := absf(v.dot(Vector2(d.y, d.x)))
		if along < 10.0 or off > along * 3.0 + 40.0:
			continue
		var cost := along + off * 2.0
		if cost < bd:
			bd = cost
			best = id
	if best != "":
		_cur = best
		Sfx.play("tick", -8.0)
		queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed() or e is InputEventMouse or e is InputEventScreenTouch:
		return
	var key := (e as InputEventKey).physical_keycode if e is InputEventKey else KEY_NONE
	var used := true
	var once := not e.is_echo()
	if e.is_action_pressed("menu") or e.is_action_pressed("leave"):
		_leave()
	elif step == "shoot":
		if e.is_action_pressed("ui_left", true):
			_move(-1)
		elif e.is_action_pressed("ui_right", true):
			_move(1)
		elif key >= KEY_1 and key <= KEY_7 and once:
			_press("pose:%d" % (key - KEY_1))
		elif (e.is_action_pressed("ui_accept") or key == KEY_SPACE or key == KEY_E) and once:
			_press("now")
		else:
			used = false
	elif e.is_action_pressed("ui_left", true):
		_step(Vector2.LEFT)
	elif e.is_action_pressed("ui_right", true):
		_step(Vector2.RIGHT)
	elif e.is_action_pressed("ui_up", true):
		_step(Vector2.UP)
	elif e.is_action_pressed("ui_down", true):
		_step(Vector2.DOWN)
	elif key == KEY_TAB and step == "pick":
		_press("set+")
	elif (e.is_action_pressed("ui_accept") or key == KEY_E) and once:
		_press(_cur if _cur != "" else str({"pick": "start", "choose": "print", "done": "bye"}.get(step, "")))
	elif step == "choose" and key >= KEY_1 and key <= KEY_6 and once:
		_press("shot:%d" % (key - KEY_1))
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


# --- drawing the booth's screen ------------------------------------------------------------------------

func _draw() -> void:
	_hits.clear()
	_frame()
	# the faceplate: ivory moulding, black glass edge, the screen; a speaker and a lamp underneath
	_rr(Rect2(40, 22, 1520, 856), Color("#e9e2d4"), 34, 2, Color("#cfc6b5"), 26)
	_rr(Rect2(66, 46, 1468, 784), Color("#121316"), 20)
	_rr(Rect2(80, 60, 1440, 756), PAGE, 8)
	for i in 26:
		draw_circle(Vector2(690 + i * 9, 854), 2.0, Color("#b9b09e"))
	draw_circle(Vector2(1500, 854), 4.5, Color("#58c46b"))
	_tx(Vector2(112, 97), "골목 네컷", Mk.font_pen, 42, CORAL)
	var names := ["인형과 배경", "촬영", "네 컷 고르기", "인쇄"]
	var at: int = ["pick", "shoot", "choose", "done"].find(step)
	var x := 340.0
	for i in 4:
		var on := i == at
		x += _tx(Vector2(x, 98), "%d  %s" % [i + 1, names[i]], Mk.ui_b if on else Mk.ui, 21, TXT if on else Color("#b5afa5")) + 36.0
	_tx(Vector2(1440, 98), "나가기", Mk.ui, 20, TXT if _hover == "close" else SUB, 2)
	draw_line(Vector2(1462, 89), Vector2(1480, 107), TXT, 2.5, true)
	draw_line(Vector2(1480, 89), Vector2(1462, 107), TXT, 2.5, true)
	_hit("close", Rect2(1370, 72, 132, 52))
	draw_line(Vector2(80, 130), Vector2(1520, 130), LINE, 1.5)
	match step:
		"pick":
			_draw_pick()
		"shoot":
			_draw_shoot()
		"choose":
			_draw_choose()
		"done":
			_draw_done()
	if _warn > 0.0:
		var s := "코인이 모자라요. 코인 %d개가 필요해요" % Arcade.BOOTH_PRICE if step == "pick" else "한 번 더 누르면 나가요. 찍은 사진은 없어져요"
		var w := Mk.ui_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_rr(Rect2(800 - w / 2.0 - 30, 748, w + 60, 54), TXT, 6)
		_tx(Vector2(800, 775), s, Mk.ui_b, 24, Color.WHITE, 1)


func _live_at(r: Rect2) -> void:
	draw_texture_rect(_live.get_texture(), r, false)
	draw_rect(r, Color(0, 0, 0, 0.5), false, 1.5)
	# corner marks, like a viewfinder
	for c in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var d: Vector2 = c[1]
		var p: Vector2 = c[0] + d * 18.0
		draw_line(p, p + Vector2(d.x * 30.0, 0), Color(1, 1, 1, 0.9), 2.5)
		draw_line(p, p + Vector2(0, d.y * 30.0), Color(1, 1, 1, 0.9), 2.5)


## A plain button of the screen: white with a thin line, filled when it is the chosen one.
func _bt(id: String, r: Rect2, s: String, on := false, px := 21) -> void:
	var hot := _hover == id or _cur == id
	_rr(r, TXT if on else (Color("#f1ede5") if hot else Color.WHITE), 5, 3 if _cur == id else 1, CORAL if _cur == id else (TXT if on else Color("#cbc5ba")))
	var f := Mk.ui_b if on else Mk.ui
	var p := px
	while p > 13 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > r.size.x - 14:
		p -= 1
	_tx(r.get_center(), s, f, p, Color.WHITE if on else TXT, 1)
	_hit(id, r)


func _big(id: String, r: Rect2, s: String, sub := "", off := false) -> void:
	var c := CORAL if not off else Color("#d8d2c7")
	if (_hover == id or _cur == id) and not off:
		c = CORAL.darkened(0.12)
	var d := Vector2(0, 2) if _is_down(id) else Vector2.ZERO
	_rr(Rect2(r.position + d, r.size), c, 6, 3 if _cur == id and not off else 0, TXT)
	if sub == "":
		_tx(r.get_center() + d, s, Mk.ui_b, 28, Color.WHITE, 1)
	else:
		_tx(Vector2(r.position.x + 30, r.get_center().y) + d, s, Mk.ui_b, 28, Color.WHITE)
		_tx(Vector2(r.end.x - 30, r.get_center().y) + d, sub, Mk.ui, 22, Color(1, 1, 1, 0.92), 2)
	if not off:
		_hit(id, r)


func _draw_pick() -> void:
	_live_at(Rect2(112, 158, 800, 600))
	_tx(Vector2(112, 786), "지금 카메라에 보이는 모습이에요", Mk.ui, 19, SUB)
	var x0 := 948.0
	_tx(Vector2(x0, 172), "같이 찍을 친구", Mk.ui_b, 23, TXT)
	_tx(Vector2(1488, 172), "두 명까지 · %d명 골랐어요" % friends.size(), Mk.ui, 18, SUB, 2)
	var sets := _sets()
	if sets.is_empty():
		_tx(Vector2(x0, 226), "아직 뽑은 인형이 없어요. 혼자 찍어도 돼요.", Mk.ui, 20, SUB)
	else:
		_set = posmod(_set, sets.size())
		_bt("set-", Rect2(x0, 194, 44, 40), "◀", false, 17)
		_tx(Vector2(x0 + 270, 214), "%s  %d" % [str(sets[_set][0]), (sets[_set][1] as Array).size()], Mk.ui_b, 20, TXT, 1)
		_bt("set+", Rect2(x0 + 496, 194, 44, 40), "▶", false, 17)
		var l: Array = sets[_set][1]
		var pages := ceili(l.size() / float(PER))
		_pg = clampi(_pg, 0, pages - 1)
		for i in PER:
			var j := _pg * PER + i
			if j >= l.size():
				break
			_bt("who:" + str(l[j][0]), Rect2(x0 + (i % 3) * 182, 246 + int(i / 3.0) * 54, 176, 46), str(l[j][1]), friends.has(str(l[j][0])), 19)
		if pages > 1:
			_bt("pg-", Rect2(x0 + 176, 410, 44, 34), "◀", false, 15)
			_tx(Vector2(x0 + 270, 427), "%d / %d" % [_pg + 1, pages], Mk.ui, 18, SUB, 1)
			_bt("pg+", Rect2(x0 + 320, 410, 44, 34), "▶", false, 15)
	_tx(Vector2(x0, 476), "배경", Mk.ui_b, 23, TXT)
	for i in _bg_tex.size():
		var r := Rect2(x0 + i * 92, 498, 80, 62)
		draw_texture_rect_region(_bg_tex[i], r, Rect2(0, 0, 400, 310))
		draw_rect(r, Color(0, 0, 0, 0.25), false, 1.0)
		var id := "bg:%d" % i
		if bg == i or _hover == id or _cur == id:
			draw_rect(r.grow(4), CORAL if _cur == id else (TXT if bg == i else Color("#b5afa5")), false, 3.0)
		_hit(id, r)
	_tx(Vector2(x0, 594), "내 머리에", Mk.ui_b, 23, TXT)
	for i in HATS.size():
		_bt("hat:%d" % i, Rect2(x0 + i * 92, 614, 84, 44), str(HATS[i]), hat == i, 18)
	_big("start", Rect2(x0, 690, 540, 68), "촬영 시작", "코인 %d개" % Arcade.BOOTH_PRICE)
	_tx(Vector2(1488, 786), "%d장을 찍고 네 장을 골라요" % SHOTS, Mk.ui, 19, SUB, 2)


func _draw_shoot() -> void:
	var r := Rect2(112, 150, 784, 588)
	_live_at(r)
	var n := ceili(_cnt)
	if not _snap and n <= 3:
		var c := Vector2(r.end.x - 70, r.position.y + 72)
		draw_circle(c, 46, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_arc(c, 46, -PI / 2.0, -PI / 2.0 + TAU * (_cnt - floorf(_cnt)), 40, Color.WHITE, 5.0, true)
		_tx(c, str(n), Mk.ui_b, 54, Color.WHITE, 1)
	if _flash > 0.0:
		draw_rect(r, Color(1, 1, 1, _flash))
	_tx(Vector2(112, 774), "%d번째 사진" % mini(shots.size() + (0 if _snap else 1), SHOTS), Mk.ui_b, 25, TXT)
	if not Save.mobile():
		_tx(Vector2(896, 774), "Space 바로 찍기", Mk.ui, 19, SUB, 2)
	# what has been taken so far
	var x0 := 936.0
	for i in SHOTS:
		var q := Rect2(x0 + (i % 3) * 188, 150 + int(i / 3.0) * 146, 176, 132)
		if i < shots.size():
			draw_texture_rect(shots[i], q, false)
		else:
			draw_rect(q, Color("#f0ece4"))
			_tx(q.get_center(), str(i + 1), Mk.ui, 28, Color("#c3bcb0"), 1)
		draw_rect(q, CORAL if i == shots.size() else Color(0, 0, 0, 0.2), false, 3.0 if i == shots.size() else 1.0)
	_tx(Vector2(x0, 476), "내 포즈", Mk.ui_b, 23, TXT)
	_tx(Vector2(1488, 476), "눌러서 바꿔요" if Save.mobile() else "← → 로 바꿔요", Mk.ui, 18, SUB, 2)
	for i in POSES.size():
		_bt("pose:%d" % i, Rect2(x0 + (i % 3) * 188, 498 + int(i / 3.0) * 56, 176, 48), str(POSES[i]), pose == i, 20)
	_big("now", Rect2(x0 + 188, 610, 364, 48), "바로 찍기")


func _draw_choose() -> void:
	_tx(Vector2(112, 164), "마음에 드는 사진 네 장을 차례로 골라 주세요", Mk.ui_b, 24, TXT)
	_tx(Vector2(908, 164), "%d / 4" % chosen.size(), Mk.ui_b, 24, CORAL, 2)
	for i in shots.size():
		var id := "shot:%d" % i
		var q := Rect2(112 + (i % 3) * 270, 192 + int(i / 3.0) * 206, 256, 192)
		draw_texture_rect((bw if tone == 1 else shots)[i], q, false)
		var k := chosen.find(i)
		draw_rect(q, CORAL if k >= 0 else (TXT if _hover == id else Color(0, 0, 0, 0.25)), false, 5.0 if k >= 0 else 1.5)
		if _cur == id:
			draw_rect(q.grow(5), TXT, false, 2.5)
		if k >= 0:
			draw_circle(q.position + Vector2(26, 26), 18, CORAL, true, -1.0, true)
			_tx(q.position + Vector2(26, 26), str(k + 1), Mk.ui_b, 22, Color.WHITE, 1)
		_hit(id, q)
	_tx(Vector2(112, 646), "모양", Mk.ui_b, 21, TXT)
	for i in LAYOUTS.size():
		_bt("lay:%d" % i, Rect2(176 + i * 104, 624, 96, 44), str(LAYOUTS[i]), layout == i, 19)
	_tx(Vector2(412, 646), "색감", Mk.ui_b, 21, TXT)
	for i in TONES.size():
		_bt("tone:%d" % i, Rect2(474 + i * 109, 624, 102, 44), str(TONES[i]), tone == i, 19)
	_tx(Vector2(112, 716), "종이", Mk.ui_b, 21, TXT)
	for i in PAPERS.size():
		var id := "paper:%d" % i
		var r := Rect2(176 + i * 123, 691, 115, 50)
		_rr(r, Color(str(PAPERS[i][1])), 4, 3 if paper == i or _cur == id else 1, CORAL if _cur == id else (TXT if paper == i else Color("#c9c3b8")))
		_tx(r.get_center(), str(PAPERS[i][0]), Mk.ui_b if paper == i else Mk.ui, 18, Color(str(PAPERS[i][2])), 1)
		_hit(id, r)
	# the paper as it will come out
	_paper_at(Rect2(950, 152, 538, 524))
	_big("print", Rect2(950, 700, 538, 64), "인쇄하기" if chosen.size() == 4 else "%d장 더 골라 주세요" % (4 - chosen.size()), "", chosen.size() < 4)


func _paper_at(box: Rect2) -> void:
	var sz := _paper_size()
	var s := sz * minf(box.size.x / sz.x, box.size.y / sz.y)
	var p := box.get_center() - s / 2.0
	draw_rect(Rect2(p + Vector2(5, 7), s), Color(0, 0, 0, 0.16))
	draw_texture_rect(_paper_vp.get_texture(), Rect2(p, s), false)
	draw_rect(Rect2(p, s), Color(0, 0, 0, 0.18), false, 1.0)


## The print slides up out of the slot, then stays there to look at.
func _draw_done() -> void:
	var sz := _paper_size()
	var s := sz * minf(600.0 / sz.y, 640.0 / sz.x)
	var e := 1.0 - pow(1.0 - _out, 3.0)
	var cx := 480.0
	var by := 776.0
	_rr(Rect2(cx - s.x / 2.0 - 46, by - 12, s.x + 92, 30), Color("#24262b"), 8)
	var h := s.y * e
	draw_texture_rect_region(_paper_vp.get_texture(), Rect2(cx - s.x / 2.0, by - h, s.x, h), Rect2(0, 0, sz.x, sz.y * e))
	draw_rect(Rect2(cx - s.x / 2.0, by - h, s.x, h), Color(0, 0, 0, 0.2), false, 1.0)
	_rr(Rect2(cx - s.x / 2.0 - 46, by, s.x + 92, 20), Color("#3a3d44"), 6)
	var x0 := 940.0
	_tx(Vector2(x0, 300), "사진이 나왔어요" if _out >= 1.0 else "인쇄하고 있어요", Mk.ui_b, 42, TXT)
	if last_path != "":
		_tx(Vector2(x0, 362), "메뉴의 사진첩에 넣어 두었어요.", Mk.ui, 23, TXT)
		_tx(Vector2(x0, 398), "내 방 액자에도 걸 수 있어요.", Mk.ui, 23, TXT)
	else:
		_tx(Vector2(x0, 362), "사진을 파일로 저장하지 못했어요.", Mk.ui, 23, TXT)
	_big("bye", Rect2(x0, 470, 420, 66), "다 봤어요")
	_bt("again", Rect2(x0, 552, 420, 56), "한 번 더 찍기", false, 23)
