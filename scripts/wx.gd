class_name Wx
extends Node3D
## 1.15: the weather outside. Twelve kinds in one table (rain, snow, wind, fog, light), and what moves
## in the street because of them: slanting rain and snow, leaves blown along the alley, fog, lightning
## with thunder. The controller in 상황실 picks a kind; otherwise the real weather is followed.

const KINDS := ["clear", "few", "cloudy", "wind", "fog", "dust", "drizzle", "rain", "storm", "sleet", "snow", "blizzard"]

## n name, o what you hear about it at the door · rain, snow 0..1, db louder or quieter rain · wet
## ground, white ground · grey how much of the sky is cloud · sun, win light left outside and through
## the windows · wind 0..1 · fog 0..1 · tint [colour, how much] over the sky and the fog
const T := {
	"clear": {"n": "맑음", "o": "", "grey": 0.0, "sun": 1.0, "win": 1.0, "wind": 0.0},
	"few": {"n": "구름 조금", "o": "밖에 구름이 조금 떠 있어요", "grey": 0.3, "sun": 0.9, "win": 0.94, "wind": 0.0},
	"cloudy": {"n": "흐림", "o": "밖이 흐려요", "grey": 1.0, "sun": 0.55, "win": 0.7, "wind": 0.0},
	"wind": {"n": "바람", "o": "밖에 바람이 세게 불어요", "grey": 0.35, "sun": 0.85, "win": 0.9, "wind": 1.0, "leaf": 1.0},
	"fog": {"n": "안개", "o": "밖에 안개가 짙게 꼈어요", "grey": 1.0, "sun": 0.2, "win": 0.62, "wind": 0.0, "fog": 0.95, "tint": [Color("#c3c9ce"), 0.7]},
	"dust": {"n": "황사", "o": "밖에 흙먼지가 날려요", "grey": 1.0, "sun": 0.45, "win": 0.66, "wind": 0.55, "fog": 0.6, "leaf": 0.45, "tint": [Color("#c9a671"), 0.7]},
	"drizzle": {"n": "이슬비", "o": "밖에 이슬비가 내려요", "rain": 0.16, "db": -8.0, "wet": true, "grey": 1.0, "sun": 0.45, "win": 0.64, "wind": 0.0},
	"rain": {"n": "비", "o": "밖에 비가 와요", "rain": 0.6, "wet": true, "grey": 1.0, "sun": 0.5, "win": 0.55, "wind": 0.12},
	"storm": {"n": "천둥 번개", "o": "밖에 천둥 번개가 쳐요", "rain": 1.0, "db": 4.0, "wet": true, "grey": 1.0, "sun": 0.2, "win": 0.4, "wind": 0.6, "leaf": 0.3, "tint": [Color("#4a515c"), 0.55]},
	"sleet": {"n": "진눈깨비", "o": "밖에 진눈깨비가 내려요", "rain": 0.26, "db": -7.0, "snow": 0.3, "wet": true, "grey": 1.0, "sun": 0.4, "win": 0.62, "wind": 0.2},
	"snow": {"n": "눈", "o": "밖에 눈이 와요", "snow": 0.5, "white": true, "grey": 1.0, "sun": 0.55, "win": 0.85, "wind": 0.0},
	"blizzard": {"n": "눈보라", "o": "밖에 눈보라가 쳐요", "snow": 1.0, "white": true, "grey": 1.0, "sun": 0.3, "win": 0.7, "wind": 1.0, "fog": 0.55, "tint": [Color("#d5dce4"), 0.6]},
}
const GREY := {"night": Color("#141a24"), "dawn": Color("#8a8790"), "day": Color("#a2abb5"), "dusk": Color("#8f7c78")}
const BLUE := {"night": Color("#0d1526"), "dawn": Color("#c79aa8"), "day": Color("#8fbbe6"), "dusk": Color("#e08a5a")}
const LIT := {"night": 0.2, "dawn": 0.72, "day": 1.0, "dusk": 0.72}
const LEAVES := 80
## Clouds by the hour (lit from below by the town at night), and the fog's light.
const CLOUD := {"night": Color("#323b4a"), "dawn": Color("#c3a3a6"), "day": Color("#d3dae1"), "dusk": Color("#b98a80")}
const MIST := {"night": 0.36, "dawn": 0.74, "day": 0.92, "dusk": 0.64}

