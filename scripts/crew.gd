class_name Crew
extends Node3D
## 1.17.0: 3층 상황실의 운영진 두 명. 평소에는 모니터 앞 의자에 앉아 일하고, 전화나 무전으로 와 달라고 하면
## 자리에서 일어나 문과 계단을 지나 걸어서 온다 (순간이동 없음). 볼일이 끝나면 다시 걸어서 자리로 돌아간다.
## 길은 층마다 바닥을 격자로 나눠 벽(충돌 층 8)을 피해서 찾는다. 문은 다가가면 열고 지나가면 닫는다.

const NAMES := ["운영진 곰", "운영진 토끼"]
const LOOK := ["staff_bear", "staff_rabbit"]
## 자리: 상황실 왼쪽 · 오른쪽 책상 (control.gd _consoles), 그 의자의 usable
const SEAT := [[Vector3(-1.66, 0, -0.46), -10.0, "seat_a"], [Vector3(1.66, 0, -0.46), 10.0, "seat_b"]]
const CELL := 0.2
const SPEED := 1.35
const SCALE := 6.0
## 층과 층을 잇는 곳: [이 층, 다가가는 곳, 다음 층, 나오는 곳, 이쪽 문, 저쪽 문]
const PORT := [
	["f3", Vector3(77.0, 0, 3.45), "f2", Vector3(41.9, 0, 0.35), "c:b", "c:a"],
	["f2", Vector3(42.56, 0, 0.35), "f3", Vector3(77.0, 0, 2.7), "c:a", "c:b"],
	["f2", Vector3(42.2, 0, -1.5), "f1", Vector3(-0.45, 0, -1.5), "", ""],
	["f1", Vector3(-0.425, 0, -1.92), "f2", Vector3(41.3, 0, 0.2), "f:up", ""],
	["f1", Vector3(-2.3, 0, -2.87), "b1", Vector3(-38.1, 0, 0.4), "", ""],
	["b1", Vector3(-37.4, 0, -1.35), "f1", Vector3(-2.2, 0, -1.55), "", ""],
	["f1", Vector3(1.9, 0, 4.36), "st", Vector3(1.9, 0, 5.25), "", ""],
	["st", Vector3(1.9, 0, 4.64), "f1", Vector3(1.9, 0, 3.75), "", ""],
]
## 격자를 만들 때 넘지 않는 범위 (x, z)
const CLIP := {"f1": Rect2(-12, -7, 24, 11.6), "st": Rect2(-16, 4.55, 34, 11.5), "f2": Rect2(26, -8, 28, 16),
	"f3": Rect2(66, -6, 20, 14), "b1": Rect2(-46, -9, 16, 15)}
## 화면에 띄우는 말 (assets/voice의 cr_* 녹음과 같은 순서)
const SAY := {
	"cr_here": ["저 왔어요. 무슨 일이에요?", "도착했어요. 뭘 도와드릴까요?", "많이 기다리셨죠? 저 왔어요."],
	"cr_bye": ["그럼 저는 상황실로 돌아갈게요.", "이제 괜찮죠? 먼저 올라갈게요."],
	"cr_ok": ["다행이에요. 무슨 일 있으면 또 불러 주세요."],
	"cr_work": ["지금 카메라 화면을 확인하고 있어요.", "순찰 기록을 정리하는 중이에요.", "조금만요. 이것만 마저 쓸게요.", "수고 많으세요. 오늘은 조용하네요."],
}
const SUF := ["", "_b", "_c", "_d"]
const STAY := 25.0

var main: Node
var fl: Floors
## 테스트에서 걷는 속도를 올린다
var fast := 1.0
var c: Array = []
var _grids := {}
var _held := {}  # 운영진이 연 문 id → 연 시각
var _t := 0.0


