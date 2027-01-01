class_name Sculpt
extends RefCounted
## 1.30.0: 조각한 인형 (assets/plush/*.plush, tools/plush로 만든다)을 읽어 색을 입힌 모양으로 만든다.
## 조각 하나를 색만 바꿔 여러 캐릭터가 같이 쓴다. 면 셋: 천(가벼운 단계 포함) · 반들거리는 눈과 코 · 운영진 출입증.

const DIR := "res://assets/plush/%s.plush"
static var _raw := {}
static var _mats: Array = []


static func has(id: String) -> bool:
	return FileAccess.file_exists(DIR % id)


## 천: 보풀 무늬를 물체 좌표로 입힌다 (그래픽이 보통 · 낮음이면 무늬 없이 가볍게). 눈 · 코: 매끈하게
static func mats() -> Array:
	if _mats.is_empty():
		var f := StandardMaterial3D.new()
		f.vertex_color_use_as_albedo = true
		f.vertex_color_is_srgb = true
		f.roughness = 1.0
		f.metallic_specular = 0.16
		f.rim_enabled = true
		f.rim = 0.3
		f.rim_tint = 0.55
		if Mk.lod >= 1.0:
			f.normal_enabled = true
			f.normal_texture = Mk.fuzz()
			f.normal_scale = 0.45
			f.uv1_triplanar = true
			f.uv1_scale = Vector3.ONE * 26.0
		var g := StandardMaterial3D.new()
		g.vertex_color_use_as_albedo = true
		g.vertex_color_is_srgb = true
		g.roughness = 0.16
		g.metallic_specular = 0.6
		var t := StandardMaterial3D.new()
		t.vertex_color_use_as_albedo = true
		t.vertex_color_is_srgb = true
		t.roughness = 0.6
		_mats = [f, g, t]
	return _mats


static func _load(id: String) -> Dictionary:
	if _raw.has(id):
		return _raw[id]
	var b := FileAccess.get_file_as_bytes(DIR % id)
	var hl := b.decode_u32(0)
	var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hl).get_string_from_utf8())
	var at := 4 + hl
	var out := {"pal": h.pal, "blush": int(h.blush), "tone": int(h.tone), "s": []}
	for e: Dictionary in h.s:
		var n := int(e.n)
		var v := PackedVector3Array()
		var nr := PackedVector3Array()
		v.resize(n)
		nr.resize(n)
		for i in n:
			var o := at + i * 14
			v[i] = Vector3(b.decode_s16(o), b.decode_s16(o + 2), b.decode_s16(o + 4)) * 0.00001
			nr[i] = Vector3(b.decode_s8(o + 6), b.decode_s8(o + 7), b.decode_s8(o + 8)).normalized()
		var tags := PackedByteArray()
		tags.resize(n * 4)
		for i in n:
			tags.encode_u32(i * 4, b.decode_u32(at + i * 14 + 9))
		at += n * 14
		var lods: Array = []
		for l: Array in e.lods:
			var c := int(l[1])
			var ix := PackedInt32Array()
			ix.resize(c)
			for i in c:
				ix[i] = b.decode_u16(at + i * 2)
			at += c * 2
			lods.append([float(l[0]), ix])
		out.s.append({"v": v, "n": nr, "t": tags, "lods": lods})
	_raw[id] = out
	return out


## "c", "c2", "c:-0.4" (어둡게), "c2:0.2" (밝게), "#rrggbb"
static func _pal(list: Array, c: Color, c2: Color) -> PackedColorArray:
	var out := PackedColorArray()
	for e: String in list:
		if e.begins_with("#"):
			out.append(Color(e))
			continue
		var p := e.split(":")
		var k := c2 if p[0] == "c2" else c
		if p.size() > 1:
			var d := float(p[1])
			k = k.darkened(-d) if d < 0.0 else k.lightened(d)
		out.append(k)
	return out