## The sky's panels: the colour by height, clouds that drift with the wind, stars and a moon at night.
const SKY_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 base : source_color = vec3(0.05, 0.08, 0.15);
uniform vec3 low : source_color = vec3(0.1, 0.12, 0.2);
uniform vec3 cloud : source_color = vec3(0.2, 0.23, 0.29);
uniform float lit = 1.0;
uniform float cover = 0.0;
uniform float drift = 0.004;
uniform float night = 1.0;
uniform float flash = 0.0;
uniform vec3 moon = vec3(-0.80, 0.585, 0.135);
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(low, base, smoothstep(0.0, 0.55, up));
	vec2 q = d.xz / (up + 0.22) * 1.7 + vec2(-TIME * drift, TIME * drift * 0.12);
	float n = vn(q) * 0.52 + vn(q * 2.1 + 7.3) * 0.27 + vn(q * 4.3 + 1.9) * 0.14 + vn(q * 8.7 + 4.1) * 0.07;
	float t = mix(0.70, -0.20, cover);
	float k = smoothstep(t, t + 0.26, n) * smoothstep(0.0, 0.04, cover);
	if (night > 0.0) {
		vec3 a = abs(d);
		vec2 s = (a.y > a.x && a.y > a.z) ? d.xz / a.y : (a.x > a.z ? d.yz / a.x + 5.0 : d.xy / a.z + 9.0);
		s *= 34.0;
		vec2 cell = floor(s);
		float r = h(cell);
		vec2 o = vec2(h(cell + 3.1), h(cell + 8.7)) * 0.6 + 0.2;
		float star = step(0.82, r) * (1.0 - smoothstep(0.022, 0.058, length(fract(s) - o))) * (0.3 + 1.1 * (r - 0.82) / 0.18);
		star *= 0.82 + 0.18 * sin(TIME * (1.0 + r * 3.0) + r * 40.0);
		float md = distance(d, normalize(moon));
		float disc = 1.0 - smoothstep(0.040, 0.043, md);
		float cut = smoothstep(0.041, 0.046, distance(d, normalize(moon + vec3(0.004, 0.016, 0.030))));
		float seen = (1.0 - k) * night;
		c += vec3(0.85, 0.9, 1.0) * star * seen * (1.0 - disc) / lit;
		c += vec3(0.36, 0.42, 0.56) * exp(-md * 11.0) * 0.16 * night * (1.0 - k * 0.6);
		c = mix(c, vec3(1.5, 1.42, 1.18) / lit, disc * cut * seen);
	}
	vec3 cl = cloud * (0.72 + 0.5 * n);
	c = mix(c, cl, k * 0.94);
	c = mix(c * lit, vec3(0.42, 0.5, 0.75) * (0.7 + 0.9 * n), flash);
	ALBEDO = c;
}
"""
## Rain and snow: nothing behind the wall or under a roof, fading where it is close to the eye.
const FALL_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
uniform vec4 col : source_color = vec4(1.0);
uniform float wall = 4.62;
uniform float xlo = -100000.0;
uniform float xhi = 100000.0;
varying float seen;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	bool under = o.z < wall || o.x > xhi || o.x < xlo
		|| (o.x > -0.9 && o.x < 1.7 && o.z > 9.75 && o.z < 11.17 && o.y < 2.4)
		|| (o.x > 5.2 && o.x < 8.7 && o.z < 5.5 && o.y < 2.1);
	seen = smoothstep(0.35, 1.6, length((VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz));
	if (under) {
		VERTEX = vec3(0.0);
		seen = 0.0;
	}
}
void fragment() {
	ALBEDO = col.rgb;
	ALPHA = col.a * seen;
}
"""
static var _sky: ShaderMaterial
static var _fall: Shader