func build() -> void:
	fl = main.floors
	for i in 2:
		var a := Node3D.new()
		a.name = "crew%d" % i
		add_child(a)
		var body := Node3D.new()
		body.name = "body"
		a.add_child(body)
		var mi := MeshInstance3D.new()
		mi.mesh = Plush.avatar_mesh(LOOK[i])
		var bb := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * SCALE
		mi.rotation.y = PI  # 인형은 +Z를, 사람은 -Z를 본다
		mi.position.y = -bb.position.y * SCALE
		body.add_child(mi)
		var top := bb.size.y * SCALE
		var tag := _label(NAMES[i], 30, Color(1, 1, 1))
		tag.position.y = top + 0.12
		a.add_child(tag)
		var bub := _label("", 40, Color(1.0, 0.95, 0.7))
		bub.position.y = top + 0.27
		bub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bub.width = 560.0
		bub.visible = false
		a.add_child(bub)
		var use := StaticBody3D.new()
		use.collision_layer = 16
		use.collision_mask = 0
		use.set_meta("use", "crew:%d" % i)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.5, top, 0.5)
		cs.shape = bx
		cs.position.y = top / 2.0
		use.add_child(cs)
		a.add_child(use)
		var snd := AudioStreamPlayer3D.new()
		snd.bus = "Sfx"
		snd.unit_size = 4.0
		snd.max_distance = 18.0
		snd.position.y = top * 0.8
		a.add_child(snd)
		c.append({"n": a, "body": body, "bub": bub, "snd": snd, "tag": tag, "st": "desk", "path": [], "legs": [],
			"goal": Vector3.ZERO, "me": false, "wait": 0.0, "ph": randf() * 10.0, "su": false, "yaw": 0.0,
			"gp": -1, "gt": 0.0, "follow": 0, "ok": false, "replan": 0.0})
		_sit(i, true)


func _label(t: String, px: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Mk.ui_b
	l.font_size = px
	l.pixel_size = 0.0024
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return l


# --- 어디에 있나 ------------------------------------------------------------------------

func at_desk(i: int) -> bool:
	return i >= 0 and i < c.size() and str(c[i].st) == "desk"


## 지금 보이는 운영진: [[자리, 이름]]
func where() -> Array:
	var out: Array = []
	for i in c.size():
		var n: Node3D = c[i].n
		if n.visible:
			out.append([n.global_position, NAMES[i]])
	return out


## 둘 다 자리에 없는지 (무전 · 전화를 받을 사람이 없다)
func away() -> bool:
	return not at_desk(0) and not at_desk(1)


## 와 있는 운영진 (없으면 -1)
func here() -> int:
	for i in c.size():
		if str(c[i].st) == "stay":
			return i
	return -1


func region_of(p: Vector3) -> String:
	var f := Restroom.floor_at(p)
	if f >= 0:
		return ["f1", "f2", "f3", "b1"][f]
	match fl.area_of(p):
		"f3":
			return "f3"
		"f2":
			return "f2"
		"b1", "dev":
			return "b1"
		"street":
			return "st"
	return "f1"


func _seat_xf(i: int) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(float(SEAT[i][1])))
	return Transform3D(b, ControlRoom.P(SEAT[i][0]) + b * Vector3(0, 0, 0.72))


## 의자 뒤 바닥: 앉으러 갈 때 · 일어날 때 서는 곳
func _seat_back(i: int) -> Vector3:
	var t := _seat_xf(i)
	return t.origin + t.basis * Vector3(0, 0, 0.5)


# --- 부르기 -------------------------------------------------------------------------------

## i번 (바쁘면 다른 사람)이 to로 걸어온다. 간 사람 번호, 아무도 못 가면 -1.
func send(to: Vector3, i := 0) -> int:
	var k := -1
	if at_desk(i):
		k = i
	elif at_desk(1 - i):
		k = 1 - i
	else:
		# 돌아가는 중이거나 와 있는 사람이 다시 온다
		for j in [i, 1 - i]:
			if str(c[j].st) in ["back", "stay"]:
				k = j
				break
	if k < 0:
		return -1
	var C: Dictionary = c[k]
	if str(C.st) == "desk":
		_stand(k)
	var me := main.get("player") != null and (main.player as Node3D).global_position.distance_to(to) < 3.0
	C.me = me
	C.follow = 0
	C.ok = false
	C.st = "go"
	_route(k, to)
	return k


func _stand(k: int) -> void:
	var C: Dictionary = c[k]
	var u: StaticBody3D = fl.usables.get(SEAT[k][2])
	if u != null:
		u.collision_layer = 16
	var n: Node3D = C.n
	n.position = _seat_back(k) + Vector3(0, 0.5, 0)


