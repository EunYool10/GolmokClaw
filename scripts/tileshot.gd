extends Node
## 1.24: 메뉴 첫 쪽 사진 칸의 그림. 내 캐릭터 칸처럼 밝은 바탕에 물건 하나를 또렷하게 찍는다:
## 같이 놀기는 마주 보는 두 캐릭터, 전체 도감은 펼친 책, 오늘의 할 일은 체크한 클립보드, 사진첩은 카메라와
## 네 칸 사진, 선물은 리본 상자와 코인. 투명한 바탕으로 한 번 찍어 두고, 칸 높이에 맞춰 가운데에 그린다.

const W := 400
const H := 200

static var cache := {}  # 이름 -> Texture2D
static var _one: Node

var _want := {}  # 이름 -> [CanvasItem]
var _queue: Array = []
var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _busy := false


## 이름(t_together, t_dex, t_todo, t_album, t_gift)의 그림. 아직이면 찍어 달라고 해 두고 null; 다 찍으면 ci를 다시 그린다.
static func pic(n: String, ci: CanvasItem = null) -> Texture2D:
	if cache.has(n):
		return cache[n]
	if _one == null or not is_instance_valid(_one):
		_one = (load("res://scripts/tileshot.gd") as GDScript).new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
	var me: Node = _one
	var want: Dictionary = me.get("_want")
	if not want.has(n):
		want[n] = []
		(me.get("_queue") as Array).append(n)
	if ci != null and not (want[n] as Array).has(ci):
		(want[n] as Array).append(ci)
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.86, 0.86, 0.9)
	env.environment.ambient_light_energy = 0.75
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 28, 0)
	sun.light_energy = 1.2
	_vp.add_child(sun)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.01
	_vp.add_child(_cam)


func _process(_dt: float) -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var n: String = _queue.pop_front()
	for c in _stage.get_children():
		c.free()
	var look := _build(n)
	# 물건 전체가 들어오게 둔다: 내려다보는 방향은 물건마다
	var bb := AABB()
	var first := true
	for mi in _meshes(_stage):
		var g := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		bb = g if first else bb.merge(g)
		first = false
	var c := bb.get_center()
	var rad := maxf(bb.size.length() * 0.5, 0.01)
	var vf := deg_to_rad(_cam.fov * 0.5)
	var hf := atan(tan(vf) * float(W) / float(H))
	_cam.position = c + look.normalized() * (rad / tan(minf(vf * 1.45, hf)) * 0.98)
	_cam.look_at(c)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img != null:
		var tex := ImageTexture.create_from_image(img)
		cache[n] = tex
		for ci in _want.get(n, []):
			if is_instance_valid(ci):
				(ci as CanvasItem).queue_redraw()
	_want.erase(n)
	_busy = false


func _meshes(nd: Node) -> Array:
	var out: Array = []
	if nd is MeshInstance3D and not nd.has_meta("shade"):
		out.append(nd)
	for c in nd.get_children():
		out.append_array(_meshes(c))
	return out


## 바닥에 닿는 옅은 그림자
func _shade(at: Vector3, rx: float, rz: float) -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.1, 0.12, 0.14, 0.12)
	var mi := Mk.cyl(_stage, 1.0, 0.002, at, m, Vector3.ZERO, -1.0, 32)
	mi.scale = Vector3(rx, 1.0, rz)
	mi.set_meta("shade", true)


