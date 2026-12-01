extends Node
## Debug-only checks (not exported). Run:
##   godot --path . -- --autotest=<dir> --intro --shots --lineup
##   godot --path . -- --autotest=<dir> --feel           (keyboard-driven play)
##   godot --path . -- --autotest=<dir> --touch --touchtest
##   godot --headless --fixed-fps 120 --path . -- --autotest=<dir> --sim=40 [--m=1]
##   godot --path . -- --autotest=<dir> --icon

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
	DirAccess.make_dir_recursive_absolute(dir)
	rng.seed = 42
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
	for i in ids.size():
		var tp := Plush.by_id(ids[i])
		var v := Plush.visual(tp)
		root.add_child(v)
		v.position = Vector3(-(ids.size() - 1) * 0.11 + i * 0.22, 1.0 - Plush.bottom(tp), 0.0)
		v.rotation_degrees = Vector3(0, 180 if (which != "ltd" and i == ids.size() - 1) else 12, 0)
	main.mode = "intro"
	main.cam.fov = 50.0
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
	_check(z > 0.6, "기계 앞에서 막힘 z=%.2f" % z)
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
	main.player.global_position = Vector3(-1.6, 0, 1.6)
	main.yaw = deg_to_rad(90)
	await _hold("fwd", 2.5)
	_check(main.player.global_position.x > -2.3, "동전 교환기에 막힘 x=%.2f" % main.player.global_position.x)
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
	var a := Vector2(200, s.y - 200)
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
	var btn := Vector2(s.x - 150, s.y - 171)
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