func _sit(k: int, now := false) -> void:
	var C: Dictionary = c[k]
	var t := _seat_xf(k)
	var n: Node3D = C.n
	C.st = "desk"
	C.path = []
	C.legs = []
	var to := t.origin + Vector3(0, 0.5, 0)
	var yaw := deg_to_rad(float(SEAT[k][1]))
	if now:
		n.position = to
		n.rotation.y = yaw
	else:
		var tw := create_tween().set_parallel()
		tw.tween_property(n, "position", to, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "rotation:y", n.rotation.y + wrapf(yaw - n.rotation.y, -PI, PI), 0.5)
	var u: StaticBody3D = fl.usables.get(SEAT[k][2])
	if u != null:
		u.collision_layer = 0
	_relayer(k, false)


func _route(k: int, to: Vector3) -> void:
	var C: Dictionary = c[k]
	C.goal = to
	C.legs = _legs(region_of((C.n as Node3D).position), region_of(to))
	_next(k)


## 층에서 층으로 가는 순서 (PORT 번호들)
func _legs(r0: String, r1: String) -> Array:
	if r0 == r1:
		return []
	var prev := {r0: -1}
	var q: Array = [r0]
	while not q.is_empty():
		var r: String = q.pop_front()
		if r == r1:
			break
		for j in PORT.size():
			if str(PORT[j][0]) == r and not prev.has(PORT[j][2]):
				prev[PORT[j][2]] = j
				q.append(PORT[j][2])
	if not prev.has(r1):
		return []
	var out: Array = []
	var r := r1
	while int(prev[r]) >= 0:
		var j: int = prev[r]
		out.push_front(j)
		r = PORT[j][0]
	return out


## 다음 목적지까지 길을 다시 찾는다 (계단 앞, 아니면 마지막 목적지)
func _next(k: int) -> void:
	var C: Dictionary = c[k]
	var to: Vector3 = C.goal
	if not (C.legs as Array).is_empty():
		to = PORT[C.legs[0]][1]
	elif str(C.st) == "back":
		to = _seat_back(k)
	C.path = _path((C.n as Node3D).position, to)
	C.replan = 2.5


# --- 격자 길 찾기 -------------------------------------------------------------------------

func _grid(r: String) -> Dictionary:
	if _grids.has(r):
		return _grids[r]
	var clip: Rect2 = CLIP[r]
	var box := AABB()
	var first := true
	var skip: Array[RID] = []
	for id in fl.doors:
		var b: Variant = fl.doors[id].get("block")
		if b != null:
			skip.append((b as StaticBody3D).get_rid())
	for nm in ["_su_block", "_lw_block"]:
		var b2: Variant = fl.get(nm)
		if b2 != null:
			skip.append((b2 as StaticBody3D).get_rid())
	for body in main.find_children("*", "StaticBody3D", true, false):
		var sb := body as StaticBody3D
		if sb.collision_layer & 8 == 0 and not skip.has(sb.get_rid()):
			continue
		var p := sb.global_position
		if not clip.has_point(Vector2(p.x, p.z)) or region_of(p) != r and r != "f1" and r != "st":
			continue
		for cs in sb.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				var sz := ((cs as CollisionShape3D).shape as BoxShape3D).size
				var ab := (sb.global_transform * (cs as CollisionShape3D).transform) * AABB(-sz / 2.0, sz)
				box = ab if first else box.merge(ab)
				first = false
	var rect := clip
	if not first:
		rect = clip.intersection(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	var w := maxi(1, ceili(rect.size.x / CELL))
	var h := maxi(1, ceili(rect.size.y / CELL))
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, w, h)
	g.cell_size = Vector2(CELL, CELL)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	var ss := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.4, 1.4, 0.4)
	q.shape = sh
	q.collision_mask = 8
	q.exclude = skip
	for x in w:
		for y in h:
			q.transform = Transform3D(Basis(), Vector3(rect.position.x + (x + 0.5) * CELL, 0.82, rect.position.y + (y + 0.5) * CELL))
			if not ss.intersect_shape(q, 1).is_empty():
				g.set_point_solid(Vector2i(x, y))
	var G := {"g": g, "o": rect.position, "w": w, "h": h}
	_grids[r] = G
	return G