var fl: Floors
## Where the listener is: how loud the street sounds there (main.gd), and what can be seen from there.
var db := -80.0
var area := ""
var _leaf: MultiMesh
var _leaf_mi: MultiMeshInstance3D
var _lp: Array = []  # [pos, vel, axis, angle, spin]
var _sheets: Array = []
var _bolt: MeshInstance3D
var _next := 5.0
var _flash: Array = []  # [seconds left until it happens, strength]
var _boom := -1.0
var _rng := RandomNumberGenerator.new()


static func num(kind: String, key: String) -> float:
	return float((T.get(kind, T.clear) as Dictionary).get(key, 0.0))


static func has(kind: String, key: String) -> bool:
	return (T.get(kind, T.clear) as Dictionary).get(key, false) == true


static func title(kind: String) -> String:
	return str((T.get(kind, T.clear) as Dictionary).n)


## The forecast's weather code (WMO) to a kind.
static func of_code(code: int) -> String:
	if code >= 95:
		return "storm"
	if code in [56, 57, 66, 67]:
		return "sleet"
	if code >= 71 and code <= 77 or code >= 85:
		return "snow"
	if code in [51, 53, 55]:
		return "drizzle"
	if code >= 61:
		return "rain"
	if code >= 45:
		return "fog"
	return "cloudy" if code == 3 else ("few" if code == 2 else "clear")


static func sky_mat() -> ShaderMaterial:
	if _sky == null:
		_sky = ShaderMaterial.new()
		_sky.shader = Shader.new()
		_sky.shader.code = SKY_SHADER
	return _sky


static func fall_mat(wall: float) -> ShaderMaterial:
	if _fall == null:
		_fall = Shader.new()
		_fall.code = FALL_SHADER
	var m := ShaderMaterial.new()
	m.shader = _fall
	m.set_shader_parameter("wall", wall)
	return m


static func paint_sky(m: ShaderMaterial, kind: String, phase: String, base: Color, lit: float, flash: float) -> void:
	var cv := num(kind, "grey")
	var cl: Color = CLOUD[phase]
	var t: Variant = T.get(kind, T.clear).get("tint")
	if t is Array:
		cl = cl.lerp((t[0] as Color) * float(MIST[phase]), float(t[1]))
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("low", base.lerp(CLOUD[phase], 0.35))
	m.set_shader_parameter("cloud", cl)
	m.set_shader_parameter("lit", lit)
	m.set_shader_parameter("cover", cv)
	m.set_shader_parameter("drift", 0.006 + 0.07 * num(kind, "wind"))
	m.set_shader_parameter("night", 1.0 if phase == "night" else 0.0)
	m.set_shader_parameter("flash", clampf(flash, 0.0, 1.0))


static func sky(kind: String, phase: String) -> Color:
	var c: Color = (BLUE[phase] as Color).lerp(GREY[phase], num(kind, "grey"))
	var t: Variant = T.get(kind, T.clear).get("tint")
	if t is Array:
		c = c.lerp((t[0] as Color) * float(LIT[phase]), float(t[1]))
	c.a = 1.0
	return c


# --- what moves in the street --------------------------------------------------------------------

