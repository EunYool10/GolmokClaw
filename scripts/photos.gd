class_name Photos
extends Node
## 1.14.3: little product photos for menus: each item stands on a pale paper sweep under a soft key light
## and is photographed once, then the picture is kept.

const W := 320
const H := 272

static var _done := {}

var _vp: SubViewport
var _mi: MeshInstance3D
var _cam: Camera3D
var _queue: Array = []
var _for := {}
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b9c4cb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f1f4f8")
	env.ambient_light_energy = 0.5
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -34, 0)
	key.light_energy = 0.72
	key.light_color = Color("#fff8ee")
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	key.shadow_opacity = 0.55
	key.directional_shadow_max_distance = 4.0
	_vp.add_child(key)
	# the paper sweep: floor, a bend, back
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#bac5cc")
	paper.roughness = 1.0
	var prof: Array = [Vector2(1.2, 0.0), Vector2(-0.35, 0.0)]
	for k in 9:
		var a := k * PI / 16.0
		prof.append(Vector2(-0.35 - sin(a) * 0.3, 0.3 - cos(a) * 0.3))
	prof.append(Vector2(-0.65, 1.6))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		for v: Vector3 in [Vector3(-2, p.y, p.x), Vector3(-2, q.y, q.x), Vector3(2, q.y, q.x), Vector3(-2, p.y, p.x), Vector3(2, q.y, q.x), Vector3(2, p.y, p.x)]:
			st.add_vertex(v)
	st.generate_normals()
	var sweep := MeshInstance3D.new()
	sweep.mesh = st.commit()
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	sweep.material_override = paper
	sweep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vp.add_child(sweep)
	_mi = MeshInstance3D.new()
	_mi.rotation_degrees.y = -20.0
	_vp.add_child(_mi)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.01
	_vp.add_child(_cam)


## Put the photo of a food or drink into tr, now or as soon as it has been taken.
func fill(id: String, tr: TextureRect) -> void:
	if _done.has(id):
		tr.texture = _done[id]
		return
	if not _for.has(id):
		_for[id] = []
		_queue.append(id)
	(_for[id] as Array).append(tr)


func _process(_dt: float) -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var id: String = _queue.pop_front()
	_mi.mesh = Food.mesh(id)
	# a skewer is a thin upright line: held at a slant it fills the picture
	_mi.rotation_degrees = Vector3(0, -20, -56) if id in ["food_odeng", "food_spicy"] else Vector3(0, -20, 0)
	var bb: AABB = Transform3D(_mi.basis if _mi.rotation.z != 0.0 else Basis.IDENTITY, Vector3.ZERO) * _mi.mesh.get_aabb()
	var mid := Vector3(bb.get_center().x, 0, bb.get_center().z)
	_mi.position = -(mid if _mi.rotation.z != 0.0 else _mi.basis * mid) - Vector3(0, bb.position.y, 0)
	# as large in the frame as it can be, the same small margin for a tall can and a wide bag
	var wide := maxf(bb.size.x, bb.size.z) * 1.12
	var need := maxf(bb.size.y * 1.3, wide * 1.22 * H / W)
	var c := Vector3(0, bb.size.y * 0.48, 0)
	_cam.position = c + Vector3(0, 0.2, 1).normalized() * (need * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + bb.size.z * 0.5)
	_cam.look_at(c)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img != null:
		img.generate_mipmaps()
		_done[id] = ImageTexture.create_from_image(img)
		for tr in _for.get(id, []):
			if is_instance_valid(tr):
				(tr as TextureRect).texture = _done[id]
	_for.erase(id)
	_busy = false