func _cell(G: Dictionary, p: Vector3) -> Vector2i:
	var o: Vector2 = G.o
	return Vector2i(clampi(floori((p.x - o.x) / CELL), 0, int(G.w) - 1), clampi(floori((p.z - o.y) / CELL), 0, int(G.h) - 1))


func _world(G: Dictionary, q: Vector2i) -> Vector3:
	var o: Vector2 = G.o
	return Vector3(o.x + (q.x + 0.5) * CELL, 0, o.y + (q.y + 0.5) * CELL)


func _solid(G: Dictionary, p: Vector3) -> bool:
	return (G.g as AStarGrid2D).is_point_solid(_cell(G, p))


## 가장 가까운 빈 칸
func _snap(G: Dictionary, q: Vector2i) -> Vector2i:
	var g: AStarGrid2D = G.g
	if not g.is_point_solid(q):
		return q
	for r in range(1, 14):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := q + Vector2i(dx, dy)
				if g.region.has_point(t) and not g.is_point_solid(t) and dx * dx + dy * dy < bd:
					bd = dx * dx + dy * dy
					best = t
		if best.x >= 0:
			return best
	return q


func _path(from: Vector3, to: Vector3) -> Array:
	var G := _grid(region_of(from))
	var a := _snap(G, _cell(G, from))
	var b := _snap(G, _cell(G, to))
	var ids: Array[Vector2i] = (G.g as AStarGrid2D).get_id_path(a, b, true)
	var pts: Array = []
	for q in ids:
		pts.append(_world(G, q))
	if pts.is_empty():
		return [Vector3(to.x, 0, to.z)]
	# 끝 칸이 비어 있으면 정확히 그 자리까지
	if b == _cell(G, to) and ids[ids.size() - 1] == b:
		pts[pts.size() - 1] = Vector3(to.x, 0, to.z)
	# 줄 세우기: 막힘 없이 보이는 가장 먼 점으로 바로 간다
	var out: Array = []
	var cur := Vector3(from.x, 0, from.z)
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not _clear(G, cur, pts[j]):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


func _clear(G: Dictionary, a: Vector3, b: Vector3) -> bool:
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / (CELL * 0.4))
	for s in range(1, n + 1):
		if _solid(G, a.lerp(b, float(s) / n)):
			return false
	return true


# --- 걷기 ---------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if c.is_empty() or main == null or main.get("player") == null:
		return
	_t += dt
	var me: Vector3 = (main.player as Node3D).global_position
	for k in c.size():
		_tick(k, dt, me)
	_doors(dt)