func build() -> void:
	_rng.randomize()
	# leaves (petals in spring): one small folded shape, its colours by the month
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := [Vector3(-0.04, 0, 0), Vector3(-0.013, 0.006, 0.021), Vector3(0.018, 0.006, 0.018), Vector3(0.046, 0, 0), Vector3(0.018, 0.006, -0.018), Vector3(-0.013, 0.006, -0.021)]
	for tri in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]:
		for k: int in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(o[k])
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	_leaf = MultiMesh.new()
	_leaf.transform_format = MultiMesh.TRANSFORM_3D
	_leaf.use_colors = true
	_leaf.mesh = st.commit()
	_leaf.mesh.surface_set_material(0, m)
	_leaf.instance_count = LEAVES
	var mo := int(Time.get_date_dict_from_system().month)
	var cols := [Color("#a8794a"), Color("#8a6238"), Color("#c49a66")]
	if mo in [3, 4, 5]:
		cols = [Color("#f6cfd9"), Color("#f3b9c8"), Color("#fbe6ea")]
	elif mo in [6, 7, 8]:
		cols = [Color("#4f8a3c"), Color("#6ea24b"), Color("#3f7433")]
	elif mo in [9, 10, 11]:
		cols = [Color("#c8622a"), Color("#d9a032"), Color("#a83c26")]
	for i in LEAVES:
		_lp.append([Vector3.ZERO, Vector3.ZERO, Vector3.UP, 0.0, 0.0])
		_drop(i, true)
		_leaf.set_instance_color(i, cols[i % 3])
	_leaf_mi = MultiMeshInstance3D.new()
	_leaf_mi.multimesh = _leaf
	_leaf_mi.layers = 3
	_leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaf_mi.custom_aabb = AABB(Vector3(-16, -1, 4), Vector3(33, 7, 8))
	_leaf_mi.visible = false
	add_child(_leaf_mi)
	# fog seen through the shop's glass and the 2층 window: thin sheets one behind the other
	for s in [[Vector3(0.3, 3.4, 6.1), Vector2(18.0, 7.2), 0.26], [Vector3(0.3, 3.4, 7.6), Vector2(18.0, 7.2), 0.34], [Vector3(0.3, 3.4, 10.6), Vector2(18.0, 7.2), 0.42],
			[Floors.O2 + Vector3(-0.6, 1.0, 4.4), Vector2(14.0, 9.0), 0.4], [Floors.O2 + Vector3(-0.6, 1.0, 7.0), Vector2(16.0, 9.0), 0.55]]:
		var q := QuadMesh.new()
		q.size = s[1]
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = sm
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = s[0]
		mi.layers = 3
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_sheets.append([mi, sm, float(s[2])])
	_bolt = MeshInstance3D.new()
	_bolt.layers = 3
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)


## A leaf starts somewhere upwind (or anywhere, when the wind has just begun).
func _drop(i: int, anywhere := false) -> void:
	var l: Array = _lp[i]
	l[0] = Vector3(_rng.randf_range(-12.0, 12.0) if anywhere else _rng.randf_range(-14.0, -10.0), _rng.randf_range(0.05, 3.4), _rng.randf_range(5.4, 11.0))
	l[1] = Vector3(_rng.randf_range(2.4, 4.6), _rng.randf_range(-0.4, 0.5), _rng.randf_range(-0.3, 0.3))
	l[2] = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
	l[3] = _rng.randf() * TAU
	l[4] = _rng.randf_range(3.0, 11.0)


func kind() -> String:
	return fl.weather


## After the weather or the hour changed.
func refresh() -> void:
	var k := kind()
	_leaf_mi.visible = num(k, "leaf") > 0.0
	_leaf.visible_instance_count = int(LEAVES * num(k, "leaf"))
	_flash.clear()
	_boom = -1.0
	_next = _rng.randf_range(2.0, 5.0)
	_bolt.visible = false
	look()
	sound(db)


func fog_color() -> Color:
	var t: Variant = T.get(kind(), T.clear).get("tint")
	var c: Color = (t[0] as Color) if t is Array else Color("#c3c9ce")
	c = c * float(MIST[fl.phase])
	c.a = 1.0
	return c


