class_name LookShot
extends Node
## 캐릭터 고르기 화면에 쓰는 그림. 작은 화면 두 개로 캐릭터를 한 장씩 찍어 두고 다시 쓴다.
## 도감 그림과 달리 메뉴가 열린 채 게임이 멈춰 있어도 찍힌다.

const SIZE := 192

static var cache := {}  # 캐릭터 id -> Texture2D
## 1.23.0: 그려서 만든 화면(태블릿 · 운영 컴퓨터)에서 쓰는 한 벌. 처음 부를 때 만든다.
static var _one: LookShot

var _rv: Array = []  # [SubViewport, MeshInstance3D, Camera3D, 찍는 중인 id]
var _queue: Array = []
var _want := {}  # id -> [TextureRect]
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var vp := SubViewport.new()
		vp.size = Vector2i(SIZE, SIZE)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
		env.environment.ambient_light_energy = 0.52
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, 30, 0)
		sun.light_energy = 0.8
		vp.add_child(sun)
		var mi := MeshInstance3D.new()
		vp.add_child(mi)
		var cam := Camera3D.new()
		cam.fov = 30.0
		cam.near = 0.01
		vp.add_child(cam)
		_rv.append([vp, mi, cam, ""])


## id 캐릭터의 사진. 아직 안 찍었으면 찍어 달라고 해 두고 null; 다 찍으면 ci를 다시 그린다.
static func face(id: String, ci: CanvasItem = null) -> Texture2D:
	if cache.has(id):
		return cache[id]
	if _one == null or not is_instance_valid(_one):
		_one = LookShot.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
	if not _one._want.has(id):
		_one._want[id] = []
		_one._queue.append(id)
	if ci != null and not (_one._want[id] as Array).has(ci):
		(_one._want[id] as Array).append(ci)
	return null


static func _mesh(id: String) -> ArrayMesh:
	var g := Plush.guest_by(id)
	return Plush.avatar_mesh(id) if g.is_empty() else Plush.mesh(g)


## tr 에 id 캐릭터 그림을 넣는다. 처음 보는 캐릭터면 찍고 나서 넣는다.
func show_on(id: String, tr: TextureRect) -> void:
	if cache.has(id):
		tr.texture = cache[id]
		return
	tr.texture = null
	if not _want.has(id):
		_want[id] = []
		_queue.append(id)
	(_want[id] as Array).append(tr)


func _process(_dt: float) -> void:
	if _busy or _queue.is_empty():
		return
	for r in _rv:
		if _queue.is_empty():
			break
		var id: String = _queue.pop_front()
		var mi: MeshInstance3D = r[1]
		mi.mesh = _mesh(id)
		var bb := mi.mesh.get_aabb()
		var c := bb.get_center()
		var rad := maxf(bb.size.length() * 0.5, 0.01)
		var cam: Camera3D = r[2]
		cam.position = c + Vector3(0.3, 1.2 if id in ["ray", "f_ray"] else 0.25, 1).normalized() * (rad / tan(deg_to_rad(cam.fov * 0.5)) * 0.92)
		cam.look_at(c)
		(r[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		r[3] = id
	_busy = true
	await RenderingServer.frame_post_draw
	for r in _rv:
		var id2 := str(r[3])
		if id2 == "":
			continue
		r[3] = ""
		var img := (r[0] as SubViewport).get_texture().get_image()
		if img == null:
			continue
		var tex := ImageTexture.create_from_image(img)
		cache[id2] = tex
		for tr in _want.get(id2, []):
			if not is_instance_valid(tr):
				continue
			if tr is TextureRect:
				(tr as TextureRect).texture = tex
			else:
				(tr as CanvasItem).queue_redraw()
		_want.erase(id2)
	_busy = false