func _tick(k: int, dt: float, me: Vector3) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var body: Node3D = C.body
	var st: String = C.st
	var w := 1.0 - exp(-10.0 * dt)
	var bub: Label3D = C.bub
	if bub.visible:
		var left := float(bub.get_meta("left", 0.0)) - dt
		bub.set_meta("left", left)
		bub.visible = left > 0.0
	var cam: Camera3D = main.get("cam")
	if cam != null:
		var near := Vector2(n.global_position.x - cam.global_position.x, n.global_position.z - cam.global_position.z).length() < 0.5
		body.visible = not near
		(C.tag as Label3D).visible = not near and n.global_position.distance_to(cam.global_position) < 9.0
	match st:
		"desk":
			# 일하는 척: 자판을 치듯 살짝 들썩이고, 가끔 옆 화면을 본다
			var ph := _t * 1.1 + float(C.ph)
			body.position.y = absf(sin(_t * 9.0 + float(C.ph))) * 0.004 if fmod(ph, 7.0) < 4.5 else 0.0
			body.rotation.x = -0.07 + sin(ph * 0.5) * 0.02
			body.rotation.y = sin(ph * 0.23) * 0.28 if fmod(ph, 11.0) > 8.0 else lerpf(body.rotation.y, 0.0, w)
			body.rotation.z = 0.0
			return
		"gate":
			_gate(k, dt, me)
			return
		"stay":
			body.position.y = lerpf(body.position.y, 0.0, w)
			body.rotation.z = lerpf(body.rotation.z, 0.0, w)
			body.rotation.x = lerpf(body.rotation.x, 0.0, w)
			var d := Vector2(me.x - n.position.x, me.z - n.position.z)
			if bool(C.me) and region_of(me) == region_of(n.position):
				if d.length() > 0.05:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), w)
				# 멀어지면 따라간다 (몇 번까지만)
				if d.length() > 3.5 and int(C.follow) < 4:
					C.follow = int(C.follow) + 1
					C.st = "go"
					_route(k, me)
					return
			C.wait = float(C.wait) - dt * fast
			if float(C.wait) <= 0.0:
				if not bool(C.ok):
					say(k, "cr_bye")
				go_back(k)
			return
		"wait_seat":
			C.wait = float(C.wait) - dt
			if float(C.wait) <= 0.0:
				if str(main.get("view")) == SEAT[k][2]:
					C.wait = 1.0
				else:
					_sit(k)
			return
	# 걷는 중 ("go", "back")
	n.position.y = move_toward(n.position.y, 0.0, dt * 1.6)
	body.rotation.x = lerpf(body.rotation.x, 0.0, w)
	body.rotation.y = lerpf(body.rotation.y, 0.0, w)
	var path: Array = C.path
	# 불러 준 사람이 움직이면 길을 다시 찾는다
	if st == "go" and bool(C.me) and (C.legs as Array).is_empty() and region_of(me) == region_of(n.position):
		C.replan = float(C.replan) - dt
		if Vector2(me.x - n.position.x, me.z - n.position.z).length() < 1.1:
			path.clear()
		elif float(C.replan) <= 0.0 and Vector2(me.x - C.goal.x, me.z - C.goal.z).length() > 1.2:
			C.goal = me
			_next(k)
			path = C.path
	if path.is_empty():
		body.position.y = lerpf(body.position.y, 0.0, w)
		body.rotation.z = lerpf(body.rotation.z, 0.0, w)
		_arrived(k)
		return
	var to: Vector3 = path[0]
	var dd := Vector3(to.x - n.position.x, 0, to.z - n.position.z)
	var step := SPEED * dt * fast
	if dd.length() <= step:
		n.position.x = to.x
		n.position.z = to.z
		path.pop_front()
	else:
		n.position += dd.normalized() * step
	if dd.length() > 0.02:
		C.yaw = atan2(-dd.x, -dd.z)
	n.rotation.y = lerp_angle(n.rotation.y, float(C.yaw), 1.0 - exp(-9.0 * dt))
	# 통통 튀며 좌우로 흔들린다 (같이 놀기 캐릭터와 같은 걸음)
	C.ph = float(C.ph) + dt * 11.0 * fast
	body.position.y = absf(sin(float(C.ph))) * 0.06
	body.rotation.z = sin(float(C.ph)) * 0.09
	var su: bool = fl.area_of(n.position) in ["super", "wc"]
	if su != bool(C.su):
		_relayer(k, su)


func _arrived(k: int) -> void:
	var C: Dictionary = c[k]
	if not (C.legs as Array).is_empty():
		C.st_was = C.st
		C.st = "gate"
		C.gp = 0
		C.gt = 0.0
		return
	if str(C.st) == "go":
		C.st = "stay"
		C.wait = STAY
		say(k, "cr_here")
	elif str(C.st) == "back":
		if str(main.get("view")) == SEAT[k][2]:
			C.st = "wait_seat"
			C.wait = 1.0
		else:
			_sit(k)


## 계단 문을 지나 다른 층으로: 문을 열고 → 사라졌다가 → 다음 층 문에서 나온다.
func _gate(k: int, dt: float, me: Vector3) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var P: Array = PORT[C.legs[0]]
	C.gt = float(C.gt) + dt * fast
	var mine := region_of(me)
	match int(C.gp):
		0:
			_door_fx(str(P[4]), mine == str(P[0]))
			C.gp = 1
		1:
			if float(C.gt) > 0.55:
				n.visible = false
				n.position = P[3]
				C.gp = 2
				C.gt = 0.0
		2:
			# 계단을 오르내리는 시간
			if float(C.gt) > 2.4:
				_door_fx(str(P[5]), mine == str(P[2]))
				n.visible = true
				var d: Vector3 = (P[3] as Vector3) - (P[1] as Vector3)
				C.yaw = atan2(-d.x, -d.z)
				n.rotation.y = C.yaw
				(C.legs as Array).pop_front()
				C.st = C.get("st_was", "go")
				C.gp = -1
				_relayer(k, fl.area_of(n.position) in ["super", "wc"])
				_next(k)


