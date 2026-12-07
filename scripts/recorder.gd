class_name Recorder
extends Node
## 상황실 녹화 (1.14.0): 내 캐릭터와 같이 노는 친구들이 어디에 있었는지 0.5초마다 적어 둔다 (최근 30분, 게임을 켜
## 둔 동안만). 상황실 콘솔에서 "녹화 다시 보기"를 켜면 그때 그 자리에 녹화 속 모습이 나타난다. 녹화 속 모습은
## Mirror.LAYER_REC 에만 있어서 상황실 카메라 화면에만 보이고, 내 눈과 거울에는 보이지 않는다.

const STEP := 0.5
const KEEP := 3600
const SPEEDS := [0, 1, 4, 16]

var main: Node3D
var times: Array = []  # 적은 시각 (unix 초)
var frames: Array = []  # 시각마다 [[key, look, pos, yaw], ...]
var events: Array = []  # [시각, 글]
var playing := false
var at := 0.0
var speed := 1
var _t := 0.0
var _ghosts := {}  # key -> Node3D


func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = STEP
		_sample()
	if playing:
		at = minf(at + dt * float(speed), span_end())
		_pose()


func _sample() -> void:
	if main == null or main.player == null:
		return
	var tg: Together = main.together
	var lk := tg.look() if tg.look() != "" else "cat"
	if Plush.is_staff(lk) and not Save.staff_has(lk):
		lk = "cat"
	var f: Array = [["me", lk, (main.player as Node3D).global_position, float(main.yaw)]]
	for id in tg.avatars:
		var a: Node3D = tg.avatars[id]
		if a.visible and tg.peers.has(id):
			f.append(["p%d" % int(id), str(tg.peers[id].a), a.global_position, a.rotation.y])
	times.append(Time.get_unix_time_from_system())
	frames.append(f)
	if times.size() > KEEP:
		times.pop_front()
		frames.pop_front()


## Something worth a caption in the recording ("오뎅을 샀어요").
func event(text: String) -> void:
	events.append([Time.get_unix_time_from_system(), text])
	while events.size() > 300 or (events.size() > 0 and times.size() > 0 and float(events[0][0]) < float(times[0])):
		events.pop_front()


func span_start() -> float:
	return float(times[0]) if times.size() > 0 else Time.get_unix_time_from_system()


func span_end() -> float:
	return float(times[times.size() - 1]) if times.size() > 0 else Time.get_unix_time_from_system()


## Recorded seconds so far.
func length() -> float:
	return span_end() - span_start()


func start(back := 60.0) -> void:
	playing = true
	speed = 1
	at = maxf(span_start(), span_end() - back)
	_pose()


func stop() -> void:
	playing = false
	for g in _ghosts.values():
		(g as Node3D).visible = false


func seek(sec: float) -> void:
	at = clampf(at + sec, span_start(), span_end())
	_pose()


func faster(d: int) -> void:
	var i := SPEEDS.find(speed)
	speed = SPEEDS[clampi(i + d, 0, SPEEDS.size() - 1)]


func at_end() -> bool:
	return at >= span_end() - 0.01


## The caption for the time being played: the last event in the 6 s before it.
func caption() -> String:
	for i in range(events.size() - 1, -1, -1):
		var et := float(events[i][0])
		if et <= at and at - et < 6.0:
			return str(events[i][1])
		if et < at - 6.0:
			break
	return ""


## Where my own recorded self is at the time being played (or null).
func me_at() -> Variant:
	var g: Node3D = _ghosts.get("me")
	return g.global_position if g != null and g.visible else null


func _index() -> int:
	var lo := 0
	var hi := times.size() - 1
	while lo < hi:
		var mid := int((lo + hi + 1) / 2.0)
		if float(times[mid]) <= at:
			lo = mid
		else:
			hi = mid - 1
	return lo


func _pose() -> void:
	if times.is_empty():
		return
	var i := _index()
	var j := mini(i + 1, times.size() - 1)
	var t0 := float(times[i])
	var t1 := float(times[j])
	var k := clampf((at - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0) if j != i else 0.0
	var nxt := {}
	for e in frames[j]:
		nxt[str(e[0])] = e
	var seen := {}
	for e in frames[i]:
		var key := str(e[0])
		seen[key] = true
		var g := _ghost(key, str(e[1]))
		var p: Vector3 = e[2]
		var y := float(e[3])
		if nxt.has(key):
			var q: Vector3 = nxt[key][2]
			if p.distance_to(q) < 3.0:
				p = p.lerp(q, k)
				y = lerp_angle(y, float(nxt[key][3]), k)
		g.global_position = p
		g.rotation.y = y
		g.visible = true
	for key in _ghosts:
		if not seen.has(key):
			(_ghosts[key] as Node3D).visible = false


func _ghost(key: String, look: String) -> Node3D:
	var g: Node3D = _ghosts.get(key)
	if g != null and str(g.get_meta("look")) == look:
		return g
	if g != null:
		g.queue_free()
	g = Node3D.new()
	g.set_meta("look", look)
	main.add_child(g)
	var mi := MeshInstance3D.new()
	mi.mesh = Plush.avatar_mesh(look)
	var bb := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * Together.AV_SCALE
	mi.rotation.y = PI
	mi.position.y = -bb.position.y * Together.AV_SCALE
	mi.layers = Mirror.LAYER_REC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	_ghosts[key] = g
	return g
