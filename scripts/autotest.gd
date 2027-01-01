extends Node
## Debug-only checks (not exported). Run:
##   godot --path . -- --autotest=<dir> --intro --shots --lineup
##   godot --path . -- --autotest=<dir> --feel           (keyboard-driven play)
##   godot --path . -- --autotest=<dir> --touch --touchtest
##   godot --headless --fixed-fps 120 --path . -- --autotest=<dir> --sim=40 [--m=1]
##   godot --path . -- --autotest=<dir> --icon

const AudShow := preload("res://scripts/aud_show.gd")

var main: Node3D
var dir := ""
var n := 0
var rng := RandomNumberGenerator.new()
var fails: Array = []


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout


func _until(cond: Callable, limit: float) -> bool:
	var t := 0.0
	while not cond.call():
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if t > limit:
			return false
	return true


func _shot(sname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	n += 1
	img.save_png(dir.path_join("%02d_%s.png" % [n, sname]))
	print("shot ", sname)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails.append(what)


func run(m: Node3D, args: Dictionary) -> void:
	main = m
	dir = args.dir
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		# a minimised or tiny window would give tiny shots
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(dir)
	rng.seed = 42
	Comms.tts_off = not args.has("tts")
	Save.reset()
	await _wait(0.2)
	if args.has("intro"):
		await intro()
	else:
		main._end_intro(true)
	if args.has("shots"):
		await shots()
	if args.has("lineup"):
		await lineup(str(args.lineup))
	if args.has("rooms"):
		await rooms()
	if args.has("v14"):
		await v14()
	if args.has("v16"):
		await v16()
	if args.has("layout"):
		await layout()
	if args.has("hanedit"):
		await hanedit()
	if args.has("dumpuse"):
		main._start_walk()
		await _wait(0.5)
		var fl: Floors = main.floors
		for id in fl.usables:
			var u: Node3D = fl.usables[id]
			if is_instance_valid(u):
				var p := u.global_position
				print("USE %s %s %s %.2f %.2f %.2f" % [id, fl.area_of(p), main.crew.region_of(p), p.x, p.y, p.z])
		for sb in main.find_children("*", "StaticBody3D", true, false):
			if sb.has_meta("use") and not fl.usables.has(str(sb.get_meta("use"))):
				var p2: Vector3 = (sb as Node3D).global_position
				print("USE %s %s %s %.2f %.2f %.2f" % [sb.get_meta("use"), fl.area_of(p2), main.crew.region_of(p2), p2.x, p2.y, p2.z])
		for k in main.machines.size():
			var p3: Vector3 = (main.machines[k] as Node3D).global_position
			print("MAC %d %s %.2f %.2f rot %.0f" % [k, fl.area_of(p3), p3.x, p3.z, (main.machines[k] as Node3D).global_rotation_degrees.y])
	if args.has("board"):
		main._start_walk()
		main._enter_inspect("board")
		await _wait(1.2)
		await _shot("board")
	if args.has("devroom"):
		await devroom()
	if args.has("v162"):
		await v162()
	if args.has("v163"):
		await v163()
	if args.has("site"):
		await site()
	if args.has("chute"):
		await chute()
	if args.has("v170"):
		await v170()
	if args.has("v180"):
		await v180()
	if args.has("v191"):
		await v191()
	if args.has("v1110"):
		await v1110()
	if args.has("v1111"):
		await v1111()
	if args.has("v1112"):
		await v1112()
	if args.has("upbar"):
		await upbar()
	if args.has("relay"):
		await relay()
	if args.has("v1113"):
		await v1113()
	if args.has("v1120"):
		await v1120()
	if args.has("v1121"):
		await v1121()
	if args.has("v1130"):
		await v1130()
	if args.has("v1140"):
		await v1140()
	if args.has("v1142"):
		await v1142()
	if args.has("v1143"):
		await v1143()
	if args.has("tts"):
		await v1143_voice()
	if args.has("v1144"):
		await v1144()
	if args.has("v1151t"):
		await v1151t(str(args.get("only", "")))
	if args.has("v1151s"):
		await v1151s(str(args.get("only", "")))
	if args.has("v1161"):
		await v1161()
	if args.has("v1162"):
		await v1162()
	if args.has("v117"):
		await v117()
	if args.has("looks"):
		await looks(str(args.looks), str(args.get("only", "")))
		return
	if args.has("v123"):
		await v123(str(args.get("only", "")))
		return
	if args.has("v122"):
		await v122(str(args.get("only", "")))
		return
	if args.has("v121"):
		await v121(str(args.get("only", "")))
		return
	if args.has("v120"):
		await v120(str(args.get("only", "")))
		return
	if args.has("v119"):
		await v119(str(args.get("only", "")))
	if args.has("v118"):
		await v118(str(args.get("only", "")))
	if args.has("v1151"):
		await v1151(str(args.get("only", "")))
	if args.has("v115s"):
		await v115s(str(args.get("only", "")))
	if args.has("v115"):
		await v115(str(args.get("only", "")))
	if args.has("telspots"):
		await telspots()
	if args.has("v1144s"):
		await v1144s()
	if args.has("walkmap"):
		await walkmap()
	if args.has("sacks"):
		await sacks()
	if args.has("v1143b"):
		await v1143b()
	if args.has("probe"):
		_probe(main.floors, AABB(Vector3(5.2, 0.3, -1.39), Vector3(3.5, 1.85, 1.75)))
		_probe(main.floors, AABB(Vector3(-8.08, 0.2, 1.42), Vector3(3.26, 2.1, 3.1)))
		_probe(main.floors, AABB(Vector3(6.6, 0.0, 4.6), Vector3(0.6, 0.12, 0.25)), true)
	if args.has("su"):
		await su_shots()
	if args.has("before"):
		await before()
	if args.has("plan"):
		plan()
	if args.has("wc"):
		await wc_shots()
	if args.has("ovl"):
		ovl_report(Vector3(4.7, -0.1, 0.2), Vector3(9.3, 3.3, 6.6))
	if args.has("top"):
		main._start_walk()
		await _wait(1.0)
		main.floors.ctrl.set_active(true)
		await _top_shot(ControlRoom.O3, 8.6, "top_3f")
		await _top_shot(Vector3(-5.5, 0, -2.2), 8.0, "top_1f_wc")
		await _top_shot(Vector3(0, 0, 1.6), 10.5, "top_1f")
	if args.has("ovlwc"):
		ovl_wc()
	if args.has("ovlb"):
		# 1.23: 지하 개발자 방, 그리고 창고 선반
		ovl_report(Floors.OB + Vector3(-6.65, -0.1, -1.9), Floors.OB + Vector3(-3.05, 3.0, 1.9))
		ovl_report(Floors.OB + Vector3(-2.95, -0.1, -2.6), Floors.OB + Vector3(0.95, 3.0, -1.4))
	if args.has("ovlaud"):
		# 1.24.2: 골목 문화회관 (로비 · 복도 · 부조종실 · 무대 뒤 · 소강당)
		for rg: Array in [["로비", Vector3(-10.4, 2.0, 16.1), Vector3(10.4, 11.5, 24.4)], ["복도", Vector3(10.0, 2.0, 11.7), Vector3(13.2, 6.0, 21.3)], ["부조종실", Vector3(-2.7, 6.5, 13.0), Vector3(2.7, 9.5, 16.3)],
				["무대 뒤 서쪽", Vector3(-17.6, 0.9, -12.4), Vector3(-10.2, 4.2, -2.9)], ["무대 뒤 동쪽", Vector3(10.2, 0.9, -12.4), Vector3(17.6, 4.2, -2.9)], ["소강당 뒤", Vector3(13.0, 0.3, -8.2), Vector3(27.0, 3.6, -0.1)],
				["대강당", Vector3(-10.2, -0.2, -4.0), Vector3(10.2, 11.2, 16.2)], ["소강당", Vector3(13.0, -0.2, 0.0), Vector3(27.0, 6.6, 14.0)]]:
			print("OVL 구역 ", rg[0])
			ovl_report(Vector3(160, 0, 0) + (rg[1] as Vector3), Vector3(160, 0, 0) + (rg[2] as Vector3))
	if args.has("ovl1244"):
		# 1.24.4: 새로 꾸민 내 방, 3.5층 동쪽 회의실들, 문화회관 유리문 안 전실
		for rg: Array in [["내 방", Vector3(0.0, -0.1, -4.2), Vector3(3.2, 2.7, -1.1)], ["3.5층 동쪽", ControlRoom.O3 + Vector3(22.9, 2.2, -5.2), ControlRoom.O3 + Vector3(41.7, 4.8, 6.2)],
				["문화회관 전실", Vector3(-7.4, -0.1, 12.55), Vector3(-3.7, 3.0, 14.2)], ["3.5층 프로젝트실", ControlRoom.O3 + Vector3(13.0, 2.2, -5.2), ControlRoom.O3 + Vector3(23.1, 4.8, 6.2)]]:
			print("OVL 구역 ", rg[0])
			ovl_report(rg[1] as Vector3, rg[2] as Vector3)
	if args.has("ovl125"):
		# 1.25.0: 고급스럽게 다시 꾸민 곳 (1층 · 2층 · 지하 · 통로)
		for rg: Array in [["1층 가게", Vector3(-4.6, -0.1, -1.1), Vector3(4.9, 3.1, 4.5)], ["2층 홀", Floors.O2 + Vector3(-2.7, -0.1, -2.5), Floors.O2 + Vector3(2.7, 2.9, 2.5)],
				["2층 놀이방", Floors.O2 + Vector3(-2.7, -0.1, -8.6), Floors.O2 + Vector3(2.7, 2.9, -2.4)], ["지하 창고", Floors.OB + Vector3(-3.1, -0.1, -2.3), Floors.OB + Vector3(3.1, 4.2, 2.3)],
				["1층 직원 통로", Vector3(-2.8, -3.2, -3.9), Vector3(0.1, 3.0, -1.1)]]:
			print("OVL 구역 ", rg[0])
			ovl_report(rg[1] as Vector3, rg[2] as Vector3)
	if args.has("ovl1251"):
		# 1.25.1: 넓힌 동쪽 작은 길과 두 터널 입구, 대강당 발코니 아래, 3.5층 복도 소화기함
		for rg: Array in [["동쪽 길", Vector3(9.2, -0.1, -1.0), Vector3(27.3, 9.5, 13.0)], ["대강당 발코니 아래", Vector3(149.9, 3.5, 5.8), Vector3(170.1, 7.0, 16.3)],
				["3.5층 소화기함", ControlRoom.O3 + Vector3(37.9, 2.2, 0.7), ControlRoom.O3 + Vector3(38.6, 4.6, 1.2)]]:
			print("OVL 구역 ", rg[0])
			ovl_report(rg[1] as Vector3, rg[2] as Vector3)
	if args.has("ovl126"):
		# 1.26.0: 새로 지은 3.5층 회의 구역 (북쪽 방 · 복도 · 남쪽 방)
		for rg: Array in [["3.5층 북쪽 서", ControlRoom.O3 + Vector3(12.9, 2.2, -8.2), ControlRoom.O3 + Vector3(34.5, 5.6, 0.8)], ["3.5층 북쪽 동", ControlRoom.O3 + Vector3(34.4, 2.2, -8.2), ControlRoom.O3 + Vector3(52.2, 5.6, 0.8)],
				["3.5층 복도", ControlRoom.O3 + Vector3(12.9, 2.2, 0.6), ControlRoom.O3 + Vector3(52.2, 5.6, 2.5)],
				["3.5층 남쪽 서", ControlRoom.O3 + Vector3(12.9, 2.2, 2.3), ControlRoom.O3 + Vector3(35.5, 5.6, 9.2)], ["3.5층 남쪽 동", ControlRoom.O3 + Vector3(35.4, 2.2, 2.3), ControlRoom.O3 + Vector3(52.2, 5.6, 9.2)],
				["3층 홀 천장", ControlRoom.O3 + Vector3(4.0, 3.0, -3.7), ControlRoom.O3 + Vector3(13.2, 5.6, 3.7)]]:
			print("OVL 구역 ", rg[0])
			ovl_report(rg[1] as Vector3, rg[2] as Vector3)
	if args.has("alarmt"):
		await alarm_test()
	if args.has("zfall"):
		# 1.26.2: 게임 전체에서 같은 면에 겹친 다른 색 상자 (깜빡이는 곳)
		zf_all()
	if args.has("ovl3"):
		ovl_report(ControlRoom.O3 + Vector3(-4.1, -0.1, -3.6), ControlRoom.O3 + Vector3(4.1, 3.3, 3.6))
	if args.has("f3"):
		await f3_shots()
	if args.has("mp3"):
		await mp3(str(args["mp3"]))
	if args.has("mp"):
		await mp(str(args.mp))
	if args.has("mp2"):
		await mp2(str(args.mp2))
	if args.has("v181b"):
		await v181b()
	if args.has("v181"):
		await v181()
	if args.has("site17"):
		await site17()
	if args.has("eggshot"):
		main._start_walk()
		await _wait(3.0)
		var m2: Node3D = main.machines[2]
		await _free(m2.global_transform * Vector3(0.0, 1.25, 0.75), m2.global_transform * Vector3(0.0, 1.0, 0.0), "egg_front")
		await _free(m2.global_transform * Vector3(-0.75, 1.3, 0.45), m2.global_transform * Vector3(-0.1, 0.98, 0.05), "egg_left")
	if args.has("zfight"):
		await zfight()
	if args.has("shapes"):
		shapes_report()
	if args.has("v1280"):
		await v1280()
	if args.has("hall1269"):
		await hall1269()
	if args.has("feel"):
		await feel()
	if args.has("touchtest"):
		await touchtest()
	if args.has("sim"):
		await sim(int(args.sim), int(args.get("m", "0")))
	if args.has("icon"):
		await iconshot()
	if args.has("quick"):
		await quick()
	if not fails.is_empty():
		print("FAILURES: ", fails)
	get_tree().quit()


func intro() -> void:
	main._intro()
	await _wait(1.25)
	await _shot("intro_coin")
	await _until(func() -> bool: return main.machines[0].yool_held, 12.0)
	await _wait(1.3)
	await _shot("intro_lift")
	await _until(func() -> bool: return main.mode == "title", 12.0)
	await _wait(1.3)
	await _shot("title")


func shots() -> void:
	main._start_walk()
	await _wait(1.5)
	await _shot("walk")
	for i in main.machines.size():
		var mc: Machine = main.machines[i]
		main._enter_machine(i)
		await _wait(1.0)
		main._coin()
		await _wait(0.6)
		await _shot("m%d_front" % i)
		var t := mc.pick_target()
		mc.car = Vector2(t.x, t.z)
		await _wait(0.5)
		main._set_view("side")
		await _wait(1.1)
		await _shot("m%d_side" % i)
		main._set_view("front")
		await _wait(0.9)
		mc.drop()
		await _until(func() -> bool: return mc.state == Machine.S.RETURN or mc.state == Machine.S.IDLE, 10.0)
		await _wait(0.4)
		await _shot("m%d_lift" % i)
		print("grab ", mc.last)
		await _until(func() -> bool: return mc.state == Machine.S.IDLE, 15.0)
		if mc.bin.is_empty():
			var b: RigidBody3D = mc.plushes[0]
			b.global_position = mc.global_transform * Vector3(-0.32, 1.25, 0.32)
			b.linear_velocity = Vector3.ZERO
		await _until(func() -> bool: return main.view == "prize", 6.0)
		await _wait(1.0)
		if i >= 1:
			await _shot("m%d_prize" % i)
		main._take()
		await _wait(1.2)
		main._set_view("front")
		await _wait(0.6)
		main._leave_machine()
		await _wait(0.3)
	Save.data.owned["cat"] = 2
	Save.data.owned["whale"] = 1
	Save.data.owned["octopus"] = 1
	Save.data.owned["turtle"] = 3
	Save.data.owned["jelly"] = 1
	for t in Plush.in_set("egg"):
		Save.data.owned[t.id] = 1
	Save.data.done = ["egg"]
	main.shelf.refresh()
	main._enter_inspect("shelf")
	await _wait(1.2)
	await _shot("shelf")
	for k in ["e_white", "e_st-amethyst", "e_bee", "e_panda", "e_angel", "e_ladybug", "e_bunny"]:
		Save.data.owned[k] = 1
	main.eggbook.refresh()
	main._set_mode("walk")
	main._enter_inspect("eggbook")
	await _wait(1.2)
	await _shot("eggbook")
	main._turn(1)
	await _wait(0.3)
	await _shot("eggbook_p2")
	main._set_mode("walk")
	main.player.global_position = Vector3(0.6, 0, 2.2)
	main.yaw = deg_to_rad(-55)
	main.pitch = -0.1
	await _wait(1.0)
	await _shot("walk_right")
	main._pause()
	await _wait(0.3)
	await _shot("menu")
	main.hud.show_menu("settings")
	await _wait(0.2)
	await _shot("settings")
	main._unpause()
	# photo: P saves a PNG with the date stamp, then the album lists it
	main.player.global_position = Vector3(-0.6, 0, 2.6)
	main.yaw = deg_to_rad(60)
	await _wait(0.8)
	main._photo()
	await _wait(0.4)
	await _shot("photo_print")
	await _wait(0.4)
	var shots: Array = main._photo_list()
	_check(shots.size() >= 1, "사진 저장 (%d장, %s)" % [shots.size(), main._photo_dir()])
	main._pause()
	main._on_act("album")
	await _wait(0.3)
	await _shot("album")
	main._unpause()


func quick() -> void:
	for t in Plush.in_set("sea"):
		Save.data.owned[t.id] = 1
	main.shelf.refresh()
	main._start_walk()
	main._enter_inspect("shelf")
	await _wait(1.3)
	await _shot("shelf")
	main._set_mode("walk")
	main.player.global_position = Vector3(-0.6, 0, 2.6)
	main.yaw = deg_to_rad(60)
	await _wait(1.0)
	main._photo()
	await _wait(0.5)
	await _shot("photo_print")


func lineup(which := "eggs") -> void:
	var root := Node3D.new()
	root.position = Vector3(0, 0, -20)
	main.add_child(root)
	Mk.box(root, Vector3(3, 0.02, 1.6), Vector3(0, 0.99, 0.2), Mk.mat(Color("#e9e5dd"), 0.9))
	Mk.box(root, Vector3(3, 1.2, 0.02), Vector3(0, 1.5, -0.4), Mk.mat(Color("#e9e5dd"), 0.9))
	var lt := OmniLight3D.new()
	lt.position = Vector3(0.3, 1.8, 1.1)
	lt.omni_range = 4.0
	lt.light_energy = 0.8
	root.add_child(lt)
	var ids: Array = ["egg", "e_white", "e_bee", "e_st-amethyst", "e_panda", "e_angel", "e_bee"]
	var back := 0.95
	if which == "ltd":
		ids = ["snowman", "tangerine", "polar", "reindeer", "fishbread", "potato", "bun", "skewer"]
		back = 1.15
	elif which == "season":
		ids = ["strawberry", "blossom", "ladybug", "sprout", "watermelon", "icecream", "sunflower", "duck"]
		back = 1.15
	elif which == "keys":
		ids = ["k_bear", "k_cat", "k_rabbit", "k_chick", "k_frog", "k_penguin", "k_pig", "k_panda", "k_octopus", "k_egg", "k_coin", "k_claw"]
		back = 1.5
	var turn := 12.0
	if which.begins_with("@"):
		if which.begins_with("@@"):
			turn = 160.0
		ids = Array(which.trim_prefix("@@").trim_prefix("@").split(","))
		back = 0.2 + ids.size() * 0.6
	for i in ids.size():
		var npc: Dictionary = Plush.staff_by(ids[i]) if str(ids[i]).begins_with("staff_") else Plush.guest_by(ids[i])
		if not npc.is_empty():
			var mi := MeshInstance3D.new()
			mi.mesh = Plush.mesh(npc)
			root.add_child(mi)
			mi.position = Vector3(-(ids.size() - 1) * 0.11 + i * 0.22, 1.0 - mi.mesh.get_aabb().position.y, 0.0)
			mi.rotation_degrees.y = turn
			continue
		var tp := Plush.by_id(ids[i])
		var v := Plush.visual(tp)
		root.add_child(v)
		v.position = Vector3(-(ids.size() - 1) * 0.11 + i * 0.22, 1.0 - Plush.bottom(tp), 0.0)
		v.rotation_degrees = Vector3(0, 180 if (which != "ltd" and i == ids.size() - 1) else 12, 0)
	main.mode = "intro"
	main.cam.fov = 21.0 if which.begins_with("@") else 50.0
	main.cam.global_position = root.global_position + Vector3(0, 1.24, back)
	main.cam.look_at(root.global_position + Vector3(0, 1.07, 0.0))
	await _wait(0.6)
	await _shot("lineup_eggs")
	main.mode = "walk"


func _key(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)


func _hold(action: String, sec: float) -> void:
	Input.action_press(action)
	await _wait(sec)
	Input.action_release(action)


## Plays through the real input path: walk, bump into things, use the machine, steer the claw.
func feel() -> void:
	main._start_walk()
	main.player.global_position = main.START_POS
	main.yaw = 0.0
	main.pitch = -0.06
	await _wait(0.5)
	var p0: Vector3 = main.player.global_position
	await _hold("fwd", 1.0)
	await _wait(0.2)
	var moved: float = p0.distance_to(main.player.global_position)
	_check(moved > 1.0 and moved < 1.8, "걷기 1초에 %.2fm (1.0~1.8)" % moved)
	await _hold("fwd", 3.0)
	await _wait(0.2)
	var z: float = main.player.global_position.z
	_check(z > 0.25, "기계 앞에서 막힘 z=%.2f" % z)
	main.yaw = 0.0
	main.pitch = -0.35
	await _wait(0.3)
	_check(main.focus.begins_with("machine:0"), "기계를 보면 사용 표시 (focus=%s)" % main.focus)
	_key("use", true)
	await _wait(0.05)
	_key("use", false)
	await _wait(0.9)
	_check(main.mode == "machine", "E로 기계 앞에 서기")
	var mc: Machine = main.machine
	var coins := int(Save.data.coins)
	_key("coin", true)
	await _wait(0.05)
	_key("coin", false)
	await _wait(0.3)
	_check(mc.state == Machine.S.PLAY and int(Save.data.coins) == coins - 1, "E로 코인 넣기")
	var c0: Vector2 = mc.car
	await _hold("m_right", 1.5)
	await _wait(0.4)
	var dx: float = mc.car.x - c0.x
	_check(dx > 0.2, "→ 1.5초에 집게가 오른쪽으로 %.2fm" % dx)
	await _hold("m_fwd", 1.0)
	await _wait(0.4)
	_check(mc.car.y < c0.y - 0.1, "↑ 누르면 집게가 안쪽으로 (z %.2f → %.2f)" % [c0.y, mc.car.y])
	_key("view", true)
	await _wait(0.05)
	_key("view", false)
	await _wait(0.9)
	var c1: Vector2 = mc.car
	await _hold("m_right", 1.0)
	await _wait(0.4)
	_check(mc.car.y < c1.y - 0.1, "옆 시점에서 → 는 화면 오른쪽(안쪽)으로 (z %.2f → %.2f)" % [c1.y, mc.car.y])
	_key("drop", true)
	await _wait(0.05)
	_key("drop", false)
	await _wait(0.2)
	_check(mc.state == Machine.S.DROP, "Space로 내리기")
	var ok := await _until(func() -> bool: return mc.state == Machine.S.IDLE, 20.0)
	_check(ok, "한 판이 끝나고 기다림 상태로 돌아옴 (%s)" % str(mc.last))
	await _wait(1.0)
	if main.view == "prize":
		_key("take", true)
		await _wait(0.05)
		_key("take", false)
		await _wait(1.0)
	_key("leave", true)
	await _wait(0.05)
	_key("leave", false)
	await _wait(0.9)
	_check(main.mode == "walk", "Q로 물러나기")
	main.player.global_position = Vector3(3.6, 0, 1.6)
	main.yaw = deg_to_rad(-90)
	await _hold("fwd", 2.5)
	_check(main.player.global_position.x < 4.45, "동전 교환기에 막힘 x=%.2f" % main.player.global_position.x)
	main.player.global_position = Vector3(0.3, 0, 3.0)
	main.yaw = PI
	await _hold("fwd", 3.0)
	_check(main.player.global_position.z < 4.3, "앞벽에 막힘 z=%.2f" % main.player.global_position.z)


## Drives the phone controls with fake screen touches.
func _touch(idx: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = get_viewport().get_final_transform() * p
	e.pressed = on
	Input.parse_input_event(e)


func _drag(idx: int, a: Vector2, b: Vector2, steps: int) -> void:
	for i in steps:
		var e := InputEventScreenDrag.new()
		e.index = idx
		var p := a.lerp(b, float(i + 1) / steps)
		var xf := get_viewport().get_final_transform()
		e.position = xf * p
		e.relative = xf.basis_xform((b - a) / steps)
		Input.parse_input_event(e)
		await get_tree().process_frame


func touchtest() -> void:
	var tp: TouchPad = main.hud.touch
	_check(tp != null, "터치 조작 화면이 있음")
	if tp == null:
		return
	main._start_walk()
	await _wait(0.6)
	await _shot("touch_walk")
	var s := tp.size
	var p0: Vector3 = main.player.global_position
	tp._layout()
	var safe := maxf(12.0, 18.0 * tp._ui_scale)
	var a := Vector2(maxf(tp._stick_r + safe, minf(s.x * 0.14, 168.0 * tp._ui_scale)), s.y - maxf(tp._stick_r + safe, s.y * 0.18))
	_touch(0, a, true)
	await _drag(0, a, a + Vector2(0, -90), 6)
	await _wait(1.0)
	_touch(0, a + Vector2(0, -90), false)
	await _wait(0.2)
	_check(main.player.global_position.z < p0.z - 0.6, "왼쪽 스틱으로 앞으로 걷기 (z %.2f → %.2f)" % [p0.z, main.player.global_position.z])
	var y0: float = main.yaw
	var r := Vector2(s.x * 0.65, s.y * 0.4)
	_touch(1, r, true)
	await _drag(1, r, r + Vector2(-120, 0), 6)
	_touch(1, r + Vector2(-120, 0), false)
	await _wait(0.2)
	_check(main.yaw > y0 + 0.2, "오른쪽 끌어서 둘러보기 (yaw %.2f → %.2f)" % [y0, main.yaw])
	main._enter_machine(0)
	await _wait(1.0)
	var mc: Machine = main.machine
	tp._layout()
	var btn := Vector2.ZERO
	for q: Array in tp._rects:
		if str(q[0]) == "coin":
			btn = (q[1] as Rect2).get_center()
			break
	_touch(2, btn, true)
	await _wait(0.1)
	_touch(2, btn, false)
	await _wait(0.4)
	_check(mc.state == Machine.S.PLAY, "[코인 넣기] 버튼")
	await _shot("touch_machine")
	var c0: Vector2 = mc.car
	_touch(0, a, true)
	await _drag(0, a, a + Vector2(90, 0), 6)
	await _wait(1.2)
	_touch(0, a + Vector2(90, 0), false)
	await _wait(0.3)
	_check(mc.car.x > c0.x + 0.15, "스틱으로 집게 옮기기 (x %.2f → %.2f)" % [c0.x, mc.car.x])
	_touch(2, btn, true)
	await _wait(0.1)
	_touch(2, btn, false)
	await _wait(0.3)
	_check(mc.state == Machine.S.DROP, "[내리기] 버튼")
	await _until(func() -> bool: return mc.state == Machine.S.IDLE, 20.0)


## 1.27.0 regression checks: full control-room floor, outside cameras, extended stage, and distinct radio tones.
## 1.28.0 (--v1280): 새 기기에서 로그인하면 계정 기록이 적용되는지 (온라인에는 보내지 않는다)
func v1280() -> void:
	var cl: Cloud = main.cloud
	var was: Dictionary = Save.data.duplicate(true)
	Save.data = Save.defaults()
	Save.data.merge({"coins": 42, "plays": 77, "wins": 31, "nick": "은율", "look": "rabbit", "owned": {"rabbit": 3}, "t": Save.now() - 86400.0}, true)
	var code := Save.export_code()
	Save.data = Save.defaults()
	Save.data.merge({"coins": 9, "plays": 1, "owned": {"cat": 1}, "t": Save.now()}, true)
	Save.data.merge({"account": "a@b.co", "uid": "u1", "rt": "x"}, true)
	Save.agree()
	cl.forget()
	cl.busy = true  # 온라인에 보내지 않게
	cl._settle(Save.parse_code(code))
	var d: Dictionary = Save.data
	_check(int(d.coins) == 42 and int(d.plays) == 77 and str(d.nick) == "은율" and str(d.look) == "rabbit", "새 기기 로그인: 계정의 코인 · 판 수 · 이름 · 캐릭터 적용 (%d %d %s %s)" % [d.coins, d.plays, d.nick, d.look])
	_check(int(d.owned.get("rabbit", 0)) == 3 and int(d.owned.get("cat", 0)) == 1, "이 기기에서 뽑은 인형도 그대로")
	_check(str(d.owner) == "u1" and str(d.uid) == "u1" and str(d.account) == "a@b.co", "이 기록은 이제 그 계정의 것")
	# 같은 계정으로 오프라인에서 더 한 기록은 그대로 새것
	Save.data.coins = 40
	Save.data.plays = 80
	Save.data.t = Save.now() + 10.0
	cl._settle(Save.parse_code(code))
	_check(int(Save.data.plays) == 80 and int(Save.data.coins) == 40, "같은 계정이면 더 늦게 한 기록이 남음")
	cl.busy = false
	cl.forget()
	cl.push()
	_check(cl.busy and not cl._seen, "온라인 기록을 보기 전에는 올리지 않고 먼저 받아 봄")
	# 로그인 유지가 끝난 계정: 다시 연결하는 단추
	Save.data.uid = ""
	Save.data.rt = ""
	main.hud.show_login("menu")
	await _wait(0.4)
	var t := ""
	for c in main.hud.login_box.get_children():
		if c is Button:
			t += (c as Button).text + "|"
	_check("Google 계정 다시 연결" in t, "다시 연결 단추: " + t)
	await _shot("login_re")
	main.hud.hide_login()
	var g: GoogleLogin = main.google
	g.no_browser = true
	GoogleLogin.force_relay = true
	g.resume("0123456789abcdef0123456789abcdef", Time.get_unix_time_from_system() + 60.0)
	_check("#p=%d&" % int(GoogleLogin.PORTS[0]) in g.page_url() and g.busy, "게임이 꺼졌다 켜진 뒤에도 브라우저를 다시 열 수 있음")
	g.cancel()
	Save.data = was
	Save.save()


func hall1269() -> void:
	var gallery_seats := 0
	for seat: Array in Floors.SEATS:
		var at: Vector3 = seat[0]
		if at.x >= 150.0 and at.x <= 170.0 and at.z >= 6.45 and at.z < 12.2 and at.y >= 4.7:
			gallery_seats += 1
	_check(gallery_seats <= 2, "대강당 2층 발코니 좌석이 관계자 공간으로 바뀜")
	var hall_panels := 0
	for id: String in main.floors.usables:
		if id.begins_with("fx:venue:") and int(id.get_slice(":", 2)) >= 32:
			hall_panels += 1
	_check(hall_panels == 0, "돌출 2×6 홀 조작판 제거")
	_check(main.floors.aud.cams.size() == 45, "대강당 카메라 45대와 외부 카메라 네 대")
	var outside_cams := 0
	for ci in range(41, 45):
		var cam: Dictionary = main.floors.aud.cams[ci]
		var at: Vector3 = (cam.head as Node3D).position
		if absf(at.x) > 10.0 or at.z > 24.0:
			outside_cams += 1
	_check(outside_cams == 4, "추가 카메라 네 대가 외벽과 정문 바깥에 설치됨")
	var aud_consts: Dictionary = main.floors.aud.get_script().get_script_constant_map()
	_check(is_equal_approx(float(aud_consts["APRON"]), -2.1), "무대 앞쪽을 0.9m 연장")
	_check(Sfx.streams.get("radio_open") is AudioStreamWAV and (Sfx.streams["radio_open"] as AudioStreamWAV).get_length() > 1.0, "제공된 무전기 효과음 연결")
	_check(main.tel._tones.back is AudioStreamWAV and (main.tel._tones.back as AudioStreamWAV).get_length() >= 5.9, "내선 연결 대기음 반복 재생")
	if OS.get_cmdline_user_args().has("--hallshot"):
		var old_pos: Vector3 = main.player.global_position
		var old_yaw: float = main.yaw
		var old_pitch: float = main.pitch
		main._start_walk()
		main.player.global_position = Vector3(164.0, 6.65, 12.6)
		main.floors.aud.show_in(true)
		main.yaw = 0.0
		main.pitch = 0.0
		await _wait(0.8)
		await _shot("hall_2f_control")
		main.player.global_position = Vector3(160.0, 0.1, 0.7)
		main.yaw = 0.0
		main.pitch = 0.0
		await _wait(0.8)
		await _shot("hall_stage_extended")
		main.player.global_position = old_pos
		main.yaw = old_yaw
		main.pitch = old_pitch


func sim(count: int, mi: int) -> void:
	main._start_walk()
	main._enter_machine(mi)
	var mc: Machine = main.machine
	var o := Vector2(mc.global_position.x, mc.global_position.z)
	await _wait(3.0)
	var wins := 0
	var grabs := 0
	var slips := {}
	var qsum := 0.0
	var stuck := 0
	var t0 := Time.get_ticks_msec()
	for i in count:
		Save.data.coins = 10
		Save.data.miss = {"land": 0, "egg": 0}
		main._coin()
		await _wait(0.1)
		var t := mc.pick_target()
		var aim := Vector2(t.x, t.z) + Vector2(rng.randfn(0.0, 0.012), rng.randfn(0.0, 0.012))
		mc.car = aim.clamp(Vector2(-Machine.LIM, -Machine.LIM), Vector2(Machine.LIM, Machine.LIM))
		mc.car_v = Vector2.ZERO
		mc.swing = Vector2.ZERO
		mc.swing_v = Vector2.ZERO
		await _wait(0.3)
		mc.drop()
		var ok := await _until(func() -> bool: return mc.state == Machine.S.IDLE, 30.0)
		if not ok:
			stuck += 1
			print("play %d stuck in state %d" % [i, mc.state])
			continue
		var r: Dictionary = mc.last
		qsum += float(r.get("q", 0.0))
		if r.get("grab", false):
			grabs += 1
			var sl: String = r.get("slip", "")
			slips[sl] = int(slips.get(sl, 0)) + 1
		if r.get("win", false):
			wins += 1
			var landed := await _until(func() -> bool: return not mc.bin.is_empty(), 4.0)
			print("win %d reached the prize bin: %s" % [i, landed])
		print("play %d  %s" % [i, r])
		main._take(false)
		await _wait(0.2)
	var bad := 0
	for b in mc.plushes:
		var p: Vector3 = (b as RigidBody3D).global_position - mc.global_position
		if p.y < 0.95 or absf(p.x) > 0.46 or absf(p.z) > 0.46:
			bad += 1
	print("SIM machine=%d plays=%d wins=%d grabs=%d avg_q=%.2f slips=%s stuck=%d out_of_bounds=%d plush=%d secs=%.1f" % [mi + 1, count, wins, grabs, qsum / maxf(1.0, count), slips, stuck, bad, mc.plushes.size(), (Time.get_ticks_msec() - t0) / 1000.0])


## App icon: the cheese cat plush on the machine's red, saved as square PNGs.
func iconshot() -> void:
	main.hud.visible = false
	var root := Node3D.new()
	root.position = Vector3(0, 0, 14)
	main.add_child(root)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("#c8323d")
	Mk.box(root, Vector3(3, 3, 0.02), Vector3(0, 1.0, -0.4), red)
	var v := Plush.visual(Plush.by_id("cat"))
	root.add_child(v)
	v.position = Vector3(0, 1.0, 0)
	v.rotation_degrees = Vector3(0, -12, 0)
	for l in [[Vector3(0.25, 1.3, 0.5), 0.55], [Vector3(-0.35, 1.05, 0.45), 0.22]]:
		var om := OmniLight3D.new()
		om.position = l[0]
		om.omni_range = 2.0
		om.light_energy = l[1]
		root.add_child(om)
	main.mode = "intro"
	main.cam.fov = 30.0
	main.cam.global_position = root.global_position + Vector3(0, 1.06, 0.48)
	main.cam.look_at(root.global_position + Vector3(0, 1.048, 0))
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var side := mini(img.get_width(), img.get_height())
	var sq := img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
	for px in [512, 256, 48, 32, 16]:
		var c := sq.duplicate() as Image
		c.resize(px, px, Image.INTERPOLATE_LANCZOS)
		c.save_png(dir.path_join("icon_%d.png" % px))
	print("icon saved")


## Everything new in 1.3.0: the chalkboard, the STAFF door, corridor, 2층, 지하 창고, 개발자 방,
## the close-up viewer, the coin changer and its receipt, record codes, photo frames, practice.
func _look(p: Vector3, yaw_deg: float, pitch := -0.05) -> void:
	main.player.global_position = p
	main.yaw = deg_to_rad(yaw_deg)
	main.pitch = pitch
	main.cam_k = 1.0


func rooms() -> void:
	var eggs := Plush.in_set("eggs")
	for i in 45:
		Save.data.owned[eggs[i].id] = 1
	for k in ["cat", "whale", "snowman", "reindeer", "fishbread", "octopus"]:
		Save.data.owned[k] = 2 if k != "reindeer" else 1
	Save.data.first["cat"] = "2026.11.30"
	Save.save()
	Save.changed.emit()
	main._start_walk()
	await _wait(0.5)
	main._enter_inspect("board")
	await _wait(1.2)
	await _shot("board")
	main._set_mode("walk")
	_look(Vector3(-1.75, 0, 1.2), 12.0)
	await _wait(0.8)
	await _shot("staff_door")
	main._use("staff")
	await _wait(1.2)
	_look(Vector3(-2.2, 0, -0.45), 0.0)
	await _wait(0.5)
	await _shot("staff_open")
	_look(Vector3(-1.4, 0, -1.4), 0.0, -0.1)
	await _wait(0.6)
	await _shot("corridor")
	_look(Vector3(-1.45, 0, -1.45), 42.0, -0.45)
	await _wait(0.4)
	await _shot("corridor_down")
	_look(Vector3(-1.2, 0, -1.3), -58.0, 0.0)
	await _wait(0.4)
	await _shot("corridor_up")
	main._use("up")
	await _wait(2.4)
	_check(main.area == "f2", "2층으로 올라감")
	await _shot("f2_arrive")
	main._enter_machine(4)
	await _wait(1.2)
	await _shot("f2_machine")
	main._leave_machine()
	main._enter_inspect("ltdshelf")
	await _wait(1.2)
	await _shot("ltdshelf")
	main._detail()
	await _wait(0.8)
	await _shot("detail_ltd")
	main.hud.viewer.close()
	main._set_mode("walk")
	main._enter_inspect("ltdboard")
	await _wait(1.1)
	await _shot("ltdboard")
	main._set_mode("walk")
	_look(Floors.O2 + Vector3(-0.6, 0, 1.0), 180.0, 0.05)
	await _wait(0.8)
	await _shot("f2_window")
	_look(Floors.O2 + Vector3(1.2, 0, 0.5), 160.0, -0.2)
	main._go("corridor_up")
	await _wait(1.6)
	_check(main.area == "corridor", "2층에서 통로로 내려옴")
	main._go("b1")
	await _wait(1.6)
	_check(main.area == "b1", "지하 창고로 내려감")
	await _shot("b1_arrive")
	_look(Floors.OB + Vector3(1.6, 0, 0.9), 70.0, -0.05)
	await _wait(0.5)
	await _shot("b1_room")
	_look(Floors.OB + Vector3(-1.6, 0, 0.0), 90.0, -0.02)
	main._use("dev")
	await _wait(1.3)
	await _shot("dev_door_open")
	var coins := int(Save.data.coins)
	_look(Floors.OB + Vector3(-3.7, 0, -0.6), 75.0, -0.1)
	await _wait(0.6)
	_check(bool(Save.data.dev) and int(Save.data.coins) == mini(Save.COIN_CAP, coins + Save.DEV_GIFT), "개발자 방 선물")
	await _shot("dev_room")
	_look(Floors.OB + Vector3(-4.6, 0, 0.3), 0.0, 0.05)
	await _wait(0.5)
	await _shot("dev_cork")
	_look(Floors.OB + Vector3(-4.9, 0, -0.4), 180.0, -0.1)
	await _wait(0.5)
	await _shot("dev_shelf")
	main._use("monitor")
	await _wait(0.3)
	await _shot("devnote")
	main._unpause()
	_look(Vector3(-1.5, 0, 1.6), 90.0, -0.1)
	await _wait(0.5)
	main._use("changer")
	await _wait(0.3)
	await _shot("changer")
	main._on_act("receipt")
	await _wait(0.6)
	await _shot("receipt")
	main.hud.paper.close()
	await _wait(0.2)
	var code: String = Save.export_code()
	var rec: Dictionary = Save.parse_code(code)
	_check(not rec.is_empty() and (rec.owned as Dictionary).size() == (Save.data.owned as Dictionary).size() and int(rec.coins) == int(Save.data.coins), "기록 코드 왕복 (%d글자)" % code.length())
	_check(Save.parse_code(code.substr(0, code.length() - 12) + "AAAA" + code.substr(code.length() - 8)).is_empty(), "망가진 코드 거부")
	var ex: Array = Save.exchange()
	_check(int(ex[0]) >= 5 and int(Save.data.owned.cat) == 1, "겹친 인형 바꾸기 (%d개 → %d코인)" % [ex[0], ex[1]])
	main._enter_inspect("shelf")
	await _wait(1.2)
	main._nav(1, 0)
	await _wait(0.2)
	await _shot("shelf_cursor")
	main._detail()
	await _wait(0.8)
	await _shot("detail_shelf")
	main.hud.viewer.close()
	main._set_mode("walk")
	main._enter_inspect("eggbook")
	await _wait(1.2)
	main._nav(0, 1)
	main._detail()
	await _wait(0.8)
	await _shot("detail_egg")
	main.hud.viewer.close()
	main._set_mode("walk")
	_look(Vector3(1.9, 0, 3.3), 180.0, 0.05)
	await _wait(0.8)
	await _shot("door_outside")
	_look(Vector3(-0.6, 0, 2.6), 60.0)
	for fr in [1, 2, 3]:
		Save.data.frame = fr
		await _wait(0.5)
		main._photo()
		await _wait(0.6)
	Save.data.frame = 0
	_check(main._photo_list(10).size() >= 3, "사진 테두리 3종 저장")
	Save.data.practice = true
	var c0 := int(Save.data.coins)
	main._enter_machine(0)
	await _wait(0.8)
	main._coin()
	await _wait(0.3)
	_check(int(Save.data.coins) == c0 and main.machine.state != Machine.S.IDLE, "연습 모드: 코인을 쓰지 않음")
	await _shot("practice")
	main.machine.drop()
	await _until(func() -> bool: return main.machine.state == Machine.S.IDLE, 20.0)
	Save.data.practice = false
	main._leave_machine()


## 1.4.0: capsule machine, keyrings, 도장 카드, 내 방, 꾸미기 가게, 선물 코드, 도감 보상과 엔딩.
func v14() -> void:
	Save.data.coins = 60
	var eggs := Plush.in_set("eggs")
	for i in 47:
		Save.data.owned[eggs[i].id] = 1
	for k in ["cat", "whale", "snowman", "fishbread", "strawberry", "duck", "octopus"]:
		Save.data.owned[k] = 2
	Save.save()
	Save.changed.emit()
	main._start_walk()
	await _wait(0.4)
	# capsule
	_look(Vector3(-3.45, 0, 0.6), 0.0, -0.25)
	main.yaw = deg_to_rad(180)
	await _wait(0.6)
	await _shot("capsule_machine")
	Save.new_miles()
	Save.new_gates()
	var before := int(Save.data.coins)
	main._use("capsule")
	await _wait(2.6)
	_check(int(Save.data.coins) == before - Save.CAPSULE_PRICE and Save.kinds("keys") >= 1, "캡슐 뽑기: 코인 %d개, 열쇠고리 생김" % Save.CAPSULE_PRICE)
	await _shot("capsule_result")
	main.hud.viewer.close()
	for t in Plush.in_set("keys"):
		if randf() < 0.6:
			Save.data.owned[t.id] = 1
	Save.changed.emit()
	main._enter_inspect("keys")
	await _wait(1.2)
	await _shot("keys_board")
	main._set_mode("walk")
	# 도장 카드
	for g in Save.card().goals:
		if randf() < 0.5:
			Save.card().prog[g] = int(Save.GOALS[g][1])
	Save.save()
	main._show_card()
	await _wait(0.5)
	await _shot("stamp_card")
	main.hud.paper.close()
	await _wait(0.2)
	var c0 := int(Save.data.coins)
	var no0 := int(Save.card().no)
	for g in Save.card().goals.duplicate():
		var gd: Array = Save.GOALS[g]
		if gd[0] == "streak":
			Save.card_event("streak", 1, int(gd[1]))
		elif gd[0] == "machines":
			for mn in [1, 2, 3, 4]:
				Save.card_event("machines", 1, mn)
		else:
			Save.card_event(gd[0], int(gd[1]))
	_check(int(Save.card().no) == no0 + 1 and int(Save.data.coins) == mini(Save.COIN_CAP, c0 + Save.CARD_GIFT), "도장 카드 다 채우면 코인과 새 카드")
	# 꾸미기 가게
	_check(Save.use_item("claw_gold") == "" and Save.data.style.claw == "claw_gold", "꾸미기 가게: 금색 집게 사기")
	Save.use_item("wall_mint")
	Save.use_item("rug_check")
	Save.use_item("lamp_star")
	Save.data.coins = 40
	main._pause("shop")
	await _wait(0.3)
	await _shot("shop")
	main._unpause()
	main._enter_machine(0)
	await _wait(1.0)
	await _shot("gold_claw")
	main._leave_machine()
	# 내 방
	Save.data.owned["staff"] = 0
	main.floors.open_door("staff")
	_look(Vector3(-0.6, 0, -1.55), -90.0, 0.0)
	await _wait(0.4)
	main._use("room_door")
	await _wait(1.0)
	await _shot("room_door_open")
	_look(Vector3(0.6, 0, -1.6), -120.0, -0.1)
	await _wait(0.6)
	main._enter_inspect("room")
	await _wait(1.2)
	main.cursor = 12
	main._detail()
	await _wait(0.6)
	await _shot("room_pick")
	main._pick_action("place")
	for i in [0, 5, 13, 16]:
		main.cursor = i
		main._pick_open("room", ["cat", "octopus", "whale", "snowman"][[0, 5, 13, 16].find(i)])
		main._pick_action("place")
	await _wait(0.4)
	_check((Save.data.room as Dictionary).size() >= 4, "내 방에 인형 놓기 (%d자리)" % (Save.data.room as Dictionary).size())
	main._place_mark()
	await _wait(0.3)
	await _shot("room")
	main._set_mode("walk")
	# 선물 코드
	var n0 := int(Save.data.owned.cat)
	var code: String = Save.gift_code("cat")
	_check(code != "" and int(Save.data.owned.cat) == n0 - 1, "선물 코드 만들기 (%d글자)" % code.length())
	var g: Dictionary = Save.parse_gift(code)
	_check(g.get("id", "") == "cat", "선물 코드 읽기")
	Save.take_gift(g)
	_check(Save.parse_gift(code).has("used") and int(Save.data.owned.cat) == n0, "같은 선물 두 번 못 받기")
	_check(Save.parse_gift(code.substr(0, code.length() - 3) + "abc").is_empty(), "망가진 선물 코드 거부")
	# 2층 진열장
	for t in Plush.in_set("spring") + Plush.in_set("summer"):
		if randf() < 0.5:
			Save.data.owned[t.id] = 1
	Save.changed.emit()
	main.player.global_position = Floors.O2 + Vector3(1.3, 0, 0.2)
	main._enter_inspect("ltdshelf")
	await _wait(1.2)
	await _shot("ltdshelf4")
	main._set_mode("walk")
	# 도감 보상과 엔딩
	for t in Plush.TYPES:
		Save.data.owned[t.id] = maxi(1, int(Save.data.owned.get(t.id, 0)))
	var last: Dictionary = Plush.by_id("k_claw")
	Save.data.owned.erase(last.id)
	Save.data.coins = 0
	Save.save()
	main.player.global_position = Vector3(0.35, 0, 3.0)
	main.yaw = 0.0
	var done := Save.add_item(last.id)
	main._after_gain(done, 0.2)
	await _wait(1.0)
	_check(bool(Save.data.complete) and (Save.data.mile as Array).size() == Save.MILES.size(), "도감 완성과 단계 보상 (코인 %d개)" % int(Save.data.coins))
	await _wait(4.5)
	await _shot("ending")
	main.hud._close_ending()
	await _wait(1.2)
	main._enter_inspect("shelf")
	await _wait(1.2)
	await _shot("trophy")
	main._set_mode("walk")


## 1.6.0: street front, shop details, settings, coin changer, framing, floor coins.
func v16() -> void:
	main.mode = "intro"
	main.cam.attributes = null
	main.hud.film(true, 0.01)
	main._cam_set(Vector3(2.5, 1.62, 8.3), Vector3(1.6, 1.9, 4.5), 56.0)
	await _wait(0.8)
	await _shot("street")
	main.hud.film(false, 0.01)
	main._end_intro(true)
	main._start_walk()
	_look(Vector3(0.6, 0, 2.6), 160.0, 0.12)
	await _wait(0.8)
	await _shot("front_wall")
	_look(Vector3(0.9, 0, 3.0), -70.0, 0.05)
	await _wait(0.6)
	await _shot("right_wall")
	_look(Vector3(-1.2, 0, 1.6), 140.0, -0.1)
	await _wait(0.6)
	await _shot("left_corner")
	main._pause("settings")
	await _wait(0.3)
	await _shot("settings")
	main._on_act("bgm+")
	main._on_act("bgm+")
	main._on_act("bgm+")
	main._on_act("bgm+")
	main._on_act("bgm+")
	main.set_volume("bgm", 98)
	main._on_act("bgm+")
	_check(int(Save.data.bgm) == 100, "배경음은 100에서 멈춤 (0으로 돌아가지 않음)")
	main._on_act("settings_reset")
	_check(int(Save.data.bgm) == 85, "처음 설정으로 되돌리기")
	main.hud.show_menu("changer")
	await _wait(0.3)
	await _shot("changer")
	var c0 := int(Save.data.coins)
	main._on_act("hourly")
	_check(int(Save.data.coins) == mini(Save.COIN_CAP, c0 + Save.HOURLY) and Save.hour_left() > 3500.0, "시간 선물 코인 %d개" % Save.HOURLY)
	main._unpause()
	main._enter_inspect("shelf")
	await _wait(1.2)
	await _shot("shelf")
	main._set_mode("walk")
	main._enter_inspect("eggbook")
	await _wait(1.2)
	await _shot("eggbook")
	main._set_mode("walk")
	var fc: Array = main.floors.floor_coins[0]
	var c1 := int(Save.data.coins)
	main.player.global_position = (fc[0] as Node3D).global_position
	await _wait(0.3)
	_check(int(Save.data.coins) > c1, "바닥 코인 줍기 (+%d)" % (int(Save.data.coins) - c1))
	var seen := {}
	var d0 := Save.today()
	var a0: Array = Plush.egg_ltd_at(d0)[0]
	var a1: Array = Plush.egg_ltd_at(d0 + 7)[0]
	for w in 13:
		for id in Plush.egg_ltd_at(d0 + w * 7)[0]:
			seen[id] = true
	var adm := 0
	for t in Plush.in_set("eggs"):
		if bool(t.admin):
			adm += 1
	_check(a0.size() == 8 and a0 != a1 and seen.size() == adm, "한정판 에그: 주마다 8종, 13주에 %d/%d종 모두" % [seen.size(), adm])
	var pool := Plush.drop_pool("eggs")
	_check(pool.size() == Plush.in_set("eggs").size() - adm + 8, "에그 뽑기에는 이번 주 한정판만 (%d종)" % pool.size())
	# weather: Seoul daytime snow, then evening rain
	main.floors.phase = "day"
	main.floors.weather = "snow"
	main.floors.apply_weather()
	_check((main.floors.fx_snow[0] as GPUParticles3D).emitting and not (main.floors.fx_rain[0] as GPUParticles3D).emitting, "낮 눈: 눈 입자만 켜짐")
	main.mode = "intro"
	main._cam_set(Vector3(2.5, 1.62, 8.3), Vector3(1.6, 1.9, 4.5), 56.0)
	await _wait(0.8)
	await _shot("street_day_snow")
	main.floors.phase = "dusk"
	main.floors.weather = "rain"
	main.floors.apply_weather()
	_check((main.floors.fx_rain[0] as GPUParticles3D).emitting and (main.floors.puddles[0] as Node3D).visible, "저녁 비: 비 입자와 물웅덩이")
	await _wait(0.8)
	await _shot("street_dusk_rain")
	main.mode = "walk"
	_check(Wx.of_code(73) == "snow" and Wx.of_code(61) == "rain" and Wx.of_code(3) == "cloudy" and Wx.of_code(0) == "clear", "날씨 코드 변환")
	# login
	_check(Save.login("not-an-email") != "", "잘못된 이메일은 거절")
	_check(Save.login("Tester@Example.com") == "" and str(Save.data.account) == "tester@example.com" and not Save.is_admin(), "일반 로그인 (관리자 아님)")
	_check(Save.gift_code_admin("bear") == "", "일반 계정은 관리자 선물 코드 불가")
	Save.logout()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--login="):
			Save.login(a.get_slice("=", 1))
			var owned := 0
			for t in Plush.TYPES:
				if int(Save.data.owned.get(t.id, 0)) > 0:
					owned += 1
			_check(Save.is_admin() and owned == Plush.TYPES.size(), "관리자 로그인: 도감 %d/%d" % [owned, Plush.TYPES.size()])
			var have := int(Save.data.owned.get("bear", 0))
			var g1 := Save.gift_code_admin("bear")
			var g2 := Save.gift_code_admin("bear")
			_check(g1 != "" and g2 != "" and g1 != g2 and int(Save.data.owned.get("bear", 0)) == have, "관리자 선물 코드 무제한 (도감에서 빠지지 않음)")
			var pg := Save.parse_gift(g1)
			_check(str(pg.get("id", "")) == "bear", "관리자 선물 코드를 받을 수 있음")
			main.hud.show_login("menu")
			await _wait(0.4)
			await _shot("login_admin")
			main.hud.hide_login()
			Save.logout()
	main.hud.show_login("title")
	await _wait(0.4)
	await _shot("login")
	main.hud.hide_login()
	# the game's side of Google sign-in: a wrong state is refused, a fake token is not trusted
	var gl: GoogleLogin = main.google
	gl.no_browser = true
	_check(gl.start() and gl.port > 0, "구글 로그인 대기 (포트 %d)" % gl.port)
	var res := [false, "", ""]
	gl.finished.connect(func(ok: bool, em: String, er: String) -> void:
		res[0] = ok
		res[1] = em
		res[2] = er
		res.append(true), CONNECT_ONE_SHOT)
	var bad := HTTPRequest.new()
	add_child(bad)
	bad.request("http://127.0.0.1:%d/cb?s=wrong&t=x" % gl.port)
	var r1: Array = await bad.request_completed
	_check(int(r1[1]) == 403 and gl.busy, "구글 로그인: 다른 요청은 거절")
	var fake := HTTPRequest.new()
	add_child(fake)
	fake.request("http://127.0.0.1:%d/cb?s=%s&t=%s" % [gl.port, gl.state(), "x".repeat(200)])
	var r2: Array = await fake.request_completed
	_check(int(r2[1]) == 200 and not gl.busy, "구글 로그인: 게임으로 돌아옴")
	for i in 60:
		if res.size() > 3:
			break
		await _wait(0.25)
	_check(res.size() > 3 and not bool(res[0]) and str(Save.data.account) == "", "구글 로그인: 가짜 토큰은 믿지 않음 (%s)" % str(res[2]))
	main.hud.show_login("title", str(res[2]))
	await _wait(0.3)
	await _shot("login_error")
	main.hud.hide_login()


## Turned blockers: their world boxes are bigger than they are, so check the turned boxes themselves (separating axes).
func _obb_hit(p: Array, q: Array) -> bool:
	var ta: Transform3D = p[2]
	var tb: Transform3D = q[2]
	var ca: Array = _corners(ta, p[3])
	var cb: Array = _corners(tb, q[3])
	var axes: Array = [ta.basis.x, ta.basis.y, ta.basis.z, tb.basis.x, tb.basis.y, tb.basis.z]
	for u in [ta.basis.x, ta.basis.y, ta.basis.z]:
		for w in [tb.basis.x, tb.basis.y, tb.basis.z]:
			var cr: Vector3 = (u as Vector3).cross(w)
			if cr.length_squared() > 0.000001:
				axes.append(cr)
	for ax in axes:
		var n: Vector3 = (ax as Vector3).normalized()
		var a0 := INF
		var a1 := -INF
		var b0 := INF
		var b1 := -INF
		for k in 8:
			var da: float = n.dot(ca[k])
			var db: float = n.dot(cb[k])
			a0 = minf(a0, da)
			a1 = maxf(a1, da)
			b0 = minf(b0, db)
			b1 = maxf(b1, db)
		if a1 <= b0 + 0.005 or b1 <= a0 + 0.005:
			return false
	return true


func _corners(t: Transform3D, sz: Vector3) -> Array:
	var out: Array = []
	for k in 8:
		out.append(t * (Vector3((k & 1) - 0.5, ((k >> 1) & 1) - 0.5, ((k >> 2) & 1) - 0.5) * sz))
	return out


## 1.18: 한글을 게임이 직접 조합하는 입력 칸 (무전기 · 방송 · 내선 전화 · 말하기): 여러 글자를 이어 쓴다.
func hanedit() -> void:
	var ed := HanEdit.new(false)
	main.hud.add_child(ed)
	HanEdit.hangul = true
	for e in [["dkssudgktpdy", "안녕하세요"], ["rhfahr Qhqrlqkd", "골목 뽑기방"], ["tkdghkdtlf anwjs dhktjdy", "상황실 무전 와서요"],
			["Rhcl ajrrhRkd", "꼬치 먹고깡"], ["dkfmaekdns gksrmf answkddp", "아름다운 한글 문장에"], ["xptmxm 123!", "테스트 123!"]]:
		ed.text = ""
		for ch in str(e[0]):
			var k := InputEventKey.new()
			k.pressed = true
			var up := ch.to_upper()
			if up >= "A" and up <= "Z":
				k.physical_keycode = OS.find_keycode_from_string(up)
				k.keycode = k.physical_keycode
				k.shift_pressed = ch != ch.to_lower()
				k.unicode = ch.unicode_at(0)
			else:
				k.physical_keycode = KEY_SPACE if ch == " " else OS.find_keycode_from_string(ch)
				k.unicode = ch.unicode_at(0)
			ed.key(k)
		_check(ed.text == str(e[1]), "한글 이어 쓰기: %s → %s (%s)" % [e[0], ed.text, e[1]])
	# 한/영 바꾸기, 지우기
	ed.text = ""
	ed.toggle()
	for ch in "hi":
		var k2 := InputEventKey.new()
		k2.pressed = true
		k2.physical_keycode = OS.find_keycode_from_string(ch.to_upper())
		k2.unicode = ch.unicode_at(0)
		ed.key(k2)
	_check(ed.text == "hi", "영어로 바꾸면 영어 (%s)" % ed.text)
	ed.toggle()
	ed.queue_free()


## Furniture that collides with furniture (or pokes through a wall), from the blockers, and the shop's walls.
func layout() -> void:
	main._start_walk()
	var boxes: Array = []
	for sb in main.find_children("*", "StaticBody3D", true, false):
		var b := sb as StaticBody3D
		if b.collision_layer != 8:
			continue
		for cs in b.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				var sz: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
				if sz.x >= 2.5 or sz.z >= 2.5 or sz.y >= 1.9:  # 벽 · 기둥 이음새는 겹쳐도 된다
					continue
				boxes.append([(cs as CollisionShape3D).global_transform * AABB(-sz / 2.0, sz), b.global_position, (cs as CollisionShape3D).global_transform, sz])
	var bad := 0
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var a: AABB = boxes[i][0]
			var c: AABB = boxes[j][0]
			if a.intersects(c) and _obb_hit(boxes[i], boxes[j]):
				var v := a.intersection(c).get_volume()
				if v > 0.002:
					bad += 1
					print("OVERLAP %s %s  %.3f" % [str(boxes[i][1]), str(boxes[j][1]), v])
	_check(bad == 0, "가구끼리 겹치지 않음 (%d곳)" % bad)
	for sh in [["back", Vector3(0.2, 0, 3.6), 0.0, -0.08], ["left", Vector3(-1.0, 0, 1.7), 90.0, -0.06], ["right", Vector3(1.6, 0, 1.6), -90.0, -0.06],
			["front", Vector3(0.0, 0, 0.9), 180.0, 0.02], ["clock", Vector3(-1.85, 0, 3.4), 180.0, 0.5]]:
		_look(sh[1], sh[2], sh[3])
		await _wait(0.6)
		await _shot("layout_" + str(sh[0]))
	main._pause("main")
	await _wait(0.3)
	await _shot("menu")
	main._unpause()


func devroom() -> void:
	main._end_intro(true)
	main._start_walk()
	# the developer's room, laid out like the photo (seen from the doorway first)
	for sh in [["dev_photo", Vector3(-3.3, 0, 0.0), 90.0, -0.22], ["dev_desk", Vector3(-4.0, 0, 0.1), 175.0, -0.3],
			["dev_window", Vector3(-4.3, 0, 0.3), 40.0, -0.2], ["dev_closet", Vector3(-5.0, 0, 0.25), 95.0, -0.1], ["dev_corner", Vector3(-4.6, 0, 0.3), -27.0, -0.25]]:
		_look(Floors.OB + (sh[1] as Vector3), sh[2], sh[3])
		await _wait(0.6)
		await _shot(sh[0])
	# what you can use there still works where the furniture moved to
	_look(Floors.OB + Vector3(-4.0, 0, 0.75), 208.0, -0.53)
	await _wait(0.2)
	_check(main.focus == "monitor", "모니터 보기 (%s)" % main.focus)
	_look(Floors.OB + Vector3(-4.3, 0, 0.55), 163.0, -0.88)
	await _wait(0.2)
	_check(main.focus == "note", "쪽지 읽기 (%s)" % main.focus)


## 1.6.2 shots: notice board, changer, open ceiling, prize chute, play views, 지하 창고, 2층, 내 방, menu pages.
func _free(at: Vector3, look: Vector3, sname: String) -> void:
	main.player.global_position = Vector3(at.x, 0, at.z)
	var c := Camera3D.new()
	c.fov = 64.0
	main.add_child(c)
	c.global_transform = Transform3D(Basis.looking_at(look - at, Vector3.UP), at)
	c.make_current()
	await _wait(0.6)
	await _shot(sname)
	c.queue_free()
	main.cam.make_current()


func v162() -> void:
	main._start_walk()
	await _wait(0.5)
	main._enter_inspect("poster")
	await _wait(1.2)
	await _shot("notice")
	main._set_mode("walk")
	main._enter_inspect("ac")
	await _wait(1.0)
	await _shot("ac_off")
	main.floors.ac_press("power")
	main.floors.ac_press("down")
	await _wait(0.6)
	await _shot("ac_on")
	main._set_mode("walk")
	await _free(Vector3(1.24, 1.38, 4.12), Vector3(1.28, 1.36, 4.45), "switch")
	main._switch(0)
	_look(Vector3(0.2, 0, 3.6), 0.0, -0.08)
	await _wait(0.6)
	await _shot("lights_off")
	main._switch(0)
	_look(Vector3(3.75, 0, 1.6), -90.0, -0.42)
	await _wait(0.6)
	await _shot("changer_model")
	_look(Vector3(0.5, 0, 2.6), 0.0, 0.8)
	await _wait(0.6)
	await _shot("ceiling_back")
	_look(Vector3(1.5, 0, 0.8), 180.0, 0.7)
	await _wait(0.6)
	await _shot("ceiling_front")
	var m1: Node3D = main.machines[0]
	await _free(m1.global_transform * Vector3(-0.85, 1.05, 1.0), m1.global_transform * Vector3(-0.3, 0.7, 0.3), "chute_out")
	await _free(m1.global_transform * Vector3(-0.2, 1.75, 0.95), m1.global_transform * Vector3(-0.32, 0.95, 0.25), "chute_in")
	main._enter_machine(0)
	for v in ["top", "left", "right"]:
		main._set_view(v)
		await _wait(1.0)
		await _shot("view_" + v)
	main._set_view("front")
	main._set_mode("walk")
	var o := Floors.OB
	await _free(o + Vector3(-1.4, 1.6, -0.6), o + Vector3(1.0, 0.8, 1.8), "b1_items")
	await _free(o + Vector3(2.6, 1.5, 1.0), o + Vector3(2.6, 2.6, -1.6), "b1_stairs")
	await _free(o + Vector3(1.6, 1.5, 0.75), o + Vector3(3.0, 1.2, 0.75), "b1_eps")
	var o2 := Floors.O2
	await _free(o2 + Vector3(2.3, 1.7, 2.1), o2 + Vector3(-1.5, 0.4, -1.5), "f2_wide")
	await _free(o2 + Vector3(-2.0, 1.7, -1.9), o2 + Vector3(1.5, 0.4, 1.8), "f2_wide2")
	await _free(Vector3(2.7, 1.7, -1.4), Vector3(0.6, 1.0, -3.6), "room_a")
	await _free(Vector3(0.6, 1.5, -3.5), Vector3(2.6, 0.9, -2.3), "room_b")
	await _free(Vector3(2.2, 1.5, -2.6), Vector3(0.1, 1.1, -1.57), "room_door_in")
	await _free(Vector3(-0.7, 1.5, -1.57), Vector3(0.1, 1.1, -1.57), "room_door_out")
	await _free(Vector3(1.9, 1.6, 3.3), Vector3(1.9, 1.4, 8.0), "street")
	await _free(Vector3(1.9, 1.6, 5.3), Vector3(-3.0, 1.4, 5.8), "street_l")
	await _free(Vector3(1.9, 1.6, 5.3), Vector3(7.0, 1.4, 5.8), "street_r")
	main.player.global_position = Vector3(0.2, 0, 2.6)
	main._pause("main")
	await _wait(0.3)
	await _shot("menu_main")
	main.hud.show_menu("settings")
	await _wait(0.3)
	await _shot("menu_settings")
	main.hud.show_menu("records")
	await _wait(0.3)
	await _shot("menu_records")
	main._unpause()


## Visual size against collision size for every plush type (eggs summarised).
func shapes_report() -> void:
	var ks: Array = []
	for set_id in Plush.SETS.keys():
		var lst: Array = Plush.in_set(set_id)
		for t in lst:
			var ab := Plush.mesh(t).get_aabb()
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for e in Plush.shapes(t):
				var r: float = e[0]
				var c: Vector3 = e[1]
				lo = lo.min(c - Vector3.ONE * r)
				hi = hi.max(c + Vector3.ONE * r)
			var ext := hi - lo
			var k := minf(ab.size.x / ext.x, minf(ab.size.y / ext.y, ab.size.z / ext.z))
			ks.append(k)
			if set_id != "eggs" or t == lst[0]:
				print("SHAPE %s %s vis=%s col=%s k=%.2f" % [set_id, t.id, str(ab.size.snapped(Vector3.ONE * 0.001)), str(ext.snapped(Vector3.ONE * 0.001)), k])
	ks.sort()
	print("SHAPE k min %.2f median %.2f max %.2f (n=%d)" % [ks[0], ks[ks.size() / 2], ks[-1], ks.size()])


## Boxes whose faces lie in the same plane, facing the same way, with different materials: they flicker.
func zfight() -> void:
	main._start_walk()
	await _wait(0.5)
	var items: Array = []
	for n in main.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.has_meta("box"):
			continue
		var b := mi.global_basis
		var aligned := true
		for ax in 3:
			var v: Vector3 = b[ax].normalized().abs()
			if maxf(v.x, maxf(v.y, v.z)) < 0.999:
				aligned = false
		if aligned:
			items.append([mi.global_transform * mi.get_aabb(), mi])
	items.sort_custom(func(p, q): return (p[0] as AABB).position.x < (q[0] as AABB).position.x)
	var hits := 0
	for i in items.size():
		var a: AABB = items[i][0]
		var ma: Material = (items[i][1] as MeshInstance3D).get_active_material(0)
		var j := i + 1
		while j < items.size() and (items[j][0] as AABB).position.x <= a.end.x + 0.001:
			var c: AABB = items[j][0]
			var mc: Material = (items[j][1] as MeshInstance3D).get_active_material(0)
			j += 1
			if ma == mc:
				continue
			for ax in 3:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				var ou := minf(a.end[u], c.end[u]) - maxf(a.position[u], c.position[u])
				var ow := minf(a.end[w], c.end[w]) - maxf(a.position[w], c.position[w])
				if ou <= 0.01 or ow <= 0.01:
					continue
				for sd in 2:
					var fa: float = a.end[ax] if sd == 1 else a.position[ax]
					var fc: float = c.end[ax] if sd == 1 else c.position[ax]
					if absf(fa - fc) < 0.0008:
						hits += 1
						var col := func(m: Material) -> String: return (m as BaseMaterial3D).albedo_color.to_html(false) if m is BaseMaterial3D else "?"
						print("ZFIGHT ax%d%s plane=%.3f  A %s %s #%s  B %s %s #%s" % [ax, "+" if sd == 1 else "-", fa, str(a.get_center().snapped(Vector3.ONE * 0.001)), str(a.size.snapped(Vector3.ONE * 0.001)), col.call(ma), str(c.get_center().snapped(Vector3.ONE * 0.001)), str(c.size.snapped(Vector3.ONE * 0.001)), col.call(mc)])
	print("ZFIGHT total %d (boxes %d)" % [hits, items.size()])


func v163() -> void:
	main._start_walk()
	await _wait(0.5)
	Save.data.coins = 30
	var code := Save.coin_gift_code(10)
	_check(code != "" and int(Save.data.coins) == 20, "coin gift code takes coins " + code)
	var g := Save.parse_coin_gift(code.to_lower())
	_check(int(g.get("coins", 0)) == 10, "coin gift code reads (typed lower case)")
	_check(Save.take_coin_gift(g) and int(Save.data.coins) == 30, "coin gift received")
	_check(Save.parse_coin_gift(code).has("used"), "coin gift only once")
	_check(Save.parse_coin_gift("CN-10-ABCDEF-000000").is_empty(), "bad coin code refused")
	_check(not Save.owner_code("wrong-code"), "wrong owner code refused")
	var oc := OS.get_environment("GOLMOK_OWNER_CODE")
	if oc != "":
		_check(Save.owner_code(" " + oc.to_lower() + " "), "owner code accepted")
		# 1.24.2: 운영진 인형과 음식까지
		var rest := true
		for t in Plush.STAFF:
			if Dex.have(t) <= 0:
				rest = false
		for t in Food.ITEMS:
			if Food.count(str(t.id)) <= 0:
				rest = false
		_check(rest, "owner code fills 운영진 and 음식 too")
	else:
		Save.data.free = true
		for st in Plush.SETS:
			for t in Plush.in_set(st):
				Save.data.owned[t.id] = 1
	var all_in := true
	for st in Plush.SETS:
		for t in Plush.in_set(st):
			if int(Save.data.owned.get(t.id, 0)) <= 0:
				all_in = false
	_check(all_in and bool(Save.data.free), "owner code fills the 도감")
	_check(Save.spend() and int(Save.data.coins) == Save.COIN_CAP, "free coins never run out")
	_check(Save.coin_gift_code(50) != "" and int(Save.data.coins) == Save.COIN_CAP, "free coin gift costs nothing")
	await _free(Vector3(-1.37, 1.45, -3.1), Vector3(-1.37, 1.45, -3.8), "staff_notice")
	await _free(Vector3(-1.1, 1.6, -2.3), Vector3(-1.5, 0.25, -3.6), "mop")
	await _free(Vector3(-3.5, 1.1, 3.5), Vector3(-4.42, 0.5, 4.1), "extinguisher")
	await _free(Vector3(-1.0, 1.5, 2.7), Vector3(-2.0, 2.5, 3.75), "diffuser")
	await _free(Vector3(3.9, 0.85, 1.6), Vector3(4.6, 0.72, 1.6), "changer_labels")
	await _free(Vector3(-3.3, 1.45, 1.8), Vector3(-4.52, 1.45, 1.8), "eggbook")
	var m1: Node3D = main.machines[0]
	await _free(m1.global_transform * Vector3(-0.6, 0.8, 1.0), m1.global_transform * Vector3(-0.3, 0.6, 0.4), "machine_front")
	var o := Floors.O2
	await _free(o + Vector3(-1.0, 1.6, 0.6), o + Vector3(-2.5, 1.4, 0.6), "ltd_shelf")
	var b := Floors.OB
	await _free(b + Vector3(-5.2, 0.9, 0.9), b + Vector3(-5.38, 0.25, 1.66), "backpack")
	main.floors.open_door("room")
	await _free(Vector3(1.4, 1.6, -2.3), Vector3(3.05, 1.6, -2.95), "window")
	await _free(Vector3(1.0, 1.7, -1.6), Vector3(2.5, 0.4, -3.1), "bed")
	await _free(Vector3(1.0, 1.4, -2.2), Vector3(0.05, 1.1, -1.5), "door_jamb")
	var pd: String = main._photo_dir()
	DirAccess.make_dir_recursive_absolute(pd)
	get_viewport().get_texture().get_image().save_png(pd.path_join("t1.png"))
	main._frame_next()
	await _free(Vector3(1.9, 1.5, -2.4), Vector3(1.9, 1.5, -1.2), "frame_photo")
	await _free(Vector3(1.2, 0.8, -3.0), Vector3(1.4, 0.3, -4.0), "outlet")
	main._set_mode("walk")
	main._enter_inspect("ac")
	main.floors.ac_press("power")
	main.floors.ac_press("timer")
	main.floors.ac_press("fan")
	main.floors.ac_press("fan")
	await _wait(1.0)
	await _shot("ac163")
	main._set_mode("walk")
	await _free(Vector3(0.9, 1.4, 0.6), Vector3(0.9, 2.6, 1.9), "ac_air")
	for p in ["main", "gift", "coin_gift", "giftbox", "changer"]:
		main.hud.show_menu(p, "walk")
		await _wait(0.3)
		await _shot("menu_" + p)
	main.hud.hide_menu()


## Pictures for the download page (docs/*.jpg, 1280 x 673).
func _site(sname: String, hud_on := false) -> void:
	main.hud.root.visible = hud_on
	await _wait(0.15)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var w := img.get_width()
	var h := img.get_height()
	var ch := mini(h, int(round(w * 673.0 / 1280.0)))
	img = img.get_region(Rect2i(0, (h - ch) / 2, w, ch))
	if w != 1280 or ch != 673:
		img.resize(1280, 673, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(dir.path_join(sname + ".jpg"), 0.86)
	main.hud.root.visible = true
	print("site ", sname)


func _site_cam(at: Vector3, look: Vector3, sname: String, fov := 64.0) -> void:
	main.player.global_position = Vector3(at.x, 0, at.z)
	var c := Camera3D.new()
	c.fov = fov
	main.add_child(c)
	c.global_transform = Transform3D(Basis.looking_at(look - at, Vector3.UP), at)
	c.make_current()
	await _wait(0.7)
	await _site(sname)
	c.queue_free()
	main.cam.make_current()


func site() -> void:
	await _wait(1.5)
	await _site("title", true)
	rng.seed = 7
	for st in Plush.SETS:
		for t in Plush.in_set(st):
			if rng.randf() < (0.45 if st == "eggs" else 0.75):
				Save.data.owned[t.id] = 1 + (1 if rng.randf() < 0.3 else 0)
				Save.data.first[t.id] = "2026.12.0%d" % rng.randi_range(1, 7)
	Save.data.owned["egg"] = 2
	Save.data.coins = 40
	Save.data.room = {"0": "cat", "1": "octopus", "3": "egg", "5": "snowman", "12": "whale", "15": "turtle"}
	Save.save()
	Save.changed.emit()
	main._start_walk()
	main.floors.weather = "snow"
	main.floors.phase = "night"
	main.floors.apply_weather()
	await _wait(1.0)
	_look(Vector3(0.4, 0, 3.4), 180.0, -0.12)
	await _wait(0.8)
	await _site("walk")
	# machine 1: the claw lifting a plush
	var mc: Machine = main.machines[0]
	main._enter_machine(0)
	await _wait(1.0)
	main._coin()
	await _wait(0.6)
	var t0 := mc.pick_target()
	mc.car = Vector2(t0.x, t0.z)
	await _wait(0.8)
	mc.drop()
	await _until(func() -> bool: return mc.state == Machine.S.RETURN, 10.0)
	await _wait(0.5)
	await _site("play", true)
	await _until(func() -> bool: return mc.state == Machine.S.IDLE, 15.0)
	main._take()
	await _wait(0.6)
	main._leave_machine()
	for i in [1, 2, 3]:
		main._enter_machine(i)
		await _wait(1.2)
		await _site(["", "egg", "eggs", "sea"][i])
		main._leave_machine()
		await _wait(0.3)
	main.shelf.refresh()
	main._enter_inspect("shelf")
	await _wait(1.2)
	await _site("shelf")
	main._detail()
	await _wait(1.0)
	await _site("detail", true)
	main.hud.viewer.close()
	await _wait(0.3)
	main._set_mode("walk")
	main.eggbook.refresh()
	main._enter_inspect("eggbook")
	await _wait(1.2)
	await _site("eggbook")
	main._set_mode("walk")
	main._enter_inspect("board")
	await _wait(1.2)
	await _site("board")
	main._set_mode("walk")
	main._enter_inspect("ac")
	if not main.floors.ac_on:
		main.floors.ac_press("power")
	main.floors.ac_press("down")
	main.floors.ac_press("swing")
	main.floors.ac_press("timer")
	await _wait(1.2)
	await _site("ac")
	main._set_mode("walk")
	await _site_cam(Vector3(1.9, 1.6, 2.9), Vector3(1.9, 1.3, 8.0), "outside")
	main._use("capsule")
	await _wait(2.6)
	await _site("capsule", true)
	main.hud.viewer.close()
	for g in Save.card().goals:
		if rng.randf() < 0.5:
			Save.card().prog[g] = int(Save.GOALS[g][1])
	main._show_card()
	await _wait(0.6)
	await _site("card", true)
	main.hud.paper.close()
	main._set_mode("walk")
	main._use("staff")
	await _wait(1.2)
	_look(Vector3(-1.4, 0, -1.4), 0.0, -0.1)
	await _wait(0.8)
	await _site("staff")
	var o2 := Floors.O2
	await _site_cam(o2 + Vector3(2.3, 1.7, 2.1), o2 + Vector3(-1.5, 0.4, -1.5), "f2")
	main.floors.open_door("room")
	main.floors._refresh_room()
	var pd: String = main._photo_dir()
	DirAccess.make_dir_recursive_absolute(pd)
	var pic := Image.load_from_file(dir.path_join("eggs.jpg"))
	if pic:
		pic.save_png(pd.path_join("walk.png"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://frame_test.cfg"))
	main._frame_next()
	await _site_cam(Vector3(0.75, 1.65, -3.75), Vector3(2.6, 1.0, -1.7), "room")
	await _site_cam(Vector3(2.7, 1.7, -1.45), Vector3(0.9, 1.0, -3.7), "room2")
	main._set_mode("walk")
	for p in ["gift", "giftbox"]:
		main.hud.show_menu(p, "walk")
		await _wait(0.4)
		await _site(p, true)
	main.hud.hide_menu()


## Close looks at the prize chute of machine 1.
func chute() -> void:
	main._start_walk()
	await _wait(1.0)
	var m: Node3D = main.machines[0]
	var T := m.global_transform
	await _free(T * Vector3(-0.31, 0.72, 1.05), T * Vector3(-0.31, 0.52, 0.45), "chute_door")
	await _free(T * Vector3(-0.85, 1.45, 1.05), T * Vector3(-0.31, 0.98, 0.32), "chute_above_l")
	await _free(T * Vector3(0.25, 1.35, 0.95), T * Vector3(-0.32, 0.95, 0.3), "chute_above_r")
	await _free(T * Vector3(-0.31, 1.55, 0.36), T * Vector3(-0.31, 0.6, 0.30), "chute_down")
	await _free(T * Vector3(-0.75, 0.6, 0.9), T * Vector3(-0.31, 0.6, 0.42), "chute_side")


## 1.7: 2층 놀이방, 쉼터, 사물함 방 — the new things work, and pictures of each new place.
## 1.18.0: straight down from under the ceiling, no perspective (a floor plan you can see)
func _top_shot(c: Vector3, span: float, sname: String) -> void:
	main.player.global_position = c + Vector3(0, 0, 0.0)
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = get_viewport().world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.add_child(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = span
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.75
	cam.far = 6.0
	cam.cull_mask = 0xFFFFF & ~ControlRoom.LAYER_STILL
	sv.add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), c + Vector3(0, 3.15, 0))
	cam.current = true
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	n += 1
	sv.get_texture().get_image().save_png(dir.path_join("%02d_%s.png" % [n, sname]))
	print("shot ", sname)
	sv.queue_free()


func _cam_shot(at: Vector3, look: Vector3, sname: String, fov := 64.0, mask := 0, away := 0.0) -> void:
	# away: the player stands that far behind the camera (so their head is not in a low shot)
	var back := Vector3(at.x - look.x, 0, at.z - look.z).normalized() * away
	main.player.global_position = Vector3(at.x, 0, at.z) + back
	var c := Camera3D.new()
	c.fov = fov
	c.cull_mask = mask if mask != 0 else 0xFFFFF & ~ControlRoom.LAYER_STILL
	c.near = 0.03
	# 1.14.3: when the window is minimised or tiny (screen off), shoot through a 1280×720 viewport of the same world
	if get_viewport().get_texture().get_width() < 640:
		var sv := SubViewport.new()
		sv.size = Vector2i(1280, 720)
		sv.world_3d = get_viewport().world_3d
		sv.msaa_3d = get_viewport().msaa_3d
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		main.add_child(sv)
		sv.add_child(c)
		c.global_transform = Transform3D(Basis.looking_at(look - at, Vector3.UP), at)
		c.current = true
		await _wait(0.6)
		await RenderingServer.frame_post_draw
		n += 1
		sv.get_texture().get_image().save_png(dir.path_join("%02d_%s.png" % [n, sname]))
		print("shot ", sname)
		sv.queue_free()
		return
	main.add_child(c)
	c.global_transform = Transform3D(Basis.looking_at(look - at, Vector3.UP), at)
	c.make_current()
	await _wait(0.6)
	main.hud.root.visible = false
	await _shot(sname)
	main.hud.root.visible = true
	c.queue_free()
	main.cam.make_current()


## 1.8.0: 3층 상황실 and its CCTV, 2층 renewal, EPS실, fuse box, dev room, shelf, outside.
func v180() -> void:
	var fl: Floors = main.floors
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	var ob := Floors.OB
	main._start_walk()
	await _wait(0.5)
	# air conditioner zones are independent
	fl.ac_zone_set(1)
	fl.ac_press("power")
	var on2 := fl.ac_on
	fl.ac_zone_set(0)
	_check(on2 and not fl.ac_on, "2층 에어컨은 1층과 따로 켜짐")
	fl.ac_zone_set(1)
	fl.ac_press("power")
	fl.ac_zone_set(0)
	# light switches
	_check(not fl.lamp_toggle("f2") and fl.lamp_toggle("f2"), "2층 불 스위치 끄고 켜기")
	# a wall hides prompts behind it: by the fuse box, 내 방 must not show
	_look(Vector3(-1.45, 0, -3.7), -90.0, 0.0)
	await _wait(0.3)
	main._update_focus()
	_check(main.focus != "myroom", "전기함 앞에서 벽 너머 '내 방'이 안 보임 (%s)" % main.focus)
	_look(Vector3(-1.5, 0, -3.2), -90.0, 0.0)
	await _wait(0.3)
	main._update_focus()
	_check(main.focus == "fuse", "전기함 바라보면 전기함 안내 (%s)" % main.focus)
	# 3층
	fl.ctrl.set_active(true)
	main.player.global_position = o3 + Vector3(0, 0, 0.6)
	await _wait(1.5)
	await _cam_shot(o3 + Vector3(-3.0, 1.65, 2.9), o3 + Vector3(0.2, 1.5, -3.1), "f3_room", 70.0)
	await _cam_shot(o3 + Vector3(0, 1.45, 1.4), o3 + Vector3(0, 1.75, -3.1), "f3_wall", 70.0)
	await _cam_shot(o3 + Vector3(2.8, 1.6, -1.0), o3 + Vector3(-3.0, 1.0, 3.0), "f3_back", 70.0)
	_look(o3 + Vector3(0, 0, 0.35), 0.0)
	main._enter_inspect("cctv")
	await _wait(1.6)
	await _shot("f3_console")
	fl.ctrl.press("next")
	fl.ctrl.press("zoom")
	fl.ctrl.press("l")
	fl.ctrl.press("l")
	await _wait(1.0)
	await _shot("f3_console_cam2")
	main._set_mode("walk")
	await _wait(0.4)
	# 2층
	await _cam_shot(o2 + Vector3(-1.4, 1.6, 0.6), o2 + Vector3(1.2, 1.0, -2.0), "f2_lounge", 66.0)
	await _cam_shot(o2 + Vector3(0.0, 1.6, -0.6), o2 + Vector3(1.6, 1.1, 1.85), "f2_machine5", 66.0)
	await _cam_shot(o2 + Vector3(-1.0, 1.3, 0.8), o2 + Vector3(0.6, 2.7, -4.0), "f2_ceiling", 70.0)
	await _cam_shot(o2 + Vector3(0.6, 1.6, 0.35), o2 + Vector3(2.65, 1.1, 0.35), "f2_door3", 66.0)
	await _cam_shot(o2 + Vector3(1.75, 1.45, -6.9), o2 + Vector3(1.75, 1.0, -8.2), "f2_figures", 60.0)
	await _cam_shot(o2 + Vector3(0.4, 1.6, -4.85), o2 + Vector3(2.25, 1.3, -4.85), "f2_rhythm", 60.0)
	main.floors.open_door("locker_door")
	main.arcade.locker(0)
	await _wait(0.6)
	await _cam_shot(o2 + Vector3(3.6, 1.5, -7.3), o2 + Vector3(3.6, 1.3, -8.44), "f2_aprons", 66.0)
	# EPS실 (opened as the admin would)
	fl.eps_open()
	await _wait(1.0)
	await _cam_shot(ob + Vector3(1.8, 1.6, 0.75), ob + Vector3(3.6, 1.2, 0.75), "eps_door", 66.0)
	await _cam_shot(ob + Vector3(3.3, 1.6, 0.9), ob + Vector3(5.1, 1.2, 0.6), "eps_in", 74.0)
	await _cam_shot(ob + Vector3(4.5, 1.6, 0.2), ob + Vector3(3.6, 1.0, -0.45), "eps_riser", 74.0)
	await _cam_shot(ob + Vector3(3.6, 1.5, 0.4), ob + Vector3(4.6, 1.2, 1.95), "eps_hydrant", 74.0)
	# fuse box, staff door, dev room, shelf, outside
	fl.fuse_toggle()
	await _wait(0.8)
	await _cam_shot(Vector3(-1.7, 1.6, -2.7), Vector3(-0.9, 1.6, -3.2), "fuse_open", 60.0)
	fl.open_door("staff")
	await _wait(1.0)
	await _cam_shot(Vector3(-1.4, 1.6, -2.4), Vector3(-2.55, 1.2, -1.0), "staff_door", 66.0)
	await _cam_shot(Vector3(-1.9, 1.6, 0.6), Vector3(-2.55, 1.0, -1.2), "staff_door_shop", 66.0)
	await _cam_shot(ob + Vector3(-5.0, 1.55, 0.6), ob + Vector3(-6.4, 1.4, 0.8), "dev_closet", 66.0)
	await _cam_shot(ob + Vector3(-5.95, 1.5, 0.75), ob + Vector3(-5.95, 1.45, 1.8), "dev_pockets", 60.0)
	await _cam_shot(ob + Vector3(-4.3, 1.5, -0.62), ob + Vector3(-3.1, 1.25, -0.62), "dev_switch", 50.0)
	for t in Plush.in_set("land") + Plush.in_set("sea") + Plush.in_set("egg"):
		Save.data.owned[t.id] = 1
	Save.changed.emit()
	await _wait(0.5)
	main._enter_inspect("shelf")
	await _wait(1.4)
	await _shot("shelf_full")
	main._set_mode("walk")
	await _cam_shot(Vector3(2.0, 1.6, -2.85), Vector3(8.0, 2.4, -3.2), "room_window", 64.0)
	await _cam_shot(Vector3(0.6, 1.6, 3.6), Vector3(-1.0, 0.8, 8.0), "street", 70.0)
	await _cam_shot(Vector3(3.0, 1.6, 6.4), Vector3(-3.0, 1.2, 5.4), "street_side", 70.0)


func v170() -> void:
	var o := Floors.O2
	var up: Upstairs = main.floors.up
	var ar: Arcade = main.arcade
	main._start_walk()
	await _wait(0.5)
	Save.data.coins = 60
	Save.data.owned = {"bear": 6, "cat": 4, "rabbit": 3, "frog": 2}
	# no 할 일 that this test finishes by the way: its coins would change the sums below with the date
	Save.data.todo = {"day": Save.today(), "ids": ["t_eat", "t_super", "t_replay"], "prog": {}, "all": false}
	Save.save()
	Save.changed.emit()
	_check(int(Save.dupes()[0]) == 11 and Save.spend_dupes(3) and int(Save.data.owned.bear) == 3 and int(Save.data.owned.cat) == 4 and int(Save.dupes()[0]) == 8, "겹친 인형 3개 쓰기: 가장 많은 것부터")
	_check(not Save.spend_dupes(9), "겹친 인형이 모자라면 안 바뀜")
	var k0 := Save.kinds()
	main._pause("prize")
	ar.prize_new()
	await _wait(0.3)
	_check(Save.kinds() == k0 + 1 and int(Save.dupes()[0]) == 5 and not get_tree().paused, "경품: 처음 보는 인형 받기")
	main.hud.viewer.close()
	Save.data.owned.bear = 12
	var d1 := int(Save.dupes()[0])
	_check(ar.make_big(Plush.by_id("cat")) and (Save.data.big as Array).has("cat") and int(Save.dupes()[0]) == d1 - Arcade.BIG_COST, "경품: 큰 인형 받기")
	_check(main._pick_lists("big").all(func(x: Array) -> bool: return not (x[1] as Array).has(Plush.by_id("cat"))), "큰 인형 고르기에서 이미 받은 것은 빠짐")
	var c0 := int(Save.data.coins)
	main._pause("vend")
	ar.drink(2)
	await _wait(0.6)
	_check(int(Save.data.coins) == c0 - 1 and (Save.data.drinks as Array).has("berry") and not get_tree().paused, "자판기: 코인 1개, 마셔 본 음료 기록")
	var li := up.locker_lucky()
	c0 = int(Save.data.coins)
	ar.locker(li)
	await _wait(0.7)
	_check(int(Save.data.coins) == c0 + Arcade.LOCKER_GIFT and not (up.lockers[li].env as Node3D).visible, "사물함 동전 봉투: 하루 한 번")
	ar.locker(li)
	await _wait(0.5)
	ar.locker(li)
	await _wait(0.5)
	_check(int(Save.data.coins) == c0 + Arcade.LOCKER_GIFT, "같은 날 다시 열면 동전 없음")
	ar.locker(li)
	# capsules on 2층
	for i in [1, 2]:
		c0 = int(Save.data.coins)
		main._capsule(up.caps[i])
		await _until(func() -> bool: return not (up.caps[i] as Capsule).busy, 5.0)
		await _wait(0.2)
		_check(Save.kinds(up.caps[i].series) >= 1 and int(Save.data.coins) == c0 - int(up.caps[i].price), "캡슐 뽑기: %s" % up.caps[i].title)
		main.hud.viewer.close()
	# owning a few of each so the boards show colour
	for s in ["badges", "figures"]:
		for t in Plush.in_set(s):
			if rng.randf() < 0.6:
				Save.data.owned[t.id] = 1
	for id in ["bear", "penguin", "octopus", "whale", "egg", "panda", "duck"]:
		if not (Save.data.big as Array).has(id):
			(Save.data.big as Array).append(id)
	Save.save()
	Save.changed.emit()
	# punch
	main._enter_inspect("punch")
	await _wait(1.0)
	c0 = int(Save.data.coins)
	ar.hit()
	await _wait(1.2)
	_check(ar._p_state == "aim" and int(Save.data.coins) == c0 - 1, "펀치: 코인 넣으면 패드가 내려옴")
	await _shot("up_punch_aim")
	ar._p_t = 0.0
	ar._p_v = 0.97
	ar._p_state = "aim"
	ar._punch()
	await _wait(0.5)
	await _shot("up_punch_hit")
	await _until(func() -> bool: return not ar.busy, 5.0)
	_check(ar.last_punch >= 900 and int(Save.data.punch) == ar.last_punch, "펀치: 점수와 최고 기록 (%d)" % ar.last_punch)
	main._set_mode("walk")
	await _wait(0.5)
	# rhythm, hit by the test exactly on time
	main._enter_inspect("rhythm")
	await _wait(1.0)
	await _shot("up_rhythm_idle")
	c0 = int(Save.data.coins)
	ar.auto = true
	ar.hit()
	await _wait(6.0)
	await _shot("up_rhythm_play")
	await _until(func() -> bool: return not ar.r_on, 30.0)
	await _wait(0.5)
	await _shot("up_rhythm_done")
	_check(ar.last_rhythm >= 90 and int(Save.data.coins) == c0 and int(Save.data.rhythm) == ar.last_rhythm, "박자 맞추기: 점수 %d, 90점이 넘으면 코인 돌려받음" % ar.last_rhythm)
	ar.auto = false
	main._set_mode("walk")
	await _wait(0.5)
	# photo booth
	c0 = int(Save.data.coins)
	await _booth_run([], 0, 0)
	_check(FileAccess.file_exists(ar.last_photo) and int(Save.data.coins) == c0 - Arcade.BOOTH_PRICE, "사진 부스: 네 컷 사진 저장")
	var pimg := Image.load_from_file(ar.last_photo)
	if pimg:
		pimg.save_png(dir.path_join("up_booth_photo.png"))
	await _wait(0.5)
	# pictures of the new places
	main.floors.open_door("locker_door")
	ar.locker(0)
	ar.locker(3)
	await _wait(0.8)
	await _cam_shot(o + Vector3(0.6, 1.6, 0.6), o + Vector3(-1.9, 1.2, -2.6), "up_entry")
	await _cam_shot(o + Vector3(-1.9, 1.6, -2.2), o + Vector3(-0.3, 1.0, -8.0), "up_hall")
	await _cam_shot(o + Vector3(1.6, 1.6, -2.9), o + Vector3(-2.6, 1.0, -6.0), "up_left")
	await _cam_shot(o + Vector3(0.3, 1.5, -5.6), o + Vector3(-1.9, 1.0, -7.7), "up_booth")
	await _cam_shot(o + Vector3(-1.9, 1.05, -6.6), o + Vector3(-1.9, 0.8, -7.8), "up_booth_in")
	await _cam_shot(o + Vector3(0.05, 1.6, -4.6), o + Vector3(0.05, 1.0, -8.2), "up_counter")
	await _cam_shot(o + Vector3(-1.0, 1.6, -2.9), o + Vector3(2.6, 1.2, -4.8), "up_right")
	await _cam_shot(o + Vector3(1.3, 1.5, -4.2), o + Vector3(2.4, 1.3, -3.45), "up_punch_side", 60.0)
	await _cam_shot(o + Vector3(0.6, 1.6, -6.6), o + Vector3(4.2, 1.0, -7.2), "up_locker_door")
	await _cam_shot(o + Vector3(3.0, 1.6, -5.9), o + Vector3(5.2, 1.0, -7.6), "up_lockers")
	await _cam_shot(o + Vector3(4.6, 1.6, -7.9), o + Vector3(2.7, 1.2, -6.2), "up_locker_back")
	await _cam_shot(o + Vector3(-1.4, 1.6, -0.2), o + Vector3(2.3, 0.9, 1.6), "up_lounge")
	await _cam_shot(o + Vector3(1.5, 1.4, 0.1), o + Vector3(2.4, 1.0, 1.6), "up_vend", 50.0)
	main._use("sofa")
	await _wait(1.2)
	await _shot("up_sofa")
	main._set_mode("walk")
	main._enter_inspect("badges")
	await _wait(1.2)
	await _shot("up_badges")
	main._set_mode("walk")
	main._enter_inspect("figures")
	await _wait(1.2)
	await _shot("up_figures")
	main._set_mode("walk")


## Pictures of 1.7's new places for the download page.
func site17() -> void:
	var o := Floors.O2
	var ar: Arcade = main.arcade
	rng.seed = 7
	for st in Plush.SETS:
		for t in Plush.in_set(st):
			if rng.randf() < (0.45 if st == "eggs" else 0.7):
				Save.data.owned[t.id] = 1 + (2 if rng.randf() < 0.3 else 0)
	Save.data.coins = 40
	Save.data.big = ["bear", "penguin", "octopus", "whale", "cat", "panda", "egg", "duck"]
	Save.save()
	Save.changed.emit()
	main._start_walk()
	main.floors.weather = "snow"
	main.floors.phase = "night"
	main.floors.apply_weather()
	await _wait(1.0)
	await _site_cam(o + Vector3(0.9, 1.65, 2.25), o + Vector3(-1.3, 0.7, -1.7), "f2")
	await _site_cam(o + Vector3(-1.15, 1.65, 0.75), o + Vector3(0.35, 0.98, -1.75), "lounge", 62.0)
	await _site_cam(o + Vector3(1.6, 1.6, -2.9), o + Vector3(-2.6, 1.0, -6.0), "playroom")
	await _site_cam(o + Vector3(0.05, 1.6, -4.6), o + Vector3(0.05, 1.2, -8.2), "prize")
	await _site_cam(o + Vector3(-1.0, 1.6, -2.9), o + Vector3(2.6, 1.2, -4.8), "games")
	main.floors.open_door("locker_door")
	ar.locker(0)
	ar.locker(2)
	await _wait(0.6)
	await _site_cam(o + Vector3(3.0, 1.6, -5.9), o + Vector3(5.2, 1.0, -7.6), "lockers")
	main._enter_inspect("rhythm")
	await _wait(1.0)
	ar.auto = true
	ar.hit()
	await _wait(7.0)
	await _site("rhythm", true)
	await _until(func() -> bool: return not ar.r_on, 30.0)
	ar.auto = false
	main._set_mode("walk")
	await _wait(0.5)
	await _booth_run([], 0, 0)
	var pimg := Image.load_from_file(ar.last_photo)
	if pimg:
		pimg.save_png(dir.path_join("booth_print.png"))


## 1.8.1: EPS실 breakers, fire alarm, test valve, the alley for the admin, 상황실 chairs; shots of
## the spots that overlapped.
func v181() -> void:
	var fl: Floors = main.floors
	var e: EpsRoom = fl.eps
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	var ob := Floors.OB
	main._start_walk()
	await _wait(0.5)
	# breakers
	e.sel = 1
	e.press("down")
	var off1: bool = not (main.ceil_omni[0] as OmniLight3D).visible
	e.press("up")
	_check(off1 and (main.ceil_omni[0] as OmniLight3D).visible, "1번 차단기로 1층 천장 등 끄고 켜기")
	e.sel = 0
	e.press("down")
	var cut := fl.lamp_cut("f2") and fl.lamp_cut("hall") and not fl.ctrl._pw_lights and not e.powered(9)
	e.press("up")
	_check(cut and not fl.lamp_cut("f2") and fl.ctrl._pw_lights, "주 차단기로 건물 전기 끊고 되살리기")
	fl.ac_zone_set(0)
	fl.ac_press("power")
	e.sel = 3
	e.press("down")
	var ac_off := not fl.ac_on
	fl.ac_press("power")
	var stays := not fl.ac_on
	e.press("up")
	_check(ac_off and stays, "에어컨 차단기 내리면 꺼지고 안 켜짐")
	# fire
	e.alarm_press()
	await _wait(0.2)
	_check(e._bell.playing and fl.ctrl._ticker_l.text.contains("화재"), "발신기 누르면 경종과 전광판 경보")
	e.alarm_press()
	_check(not e._bell.playing, "발신기 복구하면 경종 멈춤")
	e.valve()
	await _wait(2.0)
	_check(e.alarm_valve and e._bell.playing and e._water.playing, "시험 밸브 열면 물소리 후 경종")
	e.valve()
	_check(not e._bell.playing and not e._water.playing, "시험 밸브 잠그면 멈춤")
	# chairs in 상황실
	fl.ctrl.set_active(true)
	_look(Vector3(78.215, 0, 1.25), 0.0, -0.5)
	await _wait(0.4)
	main._update_focus()
	_check(main.focus == "seat_a", "상황실 다른 의자도 앉기 (%s)" % main.focus)
	main._enter_inspect("seat_a")
	await _wait(1.6)
	await _shot("seat_a")
	main._set_mode("walk")
	fl.ctrl.set_active(false)
	# shots: EPS
	fl.eps_open()
	e.hydrant()
	e.alarm_press()
	await _wait(1.0)
	await _cam_shot(ob + Vector3(3.5, 1.6, 0.2), ob + Vector3(4.9, 1.3, 1.3), "eps_room", 70.0)
	await _cam_shot(ob + Vector3(4.45, 1.75, 0.47), ob + Vector3(5.0, 1.75, 0.47), "eps_meter", 40.0)
	await _cam_shot(ob + Vector3(3.6, 1.45, 1.35), ob + Vector3(4.6, 1.45, 0.85), "eps_door_in", 55.0)
	await _cam_shot(ob + Vector3(3.66, 1.5, 0.15), ob + Vector3(3.66, 1.5, -0.45), "eps_sheet", 45.0)
	await _cam_shot(ob + Vector3(1.4, 1.5, 0.75), ob + Vector3(3.0, 1.3, 0.75), "eps_door", 64.0)
	e.alarm_press()
	_look(ob + Vector3(4.5, 0, 1.22), -90.0, 0.0)
	main._enter_inspect("eps_panel")
	await _wait(1.4)
	e.press("next")
	e.press("down")
	await _wait(0.3)
	await _shot("eps_panel")
	e.press("up")
	main._set_mode("walk")
	# corridor fuse box, staff door, shelf post
	fl.fuse_toggle()
	await _wait(0.8)
	await _cam_shot(Vector3(-1.75, 1.6, -3.2), Vector3(-0.886, 1.6, -3.2), "fuse_open", 50.0)
	fl.open_door("staff")
	await _wait(1.2)
	await _cam_shot(Vector3(-1.9, 1.5, 0.4), Vector3(-2.35, 1.4, -1.6), "staff_open", 64.0)
	await _cam_shot(Vector3(-1.5, 1.6, -2.7), Vector3(-2.4, 1.1, -1.15), "staff_corr", 64.0)
	await _cam_shot(Vector3(-3.9, 1.3, 1.5), Vector3(-4.5, 1.1, 0.85), "shelf_post", 50.0)
	# 2층: stair door both sides, ceiling tray, 놀이방 sign, lounge
	await _cam_shot(o2 + Vector3(1.3, 1.5, 0.35), o2 + Vector3(2.6, 1.2, 0.35), "f3door_2f", 64.0)
	fl.ctrl.door_go("a")
	await _wait(0.6)
	await _cam_shot(o2 + Vector3(1.6, 1.5, 1.3), o2 + Vector3(2.6, 1.1, 0.2), "f3door_2f_open", 64.0)
	await _cam_shot(o3 + Vector3(-3.0, 1.5, 2.0), o3 + Vector3(-3.0, 1.2, 3.5), "f3door_3f", 64.0)
	await _cam_shot(o2 + Vector3(1.0, 1.9, -0.9), o2 + Vector3(2.2, 2.75, -0.3), "f2_tray", 64.0)
	await _cam_shot(o2 + Vector3(-1.5, 1.5, -0.6), o2 + Vector3(-1.95, 2.3, -2.4), "f2_sign", 64.0)
	await _cam_shot(o2 + Vector3(0.5, 1.5, 0.6), o2 + Vector3(0.2, 0.9, -2.0), "f2_lounge", 70.0)
	# the alley
	main._go("street")
	await _wait(1.6)
	_check(fl.area_of(main.player.global_position) == "street", "관리자 밖으로 나가기 (골목)")
	await _shot("street")
	_look(Vector3(1.9, 0, 5.2), 0.0, 0.0)
	await _wait(0.4)
	main._update_focus()
	_check(main.focus == "enter", "골목에서 가게로 들어가기 안내 (%s)" % main.focus)
	await _shot("street_back")


## 1.11.0: 도감, 거울, 점검표, 서버 화면, 소방 설비.
func v1110() -> void:
	var fl: Floors = main.floors
	var o2 := Floors.O2
	var ob := Floors.OB
	var o3 := ControlRoom.O3
	var fs: FireSys = fl.fire
	main._start_walk()
	await _wait(1.0)
	# 거울: 내 방 전신 거울에 내 캐릭터가 비친다
	_look(Vector3(1.0, 0, -2.45), 180.0, -0.12)
	await _wait(1.2)
	await _shot("mirror_myroom")
	# 전체 도감 (Tab): 운영진 칸, 첫 칸
	main.dex.cat = "staff"
	main.dex.open()
	await _wait(1.5)
	await _shot("dex_staff")
	main.dex._show_cat(str(Dex.cats()[0][0]))
	await _wait(1.5)
	await _shot("dex_first")
	main.dex.close_dex()
	await _wait(0.3)
	# 소방시설 일일점검표, 상황실 서버 화면
	fl.eps_open()
	await _wait(0.5)
	await _cam_shot(ob + Vector3(3.66, 1.5, -0.02), ob + Vector3(3.66, 1.5, -0.45), "fire_sheet", 50.0)
	fl.ctrl.set_active(true)
	await _cam_shot(o3 + Vector3(1.25, 1.6, 2.3), o3 + Vector3(1.25, 1.6, 3.47), "server_tv", 60.0)
	# 소방 설비: 1층 소화전 발신기 → 경종, 사이렌, 스프링클러
	_look(Vector3(-1.0, 0, 2.0), 0.0)
	main._use("fire_btn:0")
	await _wait(1.5)
	_check(fl.eps.alarm_btn and fs.ringing and fs.spraying, "1층 소화전 발신기로 화재 경보")
	var loud := 0
	for p in fs._snd:
		if (p as AudioStreamPlayer3D).playing:
			loud += 1
	_check(loud == fs._snd.size(), "사이렌 %d곳 모두 울림" % loud)
	var wet := 0
	for p in fs._sprays:
		if (p as CPUParticles3D).emitting:
			wet += 1
	_check(wet > 0, "가까운 스프링클러 %d개에서 물이 나옴" % wet)
	_check(fl.ctrl._ticker_l.text.contains("1층 가게"), "상황실 전광판에 1층 가게 발신기라고 나옴")
	await _cam_shot(Vector3(-1.6, 1.6, 3.4), Vector3(0.2, 1.5, 0.6), "fire_1f_spray", 70.0)
	main._use("fire_cab:0")
	await _wait(0.8)
	await _cam_shot(Vector3(-3.2, 1.5, 2.7), Vector3(-3.2, 1.3, 4.4), "fire_1f_cab", 70.0)
	await _cam_shot(Vector3(-2.3, 1.2, 4.05), Vector3(-3.2, 1.0, 4.4), "fire_1f_side", 70.0)
	await _cam_shot(o2 + Vector3(0.3, 1.5, -4.4), o2 + Vector3(0.3, 1.3, -2.5), "fire_2f_cab", 70.0)
	await _cam_shot(o3 + Vector3(-1.5, 1.5, 1.7), o3 + Vector3(-1.5, 1.3, 3.5), "fire_3f_cab", 70.0)
	await _cam_shot(ob + Vector3(-0.8, 1.5, 0.3), ob + Vector3(-0.8, 1.3, 2.2), "fire_b1_cab", 70.0)
	await _cam_shot(ob + Vector3(3.6, 1.5, 0.4), ob + Vector3(4.5, 1.6, 1.95), "fire_eps", 74.0)
	main._use("fire_btn:0")
	await _wait(0.5)
	wet = 0
	for p in fs._sprays:
		if (p as CPUParticles3D).emitting:
			wet += 1
	_check(not fl.eps.alarm_btn and not fs.ringing and wet == 0, "다시 누르면 경보·물 멈춤")


## 1.12.1: 소화전 윗칸(발신기 · 표시등 · 경종)과 벽 사이렌, 상황실 사이렌 · 날씨 화면 · 관할 구역 안내도.
## 1.13.0: 골목 새 단장 (포장마차 · 자판기 · 실외기 · 슈퍼 · 안내 종이 · 카메라 3대), 음식 도감.
func v1130() -> void:
	var fl: Floors = main.floors
	var o3 := ControlRoom.O3
	main._start_walk()
	await _wait(1.0)
	_check(fl.usables.has("cart") and fl.usables.has("svend"), "포장마차 · 자판기에서 살 수 있음")
	_check(ControlRoom.CAMS.size() >= 18, "카메라 18대 이상")
	main._use("exit")
	await _wait(1.6)
	_check(fl.area_of(main.player.global_position) == "street", "누구나 밖으로 나가기 (골목)")
	# buying: coins go, the food is counted, the cloud merge keeps the bigger count
	Save.data.free = false
	# today's tasks and food-count rewards out of the way, so only the price shows
	Save.todo_event("eat", 9)
	Save.todo_event("super", 9)
	for fid in ["food_odeng", "food_cola", "food_soup"]:
		Food.eat(fid)
	Save.food_miles()
	Save.data.coins = 30
	var n0 := Food.count("food_odeng")
	main._eat("food_odeng")
	await _wait(0.3)
	_check(int(Save.data.coins) == 29 and Food.count("food_odeng") == n0 + 1, "오뎅 사 먹기: 코인 1개, 기록 +1")
	await main._eat("food_cola")
	await _wait(0.2)
	_check(int(Save.data.coins) == 28 and Food.count("food_cola") >= 1, "자판기 콜라: 코인 1개, 기록")
	await _cam_shot(Vector3(-0.95, 0.6, 6.0), Vector3(-0.97, 0.2, 5.3), "svend_drop", 50.0)
	main._eat("food_soup")
	await _wait(0.2)
	_check(int(Save.data.coins) == 28 and Food.count("food_soup") >= 1, "오뎅 국물은 그냥")
	Save.data.coins = 0
	Save.data.coin_t = Save.now()
	var nt := Food.count("food_tteok")
	main._eat("food_tteok")
	await _wait(0.2)
	_check(Food.count("food_tteok") == nt and main.hud.page == "cart", "코인이 모자라면 못 사고 메뉴에 남음")
	main._unpause()
	Save.data.coins = 30
	var base: Dictionary = Save.data.duplicate(true)
	base.food = {"food_odeng": 1}
	var mg: Array = Cloud.merge(base, {"food": {"food_odeng": 5, "bad": 3}})
	var mf: Dictionary = (mg[0] as Dictionary).food
	_check(int(mf.get("food_odeng", 0)) == 5 and not mf.has("bad"), "클라우드 합치기: 음식 기록은 큰 쪽")
	_check(Food.tried() >= 3, "음식 도감 %d / %d" % [Food.tried(), Food.ITEMS.size()])
	# the alley by night and by day
	for ph in ["night", "day"]:
		fl.phase = ph
		fl.apply_weather()
		await _wait(0.5)
		await _cam_shot(Vector3(1.9, 1.6, 5.3), Vector3(0.6, 1.0, 8.9), "street_" + ph, 72.0)
		await _cam_shot(Vector3(0.4, 1.6, 6.9), Vector3(0.4, 1.1, 8.85), "cart_" + ph, 62.0)
		await _cam_shot(Vector3(-0.95, 1.45, 6.4), Vector3(-0.95, 1.0, 4.98), "svend_" + ph, 58.0)
		await _cam_shot(Vector3(6.9, 1.6, 7.8), Vector3(6.95, 1.3, 4.8), "super_" + ph, 66.0)
	await _cam_shot(Vector3(0.15, 1.5, 7.85), Vector3(0.25, 0.98, 8.8), "cart_close", 55.0)
	await _cam_shot(Vector3(-1.9, 1.7, 7.5), Vector3(0.4, 1.2, 8.85), "cart_side", 62.0)
	await _cam_shot(Vector3(0.6, 1.6, 7.9), Vector3(0.4, 1.75, 9.27), "cart_menu", 50.0)
	await _cam_shot(Vector3(-0.8, 1.4, 5.85), Vector3(-0.95, 1.25, 5.3), "svend_close", 48.0)
	await _cam_shot(Vector3(2.55, 0.95, 5.9), Vector3(2.8, 0.45, 4.77), "ac_unit", 52.0)
	await _cam_shot(Vector3(3.9, 1.3, 5.8), Vector3(3.3, 1.0, 4.6), "ac_pipes", 60.0)
	await _cam_shot(Vector3(7.0, 1.45, 5.65), Vector3(6.9, 1.1, 3.6), "super_in", 66.0)
	await _cam_shot(Vector3(6.0, 1.5, 6.0), Vector3(5.75, 0.8, 5.17), "freezer", 55.0)
	await _cam_shot(Vector3(0.35, 1.5, 5.25), Vector3(0.35, 1.5, 4.58), "notice", 40.0)
	await _cam_shot(Vector3(-1.4, 1.5, 6.9), Vector3(-3.0, 0.3, 6.2), "scooter_bump", 66.0)
	await _cam_shot(Vector3(3.6, 1.6, 6.4), Vector3(2.6, 0.0, 7.4), "manhole", 60.0)
	await _cam_shot(Vector3(7.5, 2.4, 6.3), Vector3(8.82, 2.98, 4.9), "cam_super", 55.0)
	await _cam_shot(Vector3(-6.7, 2.4, 6.3), Vector3(-8.0, 2.98, 4.9), "cam_laundry", 55.0)
	await _cam_shot(Vector3(-1.2, 2.0, 8.0), Vector3(-2.4, 2.6, 9.6), "cam_cart", 55.0)
	# the new cameras' feeds and the area map in the control room
	fl.ctrl.set_active(true)
	for i in [15, 16, 17]:
		fl.ctrl.select(i)
		await _wait(0.8)
		await _cam_shot(o3 + Vector3(0, 1.6, 0.2), o3 + Vector3(0, 1.9, -3.0), "feed_%d" % (i + 1), 50.0)
	await _cam_shot(o3 + Vector3(2.55, 1.5, -0.4), o3 + Vector3(3.99, 1.5, -0.4), "map_board", 62.0)
	# the food page of the 전체 도감
	main.dex.cat = "food"
	main.dex.open()
	await _wait(1.5)
	await _shot("dex_food")
	main.dex.close_dex()
	await _wait(0.3)


func v1121() -> void:
	var fl: Floors = main.floors
	var ob := Floors.OB
	var o3 := ControlRoom.O3
	var fs: FireSys = fl.fire
	main._start_walk()
	await _wait(1.0)
	fl.ctrl.set_active(true)
	await _cam_shot(o3 + Vector3(2.45, 1.6, 2.3), o3 + Vector3(2.45, 1.6, 3.47), "wx_empty", 60.0)
	var times: Array = []
	var temps: Array = []
	var codes: Array = []
	var pp: Array = []
	var day: Array = []
	for h in 48:
		times.append("2026-12-%02dT%02d:00" % [8 + h / 24, h % 24])
		temps.append(1.5 + 4.0 * sin((h % 24 - 9) / 24.0 * TAU))
		codes.append({15: 3, 17: 61, 19: 71, 21: 95, 23: 45, 25: 0}.get(h, 1))
		pp.append((h * 13) % 90)
		day.append(1 if h % 24 >= 7 and h % 24 < 17 else 0)
	fl.wx = {"current": {"time": "2026-12-08T14:15", "temperature_2m": 3.4, "relative_humidity_2m": 48, "apparent_temperature": 0.6,
		"is_day": 1, "precipitation": 0.0, "weather_code": 2, "wind_speed_10m": 2.3},
		"hourly": {"time": times, "temperature_2m": temps, "weather_code": codes, "precipitation_probability": pp, "is_day": day},
		"daily": {"temperature_2m_max": [6.1, 4.0], "temperature_2m_min": [-2.3, -4.0], "precipitation_probability_max": [20, 60]}}
	fl.wx_place = "서울 종로구"
	fl.wx_at = Time.get_unix_time_from_system()
	await _wait(0.3)
	await _cam_shot(o3 + Vector3(2.45, 1.6, 2.3), o3 + Vector3(2.45, 1.6, 3.47), "wx_tv", 60.0)
	await _cam_shot(o3 + Vector3(0.6, 1.55, 0.4), o3 + Vector3(1.4, 1.6, 3.47), "front_wall", 72.0)
	await _cam_shot(o3 + Vector3(2.55, 1.5, -0.4), o3 + Vector3(3.99, 1.5, -0.4), "map_board", 62.0)
	await _cam_shot(o3 + Vector3(3.3, 1.6, -0.4), o3 + Vector3(3.99, 1.4, -0.75), "map_close", 50.0)
	await _cam_shot(o3 + Vector3(0, 1.6, 0.2), o3 + Vector3(0, 2.5, -3.0), "ctrl_siren", 62.0)
	await _cam_shot(o3 + Vector3(0.3, 2.4, -1.6), o3 + Vector3(0, 2.9, -2.74), "ctrl_siren_close", 45.0)
	await _cam_shot(Vector3(-3.2, 1.75, 3.55), Vector3(-3.2, 1.8, 4.4), "cab_top_1f", 55.0)
	await _cam_shot(Vector3(-2.3, 1.4, 3.0), Vector3(-3.2, 1.55, 4.4), "cab_1f", 68.0)
	await _cam_shot(Vector3(-2.7, 1.8, 3.9), Vector3(-3.2, 1.95, 4.45), "cab_1f_side", 60.0)
	await _cam_shot(o3 + Vector3(-1.5, 1.6, 2.2), o3 + Vector3(-1.5, 1.75, 3.45), "cab_3f", 65.0)
	fl.eps_open()
	await _wait(0.5)
	await _cam_shot(ob + Vector3(4.2, 1.7, 0.6), ob + Vector3(4.4, 1.8, 1.9), "cab_eps", 65.0)
	_check(fs._sirens.size() == FireSys.CABINETS.size() + 2, "사이렌 %d곳 (층마다 · EPS실 · 상황실)" % fs._sirens.size())
	_look(Vector3(-1.0, 0, 2.0), 0.0)
	main._use("fire_btn:0")
	await _wait(1.2)
	_check(fs.ringing, "1층 발신기를 누르면 경보")
	_check((fs._btns[0] as Node3D).position.z > 0.004, "발신기 버튼이 눌려 들어감")
	await _cam_shot(Vector3(-3.0, 1.75, 3.6), Vector3(-3.2, 1.85, 4.4), "cab_ring", 55.0)
	await _cam_shot(o3 + Vector3(0, 1.6, 0.2), o3 + Vector3(0, 2.5, -3.0), "ctrl_ring", 62.0)
	main._use("fire_btn:0")
	await _wait(0.5)
	_check(not fs.ringing and absf((fs._btns[0] as Node3D).position.z) < 0.001, "다시 누르면 복구 · 버튼이 나옴")


## 1.11.1: 거울 속 내 이름표, 상황실에서 모든 문 열고 닫기.
func v1120() -> void:
	var fl: Floors = main.floors
	var ob := Floors.OB
	await _wait(0.6)
	main._title_go()
	await _wait(1.2)
	await _shot("start_cards")
	main._on_act("start_solo")
	await _wait(1.0)
	Save.data.look_asked = true
	main._photo()
	await _wait(1.5)
	main._pause("main")
	await _wait(0.5)
	await _shot("menu_main")
	main.hud.show_menu("together")
	await _wait(0.4)
	await _shot("menu_together")
	main.hud.show_menu("settings")
	await _wait(0.3)
	main._on_act("tg_vc_page")
	await _wait(0.4)
	_check(main.hud.page == "voice", "설정에서 마이크 · 스피커 화면")
	var v0 := int(Save.data.voice_vol)
	main._on_act("tg_vc_vol-")
	_check(int(Save.data.voice_vol) == maxi(0, v0 - 5), "친구 목소리 크기 바꾸기")
	main._on_act("tg_vc_test")
	await _wait(0.8)
	_check(main.together.mic_test, "마이크 시험 켜짐")
	await _shot("menu_voice")
	main.hud.show_menu(main.hud.back_page())
	_check(main.hud.page == "settings" and not main.together.mic_test, "돌아가면 마이크 시험 꺼짐")
	main._on_act("album")
	await _wait(0.6)
	await _shot("menu_album")
	main.hud.hide_menu()
	main._unpause()
	await _free(ob + Vector3(-4.7, 1.45, -0.35), ob + Vector3(-5.95, 0.2, -1.35), "dev_bed")
	fl.lamp_toggle("dev")
	await _free(ob + Vector3(-3.55, 1.4, -0.62), ob + Vector3(-3.1, 1.25, -0.62), "dev_switch_off")
	fl.lamp_toggle("dev")
	fl.eps_open()
	await _wait(0.5)
	await _cam_shot(ob + Vector3(3.66, 1.5, -0.02), ob + Vector3(3.66, 1.5, -0.45), "fire_sheet", 50.0)


func v1113() -> void:
	await _wait(0.6)
	_check(main.mode == "title", "제목 화면에서 시작")
	main._title_go()
	await _wait(0.6)
	_check(main.hud.menu_open() and main.hud.page == "start", "제목 다음에 혼자 놀기 · 같이 놀기 고르기")
	await _shot("start_pick")
	main._on_act("start_multi")
	await _wait(1.2)
	_check(main.mode == "walk" and main.hud.menu_open() and main.hud.page == "together", "같이 놀기를 고르면 가게에 들어가 같이 놀기 화면이 열림")
	_check(bool(Save.data.start_multi), "고른 쪽을 기억함")
	await _shot("start_multi")
	main.hud.hide_menu()
	main._unpause()


## 1.24.1 로그인 맡기기: 로그인 페이지와 같은 방식으로 잠근 글을 서버(테스트는 내 컴퓨터의 서버)에서 찾아와 연다.
## 밖에서 build/kit 의 relay_page.mjs 가 state.txt 를 보고 페이지처럼 잠가 맡긴다.
func relay() -> void:
	main._start_walk()
	await _wait(0.5)
	var gl: GoogleLogin = main.google
	gl.no_browser = true
	GoogleLogin.force_relay = true
	gl.relay_url = "http://127.0.0.1:18790/login/"
	var res: Array = []
	gl.finished.connect(func(ok: bool, _em: String, er: String) -> void: res.append([ok, er]), CONNECT_ONE_SHOT)
	_check(gl.start(true) and str((Save.data.login_wait as Dictionary).get("s", "")) == gl.state(), "기다리는 로그인을 저장 파일에 적어 둠")
	# 휴대폰이 게임을 꺼 버린 것처럼: 기다림을 멈추고, 적어 둔 것으로 다시 기다린다
	gl.cancel(false)
	main._agree_now = false
	_check(main._resume_login() and gl.busy and main._agree_now and gl.port == 0, "게임을 다시 켜도 적어 둔 로그인을 이어서 기다림")
	var f := FileAccess.open(dir.path_join("state.txt"), FileAccess.WRITE)
	f.store_string(gl.state())
	f.close()
	for i in 120:
		if not res.is_empty():
			break
		await _wait(0.25)
	_check(not res.is_empty() and not bool(res[0][0]) and str(res[0][1]).begins_with("Google 로그인을 확인하지 못했어요"), "서버에 맡긴 로그인을 찾아와 열고 Google에 확인함 (가짜 토큰이라 거절)")
	_check((Save.data.login_wait as Dictionary).is_empty() and not gl.busy, "찾아온 뒤 적어 둔 로그인을 지움")
	var msg := FileAccess.get_file_as_string(dir.path_join("msg.txt"))
	var st := FileAccess.get_file_as_string(dir.path_join("state.txt"))
	_check(GoogleLogin.open_handoff(msg, st).get("t", "") == "x".repeat(200), "페이지와 같은 열쇠로 열림")
	_check(GoogleLogin.open_handoff(msg, "0".repeat(32)).is_empty(), "다른 열쇠로는 열리지 않음")
	var bad := Marshalls.base64_to_raw(msg)
	bad[20] = bad[20] ^ 1
	_check(GoogleLogin.open_handoff(Marshalls.raw_to_base64(bad), st).is_empty(), "고친 글은 열리지 않음")
	# 시간이 지난 기다림은 이어 가지 않음
	Save.data.login_wait = {"s": "a".repeat(32), "u": Time.get_unix_time_from_system() - 5.0, "a": false}
	_check(not main._resume_login() and (Save.data.login_wait as Dictionary).is_empty(), "10분이 지난 로그인은 이어 가지 않음")
	GoogleLogin.force_relay = false
	gl.relay_url = GoogleLogin.RELAY


## 새 버전 받기 막대 (Windows 받기 창 모양)
func upbar() -> void:
	main._start_walk()
	await _wait(0.8)
	var up: Updater = main.updater
	up.ver = "9.9.9"
	up.file = {"url": "https://example.invalid/x.zip", "sha256": "", "size": 75086260}
	up.state = "downloading"
	up.test_got = 0
	main._pause("update")
	for i in 12:
		up.test_got = int(75086260 * 0.22 * (i + 1) / 12.0)
		await _wait(0.25)
	await _shot("upbar_22")
	up.test_got = 61000000
	await _wait(0.8)
	await _shot("upbar_81")
	_check(main.hud.update_bar != null and is_instance_valid(main.hud.update_bar) and main.hud.update_bar.speed > 0.0, "받기 막대가 속도와 남은 시간을 셈")
	up.test_got = -1
	up.state = "idle"
	main.hud.hide_menu()
	main._unpause()


func v1112() -> void:
	main._start_walk()
	await _wait(0.8)
	# 처음 고르는 창: 고양이 · 강아지를 그림 카드로
	Save.data.look = ""
	Save.data.look_asked = false
	main._ask_look()
	await _wait(1.0)
	_check(main.hud.menu_open() and LookShot.cache.has("cat") and LookShot.cache.has("dog"), "캐릭터 고르기 창에 고양이 · 강아지 그림")
	await _shot("look_cards")
	main.hud.hide_menu()
	main._unpause()
	await _wait(0.3)
	# 운영진 인형 선물 코드 (운영진이 도감에서 만든 코드와 같은 모양)
	_check(Save.gift_code_admin("staff_bear") == "", "일반 계정은 운영진 인형 코드를 못 만듦")
	_check(not main.together.look_choices().has("staff_bear"), "받기 전에는 운영진 인형을 못 고름")
	var body := Marshalls.utf8_to_base64(JSON.stringify({"id": "staff_bear", "n": "t1112abcd", "d": Save.today()}))
	var code := Save.GIFT_HEAD + body + "-" + (body + "golmok").sha256_text().substr(0, 8)
	var kinds0 := Save.kinds()
	main._redeem(code, "gift_redeem")
	await _wait(1.2)
	_check(Save.staff_has("staff_bear") and Dex.have(Plush.staff_by("staff_bear")) == 1 and Save.kinds() == kinds0, "운영진 인형 선물을 받으면 도감 운영진 묶음에 들어감")
	_check(main.together.look_choices().has("staff_bear") and not main.together.look_choices().has("staff_cat"), "받은 운영진 인형만 내 캐릭터로 고를 수 있음")
	await _shot("staff_gift")
	main.hud.viewer.close()
	await _wait(0.3)
	main._redeem(code, "gift_redeem")
	await _wait(0.4)
	_check(int(Save.data.staff_got.get("staff_bear", 0)) == 1, "같은 코드는 두 번 못 받음")
	var mg: Dictionary = Cloud.merge({"owned": {}, "first": {}}, Save.data)[0]
	_check(int((mg.get("staff_got", {}) as Dictionary).get("staff_bear", 0)) == 1, "받은 운영진 인형도 다른 기기로 동기화")
	main.hud.hide_menu()
	main._unpause()
	await _wait(0.3)
	# 메뉴의 내 캐릭터: 인형이 많으면 작은 카드로 여러 줄
	var n := 0
	for t in Plush.TYPES:
		if n < 7 and Plush.avatar_ok(t) and str(t.id) not in ["cat"]:
			Save.data.owned[t.id] = maxi(1, int(Save.data.owned.get(t.id, 0)))
			n += 1
	main._pause("main")
	main.hud.looks_back = "main"
	main.hud.show_menu("tg_looks")
	await _wait(1.2)
	await _shot("look_cards_many")
	main._on_act("tg_look:staff_bear")
	await _wait(0.4)
	_check(str(Save.data.look) == "staff_bear", "받은 운영진 인형을 내 캐릭터로 바꿈")
	await _shot("look_cards_after")
	main.hud.hide_menu()
	main._unpause()


func v1111() -> void:
	var fl: Floors = main.floors
	var cr: ControlRoom = fl.ctrl
	main._start_walk()
	await _wait(0.8)
	# 같이 놀기에서 이미 골랐던 사람에게도 고르는 창이 한 번 뜬다
	Save.data.look = "dog"
	Save.data.look_asked = false
	main._ask_look()
	await _wait(0.6)
	_check(main.hud.menu_open() and bool(Save.data.look_asked), "이미 고른 사람에게도 캐릭터 고르기 창이 한 번 뜸")
	await _shot("look_pick")
	main.hud.hide_menu()
	main._unpause()
	await _wait(0.4)
	main._ask_look()
	await _wait(0.3)
	_check(not main.hud.menu_open(), "두 번째에는 안 뜸")
	Save.data.look = "cat"
	Save.data.nick = "테스트"
	_look(Vector3(1.0, 0, -2.45), 180.0, -0.05)
	await _wait(1.2)
	await _shot("mirror_tag")
	# 상황실 원격 제어반: 모든 문 열기 · 닫기
	cr.set_active(true)
	_look(ControlRoom.O3 + Vector3(0, 0, 0.6), 0.0)
	await _wait(0.5)
	cr.bsel = 13
	cr.bms_press("flip")
	await _wait(1.0)
	_check(fl.is_open("room") and fl.is_open("locker_door"), "모든 문 열기: 내 방 · 사물함 방 문 열림")
	_check(fl.is_open("staff") == (main._gate("staff") or fl.unlocked("staff")), "STAFF 문은 열 수 있을 때만 열림")
	_check(not fl.is_open("eps") or Save.is_admin(), "EPS실 문은 권한 없으면 안 열림")
	main._enter_inspect("bms")
	await _wait(1.2)
	await _shot("bms_doors")
	main._set_mode("walk")
	cr.bsel = 14
	cr.bms_press("flip")
	await _wait(1.0)
	var any := false
	for id in ControlRoom.REMOTE_DOORS:
		if fl.is_open(id):
			any = true
	_check(not any, "모든 문 닫기")


func v191() -> void:
	var fl: Floors = main.floors
	var cr: ControlRoom = fl.ctrl
	var e: EpsRoom = fl.eps
	var o2 := Floors.O2
	var ob := Floors.OB
	var o3 := ControlRoom.O3
	main._start_walk()
	await _wait(0.5)
	# doors shut again
	main.player.global_position = Vector3(-1.0, 0, 0.5)
	fl.open_door("staff")
	await _wait(1.0)
	var sh: StaticBody3D = fl.doors.staff.shut
	var was_open := fl.is_open("staff") and sh.collision_layer == 16
	main._use("shut:staff")
	await _wait(1.0)
	var blk: StaticBody3D = fl.doors.staff.block
	_check(was_open and not fl.is_open("staff") and sh.collision_layer == 0 and blk.collision_layer != 0, "STAFF 문 열고 다시 닫기")
	_check(fl.unlocked("staff"), "닫은 문 다시 열 수 있음")
	# remote panel
	cr.bsel = 1
	cr.bms_press("flip")
	var off1: bool = not (main.ceil_omni[0] as OmniLight3D).visible
	cr.bms_press("flip")
	_check(off1 and (main.ceil_omni[0] as OmniLight3D).visible, "상황실 제어반으로 1층 조명 끄고 켜기")
	cr.bsel = 11
	cr.bms_press("flip")
	var ring := e.alarm_btn
	cr.bms_press("flip")
	_check(ring and not e.alarm_btn, "상황실 제어반으로 화재 경보 울리고 멈추기")
	cr.bsel = 12
	cr.bms_press("flip")
	var vo := e.valve_open
	cr.bms_press("flip")
	_check(vo and not e.valve_open, "상황실 제어반으로 시험 밸브 열고 닫기")
	_check(ControlRoom.CAMS.size() >= 15, "카메라 15대 이상")
	# shots
	await _cam_shot(o2 + Vector3(-1.4, 1.5, -5.4), o2 + Vector3(-1.9, 2.35, -7.1), "booth_sign", 60.0)
	await _cam_shot(o2 + Vector3(-2.2, 1.25, -7.15), o2 + Vector3(-1.35, 0.95, -7.7), "booth_unit", 70.0)
	await _cam_shot(o2 + Vector3(-1.75, 1.35, -7.15), o2 + Vector3(-1.75, 1.45, -8.3), "booth_back", 70.0)
	await _cam_shot(o2 + Vector3(-1.7, 1.0, -4.5), o2 + Vector3(-2.4, 0.35, -5.02), "bin", 55.0)
	await _cam_shot(ob + Vector3(1.0, 1.5, 0.9), ob + Vector3(2.5, 1.3, -1.2), "b1_rail", 65.0)
	main._go("f3")
	await _wait(1.6)
	await _cam_shot(o3 + Vector3(1.4, 1.5, 1.6), o3 + Vector3(3.4, 1.1, 1.6), "racks", 70.0)
	await _cam_shot(o3 + Vector3(2.7, 1.2, 2.55), o3 + Vector3(3.3, 1.5, 2.6), "rack_nvr", 50.0)
	main._enter_inspect("bms")
	cr.bsel = 3
	cr._redraw_panels()
	await _wait(1.2)
	await _shot("bms")
	main._set_mode("walk")
	main._enter_inspect("cctv")
	for i in [11, 12, 13, 14]:
		cr.select(i)
		await _wait(0.8)
		await _shot("cam_%d" % i)
	main._set_mode("walk")


## 같이 놀기: 가짜 친구(노드 스크립트)가 만든 방에 들어가 캐릭터 · 차례 · 반장을 확인한다.
## 1.11.0: 친구 방 채팅과 음성, 상황실 서버 화면 (로컬 서버와 가짜 친구로).
func mp2(code_file: String) -> void:
	var tg: Together = main.together
	main._start_walk()
	await _wait(0.5)
	Save.data.look = "cat"
	Save.data.nick = "테스트"
	var code := FileAccess.get_file_as_string(code_file).strip_edges()
	tg.start({"t": "join", "c": code, "n": "테스트"})
	var ok := await _until(func() -> bool: return tg.in_room(), 15.0)
	_check(ok and tg.chat_ok and tg.voice_ok, "방 들어가기, 채팅·음성 켜짐")
	_look(Vector3(1.0, 0, 3.6), 0.0, -0.12)
	var fid := tg.leader
	var heard := await _until(func() -> bool: return tg._voices.has(fid), 8.0)
	_check(heard, "친구 목소리 받음")
	_check(tg._lines.size() > 0, "친구 채팅이 기록에 뜸 (%d줄)" % tg._lines.size())
	var txt := ""
	for l in tg._lines:
		txt += (l[2] as Label).text + " | "
	print("LOG: ", txt)
	_check(not txt.contains("시발"), "욕설은 가려짐")
	await _wait(0.4)
	await _shot("mp2_chat")
	tg.toggle_box(true)
	tg._edit.text = "반가워요"
	await _wait(0.3)
	await _shot("mp2_box")
	tg._send_chat()
	var mine := await _until(func() -> bool: return tg._lines.size() >= 2, 5.0)
	_check(mine, "내 채팅도 기록에 뜸")
	main.hud.show_menu("tg_mem:%d" % fid)
	main._pause()
	main.hud.show_menu("tg_mem:%d" % fid)
	await _wait(0.4)
	await _shot("mp2_member")
	main.hud.hide_menu()
	main._unpause()
	# 상황실 서버 화면
	var fl: Floors = main.floors
	fl.ctrl.set_active(true)
	await _wait(3.0)
	await _cam_shot(ControlRoom.O3 + Vector3(1.25, 1.6, 2.3), ControlRoom.O3 + Vector3(1.25, 1.6, 3.47), "mp2_server_tv", 60.0)
	tg.leave()


func mp(code_file: String) -> void:
	var tg: Together = main.together
	main._start_walk()
	await _wait(0.5)
	Save.data.look = "cat"
	Save.data.nick = "테스트"
	var code := FileAccess.get_file_as_string(code_file).strip_edges()
	tg.start({"t": "join", "c": code, "n": "테스트"})
	var ok := await _until(func() -> bool: return tg.in_room(), 15.0)
	_check(ok, "방 들어가기 (%s)" % code)
	_look(Vector3(1.0, 0, 3.6), 0.0, -0.12)
	await _wait(1.6)
	var fid := tg.leader
	var av: Node3D = tg.avatars.get(fid)
	_check(av != null and av.visible, "친구 캐릭터 보임")
	_check(not tg.may_play(main.machines[0]), "친구가 하는 기계는 코인 막힘")
	_check((main.machines[0] as Machine).remote, "친구 집게 따라 움직임")
	await _shot("mp_avatar")
	var ok2 := await _until(func() -> bool: return tg.is_leader(), 8.0)
	_check(ok2 and tg.has_pass() and main._gate("staff"), "반장 넘겨받고 잠긴 곳 통과")
	main._pause()
	main.hud.show_menu("together")
	await _wait(0.4)
	await _shot("mp_menu")
	main.hud.show_menu("tg_mem:%d" % fid)
	await _wait(0.3)
	await _shot("mp_member")
	main.hud.hide_menu()
	tg.leave()


func v181b() -> void:
	var fl: Floors = main.floors
	main._start_walk()
	await _wait(0.5)
	fl.open_door("staff")
	await _wait(1.2)
	await _cam_shot(Vector3(-2.0, 1.45, -0.75), Vector3(-2.5, 1.45, -1.9), "staff_edge", 60.0)
	await _cam_shot(Vector3(-2.15, 1.5, -2.35), Vector3(-2.52, 1.5, -1.55), "staff_edge2", 60.0)
	await _cam_shot(Vector3(-2.0, 0.9, 0.6), Vector3(-2.3, 1.6, -1.6), "staff_low", 64.0)


## 1.14.0: 음식 도감 보상, 계절 · 시간 메뉴, 골목 슈퍼 들어가기, 같이 먹기, 오늘의 할 일, 녹화 다시 보기.
func v1140() -> void:
	var fl: Floors = main.floors
	var o3 := ControlRoom.O3
	main._start_walk()
	await _wait(1.0)
	Save.data.free = false
	Save.data.coins = 60
	_check(Food.ITEMS.size() == 42, "음식 42가지 (%d)" % Food.ITEMS.size())
	_check(Food.sold_at("su_snack").size() == 2 and Food.sold_at("su_ice").size() == 3 and Food.sold_at("cart").size() == 13, "자리마다 메뉴")
	# 계절 · 시간 메뉴
	Food.force_month = 1
	Food.force_hour = 21
	_check(Food.open_now(Food.by_id("food_bungeo")) and not Food.open_now(Food.by_id("food_slush")), "1월: 붕어빵 O · 슬러시 X")
	_check(Food.open_now(Food.by_id("food_udon")) and not Food.open_now(Food.by_id("food_toast")), "밤 9시: 우동 O · 토스트 X")
	Food.force_hour = 7
	_check(Food.open_now(Food.by_id("food_toast")) and not Food.open_now(Food.by_id("food_udon")), "아침 7시: 토스트 O · 우동 X")
	Food.force_month = 7
	var nb := Food.count("food_bungeo")
	main._eat("food_bungeo")
	await _wait(0.2)
	_check(Food.count("food_bungeo") == nb and main.hud.page == "cart", "철 지난 메뉴는 못 삼")
	main._unpause()
	Food.force_month = 12
	Food.force_hour = 21
	fl.refresh_special()
	# 음식 도감 보상
	Save.data.food = {}
	Save.data.drinks = []
	Save.data.food_mile = []
	for id in ["food_odeng", "food_spicy", "food_tteok", "food_sundae"]:
		Food.eat(id)
	var c0 := int(Save.data.coins)
	main._eat("food_gimmari")
	await _wait(0.3)
	_check((Save.data.food_mile as Array).has(5) and int(Save.data.coins) == c0 - 1 + 5, "음식 5가지 보상 코인 5개")
	_check(Save.food_next() == [10, 10], "다음 보상 10가지")
	# 오늘의 할 일
	Save.data.todo = {"day": Save.today(), "ids": ["t_eat", "t_super", "t_dex"], "prog": {}, "all": false}
	fl.refresh_todo()
	var c1 := int(Save.data.coins)
	main._eat("food_soup")
	await _wait(0.2)
	_check(not Save.todo_done("t_eat") and int(Save.data.todo.prog.get("t_eat", 0)) == 1, "할 일: 1/2")
	main._eat("food_soup")
	await _wait(0.2)
	_check(Save.todo_done("t_eat") and int(Save.data.coins) == c1 + Save.TODO_GIFT, "할 일 끝: 코인 3개")
	# 골목 슈퍼: 자동문으로 걸어 들어가기
	main._use("exit")
	await _wait(1.6)
	_look(Vector3(6.95, 0, 6.2), 0.0)
	await _wait(0.4)
	Input.action_press("fwd")
	await _wait(3.0)
	Input.action_release("fwd")
	await _wait(0.5)
	var pz: float = main.player.global_position.z
	_check(pz < 4.2 and main.area == "super", "자동문으로 슈퍼 안에 들어감 (z %.2f, %s)" % [pz, main.area])
	await _wait(1.5)
	_check(fl._su_open < 0.05 and fl._su_block.collision_layer == 8, "들어가면 문이 닫힘")
	var nk := Food.count("food_kimbap")
	main._eat("food_kimbap")
	await _wait(0.3)
	_check(Food.count("food_kimbap") == nk + 1 and Save.todo_done("t_super"), "삼각김밥 사 먹기 · 할 일 끝")
	await _wait(0.25)
	await _shot("hold_food")
	for k in ["su_snack", "su_fridge", "su_case", "su_ramen", "su_ice"]:
		_check(fl.usables.has(k), "슈퍼 자리: " + k)
	# 같이 먹기: 친구가 한턱 쏘면 내 도감에도 들어간다
	var nc := Food.count("food_cone")
	main.together._got_eat(77, "food_cone", true)
	await _wait(0.3)
	_check(Food.count("food_cone") == nc + 1, "친구가 한턱: 콘 아이스크림이 내 도감에")
	_check(main.together.eat_friends() == 0, "방이 없으면 한턱 칸이 없음")
	# 메뉴 화면
	main._pause("su_fridge")
	await _wait(0.6)
	await _shot("menu_fridge")
	main._unpause()
	main._pause("cart")
	await _wait(0.6)
	await _shot("menu_cart")
	main._unpause()
	main._pause("todo")
	await _wait(0.6)
	await _shot("menu_todo")
	main._unpause()
	await _wait(0.3)
	# 모습: 슈퍼 안 · 밖, 문 열림, 포장마차 특별 메뉴 판, 할 일 종이
	for ph in ["night", "day"]:
		fl.phase = ph
		fl.apply_weather()
		await _wait(0.5)
		await _cam_shot(Vector3(6.9, 1.6, 7.8), Vector3(6.95, 1.2, 4.0), "super_" + ph, 66.0)
	fl.super_door_tick([Vector3(6.95, 0, 5.0)], 2.0)
	await _cam_shot(Vector3(6.95, 1.5, 6.6), Vector3(6.95, 1.0, 3.0), "super_door_open", 62.0)
	fl.super_door_tick([], 5.0)
	await _cam_shot(Vector3(7.2, 1.6, 4.3), Vector3(6.6, 1.1, 0.4), "super_in_back", 74.0)
	await _cam_shot(Vector3(7.4, 1.6, 3.9), Vector3(5.2, 1.0, 2.0), "super_in_left", 74.0)
	await _cam_shot(Vector3(6.0, 1.6, 2.6), Vector3(8.7, 1.1, 2.2), "super_in_right", 74.0)
	await _cam_shot(Vector3(6.6, 1.6, 1.3), Vector3(7.0, 1.0, 4.6), "super_in_front", 74.0)
	await _cam_shot(Vector3(7.6, 1.4, 1.9), Vector3(7.6, 1.0, 0.5), "super_fridge", 60.0)
	await _cam_shot(Vector3(7.5, 1.4, 2.05), Vector3(8.7, 1.1, 2.05), "super_case", 60.0)
	await _cam_shot(Vector3(7.2, 1.4, 3.8), Vector3(8.1, 1.0, 3.8), "super_counter", 60.0)
	await _cam_shot(Vector3(5.75, 1.45, 3.6), Vector3(5.6, 1.0, 4.7), "super_bar", 64.0)
	await _cam_shot(Vector3(6.0, 1.4, 2.2), Vector3(5.2, 1.0, 2.2), "super_snacks", 62.0)
	await _cam_shot(Vector3(-0.6, 1.4, 7.4), Vector3(-1.75, 0.6, 8.55), "special_board", 50.0)
	await _cam_shot(Vector3(4.1, 1.25, 2.3), Vector3(4.84, 1.2, 2.3), "todo_paper", 48.0)
	# 녹화 다시 보기
	var rec: Recorder = main.rec
	_check(rec.times.size() > 20, "녹화 %d칸" % rec.times.size())
	main._go("f3")
	await _wait(1.2)
	main._enter_inspect("cctv")
	await _wait(0.8)
	fl.ctrl.press("rec")
	await _wait(0.6)
	_check(fl.ctrl.rp and rec.playing and rec._ghosts.has("me"), "녹화 다시 보기 켜짐 · 녹화 속 내 모습")
	_check((main.cam.cull_mask & Mirror.LAYER_REC) == 0, "녹화 속 모습은 내 눈에 안 보임")
	rec.at = rec.span_start() + 3.0
	rec.speed = 4
	await _wait(1.5)
	await _shot("replay_console")
	var ti := 0
	for i in rec.frames.size():
		if fl.area_of(rec.frames[i][0][2]) == "super":
			ti = i
	rec.at = float(rec.times[ti])
	rec.speed = 0
	await _wait(1.4)
	await _shot("replay_super")
	_check(fl.ctrl.sel == ControlRoom.CAMS.size() - 1, "따라가기: 슈퍼 안 카메라 (%d)" % (fl.ctrl.sel + 1))
	await _cam_shot(o3 + Vector3(2.55, 1.5, -0.4), o3 + Vector3(3.99, 1.5, -0.4), "map_board", 62.0)
	fl.ctrl.press("rec")
	await _wait(0.3)
	_check(not fl.ctrl.rp and not rec.playing, "실시간으로 돌아옴")
	main._set_mode("walk")
	Food.force_month = 0
	Food.force_hour = -1
	main.dex.cat = "food"
	main.dex.open()
	await _wait(1.5)
	await _shot("dex_food")
	main.dex.close_dex()
	await _wait(0.3)


## 1.14.1: 골목 슈퍼 close up: the front (shut and open), the freezer, every shelf, the food you hold.
## 1.14.2: 비상 방송 · 무전기 · 상황실 새 화면 · 정수기 · 주아 글꼴
func v1142() -> void:
	var fl: Floors = main.floors
	var cm: Comms = main.comms
	var tg: Together = main.together
	var o3 := ControlRoom.O3
	main._start_walk()
	await _wait(1.0)
	_check(Mk.font_pen != null and str((Mk.font_pen as FontFile).resource_path).ends_with("Jua-Regular.ttf"), "꾸민 글씨 = 주아")
	_check(Comms.zone_of(o3 + Vector3(0, 0, 0)) == 3 and Comms.zone_of(Floors.O2 + Vector3(0.1, 0, -2.0)) == 2 and Comms.zone_of(Vector3(-38, 0, 0)) == 4, "구역: 3층 · 2층 · 지하")
	_check(Comms.zone_of(Vector3(6.5, 0, 2.5)) == 6 and Comms.zone_of(Vector3(0, 0, 7.0)) == 5 and Comms.zone_of(Vector3(0, 0, 1.0)) == 1, "구역: 슈퍼 · 골목 · 1층")
	_check(fl.ctrl._panel_mats.size() >= 10, "상황실 화면 종류 (%d)" % fl.ctrl._panel_mats.size())
	# 무전기: 충전기에서 들고, 혼자면 상황실이 대답한다
	Save.data["radio"] = false
	cm._radio = false
	cm._slot()
	_check(fl.ctrl.radio_slot.visible, "충전기에 무전기가 꽂혀 있음")
	cm.take_toggle()
	_check(cm.has_radio and not fl.ctrl.radio_slot.visible and bool(Save.data.get("radio", false)), "무전기 들기 → 충전기 칸이 빔")
	main.player.global_position = Vector3(0, 0.1, 2.0)
	await _wait(0.3)
	cm.rd_say(3)
	_check(main.hud.toast_l.text.replace("⁠", "").contains("도와주세요"), "무전 보냄: " + main.hud.toast_l.text.replace("⁠", ""))
	await _wait(2.8)
	_check(main.hud.toast_l.text.replace("⁠", "").contains("상황실"), "상황실이 무전으로 대답: " + main.hud.toast_l.text.replace("⁠", ""))
	cm.rd_hear(0, 2, 5)
	_check(main.hud.toast_l.text.replace("⁠", "").contains("지금 갈게요") and main.hud.toast_l.text.replace("⁠", "").contains("골목"), "다른 사람 무전 들림: " + main.hud.toast_l.text.replace("⁠", ""))
	# 방송: 상황실에서만 나가고, 고른 구역에 있으면 딩동 다음에 글자, 상황실 화면에 방송 중
	cm.pa_zone = 3
	var top: String = str(fl.ctrl._log[0][1])
	cm.pa_say(2)
	_check(main.hud.toast_l.text.replace("⁠", "").contains("상황실에서만") and str(fl.ctrl._log[0][1]) == top, "상황실 밖에서는 방송 안 됨")
	main.player.global_position = o3 + Vector3(-2.6, 0.1, -0.6)
	await _wait(0.3)
	cm.pa_say(2)
	_check(str(cm.pa_now.stage) == "chime", "방송은 띵동댕동부터")
	await _wait(Comms.CHIME_LEN + 0.3)
	_check(str(cm.pa_now.stage) == "talk", "띵동댕동 다음에 안내 말")
	_check(main.hud.toast_l.text.replace("⁠", "").contains("[안내 방송] 분실물"), "상황실 방송이 상황실에 들림: " + main.hud.toast_l.text.replace("⁠", ""))
	_check(float(fl.ctrl._pa_until[3]) > Time.get_ticks_msec() / 1000.0 and float(fl.ctrl._pa_until[2]) < Time.get_ticks_msec() / 1000.0, "상황실 방송 화면: 고른 구역만 방송 중")
	_check(str(fl.ctrl._log[0][1]).begins_with("방송 · 3층 상황실"), "이벤트 기록에 방송: " + str(fl.ctrl._log[0][1]))
	cm.pa_zone = 2
	cm.pa_say(0)
	await _wait(0.3)
	_check(main.hud.toast_l.text.replace("⁠", "").contains("2층에 방송했어요"), "다른 구역 방송은 안내만: " + main.hud.toast_l.text.replace("⁠", ""))
	main.player.global_position = Vector3(0, 0.1, 2.0)
	await _wait(0.3)
	# 같이 놀기에서 받는 목소리: 무전(2)은 무전기가 있을 때만, 방송(3)은 그 구역에 있을 때만
	tg.peers[77] = {"n": "시험", "a": "", "adm": false, "tf": 0, "tc": 0, "pass": false}
	var body := PackedByteArray()
	body.resize(40)
	var pk := PackedByteArray([2, 77, 0, 0, 0, 0, 0, 10])
	pk.append_array(body)
	tg._voice_in(pk)
	_check(tg._far.has("77:2"), "무전 목소리 받음")
	var av := Node3D.new()
	main.add_child(av)
	tg.avatars[77] = av
	av.global_position = Vector3(0, 0.1, 1.0)
	var pk3 := PackedByteArray([3, 77, 0, 0, 0, 4, 0, 0, 10])
	pk3.append_array(body)
	tg._voice_in(pk3)
	_check(not tg._far.has("77:3"), "다른 구역 방송 목소리는 안 들림")
	pk3[5] = 1
	tg._voice_in(pk3)
	_check(not tg._far.has("77:3"), "상황실 밖에서 보낸 방송 목소리는 안 들림")
	av.global_position = o3 + Vector3(-2.6, 0.1, -0.6)
	tg._voice_in(pk3)
	_check(tg._far.has("77:3"), "상황실에서 보낸 내 구역 방송 목소리 들림")
	var lg: String = str(fl.ctrl._log[0][1])
	cm.pa_hear(1, 0, 77)
	_check(str(fl.ctrl._log[0][1]) != lg, "상황실에 있는 사람 방송 받음")
	av.global_position = Vector3(0, 0.1, 1.0)
	lg = str(fl.ctrl._log[0][1])
	cm.pa_hear(1, 0, 77)
	_check(str(fl.ctrl._log[0][1]) == lg, "상황실 밖 사람 방송은 무시")
	tg.avatars.erase(77)
	av.queue_free()
	tg._drop_voice(77)
	tg.peers.erase(77)
	_check(tg._far.is_empty(), "나간 사람 목소리 정리")
	# 랙 · 충전기 앞에서 E
	for yw in [90.0, -90.0]:
		_look(o3 + Vector3(-2.5, 0.05, -0.6), yw, -0.1)
		await _wait(0.4)
		if main.focus == "pa":
			break
	_check(main.focus == "pa", "비상 방송 랙 앞에서 E: " + main.focus)
	for pt in [-0.5, -0.7, -0.9]:
		_look(o3 + Vector3(-2.95, 0.05, 0.44), 90.0, pt)
		await _wait(0.4)
		if main.focus == "radio":
			break
	_check(main.focus == "radio", "무전기 충전기 앞에서 E: " + main.focus)
	for pt in [-0.4, -0.6, -0.8]:
		_look(o3 + Vector3(-2.9, 0.05, 2.55), 90.0, pt)
		await _wait(0.4)
		if main.focus == "water":
			break
	_check(main.focus == "water", "상황실 정수기 앞에서 E: " + main.focus)
	main.player.global_position = Vector3(0, 0.1, 2.0)
	# 메뉴 화면
	main._pause("radio")
	await _wait(0.2)
	_check(main.hud.page == "radio" and main.hud.gear.is_visible_in_tree() and not main.hud.menu_frame.visible, "무전기 화면")
	await _shot("v1142_radio_page")
	main._unpause()
	main._pause("pa")
	await _wait(0.2)
	_check(main.hud.page == "pa" and main.hud.gear.kind == "pa", "비상 방송 화면")
	await _shot("v1142_pa_page")
	main._unpause()
	cm.take_toggle()
	_check(not cm.has_radio and fl.ctrl.radio_slot.visible, "무전기 다시 꽂기")
	await _wait(0.3)


func su_shots() -> void:
	var NOSELF := 0xFFFFF & ~(Mirror.LAYER_SELF | Mirror.LAYER_SELF_TAG | Mirror.LAYER_FP)
	var fl: Floors = main.floors
	main._start_walk()
	fl.phase = "day"
	fl.apply_weather()
	await _wait(1.0)
	await _cam_shot(Vector3(6.95, 1.5, 7.2), Vector3(6.95, 1.2, 4.6), "su_front", 60.0, NOSELF)
	await _cam_shot(Vector3(7.6, 1.3, 6.0), Vector3(6.95, 1.6, 4.8), "su_door_top", 50.0, NOSELF)
	fl.super_door_tick([Vector3(6.95, 0, 5.0)], 2.0)
	await _cam_shot(Vector3(6.95, 1.5, 6.4), Vector3(6.95, 1.2, 4.6), "su_open", 62.0, NOSELF)
	await _cam_shot(Vector3(5.6, 1.35, 6.0), Vector3(5.7, 1.4, 4.8), "su_open_left", 50.0, NOSELF)
	await _cam_shot(Vector3(8.2, 1.35, 6.0), Vector3(8.2, 1.4, 4.8), "su_open_right", 50.0, NOSELF)
	fl.super_door_tick([], 5.0)
	await _cam_shot(Vector3(5.75, 1.45, 5.75), Vector3(5.75, 0.5, 5.2), "su_freezer", 58.0, NOSELF)
	await _cam_shot(Vector3(7.4, 1.0, 6.3), Vector3(8.3, 0.5, 5.3), "su_crates", 58.0, NOSELF)
	await _cam_shot(Vector3(6.0, 1.45, 2.2), Vector3(5.2, 1.0, 2.2), "su_snacks", 58.0, NOSELF)
	await _cam_shot(Vector3(5.6, 1.1, 2.6), Vector3(5.2, 0.6, 1.6), "su_snacks_low", 58.0, NOSELF)
	await _cam_shot(Vector3(5.85, 1.4, 1.5), Vector3(5.85, 1.0, 0.4), "su_ramen", 58.0, NOSELF)
	await _cam_shot(Vector3(5.9, 1.2, 2.3), Vector3(6.55, 0.8, 2.3), "su_island_a", 58.0, NOSELF)
	await _cam_shot(Vector3(7.25, 1.2, 2.3), Vector3(6.55, 0.8, 2.3), "su_island_b", 58.0, NOSELF)
	await _cam_shot(Vector3(6.55, 1.2, 0.95), Vector3(6.55, 0.7, 1.5), "su_endcap", 58.0, NOSELF)
	await _cam_shot(Vector3(7.6, 1.35, 1.7), Vector3(7.6, 1.0, 0.5), "su_fridge", 60.0, NOSELF)
	await _cam_shot(Vector3(8.1, 1.2, 1.6), Vector3(8.0, 1.25, 0.7), "su_fridge_mid", 46.0, NOSELF)
	await _cam_shot(Vector3(7.7, 1.35, 2.05), Vector3(8.7, 1.0, 2.05), "su_case", 58.0, NOSELF)
	await _cam_shot(Vector3(8.0, 1.2, 1.75), Vector3(8.6, 1.0, 2.0), "su_case_near", 44.0, NOSELF)
	await _cam_shot(Vector3(8.05, 1.62, 1.85), Vector3(8.6, 1.42, 2.05), "su_kimbap", 40.0, NOSELF)
	await _cam_shot(Vector3(7.25, 1.3, 3.8), Vector3(8.1, 0.6, 3.8), "su_counter", 58.0, NOSELF)
	await _cam_shot(Vector3(8.0, 1.5, 4.6), Vector3(8.7, 1.0, 3.6), "su_counter_back", 58.0, NOSELF)
	await _cam_shot(Vector3(5.75, 1.45, 3.8), Vector3(5.7, 1.0, 4.6), "su_bar", 58.0, NOSELF)
	await _cam_shot(Vector3(7.3, 1.6, 4.3), Vector3(6.4, 1.0, 0.6), "su_inside", 72.0, NOSELF)
	var c := Camera3D.new()
	c.fov = 72.0
	main.add_child(c)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(6.4, 1.0, 0.6) - Vector3(7.3, 1.6, 4.3), Vector3.UP), Vector3(7.3, 1.6, 4.3))
	c.make_current()
	await _wait(0.6)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(6.95, 1.2, 4.6) - Vector3(6.95, 1.5, 7.2), Vector3.UP), Vector3(6.95, 1.5, 7.2))
	await _wait(0.6)
	var tris2 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("SU_PRIMS inside %d (%d draws) · street %d" % [tris, calls, tris2])
	c.queue_free()
	main.cam.make_current()
	# the food you buy here, three times its size on the street
	var row := Node3D.new()
	main.add_child(row)
	var ids := ["food_chips", "food_cookie", "food_kimbap", "food_ramen", "food_yogurt", "food_milk", "food_icebar", "food_cone", "food_tube", "food_banana", "food_corn"]
	for i in ids.size():
		if not Food.has(str(ids[i])):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = Food.mesh(str(ids[i]))
		mi.position = Vector3(-1.5 + i * 0.3, 0.08, 7.0)
		mi.scale = Vector3.ONE * 2.0
		row.add_child(mi)
	await _cam_shot(Vector3(0.0, 0.7, 8.1), Vector3(0.0, 0.2, 7.0), "su_food", 62.0, NOSELF)
	row.queue_free()


## 1.14.1: 같이 먹기 through a real (local) server: a friend's treat lands in my 음식 도감 once, a second
## treat at once is only shown, my treat reaches the friend, a friend inside 골목 슈퍼 is lit by its lamps.
func mp3(code_file: String) -> void:
	var tg: Together = main.together
	main._start_walk()
	await _wait(0.5)
	Save.data.look = "cat"
	Save.data.nick = "테스트"
	Save.data.coins = 30
	var code := FileAccess.get_file_as_string(code_file).strip_edges()
	var nc := Food.count("food_cone")
	tg.start({"t": "join", "c": code, "n": "테스트"})
	var ok := await _until(func() -> bool: return tg.in_room(), 15.0)
	_check(ok and tg.eat_ok, "방 들어가기, 같이 먹기 켜짐 (ea)")
	_check(tg.eat_friends() == 1, "한턱 낼 친구 1명 (%d)" % tg.eat_friends())
	var got := await _until(func() -> bool: return Food.count("food_cone") > nc, 10.0)
	_check(got, "친구 한턱이 서버를 거쳐 도감에 들어옴")
	await _wait(2.5)
	_check(Food.count("food_cone") == nc + 1, "바로 이어진 두 번째 한턱은 보여 주기만 함 (%d)" % (Food.count("food_cone") - nc))
	var fid := tg.leader
	var inside := await _until(func() -> bool: return tg.avatars.has(fid) and bool((tg.avatars[fid] as Node3D).get_meta("su", false)), 8.0)
	var lit := 0
	var other := 0
	if tg.avatars.has(fid):
		for g in (tg.avatars[fid] as Node).find_children("*", "GeometryInstance3D", true, false):
			if g is Label3D:
				continue
			if (g as GeometryInstance3D).layers == Floors.SU_LIT:
				lit += 1
			else:
				other += 1
	_check(inside and lit > 0 and other == 0, "슈퍼 안 친구는 슈퍼 조명으로 비춤 (%d / %d)" % [lit, other])
	# rewards out of the way first (new food, today's eating task), so only the price shows
	Food.eat("food_kimbap")
	Save.food_miles()
	Save.todo_event("eat", 9)
	Save.todo_event("super", 9)
	var coins := int(Save.data.coins)
	main._eat("food_kimbap", true)
	await _wait(0.5)
	_check(int(Save.data.coins) == coins - 2, "한턱: 삼각김밥 2명 몫 코인 2개 (%d)" % (coins - int(Save.data.coins)))
	var heard := await _until(func() -> bool: return FileAccess.file_exists(code_file + ".eat"), 6.0)
	_check(heard and FileAccess.get_file_as_string(code_file + ".eat").contains("food_kimbap:true"), "내 한턱이 친구에게 감")
	tg.leave()

## 1.26.2: 상황실이 이상을 알고 대답하고 원격으로 끄는지 (ACB · 집수정 · 화장실 비상벨)
func alarm_test() -> void:
	var al: RefCounted = main.comms.alarms()
	var e2: Floors.Eps2 = main.floors.eps2
	print("AL 0 ", al.answer("EPS실 문제 있는거 같아 확인해줘"))
	e2._acb_use()
	await _wait(1.0)
	print("AL watch ", al.watch())
	var a1: String = al.answer("EPS실 문제 있는거 같아 확인해줘")
	print("AL 1 ", a1)
	_check(a1.contains("ACB"), "ACB 이상을 안다")
	print("AL 2 ", al.answer("꺼 줘"))
	await _wait(2.5)
	_check(e2.acb, "ACB 원격 투입")
	e2.level = 90.0
	e2.pump_on = false
	print("AL 3 ", al.answer("집수정 경보 울려"))
	print("AL 4 ", al.answer("응"))
	_check(e2.pump_on, "펌프 원격 운전")
	print("AL 5 ", al.answer("화장실 비상벨 울려?"))
	print("AL 6 ", al.answer("오늘 점심 뭐야"))


## 1.26.2: 게임 전체의 깜빡이는 면. 바로 선 상자끼리 같은 면에 다른 색이 겹치고, 그 면 바로 앞이
## 다른 상자 속(벽 · 바닥에 묻힘)이 아닌 곳만. 가까운 것끼리 묶어 0.5 m 칸마다 한 줄.
func zf_all() -> void:
	var items: Array = []
	for r: Array in Mk.rec:
		if str(r[2]) != "box" or r.size() < 5:
			continue
		var bb: AABB = r[0]
		if absf(bb.get_volume() - float(r[4])) > maxf(1e-7, float(r[4]) * 0.01):
			continue
		items.append(r)
	var grid := {}
	var big: Array = []
	for i in items.size():
		var bb: AABB = items[i][0]
		var c0 := Vector3i((bb.position).floor())
		var c1 := Vector3i((bb.end).floor())
		var n := (c1.x - c0.x + 1) * (c1.y - c0.y + 1) * (c1.z - c0.z + 1)
		if n > 64:
			big.append(i)
			continue
		for x in range(c0.x, c1.x + 1):
			for y in range(c0.y, c1.y + 1):
				for z in range(c0.z, c1.z + 1):
					var key := Vector3i(x, y, z)
					if not grid.has(key):
						grid[key] = []
					(grid[key] as Array).append(i)
	var buried := func(p: Vector3, ia: int, ic: int) -> bool:
		var key := Vector3i(p.floor())
		for j: int in (grid.get(key, []) as Array) + big:
			if j == ia or j == ic:
				continue
			var bb: AABB = items[j][0]
			if bb.grow(0.0002).has_point(p):
				return true
		return false
	var order: Array = range(items.size())
	order.sort_custom(func(p: int, q: int) -> bool: return (items[p][0] as AABB).position.x < (items[q][0] as AABB).position.x)
	var spots := {}
	for oi in order.size():
		var i: int = order[oi]
		var a: AABB = items[i][0]
		var oj := oi + 1
		while oj < order.size() and (items[order[oj]][0] as AABB).position.x <= a.end.x + 0.001:
			var j: int = order[oj]
			oj += 1
			var c: AABB = items[j][0]
			if str(items[i][1]) == str(items[j][1]):
				continue
			for ax in 3:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				var u0 := maxf(a.position[u], c.position[u])
				var u1 := minf(a.end[u], c.end[u])
				var w0 := maxf(a.position[w], c.position[w])
				var w1 := minf(a.end[w], c.end[w])
				if u1 - u0 <= 0.004 or w1 - w0 <= 0.004:
					continue
				for sd in 2:
					var fa: float = a.end[ax] if sd == 1 else a.position[ax]
					var fc: float = c.end[ax] if sd == 1 else c.position[ax]
					if absf(fa - fc) >= 0.0006:
						continue
					var seen := false
					for t: Vector2 in [Vector2(0.5, 0.5), Vector2(0.15, 0.15), Vector2(0.85, 0.15), Vector2(0.15, 0.85), Vector2(0.85, 0.85)]:
						var p := Vector3.ZERO
						p[ax] = fa + (0.003 if sd == 1 else -0.003)
						p[u] = lerpf(u0, u1, t.x)
						p[w] = lerpf(w0, w1, t.y)
						if not buried.call(p, i, j):
							seen = true
							break
					if not seen:
						continue
					var mid := Vector3.ZERO
					mid[ax] = fa
					mid[u] = (u0 + u1) / 2.0
					mid[w] = (w0 + w1) / 2.0
					var key := Vector3i((mid * 2.0).floor())
					var area := (u1 - u0) * (w1 - w0)
					if not spots.has(key) or float(spots[key][0]) < area:
						spots[key] = [area, "ZFA ax%d%s %s  area %.4f  %s %s #%s  x  %s %s #%s" % [ax, "+" if sd == 1 else "-", str(mid.snapped(Vector3.ONE * 0.001)), area, str(a.get_center().snapped(Vector3.ONE * 0.001)), str(a.size.snapped(Vector3.ONE * 0.001)), items[i][1], str(c.get_center().snapped(Vector3.ONE * 0.001)), str(c.size.snapped(Vector3.ONE * 0.001)), items[j][1]]]
	for key in spots:
		print(spots[key][1])
	print("ZFA total %d spots of %d boxes · 자동으로 들인 면 %d (%d ms · 합치기 전체 %d ms)" % [spots.size(), items.size(), Mk.unfight_n, Mk.unfight_us / 1000, Mk.merge_us / 1000])


## 1.14.2: every merged part's world box (Mk.rec, recorded with --ovl) inside [lo, hi]; prints the pairs
## that go into each other (not just touching, and not one hidden whole inside the other).
func ovl_report(lo: Vector3, hi: Vector3) -> int:
	var region := AABB(lo, hi - lo)
	var items: Array = []
	for r in Mk.rec:
		var a: AABB = r[0]
		if region.encloses(a):
			items.append(r)
	return _ovl_pairs(items)


func _ovl_pairs(items: Array, tag := "", zf_only := false) -> int:
	items.sort_custom(func(p, q): return (p[0] as AABB).position.x < (q[0] as AABB).position.x)
	var hits := 0
	var zf := 0
	for i in items.size():
		var a: AABB = items[i][0]
		var j := i + 1
		while j < items.size() and (items[j][0] as AABB).position.x <= a.end.x + 0.001:
			var c: AABB = items[j][0]
			var rb: Array = items[j]
			j += 1
			# two boxes of different colour with a face on the same plane, facing the same way: they flicker
			if str(items[i][2]) == "box" and str(rb[2]) == "box" and str(items[i][1]) != str(rb[1]):
				for ax in 3:
					var u := (ax + 1) % 3
					var w := (ax + 2) % 3
					var ou := minf(a.end[u], c.end[u]) - maxf(a.position[u], c.position[u])
					var ow := minf(a.end[w], c.end[w]) - maxf(a.position[w], c.position[w])
					if ou <= 0.004 or ow <= 0.004:
						continue
					for sd in 2:
						var fa: float = a.end[ax] if sd == 1 else a.position[ax]
						var fc: float = c.end[ax] if sd == 1 else c.position[ax]
						if absf(fa - fc) < 0.0006:
							zf += 1
							print(tag + "ZF ax%d%s %.3f  %s %s #%s  x  %s %s #%s" % [ax, "+" if sd == 1 else "-", fa, str(a.get_center().snapped(Vector3.ONE * 0.001)), str(a.size.snapped(Vector3.ONE * 0.001)), items[i][1], str(c.get_center().snapped(Vector3.ONE * 0.001)), str(c.size.snapped(Vector3.ONE * 0.001)), rb[1]])
			if zf_only or not a.intersects(c):
				continue
			var o := a.intersection(c)
			var deep := true
			for ax in 3:
				var need := maxf(0.0015, minf(0.006, 0.5 * minf(a.size[ax], c.size[ax])))
				if o.size[ax] <= need:
					deep = false
			if not deep or _encl(a, c) or _encl(c, a):
				continue
			hits += 1
			print(tag + "OVL %s %s #%s %s  x  %s %s #%s %s  (in %s)" % [str(a.get_center().snapped(Vector3.ONE * 0.001)), str(a.size.snapped(Vector3.ONE * 0.001)), items[i][1], items[i][2], str(c.get_center().snapped(Vector3.ONE * 0.001)), str(c.size.snapped(Vector3.ONE * 0.001)), rb[1], rb[2], str(o.size.snapped(Vector3.ONE * 0.001))])
	print("OVL total %d of %d parts · ZF %d" % [hits, items.size(), zf])
	return hits


## 1.18.0 (--ovlwc with --ovl): what pokes into a restroom from outside it, and other blockers standing in one.
func ovl_wc() -> void:
	var fl: Floors = main.floors
	var b: Array = fl.get_meta("wc_built")
	var n := 0
	for f in 4:
		var xf := Restroom.xf(f)
		var vol := xf * AABB(Vector3(-0.19, 0.03, -3.24), Vector3(5.38, 2.47, 6.48))
		for k in Mk.rec.size():
			if k >= int(b[0]) and k < int(b[2]):
				continue
			var p: AABB = Mk.rec[k][0]
			if not p.intersects(vol):
				continue
			var o := p.intersection(vol)
			if o.size.x < 0.004 or o.size.y < 0.004 or o.size.z < 0.004:
				continue
			n += 1
			print("WCOVL %s %s %s #%s %s  in %s" % [Restroom.FLOORS[f], str(p.get_center().snapped(Vector3.ONE * 0.001)), str(p.size.snapped(Vector3.ONE * 0.001)), Mk.rec[k][1], Mk.rec[k][2], str(o.size.snapped(Vector3.ONE * 0.001))])
		for k in fl.get_child_count():
			if k >= int(b[1]) and k < int(b[3]):
				continue
			var sb := fl.get_child(k) as StaticBody3D
			if sb == null or sb.collision_layer & 8 == 0:
				continue
			for cs in sb.get_children():
				if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
					var sz := ((cs as CollisionShape3D).shape as BoxShape3D).size
					var ab := (sb.global_transform * (cs as CollisionShape3D).transform) * AABB(-sz / 2.0, sz)
					if ab.intersects(vol) and ab.intersection(vol).get_volume() > 0.0005:
						n += 1
						print("WCBLK %s %s %s" % [Restroom.FLOORS[f], str(ab.get_center().snapped(Vector3.ONE * 0.01)), str(ab.size.snapped(Vector3.ONE * 0.01))])
	_check(n == 0, "화장실에 들어온 다른 것 %d개" % n)
	# the restroom's own parts against each other: its shared rooms built again on their own, then what each floor adds
	var wc: Restroom = fl.wc
	for q in 12:
		var job := ["%s_%s" % ["foyer" if q > 7 else ["inside_m", "inside_w"][q % 2], Restroom.FLOORS[q - 8 if q > 7 else q / 2]]]
		var at := Mk.rec.size()
		var nb := Node3D.new()
		if q < 8:
			wc._inside(nb, q / 2, q % 2)
		else:
			wc._foyer(nb, q - 8)
		Mk.merge(nb)
		nb.free()
		var own := Mk.rec.slice(at)
		var hits := _ovl_pairs(own, "WC_%s " % job[0])
		print("WCSELF %s %d" % [job[0], hits])
	var placed: Array = []
	for k in range(int(b[0]), int(b[2])):
		var p: AABB = Mk.rec[k][0]
		if Restroom.floor_at(p.get_center()) == 0:
			placed.append(Mk.rec[k])
	print("WCSELF placed %d" % _ovl_pairs(placed, "WC_placed "))


func before() -> void:
	main._start_walk()
	await _wait(1.0)
	for c in [[Vector3(1.5, 1.6, 1.6), Vector3(-4.5, 1.3, 0.6), "1f_west"], [Vector3(-1.5, 1.7, 2.6), Vector3(-4.5, 1.3, 0.3), "1f_west2"], [Vector3(41.6, 1.6, 0.6), Vector3(37.3, 1.2, -1.2), "2f_west"], [Vector3(39.0, 1.6, -3.4), Vector3(37.4, 1.4, -6.4), "2f_play_west"],
			[Vector3(80.0, 1.7, 0.6), Vector3(81.6, 1.4, 3.5), "3f_front"], [Vector3(80.0, 1.7, 0.6), Vector3(77.0, 1.4, 3.5), "3f_front2"], [Vector3(80.0, 1.7, 1.0), Vector3(76.0, 1.4, 0.0), "3f_west"], [Vector3(81.5, 1.7, 1.2), Vector3(84.0, 1.4, 0.6), "3f_east"],
			[Vector3(-39.8, 1.6, 0.9), Vector3(-38.4, 1.3, -2.2), "b1_north"], [Vector3(-40.5, 1.6, -0.6), Vector3(-42.0, 1.6, 2.2), "b1_south"], [Vector3(-35.6, 1.6, -0.2), Vector3(-34.9, 1.9, 1.3), "eps_wall"], [Vector3(-1.5, 1.6, -1.3), Vector3(-2.3, 0.2, -3.2), "corr_down"], [Vector3(-0.42, 1.6, -1.4), Vector3(-0.42, 1.3, -3.2), "corr_up"], [Vector3(2.0, 1.7, 2.8), Vector3(4.5, 1.5, 0.0), "1f_east"], [Vector3(0.0, 1.7, 0.4), Vector3(-0.5, 1.5, 4.5), "1f_front"], [Vector3(0.0, 1.7, 2.6), Vector3(-0.5, 1.7, -1.1), "1f_back"]]:
		await _cam_shot(c[0], c[1], c[2], 74.0)


## 1.17.0 (--wc): the restrooms, the two flights of stairs, the fans on the walls.
func wc_shots() -> void:
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	for id in ["staff", "up", "down"]:
		fl.open_door(id, true)
	fl.eps_open(true)
	var L := func(f: int, v: Vector3) -> Vector3: return Restroom.xf(f) * v
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	var ob := Floors.OB
	var shots := [[Vector3(-2.6, 1.6, 1.2), Vector3(-4.6, 1.3, -0.6), "1f_door"], [L.call(0, Vector3(0.25, 1.55, 0.0)), L.call(0, Vector3(1.3, 1.45, 0.0)), "1f_foyer"],
		[L.call(0, Vector3(1.6, 1.6, 0.9)), L.call(0, Vector3(5.0, 1.1, 1.6)), "men"], [L.call(0, Vector3(4.7, 1.6, 1.0)), L.call(0, Vector3(1.8, 0.9, 2.7)), "men_back"],
		[L.call(0, Vector3(1.6, 1.6, -1.0)), L.call(0, Vector3(5.0, 1.1, -1.4)), "women"], [L.call(0, Vector3(4.7, 1.6, -1.3)), L.call(0, Vector3(1.6, 0.9, -2.4)), "women_back"],
		[L.call(0, Vector3(3.2, 1.45, -1.9)), L.call(0, Vector3(3.2, 0.55, -3.05)), "stall"], [L.call(0, Vector3(3.25, 1.55, -1.5)), L.call(0, Vector3(3.25, 1.05, 0.0)), "vanity"],
		[L.call(2, Vector3(3.2, 1.3, 1.9)), L.call(2, Vector3(3.2, 2.5, 1.28)), "3f_vent"],
		[o2 + Vector3(1.2, 1.6, 0.8), o2 + Vector3(-2.65, 1.3, -1.4), "2f_door"], [o3 + Vector3(-1.0, 1.7, 0.6), o3 + Vector3(-4.05, 1.3, 2.7), "3f_door"],
		[o3 + Vector3(1.6, 1.5, -0.4), o3 + Vector3(3.95, 1.2, -0.45), "3f_water"], [ob + Vector3(1.4, 1.6, 1.4), ob + Vector3(1.4, 1.2, -2.3), "b1_door"],
		[L.call(3, Vector3(0.25, 1.55, 0.0)), L.call(3, Vector3(1.3, 1.45, 0.0)), "b1_foyer"],
		[Vector3(-1.5, 1.6, -1.35), Vector3(-2.3, 0.2, -3.2), "corr_down"], [Vector3(-2.3, 0.0, -2.2), Vector3(-2.3, -1.5, -3.6), "corr_down2"], [Vector3(-0.42, 1.6, -1.3), Vector3(-0.42, 1.4, -3.2), "corr_up"],
		[o2 + Vector3(2.2, 1.6, 0.4), o2 + Vector3(2.2, 0.4, -2.2), "f2_down"],
		[Vector3(2.6, 1.6, 1.9), Vector3(4.85, 2.3, 2.95), "fan_1f"], [o2 + Vector3(-0.6, 1.6, 0.6), o2 + Vector3(-1.62, 2.2, 2.4), "fan_2f"], [o2 + Vector3(0.6, 1.6, -4.6), o2 + Vector3(1.4, 2.2, -2.5), "fan_play"],
		[ob + Vector3(-1.0, 1.6, 0.4), ob + Vector3(-2.3, 2.1, 2.2), "fan_b1"], [ob + Vector3(3.7, 1.6, 0.4), ob + Vector3(5.1, 2.1, 1.25), "fan_eps"]]
	for c in shots:
		await _cam_shot(c[0], c[1], c[2], 74.0)
	var wc := fl.wc
	print("WC fans ", [wc.fan(0), wc.fan(1)], " screen ", wc.who_in(0), " / ", wc.title(5))


## What stands where, seen from above (--plan): one letter per 0.2 m, from knee to head height.
func plan() -> void:
	for rg in [["1F", Vector2(-9.0, -10.0), Vector2(9.0, 5.0)], ["2F", Vector2(33.0, -12.0), Vector2(47.0, 4.0)], ["B1", Vector2(-50.0, -7.0), Vector2(-31.0, 6.0)], ["3F", Vector2(73.0, -7.0), Vector2(87.0, 8.0)]]:
		var lo: Vector2 = rg[1]
		var hi: Vector2 = rg[2]
		var nx := int((hi.x - lo.x) / 0.2)
		var nz := int((hi.y - lo.y) / 0.2)
		var g := PackedInt32Array()
		g.resize(nx * nz)
		_plan_of(main, AABB(Vector3(lo.x, 0.25, lo.y), Vector3(hi.x - lo.x, 2.15, hi.y - lo.y)), g, nx, nz)
		print("PLAN ", rg[0], " x from ", lo.x)
		for j in nz:
			var s := ""
			for i in nx:
				var v := g[j * nx + i]
				s += "." if v == 0 else ("+" if v < 4 else "#")
			print("PLAN %6.1f %s" % [lo.y + j * 0.2, s])


func _plan_of(nd: Node, box: AABB, g: PackedInt32Array, nx: int, nz: int) -> void:
	if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
		var mi := nd as MeshInstance3D
		if (mi.global_transform * mi.get_aabb()).intersects(box):
			var f := mi.mesh.get_faces()
			for k in range(0, f.size() - 2, 3):
				var a := AABB(mi.global_transform * f[k], Vector3.ZERO).expand(mi.global_transform * f[k + 1]).expand(mi.global_transform * f[k + 2])
				if a.end.y < box.position.y or a.position.y > box.end.y or a.size.y > 9.0:
					continue
				for i in range(maxi(0, floori((a.position.x - box.position.x) / 0.2)), mini(nx, floori((a.end.x - box.position.x) / 0.2) + 1)):
					for j in range(maxi(0, floori((a.position.z - box.position.z) / 0.2)), mini(nz, floori((a.end.z - box.position.z) / 0.2) + 1)):
						g[j * nx + i] += 1
	for c in nd.get_children():
		_plan_of(c, box, g, nx, nz)


func _encl(a: AABB, c: AABB) -> bool:
	return a.grow(0.002).encloses(c)


## 1.14.2: the 상황실 screens, from the door, close up, at the consoles and from the console seat.
func f3_shots() -> void:
	var o3 := ControlRoom.O3
	var fl: Floors = main.floors
	main._start_walk()
	await _wait(0.5)
	fl.ctrl.set_active(true)
	main.player.global_position = o3 + Vector3(0, 0, 0.6)
	await _wait(2.0)
	await _cam_shot(o3 + Vector3(-3.0, 1.65, 2.9), o3 + Vector3(0.2, 1.5, -3.1), "f3_room", 70.0)
	await _cam_shot(o3 + Vector3(0, 1.6, -1.4), o3 + Vector3(0, 1.65, -3.3), "f3_wall_mid", 66.0)
	await _cam_shot(o3 + Vector3(-1.2, 1.6, -1.6), o3 + Vector3(-1.75, 1.65, -3.2), "f3_wall_left", 60.0)
	await _cam_shot(o3 + Vector3(1.2, 1.6, -1.6), o3 + Vector3(1.75, 1.65, -3.2), "f3_wall_right", 60.0)
	await _cam_shot(o3 + Vector3(-0.3, 1.3, -1.9), o3 + Vector3(-0.44, 1.2, -3.3), "f3_wall_close", 50.0)
	await _cam_shot(o3 + Vector3(0, 1.3, 0.1), o3 + Vector3(0, 1.17, -0.9), "f3_desk_main", 66.0)
	await _cam_shot(o3 + Vector3(-1.6, 1.3, 0.2), o3 + Vector3(-1.66, 1.17, -0.8), "f3_desk_left", 66.0)
	await _cam_shot(o3 + Vector3(0.85, 1.3, 2.45), o3 + Vector3(0.85, 1.17, 1.4), "f3_desk_bms", 66.0)
	await _cam_shot(o3 + Vector3(-0.85, 1.3, 2.45), o3 + Vector3(-0.85, 1.17, 1.4), "f3_desk_back", 66.0)
	await _cam_shot(o3 + Vector3(1.5, 1.6, 2.2), o3 + Vector3(3.6, 1.6, 3.4), "f3_tv", 66.0)
	await _cam_shot(o3 + Vector3(2.4, 1.5, 0.0), o3 + Vector3(3.99, 1.5, -0.4), "f3_map", 60.0)
	await _cam_shot(o3 + Vector3(-0.15, 1.6, 2.3), o3 + Vector3(-0.15, 1.6, 3.5), "f3_credits", 60.0)
	await _cam_shot(o3 + Vector3(0.4, 1.6, -1.2), o3 + Vector3(0.4, 1.5, 3.5), "f3_front_wall", 70.0)
	fl.eps_open()
	await _wait(0.6)
	await _cam_shot(Floors.OB + Vector3(3.66, 1.5, -0.12), Floors.OB + Vector3(3.66, 1.5, -0.45), "eps_fire_form", 60.0)
	await _cam_shot(Floors.OB + Vector3(3.74, 1.58, -0.3), Floors.OB + Vector3(3.74, 1.58, -0.45), "eps_fire_sign", 40.0)
	await _cam_shot(Vector3(8.15, 0.9, 6.9), Vector3(8.15, 0.35, 5.5), "su_cones", 55.0)
	await _cam_shot(Vector3(6.95, 1.5, 7.6), Vector3(6.95, 1.1, 4.8), "su_entrance", 60.0)
	await _cam_shot(Vector3(5.42, 1.38, 3.95), Vector3(5.45, 1.28, 4.5), "su_ramen_cooker", 60.0)
	await _cam_shot(Vector3(5.75, 1.25, 6.15), Vector3(5.75, 0.55, 5.2), "su_freezer_front", 55.0)
	await _cam_shot(Vector3(6.7, 1.1, 5.25), Vector3(5.9, 0.45, 5.2), "su_freezer_side", 55.0)
	await _cam_shot(Vector3(8.3, 1.5, 5.85), Vector3(8.3, 0.3, 5.1), "su_crates_close", 55.0)
	await _cam_shot(Floors.O2 + Vector3(0.12, 1.2, -1.2), Floors.O2 + Vector3(0.12, 0.75, -2.2), "f2_purifier", 55.0)
	await _cam_shot(o3 + Vector3(-1.3, 1.6, -0.8), o3 + Vector3(-3.15, 1.7, -2.2), "f3_wing_left", 62.0)
	await _cam_shot(o3 + Vector3(1.3, 1.6, -0.8), o3 + Vector3(3.15, 1.7, -2.2), "f3_wing_right", 62.0)
	await _cam_shot(o3 + Vector3(-2.1, 1.4, -0.4), o3 + Vector3(-3.2, 1.3, -0.6), "f3_pa_rack", 60.0)
	await _cam_shot(o3 + Vector3(-2.6, 1.35, 0.3), o3 + Vector3(-3.7, 0.85, 0.2), "f3_cabinet", 60.0)
	await _cam_shot(o3 + Vector3(-2.7, 1.25, 2.3), o3 + Vector3(-3.75, 0.75, 2.55), "f3_purifier", 60.0)
	await _cam_shot(o3 + Vector3(1.6, 1.6, 0.5), o3 + Vector3(3.84, 1.1, -1.1), "f3_aircon", 60.0)
	await _cam_shot(o3 + Vector3(0, 1.7, 2.9), o3 + Vector3(0, 1.4, -3.0), "f3_room_back", 78.0)
	await _cam_shot(Vector3(0.05, 1.7, 1.2), Vector3(0.05, 2.3, -1.04), "font_sign_in", 60.0)
	await _cam_shot(Vector3(0.9, 1.7, 7.6), Vector3(0.9, 2.5, 4.74), "font_sign_out", 60.0)
	await _cam_shot(Floors.O2 + Vector3(-0.6, 1.6, -0.6), Floors.O2 + Vector3(-0.6, 2.1, -2.386), "font_f2", 60.0)
	await _cam_shot(Floors.O2 + Vector3(0.05, 1.7, -6.6), Floors.O2 + Vector3(0.05, 2.4, -8.428), "font_prize", 60.0)
	# walking: the real camera, a few seconds apart
	_look(o3 + Vector3(0, 0, 1.2), 0.0, -0.02)
	await _wait(1.0)
	await _shot("f3_walk_a")
	await _wait(1.3)
	await _shot("f3_walk_b")
	_look(o3 + Vector3(0, 0, 0.35), 0.0)
	main._enter_inspect("cctv")
	await _wait(1.6)
	await _shot("f3_console")
	fl.ctrl.select(18)
	await _wait(1.0)
	await _shot("f3_console_super")
	fl.ctrl.select(15)
	await _wait(1.0)
	await _shot("f3_console_superfront")
	main._set_mode("walk")
	await _wait(0.4)


## 1.14.3: 무전기 · 방송 화면, 안내 방송 목소리, 상황실 에어컨 자리, 쉼터 자판기와 분리수거함.
## Prints the meshes outside the super layer that reach into a box (to find what pokes in).
func _probe(nd: Node, box: AABB, all := false) -> void:
	if nd is MeshInstance3D:
		var mi := nd as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		if bb.intersects(box) and (all or mi.layers != Floors.SU_LAYER):
			print("PROBE ", mi.get_path(), " ", bb, " layers ", mi.layers)
	for c in nd.get_children():
		_probe(c, box, all)


func v1143() -> void:
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	main._start_walk()
	await _wait(1.0)
	# 간식 자판기: 사진 아홉 장, 과자 사기, 코인이 모자랄 때
	Save.data.coins = 5
	main._pause("vend")
	await _wait(0.8)
	var cards: Array = []  # the photos on the cards, without the large one at the right
	for b in main.hud.sheet.cards:
		cards.append_array((b as Node).find_children("*", "TextureRect", true, false))
	await _until(func() -> bool: return cards.all(func(t: TextureRect) -> bool: return t.texture != null), 6.0)
	_check(cards.size() == 9 and cards.all(func(t: TextureRect) -> bool: return t.texture != null), "간식 자판기 사진 %d장" % cards.size())
	main.hud.act.emit("snack:food_chips")
	await _wait(0.8)
	_check(int(Save.data.coins) == 4 and Food.count("food_chips") == 1 and not get_tree().paused, "감자칩 사기")
	Save.data.coins = 0
	main._pause("vend")
	main.hud.act.emit("snack:food_kimbap")
	_check(get_tree().paused and Food.count("food_kimbap") == 0, "코인이 모자라면 안 사짐")
	main._unpause()
	await _wait(2.5)
	_check(not main.floors.up.vend_out.visible and absf(main.floors.up.vend_flap.rotation_degrees.x) < 1.0, "자판기 문이 다시 닫힘")
	# 무전기는 보낸 뒤에도 열려 있고 대답이 화면에 남는다, 방송은 장비에서 멈출 수 있다
	var cm: Comms = main.comms
	main.player.global_position = o3 + Vector3(-2.6, 0.1, -0.6)
	cm._radio = true
	main._pause("radio")
	main.hud.gear._press("call:1")
	await _wait(2.8)
	_check(get_tree().paused and cm.rd_log.size() >= 2 and str(cm.rd_log[-1][0]) == "상황실", "무전기 화면에 대답이 남음")
	main.hud.gear._press("close")
	_check(not get_tree().paused and not main.hud.gear.visible, "무전기 내려놓기")
	main._pause("pa")
	main.hud.gear._press("zone:0")
	main.hud.gear._press("msg:5")
	main.hud.gear._press("start")
	await _wait(0.3)
	_check(int(cm.pa_now.get("i", -1)) == 5 and int(cm.pa_now.get("z", -1)) == 0, "전체 구역에 대피 훈련 방송")
	main.hud.gear._press("start")
	_check(cm.pa_now.is_empty(), "방송 멈춤")
	main.hud.gear._press("close")
	cm._radio = false
	# vents: the round ones under the ducts on 1F and 2F, the square ones in 상황실, 슈퍼 and 세탁소
	await _cam_shot(Vector3(1.5, 1.6, 3.1), Vector3(2.0, 2.52, 3.75), "vent_1f", 45.0)
	await _cam_shot(o2 + Vector3(-1.6, 1.6, 0.6), o2 + Vector3(-2.2, 2.42, 1.2), "vent_2f", 45.0)
	await _cam_shot(o3 + Vector3(0.5, 1.9, 0.3), o3 + Vector3(0, 2.97, 1.0), "vent_f3", 45.0)
	await _cam_shot(o2 + Vector3(-0.2, 2.3, 0.9), o2 + Vector3(-1.3, 0.4, -2.2), "lounge_high", 80.0)
	await _cam_shot(o2 + Vector3(-0.8, 1.6, 0.4), o2 + Vector3(-3.6, 1.0, -2.3), "lounge_left", 75.0)
	await _cam_shot(Vector3(-0.95, 1.7, 7.6), Vector3(-0.95, 0.8, 5.0), "alley_vend", 75.0)
	await _cam_shot(o3 + Vector3(1.6, 1.6, 0.5), o3 + Vector3(3.84, 1.1, -1.1), "f3_aircon", 60.0)
	await _cam_shot(o3 + Vector3(0.2, 1.7, 1.0), o3 + Vector3(3.6, 0.8, -2.6), "f3_back_right", 75.0)
	await _cam_shot(o3 + Vector3(0.5, 1.7, 0.6), o3 + Vector3(-2.2, 0.8, 3.3), "f3_front_left", 75.0)
	await _cam_shot(Vector3(7.2, 1.55, 3.5), Vector3(8.1, 1.0, 3.8), "su_counter", 70.0)
	await _cam_shot(Vector3(7.75, 1.2, 3.0), Vector3(7.85, 0.6, 3.8), "su_counter_front", 60.0)
	await _cam_shot(Vector3(6.55, 1.0, 3.7), Vector3(6.55, 0.4, 3.13), "su_1plus1", 55.0, 0, 0.7)
	await _cam_shot(Vector3(6.6, 1.7, 5.4), Vector3(6.95, 0.08, 4.6), "su_door_sill", 70.0, 0, 0.7)
	await _cam_shot(Vector3(6.95, 1.2, 3.9), Vector3(6.95, 0.08, 4.8), "su_door_sill_in", 70.0, 0, 0.7)
	await _cam_shot(Vector3(6.0, 1.5, 3.4), Vector3(5.2, 1.0, 2.6), "su_snacks", 60.0)
	await _cam_shot(Vector3(6.6, 1.5, 2.2), Vector3(5.8, 1.0, -0.6), "su_to_eat", 70.0)
	await _cam_shot(Vector3(6.0, 1.5, 0.2), Vector3(7.2, 0.9, -1.4), "su_eat_back", 75.0)
	await _cam_shot(Vector3(5.9, 1.5, -0.3), Vector3(8.6, 0.8, 0.0), "su_eat_table", 75.0)
	await _cam_shot(Vector3(7.4, 1.4, -0.4), Vector3(5.3, 1.0, -0.6), "su_eat_left", 75.0)
	await _cam_shot(Vector3(7.0, 1.3, 2.4), Vector3(8.0, 0.6, 3.1), "su_counter_corner", 60.0)
	await _cam_shot(Vector3(2.6, 1.7, 7.6), Vector3(0.5, 5.0, 4.8), "shop_upper", 80.0)
	await _cam_shot(Vector3(5.0, 1.5, 7.0), Vector3(6.3, 1.3, 9.6), "across_tolet", 70.0)
	await _cam_shot(Vector3(-3.0, 1.6, 6.0), Vector3(-6.0, 4.0, 9.6), "across_left", 80.0)
	await _cam_shot(Vector3(-5.0, 1.7, 7.2), Vector3(-7.3, 2.5, 9.1), "alley_mirror", 70.0)
	await _cam_shot(Vector3(-6.3, 2.3, 8.3), Vector3(-7.32, 2.55, 9.12), "mirror_close", 60.0)
	await _cam_shot(Vector3(-5.3, 1.6, 4.2), Vector3(-7.4, 1.0, 1.8), "laundry_in", 75.0)
	await _cam_shot(Vector3(-7.3, 1.6, 4.0), Vector3(-5.2, 1.0, 2.2), "laundry_in2", 75.0)
	await _cam_shot(Vector3(-2.0, 1.6, 6.5), Vector3(2.5, 4.5, 9.6), "across_upper", 80.0)
	await _cam_shot(Vector3(-4.6, 1.6, 7.6), Vector3(-6.4, 2.0, 4.7), "laundry_front", 70.0)


## 1.14.4: where the player fits in the alley (--walkmap): '.' free, '#' blocked, each cell 0.1 m; then
## walks along the shop fronts and says where it got held up.
func walkmap() -> void:
	main._start_walk()
	await _wait(1.0)
	var sp := main.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 1.6
	q.shape = cap
	q.collision_mask = 8
	for zi in range(46, 96, 1):
		var row := ""
		for xi in range(-76, 86, 1):
			q.transform = Transform3D(Basis.IDENTITY, Vector3(xi * 0.1, 0.8, zi * 0.1))
			row += "." if sp.intersect_shape(q, 1).is_empty() else "#"
		print("MAP %.1f %s" % [zi * 0.1, row])
	for z0 in [5.1, 5.3, 5.5, 5.7, 5.9, 6.1]:
		for dirx in [1.0, -1.0]:
			_look(Vector3(1.2 if dirx > 0.0 else 7.6, 0, z0), -90.0 if dirx > 0.0 else 90.0)
			await _wait(0.2)
			Input.action_press("fwd")
			var held := 0.0
			var at := Vector3.ZERO
			for k in 360:
				var was: Vector3 = main.player.global_position
				await get_tree().physics_frame
				if main.player.global_position.distance_to(was) < 0.004 and k > 20:
					held += 1.0 / 60.0
					at = main.player.global_position
				if absf(main.player.global_position.x - (7.6 if dirx > 0.0 else 1.2)) < 0.15:
					break
			Input.action_release("fwd")
			print("WALK z %.1f dir %d: held %.1f s at (%.2f, %.2f), ended (%.2f, %.2f)" % [z0, int(dirx), held, at.x, at.z, main.player.global_position.x, main.player.global_position.z])


## 1.14.4: walking the pavement past the freezer, behind the 슈퍼's counter, the photo menus, flying (--v1144).
func v1144() -> void:
	main._start_walk()
	await _wait(1.0)
	Save.data.coins = 15
	main.floors.force_weather = "clear"
	main.floors.weather = "clear"
	var walk := func(from: Vector3, to: Vector3, secs: float) -> bool:
		main.player.global_position = from
		main.yaw = atan2(-(to.x - from.x), -(to.z - from.z))
		await _wait(0.15)
		Input.action_press("fwd")
		var t := 0.0
		while t < secs and Vector2(main.player.global_position.x - to.x, main.player.global_position.z - to.z).length() > 0.25:
			main.yaw = atan2(-(to.x - main.player.global_position.x), -(to.z - main.player.global_position.z))
			await get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("fwd")
		var ok: bool = t < secs
		if not ok:
			print("  stopped at ", main.player.global_position)
		return ok
	# the pavement edge by the drain used to have an unseen wall at x 4.95 and one at x -4.65
	_check(await walk.call(Vector3(3.2, 0, 5.75), Vector3(7.3, 0, 5.75), 6.0), "냉동고 앞 하수구 쪽 인도를 걸어서 지나감")
	_check(await walk.call(Vector3(7.3, 0, 5.75), Vector3(3.2, 0, 5.75), 6.0), "반대쪽으로도 지나감")
	_check(await walk.call(Vector3(-4.0, 0, 5.8), Vector3(-5.5, 0, 5.8), 4.0), "세탁소 쪽 인도도 이어짐")
	_check(await walk.call(Vector3(4.65, 0, 6.1), Vector3(4.75, 0, 5.2), 4.0), "쓰레기통과 냉동고 사이로 들어감")
	_check(await walk.call(Vector3(4.75, 0, 5.2), Vector3(4.9, 0, 6.2), 4.0), "그 사이에서 나옴")
	# into the super and round the end of the counter
	_check(await walk.call(Vector3(6.95, 0, 5.6), Vector3(7.1, 0, 3.4), 6.0), "슈퍼로 들어감")
	_check(await walk.call(Vector3(7.1, 0, 3.4), Vector3(7.35, 0, 2.75), 4.0), "계산대 끝까지")
	_check(await walk.call(Vector3(7.35, 0, 2.75), Vector3(8.1, 0, 2.72), 4.0), "계산대 끝을 돎")
	_check(await walk.call(Vector3(8.1, 0, 2.72), Vector3(8.42, 0, 3.9), 5.0), "계산대 안쪽에 섬")
	await _shot("behind_till")
	_check(await walk.call(Vector3(8.42, 0, 3.9), Vector3(7.5, 0, 2.7), 6.0), "계산대에서 나옴")
	_check(await walk.call(Vector3(6.0, 0, -0.5), Vector3(8.4, 0, -0.5), 6.0), "싱크대와 쓰레기통 앞을 걸어서 지나감")
	await _shot("by_bins")
	# every food menu with photos
	Food.force_month = 12
	Food.force_hour = 21
	for pg in Hud.FOOD_PAGES:
		main._pause(pg)
		await _wait(0.2)
		var n_open := 0
		for it in Food.sold_at(pg):
			if Food.open_now(it):
				n_open += 1
		var cards: Array = []
		for b in main.hud.sheet.find_children("*", "Button", true, false):
			if str(b.get_meta("action", "")).begins_with("eat:"):
				cards.append(b)
		var ready := 0
		for k in 60:
			ready = 0
			for b in cards:
				for tr in b.find_children("*", "TextureRect", true, false):
					if (tr as TextureRect).texture != null:
						ready += 1
			if ready == cards.size():
				break
			await _wait(0.2)
		_check(cards.size() == n_open and ready == n_open and n_open > 0, "%s: 사진 카드 %d / %d장" % [pg, ready, n_open])
		await _wait(0.4)
		await _shot("menu_" + pg)
		main._unpause()
		await _wait(0.3)
	var before := Food.count("food_icebar")
	main.player.global_position = Vector3(5.75, 0, 6.0)
	main._pause("su_ice")
	await _wait(1.0)
	_check(absf((main.floors._ice_lids[1] as Node3D).position.x - 5.55) < 0.02, "아이스크림 고를 때 냉동고 뚜껑이 열림")
	main._on_act("eat:food_icebar")
	await _wait(1.2)
	_check(Food.count("food_icebar") == before + 1, "사진 카드로 아이스크림을 사 먹음")
	_check(absf((main.floors._ice_lids[1] as Node3D).position.x - 5.99) < 0.02, "사고 나면 뚜껑이 닫힘")
	Food.force_month = 0
	Food.force_hour = -1
	# flying: nobody but the 운영자
	main.set("flying", false)
	main.player.global_position = Vector3(1.0, 0, 7.2)
	var tap := func() -> void:
		for k in 2:
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_SPACE
			ev.keycode = KEY_SPACE
			ev.pressed = true
			main._walk_input(ev)
			await _wait(0.1)
	if not Save.is_admin():
		await tap.call()
		_check(not main.flying, "보통 계정은 스페이스 두 번에도 날지 않음")
	main.fly_test = true
	await tap.call()
	_check(main.flying, "운영자: 스페이스 두 번에 날기 시작")
	Input.action_press("drop")
	await _wait(3.0)
	Input.action_release("drop")
	await _wait(0.4)
	var hy: float = main.player.global_position.y
	_check(hy > 3.0 and hy < 4.5, "스페이스를 누르고 있으면 올라가고 지붕 아래에서 멈춤 (%.2f)" % hy)
	main.pitch = -0.5
	main.yaw = 1.2
	await _wait(0.3)
	await _shot("flying")
	# cannot push through the house fronts up there
	main.yaw = 0.0
	Input.action_press("fwd")
	await _wait(2.0)
	Input.action_release("fwd")
	_check(main.player.global_position.z > 5.2, "공중에서 건물 벽을 뚫지 않음 (z %.2f)" % main.player.global_position.z)
	await tap.call()
	await _wait(2.0)
	_check(not main.flying and main.player.global_position.y < 0.01, "다시 두 번 누르면 땅으로 내려옴")
	main.fly_test = false


## 1.15: the twelve weathers and their controller, the phones, the stools, the loudness (--v115 [--only=wx|tel|sit|pa|shots]).
func v115(only: String) -> void:
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	var cm: Comms = main.comms
	var tel: Tel = main.tel
	var o3 := ControlRoom.O3
	if only == "" or "wx" in only.split(","):
		main.player.global_position = Vector3(2.4, 0, 6.6)
		main.yaw = 0.9
		await _wait(0.6)
		_check(main.area == "street", "골목에 섬")
		for k in Wx.KINDS:
			fl.pick_weather(k)
			await _wait(0.2)
			var r: GPUParticles3D = fl.fx_rain[0]
			var s: GPUParticles3D = fl.fx_snow[0]
			var ok: bool = fl.weather == k and r.emitting == (Wx.num(k, "rain") > 0.0) and s.emitting == (Wx.num(k, "snow") > 0.0)
			ok = ok and (fl.puddles[0] as Node3D).visible == Wx.has(k, "wet") and (fl.snow_cover[0] as Node3D).visible == Wx.has(k, "white")
			ok = ok and main.env.fog_enabled == (Wx.num(k, "fog") > 0.0) and Sfx.rain.playing == (Wx.num(k, "rain") > 0.0) and Sfx.wind.playing == (Wx.num(k, "wind") >= 0.5)
			_check(ok, "날씨 %s: 비·눈·웅덩이·안개·소리" % Wx.title(k))
		fl.pick_weather("storm")
		fl.wxfx.strike()
		var lit := false
		for i in 12:
			await get_tree().process_frame
			lit = lit or (fl.wxfx._bolt.visible and fl.sun.light_energy > 1.0)
		_check(lit, "번개가 번쩍임")
		await _wait(1.0)
		_check(not fl.wxfx._bolt.visible, "번개가 꺼짐")
		# the controller, used by hand
		main.player.global_position = o3 + Vector3(3.1, 0, ControlRoom.FRONT - 0.95)
		main.yaw = atan2(-(3.3 - 3.1), -0.95)
		main.pitch = -0.02
		await _wait(0.8)
		_check(main.focus == "wxctl", "날씨 제어기를 바라봄 (" + main.focus + ")")
		main._use(main.focus)
		await _wait(0.3)
		_check(main.hud.page == "wxctl" and main.hud.pads.is_visible_in_tree(), "날씨 제어기 화면")
		main.hud.pads._press("wx:11")
		await _wait(0.4)
		_check(fl.weather == "blizzard" and fl.wx_pick == "blizzard", "눈보라를 고름")
		await _shot("wxctl_pick")
		main.hud.pads._press("real")
		await _wait(0.3)
		_check(fl.wx_pick == "" and fl.weather == fl.real_weather, "실제 날씨로 돌아감")
		await _shot("wxctl_real")
		main.hud.pads._press("close")
		await _wait(0.2)
		_check(not get_tree().paused, "제어기 닫기")
	if only == "" or "tel" in only.split(","):
		tel._call_t = 9999.0
		for k in 5:
			var q := tel.place(k)
			var at := q * Vector3(0, 0, -0.75)
			main.player.global_position = Vector3(at.x, 0, at.z)
			var d := q.origin - at
			main.yaw = atan2(-d.x, -d.z)
			main.pitch = -0.2
			await _wait(0.5)
			_check(main.focus == "tel:%d" % k, "%s 전화기를 바라봄 (%s)" % [Tel.EXT[k][0], main.focus])
		var q1 := tel.place(1)
		var p1 := q1 * Vector3(0, 0, -0.75)
		main.player.global_position = Vector3(p1.x, 0, p1.z)
		main.yaw = PI
		main.pitch = -0.2
		await _wait(0.5)
		main._use(main.focus)
		await _wait(0.4)
		_check(tel.st == "idle" and main.hud.page == "tel" and tel._tone.playing, "수화기를 들면 신호음")
		await _shot("tel_idle")
		for c in ["0", "0", "1"]:
			main.hud.pads._press("k:" + c)
			await _wait(0.15)
		_check(tel.digits == "001", "001을 누름")
		await _wait(0.6)
		_check(tel.st == "out" and (tel._phones[0].ring as AudioStreamPlayer3D).playing, "상황실 전화가 울림")
		await _shot("tel_out")
		var t := 0.0
		while tel.st == "out" and t < 9.0:
			await _wait(0.2)
			t += 0.2
		await _wait(0.5)
		_check(tel.st == "talk" and tel.log.size() == 1 and str(tel.log[0][1]).contains("상황실"), "상황실에서 받음")
		for i in 5:
			main.hud.pads._press("say:%d" % i)
			await _wait(1.0)
		_check(tel.log.size() == 11, "다섯 가지를 묻고 대답을 들음 (%d줄)" % tel.log.size())
		await _shot("tel_talk")
		main.hud.pads._press("say:5")
		await _wait(1.2)
		_check(tel.st == "ended", "수고하세요 → 통화 끝")
		await _shot("tel_ended")
		for c in ["9", "1", "1"]:
			main.hud.pads._press("k:" + c)
			await _wait(0.12)
		await _wait(0.6)
		_check(tel.st == "none", "없는 번호")
		main.hud.pads._press("ext:1")
		await _wait(1.3)
		_check(tel.st == "busy", "내 번호로 걸면 통화 중")
		main.hud.pads._press("ext:4")
		await _wait(1.3)
		_check(tel.st == "out" and tel.other == 4, "번호 표를 눌러 EPS실에 걸기")
		main.hud.pads._press("close")
		await _wait(0.3)
		_check(tel.st == "off" and not get_tree().paused and not (tel._phones[4].ring as AudioStreamPlayer3D).playing, "수화기를 내려놓으면 멈춤")
		tel.incoming(1, 0, 0)
		await _wait(0.5)
		_check(tel.ringing(1) and (tel._phones[1].ring as AudioStreamPlayer3D).playing, "1층 전화가 울림")
		await _shot("tel_ringing")
		main._use(main.focus)
		await _wait(1.0)
		_check(tel.st == "talk" and tel.log.size() == 1 and str(tel.log[0][1]).contains("그쪽은"), "전화를 받으면 상황실이 물어봄")
		main.hud.act.emit("resume")
		await _wait(0.3)
		_check(tel.st == "off", "메뉴를 닫으면 끊김")
		# the clips for every answer are there
		var miss := 0
		for k in 5:
			for nm in ["hi", "ok", "do", "ack", "come", "bye", "fire"]:
				miss += 0 if Comms.clip("tel_%s_%d" % [nm, k]) != null else 1
		for k in Wx.KINDS:
			for e in 2:
				miss += 0 if Comms.clip("tel_wx_%s_%d" % [k, e]) != null else 1
		for k in 6:
			miss += 0 if Comms.clip("pa_%d" % k) != null else 1
			miss += 0 if Comms.clip("rr_%d_m" % k) != null and Comms.clip("rr_%d_c_f" % k) != null else 1
		for k in ControlRoom.LOG_LINES.size():
			miss += 0 if Comms.clip("log_%d" % k) != null else 1
		_check(miss == 0, "목소리 파일 빠짐 %d개" % miss)
	if only == "" or "sit" in only.split(","):
		for k in Floors.SEATS.size():
			var s: Array = Floors.SEATS[k]
			if (s[0] as Vector3).x > 140.0:
				continue
			var from: Vector3 = s[2]
			main.player.global_position = from
			await _wait(0.2)
			var eye := Vector3(main.player.global_position.x, 1.56, main.player.global_position.z)
			var d: Vector3 = (s[0] as Vector3) - eye
			main.yaw = atan2(-d.x, -d.z)
			main.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			await _wait(0.5)
			_check(main.focus == "sit:%d" % k, "의자 %d 바라봄 (%s)" % [k, main.focus])
			main._use("sit:%d" % k)
			await _wait(1.0)
			var h: float = main.cam.global_position.y
			_check(main.seat == k and absf(h - float((s[0] as Vector3).y) - 0.74) < 0.03, "의자 %d에 앉음 (눈 높이 %.2f)" % [k, h])
			main.pitch = -0.25
			await _wait(0.2)
			await _shot("sit_%d" % k)
			await _hold("fwd", 0.5)
			_check(main.seat == -1 and main.player.global_position.y < 0.01, "의자 %d에서 걸어서 일어남" % k)
			var was: Vector3 = main.player.global_position
			main.yaw = atan2(from.x - float((s[0] as Vector3).x), from.z - float((s[0] as Vector3).z)) + PI
			await _hold("fwd", 0.5)
			_check(main.player.global_position.distance_to(was) > 0.1 or main.player.global_position.distance_to(from) > 0.1, "의자 %d 옆에서 움직일 수 있음" % k)
	if only == "" or "pa" in only.split(","):
		AudioServer.set_bus_mute(0, true)
		Comms.tts_off = false
		main.player.global_position = o3 + Vector3(-2.0, 0, 0.6)
		await _wait(0.5)
		cm.pa_zone = 0
		for pass_i in 2:
			cm.pa_say(0 if pass_i == 0 else 4)
			var top := -99.0
			var sum := 0.0
			var cnt := 0
			for i in 120:
				await _wait(0.06)
				if str(cm.pa_now.get("stage", "")) == "talk":
					var v := AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("PA"), 0)
					top = maxf(top, v)
					if v > -50.0:
						sum += v
						cnt += 1
			print("  방송 소리: 가장 클 때 %.1f dB, 평균 %.1f dB (%d번 잼)" % [top, sum / maxi(cnt, 1), cnt])
			_check(top > -6.0 and sum / maxi(cnt, 1) > -17.0 and cnt > 5, "방송이 크게 나옴")
			cm.pa_stop()
			await _wait(0.5)
		fl.fire.set_ring(true, false)
		await _wait(0.6)
		var a3: AudioStreamPlayer3D = fl.fire._snd[0]
		_check(a3.playing and a3.stream.get_length() > 10.0, "소방 사이렌: 녹음한 소리 (%.1f초)" % a3.stream.get_length())
		fl.fire.set_ring(false, false)
		Comms.tts_off = true
		AudioServer.set_bus_mute(0, false)


## 1.16.0 (--v1151 [--only=goods,walk,shots]): no product of the 골목 슈퍼 sits in another one or in a shelf;
## how wide a body still gets everywhere in there; pictures.
func v1151(only := "") -> void:
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	main.tel._call_t = 9999.0
	if only == "" or "goods" in only.split(","):
		var bad := [0, 0]
		Goods.before_bake = func(base: Node3D) -> void:
			var goods: Array = []
			var rest: Array = []
			_boxes(base, Transform3D.IDENTITY, goods, rest)
			for e in goods + rest:
				e.append((e[0] as Transform3D) * (e[1] as AABB).get_center())
				e.append((e[1] as AABB).size.length() / 2.0)
			var said := {}
			for i in goods.size():
				for j in range(i + 1, goods.size()):
					if (goods[i][3] as Vector3).distance_squared_to(goods[j][3]) > 0.12:
						continue
					var deep := _sunk(goods[i], goods[j])
					if deep > 0.0015:
						bad[0] += 1
						var key := "%s-%s" % [goods[i][2], goods[j][2]]
						said[key] = int(said.get(key, 0)) + 1
						if said[key] <= 3:
							print("  물건끼리 %s %.1f mm at %s" % [key, deep * 1000.0, (goods[i][0] as Transform3D).origin.snapped(Vector3.ONE * 0.01)])
				for r in rest:
					# the bent wire rail of the round corner: its box is the whole corner
					if (r[1] as AABB).size.is_equal_approx(Vector3((r[1] as AABB).size.x, (r[1] as AABB).size.y, (r[1] as AABB).size.x)) and absf((r[1] as AABB).size.x - 0.395) < 0.002:
						continue
					if (goods[i][3] as Vector3).distance_to(r[3]) > float(goods[i][4]) + float(r[4]):
						continue
					var deep := _sunk(goods[i], r)
					if deep > 0.003:
						bad[1] += 1
						var key := "%s-선반" % goods[i][2]
						said[key] = int(said.get(key, 0)) + 1
						if said[key] <= 4:
							print("  진열대와 %s %.1f mm at %s / %s size %s" % [goods[i][2], deep * 1000.0, (goods[i][0] as Transform3D).origin.snapped(Vector3.ONE * 0.01), ((r[0] as Transform3D) * (r[1] as AABB).get_center()).snapped(Vector3.ONE * 0.01), (r[1] as AABB).size.snapped(Vector3.ONE * 0.001)])
			print("  물건 %d개 살핌 %s" % [goods.size(), said])
		fl._super()
		Goods.before_bake = Callable()
		_check(bad[0] == 0, "물건끼리 겹친 곳 %d" % bad[0])
		_check(bad[1] == 0, "물건이 진열대에 박힌 곳 %d" % bad[1])
	if only == "" or "walk" in only.split(","):
		await get_tree().physics_frame
		var sp := main.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		q.collision_mask = 8
		var spots := {"왼쪽 통로": Vector2(5.95, 2.2), "냉장고 앞": Vector2(7.2, 1.45), "삼각김밥 앞": Vector2(7.75, 1.9), "계산대 앞": Vector2(7.2, 3.8),
			"계산대 안": Vector2(8.42, 3.9), "먹고 가는 곳": Vector2(6.0, -0.2), "창가": Vector2(5.8, 3.75)}
		for r in [0.22, 0.26, 0.30, 0.33, 0.36]:
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = 1.6
			q.shape = cap
			var seen := {}
			var todo: Array = [Vector2i(139, 84)]
			while not todo.is_empty():
				var c: Vector2i = todo.pop_back()
				if seen.has(c) or c.x < 103 or c.x > 175 or c.y < -28 or c.y > 89:
					continue
				q.transform = Transform3D(Basis.IDENTITY, Vector3(c.x * 0.05, 0.85, c.y * 0.05))
				if not sp.intersect_shape(q, 1).is_empty():
					continue
				seen[c] = true
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					todo.append(c + d)
			var no: Array = []
			for k in spots:
				var near := false
				for dx in range(-3, 4):
					for dy in range(-3, 4):
						near = near or seen.has(Vector2i(roundi(spots[k].x / 0.05) + dx, roundi(spots[k].y / 0.05) + dy))
				if not near:
					no.append(k)
			print("  몸 폭 %.0f cm: 못 가는 곳 %s" % [r * 200.0, no])
			if r < 0.23:
				for y in range(-14, 90, 2):
					var row := ""
					for x in range(103, 176):
						row += "." if seen.has(Vector2i(x, y)) else "#"
					print("  %5.2f %s" % [y * 0.05, row])
			if r > 0.29:
				# the clerk's narrow place behind the till is not an aisle
				no.erase("계산대 안")
			if r < 0.31:
				_check(no.is_empty(), "몸 폭 %.0f cm로 가게를 다 돌아다님" % (r * 200.0))


## 1.16.0 (--v1151t [--only=voice,hvac,talk,fire,out]): every recorded line is there; the panel and the phone
## really change the air conditioners, fans and breakers; written words are understood; the alarm opens every
## door, warns in red and somebody calls; a call comes when the power is off.
func v1151t(only := "") -> void:
	Comms.tts_off = true
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	var tel: Tel = main.tel
	var tk := tel.talk
	var hv := fl.hvac
	tel._call_t = 9999.0
	fl.force_weather = "clear"
	var go := func(k: int) -> void:
		var q := tel.place(k)
		var at := q * Vector3(0, 0, -0.75)
		main.player.global_position = Vector3(at.x, 0, at.z)
		var d := q.origin - at
		main.yaw = atan2(-d.x, -d.z)
		main.pitch = -0.2
	if only == "" or "voice" in only.split(","):
		var names: Array = []
		var add := func(base: String, n: int) -> void:
			for i in n:
				names.append(base + str(Talk.SFX[i]))
		for k in 5:
			add.call("tel_hi_%d" % k, Talk.HI[k].size())
			add.call("tel_ok_%d" % k, Talk.OK[k].size())
			add.call("tel_do_%d" % k, Talk.DOING[k].size())
			add.call("tel_ack_%d" % k, Talk.ACK.size())
			add.call("tel_come_%d" % k, Talk.COME.size())
			add.call("tel_bye_%d" % k, Talk.BYE.size())
			names.append("tel_fire_%d" % k)
			names.append("tel_al_%d" % k)
			names.append("tel_out_%d" % k)
			names.append("tel_af_real_%d" % k)
			for c in Talk.CHAT:
				names.append("tel_c_%s_%d" % [c, k])
		for w in Wx.KINDS:
			for e in 2:
				add.call("tel_wx_%s_%d" % [w, e], 2)
		for r in Talk.RQ:
			for e in [0, 4]:
				names.append("tel_rq_%s_%d" % [r, e])
		for a in Talk.AF:
			for e in 2:
				names.append("tel_af_%s_%d" % [a, e])
		for k in [1, 2, 3]:
			names.append("tel_c_ref_%d" % k)
		for c in Talk.CALLS:
			names.append(c[2])
		var miss: Array = []
		for nm in names:
			if Comms.clip(nm) == null:
				miss.append(nm)
		_check(miss.is_empty(), "목소리 %d개 가운데 빠진 것 %d개 %s" % [names.size(), miss.size(), str(miss.slice(0, 6))])
	if only == "" or "hvac" in only.split(","):
		main.player.global_position = ControlRoom.O3 + Vector3(-3.15, 0, 0.3)
		main.yaw = PI / 2.0
		main.pitch = -0.02
		await _wait(0.6)
		_check(main.focus == "hvac", "냉난방 · 환기 제어기를 바라봄 (%s)" % main.focus)
		await _shot("hv_wall")
		main._use(main.focus)
		await _wait(0.4)
		_check(main.hud.page == "hvac", "제어기 화면")
		var pd: Pads = main.hud.pads
		hv.ac_do(-1, "off")
		pd._press("ac:0:mode:0")
		pd._press("ac:0:set:22")
		pd._press("ac:1:mode:1")
		pd._press("ac:1:fan:3")
		pd._press("v:0:2")
		pd._press("v:3:0")
		await _wait(0.4)
		var a: Dictionary = hv.info(0)
		var b: Dictionary = hv.info(1)
		_check(a.on and a.mode == 0 and a.set == 22 and b.on and b.mode == 1 and b.fan == 3 and not hv.info(2).on, "구역마다 따로 조절")
		_check(hv.vent == [2, 1, 1, 0], "환풍기 세기 (%s)" % str(hv.vent))
		await _shot("hv_page")
		pd._step(Vector2.RIGHT)
		pd._step(Vector2.DOWN)
		await _wait(0.2)
		_check(pd._cur != "", "방향키로 고르기 (%s)" % pd._cur)
		fl.eps._flip(10, false)
		pd._press("v:0:1")
		await _wait(0.4)
		_check(hv._run(0) == 0 and not hv.info(2).pw, "차단기를 내리면 환풍기와 3층 에어컨이 꺼짐")
		await _shot("hv_cut")
		fl.eps.raise()
		pd._press("close")
		await _wait(2.5)
		_check(hv._spd[0] > 5.0 and hv._spd[3] < 0.1, "환풍기가 돎 (%.1f)" % hv._spd[0])
	if only == "" or "talk" in only.split(","):
		go.call(1)
		await _wait(0.5)
		main._use(main.focus)
		await _wait(0.2)
		tel.dial_ext(0)
		var t := 0.0
		while tel.st != "talk" and t < 9.0:
			await _wait(0.2)
			t += 0.2
		await _wait(0.8)
		_check(tel.st == "talk" and tel.options().size() == 7, "상황실과 통화, 고를 말 %d개" % tel.options().size())
		await _shot("tm_main")
		for i in [6, 1, 1]:
			main.hud.pads._press("say:%d" % i)
			await _wait(1.2)
		await _wait(1.4)
		await _shot("tm_ac")
		_check(hv.info(0).on and hv.info(0).mode == 0 and int(tel.log[-1][0]) == 2, "전화로 1층 온도 내리기: %s" % str(tel.log[-1][1]))
		var say := func(words: String, want: String) -> void:
			tel._reply = []
			tel.type_in(words)
			var got := str(tel._reply[1]) if not tel._reply.is_empty() else "-"
			_check(got.begins_with(want), "“%s” → %s" % [words, got])
		for w in [["2층 에어컨 켜 주세요", "tel_rq_"], ["온도 26도로 해줘", "tel_rq_"], ["너무 추워요", "tel_rq_warm"], ["환풍기 세게 돌려 줘", "tel_rq_von"], ["전기 나갔어요", "tel_rq_pwok"], ["전체 에어컨 꺼 줘", "tel_rq_off"],
				["밖에 비 와요?", "tel_wx_"], ["지금 뭐 해요?", "tel_do_0"], ["밥 먹었어요?", "tel_c_meal"], ["안녕하세요", "tel_c_hello"], ["고마워요!", "tel_c_thx"], ["인형 어떻게 뽑아요", "tel_c_tip"],
				["지금 몇 시예요?", "tel_c_memo"], ["거기 이상 없나요?", "tel_ok_0"], ["불이 났어요!!", "tel_af_real"], ["귀신 나올 것 같아", "tel_c_scared"], ["으아아", "tel_c_huh"], ["수고하세요", "tel_bye"]]:
			say.call(w[0], w[1])
		tel._reply = []
		tk.begin()
		fl.eps._flip(1, false, true)
		tel.type_in("가게 불이 안 켜져요")
		await _wait(2.4)
		_check(fl.eps.down().is_empty(), "전기가 나갔다고 적으면 차단기를 올려 줌: %s" % str(tel.log[-1][1]))
		await _shot("tm_typed")
		tel.type_in("3층 에어컨 24도로 맞춰 줘")
		main.hud.pads._press("close")
		await _wait(0.3)
		_check(hv.info(2).on and hv.info(2).set == 24, "먼저 끊어도 부탁한 일은 됨")
		var seen := {}
		for i in 12:
			seen[tk.vary("tel_do_0", Talk.DOING[0])[0]] = true
		_check(seen.size() == 4, "같은 물음에 대답 %d가지" % seen.size())
		for k in [0, 4]:
			tk._recent.clear()
			var got: Array = []
			for i in 30:
				var c := tk.next_call(k)
				if c >= 0 and not c in got:
					got.append(c)
			_check(got.size() >= 6, "%s에 걸려 오는 전화 %d가지" % [Tel.EXT[k][1], got.size()])
	if only == "" or "fire" in only.split(","):
		tel._call_t = 100.0
		go.call(1)
		await _wait(0.4)
		fl.eps.alarm_press(false, 0)
		await _wait(1.2)
		var shut: Array = []
		for id in fl.doors:
			if not fl.is_open(id):
				shut.append(id)
		_check(shut == ["dev"] and fl._su_hold > 0.0, "경보: 문이 모두 열림 (닫힌 문 %s)" % str(shut))
		_check(main.hud.alert.on() and main.hud.alert.danger, "빨간 시스템 경고")
		await _shot("fire_alert")
		await _wait(3.6)
		_check(tel.ringing(1), "누른 곳(1층)의 전화가 울림")
		main._use("tel:1" if main.focus == "" else main.focus)
		await _wait(1.0)
		_check(tel.st == "talk" and tk.menu == "fire" and "무슨 일" in str(tel.log[0][1]), "상황실: %s" % str(tel.log[0][1] if not tel.log.is_empty() else ""))
		await _shot("tm_fire")
		tel.type_in("죄송해요 실수로 눌렀어요")
		await _wait(2.4)
		_check(not fl.eps.alarm_btn and not fl.fire_open, "실수라고 하면 경보를 꺼 줌")
		main.hud.pads._press("close")
		await _wait(2.6)
		var still: Array = []
		for id in fl.doors:
			if fl.is_open(id):
				still.append(id)
		_check(still.is_empty(), "문이 다시 닫힘 (%s)" % str(still))
		await _shot("fire_reset")
		# pressed in 상황실: 1층 calls there; and nobody is shut in
		main.player.global_position = ControlRoom.O3 + Vector3(-0.9, 0, 2.6)
		await _wait(0.4)
		fl.eps.alarm_press(false, 2)
		await _wait(4.8)
		_check(tel.ringing(0) and int(tel.incs[0].a) == 1, "상황실에서 누르면 1층이 상황실로 전화")
		await _shot("fire_room")
		fl.eps.alarm_press(false, 2)
		await _wait(1.0)
		_check(not tel.ringing(0), "복구하면 전화도 멈춤")
	if only == "" or "out" in only.split(","):
		tel._call_t = 100.0
		main.player.global_position = ControlRoom.O3 + Vector3(-0.9, 0, 2.6)
		await _wait(0.3)
		fl.eps._flip(1, false, true)
		tel._out_t = 0.5
		await _wait(1.0)
		_check(tel.ringing(0) and str(tel.incs[0].menu) == "out", "전기가 꺼지면 전화가 옴")
		go.call(0)
		await _wait(0.4)
		main._use("tel:0")
		await _wait(1.0)
		await _shot("tm_out")
		tel.say(0)
		await _wait(1.0)
		_check(fl.eps.down().is_empty() and str(tel.log[-1][1]) == Talk.CHAT.lit, "올려 주면: %s" % str(tel.log[-1][1]))
		main.hud.pads._press("close")
		await _wait(0.2)
		tel._call_t = 0.2
		await _wait(0.8)
		_check(not tel.incs.is_empty(), "상황실로 전화가 걸려 옴")


## 1.17.0 (--v117): 영어 · 영타로 적은 말, 새 대화, 무전에 적기와 두 목소리, 밖에 나가면 묻는 무전, 글로 하는 방송,
## 걸어서 오는 운영진, 새 녹음 파일.
func v117() -> void:
	main._start_walk()
	await _wait(1.0)
	var tel: Tel = main.tel
	var cm: Comms = main.comms
	var cr: Crew = main.crew
	tel._call_t = 9999.0
	cm._chat_t = 9999.0
	Comms.tts_off = true
	# 자판
	for w in [["dkssudgktpdy", "안녕하세요"], ["dpdjzjs zuwnj", "에어컨 켜줘"], ["rhakdnj", "고마워"], ["Rkatk", "감사"], ["dhkTdj", "왔어"]]:
		_check(Words.from_keys(w[0]) == w[1], "영타 %s → %s" % [w[0], Words.from_keys(w[0])])
	_check(str(Words.read("hello there")[1]) == "en" and str(Words.read("dkssud")[1]) == "keys", "영어와 영타를 가려 읽음")
	# 1층 전화로 상황실과 통화하면서 적기
	var q := tel.place(1)
	var at := q * Vector3(0, 0, -0.75)
	main.player.global_position = Vector3(at.x, 0, at.z)
	await _wait(0.4)
	tel.use(1)
	await _wait(0.3)
	tel.dial_ext(0)
	for i in 100:
		await _wait(0.1)
		if tel.st == "talk" and not tel._wait():
			break
	_check(tel.st == "talk", "상황실과 통화")
	var tk: Talk = tel.talk
	var say := func(words: String, want: String) -> void:
		tk.begin()
		tel._reply = []
		tel.type_in(words)
		var got := str(tel._reply[1]) if not tel._reply.is_empty() else "-"
		_check(got.begins_with(want), "“%s” → %s" % [words, got])
	for w in [["hello", "tel_c_hello"], ["thanks a lot!", "tel_c_thx"], ["how is the weather outside?", "tel_wx_"], ["turn off the air conditioner", "tel_rq_off"],
			["it's too hot on the first floor", "tel_rq_"], ["dkssudgktpdy", "tel_c_hello"], ["rhakdnjdy", "tel_c_thx"], ["purple monkey dishwasher", "tel_c_huh"],
			["이름이 뭐예요?", "tel_c_name"], ["퇴근 언제 해요?", "tel_c_off"], ["오늘 소풍 다녀왔어요", "tel_c_aha"], ["비행기 타 본 적 있나요?", "tel_c_q"],
			["2층 화장실에 휴지가 없어요", "bell_paper_"], ["what's your name", "tel_c_name"], ["sorry", "tel_c_sorry"], ["good night", "tel_c_night"]]:
		say.call(w[0], w[1])
	main.hud.pads._press("close")
	await _wait(0.5)
	# 무전기: 적은 말, 두 목소리
	cm._radio = true
	Comms.tts_off = true
	main.player.global_position = Vector3(1.0, 0, 2.0)
	await _wait(0.6)
	cm.rd_log.clear()
	cm.rd_say(0)
	await _wait(3.2)
	cm.rd_say(1)
	await _wait(3.2)
	var names: Array = []
	for e in cm.rd_log:
		if str(e[0]) != "":
			names.append(str(e[1]).get_slice(":", 0))
	_check(names.size() == 2 and names[0] != names[1], "무전 대답을 두 사람이 번갈아: %s" % str(names))
	cm.rd_type("1층 에어컨 꺼 줘")
	await _wait(3.0)
	_check(str(cm.rd_log[-1][1]).begins_with("운영진") or str(cm.rd_log[-1][0]) == "상황실", "적은 무전에 상황실이 대답: %s" % str(cm.rd_log[-1]))
	main._pause("radio")
	await _wait(0.6)
	var gr: Gear = main.hud.gear
	_check(gr._edit != null and gr._edit.visible, "무전 카드에 쓰는 칸")
	await _shot("radio_card")
	main.hud.act.emit("resume")
	await _wait(0.4)
	# 밖으로 나가면 묻는다
	cm._out_t = -999.0
	main.player.global_position = Vector3(1.9, 0, 6.0)
	await _wait(4.0)
	_check(cm.rd_ask == "out", "밖으로 나가니 상황실이 어디 가냐고 물음")
	main._pause("radio")
	await _wait(0.5)
	await _shot("radio_out")
	main.hud.act.emit("resume")
	cm.rd_type("간식 사러 가요")
	await _wait(3.0)
	_check(cm.rd_ask == "gone" and "맛있는" in str(cm.rd_log[-1][1]) or "부탁" in str(cm.rd_log[-1][1]), "간식 사러 간다니: %s" % str(cm.rd_log[-1][1]))
	main.player.global_position = Vector3(1.0, 0, 2.0)
	await _wait(3.0)
	_check(cm.rd_ask == "" and ("다녀오" in str(cm.rd_log[-1][1]) or "어서 오" in str(cm.rd_log[-1][1])), "들어오니 반김: %s" % str(cm.rd_log[-1][1]))
	# 글로 하는 방송
	main.player.global_position = ControlRoom.P(Vector3(0.8, 0, 2.6))
	await _wait(0.6)
	_check(cm.pa_type("잠시 후 청소가 있어요"), "상황실에서 글로 방송")
	_check(int(cm.pa_now.get("i", 0)) == -1 and str(cm.pa_now.stage) == "chime", "글 방송도 띵동댕동부터")
	main._pause("pa")
	await _wait(Comms.CHIME_LEN + 0.6)
	_check(str(cm.pa_now.get("stage", "")) == "talk" and cm.pa_text() == "잠시 후 청소가 있어요", "글 방송: %s" % cm.pa_text())
	await _shot("pa_typed")
	main.hud.act.emit("resume")
	cm.pa_stop()
	# 운영진: 자리에서 일하다가, 부르면 걸어서 온다
	_check(cr.at_desk(0) and cr.at_desk(1), "운영진 두 명이 자리에 있음")
	await _cam_shot(ControlRoom.P(Vector3(0.0, 1.6, 1.6)), ControlRoom.P(Vector3(0.0, 0.9, -0.6)), "crew_desk", 70.0)
	await _cam_shot(ControlRoom.P(Vector3(-0.35, 1.25, 0.75)), ControlRoom.P(Vector3(-1.55, 0.85, 0.2)), "crew_seat", 64.0)
	var me := Vector3(1.0, 0, 2.0)
	main.player.global_position = me
	await _wait(0.5)
	cr.fast = 5.0
	var who := cr.send(me, 1)
	var saw := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and str(cr.c[who].st) != "stay":
		await _wait(0.2)
		saw[cr.region_of((cr.c[who].n as Node3D).position)] = true
	var pos: Vector3 = (cr.c[who].n as Node3D).position
	_check(str(cr.c[who].st) == "stay" and pos.distance_to(me) < 1.6 and pos.distance_to(me) > 0.4 and saw.has("f2"), "운영진이 계단으로 걸어 1층까지 옴 (%.1fm, 지나간 층 %s, %.0f초)" % [pos.distance_to(me), str(saw.keys()), (Time.get_ticks_msec() - t0) / 1000.0])
	_check(not cr.at_desk(who) and cr.at_desk(1 - who), "한 명은 자리에 남음")
	await _cam_shot(me + Vector3(0.0, 1.5, 0.0), pos + Vector3(0, 0.6, 0), "crew_here", 64.0)
	main.focus = "crew:%d" % who
	main._use(main.focus)
	await _wait(1.0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not cr.at_desk(who):
		await _wait(0.3)
	_check(cr.at_desk(who), "이제 괜찮다고 하니 걸어서 자리로 돌아감")
	# 새 녹음
	var miss: Array = []
	for nm in ["rr_0_b_f", "rr_3_c_m", "cr_here_m", "cr_work_d_f", "f_tel_hi_0", "tel_wc_ack_0", "tel_wc_no_1", "r_out_c_f", "bell_paper_f", "tel_c_name_0", "tel_c_q_b_4",
			"tel_noans", "tel_in_19", "tel_al_0_b", "tel_fire_0_c"]:
		if Comms.clip(nm) == null:
			miss.append(nm)
	_check(miss.is_empty(), "새 녹음 파일 %s" % ("모두 있음" if miss.is_empty() else "없음: " + str(miss)))


## 1.18.0 (--v118 [--only=path,work,chat,guest,ops,shots]): 운영진이 맡은 곳을 돌아다니며 일하고, 비켜 달라 · 와 달라는
## 말을 알아듣고, 손님이 기계를 차지하면 상황실이 사람을 보내고, 운영 컴퓨터로 환풍기와 손님을 다룬다.
func args_map() -> bool:
	return "--gridmap" in OS.get_cmdline_user_args()


func v118(only := "") -> void:
	main._start_walk()
	await _wait(1.0)
	main.tel._call_t = 9999.0
	main.comms._chat_t = 9999.0
	Comms.tts_off = true
	var cr: Crew = main.crew
	var cm: Comms = main.comms
	var on := func(p: String) -> bool: return only == "" or p in only.split(",")
	var tp := func(p: Vector3) -> void:
		main.player.global_position = p
		main.player.velocity = Vector3.ZERO
	var until := func(f: Callable, sec: float) -> bool:
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < sec * 1000.0:
			if f.call():
				return true
			await _wait(0.1)
		return f.call()
	tp.call(Vector3(1.0, 0, 2.6))
	if args_map():
		for pt: Vector3 in [Vector3(-5.5, 0.8, 4.1), Vector3(-5.5, 0.8, 3.9), Vector3(-5.9, 0.8, 4.1), Vector3(0.4, 0.8, 9.5), Vector3(0.4, 0.8, 9.2), Vector3(1.8, 0.8, 9.5), Vector3(2.7, 0.8, 9.4), Vector3(-2.7, 0.8, 9.4),
				Vector3(8.4, 0.8, 6.5), Vector3(-7.6, 0.8, 6.5), Vector3(-37.4, 0.8, -1.35), Vector3(-37.4, 0.8, -0.6), Vector3(42.2, 0.8, -0.7), Vector3(42.2, 0.8, -2.6), Vector3(-2.3, 0.8, -1.9)]:
			var q := PhysicsShapeQueryParameters3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.4, 1.4, 0.4)
			q.shape = sh
			q.collision_mask = 8
			q.transform = Transform3D(Basis(), pt)
			for hit in main.get_world_3d().direct_space_state.intersect_shape(q, 8):
				var b: Node3D = hit.collider
				var s0 := b.get_child(0) as CollisionShape3D
				print("MAP hit ", pt, " ", b.global_position, " ", (s0.shape as BoxShape3D).size if s0 != null and s0.shape is BoxShape3D else s0)
		for r in ["f1", "st", "f2", "f3", "b1"]:
			var G := cr._grid(r)
			print("MAP ", r, " o ", G.o, " ", G.w, "x", G.h)
			var marks := {}
			for k in Crew.G0:
				for s: Array in cr.c[k].spots:
					if cr.region_of(s[0]) == r:
						marks[cr._cell(G, s[0])] = char(97 + k)
			for P: Array in Crew.PORT:
				if P[0] == r:
					marks[cr._cell(G, P[1])] = "X"
				if P[2] == r:
					marks[cr._cell(G, P[3])] = "O"
			for y in int(G.h):
				var line := "%6.1f " % (G.o.y + (y + 0.5) * Crew.CELL)
				for x in int(G.w):
					var q := Vector2i(x, y)
					line += str(marks[q]) if marks.has(q) else ("#" if (G.g as AStarGrid2D).is_point_solid(q) else ".")
				print("MAP ", line)
	if on.call("path"):
		# 모든 자리에 길이 닿는지
		for k in Crew.NAMES.size():
			var C: Dictionary = cr.c[k]
			if not Crew.SPOTS.has(C.job):
				continue
			var sp: Array = C.spots
			for s: Array in sp:
				cr._grid(cr.region_of(s[0]))  # 자리가 빈 곳으로 맞춰진 뒤에 본다
			var bad: Array = []
			var miss: int = maxi(0, (Crew.SPOTS[C.job] as Array).size() - sp.size())
			for i in sp.size():
				var a: Vector3 = sp[i][0]
				var b: Vector3 = sp[(i + 1) % sp.size()][0]
				var r := cr.region_of(a)
				if cr.region_of(b) != r:
					if cr._legs(r, cr.region_of(b)).is_empty():
						bad.append("%d 다른 층(%s-%s)" % [i, r, cr.region_of(b)])
					continue
				var G := cr._grid(r)
				var pts := cr._path(a, b)
				var last: Vector3 = pts[-1]
				if cr._solid(G, b) and not cr._in_cart(b):
					bad.append("%d 막힌 칸 %s (%.2fm)" % [(i + 1) % sp.size(), str(b), last.distance_to(b)])
				elif Vector2(last.x - b.x, last.z - b.z).length() > 0.05:
					bad.append("%d→%d 안 닿음 %s" % [i, (i + 1) % sp.size(), str(last)])
				# 계단 · 문까지도
			for P: Array in Crew.PORT:
				if sp.is_empty() or str(P[0]) != cr.region_of(sp[0][0]):
					continue
				var pe: Vector3 = cr._path(sp[0][0], P[1])[-1]
				if Vector2(pe.x - P[1].x, pe.z - P[1].z).length() > 0.35:
					bad.append("출구 %s 안 닿음 (%s)" % [str(P[1]), str(pe)])
			_check(bad.is_empty() and miss == 0, "%s 자리 %d곳 (%s)%s%s" % [Crew.NAMES[k], sp.size(), C.job, " 없는 물건 %d" % miss if miss > 0 else "", "" if bad.is_empty() else " " + str(bad)])
	if on.call("work"):
		# 스스로 돌아다니며 일한다
		var went := {}
		var first := {}
		for k in Crew.G0:
			first[k] = (cr.c[k].n as Node3D).position
			went[k] = {}
			cr.c[k].wait = 2.0
		cr.fast = 5.0
		var stuck := {}
		var last := {}
		for i in 320:
			await _wait(0.1)
			for k in Crew.G0:
				var p: Vector3 = (cr.c[k].n as Node3D).position
				if str(cr.c[k].st) == "work":
					went[k][int(cr.c[k].si)] = true
				var moving := str(cr.c[k].st) in ["walk", "back", "go"]
				if moving and last.has(k) and p.distance_to(last[k][0]) < 0.02:
					last[k][1] += 1
					if last[k][1] > 25:
						stuck[k] = "%s %s" % [str(p), cr.c[k].st]
				else:
					last[k] = [p, 0]
		cr.fast = 1.0
		for k in Crew.G0:
			_check(went[k].size() >= 2 or k < 3 and went[k].size() >= 1, "%s이(가) 옮겨 다니며 일함: 자리 %s (%s %.0f초)" % [Crew.NAMES[k], str(went[k].keys()), cr.c[k].st, cr.c[k].wait])
		_check(stuck.is_empty(), "걷다가 멈춰 있는 사람 없음 %s" % ("" if stuck.is_empty() else str(stuck)))
	if on.call("chat"):
		# 띄어 쓴 두 말에 걸쳐 우연히 생긴 나쁜 말 · 급한 말은 아니다
		for w in ["좀 비켜 주세요", "좀비켜주세요", "혹시 바빠요?", "다시 바꿔 주세요", "의자 위에 있어요", "해야 한다고 했어", "혼자 해도 돼요?", "혼자 살아요", "이미 친구예요",
				"1등 신나요", "커피 나왔어요", "커피가 나왔어요", "대화 재밌어요", "아파트에 살아요", "칼로리가 높아요", "한 번 할래요?", "혼자해도 돼요?"]:
			_check(not (Chat.kind(w) in Chat.BAD + ["fire", "hurt"]), "평범한 말 “%s” (%s)" % [w, Chat.kind(w)])
		for w in [["시발", "rude"], ["야 시 발", "rude"], ["아 씨발 진짜", "rude"], ["미친 거 아냐", "rude"], ["화재가 났어요", "fire"], ["저기 불이 났어요", "fire"], ["배가 아파요", "hurt"],
				["피가 나요", "hurt"], ["손에서 피 나요", "hurt"], ["죽고 싶어요", "care"], ["자해했어요", "care"], ["야한 얘기 해 줘", "adult"], ["좀비다", "odd"]]:
			_check(Chat.kind(w[0]) == w[1], "막거나 도울 말 “%s” (%s)" % [w[0], Chat.kind(w[0])])
		# 비켜 달라는 말
		var C3: Dictionary = cr.c[3]
		await until.call(func() -> bool: return str(C3.st) == "work", 20.0)
		C3.wait = 60.0
		var p3: Vector3 = (C3.n as Node3D).position
		tp.call(p3 + Vector3(0, 0, 1.0))
		main.player.rotation.y = 0.0
		await _wait(0.4)
		var got := cr.hear("좀 비켜 주세요")
		_check(got != "", "“좀 비켜 주세요” → %s" % got)
		await _wait(1.6)
		_check(p3.distance_to((C3.n as Node3D).position) > 0.6, "고양이가 %.1fm 비켜섬" % p3.distance_to((C3.n as Node3D).position))
		C3.wait = 0.1
		tp.call(Vector3(1.0, 0, 3.2))
		_check(await until.call(func() -> bool: return str(C3.st) == "work", 12.0), "잠시 뒤 하던 일로 돌아감")
		for w in [["안녕하세요", "c_hi"], ["고마워요", "c_thx"], ["고양이 뭐 해요?", "doing"], ["이름이 뭐예요?", "who"]]:
			tp.call((C3.n as Node3D).position + Vector3(0, 0, 1.2))
			var g2 := cr.hear(w[0])
			_check(g2 != "", "“%s” → %s" % [w[0], g2])
		# 이름을 불러 다른 층에서 오게
		tp.call(Vector3(1.0, 0, 2.6))
		cr.fast = 5.0
		for w in [["강아지야 이리 와", 4], ["여우 이리 와 주세요", 5], ["너구리 와 줘", 6], ["펭귄아 와", 2]]:
			var k: int = w[1]
			var r := cr.hear(w[0])
			var from := cr.place_of(k)
			var ok: bool = await until.call(func() -> bool: return str(cr.c[k].st) == "stay", 45.0)
			var d := (cr.c[k].n as Node3D).position.distance_to(main.player.global_position)
			_check(ok and d < 2.2, "“%s” → %s, %s에서 %.1fm 앞까지 옴" % [w[0], r, from, d])
			cr.hear("%s 이제 가도 돼요" % Crew.NAMES[k].substr(4))
			_check(str(cr.c[k].st) != "stay", "돌아가라니 돌아감 (%s)" % cr.c[k].st)
		# 무전으로 부르기
		cm._radio = true
		_check(cm.rd_type("고양이 이쪽으로 와 주세요"), "무전에 이름을 적음")
		_check(await until.call(func() -> bool: return str(cr.c[3].st) == "stay", 45.0), "무전으로 부른 고양이가 옴")
		cr.go_back(3)
		cm.rd_call(8)
		_check(await until.call(func() -> bool: return str(cr.c[8].st) == "stay", 60.0), "무전 카드에서 고른 병아리가 3층에서 옴")
		cr.go_back(8)
		cr.fast = 1.0
	if on.call("guest"):
		tp.call(Vector3(-2.6, 0, 1.8))  # 가게 문을 막지 않게
		cr.fast = 5.0
		var k := cr.guest_come(2)
		_check(k == Crew.G0 + 2, "고슴도치 손님이 옴")
		_check(await until.call(func() -> bool: return str(cr.c[k].st) == "play", 40.0), "기계 앞에 서서 뽑기를 함 (%s)" % str(cr.c[k].st))
		cr.fast = 1.0
		var mi: int = cr.c[k].mac
		_check(cr.guest_at(mi) == k, "%d번 기계를 차지함" % int(main.machines[mi].th.no))
		main.focus = "machine:%d" % mi
		main._use(main.focus)
		_check(main.mode == "walk", "손님이 하는 기계는 할 수 없음")
		var sp2 := cr._mac_spot(mi)
		var bk: Vector3 = (main.machines[mi] as Node3D).global_basis.z
		await _cam_shot(sp2 + bk * 1.5 + Vector3(0.7, 1.5, 0), sp2 + Vector3(0, 0.8, 0), "guest_play", 64.0, 0, 0.5)
		tp.call(sp2 + bk * 1.2)
		await _wait(0.3)
		var a1 := cr.hear("비켜 주세요")
		var a2 := cr.hear("비켜 달라니까요")
		_check(a1 != "" and a2 != "" and str(cr.c[k].st) == "play", "두 번 말해도 안 비켜 줌: %s / %s" % [a1, a2])
		cm._radio = true
		cm.rd_type("손님이 안 비켜요")
		_check(await until.call(func() -> bool: return cr.c.any(func(C: Dictionary) -> bool: return int(C.task) == k), 5.0), "무전을 듣고 상황실이 사람을 보냄")
		cr.fast = 4.0
		_check(await until.call(func() -> bool: return str(cr.c[k].st) in ["out", "gone"], 40.0), "운영진이 말하니 나감")
		_check(await until.call(func() -> bool: return str(cr.c[k].st) == "gone", 40.0), "가게 밖으로 나가 사라짐")
		_check(main.mode == "walk" and cr.guest_at(mi) < 0, "기계를 다시 할 수 있음")
		k = cr.guest_come(0)
		await until.call(func() -> bool: return str(cr.c[k].st) == "play", 40.0)
		tp.call((cr.c[k].n as Node3D).position + Vector3(0, 0, 1.2))
		await _wait(0.2)
		var b1 := cr.hear("비켜 줄래요?")
		_check(str(cr.c[k].st) in ["gmove", "out"], "코알라는 바로 비켜 줌: %s" % b1)
		main._pause("ops")
		await _wait(0.5)
		main.hud.pads._press("tab:1")
		await _wait(0.3)
		await _shot("ops_guest")
		main.hud.pads._press("gb:0:1")
		_check(cr.banned(0) and str(cr.c[k].st) == "out", "운영 컴퓨터에서 출입 금지")
		await _wait(0.3)
		await _shot("ops_ban")
		main.hud.pads._press("gb:0:0")
		_check(not cr.banned(0), "풀어 주기")
		main.hud.act.emit("resume")
		cr.fast = 1.0
	if on.call("ops"):
		tp.call(ControlRoom.P(Vector3(0, 0, -1.0)))
		await _wait(0.3)
		_check(main.floors.usables.has("ops"), "운영 컴퓨터가 있음")
		main._use("ops")
		await _wait(0.5)
		var pd: Pads = main.hud.pads
		_check(pd.kind == "ops" and pd.visible, "운영 컴퓨터가 열림")
		pd._press("tab:0")
		pd._press("v:-1:2")
		_check(main.floors.hvac.vent.count(2) == 4, "일반 환풍기 네 대를 강으로")
		pd._press("v:1:0")
		_check(int(main.floors.hvac.vent[1]) == 0, "한 대만 끔")
		pd._press("wf:-1:2")
		await _wait(0.2)
		_check(main.floors.wc.fan(0) == 2 and main.floors.wc.fan(7) == 2, "새 환풍기 여덟 대를 강으로")
		pd._press("wf:2:0")
		_check(main.floors.wc.fan(2) == 0, "2층 남자 화장실만 끔")
		await _wait(0.3)
		await _shot("ops_fans")
		pd._press("wf:-1:-1")
		pd._press("v:-1:1")
		pd._press("tab:2")
		await _wait(0.3)
		await _shot("ops_staff")
		main.hud.act.emit("resume")
		await _wait(0.3)
		cm._radio = true
		main._pause("radio")
		await _wait(0.4)
		await _shot("radio_card")
		main.hud.gear._roster = true
		await _wait(0.3)
		await _shot("radio_roster")
		main.hud.act.emit("resume")
		await _wait(0.3)
		cr.open_bar()
		await _wait(0.5)
		await _shot("talk_bar")
		cr.close_bar()
	if on.call("shots"):
		for k in range(3, Crew.G0):
			if "cart" in OS.get_cmdline_user_args() and not k in [7, 8]:
				continue
			var C: Dictionary = cr.c[k]
			await until.call(func() -> bool: return str(C.st) == "work", 20.0)
			C.wait = 30.0
			var p: Vector3 = (C.n as Node3D).position
			var yw := (C.n as Node3D).rotation.y
			var side := Vector3(0, 0, 1)
			var G := cr._grid(cr.region_of(p))
			if cr._in_cart(p):
				side = Vector3(0.3, 0.3, -2.6)
			else:
				# 앞옆에서 보이는 빈 쪽을 고른다
				var bd := -1.0
				for a in 12:
					var d := Vector3(sin(yw + TAU * a / 12.0), 0, cos(yw + TAU * a / 12.0))
					var far := 0.0
					for s in 9:
						if not cr._clear(G, p, p + d * (s + 1) * 0.2):
							break
						far = (s + 1) * 0.2
					var sc := minf(far, 1.6) - 0.35 * d.dot(Vector3(sin(yw), 0, cos(yw)))
					if sc > bd:
						bd = sc
						side = d * maxf(far, 0.5)
			await _cam_shot(p + side + Vector3(0, 1.25, 0), p + Vector3(0, 0.5, 0), "at_%s" % C.job, 66.0)


## 1.16.2 (--v1162): writing 한글 in a call. The field is left alone while nothing about it changes, and it takes one
## line after another.
func v1162() -> void:
	main._start_walk()
	await _wait(1.0)
	var tel: Tel = main.tel
	tel._call_t = 9999.0
	var q := tel.place(0)
	var at := q * Vector3(0, 0, -0.75)
	main.player.global_position = Vector3(at.x, 0, at.z)
	await _wait(0.4)
	tel.use(0)
	await _wait(0.3)
	tel.dial_ext(1)
	for i in 100:
		await _wait(0.1)
		if tel.st == "talk" and not tel._wait():
			break
	await _wait(0.5)
	var pd: Pads = main.hud.pads
	var key := func(code: int, uni := 0) -> void:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.pressed = down
			e.physical_keycode = code as Key
			e.keycode = (code if uni == 0 else 0) as Key
			e.unicode = uni if down else 0
			Input.parse_input_event(e)
	var ed: HanEdit = pd._edit
	HanEdit.hangul = false
	_check(tel.st == "talk" and ed != null and ed.visible, "통화 중, 글 쓰는 칸이 보임")
	key.call(KEY_ENTER)
	await _wait(0.2)
	_check(ed.focused(), "Enter로 쓰기 시작")
	var n := [0]
	ed.draw.connect(func() -> void: n[0] += 1)
	for i in 60:
		await get_tree().process_frame
	_check(n[0] < 60, "가만히 있을 때는 커서가 깜박일 때만 다시 그림 (60장면에 %d번)" % n[0])
	for round in 3:
		var words: String = ["에어컨 꺼줘", "오늘 날씨 어때", "고마워요"][round]
		for i in words.length():
			key.call(KEY_G, words.unicode_at(i))
			await get_tree().process_frame
		_check(ed.text == words, "%d번째 글: [%s]" % [round + 1, ed.text])
		key.call(KEY_ENTER)
		await _wait(0.3)
		var mine := ""
		for e in tel.log:
			if int(e[0]) == 1:
				mine = str(e[1])
		_check(mine == words and ed.text == "", "보낸 말: [%s] 남은 글: [%s]" % [mine, ed.text])
		_check(ed.focused(), "이어서 쓸 수 있음")
		if round == 0:
			await _shot("talk_ko")
		for i in 120:
			if not tel._wait():
				break
			await _wait(0.1)
	_check(main.hud.page == "tel" and tel.st == "talk", "쓰는 동안 화면이 닫히지 않음")
	key.call(KEY_ESCAPE)
	await _wait(0.2)
	_check(not ed.focused() and main.hud.page == "tel", "Esc는 쓰기만 멈춤")


## 1.16.1 (--v1161): the radio's recorded sounds. Saves what the speakers would play while I take the radio,
## say something and 상황실 answers (radio.wav in the output folder).
func v1161() -> void:
	main._start_walk()
	await _wait(1.0)
	var cm: Comms = main.comms
	main.tel._call_t = 9999.0
	for k in ["radio_key", "radio_open", "radio_roger", "radio_user"]:
		_check(Sfx.streams.get(k) is AudioStreamWAV and (Sfx.streams[k] as AudioStreamWAV).get_length() > 0.3, "무전기 소리 " + k)
	var radio_start := Sfx.streams["radio_key"] as AudioStreamWAV
	var radio_end := Sfx.streams["radio_roger"] as AudioStreamWAV
	_check(radio_start.data != radio_end.data and radio_start.get_length() < radio_end.get_length(), "무전 시작음과 종료음이 다른 효과음")
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	main.player.global_position = Vector3(0, 0.1, 2.0)
	cm._radio = false
	cm._chat_t = 9999.0
	Comms.tts_off = false
	rec.set_recording_active(true)
	cm.take_toggle()
	await _wait(1.2)
	cm.rd_say(3)
	await _wait(1.0)
	_check(cm._bed_until <= 0.0, "내가 말할 때는 수신 잡음 없음")
	await _wait(2.2)
	_check((cm._bed_until > 0.0) and Comms._now() < cm.rd_rx_until, "무전 수신 시간 유지")
	var over := false
	for i in 400:
		if cm._bed_until <= 0.0:
			break
		over = cm._rd_say.playing
		await get_tree().process_frame
	_check(cm._bed_until <= 0.0 and not cm._rd_say.playing, "말이 다 끝난 다음 수신 종료 %s" % over)
	await _wait(1.0)
	# a voice arriving in pieces keeps the static on; putting the radio back ends it without the tones
	for i in 5:
		cm.on_air(0.8)
		await _wait(0.3)
	_check(cm._bed_until > 0.0, "목소리가 이어지는 동안 유지")
	cm.take_toggle()
	await _wait(0.2)
	_check(cm._bed_until <= 0.0 and not cm.has_radio, "무전기를 꽂으면 바로 멈춤")
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(dir.path_join("radio.wav"))
	Comms.tts_off = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), false)


## Pictures of 1.16.0's places (--v1151s [--only=a,b]).
func v1151s(only := "") -> void:
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	main.tel._call_t = 9999.0
	fl.force_weather = "clear"
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	var ob := Floors.OB
	var all := {
		"room_n": [o3 + Vector3(0, 1.6, 2.6), o3 + Vector3(0, 1.5, -3.5), 90.0], "room_s": [o3 + Vector3(0.6, 1.6, -0.6), o3 + Vector3(0.6, 1.5, 3.5), 95.0],
		"room_e": [o3 + Vector3(-1.5, 1.6, 0.6), o3 + Vector3(4.0, 1.5, 0.6), 95.0], "room_w": [o3 + Vector3(1.5, 1.6, 0.6), o3 + Vector3(-4.0, 1.5, 0.6), 95.0],
		"room_up": [o3 + Vector3(0, 1.4, 3.0), o3 + Vector3(0, 2.9, 0.0), 95.0],
		"shop_up": [Vector3(0, 1.2, 4.0), Vector3(0, 2.9, 0.4), 100.0], "shop_up2": [Vector3(0, 1.2, -1.0), Vector3(0, 2.9, 2.4), 100.0],
		"f2_up": [o2 + Vector3(0, 1.2, 2.2), o2 + Vector3(0, 2.9, -1.0), 100.0], "play_up": [o2 + Vector3(0, 1.2, -2.6), o2 + Vector3(0, 2.9, -6.0), 100.0],
		"st_top": [o2 + Vector3(0.9, 1.6, 0.5), o2 + Vector3(2.2, -0.5, -1.9), 72.0], "st_down": [o2 + Vector3(2.2, 1.6, -0.35), o2 + Vector3(2.2, -1.5, -3.0), 78.0],
		"st_low": [o2 + Vector3(2.2, -0.35, -2.2), o2 + Vector3(2.2, -2.0, -4.2), 78.0], "st_side": [o2 + Vector3(0.7, 1.5, -1.5), o2 + Vector3(2.3, -0.2, -1.6), 78.0],
		"fan3": [o3 + Vector3(0.5, 1.9, 0.2), o3 + Vector3(0.0, 2.95, 1.0), 45.0], "fan1": [Vector3(-1.6, 1.9, 2.6), Vector3(-2.4, 2.9, 1.85), 45.0], "ac3": [o3 + Vector3(0.9, 1.7, 0.4), o3 + Vector3(2.0, 2.95, -1.0), 55.0],
		"ac3c": [o3 + Vector3(-3.4, 1.5, 2.9), o3 + Vector3(-3.75, 1.42, 3.5), 45.0], "fan_b1": [ob + Vector3(-0.4, 1.5, 1.2), ob + Vector3(-1.15, 2.6, 0.45), 50.0],
		"b1_up": [ob + Vector3(-1.0, 1.2, 2.0), ob + Vector3(0.6, 2.6, 0.0), 100.0], "b1_w": [ob + Vector3(1.2, 1.5, 1.4), ob + Vector3(-1.6, 1.2, -0.4), 90.0],
		"su_gap": [Vector3(5.9, 1.65, 0.75), Vector3(6.9, 0.7, 2.1), 78.0], "su_front": [Vector3(7.25, 1.6, 4.3), Vector3(6.4, 0.8, 1.6), 80.0],
		"su_back": [Vector3(6.95, 1.6, 1.25), Vector3(7.0, 0.9, 4.0), 85.0], "su_left": [Vector3(5.95, 1.6, 3.8), Vector3(5.9, 0.9, 0.6), 80.0],
		"su_corner": [Vector3(7.35, 1.35, 2.75), Vector3(7.95, 0.55, 3.35), 60.0], "su_tray": [Vector3(7.0, 1.2, 3.9), Vector3(7.7, 0.6, 3.9), 70.0],
		"su_till": [Vector3(8.2, 1.5, 3.8), Vector3(8.75, 1.3, 3.8), 70.0], "su_warm": [Vector3(7.4, 1.35, 4.35), Vector3(7.9, 1.12, 4.42), 45.0],
		"bar": [Vector3(6.3, 1.6, 3.5), Vector3(5.65, 0.95, 4.5), 62.0], "bar_near": [Vector3(5.62, 1.6, 3.85), Vector3(5.5, 1.15, 4.5), 62.0],
		"bar_side": [Vector3(6.7, 1.1, 4.2), Vector3(5.6, 0.7, 4.35), 60.0], "stool": [Vector3(6.35, 1.0, 3.55), Vector3(5.9, 0.45, 4.1), 50.0],
		"pole_f": [Vector3(0.5, 2.2, 4.3), Vector3(0.0, 2.35, 5.5), 50.0], "pole_b": [Vector3(0.5, 2.2, 6.9), Vector3(0.0, 2.35, 5.7), 50.0],
		"pole_eye": [Vector3(-1.2, 1.6, 7.4), Vector3(0.0, 2.35, 5.7), 50.0], "pole_s": [Vector3(1.6, 2.3, 5.7), Vector3(0.0, 2.35, 5.6), 50.0]}
	for k in all:
		var hit: bool = only == ""
		for w in only.split(",", false):
			hit = hit or str(k).begins_with(w)
		if hit:
			await _cam_shot(all[k][0], all[k][1], k, all[k][2], 0, 0.0)


## Every product under nd as [where, its box, kind] into goods, every other solid part into rest.
func _boxes(nd: Node, xf: Transform3D, goods: Array, rest: Array) -> void:
	for c in nd.get_children():
		if not (c is Node3D) or c is Label3D:
			continue
		var cx := xf * (c as Node3D).transform
		if c.has_meta("goods"):
			var bb := AABB()
			var first := true
			for m in (c as Node).find_children("*", "MeshInstance3D", true, false):
				var mt := Transform3D.IDENTITY
				var up: Node = m
				while up != c:
					mt = (up as Node3D).transform * mt
					up = up.get_parent()
				var a: AABB = mt * (m as MeshInstance3D).mesh.get_aabb()
				bb = a if first else bb.merge(a)
				first = false
			goods.append([cx, bb, str(c.get_meta("kind"))])
			continue
		if c is MeshInstance3D:
			var sm := (c as MeshInstance3D).material_override as StandardMaterial3D
			if sm != null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				rest.append([cx, (c as MeshInstance3D).mesh.get_aabb(), "part"])
		_boxes(c, cx, goods, rest)


## How deep two turned boxes are in each other (0: apart), by the separating axes.
func _sunk(a: Array, b: Array) -> float:
	var ta: Transform3D = a[0]
	var tb: Transform3D = b[0]
	var ca := ta * (a[1] as AABB).get_center()
	var cb := tb * (b[1] as AABB).get_center()
	var ha := (a[1] as AABB).size / 2.0
	var hb := (b[1] as AABB).size / 2.0
	var d := cb - ca
	if d.length() > ha.length() + hb.length():
		return 0.0
	var axes: Array = [ta.basis.x, ta.basis.y, ta.basis.z, tb.basis.x, tb.basis.y, tb.basis.z]
	for i in 3:
		for j in 3:
			axes.append((axes[i] as Vector3).cross(axes[3 + j]))
	var least := 9.0
	for ax: Vector3 in axes:
		if ax.length() < 0.01:
			continue
		var u := ax.normalized()
		var ra := absf(u.dot(ta.basis.x)) * ha.x + absf(u.dot(ta.basis.y)) * ha.y + absf(u.dot(ta.basis.z)) * ha.z
		var rb := absf(u.dot(tb.basis.x)) * hb.x + absf(u.dot(tb.basis.y)) * hb.y + absf(u.dot(tb.basis.z)) * hb.z
		var over := ra + rb - absf(u.dot(d))
		if over <= 0.0:
			return 0.0
		least = minf(least, over)
	return least


## Pictures for checking by eye (--v115s).
func v115s(only := "") -> void:
	main._start_walk()
	await _wait(1.0)
	var fl: Floors = main.floors
	main.tel._call_t = 9999.0
	if only == "last":
		for q in [["night", "few"], ["night", "cloudy"], ["day", "few"], ["night", "dust"]]:
			fl.phase = q[0]
			fl.pick_weather(q[1])
			main.player.global_position = Vector3(3.6, 0, 7.6)
			await _wait(1.0)
			await _cam_shot(Vector3(4.4, 1.6, 6.6), Vector3(-4.0, 4.2, 7.9), "sky_%s_%s" % q, 84.0, 0, 0.0)
		main._pause("cart")
		await _wait(1.6)
		await _cam_shot(Vector3(4.4, 1.6, 6.6), Vector3(-4.0, 4.2, 7.9), "menu_cam", 84.0)
		await _shot("menu_cart")
		main._unpause()
		return
	if only == "sky":
		for ph in ["night", "day", "dusk"]:
			fl.phase = ph
			for k in ["clear", "few", "cloudy", "wind", "fog", "dust", "storm", "blizzard"] if ph == "night" else ["clear", "few", "cloudy", "fog", "dust"]:
				fl.pick_weather(k)
				main.player.global_position = Vector3(3.6, 0, 7.6)
				fl.wxfx._next = 99.0
				await _wait(1.0)
				await _cam_shot(Vector3(4.4, 1.6, 6.6), Vector3(-4.0, 4.2, 7.9), "sky_%s_%s" % [ph, k], 84.0, 0, 0.0)
		fl.phase = "night"
		fl.pick_weather("blizzard")
		await _cam_shot(Vector3(3.4, 1.6, 7.2), Vector3(0.0, 1.2, 8.9), "stall_blizzard", 70.0, 0, 0.0)
		main.player.global_position = Vector3(0.2, 0, 1.6)
		await _wait(2.5)
		await _cam_shot(Vector3(0.3, 1.5, 1.8), Vector3(0.6, 1.4, 6.0), "in_blizzard", 75.0)
		fl.pick_weather("fog")
		await _cam_shot(Vector3(0.3, 1.5, 1.8), Vector3(0.6, 1.4, 6.0), "in_fog", 75.0)
		main.player.global_position = Floors.O2 + Vector3(-0.6, 0.1, 0.8)
		fl.pick_weather("snow")
		await _wait(2.5)
		await _cam_shot(Floors.O2 + Vector3(-0.6, 1.5, 0.9), Floors.O2 + Vector3(-0.6, 1.6, 3.0), "f2_window", 70.0)
		var q0: Transform3D = main.tel.place(1)
		await _cam_shot(q0 * Vector3(0.2, 0.06, -0.5), q0.origin, "tel_label", 55.0)
		for pg in ["cart", "vend"]:
			main._pause(pg)
			await _wait(1.6)
			await _shot("menu_" + pg)
			main._unpause()
			await _wait(0.3)
		return
	var o2 := Floors.O2
	var o3 := ControlRoom.O3
	main.tel._call_t = 9999.0
	for k in Wx.KINDS:
		fl.pick_weather(k)
		main.player.global_position = Vector3(3.6, 0, 7.6)
		await _wait(0.6)
		if k == "storm":
			fl.wxfx._next = 99.0
			await _wait(0.8)
			fl.wxfx._rng.seed = 4
			fl.wxfx.strike()
			fl.wxfx._flash = [[0.0, 1.0], [9.0, 0.0]]
		await _cam_shot(Vector3(4.4, 1.6, 6.6), Vector3(-4.0, 2.0, 7.9), "wx_" + k, 78.0, 0, 0.0)
	for k in ["fog", "blizzard"]:
		fl.pick_weather(k)
		main.player.global_position = Vector3(0.2, 0, 1.6)
		await _wait(0.8)
		await _cam_shot(Vector3(0.3, 1.5, 1.8), Vector3(0.6, 1.4, 6.0), "in_" + k, 75.0)
	fl.pick_weather("snow")
	for k in 5:
		var q: Transform3D = main.tel.place(k)
		await _cam_shot(q * Vector3(0.2, 0.06, -0.5), q.origin, "tel_%d" % k, 55.0)
		await _cam_shot(q * Vector3(0.7, 0.15, -1.5), q.origin, "telw_%d" % k, 70.0)
	await _cam_shot(o3 + Vector3(2.6, 1.6, 2.6), o3 + Vector3(3.25, 1.58, 3.5), "ctl", 60.0)
	await _cam_shot(o3 + Vector3(1.8, 1.6, 1.4), o3 + Vector3(2.5, 1.5, 3.5), "ctl_wide", 75.0)
	fl.ctrl.door_go("a")
	fl.ctrl.door_go("b")
	await _wait(1.0)
	await _cam_shot(o2 + Vector3(2.2, 1.55, 0.35), o2 + Vector3(4.5, 1.9, 0.35), "stairs_up", 80.0, 0, 2.0)
	await _cam_shot(o2 + Vector3(5.6, 3.2, 0.4), o2 + Vector3(2.4, 0.9, 0.35), "stairs_up_back", 80.0)
	await _cam_shot(o3 + Vector3(-3.0, 1.6, 3.0), o3 + Vector3(-3.0, 0.2, 5.4), "stairs_down", 80.0, 0, 2.0)
	for i in 6:
		main.arcade.locker(i)
	await _wait(0.8)
	await _cam_shot(o2 + Vector3(4.15, 1.55, -6.9), o2 + Vector3(5.0, 1.4, -7.4), "lockers", 85.0)
	await _cam_shot(Vector3(7.9, 1.6, -0.6), Vector3(5.4, 0.9, -0.5), "su_shelf", 75.0)
	for pg in ["cart", "vend", "svend", "su_fridge", "su_snack"]:
		main._pause(pg)
		await _wait(1.6)
		await _shot("menu_" + pg)
		main._unpause()
		await _wait(0.3)
	Save.data.coins = 0
	main._pause("cart")
	await _wait(0.6)
	main.hud.sheet._pick(1)
	main.hud.sheet._buy()
	await _wait(1.0)
	await _shot("menu_refused")
	main._unpause()
	await _wait(0.3)
	await _cam_shot(Vector3(6.9, 1.6, 2.2), Vector3(5.9, 1.2, -0.6), "su_open", 75.0)


## Shots of the walls where the 내선 전화기 hang (--telspots).
func telspots() -> void:
	main._start_walk()
	await _wait(0.8)
	var o2 := Floors.O2
	var ob := Floors.OB
	var o3 := ControlRoom.O3
	await _cam_shot(Vector3(-2.2, 1.55, 2.4), Vector3(-2.2, 1.3, 4.4), "f1_wall", 80.0, 0, 2.0)
	await _cam_shot(Vector3(-0.6, 1.55, 2.6), Vector3(0.4, 1.3, 4.4), "f1_wall_b", 80.0, 0, 2.0)
	await _cam_shot(o2 + Vector3(0.3, 1.55, -0.6), o2 + Vector3(0.3, 1.3, -2.6), "f2_wall", 80.0, 0, 2.0)
	await _cam_shot(ob + Vector3(-0.8, 1.55, 0.2), ob + Vector3(-0.8, 1.3, 2.1), "b1_wall", 80.0, 0, 2.0)
	await _cam_shot(ob + Vector3(4.4, 1.55, 0.2), ob + Vector3(4.4, 1.3, 1.9), "eps_wall", 80.0, 0, 2.0)
	await _cam_shot(ob + Vector3(4.4, 1.55, 1.2), ob + Vector3(4.4, 1.3, -0.9), "eps_wall_b", 80.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(0.0, 1.6, 0.9), o3 + Vector3(0.0, 0.8, -0.8), "ctrl_desk", 80.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(-1.5, 1.6, 1.4), o3 + Vector3(-1.5, 1.2, 3.4), "ctrl_wall", 80.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(0.6, 1.6, 1.0), o3 + Vector3(-3.9, 1.4, 0.6), "ctrl_left", 85.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(-0.6, 1.6, 1.0), o3 + Vector3(3.9, 1.4, 0.6), "ctrl_right", 85.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(1.5, 1.6, 0.6), o3 + Vector3(1.5, 1.4, 3.5), "ctrl_front_r", 85.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(0.0, 1.6, 1.2), o3 + Vector3(0.0, 1.6, -3.0), "ctrl_back", 95.0, 0, 2.0)
	await _cam_shot(ob + Vector3(2.6, 1.55, 0.3), ob + Vector3(0.6, 1.3, 2.1), "b1_wall_b", 85.0, 0, 2.0)
	await _cam_shot(o2 + Vector3(-1.0, 1.55, -0.2), o2 + Vector3(2.6, 1.3, 0.3), "f2_right", 85.0, 0, 2.0)
	await _cam_shot(Vector3(7.9, 1.6, -0.6), Vector3(5.4, 0.9, -0.5), "su_shelf", 75.0, 0, 2.0)
	main.floors.ctrl.door_go("a")
	main.floors.ctrl.door_go("b")
	await _wait(1.0)
	await _cam_shot(o2 + Vector3(2.2, 1.55, 0.35), o2 + Vector3(4.5, 1.9, 0.35), "stairs_up", 80.0, 0, 2.0)
	await _cam_shot(o2 + Vector3(3.3, 1.9, 0.5), o2 + Vector3(7.0, 3.9, 0.2), "stairs_up_mid", 80.0, 0, 2.0)
	await _cam_shot(o3 + Vector3(-3.0, 1.6, 3.0), o3 + Vector3(-3.0, 0.2, 5.4), "stairs_down", 80.0, 0, 2.0)
	for i in 6:
		main.arcade.locker(i)
	await _wait(0.8)
	await _cam_shot(o2 + Vector3(4.15, 1.55, -6.9), o2 + Vector3(5.0, 1.4, -7.4), "lockers", 85.0)
	await _cam_shot(o2 + Vector3(4.3, 1.6, -7.45), o2 + Vector3(5.0, 1.5, -7.75), "locker_near", 60.0)
	await _cam_shot(o2 + Vector3(4.2, 1.5, -7.3), o2 + Vector3(2.72, 1.35, -7.7), "locker_wall_mirror", 70.0)
	await _cam_shot(Vector3(6.1, 1.6, 2.2), Vector3(5.9, 1.2, 0.2), "su_opening", 75.0, 0, 2.0)


## 1.14.4: shots of one group of this version's work (--v1144s --only=alley|wash|bump|freezer|eat|lane|let).
func v1144s() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	main._start_walk()
	await _wait(1.5)
	main.floors.force_weather = "clear"
	main.floors.weather = "clear"
	if only == "" or only == "alley":
		for ph in ["day", "night"]:
			main.floors.phase = ph
			main.floors.apply_weather()
			await _cam_shot(Vector3(1.6, 1.6, 7.4), Vector3(-3.0, 5.6, 7.2), "up_left_" + ph, 85.0, 0, 3.0)
			await _cam_shot(Vector3(-2.0, 1.6, 7.4), Vector3(3.0, 5.6, 7.4), "up_right_" + ph, 85.0, 0, 3.0)
			await _cam_shot(Vector3(4.0, 1.6, 7.6), Vector3(9.0, 2.2, 7.0), "end_right_" + ph, 80.0, 0, 3.0)
			await _cam_shot(Vector3(-2.0, 1.6, 7.2), Vector3(-9.0, 2.2, 7.0), "end_left_" + ph, 80.0, 0, 3.0)
		main.floors.phase = "day"
		main.floors.apply_weather()
		await _cam_shot(Vector3(0.4, 1.6, 6.4), Vector3(-1.6, 5.0, 5.4), "pole_a", 75.0, 0, 3.0)
		await _cam_shot(Vector3(2.0, 1.6, 6.6), Vector3(4.2, 4.6, 9.3), "pole_b", 75.0, 0, 3.0)
		await _cam_shot(Vector3(0.3, 8.5, 8.2), Vector3(-5.0, 3.0, 6.0), "from_above_l", 80.0, 0, 3.0)
		await _cam_shot(Vector3(0.3, 8.5, 6.0), Vector3(6.0, 3.0, 7.6), "from_above_r", 80.0, 0, 3.0)
	if only == "" or only == "let":
		main.floors.phase = "day"
		main.floors.apply_weather()
		await _cam_shot(Vector3(5.9, 1.55, 6.9), Vector3(5.6, 1.25, 9.6), "let_front", 75.0, 0, 3.0)
		await _cam_shot(Vector3(5.6, 1.5, 8.3), Vector3(5.1, 1.05, 9.6), "let_door", 65.0, 0, 3.0)
	if only == "" or only == "bump":
		main.floors.phase = "day"
		main.floors.apply_weather()
		await _cam_shot(Vector3(-2.4, 1.5, 7.2), Vector3(-3.6, 0.0, 6.6), "bump_a", 65.0, 0, 3.0)
		await _cam_shot(Vector3(-3.0, 0.6, 5.6), Vector3(-3.6, 0.05, 6.2), "bump_end", 60.0, 0, 3.0)
		await _cam_shot(Vector3(2.0, 1.3, 6.8), Vector3(2.6, 0.0, 7.5), "manhole", 60.0, 0, 3.0)
		await _cam_shot(Vector3(5.1, 1.2, 6.9), Vector3(5.1, 0.0, 6.0), "drain", 60.0, 0, 3.0)
		await _cam_shot(Vector3(4.6, 0.5, 6.4), Vector3(5.1, 0.0, 6.02), "drain_near", 50.0, 0, 3.0)
		await _cam_shot(Vector3(5.1, 1.55, 7.2), Vector3(5.1, 0.4, 5.0), "kerb", 70.0, 0, 3.0)
	if only == "" or only == "freezer":
		main.floors.phase = "day"
		main.floors.apply_weather()
		await _cam_shot(Vector3(5.75, 1.6, 6.15), Vector3(5.75, 0.7, 5.2), "freezer", 60.0, 0, 3.0)
		await _cam_shot(Vector3(5.2, 1.45, 5.9), Vector3(5.8, 0.75, 5.2), "freezer_side", 55.0, 0, 3.0)
	if only == "" or only == "wash":
		await _cam_shot(Vector3(-6.3, 1.55, 3.5), Vector3(-5.0, 0.85, 2.7), "wash_right", 75.0, 0, 3.0)
		await _cam_shot(Vector3(-5.6, 1.5, 2.9), Vector3(-5.1, 0.95, 1.6), "wash_deterg", 60.0, 0, 3.0)
		await _cam_shot(Vector3(-5.75, 1.45, 3.4), Vector3(-5.0, 0.85, 3.4), "wash_baskets", 60.0, 0, 3.0)
		await _cam_shot(Vector3(-6.4, 1.55, 2.4), Vector3(-4.9, 0.8, 4.0), "wash_front", 70.0, 0, 3.0)
	if only == "" or only == "eat":
		await _cam_shot(Vector3(7.2, 1.6, 0.1), Vector3(7.4, 0.95, -1.2), "eat_sink", 60.0, 0, 3.0)
		await _cam_shot(Vector3(7.0, 1.5, -0.35), Vector3(7.45, 0.85, -1.15), "eat_sink_near", 60.0, 0, 3.0)
		await _cam_shot(Vector3(6.6, 1.6, 0.9), Vector3(7.4, 0.9, -1.0), "eat_room", 80.0, 0, 3.0)
		await _cam_shot(Vector3(5.75, 1.5, -0.2), Vector3(8.3, 0.8, -0.6), "eat_right", 75.0, 0, 3.0)
		await _cam_shot(Vector3(8.5, 1.6, -0.6), Vector3(5.6, 0.9, -0.6), "eat_left", 75.0, 0, 3.0)
	if only == "" or only == "till":
		await _cam_shot(Vector3(7.1, 1.6, 3.3), Vector3(8.5, 1.4, 3.7), "till", 80.0, 0, 3.0)
		await _cam_shot(Vector3(7.3, 1.3, 2.6), Vector3(8.4, 2.0, 3.6), "till_up", 75.0, 0, 3.0)
		await _cam_shot(Vector3(7.5, 1.6, 4.4), Vector3(8.4, 0.7, 3.2), "till_back", 75.0, 0, 3.0)
		await _cam_shot(Vector3(8.45, 1.6, 2.95), Vector3(7.9, 0.9, 4.3), "till_clerk", 80.0, 0, 3.0)
	main.floors.phase = Floors.phase_now()
	main.floors.apply_weather()


## 1.14.3: 골목 세탁소 and the shop signs (--sacks).
func sacks() -> void:
	main._start_walk()
	await _wait(1.5)
	await _cam_shot(Vector3(-5.2, 1.7, 4.3), Vector3(-7.6, 0.95, 1.9), "lw_corner", 70.0)
	await _cam_shot(Vector3(-6.6, 1.0, 3.3), Vector3(-6.75, 0.65, 2.2), "drum", 45.0)
	await _cam_shot(Vector3(-5.75, 1.45, 3.3), Vector3(-5.05, 0.95, 3.28), "baskets", 60.0)
	for ph in ["day", "dusk", "night"]:
		main.floors.phase = ph
		main.floors.apply_weather()
		await _cam_shot(Vector3(4.0, 1.6, 7.6), Vector3(9.0, 2.2, 7.0), "end_right_" + ph, 80.0)
		await _cam_shot(Vector3(-2.0, 1.6, 7.2), Vector3(-9.0, 2.2, 7.0), "end_left_" + ph, 80.0)
		await _cam_shot(Vector3(2.5, 1.6, 9.0), Vector3(-1.5, 4.5, 4.7), "our_side_" + ph, 85.0)
	await _cam_shot(Vector3(-4.8, 1.6, 5.6), Vector3(-4.8, 2.2, 9.4), "sign_paper", 70.0)
	main.floors.phase = Floors.phase_now()
	main.floors.apply_weather()


## 1.14.3: only the pieces being worked on (--v1143b).
func v1143b() -> void:
	var o2 := Floors.O2
	main._start_walk()
	await _wait(1.0)
	await _cam_shot(Vector3(4.15, 1.25, 6.3), Vector3(4.15, 0.65, 4.8), "bins_alley", 50.0)
	await _cam_shot(Vector3(3.5, 1.5, 5.75), Vector3(4.2, 0.75, 4.8), "bins_side", 55.0)
	await _cam_shot(o2 + Vector3(-0.5, 1.4, -0.15), o2 + Vector3(-0.55, 0.95, -2.2), "vend_front", 60.0)
	await _cam_shot(o2 + Vector3(-1.1, 1.35, -0.85), o2 + Vector3(-0.45, 1.2, -1.75), "vend_close", 50.0)
	await _cam_shot(o2 + Vector3(0.0, 1.4, -0.75), o2 + Vector3(-0.2, 1.2, -1.75), "vend_panel", 40.0)
	await _cam_shot(o2 + Vector3(0.2, 1.4, -0.5), o2 + Vector3(-0.8, 0.6, -2.0), "vend_side", 55.0)
	main.floors.up.vend_drop("food_soda")
	await _wait(0.8)
	await _cam_shot(o2 + Vector3(-0.5, 0.9, -0.8), o2 + Vector3(-0.6, 0.35, -1.8), "vend_drop", 55.0)
	await _wait(2.0)
	main.floors.up.vend_drop("food_chips")
	await _wait(0.8)
	await _cam_shot(o2 + Vector3(-0.5, 0.7, -1.0), o2 + Vector3(-0.6, 0.3, -1.8), "vend_drop2", 50.0)
	await _cam_shot(o2 + Vector3(-1.1, 1.1, -1.2), o2 + Vector3(-1.15, 0.55, -2.2), "bins_lounge", 55.0)
	main.player.global_position = o2 + Vector3(-0.5, 0.1, -0.9)
	main._pause("vend")
	await _wait(1.5)
	await _shot("vend_page")
	main._unpause()
	main.player.global_position = ControlRoom.O3 + Vector3(-2.6, 0.1, -0.6)
	var cm: Comms = main.comms
	cm._radio = true
	main._pause("radio")
	await _wait(0.3)
	await _shot("radio_idle")
	cm.act("rd_say:3")
	await _wait(0.3)
	await _shot("radio_tx")
	await _wait(2.6)
	await _shot("radio_rx")
	main._unpause()
	main._pause("pa")
	main.hud.gear.sel = 2
	cm.pa_zone = 1
	await _wait(0.3)
	await _shot("pa_idle")
	cm.act("pa_say:2")
	await _wait(1.0)
	await _shot("pa_chime")
	await _wait(3.4)
	await _shot("pa_talk")
	main._unpause()
	cm.pa_stop()


## The announcement read aloud by the device's own voice, quietly (--tts).
func v1143_voice() -> void:
	var cm: Comms = main.comms
	main._start_walk()
	Save.data["sfx"] = 10
	Sfx.apply_sound()
	main.player.global_position = ControlRoom.O3 + Vector3(-2.6, 0.1, -0.6)
	await _wait(3.0)
	_check(Comms.clip("pa_3") != null, "녹음한 방송 목소리 있음")
	cm.pa_zone = 3
	var t0 := Time.get_ticks_msec()
	cm.pa_say(3)
	var seen: Array = []
	while not cm.pa_now.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		var s := str(cm.pa_now.stage)
		if seen.is_empty() or seen[-1][0] != s:
			seen.append([s, snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1)])
		await _wait(0.1)
	_check(seen.size() == 3 and float(seen[2][1]) < 11.0, "띵동댕동 → 목소리 → 끝: %s" % str(seen))
	cm.pa_say(1)
	await _wait(Comms.CHIME_LEN + 1.5)
	cm.act("pa_stop")
	_check(cm.pa_now.is_empty() and not cm._pa_say.playing, "방송 멈춤")


## 1.19.0: 같은 자리에 겹친 면 (색이 다른 두 면이 한 평면에서 겹쳐 번쩍이는 곳)을 건물 전체의 삼각형에서 찾는다.
## 방향이 같고 사이가 1.2 mm보다 좁고 4 cm² 넘게 겹치는 것만.
func coplanar(tag: String) -> int:
	var bucket := {}
	var tris := 0
	for nd in main.find_children("*", "MeshInstance3D", true, false):
		var mi := nd as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.has_meta("goods"):
			continue
		var skip := false
		var up: Node = mi
		while up != null and up != main:
			if up is Machine or up is Crew or up.has_meta("goods"):
				skip = true
				break
			up = up.get_parent()
		if skip:
			continue
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var m: Material = mi.get_active_material(s)
			if m is BaseMaterial3D and ((m as BaseMaterial3D).no_depth_test or (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and (m as BaseMaterial3D).albedo_color.a < 0.4):
				continue
			var ar: Array = mi.mesh.surface_get_arrays(s)
			if ar.is_empty() or ar[Mesh.ARRAY_VERTEX] == null:
				continue
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix := PackedInt32Array()
			if ar[Mesh.ARRAY_INDEX] != null:
				ix = ar[Mesh.ARRAY_INDEX]
			var cnt := ix.size() if ix.size() > 0 else vs.size()
			if cnt > 90000:
				continue
			for k in range(0, cnt - 2, 3):
				var a := vs[ix[k]] if ix.size() > 0 else vs[k]
				var b := vs[ix[k + 1]] if ix.size() > 0 else vs[k + 1]
				var c := vs[ix[k + 2]] if ix.size() > 0 else vs[k + 2]
				a = xf * a
				b = xf * b
				c = xf * c
				var cr := (c - a).cross(b - a)
				var ln := cr.length()
				if ln < 0.0008:
					continue
				tris += 1
				var nm := cr / ln
				var d := nm.dot(a)
				var key := Vector4i(roundi(nm.x * 60.0), roundi(nm.y * 60.0), roundi(nm.z * 60.0), floori(d / 0.0024))
				if not bucket.has(key):
					bucket[key] = []
				(bucket[key] as Array).append([a, b, c, nm, d, m, mi])
	print("COP triangles %d planes %d" % [tris, bucket.size()])
	var found := {}
	for key: Vector4i in bucket:
		var lst: Array = (bucket[key] as Array).duplicate()
		var own := lst.size()
		var nx := key + Vector4i(0, 0, 0, 1)
		if bucket.has(nx):
			lst.append_array(bucket[nx])
		var m0: Variant = lst[0][5]
		var mixed := false
		for e in lst:
			if e[5] != m0:
				mixed = true
				break
		if not mixed:
			continue
		var nm: Vector3 = lst[0][3]
		var ux := nm.cross(Vector3.UP if absf(nm.y) < 0.9 else Vector3.RIGHT).normalized()
		var uy := nm.cross(ux)
		var fl2: Array = []
		for q in lst.size():
			var e: Array = lst[q]
			var p := PackedVector2Array()
			for v: Vector3 in [e[0], e[1], e[2]]:
				p.append(Vector2(v.dot(ux), v.dot(uy)))
			if (p[1] - p[0]).cross(p[2] - p[0]) < 0.0:
				p = PackedVector2Array([p[0], p[2], p[1]])
			var r := Rect2(p[0], Vector2.ZERO).expand(p[1]).expand(p[2])
			fl2.append([r, p, e, q < own])
		fl2.sort_custom(func(x, y): return (x[0] as Rect2).position.x < (y[0] as Rect2).position.x)
		for i in fl2.size():
			var ra: Rect2 = fl2[i][0]
			var ea: Array = fl2[i][2]
			var j := i + 1
			while j < fl2.size() and (fl2[j][0] as Rect2).position.x < ra.end.x - 0.002:
				var eb: Array = fl2[j][2]
				var rb: Rect2 = fl2[j][0]
				var any: bool = fl2[i][3] or fl2[j][3]
				var pb: PackedVector2Array = fl2[j][1]
				j += 1
				if not any or ea[5] == eb[5] or absf(float(ea[4]) - float(eb[4])) > 0.0012 or (ea[3] as Vector3).dot(eb[3]) < 0.9995 or not ra.intersects(rb):
					continue
				var area := 0.0
				var at := Vector2.ZERO
				for pl: PackedVector2Array in Geometry2D.intersect_polygons(fl2[i][1] as PackedVector2Array, pb):
					var ar2 := 0.0
					for z in range(1, pl.size() - 1):
						ar2 += (pl[z] - pl[0]).cross(pl[z + 1] - pl[0]) / 2.0
					if absf(ar2) > area:
						area = absf(ar2)
						at = Vector2.ZERO
						for zz: Vector2 in pl:
							at += zz / float(pl.size())
				if area < 0.0004:
					continue
				var w: Vector3 = ux * at.x + uy * at.y + (ea[3] as Vector3) * float(ea[4])
				var names := [_cop_name(ea), _cop_name(eb)]
				names.sort()
				var id := "%s|%s|%d,%d,%d|%s" % [names[0], names[1], key.x, key.y, key.z, str((w * 2.0).round())]
				if not found.has(id):
					found[id] = [0.0, w, ea[3], names, float(ea[4]) - float(eb[4])]
				found[id][0] += area
	var rows: Array = found.values()
	rows.sort_custom(func(x, y): return x[0] > y[0])
	for r in rows:
		print("%s COP %6.1f cm2 at %s n %s gap %.1fmm  %s  x  %s" % [tag, float(r[0]) * 10000.0, str((r[1] as Vector3).snapped(Vector3.ONE * 0.001)), str((r[2] as Vector3).snapped(Vector3.ONE * 0.01)), float(r[4]) * 1000.0, r[3][0], r[3][1]])
	print("%s COP total %d" % [tag, rows.size()])
	return rows.size()


## 건물의 모든 삼각형을 파일로 (겹친 면을 밖에서 찾는다): meshes.json, tris.bin (float32 9개 + 번호)
func _dump_tris() -> void:
	var fl: Floors = main.floors
	for f in fl.wc.floors:
		(f as Node3D).visible = true
	for R in fl.wc.rooms:
		(R.node as Node3D).visible = true
	var wx := "clear"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wx="):
			wx = a.substr(5)
	fl.pick_weather(wx)
	await _wait(0.5)
	for f in fl.wc.floors:
		(f as Node3D).visible = true
	for R in fl.wc.rooms:
		(R.node as Node3D).visible = true
	var infos: Array = []
	var out := FileAccess.open(dir + "/tris.bin", FileAccess.WRITE)
	for nd in main.find_children("*", "MeshInstance3D", true, false):
		var mi := nd as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.has_meta("goods"):
			continue
		var skip := false
		var path := ""
		var up: Node = mi
		while up != null and up != main:
			if up is Machine or up is Crew or up.has_meta("goods"):
				skip = true
				break
			if path.length() < 60 and not str(up.name).begins_with("@"):
				path += "/" + str(up.name)
			up = up.get_parent()
		if skip:
			continue
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var m: Material = mi.get_active_material(s)
			var ar: Array = mi.mesh.surface_get_arrays(s)
			if ar.is_empty() or ar[Mesh.ARRAY_VERTEX] == null:
				continue
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix := PackedInt32Array()
			if ar[Mesh.ARRAY_INDEX] != null:
				ix = ar[Mesh.ARRAY_INDEX]
			var cnt := ix.size() if ix.size() > 0 else vs.size()
			if cnt > 60000:
				continue
			var clear := m is BaseMaterial3D and ((m as BaseMaterial3D).no_depth_test or (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA)
			var two := m is BaseMaterial3D and (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED
			infos.append([str(mi.get_meta("src", path)), _cop_name([0, 0, 0, 0, 0, m]), m.get_instance_id() if m != null else 0, clear, two])
			var buf := PackedFloat32Array()
			buf.resize(cnt / 3 * 10)
			var o := 0
			for k in range(0, cnt - 2, 3):
				for j in 3:
					var v := xf * (vs[ix[k + j]] if ix.size() > 0 else vs[k + j])
					buf[o] = v.x
					buf[o + 1] = v.y
					buf[o + 2] = v.z
					o += 3
				buf[o] = infos.size() - 1
				o += 1
			out.store_buffer(buf.to_byte_array())
	# 글자판: 글자가 든 네모 하나로
	for nd in main.find_children("*", "Label3D", true, false):
		var lb := nd as Label3D
		if not lb.is_visible_in_tree() or lb.text == "" or lb.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		var bb := lb.get_aabb()
		if bb.size.x < 0.01:
			continue
		var g := lb.global_transform
		var up2: Node = lb
		var pth := ""
		while up2 != null and up2 != main:
			if up2 is Crew or up2 is Machine:
				pth = "x"
				break
			up2 = up2.get_parent()
		if pth == "x":
			continue
		infos.append(["글자 " + lb.text.substr(0, 14).replace("\n", "/"), "label", lb.get_instance_id(), false, false, true])
		var c := [g * Vector3(bb.position.x, bb.position.y, 0), g * Vector3(bb.end.x, bb.position.y, 0), g * Vector3(bb.end.x, bb.end.y, 0), g * Vector3(bb.position.x, bb.end.y, 0)]
		var lf := PackedFloat32Array()
		for q in [[0, 2, 1], [0, 3, 2]]:
			for j in 3:
				var v: Vector3 = c[q[j]]
				lf.append_array([v.x, v.y, v.z])
			lf.append(infos.size() - 1)
		out.store_buffer(lf.to_byte_array())
	out.close()
	# 사람이 설 수 있는 자리 (보이는지 볼 때 쓰는 눈 위치)
	var eyes: Array = []
	for r in Crew.CLIP:
		var G: Dictionary = main.crew._grid(r)
		for y in range(1, int(G.h), 2):
			for x in range(1, int(G.w), 2):
				if not (G.g as AStarGrid2D).is_point_solid(Vector2i(x, y)):
					var w: Vector3 = main.crew._world(G, Vector2i(x, y))
					eyes.append([snappedf(w.x, 0.01), snappedf(w.z, 0.01)])
	var jf := FileAccess.open(dir + "/meshes.json", FileAccess.WRITE)
	jf.store_string(JSON.stringify({"m": infos, "eyes": eyes}))
	jf.close()
	print("DUMP meshes %d eyes %d" % [infos.size(), eyes.size()])


func _cop_name(e: Array) -> String:
	var m: Variant = e[5]
	var t := "?"
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		t = "#" + bm.albedo_color.to_html(false)
		if bm.albedo_texture != null:
			t += "/" + bm.albedo_texture.resource_path.get_file()
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			t += "~"
	elif m is ShaderMaterial:
		t = "shader"
	return t


## 1.19.0 (--v119 [--only=cop,doors,...])
func v119(only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	var fl: Floors = main.floors
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	if only == "dump":
		await _dump_tris()
		return
	if want.call("cop"):
		for wx in ["clear", "rain", "snow"]:
			fl.pick_weather(wx)
			await _wait(0.4)
			coplanar(wx)
	if want.call("doors"):
		await _door_shots()
	if only == "quick":
		await _quick119()
		return
	if want.call("look"):
		await _looks119()


## 1.19.0에서 바뀐 모습을 한 장씩: 운영진이 든 물건, 분식집, 화장실 간판과 안내판, 비 오는 도로, 대화창, 태블릿
func _looks119() -> void:
	var fl: Floors = main.floors
	var cr: Crew = main.crew
	var only_bell := OS.get_cmdline_user_args().has("--bell")
	for q: Array in [[3, "fold", "laundry"]] if only_bell else [[3, "mop", "shop"], [4, "mop", "hall2"], [8, "mop", "wc3"], [3, "wipe", "shop"], [4, "check", "hall2"], [4, "stock", "hall2"], [3, "fold", "laundry"], [7, "stir", "cart"]]:
		var k: int = q[0]
		var C: Dictionary = cr.c[k]
		for i in (C.spots as Array).size():
			if str(C.spots[i][2]) == q[1] and str(C.spots[i][4]) == q[2]:
				C.si = i
				break
		(C.n as Node3D).global_position = C.spots[C.si][0]
		C.path = []
		cr._start_work(k, 90.0)
		cr._relayer(k, fl.area_of((C.n as Node3D).position) in Floors.SU_IN)
		(C.n as Node3D).rotation.y = C.yaw
		var p: Vector3 = (C.n as Node3D).global_position
		var f := Basis(Vector3.UP, float(C.yaw)) * Vector3(0, 0, -1)
		var r := f.cross(Vector3.UP)
		if q[2] == "cart":
			await _cam_shot(Vector3(0.4, 1.5, 7.3), p + Vector3(0, 0.7, 0), "pig_front", 60.0)
			await _cam_shot(p + Vector3(1.9, 1.2, -0.02), p + Vector3(0, 0.9, -0.02), "pig_side", 60.0)
		else:
			await _cam_shot(p + f * 0.75 + r * 0.85 + Vector3(0, 0.75, 0), p + f * 0.15 + Vector3(0, 0.35, 0), "%s_%s" % [q[1], q[2]], 62.0, 0, 6.0)
	for f in [0] if only_bell else [0, 1, 2, 3]:
		var X := Restroom.xf(f)
		var o := X * (Vector3(0.68, 2.3, 1.815) if f == 0 else Vector3(-0.115, 2.3, 0))
		var nm := X.basis * (Vector3(0, 0, 1) if f == 0 else Vector3(-1, 0, 0))
		await _cam_shot(o + nm * 1.5 + Vector3(0.0, -0.7, 0) + X.basis * Vector3(0.0, 0, 0.0), o + Vector3(0, -0.25, 0), "wcsign_%d" % f, 72.0)
		if f < 2:
			for s: float in [1.0, -1.0]:
				await _cam_shot(X * Vector3(3.0, 1.45, s * 1.12), X * Vector3(5.0, 1.5, s * 1.12), "wcboard_%d%s" % [f, "m" if s > 0.0 else "w"], 62.0)
	var rr: Restroom = fl.wc
	rr.rooms[1].paper = 22.0
	rr.rooms[1].soap = 45.0
	rr.rooms[1].bells[1] = true
	rr.rooms[1].bell = 1
	rr.tick(1.1)
	await _wait(1.2)
	await _cam_shot(Restroom.xf(0) * Vector3(4.1, 1.72, -1.12), Restroom.xf(0) * Vector3(5.0, 1.72, -1.12), "wcbell", 48.0)
	rr.rooms[6].bells[0] = true
	rr.rooms[6].bell = 0
	await _cam_shot(Restroom.xf(0) * Vector3(2.0, 1.5, -1.12), Restroom.xf(0) * Vector3(5.0, 1.5, -1.5), "wcred", 75.0)
	main.player.global_position = Vector3(80.0, 0, 0.5)
	await _wait(1.0)
	await _cam_shot(Vector3(80.0, 1.6, 0.4), Vector3(80.0, 1.8, -3.3), "bellwall", 70.0)
	rr.bell_off(1)
	rr.bell_off(6)
	if only_bell:
		main.player.global_position = Vector3(1.0, 0, 2.6)
		(cr.c[3].n as Node3D).global_position = Vector3(0.2, 0, 1.0)
		main.yaw = 0.3
		cr.open_bar(3)
		cr._bar_say("안녕")
		await _wait(0.8)
		await _shot("bar")
		return
	fl.pick_weather("rain")
	await _wait(1.0)
	await _cam_shot(Vector3(-2.5, 1.6, 9.0), Vector3(0.8, 0, 6.9), "rain_a", 70.0)
	await _cam_shot(Vector3(3.5, 5.0, 8.6), Vector3(1.0, 0, 6.6), "rain_b", 75.0)
	fl.pick_weather("clear")
	main.player.global_position = Vector3(1.0, 0, 2.6)
	(cr.c[3].n as Node3D).global_position = Vector3(0.2, 0, 1.0)
	cr.c[3].yaw = PI
	main.yaw = 0.3
	cr.open_bar(3)
	await _wait(0.8)
	await _shot("bar")
	cr._bar_say("안녕")
	await _wait(0.8)
	cr._bar_say("비밀번호 알려 줘")
	await _wait(0.8)
	await _shot("bar2")
	cr.close_bar()
	main.hud.show_menu("tablet")
	for t in [0, 10]:
		main.hud.tablet.tab = t
		await _wait(0.5)
		await _shot("tab%d" % t)
	main.hud.hide_menu()


## 로그인 동의 · 이야기 칸 · 비상벨 · 물 · 날기 · 대피 훈련을 한 번에
func _quick119() -> void:
	var fl: Floors = main.floors
	var cr: Crew = main.crew
	var hud: Hud = main.hud
	# 메뉴에서 (게임이 멈춘 채) 로그인: 동의 → 브라우저의 대답을 받는다
	hud.show_menu("main")
	await _wait(0.3)
	main.google.no_browser = true
	hud.hide_menu()
	hud.show_login("menu")
	await _shot("login")
	hud.login_choice.emit("google")
	await _wait(0.2)
	_check(hud.consent_go.disabled and not hud.consent_all.button_pressed, "동의하기 전에는 로그인 단추가 꺼져 있음")
	await _shot("consent")
	hud.consent_all.button_pressed = true
	await _wait(0.2)
	_check(not hud.consent_go.disabled, "모두 동의하면 로그인할 수 있음")
	await _shot("consent_on")
	get_tree().paused = true
	hud.login_choice.emit("agree_go")
	_check(hud.login_waiting and main.google.busy, "브라우저 로그인 시작")
	var tcp := StreamPeerTCP.new()
	tcp.connect_to_host("127.0.0.1", main.google.port)
	for i in 60:
		tcp.poll()
		if tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			break
		await get_tree().process_frame
	tcp.put_data(("GET /cb?s=%s&t=%s HTTP/1.1\r\nHost: x\r\n\r\n" % [main.google.state(), "x".repeat(150)]).to_ascii_buffer())
	var t0 := Time.get_ticks_msec()
	while hud.login_waiting and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	_check(not hud.login_waiting, "게임이 멈춰 있어도 브라우저의 대답을 받음 (%d ms)" % (Time.get_ticks_msec() - t0))
	_check(str(Save.data.account) == "" and not Save.agreed(), "로그인이 안 되면 동의도 남지 않음")
	get_tree().paused = false
	Save.data.account = "tester@example.com"
	hud.show_consent("title")
	await _shot("consent_old")
	hud.login_choice.emit("leave")
	await _shot("leave")
	hud.login_choice.emit("back")
	await _shot("account")
	Save.agree()
	var rec := Save.parse_code(Save.export_code())
	_check(str((rec.agree as Dictionary).get("v", "")) == Save.POLICY, "동의한 때가 기록에 남음")
	Save.logout()
	_check(not Save.agreed(), "로그아웃하면 동의도 지워짐")
	hud.hide_login()
	get_tree().paused = false
	main.mode = "walk"
	# 화장실: 물 · 칸마다 따로 울리는 비상벨
	var rr: Restroom = fl.wc
	rr.use("wc_sink:0:0")
	_check(int(rr.rooms[0].wash) == 0, "물 틀기")
	rr.use("wc_sink:0:0")
	_check(int(rr.rooms[0].wash) == -1 and not (rr.rooms[0].tap as AudioStreamPlayer3D).playing, "다시 누르면 물이 꺼짐")
	rr.use("wc_bell:1:0")
	rr.use("wc_bell:1:2")
	_check(rr.bell_word(1) == "1 · 3번 칸", "비상벨 따로 울림: " + rr.bell_word(1))
	rr.bell_off(1, 0)
	_check(rr.bell_word(1) == "3번 칸", "한 칸만 끄기: " + rr.bell_word(1))
	var came := await _until(func() -> bool: return cr.c.any(func(C: Dictionary) -> bool: return str(C.why) != "" or str(C.ctx) == "bell"), 25.0)
	print("BELL helper: ", came)
	rr.bell_off(1)
	# 사람 수
	var by := {}
	for C in cr.c:
		if str(C.st) != "gone":
			var r := cr.region_of((C.n as Node3D).position)
			by[r] = int(by.get(r, 0)) + 1
	print("PEOPLE ", by)
	# 날기
	main.player.global_position = Vector3(1.0, 0, 2.6)
	(cr.c[3].n as Node3D).global_position = Vector3(0.2, 0, 1.0)
	cr.c[3].st = "wait"
	cr.c[3].wait = 60.0
	main.fly_test = true
	main.set_flying(true)
	main.player.global_position.y = 0.6
	var up := await _until(func() -> bool:
		main.player.global_position.y = 0.6
		return (cr.c[3].n as Node3D).position.y > 0.4, 6.0)
	_check(up, "내가 날면 곁의 운영진도 떠오름 (%.2f, %s)" % [(cr.c[3].n as Node3D).position.y, "%s fly %s want %.2f area %s" % [cr.c[3].st, main.flying, cr._want_y(3, main.player.global_position), fl.area_of((cr.c[3].n as Node3D).position)]])
	main.set_flying(false)
	main.player.global_position.y = 0.0
	# 이야기 칸
	main.yaw = 0.3
	cr.open_bar()
	await _wait(0.3)
	await _shot("say")
	cr.close_bar()
	cr.open_bar(3)
	for s in ["안녕", "아니요", "응", "ㅋㅋㅋ", "뭐 해?"]:
		cr._bar_say(s)
		await _wait(0.9)
	await _wait(0.3)
	await _shot("bar")
	cr.close_bar()
	var tg: Together = main.together
	tg._build_box()
	tg.chat_ok = true
	tg.voice_ok = true
	tg._update_box()
	tg._box.visible = true
	tg._log_line("지우", "어디야? 나 지금 2층 놀이방이야", false)
	tg._log_line("은율", "금방 갈게", true)
	tg._log_line("한나", "코인 다 썼는데 같이 오뎅 먹으러 갈 사람? 포장마차 앞에서 기다리고 있을게 빨리 와", false)
	await _wait(0.3)
	await _shot("friends")
	tg._box.visible = false
	for l in tg._lines:
		(l[0] as Control).visible = false
	# 대피 훈련
	main.player.global_position = Vector3(1.0, 0, 7.6)
	cr.drill_start()
	var all_out := await _until(func() -> bool: return cr._drill_in, 150.0)
	_check(all_out, "대피 훈련: 모두 골목으로 나옴 (%d초)" % roundi(cr._t - cr.drill_t))
	if not all_out:
		for k in cr.c.size():
			print("DRILL ", cr.nm(k), " ", cr.c[k].st, " ", cr.region_of((cr.c[k].n as Node3D).position), " ", (cr.c[k].n as Node3D).position)
	await _cam_shot(Crew.MUSTER + Vector3(3.0, 2.0, -3.4), Crew.MUSTER + Vector3(3.0, 0.6, 0.5), "drill", 80.0)
	cr.drill_stop()
	await _wait(6.0)
	print("AFTER ", cr.c.map(func(C: Dictionary) -> String: return str(C.st)))


## 문마다: 닫힌 모습 앞뒤, 열린 모습 앞뒤
func _door_shots() -> void:
	var fl: Floors = main.floors
	var list: Array = []
	for id: String in fl.doors:
		var d: Dictionary = fl.doors[id]
		list.append([id, d.pivot, float(d.w), float(d.rot), float(d.swing)])
	for k: String in fl.ctrl._doors:
		list.append(["ctrl_" + k, fl.ctrl._doors[k][0], 0.8, float(fl.ctrl._doors[k][1]), 95.0 if k == "a" else 95.0])
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--door="):
			only = a.substr(7)
	for e: Array in list:
		if only != "" and not str(e[0]) in only.split(","):
			continue
		var pv: Node3D = e[1]
		var mid: Vector3 = pv.global_position + Basis(Vector3.UP, deg_to_rad(pv.global_rotation_degrees.y)) * Vector3(float(e[2]) / 2.0, 1.15, 0)
		var nm := Basis(Vector3.UP, deg_to_rad(pv.global_rotation_degrees.y)) * Vector3(0, 0, 1)
		print("DOOR %s at %s n %s" % [e[0], str(mid.snapped(Vector3.ONE * 0.01)), str(nm.snapped(Vector3.ONE * 0.01))])
		for st in ["shut", "open"]:
			if st == "open":
				if str(e[0]).begins_with("ctrl"):
					pv.rotation_degrees.y = float(e[3]) + float(e[4]) * (1.0)
				else:
					pv.rotation_degrees.y = float(e[3]) + float(e[4])
			for sd in [1.0, -1.0]:
				await _cam_shot(mid + nm * sd * 1.25 + Vector3(0, 0.35, 0), mid, "%s_%s_%s" % [e[0], st, "f" if sd > 0.0 else "b"], 78.0)
		pv.rotation_degrees.y = float(e[3])


## 1.24.4: 태블릿 문화회관 지도, 상황실의 문화회관 카메라, 대강당 뒷문이 열리고 닫힘
func _aud244() -> void:
	var fl: Floors = main.floors
	var tb: Tablet = main.hud.tablet
	main.tablet_test = true
	main.open_tablet()
	tb.tab = 0
	tb._press("fl:%d" % Tablet.AUD_MAP)
	await _frames(20)
	await _shot("tab_aud")
	tb._press("mz:in")
	await _frames(8)
	await _shot("tab_aud_z")
	main.hud.act.emit("resume")
	await _wait(0.5)
	var o3 := ControlRoom.O3
	main.player.global_position = o3 + Vector3(0, 0, 0.35)
	_look(o3 + Vector3(0, 0, 0.35), 0.0)
	await _wait(1.0)
	fl.ctrl.set_active(true)
	main._enter_inspect("cctv")
	await _wait(1.2)
	for i in [21, 24, 27, 28, 33, 35]:
		fl.ctrl.select(i)
		await _wait(1.0)
		await _shot("cc_%d" % (i + 1))
	main._set_mode("walk")
	await _wait(0.4)
	# 대강당 뒷문: 로비에서 걸어가면 열리고, 멀어지면 닫힌다
	var a: Node3D = fl.get("aud")
	var hd: Array = a.get("hall_doors")
	_check(hd.size() >= 5, "대강당 뒷문 %d짝" % hd.size())
	var c: Vector3 = hd[0][1]
	main.player.global_position = c + Vector3(0, 0, 3.0)
	await _wait(0.6)
	_check(not bool(fl.doors[hd[0][0]].open), "멀리서는 닫혀 있음")
	main.player.global_position = c + Vector3(0, 0, 1.0)
	await _wait(1.2)
	_check(bool(fl.doors[hd[0][0]].open), "가까이 가면 열림")
	await _cam_shot(c + Vector3(0.0, 1.6, 2.6), c + Vector3(0, 1.1, 0), "hdoor_open", 70.0)
	main.player.global_position = c + Vector3(0, 0, 5.0)
	await _wait(2.0)
	_check(not bool(fl.doors[hd[0][0]].open), "멀어지면 닫힘")


## 1.20.0 (--v120 [--only=look|walk])
func v120(only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	if only != "walk":
		await _look120(OS.get_cmdline_user_args().has("--short"))
	if only != "look":
		await _walk120()
	main.get_tree().quit()


func _look120(short: bool) -> void:
	var fl: Floors = main.floors
	for q: Array in [["in", Vector3(77.0, 1.6, 3.0), Vector3(82.5, 1.1, -0.8), 78.0], ["hall", Vector3(84.3, 1.6, 2.2), Vector3(87.2, 2.2, -3.4), 82.0],
			["stairs", Vector3(84.5, 1.6, -2.6), Vector3(88.0, 1.8, 3.2), 82.0], ["school", Vector3(84.7, 1.6, 1.7), Vector3(84.72, 1.65, 3.5), 60.0],
			["glass", Vector3(86.2, 1.6, 1.6), Vector3(89.5, 1.2, -1.4), 78.0], ["server", Vector3(91.0, 1.6, 3.1), Vector3(91.0, 1.1, -2.5), 80.0],
			["loft", Vector3(89.1, 3.9, 3.1), Vector3(91.6, 3.1, -2.4), 84.0], ["over", Vector3(92.4, 4.1, -2.9), Vector3(86.5, 2.0, 1.2), 84.0],
			["ups", Vector3(86.4, 1.5, -2.0), Vector3(86.4, 1.6, -3.5), 80.0], ["desks", Vector3(84.6, 2.2, -0.2), Vector3(78.0, 0.8, 1.6), 78.0], ["side", Vector3(85.9, 1.6, 0.6), Vector3(84.1, 2.0, -2.4), 76.0],
			["super", Vector3(6.7, 1.6, 3.0), Vector3(5.2, 1.45, 3.9), 60.0], ["super2", Vector3(7.6, 1.55, 4.2), Vector3(6.9, 2.0, 2.0), 80.0],
			["laundry", Vector3(-5.6, 1.6, 4.2), Vector3(-6.4, 1.8, 1.4), 78.0], ["lactl", Vector3(-6.9, 1.6, 3.7), Vector3(-8.1, 1.4, 4.1), 55.0], ["cart", Vector3(-0.5, 1.6, 6.3), Vector3(0.1, 1.5, 8.5), 62.0]]:
		if short and not (q[0] in OS.get_environment("SHOTS").split(",")):
			continue
		main.player.global_position = Vector3(q[1].x, 0, q[1].z)
		await _frames(50 if q[1].x > 60.0 else 20)
		await _cam_shot(q[1], q[2], q[0], q[3], 0, 0.6)
	if short:
		return
	main.player.global_position = Vector3(77.5, 0, 2.5)
	await _frames(10)
	for pg in ["hvac", "tablet"]:
		main.call("_pause", pg)
		await _frames(12)
		if pg == "tablet":
			main.hud.tablet.tab = 5
			main.hud.tablet.queue_redraw()
			await _frames(6)
			await _shot("tab_air")
			main.hud.tablet.tab = 0
			main.hud.tablet._map_i = 2
			main.hud.tablet.queue_redraw()
			await _frames(90)
			await _shot("tab_map")
		else:
			await _shot("hvac")
		main.hud.act.emit("resume")
		await _frames(10)


func _frames(n2: int) -> void:
	for i in n2:
		await main.get_tree().process_frame


func _walk120() -> void:
	var fl: Floors = main.floors
	var cr: Crew = main.crew
	# 계단을 걸어 올라갔다가 내려온다
	var pl: CharacterBody3D = main.player
	pl.global_position = Vector3(84.4, 0, 2.93)
	main.yaw = -PI / 2.0
	main.pitch = 0.0
	Input.action_press("fwd", 1.0)
	var t0 := Time.get_ticks_msec()
	while pl.global_position.x < 89.6 and Time.get_ticks_msec() - t0 < 12000:
		await main.get_tree().physics_frame
	Input.action_release("fwd")
	await _frames(20)
	_check(absf(pl.global_position.y - 2.3) < 0.01 and Annex.is_up(pl.global_position), "계단을 걸어 3.5층으로: " + str(pl.global_position))
	_check(main.tel.near() == 9, "3.5층 전화: %d" % main.tel.near())
	# 부르면 3.5층까지 온다
	var who: int = cr.send(pl.global_position, 3)
	t0 = Time.get_ticks_msec()
	cr.fast = 6.0
	while who >= 0 and Time.get_ticks_msec() - t0 < 45000:
		await main.get_tree().process_frame
		if Annex.is_up((cr.c[who].n as Node3D).position) and str(cr.c[who].st) == "stay":
			break
	_check(who >= 0 and Annex.is_up((cr.c[who].n as Node3D).position), "운영진이 3.5층까지 올라온다: %s %s" % [who, (cr.c[maxi(who, 0)].n as Node3D).position])
	cr.fast = 1.0
	await _frames(20)
	await _cam_shot(Vector3(92.2, 4.0, 1.4), (cr.c[maxi(who, 0)].n as Node3D).position + Vector3(0, 0.6, 0), "crew_up", 70.0)
	pl.global_position = Vector3(89.6, 2.3, 2.93)
	await _frames(5)
	main.yaw = PI / 2.0
	Input.action_press("fwd", 1.0)
	t0 = Time.get_ticks_msec()
	while pl.global_position.x > 84.2 and Time.get_ticks_msec() - t0 < 12000:
		await main.get_tree().physics_frame
	Input.action_release("fwd")
	_check(pl.global_position.y < 0.01 and pl.global_position.x < 84.4, "걸어서 내려오기: " + str(pl.global_position))
	cr.go_back(who)
	cr.fast = 6.0
	t0 = Time.get_ticks_msec()
	while Annex.is_up((cr.c[who].n as Node3D).position) and Time.get_ticks_msec() - t0 < 30000:
		await main.get_tree().process_frame
	_check(not Annex.is_up((cr.c[who].n as Node3D).position), "운영진이 내려간다: " + str((cr.c[who].n as Node3D).position))
	cr.fast = 1.0
	# 서버실 · 길 지도
	pl.global_position = Vector3(89.15, 0, 1.9)
	await _frames(5)
	_check(main.tel.near() == 10, "서버실 전화: %d" % main.tel.near())
	for p: Array in [["f3", Vector3(89.2, 0, -1.0)], ["f3", Vector3(91.0, 0, 0.4)], ["f3", Vector3(86.4, 0, -2.7)], ["f35", Vector3(90.6, 2.3, -2.75)], ["f3", Vector3(85.3, 0, 2.93)], ["f35", Vector3(89.15, 2.3, 2.93)]]:
		_check(not cr._solid(cr._grid(p[0]), p[1]), "걸어서 닿는 자리 %s %s" % p)
	# 골목 가게의 에어컨과 전등
	fl.hvac.press("ac:3:toggle")
	fl.hvac.press("lamp:super")
	_check(bool(fl.hvac.info(3).on) and not main.lamp_on("super"), "상황실 제어기로 슈퍼 에어컨 켜기 · 불 끄기")
	fl.hvac.press("ac:3:toggle")
	fl.hvac.press("lamp:super")
	fl.hvac.press("ac:-1:off")
	_check(not fl.hvac.any_on(), "여섯 곳 모두 끄기")
	if OS.get_cmdline_user_args().has("--board"):
		pl.global_position = Vector3(84.7, 0, 1.5)
		t0 = Time.get_ticks_msec()
		while fl.ctrl.annex._sch.is_empty() and Time.get_ticks_msec() - t0 < 65000:
			await main.get_tree().process_frame
		_check(not fl.ctrl.annex._sch.is_empty(), "학교 시설 신고 현황을 받았다")
		await _frames(20)
		await _cam_shot(Vector3(84.72, 1.7, 2.3), Vector3(84.72, 1.7, 3.5), "board", 50.0)


func v122(only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	if only in ["", "map"]:
		await _map122()
	main.get_tree().quit()


## 1.24: 큰길 인도를 따라 걷고, 빵집 (자동문)과 꽃집에 들어갔다 나오고, 국수집은 막혀 있다. 큰길의 눈이 따라온다
func _shops124() -> void:
	main.floors.pick_weather("snow")
	var walk := func(from: Vector3, to: Vector3, secs: float) -> bool:
		main.player.global_position = from
		main.yaw = atan2(-(to.x - from.x), -(to.z - from.z))
		await _wait(0.15)
		Input.action_press("fwd")
		var t := 0.0
		while t < secs and Vector2(main.player.global_position.x - to.x, main.player.global_position.z - to.z).length() > 0.25:
			main.yaw = atan2(-(to.x - main.player.global_position.x), -(to.z - main.player.global_position.z))
			await get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("fwd")
		if t >= secs:
			print("  stopped at ", main.player.global_position)
		return t < secs
	_check(await walk.call(Vector3(-11.0, 0, 12.6), Vector3(-11.0, 0, 31.6), 34.0), "큰길 인도를 따라 꽃집 앞까지 걸어감")
	_check(await walk.call(Vector3(-11.0, 0, 0.0), Vector3(-11.0, 0, -15.3), 26.0), "반대쪽으로 국수집 앞까지 걸어감")
	# 1.24.1: 국수집도 자동문으로 들어가 주방 앞 선반에서 시킨다
	var nr: Rect2 = Street.rooms.get("noodle", Rect2())
	_check(nr.size.x > 2.0, "국수집 안 자리 (%s)" % nr)
	var nd: Array = []
	for d: Array in main.floors.street._doors:
		if nr.grow(0.5).has_point(Vector2((d[3] as Vector3).x, (d[3] as Vector3).z)):
			nd = d
	_check(not nd.is_empty(), "국수집 자동문")
	if not nd.is_empty():
		var dc: Vector3 = nd[3]
		_check(await walk.call(Vector3(-11.0, 0, dc.z), Vector3(dc.x + 1.6, 0, dc.z), 8.0), "국수집 자동문으로 들어감")
		_check(main.area == "noodle", "국수집 안 (%s)" % main.area)
		await _wait(0.4)
		await _shot("in_noodle")
		var us: StaticBody3D = main.floors.usables.get("noodle")
		_check(us != null, "국수집 주문하는 곳")
		Save.data.coins = maxi(int(Save.data.coins), 10)
		var had := Food.count("food_janchi")
		main._eat("food_janchi")
		await _wait(0.6)
		_check(Food.count("food_janchi") == had + 1, "잔치국수를 사 먹음")
		main.hud.hide_menu()
		main._unpause()
		await _wait(0.3)
		_check(await walk.call(Vector3(dc.x + 1.6, 0, dc.z), Vector3(-11.0, 0, dc.z), 8.0), "국수집에서 나옴")
	_check(await walk.call(Vector3(-11.0, 0, 21.0), Vector3(-7.6, 0, 21.0), 8.0), "빵집 자동문으로 들어감")
	_check(main.area == "bakery" and main.floors.area_of(main.player.global_position) == "bakery", "빵집 안 (%s)" % main.area)
	await _wait(0.5)
	await _shot("in_bakery")
	_check(await walk.call(Vector3(-7.6, 0, 21.0), Vector3(-7.2, 0, 18.6), 6.0), "빵집 안을 돌아다님")
	_check(not await walk.call(Vector3(-7.2, 0, 18.6), Vector3(-5.3, 0, 18.6), 3.0), "계산대 뒤로는 못 감")
	_check(await walk.call(Vector3(-7.6, 0, 21.0), Vector3(-11.0, 0, 21.0), 8.0), "빵집에서 나옴")
	main.player.global_position = Vector3(-11.0, 0, 24.0)
	await _wait(2.0)
	var bdoor: Array = []
	for d: Array in main.floors.street._doors:
		if absf((d[3] as Vector3).z - 21.0) < 2.5:
			bdoor = d
	_check(not bdoor.is_empty() and int((bdoor[4] as StaticBody3D).collision_layer) == 8, "자동문이 다시 닫힘")
	_check(await walk.call(Vector3(-11.0, 0, 29.6), Vector3(-7.8, 0, 28.6), 8.0), "꽃집으로 들어감")
	_check(main.area == "florist", "꽃집 안 (%s)" % main.area)
	var g: GPUParticles3D = main.floors.street.wx_fx[1]
	_check(absf(g.position.z - 22.0) < 0.1, "큰길의 눈이 꽃집 쪽으로 따라옴 (z %.1f)" % g.position.z)
	_check(await walk.call(Vector3(-7.8, 0, 28.6), Vector3(-11.0, 0, 29.6), 8.0), "꽃집에서 나옴")
	main.floors.pick_weather("")


## 1.23: Shift+P 관전, 큰길에서 걸어오는 손님, 여러 곳을 도는 운영진
func v123(only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	if only in ["", "ghost"]:
		await _ghost123()
	if only in ["", "guest"]:
		await _guest123()
	if only in ["", "route"]:
		await _route123()
	if only == "fps":
		await _fps123()
	if only == "audwalk":
		await _audwalk()
	if only == "talk":
		# 운영진에게 말을 걸어 대답을 그대로 찍는다 (--talk=<한 줄에 한 마디인 파일>, --k=운영진 번호)
		var cr: Crew = main.crew
		var k := 0
		var lines: PackedStringArray = []
		for ua: String in OS.get_cmdline_user_args():
			if ua.begins_with("--k="):
				k = int(ua.get_slice("=", 1))
			if ua.begins_with("--talk="):
				lines = FileAccess.get_file_as_string(ua.substr(7)).split("\n")
		for ln: String in lines:
			ln = ln.strip_edges()
			if ln == "":
				continue
			var n: Node3D = cr.c[k].n
			main.player.global_position = n.global_position + Vector3(1.2, 0, 0)
			var r := cr.hear(ln, k)
			print("TALK 나: %s\nTALK %s: %s" % [ln, Crew.NAMES[k] if k < Crew.NAMES.size() else str(k), r])
			await _wait(1.2)
	if only == "dex":
		# 도감 묶음마다 한 장 (--dexown 이면 다 모은 상태로)
		if "--dexown" in OS.get_cmdline_user_args():
			for t in Plush.TYPES:
				Save.data.owned[t.id] = 1 + randi() % 3
		for cc: Array in Dex.cats():
			main.dex.cat = str(cc[0])
			main.dex.open()
			await _wait(2.5)
			await _shot("dex_" + str(cc[0]))
			main.dex.close_dex()
			await _wait(0.3)
	if only == "aud244":
		await _aud244()
	if only == "shops":
		await _shops124()
	if only == "show":
		await _show124()
	if only == "mirror":
		var cr: Crew = main.crew
		for k in [0, 3]:
			(cr.c[k].n as Node3D).visible = true
			(cr.c[k].n as Node3D).global_position = Vector3(-6.2 + k * 0.5, 0, 7.4 - k * 0.6)
			cr.c[k].st = "wait"
			cr.c[k].wait = 200.0
		main.player.global_position = Vector3(-7.2, 0, 7.6)
		main.yaw = deg_to_rad(110.0)
		main.pitch = 0.32
		main.fov_to = 30.0
		await _wait(1.5)
		await _shot("rm_people")
		var lay := {}
		for g in (cr.c[0].n as Node).find_children("*", "GeometryInstance3D", true, false):
			if not (g is Label3D):
				lay[(g as GeometryInstance3D).layers] = true
		_check(lay.size() > 0 and lay.keys().all(func(v: int) -> bool: return v & RoadMirror.PEOPLE != 0), "운영진 몸은 반사경에 비침 %s" % str(lay.keys()))
		main.fov_to = 70.0
		main.player.global_position = Floors.OB + Vector3(-4.3, 0, 0.5)
		main.yaw = PI * 0.5 + 0.25
		main.pitch = -0.05
		await _wait(1.5)
		await _shot("dev_mirror")
	print("V123 done, fails: ", fails)
	main.get_tree().quit()


## 1.24.1: 문화회관 일정 · 객석 손님 · 무대
func _show124() -> void:
	var aud: Node3D = main.floors.aud
	var sh: Node3D = aud.shows
	var eve: Dictionary = AudShow.SHOWS[5]
	main.player.global_position = Vector3(-3.0, 0, 7.0)
	AudShow.force_wd = 2
	AudShow.force_min = 1185.0
	await _wait(1.2)
	var n0 := int(sh.H[0].n)
	var want: int = sh.want_n(0, eve, 1185.0)
	_check(n0 == want and n0 > 100, "밖에 있어도 저녁 음악회 손님이 앉아 있음 %d명 (%d)" % [n0, want])
	var k0 := int(sh.H[0].order[0])
	var u: CollisionObject3D = main.floors.usables["sit:%d" % k0]
	_check(sh.seated.has(k0) and u.collision_layer == 0, "손님 자리는 앉을 수 없음")
	_check(float(aud._fold_a.get(k0, 1.0)) == 0.0, "손님 자리 방석이 내려와 있음")
	_check(float(aud.curtain_to) == 0.0 and float(aud.lv_to.house) == 0.0 and bool(aud.bgm_on), "공연 중: 막 열림 · 객석 등 꺼짐 · 음악")
	_check(sh._pianist.visible and (sh._players[3] as Node3D).visible and sh._piano.visible, "피아노와 현악 사중주 연주자")
	var reserved: Array = aud._reserved.keys()
	_check(not reserved.is_empty() and reserved.all(func(r: int) -> bool: return not sh.seated.has(r)), "유보석은 비어 있음")
	# 들어가서 손님 자리에 앉으면 손님이 비켜 준다
	main.player.global_position = Vector3(160.0, 1.27, 8.0)
	await _wait(1.5)
	u.collision_layer = 16
	main.sit_down(k0)
	await _wait(1.5)
	_check(not sh.seated.has(k0) and (sh.H[0].tk as Dictionary).has(0), "내가 앉은 자리의 손님은 비켜 줌")
	main.stand_up()
	await _wait(1.5)
	_check(sh.seated.has(k0) and u.collision_layer == 0, "일어나면 손님이 다시 앉음")
	# 끝: 박수 받고 막이 닫히고, 손님이 걸어 나간다
	AudShow.force_min = 1260.05
	await _wait(1.2)
	_check(float(aud.lv_to.house) == 0.3 and not bool(aud.bgm_on), "끝나면 인사 조명 · 음악 끔")
	AudShow.force_min = 1262.0
	await _wait(2.5)
	var outs := (sh._wk as Array).filter(func(w: Dictionary) -> bool: return bool(w.out)).size()
	_check(outs > 0 and float(aud.curtain_to) == 1.0, "막이 닫히고 손님 %d명이 걸어 나감" % outs)
	await _shot("show_leave")
	# 다 나가면 다시 빈 무대
	main.player.global_position = Vector3(-3.0, 0, 7.0)
	AudShow.force_min = 1300.0
	await _wait(1.5)
	_check(int(sh.H[0].n) == 0 and sh.seated.is_empty() and u.collision_layer == 16 and (sh._wk as Array).is_empty(), "다 나가고 의자에 다시 앉을 수 있음")
	_check(float(aud.curtain_to) == 0.0 and not bool(aud.bgm_on) and not sh._piano.visible, "빈 무대로 돌아옴")
	# 문 열 때 안에 있으면 손님이 걸어 들어와 앉는다
	AudShow.force_min = 1150.0
	main.player.global_position = Vector3(160.0, 2.25, 21.0)
	await _wait(1.5)
	AudShow.force_min = 1153.0
	await _wait(2.0)
	var ins := (sh._wk as Array).filter(func(w: Dictionary) -> bool: return not bool(w.out))
	_check(ins.size() > 0, "손님 %d명이 걸어 들어옴" % ins.size())
	if ins.size() > 0:
		var w0: Dictionary = ins[0]
		var kk := int(sh.H[int(w0.h)].order[int(w0.p)])
		_check(not sh.seated.has(kk), "걷는 동안은 그 자리가 비어 있음")
		var t0 := Time.get_ticks_msec()
		while (sh._wk as Array).has(w0) and Time.get_ticks_msec() - t0 < 60000:
			await _wait(0.5)
		_check(sh.seated.has(kk), "걸어 들어온 손님이 자리에 앉음 (%.0f초)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _shot("show_walk_in")
	# 소강당: 강연 (강연자 · 화면 장), 영화 (어두워짐 · 영화 화면), 인형극
	main.player.global_position = Vector3(-3.0, 0, 7.0)
	AudShow.force_min = 1170.0
	await _wait(1.2)
	main.player.global_position = Vector3(180.0, 2.25, 12.0)
	await _wait(1.5)
	_check(sh._speaker.visible and int(sh._talk_pg) == 7, "이야기 마당: 강연자 · 7장째 화면 (%d)" % int(sh._talk_pg))
	main.player.global_position = Vector3(-3.0, 0, 7.0)
	await _wait(1.0)
	AudShow.force_wd = 6
	AudShow.force_min = 870.0
	await _wait(1.2)
	_check(not sh._speaker.visible and aud._slide_m.albedo_texture == sh._film_vp.get_texture() and float(sh._small_k) < 0.1, "영화제: 영화 화면 · 어두운 객석")
	AudShow.force_wd = 0
	AudShow.force_min = 680.0
	await _wait(1.2)
	_check(sh._booth.visible and (sh._puppets[0] as Node3D).visible and aud._slide_m.albedo_texture != sh._film_vp.get_texture(), "인형극 무대와 인형")
	AudShow.force_min = 900.0
	await _wait(1.2)
	_check(not sh._booth.visible and int(sh.H[1].n) == 0, "인형극이 끝나고 소강당이 빔")
	AudShow.force_min = -1.0
	AudShow.force_wd = -1


## 카메라에 들어오는 것을 묶음(main 아래 · floors 아래 둘째 단)마다: 삼각형 수와 면 수(그리는 횟수 어림), 그림자 등 수
var _faces_c := {}
func _breakdown(tag: String) -> void:
	var cam := main.get_viewport().get_camera_3d()
	var planes := cam.get_frustum()
	var groups := {}
	var st: Array = [main]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		if nd is Node3D and not (nd as Node3D).visible:
			continue
		if nd is SubViewport:
			continue
		st.append_array(nd.get_children())
		if not (nd is GeometryInstance3D) or nd is Label3D:
			continue
		var gi := nd as GeometryInstance3D
		var box: AABB = gi.global_transform * gi.get_aabb()
		var out := false
		for pl: Plane in planes:
			var all := true
			for i in 8:
				if not pl.is_point_over(box.get_endpoint(i)):
					all = false
					break
			if all:
				out = true
				break
		if out:
			continue
		if gi.visibility_range_end > 0.0 and box.get_center().distance_to(cam.global_position) > gi.visibility_range_end:
			continue
		var mesh: Mesh = null
		var mul := 1
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			mul = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		if mesh == null:
			continue
		if not _faces_c.has(mesh):
			_faces_c[mesh] = mesh.get_faces().size() / 3
		var path := str(main.get_path_to(nd)).split("/")
		var key := path[0] + ("/" + path[1] if path.size() > 2 else "")
		if path[0] == str(main.get_path_to(main.floors)) and path.size() > 2:
			key = "floors/" + path[1] + (("/" + path[2]) if path.size() > 3 else "")
		var g: Array = groups.get(key, [0, 0, 0])
		g[0] = int(g[0]) + int(_faces_c[mesh]) * mul
		g[1] = int(g[1]) + mesh.get_surface_count()
		g[2] = int(g[2]) + 1
		groups[key] = g
	var keys := groups.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return int(groups[x][0]) > int(groups[y][0]))
	var lights := 0
	for l: Node in main.find_children("*", "Light3D", true, false):
		if (l as Light3D).is_visible_in_tree() and (l as Light3D).shadow_enabled and (l as Node3D).global_position.distance_to(cam.global_position) < 30.0:
			lights += 1
	print("BRK %s  shadow lights within 30m: %d" % [tag, lights])
	for k: String in keys.slice(0, 10):
		var g: Array = groups[k]
		print("BRK   %-40s tris %6dk  surf %4d  nodes %4d" % [k, int(g[0]) / 1000, int(g[1]), int(g[2])])
	keys.sort_custom(func(x: String, y: String) -> bool: return int(groups[x][1]) > int(groups[y][1]))
	for k: String in keys.slice(0, 8):
		var g: Array = groups[k]
		var one: Node = main.get_node_or_null(k.replace("floors/", str(main.get_path_to(main.floors)) + "/"))
		var hint := ""
		if one != null:
			for c: Node in one.get_children():
				if c is Node3D:
					hint = "%s %s" % [c.get_class(), str((c as Node3D).global_position.snapped(Vector3.ONE * 0.1))]
					break
		if one != null and one.get_script() != null:
			hint += " " + str((one.get_script() as Script).resource_path)
		print("BRK  S%-40s tris %6dk  surf %4d  nodes %4d  %s" % [k, int(g[0]) / 1000, int(g[1]), int(g[2]), hint])


## 자리마다 3초 동안의 화면 수와 그리는 횟수
## 1.24.2: 문화회관 로비 계단으로 2층에 올라가 부조종실과 발코니에 걸어 들어간다
func _audwalk() -> void:
	var O := Vector3(160, 0, 0)
	var L := 2.25
	var M := 6.65
	var awt := ""
	for ua: String in OS.get_cmdline_user_args():
		if ua.begins_with("--awtag="):
			awt = ua.substr(8)
	var go := func(pts: Array, tag: String) -> void:
		if awt != "" and not tag.begins_with(awt):
			return
		main.player.global_position = O + (pts[0] as Vector3)
		await _wait(0.3)
		for i in range(1, pts.size()):
			var to: Vector3 = O + (pts[i] as Vector3)
			main.yaw = atan2(-(to.x - main.player.global_position.x), -(to.z - main.player.global_position.z))
			Input.action_press("fwd")
			var t := 0.0
			while t < 14.0 and Vector2(main.player.global_position.x - to.x, main.player.global_position.z - to.z).length() > 0.3:
				main.yaw = atan2(-(to.x - main.player.global_position.x), -(to.z - main.player.global_position.z))
				await get_tree().physics_frame
				t += 1.0 / 60.0
			Input.action_release("fwd")
			var ok := t < 14.0 and absf(main.player.global_position.y - to.y) < 0.5
			_check(ok, "%s %d번째 점 %s까지 (지금 %s)" % [tag, i, str(to - O), str((main.player.global_position - O).snapped(Vector3.ONE * 0.01))])
			if not ok:
				var pb := main.player as CharacterBody3D
				print("MASK ", pb.collision_mask, " layer ", pb.collision_layer, " shapes ", pb.get_child_count())
				for ch in pb.get_children():
					if ch is CollisionShape3D:
						print("SHAPE ", (ch as CollisionShape3D).shape, " ", (ch as CollisionShape3D).position, " dis ", (ch as CollisionShape3D).disabled)
				var kc := pb.move_and_collide(Vector3(to.x - pb.global_position.x, -0.01, to.z - pb.global_position.z).normalized() * 0.1 + Vector3(0, -0.15, 0), true)
				if kc != null:
					var cc: Object = kc.get_collider()
					print("KC ", cc, " ", (cc as Node).get_path() if cc is Node else "", " at ", kc.get_position() - O, " n ", kc.get_normal())
					if cc is CollisionObject3D:
						for ch in (cc as Node).get_children():
							if ch is CollisionShape3D:
								print("  KS ", (ch as CollisionShape3D).shape, " ", ((ch as CollisionShape3D).shape as BoxShape3D).size if (ch as CollisionShape3D).shape is BoxShape3D else Vector3.ZERO, " at ", (ch as CollisionShape3D).global_position - O)
				var ss: PhysicsDirectSpaceState3D = (main.player as Node3D).get_world_3d().direct_space_state
				var qp := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.24
				cap.height = 1.6
				qp.shape = cap
				qp.collision_mask = 8 | 64
				qp.transform = Transform3D(Basis.IDENTITY, main.player.global_position + Vector3(0, 0.79, -0.05))
				for hit: Dictionary in ss.intersect_shape(qp, 16):
					var co: Object = hit.collider
					var desc := str(co)
					if co is CollisionObject3D:
						var cb := co as CollisionObject3D
						desc += " at %s" % str(cb.global_position - O)
						for ch in cb.get_children():
							if ch is CollisionShape3D and (ch as CollisionShape3D).shape is BoxShape3D:
								desc += " box %s pos %s" % [str(((ch as CollisionShape3D).shape as BoxShape3D).size), str((ch as CollisionShape3D).global_position - O)]
					print("HIT ", desc)
				return
	await go.call([Vector3(-4.0, L, 21.0), Vector3(-4.0, L, 23.25), Vector3(-9.2, L + 1.36, 23.25), Vector3(-9.2, M, 17.6), Vector3(-8.0, M, 17.1)], "로비 계단")
	# 1.24.2: 계단 옆이나 밑으로는 못 들어간다 (1층에서 계단 옆판 · 밑 막음벽에 막힌다)
	var stop := func(from: Vector3, to: Vector3, tag: String, ok: Callable) -> void:
		main.player.global_position = O + from
		await _wait(0.3)
		main.yaw = atan2(-(to.x - from.x), -(to.z - from.z))
		Input.action_press("fwd")
		await _wait(2.5)
		Input.action_release("fwd")
		var at: Vector3 = main.player.global_position - O
		_check(bool(ok.call(at)), "%s (지금 %s)" % [tag, str(at.snapped(Vector3.ONE * 0.01))])
	await stop.call(Vector3(-7.4, L, 21.6), Vector3(-7.4, L, 23.6), "1층에서 계단 옆판에 막힘", func(p: Vector3) -> bool: return p.z < 22.45 and p.y < L + 0.05)
	await stop.call(Vector3(-9.2, L, 17.0), Vector3(-9.2, L, 19.0), "1층에서 계단 밑 막음벽에 막힘", func(p: Vector3) -> bool: return p.z < 17.8 and p.y < L + 0.05)
	await go.call([Vector3(-2.0, M, 17.1), Vector3(0.0, M, 17.1), Vector3(0.0, M, 15.6), Vector3(0.0, M, 14.4)], "부조종실")
	# 1.27.1: 조정실 바닥은 앞 유리까지 한 높이이고, 유리는 지나갈 수 없다
	await go.call([Vector3(0.0, M, 15.4), Vector3(3.4, M, 14.0), Vector3(3.4, M, 10.6), Vector3(0.0, M, 9.2), Vector3(0.0, M, 8.0), Vector3(-3.0, M, 9.0)], "조정실 앞쪽")
	await stop.call(Vector3(0.0, M, 8.6), Vector3(0.0, M, 5.0), "조정실 앞 유리에 막힘", func(p: Vector3) -> bool: return p.z > 6.6 and absf(p.y - M) < 0.05)
	await go.call([Vector3(-5.5, L, 21.0), Vector3(-5.5, L, 17.0), Vector3(-5.5, L, 14.0)], "1층 서쪽 문")
	# 1.24.2: 객석 통로를 내려가 앞 통로로, 무대 옆 계단을 올라 바닥 모니터 뒤로 무대 가운데까지
	await go.call([Vector3(-1.9, L, 14.8), Vector3(-1.9, 1.0, 6.4), Vector3(-1.9, 0.0, -1.5), Vector3(3.5, 0.0, -1.5), Vector3(7.3, 0.0, -1.35), Vector3(8.8, 0.5, -1.4), Vector3(9.0, 1.0, -3.2), Vector3(7.0, 1.0, -4.1), Vector3(3.5, 1.0, -4.1)], "대강당 통로에서 무대")
	# 로비 → 복도 → 소강당 문 → 뒤 통로 → 가운데 통로를 내려가 둥근 무대까지
	await go.call([Vector3(8.0, L, 18.8), Vector3(11.6, L, 18.8), Vector3(11.6, L, 13.2), Vector3(13.8, L, 13.2), Vector3(17.24, L, 11.21), Vector3(18.81, 0.45, 5.73), Vector3(19.31, 0.95, 4.0)], "소강당")
	# 무대 뒤 방: 문을 모두 열고 복도에서 방 안으로 (대강당 서쪽 · 동쪽, 소강당 뒤)
	for id: String in ["bw_stage", "bw_wc", "bw_mk", "be_stage", "be_gr", "be_lk", "bs_w", "bs_e", "bs_gr", "bs_lk", "bs_wc"]:
		main.floors.open_door("bdoor:" + id, true)
	await _wait(1.2)
	var rooms := [["대강당 서쪽 무대 문", Vector3(-11.2, 1.0, -10.0), Vector3(-8.8, 1.0, -10.0)],
		["공연자 화장실", Vector3(-11.2, 1.0, -9.5), Vector3(-13.1, 1.0, -9.5)],
		["분장실", Vector3(-11.2, 1.0, -5.5), Vector3(-13.1, 1.0, -5.5)],
		["대강당 동쪽 무대 문", Vector3(11.2, 1.0, -10.0), Vector3(8.8, 1.0, -10.0)],
		["공연 준비실", Vector3(11.2, 1.0, -8.55), Vector3(13.1, 1.0, -8.55)],
		["동쪽 탈의실", Vector3(11.2, 1.0, -5.5), Vector3(13.1, 1.0, -5.5)],
		["소강당 서쪽 무대 문", Vector3(14.65, 0.95, -0.7), Vector3(14.65, 0.95, 0.9)],
		["소강당 동쪽 무대 문", Vector3(25.35, 0.95, -0.7), Vector3(25.35, 0.95, 0.9)],
		["소강당 준비실", Vector3(19.35, 0.95, -0.9), Vector3(19.35, 0.95, -2.8)],
		["소강당 탈의실", Vector3(23.5, 0.95, -0.9), Vector3(23.5, 0.95, -2.8)],
		["소강당 화장실", Vector3(25.7, 0.95, -0.9), Vector3(25.7, 0.95, -2.8)]]
	for rm: Array in rooms:
		await go.call([rm[1], rm[2]], str(rm[0]))

func _fps123() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# 1.24.1: --showmin=분: 문화회관 일정 시각 (객석 손님이 찬 채로 잴 때)
	var brk := false
	for ua: String in OS.get_cmdline_user_args():
		if ua.begins_with("--showmin="):
			AudShow.force_min = float(ua.get_slice("=", 1))
		# --q=0..2: 그래픽 (휴대폰 기본은 1), --brk: 보이는 것을 묶음마다 나눠 센다
		if ua.begins_with("--q="):
			Save.data.quality = int(ua.get_slice("=", 1))
			main.call("_apply_settings")
		if ua == "--brk":
			brk = true
	for q: Array in [["골목", Vector3(-3.0, 0, 7.0), PI * 0.5], ["큰길 인도", Vector3(-10.4, 0, 6.0), 0.0], ["큰길 보고", Vector3(-9.0, 0, 3.0), PI * 0.5], ["1층 가게", Vector3(1.0, 0, 2.6), 0.0],
			["2층", Floors.O2 + Vector3(0, 0, 1.0), 0.0], ["개발자 방", Floors.OB + Vector3(-4.0, 0, 0.6), PI * 0.6],
			["대강당 객석", Vector3(160.0, 1.27, 8.0), 0.0], ["대강당 무대", Vector3(160.0, 1.0, -5.0), PI], ["소강당", Vector3(180.0, 2.25, 12.8), 0.0], ["빵집 안", Vector3(-7.6, 0, 21.0), -PI * 0.5], ["큰길 끝 보고", Vector3(-11.0, 0, 30.0), PI]]:
		main.player.global_position = q[1]
		main.yaw = float(q[2])
		main.pitch = 0.0
		await _wait(1.5)
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2.ZERO
		while Time.get_ticks_msec() - t0 < 3000:
			await get_tree().process_frame
			var dc := Vector2(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)
			lo = lo.min(dc)
			hi = hi.max(dc)
		var fps := (Engine.get_frames_drawn() - f0) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - t0)
		print("FPS %s %.0f  draw %d..%d  prims %dk..%dk" % [q[0], fps, lo.x, hi.x, lo.y, hi.y])
		if brk:
			_breakdown(str(q[0]))
		await _shot("fps_" + str(q[0]).replace(" ", "_"))


func _shift_p() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_P
	ev.physical_keycode = KEY_P
	ev.shift_pressed = true
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.05)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(0.3)


func _ghost123() -> void:
	Save.dev_view = true
	main.player.global_position = Vector3(1.0, 0, 2.6)
	main.yaw = PI * 0.5
	await _wait(0.6)
	var at: Vector3 = main.player.global_position
	await _shift_p()
	_check(main.ghost, "Shift+P: 관전 시작")
	main._gh_speed = 6.0
	main._gh_yaw = PI * 0.5
	main._gh_pitch = -0.1
	var g0: Vector3 = main._gh_at
	Input.action_press("fwd")
	await _wait(2.0)
	Input.action_release("fwd")
	await _wait(0.6)
	var moved: float = (main._gh_at - g0).length()
	_check(moved > 8.0, "관전 눈이 벽을 지나 %.1f m 날아감" % moved)
	_check(main.player.global_position.distance_to(at) < 0.05, "내 캐릭터는 제자리 (%.2f m)" % main.player.global_position.distance_to(at))
	_check(main.cam.global_position.distance_to(main._gh_at) < 0.05, "화면은 관전 눈에서 보임")
	await _shot("ghost_far")
	# turn back and look at my own character from outside
	main._gh_at = at + Vector3(0, 1.4, 2.2)
	main._gh_yaw = 0.0
	main._gh_pitch = -0.35
	await _wait(0.5)
	await _shot("ghost_me")
	await _shift_p()
	_check(not main.ghost, "Shift+P 다시: 관전 끝")
	await _wait(1.0)
	_check(main.cam.global_position.distance_to(main.player.global_position) < 2.5, "화면이 내 캐릭터로 돌아옴")
	Save.dev_view = false
	await _shift_p()
	_check(not main.ghost, "운영진이 아니면 Shift+P로 관전 안 됨")


func _guest123() -> void:
	var cr: Crew = main.crew
	cr.g_test = true
	main.player.global_position = Vector3(1.0, 0, 2.6)
	await _wait(0.3)
	for two in [false, true]:
		var k: int = cr.guest2_come(false) if two else cr.guest_come(-1)
		_check(k >= 0, ("2층" if two else "1층") + " 손님 부르기")
		if k < 0:
			continue
		var p0: Vector3 = (cr.c[k].n as Node3D).global_position
		_check(p0.x < -10.0 and (p0.z < -20.0 or p0.z > 30.0), "손님은 큰길 저쪽에서 나타남 " + str(p0.snapped(Vector3.ONE * 0.1)))
		Engine.time_scale = 4.0
		var seen: Array = []
		var t := 0.0
		while str(cr.c[k].st) in ["gwalk", "gate"] and t < 150.0:
			await _wait(2.0)
			t += 2.0
			var a: String = main.floors.area_of((cr.c[k].n as Node3D).global_position)
			if seen.is_empty() or seen[-1] != a:
				seen.append(a)
		Engine.time_scale = 1.0
		var p1: Vector3 = (cr.c[k].n as Node3D).global_position
		print("GUEST ", Crew.NAMES[k] if k < Crew.NAMES.size() else str(k), " ", seen, " -> ", str(cr.c[k].st), " at ", p1.snapped(Vector3.ONE * 0.1), " in ", t, " s")
		_check(not (str(cr.c[k].st) in ["gwalk", "gate"]) and main.floors.area_of(p1) == ("f2" if two else "shop"), ("2층" if two else "1층") + " 손님이 큰길에서 걸어 들어옴 (%s)" % str(seen))
	cr.g_test = false


func _route123() -> void:
	var cr: Crew = main.crew
	var areas: Array = []
	for k in Crew.G0:
		areas.append([])
	Engine.time_scale = 5.0
	for step in 40:
		await _wait(5.0)
		for k in Crew.G0:
			if not (cr.c[k].n as Node3D).visible:
				continue
			var a: String = main.floors.area_of((cr.c[k].n as Node3D).global_position)
			if not (areas[k] as Array).has(a):
				(areas[k] as Array).append(a)
	Engine.time_scale = 1.0
	var many := 0
	for k in Crew.G0:
		print("ROUTE ", Crew.NAMES[k], " ", areas[k])
		if (areas[k] as Array).size() >= 3:
			many += 1
	_check(many >= Crew.G0 / 3, "운영진 %d명 중 %d명이 200초 동안 세 곳 넘게 돎" % [Crew.G0, many])


## 1.21.1: 구체적인 이야기. 이어지는 말까지 차례로 적어 보고 대답을 적는다.
func _say123() -> void:
	var cr: Crew = main.crew
	main.player.global_position = Vector3(1.0, 0, 2.6)
	await _wait(0.5)
	var same := 0
	var last := ""
	for q: Array in [[3, "안녕하세요", "무슨 일 하세요?", "힘든 점은 없어요?", "좋아하는 음식이 뭐예요?", "왜요?", "저는 떡볶이요", "코인 몇 개 있어요?", "토끼 인형 어디 있어요?", "화장실 어디예요?", "상황실 어떻게 가요?", "여우 어디 있어?", "고마워요"],
			[0, "내 이름은 지우야", "내 이름 뭐야?", "내일 수학 시험이야", "하나도 안 했어", "더 알려줘", "너는?", "친구랑 싸웠어", "내가 잘못한 것 같아", "쉬는 날 뭐 해?", "너구리 뭐 해?", "오늘 할 일 뭐야?", "날씨 어때?", "배고파", "떡볶이 얼마야?"],
			[8, "양자역학이 뭐예요?", "우리 집 강아지가 아파", "곰 어때?", "더", "어제 스키장 다녀왔어", "스키가 재밌었어", "저녁은 김치찌개 먹었어", "잠이 안 와", "게임하다가 늦게 잤어", "어떤 기계가 좋아?", "왜?", "도감 몇 종이야?", "인형이 예뻐", "ㅋㅋㅋ", "잘 가"]]:
		var k: int = q[0]
		(cr.c[k].n as Node3D).visible = true
		(cr.c[k].n as Node3D).global_position = Vector3(0.2, 0, 1.2)
		cr.c[k].st = "wait"
		cr.c[k].wait = 400.0
		cr.talk(k)
		await _wait(2.4)
		print("SAY ", Crew.NAMES[k], " / 먼저: ", (cr.c[k].bub as Label3D).text)
		for i in range(1, q.size()):
			(cr.c[k].n as Node3D).global_position = Vector3(0.2, 0, 1.2)
			cr.c[k].st = "wait"
			cr.c[k].wait = 400.0
			if not cr._bar.visible:
				cr.open_bar(k)
			cr._bar_line("나", q[i])
			var r := cr.hear(q[i], k)
			print("SAY   ", q[i], " -> ", r)
			same += 1 if r == last or r == "" else 0
			last = r
			await _wait(0.15)
			if i in [4, 12] and k == 3 or i == 5 and k == 0:
				await _wait(0.5)
				await _shot("say%d_%d" % [k, i])
		cr.close_bar()
		await _wait(0.2)
	_check(same == 0, "같은 대답을 되풀이하거나 대답이 없는 말: %d" % same)


## 1.21.1: 무전 카드의 자세한 내용과 대답
func _rcard123() -> void:
	var cm: Comms = main.comms
	cm._radio = true
	Comms.tts_off = true
	main.player.global_position = Vector3(1.2, 0, 1.2)
	await _wait(0.5)
	main._pause("radio")
	await _wait(0.8)
	await _shot("rc0")
	for i in 6:
		cm.rd_say(i)
		await _wait(2.8)
		print("RD ", cm.rd_log[-1], " <- ", cm.rd_log[-2] if cm.rd_log.size() > 1 else "")
		if i == 0 or i == 3:
			await _shot("rc%d" % (i + 1))
	cm.rd_type("엘리베이터 어디예요?")
	await _wait(2.8)
	print("RD ", cm.rd_log[-1])


## 1.21.1: 홀로 옮긴 책상들, 영상 벽 앞, 소화전 쪽 길, 화장실 문틀
func _desk123() -> void:
	main.player.global_position = Vector3(85.0, 0, 1.9)
	await _wait(7.0)
	for q: Array in [["dk_hall", Vector3(83.7, 1.75, 2.9), Vector3(87.0, 0.9, -1.2), 78.0], ["dk_hall2", Vector3(88.9, 1.75, -3.2), Vector3(85.2, 0.9, 0.2), 78.0],
			["dk_room", Vector3(82.6, 1.7, 2.9), Vector3(78.6, 0.9, -0.6), 78.0], ["dk_way", Vector3(77.2, 1.6, 2.6), Vector3(83.0, 0.9, 1.3), 72.0],
			["dk_wc", Vector3(75.6, 1.5, 2.4), Vector3(74.5, 1.35, 1.5), 72.0], ["dk_wcw", Vector3(75.6, 1.5, 3.0), Vector3(74.5, 1.35, 3.9), 72.0], ["dk_wc1", Vector3(75.2, 1.6, 1.6), Vector3(74.4, 2.0, 1.6), 60.0]]:
		main.player.global_position = Vector3((q[1] as Vector3).x, 0, (q[1] as Vector3).z)
		await _wait(0.5)
		await _cam_shot(q[1], q[2], q[0], q[3], 0, 0.6)
	for v: String in ["cctv", "seat_a", "bms", "seat_c"]:
		main._enter_inspect(v)
		await _wait(1.6)
		await _shot("dkv_" + v)
		main._set_mode("walk")
		await _wait(0.4)


## 1.21.1: 운영진과는 글로만 이야기한다 (고르는 단추 없음). 예전 단추에 있던 말도 적으면 알아듣는지.
func _write123() -> void:
	var cr: Crew = main.crew
	main.player.global_position = Vector3(1.0, 0, 2.6)
	(cr.c[3].n as Node3D).global_position = Vector3(0.2, 0, 1.0)
	cr.c[3].st = "wait"
	cr.c[3].wait = 60.0
	main.yaw = 0.3
	cr.talk(3)
	await _wait(0.4)
	_check(cr._bar.visible and cr._bar_edit.focused(), "말을 걸면 글 칸이 바로 선택됨")
	_check(cr._bar.find_children("*", "Button", true, false).is_empty(), "고르는 단추가 없음")
	await _shot("write0")
	for q in ["안녕하세요", "따라와 주세요", "도와주세요", "이제 괜찮아요"]:
		if not cr._bar.visible:
			cr.talk(3)
			await _wait(0.2)
		var n0 := cr._bar_log.get_child_count()
		cr._bar_edit.text = q
		cr._bar_send()
		await _wait(0.45)
		if q == "따라와 주세요":
			await _wait(0.3)
			await _shot("write1")
		await _wait(0.5)
		print("WRITE ", q, " -> ", (cr.c[3].bub as Label3D).text, " st ", cr.c[3].st, " log ", n0, ">", cr._bar_log.get_child_count())
	if not cr._bar.visible:
		cr.talk(3)
	await _wait(0.2)
	cr._bar_edit.text = ""
	cr._bar_send()
	_check(not cr._bar.visible, "빈 칸에서 Enter: 닫힘")


## 1.23: 운영진과 글로 놀기 · 요즘 말 · 계산, 그리고 개발자 계정의 대화 칸
func _mind123() -> void:
	var cr: Crew = main.crew
	main.player.global_position = Vector3(1.0, 0, 2.6)
	(cr.c[4].n as Node3D).global_position = Vector3(0.2, 0, 1.0)
	cr.c[4].st = "wait"
	cr.c[4].wait = 120.0
	main.yaw = 0.3
	for dev in [false, true]:
		Save.dev_view = dev
		cr.close_bar()
		cr.talk(4)
		await _wait(0.4)
		for q in (["안녕하세요", "끝말잇기 하자", "그만", "넌센스 퀴즈 내줘", "정답 알려줘", "럭키비키", "12 곱하기 34는?", "크리스마스까지 며칠 남았어?", "점메추 해줘", "나 ENFP야", "ㅋㅋㅋㅋ"] if not dev else ["가게 상황 보고해 줘", "다음 업데이트에 뭐 넣어 줄까?"]):
			if not cr._bar.visible:
				cr.talk(4)
				await _wait(0.2)
			cr._bar_edit.text = q
			cr._bar_send()
			await _wait(1.1)
			print("MIND ", q, " -> ", cr._bar_said)
		await _shot("mind_dev" if dev else "mind")
	Save.dev_view = false
	cr.close_bar()


## 인트로를 실제 시간으로 흘려 보내며 장면마다 한 장씩, 이어서 제목 화면
func _intro122() -> void:
	main._intro()
	for i in 14:
		await _wait(2.0)
		if main.mode != "intro":
			break
		await _shot("in%02d" % i)
	await _until(func() -> bool: return main.mode == "title", 12.0)
	_check(main.mode == "title", "인트로가 끝나고 제목 화면")
	await _wait(1.6)
	await _shot("title0")
	for i in main.TITLE_SHOTS.size() - 1:
		main.title_t = main.TITLE_DUR
		await _wait(2.4)
		await _shot("title%d" % (i + 1))
	main._start_walk()
	await _frames(4)
	_check(main.mode == "walk" and main.cam.global_position.distance_to(main.player.global_position) < 2.0, "들어가면 바로 가게 안")
	await _wait(1.4)
	await _shot("walkin")


func _scout122(dev := false) -> void:
	if true:
		for q: Array in [["a1", Vector3(1.9, 6.2, 12.0), Vector3(1.4, 1.2, 4.5), 52.0], ["a2", Vector3(-7.0, 1.2, 8.6), Vector3(2.4, 1.5, 5.2), 50.0], ["a3", Vector3(1.9, 1.5, 8.2), Vector3(1.9, 1.7, 4.4), 52.0], ["a4", Vector3(8.4, 3.2, 9.2), Vector3(0.0, 1.2, 5.4), 52.0],
				["a5", Vector3(1.9, 0.22, 8.4), Vector3(1.9, 1.3, 4.4), 50.0], ["a6", Vector3(-1.2, 1.4, 6.0), Vector3(0.6, 1.1, 9.0), 50.0], ["a7", Vector3(1.9, 9.5, 16.0), Vector3(1.0, 2.0, 5.0), 44.0], ["a8", Vector3(-8.0, 2.4, 6.4), Vector3(6.0, 1.3, 7.2), 46.0],
				["d6", Vector3(-44.6, 1.25, 0.1), Vector3(-43.8, 0.65, 1.1), 62.0], ["d7", Vector3(-45.0, 1.15, -0.2), Vector3(-45.9, 0.3, -1.3), 58.0], ["d8", Vector3(-44.6, 1.35, -0.3), Vector3(-43.1, 1.0, 0.1), 74.0],
				["d1", Vector3(-43.4, 1.6, 0.0), Vector3(-46.4, 1.0, -0.6), 78.0], ["d2", Vector3(-46.2, 1.6, 1.4), Vector3(-43.4, 0.9, -1.2), 78.0], ["d3", Vector3(-44.8, 1.5, 0.6), Vector3(-45.2, 0.9, -1.8), 70.0], ["d4", Vector3(-43.4, 1.6, -1.4), Vector3(-46.2, 0.9, 1.4), 78.0], ["d5", Vector3(-45.0, 1.5, -0.6), Vector3(-44.6, 1.0, 1.8), 72.0]]:
			if dev != str(q[0]).begins_with("d"):
				continue
			main.player.global_position = Vector3(q[1].x, 0.0, clampf(q[1].z, -4.0, 8.0))
			await _frames(40)
			await _cam_shot(q[1], q[2], q[0], q[3], 0, 0.5)


## 1.21.0 (--v121 [--only=look|ride|names,...])
func v121(only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	if only != "ride":
		for q: Array in [["shop", Vector3(-1.2, 1.65, 4.0), Vector3(1.6, 1.1, -1.0), 82.0], ["shop2", Vector3(-4.0, 1.65, 3.9), Vector3(3.2, 1.1, 0.6), 78.0], ["ev1", Vector3(4.0, 1.6, 1.3), Vector3(4.15, 1.25, -1.1), 66.0],
				["ceil1", Vector3(-3.6, 0.9, 4.0), Vector3(1.6, 3.0, 0.2), 92.0], ["ceil1b", Vector3(4.4, 0.9, 4.1), Vector3(-1.6, 3.0, 0.0), 92.0], ["cab", Vector3(4.2, 1.55, -0.3), Vector3(4.45, 1.2, -2.5), 84.0], ["cop", Vector3(3.85, 1.5, -2.1), Vector3(4.85, 1.35, -1.6), 70.0], ["cabl", Vector3(4.65, 1.5, -1.9), Vector3(3.6, 1.45, -1.9), 70.0],
				["cabf", Vector3(4.2, 1.5, -2.42), Vector3(4.2, 1.36, -1.2), 92.0], ["cabp", Vector3(3.95, 1.45, -1.85), Vector3(3.68, 1.34, -1.2), 60.0], ["cabc", Vector3(4.6, 1.3, -1.4), Vector3(3.8, 1.5, -2.6), 92.0], ["callp", Vector3(3.6, 1.4, -0.55), Vector3(3.6, 1.3, -1.07), 50.0],
				["hall2", Vector3(38.0, 1.6, -1.9), Vector3(42.4, 1.2, 1.6), 78.0], ["ceil2", Vector3(38.2, 0.9, 2.0), Vector3(41.5, 2.8, -1.2), 92.0], ["play2", Vector3(40.0, 0.9, -2.8), Vector3(40.3, 2.6, -7.6), 92.0], ["b1", Vector3(-38.6, 1.6, -1.2), Vector3(-41.4, 1.1, 2.2), 78.0],
				["lobby", Vector3(87.6, 1.6, 1.4), Vector3(90.2, 1.15, 2.6), 78.0], ["lobby2", Vector3(89.9, 1.6, 1.6), Vector3(89.9, 1.2, 3.6), 84.0], ["server", Vector3(89.6, 1.6, 1.6), Vector3(90.4, 1.1, -2.6), 84.0], ["loft", Vector3(91.6, 3.9, 0.4), Vector3(89.7, 3.3, 3.5), 80.0], ["room", Vector3(1.0, 1.5, -2.6), Vector3(3.1, 1.6, -2.75), 60.0],
				["booth", Vector3(38.5, 1.5, -5.2), Vector3(38.1, 1.1, -7.6), 66.0], ["boothin", Vector3(37.85, 1.35, -6.75), Vector3(38.2, 0.95, -8.1), 80.0], ["boothf", Vector3(38.45, 1.35, -6.35), Vector3(38.45, 1.2, -7.0), 60.0], ["boothc", Vector3(37.6, 1.2, -7.6), Vector3(38.4, 1.1, -7.75), 80.0],
				["punch", Vector3(40.3, 1.45, -3.1), Vector3(42.3, 1.3, -3.5), 66.0], ["punchs", Vector3(41.1, 1.5, -2.6), Vector3(42.2, 1.6, -3.5), 72.0], ["b1ev", Vector3(-41.1, 1.5, -0.6), Vector3(-41.1, 1.2, 2.2), 70.0]]:
			if only != "" and only != "look" and not (q[0] in only.split(",")):
				continue
			var f := {"ev1": 1, "cab": 1, "cop": 1, "cabl": 1, "hall2": 2, "b1": 0, "lobby": 3, "lobby2": 3, "loft": 4}
			main.player.global_position = Vector3(q[1].x, 2.3 if q[1].y > 2.5 else 0.0, q[1].z)
			if f.has(q[0]):
				main.floors.lift.at = f[q[0]]
				main.floors.lift.k = 0.99
				main.floors.lift.phase = "open"
				main.floors.lift._hold = 60.0
			elif q[0] in ["cabf", "cabp", "cabc", "callp"]:
				# 1층에서 3.5층으로 올라가는 중 (가장 긴 글자)
				var lf: Elevator = main.floors.lift
				lf.at = 1
				lf.k = 0.0
				lf._place()
				lf._from = 1
				lf.to = 4
				lf._moved = true
				lf._dur = 600.0
				lf._t = 580.0
				lf.phase = "move"
			await _frames(50 if q[1].x > 60.0 else 24)
			await _cam_shot(q[1], q[2], q[0], q[3], 0, 0.6)
	var toks := only.split(",")
	if only == "" or "ride" in toks:
		await _ride121()
	if only == "" or "play" in toks:
		await _play121()
	if "write" in toks:
		await _write123()
	if "mind" in toks:
		await _mind123()
	if "desk" in toks:
		await _desk123()
	if "say" in toks:
		await _say123()
	if "rcard" in toks:
		await _rcard123()
	if "map" in toks:
		await _map122()
	if "scout" in toks or "dev" in toks:
		await _scout122("dev" in toks)
	if "intro" in toks:
		await _intro122()
	main.get_tree().quit()


## 1.22.0 (--v122 [--only=map|intro|dev|...]): 태블릿 지도
func _map122() -> void:
	var tb: Tablet = main.hud.tablet
	main.tablet_test = true
	main.open_tablet()
	tb.tab = 0
	for i in Tablet.MAPS.size():
		tb._press("fl:%d" % i)
		await _until(func() -> bool: return tb._map_tex(i) != null, 20.0)
		await _frames(6)
		await _shot("map%d" % i)
		for k in 2:
			tb._press("mz:in")
		await _frames(6)
		await _shot("map%dz" % i)
	tb._press("fl:0")
	tb._mouse = tb._xf * tb._to_map(Vector3(1.0, 0, 2.0))
	tb._press("map")
	_check(tb._pick == "", "누르는 것만으로는 고르지 않음")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = tb._mouse
	tb._map_input(up)
	_check(tb._pick == "p" and tb._spot.distance_to(Vector3(1.0, 0, 2.0)) < 0.05, "누른 자리가 그대로 골라짐: " + str(tb._spot))
	main._unpause()
	await _frames(6)


## 사진 부스와 펀치 머신을 실제로 한 번씩 쓴다.
func _play121() -> void:
	for t in Plush.TYPES:
		Save.data.owned[t.id] = 1
	Save.data.free = false
	Save.data.coins = 20
	main.player.global_position = Vector3(38.3, 0, -6.0)
	main.yaw = 0.0
	await _frames(10)
	var c0 := int(Save.data.coins)
	await _booth_run(["t:rabbit"], 0, 2, "s1", 0, 1, 0)
	_check(FileAccess.file_exists(main.arcade.last_photo) and main.mode == "walk" and not main.get_tree().paused, "네 컷 한 번: 사진 저장 · 돌아옴")
	# 오늘의 할 일에 '사진 1장 찍기'가 있으면 그 선물도 들어온다
	var want := c0 - Arcade.BOOTH_PRICE + (Save.TODO_GIFT if "t_photo" in Save.todo().ids else 0)
	_check(int(Save.data.coins) in [want, want + 1], "코인 2개를 냄 (그사이 저절로 1개 찰 수 있음): %d → %d" % [c0, int(Save.data.coins)])
	_check(main.arcade.up.booth_print.visible, "사진이 부스 밖 투입구에 놓임")
	await _cam_shot(Vector3(38.45, 1.2, -6.4), Vector3(38.45, 1.05, -7.0), "slot", 50.0, 0, 0.4)
	await _booth_run(["t:penguin", "t:fox"], 0, 3, "s2", 2, 3, 1)
	await _booth_run(["t:whale", "t:hamster"], 0, 4, "s3", 1, 5, 3)
	await _booth_run(["t:panda"], 1, 0, "s4", 3, 2, 4)
	Save.data.coins = 1
	main.arcade.booth_use()
	await _frames(4)
	main.hud.booth._press("start")
	_check(main.hud.booth.step == "pick", "코인이 모자라면 시작하지 않음")
	main.hud.booth._press("close")
	await _frames(6)
	_check(main.mode == "walk" and main.arcade.up.get_node_or_null("x") == null and main.hud.booth._set_root == null, "나가면 의자가 비워짐")
	Save.data.coins = 5
	main._enter_inspect("punch")
	await _wait(1.0)
	main.arcade.punch_use()
	await _until(func() -> bool: return main.arcade._p_state == "aim", 4.0)
	await _until(func() -> bool: return main.arcade._p_v > 0.9, 4.0)
	await _shot("p_aim")
	main.arcade.hit()
	await _frames(3)
	await _shot("p_hit")
	await _wait(1.0)
	await _shot("p_score")
	await _until(func() -> bool: return not main.arcade.busy, 8.0)
	_check(main.arcade.last_punch > 0, "펀치 한 번: %d점" % main.arcade.last_punch)
	await _wait(0.9)
	await _shot("p_rest")
	main._set_mode("walk")


## 사진 부스를 처음부터 끝까지 한 번 쓴다. shots: 단계마다 화면을 남길 이름 앞머리
func _booth_run(who: Array, lay: int, paper: int, shots := "", tone := 0, hat := 0, bg := 0) -> void:
	var b: PhotoBooth = main.hud.booth
	main.arcade.booth_use()
	await _frames(4)
	if not who.is_empty():
		b.friends = who
		b._seat()
	if hat > 0:
		b._press("hat:%d" % hat)
	b._press("bg:%d" % bg)
	await _frames(12)
	if shots != "":
		await _shot(shots + "_pick")
	b._press("start")
	var left := PhotoBooth.SHOTS
	for i in left:
		b._press("pose:%d" % [1, 2, 3, 4, 5, 0][i])
		await _until(func() -> bool: return b.step != "shoot" or b._cnt < (1.2 if i == 1 and shots != "" else 2.9) and b.shots.size() == i and not b._snap, 8.0)
		if i == 1 and shots != "":
			await _shot(shots + "_shoot")
		if i != 1:
			b._cnt = minf(b._cnt, 0.4)
		await _until(func() -> bool: return b.shots.size() > i, 8.0)
	await _until(func() -> bool: return b.step == "choose", 5.0)
	b._press("lay:%d" % lay)
	b._press("paper:%d" % paper)
	b._press("tone:%d" % tone)
	for i in [1, 0, 2, 3]:
		b._press("shot:%d" % i)
	await _frames(6)
	if shots != "":
		await _shot(shots + "_choose")
	b._press("print")
	await _until(func() -> bool: return b.step == "done" and b._out >= 1.0, 8.0)
	if shots != "":
		await _shot(shots + "_done")
		var im := Image.load_from_file(main.arcade.last_photo)
		if im:
			im.save_png(dir.path_join(shots + "_print.png"))
	b._press("bye")
	await _frames(8)


func _ride121() -> void:
	var lf: Elevator = main.floors.lift
	for t in Plush.TYPES:
		Save.data.owned[t.id] = 1
	var pl: CharacterBody3D = main.player
	lf.at = 1
	lf.k = 0.0
	lf.phase = "idle"
	lf._next.clear()
	lf._place()
	pl.global_position = Vector3(4.2, 0, 0.3)
	main.yaw = 0.0
	main.pitch = 0.0
	await _frames(5)
	lf.press("ev:call:1")
	await _wait(1.6)
	Input.action_press("fwd", 1.0)
	var t0 := Time.get_ticks_msec()
	while pl.global_position.z > -1.95 and Time.get_ticks_msec() - t0 < 6000:
		await main.get_tree().physics_frame
	Input.action_release("fwd")
	_check(Elevator.cab_at(pl.global_position) == 1, "걸어서 탄다: " + str(pl.global_position))
	_check(main.floors.area_of(pl.global_position) == "shop", "1층 칸 안은 매장")
	for j in [3, 4, 2, 0, 1]:
		lf.press("ev:b%d:%d" % [j, lf.at])
		t0 = Time.get_ticks_msec()
		while not (lf.at == j and lf.phase == "idle" and lf.k >= 1.0) and Time.get_ticks_msec() - t0 < 16000:
			await main.get_tree().process_frame
		var ok: bool = Elevator.cab_at(pl.global_position) == j and lf.at == j and lf.k >= 1.0
		_check(ok, "%s에 도착 (%.1f초): %s" % [Elevator.STOPS[j][1], (Time.get_ticks_msec() - t0) / 1000.0, pl.global_position])
		if j in [3, 4]:
			await _shot("arrive%d" % j)
	# 3.5층에서 걸어 나온다
	lf.press("ev:b4:1")
	t0 = Time.get_ticks_msec()
	while not (lf.at == 4 and lf.phase == "idle" and lf.k >= 1.0) and Time.get_ticks_msec() - t0 < 16000:
		await main.get_tree().process_frame
	main.yaw = 0.0
	Input.action_press("fwd", 1.0)
	t0 = Time.get_ticks_msec()
	while pl.global_position.z > 2.2 and Time.get_ticks_msec() - t0 < 5000:
		await main.get_tree().physics_frame
	Input.action_release("fwd")
	_check(Annex.is_up(pl.global_position) and pl.global_position.z < 2.4, "3.5층에서 내린다: " + str(pl.global_position))
	_check(main.tel.near() == 9, "3.5층 전화")
	main.floors.fire_doors(true)
	await _wait(9.0)
	_check(lf.at == 1 and lf.k >= 1.0, "불이 나면 1층으로 가서 문을 연다")
	main.floors.fire_doors(false)
	var cr: Crew = main.crew
	for p: Array in [["f3", Vector3(89.9, 0, 2.4)], ["f3", Vector3(89.2, 0, -1.0)], ["f3", Vector3(91.0, 0, 0.4)], ["f1", Vector3(2.98, 0, 2.85)], ["f1", Vector3(4.2, 0, -0.3)], ["f2", Vector3(40.8, 0, 0.62)], ["b1", Vector3(-41.1, 0, 1.4)]]:
		var G: Dictionary = cr._grid(p[0])
		_check(not cr._solid(G, p[1]), "걸어서 닿는 자리 %s %s" % p)


## 1.22: 사진만 찍는 시험. path의 JSON 배열: {"n": 이름, "at": [x,y,z], "to": [x,y,z], "fov": 70, "y": 발 높이,
## "page": 메뉴 쪽, "use": 쓸 것, "inspect": 들여다볼 것, "wait": 초}
func looks(path: String, only := "") -> void:
	main._start_walk()
	await _wait(1.5)
	main.hud.hide_menu()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array:
		print("FAIL looks json")
		return
	var want := only.split(",") if only != "" else PackedStringArray()
	for q: Dictionary in data:
		if want.size() > 0 and not (str(q.n) in want):
			continue
		# 1.24.1: 문화회관 일정 시각 (자정부터 분, 요일)
		if q.has("show"):
			AudShow.force_min = float(q.show)
			AudShow.force_wd = int(q.get("wd", -1))
			q.erase("show")
		if q.has("gear"):
			var gr: Gear = main.hud.gear
			main.call("_pause", str(q.gear))
			await _wait(0.5)
			gr._roster = bool(q.get("roster", false))
			for t in 8:
				gr.queue_redraw()
				await _wait(0.3)
			await _shot(str(q.n))
			main.hud.hide_menu()
			if get_tree().paused:
				main.call("_unpause")
			continue
		if q.has("tablet"):
			var tb: Tablet = main.hud.tablet
			main.tablet_test = true
			main.open_tablet()
			await _wait(0.6)
			tb._press(str(q.tablet))
			await _wait(0.8)
			await _shot(str(q.n))
			tb._press("close")
			await _wait(0.4)
			if main.mode != "walk":
				main._set_mode("walk")
			continue
		if q.has("near"):
			var nb: Array = q.near
			var box := AABB(Vector3(float(nb[0]), float(nb[1]), float(nb[2])), Vector3(float(nb[3]), float(nb[4]), float(nb[5])))
			var st: Array = [main]
			while not st.is_empty():
				var nd: Node = st.pop_back()
				st.append_array(nd.get_children())
				if nd is VisualInstance3D and (nd as Node3D).is_visible_in_tree():
					var gb: AABB = (nd as VisualInstance3D).global_transform * (nd as VisualInstance3D).get_aabb()
					if gb.intersects(box) and gb.size.length() < 30.0:
						print("near %s: %s %s c=%s s=%s L=%d M=%d" % [q.n, nd.get_path(), nd.get_class(), gb.get_center(), gb.size, (nd as VisualInstance3D).layers, (nd as Light3D).light_cull_mask if nd is Light3D else 0])
			continue
		if q.has("amin"):
			AudShow.force_min = float(q.amin)
			AudShow.force_wd = int(q.get("awd", 2))
			q.erase("amin")
		if q.has("acall"):
			main.floors.aud.callv(str(q.acall[0]), (q.acall as Array).slice(1))
			q.erase("acall")
		if q.has("ph"):
			main.floors.stage_phase = str(q.ph)
			main.floors.tick_phase()
			q.erase("ph")
		if q.has("cars"):
			var tr: Traffic = main.floors.street.traffic
			tr.set_process(false)
			var zs: Array = q.cars
			for k in tr.cars.size():
				var c: Dictionary = tr.cars[k]
				var cn: Node3D = c.n
				cn.visible = k < zs.size()
				if k < zs.size():
					c.z = float(zs[k])
					cn.position.z = float(zs[k])
			tr.night(main.floors.phase == "night")
			q.erase("cars")
		if q.has("wx"):
			main.floors.pick_weather(str(q.wx))
			q.erase("wx")
		if q.has("own"):
			for tt in Plush.TYPES:
				Save.data.owned[tt.id] = 1
			main.shelf.refresh()
			main.floors.up.refresh()
			main.floors.refresh()
			q.erase("own")
		if q.has("guests"):
			for gi in int(q.guests):
				main.crew.guest_come() if gi % 2 == 0 else main.crew.guest2_come(true)
			await _wait(1.0)
			if q.has("ban"):
				main.crew.set_ban(int(q.ban), true)
		if q.has("complete"):
			Save.data["complete"] = bool(q.complete)
			main.shelf.refresh()
		if q.has("tel"):
			var tl: Tel = main.tel
			var tq := tl.place(int(q.tel))
			var tat := tq * Vector3(0, 0, -0.75)
			main.player.global_position = Vector3(tat.x, 0, tat.z)
			await _wait(0.4)
			tl.use(int(q.tel))
			await _wait(0.3)
			if q.has("dial"):
				tl.dial_ext(int(q.dial))
				for i in 80:
					await _wait(0.1)
					if tl.st == "talk" and not tl._wait():
						break
			await _wait(0.6)
			await _shot(str(q.n))
			main.hud.pads._press("close")
			await _wait(0.6)
			if main.mode != "walk":
				main._set_mode("walk")
			await _frames(10)
			continue
		if q.has("page") or q.has("inspect") or q.has("use") or q.has("sitat") or q.has("aud"):
			var a: Array = q.get("at", [0, 0, 0])
			main.player.global_position = Vector3(float(a[0]), float(q.get("y", 0.0)), float(a[2]))
			if q.has("yaw"):
				main.yaw = deg_to_rad(float(q.yaw))
				main.pitch = float(q.get("pitch", 0.0))
			await _frames(30)
			# 1.23.1: 문화회관 장비를 미리 바꿔 두기 [[함수, 인자...]], 가까운 의자에 앉기
			for c: Array in q.get("aud", []):
				main.floors.aud.callv(str(c[0]), c.slice(1))
			if q.has("aud"):
				await _wait(float(q.get("aud_wait", 1.0)))
			if q.has("sitat"):
				var sp: Array = q.sitat
				var sat := Vector3(float(sp[0]), float(sp[1]), float(sp[2]))
				var best := -1
				for k in Floors.SEATS.size():
					if best < 0 or (Floors.SEATS[k][0] as Vector3).distance_to(sat) < (Floors.SEATS[best][0] as Vector3).distance_to(sat):
						best = k
				main.sit_down(best)
				await _wait(0.8)
				if q.has("yaw"):
					main.yaw = deg_to_rad(float(q.yaw))
					main.pitch = float(q.get("pitch", 0.0))
			if q.has("use"):
				main._use(str(q.use))
			if q.has("inspect"):
				main._enter_inspect(str(q.inspect))
			if q.has("page"):
				main.call("_pause", str(q.page))
			await _wait(float(q.get("wait", 1.2)))
			for k in q.get("keys", []):
				_key(str(k), true)
				await _frames(3)
				_key(str(k), false)
				await _frames(6)
			for id in q.get("press", []):
				main.hud.tablet._press(str(id))
				await _wait(0.3)
			if q.has("press"):
				await _wait(float(q.get("press_wait", 0.8)))
			if q.has("acclick"):
				print("acclick before: ac_on=%s" % main.floors.ac_on)
				var acn: Node3D = main.floors.ac_ctl[str(q.inspect)]
				var sp: Vector2 = main.cam.unproject_position(acn.global_transform * Vector3(-0.042, -0.036, 0.018))
				for on in [true, false]:
					var mb := InputEventMouseButton.new()
					mb.button_index = MOUSE_BUTTON_LEFT
					mb.pressed = on
					mb.position = get_viewport().get_final_transform() * sp
					mb.global_position = mb.position
					Input.parse_input_event(mb)
					await _frames(4)
				print("acclick %s at %s: ac_on=%s" % [q.n, sp, main.floors.ac_on])
			if q.has("toast"):
				main.hud.toast_msg(str(q.toast), 6.0)
				await _frames(8)
			if q.has("keys"):
				await _wait(0.8)
				print("keys %s: mode=%s inspect=%s zone=%d ac_on=%s powered=%s" % [q.n, main.mode, str(main.inspect), main.floors.ac_zone, main.floors.ac_on, main.floors.ac_powered(main.floors.ac_zone)])
			await _shot(str(q.n))
			main.hud.hide_menu()
			if get_tree().paused:
				main.call("_unpause")
			if main.mode != "walk":
				main._set_mode("walk")
			await _frames(10)
			continue
		if q.has("openfuse") and not main.floors.fuse_open:
			main.floors.fuse_toggle()
		var at: Array = q.at
		var to: Array = q.to
		var p := Vector3(float(at[0]), float(at[1]), float(at[2]))
		main.player.global_position = Vector3(p.x, float(q.get("y", 0.0)), p.z)
		if q.has("pre"):
			await _frames(20)
			main._use(str(q.pre))
			if q.has("tab"):
				main.hud.tablet.tab = int(q.tab)
			await _wait(float(q.get("wait", 1.0)))
		await _frames(int(q.get("frames", 50 if p.x > 60.0 else 24)))
		await _cam_shot(p, Vector3(float(to[0]), float(to[1]), float(to[2])), str(q.n), float(q.get("fov", 70.0)), 0, float(q.get("away", 0.6)))
	print("looks done")
	get_tree().quit()