## Fog for the camera while you stand in the street, sheets of it when you look out from inside.
func look() -> void:
	var f := num(kind(), "fog")
	var c := fog_color()
	for i in _sheets.size():
		var s: Array = _sheets[i]
		var on := f > 0.0 and area == ("f2" if i >= 3 else "shop")
		(s[0] as Node3D).visible = on
		if on:
			(s[1] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, f * float(s[2]))


func fog_env(env: Environment) -> void:
	var f := num(kind(), "fog")
	env.fog_enabled = area == "street" and f > 0.0
	if not env.fog_enabled:
		return
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog_color()
	env.fog_light_energy = 1.0
	env.fog_density = minf(0.97, 0.55 + f * 0.42)
	env.fog_depth_begin = 0.6
	env.fog_depth_end = lerpf(26.0, 9.5, f)
	env.fog_depth_curve = 0.8
	env.fog_sky_affect = 1.0


## Rain and wind as loud as they are where you stand.
func sound(at_db: float) -> void:
	db = at_db
	var k := kind()
	Sfx.set_rain(num(k, "rain") > 0.0, db + num(k, "db"))
	var w := num(k, "wind")
	Sfx.set_wind(w >= 0.5, db - 4.0 + linear_to_db(maxf(w, 0.01)))


func _process(dt: float) -> void:
	var k := kind()
	if _leaf_mi.visible and area in ["street", "shop", "super", "laundry"]:
		_blow(dt, num(k, "wind"))
	if k != "storm":
		return
	_next -= dt
	if _next <= 0.0:
		_next = _rng.randf_range(7.0, 17.0)
		strike()
	if not _flash.is_empty():
		_flash[0][0] -= dt
		if float(_flash[0][0]) <= 0.0:
			var e := float((_flash.pop_front() as Array)[1])
			fl.light_now(e)
			_bolt.visible = e > 0.6
	if _boom > 0.0:
		_boom -= dt
		if _boom <= 0.0 and db > -60.0:
			Sfx.play("thunder_%d" % _rng.randi_range(0, 3), clampf(db + 6.0, -14.0, 2.0), _rng.randf_range(0.9, 1.04))


## One flash (two or three soft pulses) and its thunder a moment later.
func strike() -> void:
	_flash = [[0.0, 1.0], [0.09, 0.25], [0.07, 0.75], [0.12, 0.3], [0.16, 0.0]]
	_boom = _rng.randf_range(0.35, 2.4)
	var im := ImmediateMesh.new()
	var m := Mk.glow(Color("#dfe8ff"), 6.0)
	var at := Floors.O2 + Vector3(_rng.randf_range(-3.0, 2.0), 7.0, 10.8) if area == "f2" else Vector3(_rng.randf_range(-6.0, 6.5), 10.5, 11.85)
	_branch(im, m, at, 6.5, 0.05, 2)
	_bolt.mesh = im


func _branch(im: ImmediateMesh, m: Material, p: Vector3, length: float, w: float, forks: int) -> void:
	var pts: Array = [p]
	var n := int(length / 0.45)
	for i in n:
		p += Vector3(_rng.randf_range(-0.34, 0.34), -0.45, 0)
		pts.append(p)
		if forks > 0 and i > 1 and _rng.randf() < 0.2:
			forks -= 1
			_branch(im, m, p, length * 0.35, w * 0.5, 0)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	for i in pts.size():
		var hw := w * (1.0 - 0.8 * i / pts.size())
		im.surface_add_vertex((pts[i] as Vector3) + Vector3(hw, 0, 0))
		im.surface_add_vertex((pts[i] as Vector3) - Vector3(hw, 0, 0))
	im.surface_end()