## 물건을 짓고, 카메라가 볼 방향을 돌려준다
func _build(n: String) -> Vector3:
	var s := _stage
	match n:
		"t_together":
			# 마주 보는 고양이와 강아지, 사이에 말풍선
			for k in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = Plush.avatar_mesh(["cat", "dog"][k])
				s.add_child(mi)
				var bb := mi.mesh.get_aabb()
				var sc := 0.5 / maxf(bb.size.y, 0.01)
				mi.scale = Vector3.ONE * sc
				mi.rotation_degrees.y = 24.0 if k == 0 else -24.0
				var ctr := mi.transform.basis * bb.get_center()
				mi.position = Vector3((k * 2 - 1) * 0.27 - ctr.x, -bb.position.y * sc, -ctr.z)
				_shade(Vector3((k * 2 - 1) * 0.27, 0.001, 0.02), 0.17, 0.12)
			Mk.soft(s, Vector3(0.2, 0.1, 0.03), Vector3(0, 0.56, 0), Mk.mat(Color("#ffffff"), 0.6), 0.04)
			Mk.box(s, Vector3(0.04, 0.04, 0.02), Vector3(-0.02, 0.5, 0), Mk.mat(Color("#ffffff"), 0.6), Vector3(0, 0, 40))
			for x: float in [-0.05, 0.0, 0.05]:
				Mk.sph(s, 0.013, Vector3(x, 0.56, 0.018), Mk.mat(Color("#7a8088"), 0.6), Vector3(1, 1, 0.4), 10)
			return Vector3(0, 0.18, 1)
		"t_dex":
			# 펼친 도감: 표지, 양쪽 쪽에 인형 사진 카드, 가름끈
			var cover := Mk.mat(Color("#2f6a8f"), 0.6)
			var paper := Mk.mat(Color("#fbfaf6"), 0.85)
			Mk.box(s, Vector3(0.7, 0.02, 0.46), Vector3(0, 0.01, 0), cover)
			var cols := ["#f2b8c6", "#bfe3c0", "#f7d58a", "#b9d3f2", "#e7c3f0", "#f5c49c", "#c9e8ea", "#f0a8a0", "#d8e6a6", "#c4c8f2", "#f6dcb0", "#b8e2d6"]
			for q: float in [-1.0, 1.0]:
				var pg := Node3D.new()
				s.add_child(pg)
				pg.position = Vector3(q * 0.168, 0.04, 0)
				pg.rotation_degrees.z = -q * 5.0
				Mk.box(pg, Vector3(0.32, 0.03, 0.42), Vector3.ZERO, paper)
				for k in 6:
					var cx := -0.1 + (k % 3) * 0.1
					var cz := -0.1 + (k / 3) * 0.2
					var col := Color(cols[(k + (6 if q > 0.0 else 0)) % cols.size()])
					Mk.box(pg, Vector3(0.082, 0.004, 0.16), Vector3(cx, 0.016, cz), Mk.mat(col, 0.8))
					Mk.sph(pg, 0.026, Vector3(cx, 0.02, cz - 0.02), Mk.mat(col.darkened(0.25), 0.7), Vector3(1, 0.35, 1), 12)
					Mk.box(pg, Vector3(0.05, 0.004, 0.012), Vector3(cx, 0.019, cz + 0.05), Mk.mat(Color("#8a8f96"), 0.8))
			Mk.box(s, Vector3(0.025, 0.004, 0.2), Vector3(0.02, 0.062, 0.26), Mk.mat(Color("#c8323a"), 0.6), Vector3(0, 10, 0))
			_shade(Vector3(0, 0.0005, 0.01), 0.36, 0.24)
			return Vector3(0, 1.05, 0.62)
		"t_todo":
			# 클립보드: 집게, 종이, 체크한 두 줄과 빈 한 줄, 옆에 연필
			var board := Node3D.new()
			s.add_child(board)
			board.rotation_degrees.y = -8.0
			Mk.soft(board, Vector3(0.36, 0.016, 0.48), Vector3(0, 0.008, 0), Mk.mat(Color("#a8794a"), 0.7), 0.012)
			Mk.box(board, Vector3(0.31, 0.004, 0.39), Vector3(0, 0.018, 0.025), Mk.mat(Color("#fdfdfa"), 0.85))
			Mk.soft(board, Vector3(0.15, 0.03, 0.06), Vector3(0, 0.03, -0.2), Mk.mat(Color("#c2c7cc"), 0.25, 0.85), 0.01)
			var green := Mk.mat(Color("#2f9a55"), 0.5)
			for k in 3:
				var z := -0.09 + k * 0.1
				for e: Array in [[Vector3(0.05, 0.004, 0.006), Vector3(-0.1, 0.022, z - 0.022)], [Vector3(0.05, 0.004, 0.006), Vector3(-0.1, 0.022, z + 0.022)], [Vector3(0.006, 0.004, 0.05), Vector3(-0.122, 0.022, z)], [Vector3(0.006, 0.004, 0.05), Vector3(-0.078, 0.022, z)]]:
					Mk.box(board, e[0], e[1], Mk.mat(Color("#5d636a"), 0.7))
				Mk.box(board, Vector3(0.13 - k * 0.02, 0.004, 0.014), Vector3(0.0 + 0.065 - k * 0.01, 0.022, z), Mk.mat(Color("#b9bdc2"), 0.8))
				if k < 2:
					# 1.25.1: V 모양 (짧은 획은 왼쪽 위에서 아래로, 긴 획은 아래 꼭짓점에서 오른쪽 위로). 전에는 거꾸로 선 V였다
					Mk.box(board, Vector3(0.034, 0.008, 0.011), Vector3(-0.109, 0.028, z + 0.003), green, Vector3(0, -45, 0))
					Mk.box(board, Vector3(0.064, 0.008, 0.011), Vector3(-0.078, 0.028, z - 0.009), green, Vector3(0, 50, 0))
			var pen := Node3D.new()
			s.add_child(pen)
			pen.position = Vector3(0.26, 0.012, 0.04)
			pen.rotation_degrees.y = 28.0
			Mk.cyl(pen, 0.012, 0.28, Vector3.ZERO, Mk.mat(Color("#f2c230"), 0.5), Vector3(90, 0, 0), -1.0, 6)
			Mk.cyl(pen, 0.0125, 0.03, Vector3(0, 0, -0.15), Mk.mat(Color("#c9cdd1"), 0.3, 0.7), Vector3(90, 0, 0), -1.0, 12)
			Mk.cyl(pen, 0.012, 0.028, Vector3(0, 0, -0.178), Mk.mat(Color("#f0a0a8"), 0.7), Vector3(90, 0, 0), -1.0, 12)
			Mk.cone(pen, 0.012, 0.04, Vector3(0, 0, 0.16), Mk.mat(Color("#e6c9a0"), 0.8), Vector3(90, 0, 0))
			_shade(Vector3(0.0, 0.0005, 0.01), 0.19, 0.25)
			return Vector3(0.05, 1.1, 0.55)
		"t_album":
			# 카메라와 기대 세운 네 칸 사진
			var cam := Node3D.new()
			s.add_child(cam)
			cam.position = Vector3(0.08, 0, 0)
			cam.rotation_degrees.y = -14.0
			var leather := Mk.mat(Color("#25282c"), 0.75)
			var silver := Mk.mat(Color("#c9ccd0"), 0.3, 0.8)
			Mk.soft(cam, Vector3(0.38, 0.17, 0.13), Vector3(0, 0.085, 0), leather, 0.025)
			Mk.soft(cam, Vector3(0.38, 0.06, 0.13), Vector3(0, 0.2, 0), silver, 0.02)
			Mk.cyl(cam, 0.082, 0.07, Vector3(0.02, 0.11, 0.09), Mk.mat(Color("#16181b"), 0.5), Vector3(90, 0, 0), -1.0, 32)
			Mk.cyl(cam, 0.086, 0.012, Vector3(0.02, 0.11, 0.128), silver, Vector3(90, 0, 0), -1.0, 32)
			Mk.cyl(cam, 0.058, 0.01, Vector3(0.02, 0.11, 0.132), Mk.mat(Color("#20324a"), 0.05, 0.6), Vector3(90, 0, 0), -1.0, 32)
			Mk.sph(cam, 0.02, Vector3(0.0, 0.125, 0.138), Mk.mat(Color("#ffffff"), 0.1), Vector3(1, 1, 0.3), 10)
			Mk.box(cam, Vector3(0.07, 0.035, 0.01), Vector3(-0.13, 0.2, 0.066), Mk.mat(Color("#2a3a4c"), 0.1, 0.5))
			Mk.box(cam, Vector3(0.06, 0.03, 0.01), Vector3(0.13, 0.2, 0.066), Mk.mat(Color("#f4f4ee"), 0.3))
			Mk.cyl(cam, 0.018, 0.02, Vector3(0.12, 0.238, 0.0), silver, Vector3.ZERO, -1.0, 14)
			var strip := Node3D.new()
			s.add_child(strip)
			strip.position = Vector3(-0.27, 0.0, -0.02)
			strip.rotation_degrees = Vector3(0, 18, 7)
			Mk.box(strip, Vector3(0.11, 0.38, 0.006), Vector3(0, 0.19, 0), Mk.mat(Color("#fbfaf6"), 0.8))
			var tones := ["#f2b8c6", "#b9d3f2", "#f7d58a", "#bfe3c0"]
			for k in 4:
				Mk.box(strip, Vector3(0.09, 0.07, 0.002), Vector3(0, 0.335 - k * 0.08, 0.004), Mk.mat(Color(tones[k]), 0.7))
				Mk.sph(strip, 0.018, Vector3(0, 0.33 - k * 0.08, 0.005), Mk.mat(Color(tones[k]).darkened(0.3), 0.7), Vector3(1, 1, 0.3), 10)
			_shade(Vector3(-0.03, 0.0005, 0.02), 0.32, 0.12)
			return Vector3(0, 0.3, 1)
		_:
			# 선물: 리본 두른 상자와 나비 매듭, 옆에 쌓은 코인
			var blue := Mk.mat(Color("#3a73c4"), 0.55)
			var ribbon := Mk.mat(Color("#d23a3f"), 0.45)
			var gold := Mk.mat(Color("#e3b23c"), 0.3, 0.8)
			var box := Node3D.new()
			s.add_child(box)
			box.position = Vector3(-0.08, 0, 0)
			box.rotation_degrees.y = 20.0
			Mk.soft(box, Vector3(0.3, 0.24, 0.3), Vector3(0, 0.12, 0), blue, 0.012)
			Mk.soft(box, Vector3(0.32, 0.06, 0.32), Vector3(0, 0.255, 0), Mk.mat(Color("#4a86d6"), 0.5), 0.012)
			Mk.box(box, Vector3(0.05, 0.29, 0.326), Vector3(0, 0.143, 0), ribbon)
			Mk.box(box, Vector3(0.326, 0.29, 0.05), Vector3(0, 0.143, 0), ribbon)
			for q: float in [-1.0, 1.0]:
				Mk.sph(box, 0.06, Vector3(q * 0.06, 0.31, 0), ribbon, Vector3(1.3, 0.55, 0.7), 14)
				Mk.box(box, Vector3(0.03, 0.004, 0.1), Vector3(q * 0.04, 0.29, 0.07), ribbon, Vector3(0, q * 25.0, 0))
			Mk.sph(box, 0.028, Vector3(0, 0.312, 0), ribbon, Vector3.ONE, 12)
			for k in 3:
				Mk.cyl(s, 0.07, 0.018, Vector3(0.28 + k * 0.004, 0.01 + k * 0.019, 0.06), gold, Vector3.ZERO, -1.0, 28)
			var lean := Mk.cyl(s, 0.07, 0.018, Vector3(0.36, 0.06, 0.13), gold, Vector3(70, 0, 0), -1.0, 28)
			lean.rotation_degrees = Vector3(72, -20, 0)
			_shade(Vector3(-0.06, 0.0005, 0.03), 0.24, 0.16)
			return Vector3(0.05, 0.42, 1)