## 면마다 [배열, {가벼운 단계}, 재질]. lod: 이 단계를 가장 자세한 것으로 쓴다
static func faces(id: String, c: Color, c2: Color, staff := false, lod := 0) -> Array:
	var d := _load(id)
	var pal := _pal(d.pal, c, c2)
	var bl := pal[d.blush]
	var tn := pal[d.tone]
	var out: Array = []
	for k in 3:
		var s: Dictionary = d.s[k]
		var n: int = (s.v as PackedVector3Array).size()
		if n == 0 or (k == 2 and not staff):
			continue
		var t: PackedByteArray = s.t
		var col := PackedColorArray()
		col.resize(n)
		for i in n:
			var q := i * 4
			var a := pal[t[q]]
			if t[q + 2] > 0:
				a = a.lerp(tn, t[q + 2] / 255.0)
			if t[q + 1] > 0:
				a = a.lerp(bl, t[q + 1] / 255.0)
			var sh := 0.5 + 0.5 * t[q + 3] / 255.0
			col[i] = Color(a.r * sh, a.g * sh, a.b * sh)
		var ar: Array = []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = s.v
		ar[Mesh.ARRAY_NORMAL] = s.n
		ar[Mesh.ARRAY_COLOR] = col
		var base := mini(lod, (s.lods as Array).size() - 1)
		ar[Mesh.ARRAY_INDEX] = s.lods[base][1]
		var ld := {}
		for j in range(base + 1, (s.lods as Array).size()):
			ld[float(s.lods[j][0])] = s.lods[j][1]
		out.append([ar, ld, mats()[k]])
	return out


static func mesh(id: String, s: float, c: Color, c2: Color, staff := false) -> ArrayMesh:
	var am := ArrayMesh.new()
	for f: Array in faces(id, c, c2, staff):
		var ar: Array = f[0]
		if s != 1.0:
			ar[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO) * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], f[1])
		am.surface_set_material(am.get_surface_count() - 1, f[2])
	return am


## 다른 부품과 합칠 때 (열쇠고리 · 배지 · 피규어): 면마다 조각을 하나씩 붙인다
static func into(root: Node3D, id: String, s: float, c: Color, c2: Color, lod := 1) -> void:
	for f: Array in faces(id, c, c2, false, lod):
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f[0])
		Mk.part(root, am, Vector3.ZERO, f[2], Vector3.ZERO, Vector3.ONE * s)


## 상자 안에 든 표면의 범위 (소품 · 헤드셋을 몸에 맞출 때)
static func span(m: ArrayMesh, lo: Vector3, hi: Vector3) -> AABB:
	var box := AABB(lo, hi - lo)
	var out := AABB()
	var any := false
	for k in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			if box.has_point(v):
				out = out.expand(v) if any else AABB(v, Vector3.ZERO)
				any = true
	return out


## 머리에 맞춘 헤드셋: 정수리를 넘는 띠, 귀덮개 둘, 입 앞 마이크. r은 발이 y = 0, 앞이 +Z인 몸, sc는 인형 배율
static func headset(r: Node3D, m: ArrayMesh, sc: float, mic := true) -> void:
	var dark := Mk.mat(Color("#1b1c1f"), 0.45)
	var pad := Mk.mat(Color("#34363b"), 0.85)
	var up := -m.get_aabb().position.y
	var hy := 0.06
	var hw := span(m, Vector3(0.0, hy - 0.006, -0.02), Vector3(0.2, hy + 0.006, 0.02)).end.x
	var top := minf(span(m, Vector3(-0.008, hy, -0.016), Vector3(0.008, hy + 0.2, 0.016)).end.y - hy, hw * 1.02)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y + up, z) * sc
	for w: float in [-0.0022, 0.0022]:
		var pts: Array = []
		for s in 17:
			var an := PI * s / 16.0
			pts.append(at.call(cos(an) * (hw + 0.0035), hy + sin(an) * (top + 0.0015), w))
		Mk.tube(r, pts, 0.0013 * sc, dark)
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(r, 0.0125 * sc, 0.006 * sc, at.call(sx * (hw + 0.0005), hy, 0.0), pad, Vector3(0, 0, 90), -1.0, 20)
		Mk.cyl(r, 0.0105 * sc, 0.004 * sc, at.call(sx * (hw + 0.005), hy, 0.0), dark, Vector3(0, 0, 90), -1.0, 20)
	if mic:
		var f := span(m, Vector3(0.012, hy - 0.026, 0.0), Vector3(0.024, hy - 0.014, 0.2)).end.z
		var c := span(m, Vector3(hw * 0.7, hy - 0.022, 0.0), Vector3(hw * 0.86, hy - 0.006, 0.2)).end.z
		var tip: Vector3 = at.call(0.018, hy - 0.02, f + 0.005)
		Mk.tube(r, [at.call(hw + 0.005, hy - 0.006, 0.004), at.call(hw * 0.86, hy - 0.016, c + 0.006), tip], 0.001 * sc, dark)
		Mk.sph(r, 0.0032 * sc, tip, dark, Vector3.ONE, 10)