func _blow(dt: float, w: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var gust := 0.75 + 0.35 * sin(t * 0.7) + 0.2 * sin(t * 1.9)
	for i in _leaf.visible_instance_count:
		var l: Array = _lp[i]
		var v: Vector3 = l[1]
		var p: Vector3 = l[0]
		v.y += (-0.9 + 1.1 * sin(t * 1.7 + i * 2.1)) * dt
		v.y = clampf(v.y, -0.9, 1.3)
		p += Vector3(v.x * gust * lerpf(0.5, 1.0, w), v.y, v.z + 0.4 * sin(t * 1.3 + i)) * dt
		if p.y < 0.03:
			p.y = 0.03
			v.y = _rng.randf_range(0.1, 1.2) if _rng.randf() < 0.1 else 0.0
		p.z = clampf(p.z, 5.2, 11.3)
		l[0] = p
		l[1] = v
		l[3] = float(l[3]) + float(l[4]) * gust * dt * (0.35 if p.y < 0.05 else 1.0)
		if p.x > 14.5:
			_drop(i)
		_leaf.set_instance_transform(i, Transform3D(Basis(l[2], l[3]), l[0]))


# --- pictures of the weather (the screens in 상황실) ------------------------------------------------

## A small picture of one kind, about r in every direction around c. paper is what is behind it.
static func icon(cv: CanvasItem, c: Vector2, r: float, k: String, day := true, paper := Color.WHITE) -> void:
	var grey := Color("#98a3af")
	var dark := Color("#6f7b88")
	var pale := Color("#b9c2cb")
	var blue := Color("#2f7de0")
	var lw := maxf(1.6, r * 0.085)
	match k:
		"clear":
			_sun(cv, c, r * 0.6, day, paper)
		"few":
			_sun(cv, c + Vector2(r * 0.3, -r * 0.3), r * 0.44, day, paper)
			_cloud(cv, c + Vector2(-r * 0.1, r * 0.16), r * 0.8, pale)
		"cloudy":
			_cloud(cv, c + Vector2(r * 0.32, -r * 0.24), r * 0.66, pale)
			_cloud(cv, c + Vector2(-r * 0.12, r * 0.1), r * 0.9, grey)
		"wind":
			for q: Array in [[-0.34, 0.5, 0.2], [0.0, 0.78, 0.24], [0.36, 0.42, 0.18]]:
				var y := c.y + float(q[0]) * r
				var x1 := c.x + float(q[1]) * r - r * 0.12
				var h := float(q[2]) * r
				var up := -1.0 if float(q[0]) < 0.2 else 1.0
				cv.draw_line(Vector2(c.x - r * 0.85, y), Vector2(x1, y), dark, lw, true)
				cv.draw_arc(Vector2(x1, y + up * h), h, -up * PI / 2.0, up * PI * 0.75, 20, dark, lw, true)
		"fog":
			_cloud(cv, c + Vector2(0, -r * 0.3), r * 0.8, pale)
			for j in 3:
				var y := c.y + r * (0.3 + j * 0.23)
				cv.draw_line(Vector2(c.x - r * (0.72 - j * 0.12), y), Vector2(c.x + r * (0.6 + (j % 2) * 0.16), y), grey, lw, true)
		"dust":
			for j in 4:
				var y := c.y - r * 0.5 + j * r * 0.3
				var pts := PackedVector2Array()
				for i in 17:
					var u := i / 16.0
					pts.append(Vector2(c.x - r * 0.8 + u * r * 1.6, y + sin(u * TAU * 1.2 + j) * r * 0.08))
				cv.draw_polyline(pts, Color("#c99b55") if j % 2 == 0 else Color("#ddb878"), lw, true)
			for j in 5:
				cv.draw_circle(c + Vector2(-0.6 + j * 0.3, 0.62 + (j % 2) * 0.16) * r, maxf(1.2, r * 0.055), Color("#b98743"))
		"drizzle":
			_cloud(cv, c + Vector2(0, -r * 0.22), r * 0.9, grey)
			for j in 4:
				var q := c + Vector2(-0.42 + j * 0.28, 0.46 + (j % 2) * 0.22) * r
				cv.draw_line(q, q + Vector2(-0.03, 0.14) * r, blue, lw * 0.8, true)
		"rain":
			_cloud(cv, c + Vector2(0, -r * 0.22), r * 0.95, dark)
			for j in 4:
				var q := c + Vector2(-0.4 + j * 0.28, 0.4) * r
				cv.draw_line(q, q + Vector2(-0.12, 0.44) * r, blue, lw, true)
		"storm":
			_cloud(cv, c + Vector2(0, -r * 0.24), r * 0.98, Color("#566270"))
			var bolt := PackedVector2Array([Vector2(0.1, 0.16), Vector2(-0.2, 0.56), Vector2(-0.02, 0.56), Vector2(-0.14, 0.94), Vector2(0.24, 0.44), Vector2(0.05, 0.44), Vector2(0.22, 0.16)])
			for j in bolt.size():
				bolt[j] = c + bolt[j] * r
			cv.draw_colored_polygon(bolt, Color("#f2ac16"))
			for sx in [-0.5, 0.46]:
				var q := c + Vector2(sx, 0.4) * r
				cv.draw_line(q, q + Vector2(-0.1, 0.36) * r, blue, lw, true)
		"sleet":
			_cloud(cv, c + Vector2(0, -r * 0.22), r * 0.92, grey)
			for j in 2:
				var q := c + Vector2(-0.32 + j * 0.56, 0.4) * r
				cv.draw_line(q, q + Vector2(-0.1, 0.36) * r, blue, lw, true)
			_flake(cv, c + Vector2(-0.02, 0.62) * r, r * 0.17)
			_flake(cv, c + Vector2(0.54, 0.66) * r, r * 0.15)
		"snow":
			_cloud(cv, c + Vector2(0, -r * 0.24), r * 0.92, grey)
			for q: Vector2 in [Vector2(-0.42, 0.44), Vector2(0.04, 0.5), Vector2(0.48, 0.42), Vector2(-0.2, 0.8), Vector2(0.28, 0.82)]:
				_flake(cv, c + q * r, r * 0.13)
		"blizzard":
			_cloud(cv, c + Vector2(0, -r * 0.3), r * 0.92, dark)
			for j in 3:
				var q := c + Vector2(-0.75 + j * 0.06, 0.28 + j * 0.25) * r
				cv.draw_line(q, q + Vector2(0.62 + (j % 2) * 0.3, 0.0) * r, Color("#8fb2e0"), lw * 0.8, true)
			for q: Vector2 in [Vector2(0.36, 0.34), Vector2(0.62, 0.62), Vector2(0.1, 0.84)]:
				_flake(cv, c + q * r, r * 0.15)


static func _sun(cv: CanvasItem, c: Vector2, r: float, day: bool, paper: Color) -> void:
	if not day:
		cv.draw_circle(c, r, Color("#efc24a"))
		cv.draw_circle(c + Vector2(r * 0.48, -r * 0.32), r * 0.86, paper)
		return
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		cv.draw_line(c + d * r * 1.28, c + d * r * 1.62, Color("#f2a31b"), maxf(2.0, r * 0.14), true)
	cv.draw_circle(c, r, Color("#f5ad1f"))


static func _cloud(cv: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	cv.draw_circle(c + Vector2(-r * 0.42, r * 0.12), r * 0.36, col)
	cv.draw_circle(c + Vector2(0.0, -r * 0.1), r * 0.5, col)
	cv.draw_circle(c + Vector2(r * 0.45, r * 0.1), r * 0.38, col)
	cv.draw_rect(Rect2(c.x - r * 0.42, c.y + r * 0.1, r * 0.87, r * 0.38), col)


static func _flake(cv: CanvasItem, q: Vector2, r: float) -> void:
	for a in 3:
		var d := Vector2.from_angle(a * PI / 3.0 + PI / 6.0) * r
		cv.draw_line(q - d, q + d, Color("#5b8fd6"), maxf(1.3, r * 0.3), true)
