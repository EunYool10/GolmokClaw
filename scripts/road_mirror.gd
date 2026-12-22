class_name RoadMirror
extends Node3D
## 1.23.0: 골목 모퉁이의 볼록한 도로 반사경. 거울 자리에 넓게 보는 카메라를 두고, 그 그림을 좌우로 뒤집어
## 볼록하게 펴서 붙인다. 보일 때만, 가까이서는 매번, 멀리서는 한 번 걸러 그린다.
## 바깥 물건(층 2)과 사람(PEOPLE)만 비춘다. 가게 안까지 다 그리면 골목에서 화면이 4분의 1로 느려졌다.

const SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D view : source_color, filter_linear;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 q = p * (0.66 + 0.33 * r * r);
	vec3 c = texture(view, vec2(0.5 - q.x * 0.5, 0.5 + q.y * 0.5)).rgb;
	c = c * vec3(0.93, 0.95, 0.96) + vec3(0.012, 0.014, 0.016);
	ALBEDO = mix(c, vec3(0.5, 0.55, 0.6) * (0.25 + dot(c, vec3(0.6))), smoothstep(0.93, 1.0, r) * 0.5);
}
"""
const REACH := 20.0
## 운영진 · 손님 · 같이 노는 친구의 몸. 반사경에 비친다 (다른 화면에는 늘 보인다).
const PEOPLE := 1 << 9

var vp: SubViewport
var eye: Camera3D
var face: MeshInstance3D
var _n := 0
var _seen := false


## 거울 면. 앞이 +z, r 반지름, h 볼록한 높이
func build(r: float, h: float) -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	eye = Camera3D.new()
	eye.fov = 104.0
	eye.near = 0.12
	eye.far = 30.0
	eye.cull_mask = 2 | PEOPLE | Mirror.LAYER_SELF | Mirror.LAYER_SELF_TAG
	vp.add_child(eye)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADER
	m.set_shader_parameter("view", vp.get_texture())
	face = MeshInstance3D.new()
	face.mesh = Floors._dome_mesh(r, h)
	face.material_override = m
	face.set_meta("road_mirror", true)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	# 거울끼리 서로 비추지 않게 (골목의 물건은 지은 뒤에 층이 한꺼번에 바뀐다)
	if face.layers != Mirror.LAYER_MIRROR:
		face.layers = Mirror.LAYER_MIRROR
	var at := face.global_position
	var z := global_transform.basis.z.normalized()
	var d := c.global_position.distance_to(at)
	if d > REACH or (c.global_position - at).dot(z) <= 0.0 or not c.is_position_in_frustum(at) or not is_visible_in_tree():
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_seen = false
		return
	eye.global_transform = Transform3D(global_transform.basis.orthonormalized() * Basis(Vector3.UP, PI), at + z * 0.12)
	_n += 1
	if d < 7.0 or _n % 2 == 0 or not _seen:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_seen = true