const CROWD := "shader_type spatial;
varying vec4 fix;
varying vec3 fur;
vec3 lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
void vertex() {
	fix = CUSTOM0;
	fur = CUSTOM1.rgb * COLOR.rgb;
}
void fragment() {
	ALBEDO = lin(fix.rgb + fur);
	ROUGHNESS = mix(1.0, 0.18, fix.a);
	SPECULAR = mix(0.16, 0.6, fix.a);
	RIM = 0.3 * (1.0 - fix.a);
	RIM_TINT = 0.55;
}"
static var _crowd: ShaderMaterial


## 객석 손님처럼 한 번에 여럿 그릴 때 (MultiMesh): 털 색은 한 명씩 다른 색으로 물들인다. 면 하나, 앞이 -Z, 발바닥이 y = foot
static func crowd(id: String, s: float, c2: Color, foot: float, lod := 1) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var w := PackedColorArray()
	var fix := PackedByteArray()
	var fur := PackedByteArray()
	var ix := PackedInt32Array()
	var far := {}  # 멀리서 쓰는 가벼운 단계
	# 색은 털 색에 대해 곧은 식이라 검정 · 흰색으로 두 번 칠해 보면 정해진 몫과 털 색 몫이 나온다
	var dark := faces(id, Color.BLACK, c2, false, lod)
	var lite := faces(id, Color.WHITE, c2, false, lod)
	for k in dark.size():
		var base := v.size()
		var ar: Array = dark[k][0]
		var ca: PackedColorArray = ar[Mesh.ARRAY_COLOR]
		var cb: PackedColorArray = lite[k][0][Mesh.ARRAY_COLOR]
		var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var use := {}
		var lists := [ar[Mesh.ARRAY_INDEX]]
		var errs: Array = (dark[k][1] as Dictionary).keys()
		for e: float in errs:
			lists.append(dark[k][1][e])
		for j in lists.size():
			var to := PackedInt32Array()
			for i: int in lists[j]:
				if not use.has(i):
					use[i] = v.size()
					v.append(Vector3(-vs[i].x, vs[i].y, -vs[i].z) * s)
					n.append(Vector3(-ns[i].x, ns[i].y, -ns[i].z))
					w.append(Color.WHITE)
					var a := ca[i]
					var b := cb[i]
					fix.append_array([roundi(a.r * 255.0), roundi(a.g * 255.0), roundi(a.b * 255.0), 255 if k > 0 else 0])
					fur.append_array([roundi(maxf(0.0, b.r - a.r) * 255.0), roundi(maxf(0.0, b.g - a.g) * 255.0), roundi(maxf(0.0, b.b - a.b) * 255.0), 255])
				to.append(use[i])
			if j == 0:
				ix.append_array(to)
				if k > 0:
					for e: float in far:
						far[e] = (far[e] as PackedInt32Array) + to
			else:
				far[float(errs[j - 1]) * s] = to
	var low := INF
	for p in v:
		low = minf(low, p.y)
	for i in v.size():
		v[i].y += foot - low
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = w
	out[Mesh.ARRAY_CUSTOM0] = fix
	out[Mesh.ARRAY_CUSTOM1] = fur
	out[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], far, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	if _crowd == null:
		_crowd = ShaderMaterial.new()
		_crowd.shader = Shader.new()
		_crowd.shader.code = CROWD
	am.surface_set_material(0, _crowd)
	return am