func _door_fx(d: String, seen: bool) -> void:
	if d == "":
		return
	if d.begins_with("c:"):
		if seen and fl.ctrl != null:
			fl.ctrl.door_go(d.substr(2))
	elif d == "f:up" and not fl.is_open("up"):
		fl.open_door("up", not seen)
		get_tree().create_timer(2.5 / fast).timeout.connect(func():
			if fl.is_open("up") and fl.door_clear("up", (main.player as Node3D).global_position):
				fl.close_door("up", true))


## 운영진이 지나가는 문 (경첩 문)은 다가가면 열고, 다 지나가면 닫는다.
func _doors(_dt: float) -> void:
	for id in ["staff", "room", "eps", "dev"]:
		if not fl.doors.has(id):
			continue
		var d: Dictionary = fl.doors[id]
		var pv: Node3D = d.pivot
		var mid := pv.global_position + Basis(Vector3.UP, deg_to_rad(float(d.rot))) * Vector3(float(d.w) / 2.0, 0, 0)
		var close := false
		var clear := true
		for C in c:
			var n: Node3D = C.n
			if not n.visible or str(C.st) in ["desk", "stay", "wait_seat"]:
				continue
			var dist := Vector2(n.position.x - mid.x, n.position.z - mid.z).length()
			close = close or dist < 0.9
			clear = clear and dist > 1.3 and fl.door_clear(id, n.position)
		if close and not fl.is_open(id):
			var me: Vector3 = (main.player as Node3D).global_position
			fl.open_door(id, me.distance_to(mid) > 10.0)
			_held[id] = true
		elif _held.has(id) and clear and fl.is_open(id):
			var me2: Vector3 = (main.player as Node3D).global_position
			if fl.door_clear(id, me2) and not fl.fire_open:
				fl.close_door(id, me2.distance_to(mid) > 10.0)
				_held.erase(id)
		elif _held.has(id) and not fl.is_open(id):
			_held.erase(id)


func go_back(k: int) -> void:
	var C: Dictionary = c[k]
	C.st = "back"
	C.me = false
	_route(k, _seat_back(k))


## 운영진 위치를 슈퍼 · 화장실 조명에 맞춘다 (together.gd _relayer와 같음)
func _relayer(k: int, su: bool) -> void:
	c[k].su = su
	_relayer_node(c[k].n, su)


func _relayer_node(nd: Node, su: bool) -> void:
	for ch in nd.get_children():
		if ch is GeometryInstance3D and not (ch is Label3D):
			var g := ch as GeometryInstance3D
			if g.layers == 1 or g.layers == Floors.SU_LIT:
				g.layers = Floors.SU_LIT if su else 1
		_relayer_node(ch, su)


# --- 말 ---------------------------------------------------------------------------------

## 말풍선과 목소리 (곰은 남자, 토끼는 여자 목소리)
func say(k: int, key: String, j := -1) -> String:
	var C: Dictionary = c[k]
	var lines: Array = SAY.get(key, [])
	if lines.is_empty():
		return ""
	if j < 0:
		j = randi() % lines.size()
	var t: String = lines[j]
	var bub: Label3D = C.bub
	bub.text = t
	bub.visible = true
	bub.set_meta("left", 4.5)
	var snd: AudioStreamPlayer3D = C.snd
	var cl := Comms.clip(key + SUF[j] + ("_f" if k == 1 else "_m"))
	if cl != null:
		snd.stream = cl
		snd.volume_db = Comms.sfx_db()
		snd.play()
	return t


func prompt(k: int) -> String:
	match str(c[k].st):
		"desk":
			return "%s · 말 걸기" % NAMES[k]
		"stay":
			return "%s · 이제 괜찮아요" % NAMES[k]
	return NAMES[k]


## E로 말 걸기
func talk(k: int) -> String:
	var C: Dictionary = c[k]
	match str(C.st):
		"desk":
			return say(k, "cr_work")
		"stay":
			C.ok = true
			C.wait = minf(float(C.wait), 3.0)
			return say(k, "cr_ok")
	var bub: Label3D = C.bub
	bub.text = "잠깐만요, 가는 중이에요."
	bub.visible = true
	bub.set_meta("left", 2.5)
	return bub.text
