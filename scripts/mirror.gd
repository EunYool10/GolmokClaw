class_name Mirror
extends MeshInstance3D
## 진짜처럼 비치는 평면 거울. 내 눈을 거울 면에 대칭으로 옮긴 자리에서 거울 테두리만큼만 보이게 그려,
## 그 그림을 좌우로 뒤집어 붙인다. 가까이에서 볼 때만 그린다.
## 내 캐릭터(LAYER_SELF)는 내 눈에는 안 보이고 거울에만 보인다. 거울 면(LAYER_MIRROR)은 거울끼리 서로 비추지 않는다.

const LAYER_SELF := 1 << 19
const LAYER_MIRROR := 1 << 18
## 내 이름표: 내 눈과 CCTV에는 안 보이고 거울에만 보인다 (CCTV에서는 이름표 방향이 맞지 않는다).
const LAYER_SELF_TAG := 1 << 17
## 1.14.0: 손에 든 음식(내 눈에만 보임), 녹화 다시 보기 속 사람(상황실 화면에만 보임).
const LAYER_FP := 1 << 16
const LAYER_REC := 1 << 15
const RANGE := 6.0

var size := Vector2.ONE
## How near you must be for it to be drawn (the small ones in the lockers need less).
var reach := RANGE
var vp: SubViewport
var mcam: Camera3D
var _live: StandardMaterial3D
var _idle: StandardMaterial3D
var _warm := 0


## parent 아래 pos에 놓는다. rot_y: 0이면 +Z 쪽을 비춘다.
static func make(parent: Node3D, sz: Vector2, pos: Vector3, rot_y := 0.0) -> Mirror:
	var m := Mirror.new()
	m.size = sz
	m.position = pos
	m.rotation_degrees.y = rot_y
	parent.add_child(m)
	return m


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = size
	mesh = q
	layers = LAYER_MIRROR
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 1.22: 눈이 움직인 다음에 거울 카메라를 옮긴다 (먼저 옮기면 한 박자 늦어 가까이서 흔들려 보였다)
	process_priority = 1000
	vp = SubViewport.new()
	_size_for(false)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	mcam = Camera3D.new()
	mcam.cull_mask = 0xFFFFF & ~(LAYER_MIRROR | LAYER_FP | LAYER_REC | ControlRoom.LAYER_STILL)
	mcam.projection = Camera3D.PROJECTION_FRUSTUM
	vp.add_child(mcam)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.albedo_color = Color(0.9, 0.93, 0.95)
	mat.uv1_scale = Vector3(-1, 1, 1)
	mat.uv1_offset = Vector3(1, 0, 0)
	_live = mat
	_idle = Mk.mat(Color("#c3cacf"), 0.08, 1.0)
	material_override = _idle


## 가까이 다가가면 더 촘촘하게 그린다 (멀리서 쓰던 크기로는 가까이서 뭉개져 보였다).
func _size_for(near: bool) -> void:
	var h := 256 if Save.mobile() else 448
	if near:
		h = 448 if Save.mobile() else 900
	var want := Vector2i(maxi(16, int(round(h * size.x / size.y))), h)
	if vp.size != want:
		vp.size = want


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var on := false
	if cam != null and is_visible_in_tree():
		var c := global_position
		var b := global_basis.orthonormalized()
		var n := b.z
		var p := cam.global_position
		var d := (p - c).dot(n)
		if d > 0.03 and p.distance_to(c) < reach and _seen(cam, c, b):
			on = true
			var r := b.x
			var u := b.y
			var pp := p - n * (2.0 * d)
			mcam.global_transform = Transform3D(Basis(-r, u, -n), pp)
			var rel := c - pp
			mcam.set_frustum(size.y, Vector2(rel.dot(-r), rel.dot(u)), d + 0.004, 80.0)
			_size_for(p.distance_to(c) < 1.4 + maxf(size.x, size.y) * 0.5)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_warm = mini(_warm + 1, 3) if on else 0
	var want := _live if _warm >= 3 else _idle
	if material_override != want:
		material_override = want


func _seen(cam: Camera3D, c: Vector3, b: Basis) -> bool:
	if cam.is_position_in_frustum(c):
		return true
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			if cam.is_position_in_frustum(c + b.x * (size.x * sx) + b.y * (size.y * sy)):
				return true
	return false
