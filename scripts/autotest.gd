extends Node
## Debug-only checks. Run:
##   godot --path . -- --autotest=<dir> --intro --shots --lineup
##   godot --headless --fixed-fps 120 --path . -- --autotest=<dir> --sim=40

var main: Node3D
var dir := ""
var n := 0
var rng := RandomNumberGenerator.new()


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
		await lineup()
	if args.has("sim"):
		await sim(int(args.sim))
	if args.has("icon"):
		await iconshot()
	get_tree().quit()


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


func intro() -> void:
	main._intro()
	await _wait(1.25)
	await _shot("intro_coin")
	await _until(func() -> bool: return main.machine.yool_held, 12.0)
	await _wait(0.1)
	await _shot("intro_grab")
	await _wait(1.2)
	await _shot("intro_lift")
	await _until(func() -> bool: return main.mode == "title", 12.0)
	await _wait(1.3)
	await _shot("title")


func shots() -> void:
	var mc: Machine = main.machine
	main._start_walk()
	await _wait(2.0)
	await _shot("walk")
	main.player.global_position = Vector3(0.1, 0, 1.45)
	main.yaw = 0.05
	main.pitch = -0.22
	await _wait(0.4)
	await _shot("walk_prompt")
	main._enter_machine()
	await _wait(1.0)
	main._coin()
	await _wait(0.8)
	await _shot("front")
	var t := mc.pick_target()
	mc.car = Vector2(t.x, t.z)
	await _wait(0.6)
	main._set_view("side")
	await _wait(1.1)
	await _shot("side")
	main._set_view("front")
	await _wait(0.9)
	mc.drop()
	await _until(func() -> bool: return mc.state == Machine.S.RETURN, 10.0)
	await _wait(0.4)
	await _shot("lift")
	print("grab ", mc.last)
	await _until(func() -> bool: return mc.state == Machine.S.IDLE, 15.0)
	if mc.bin.is_empty():
		var b: RigidBody3D = mc.plushes[0]
		b.global_position = Vector3(-0.32, 1.25, 0.32)
		b.linear_velocity = Vector3.ZERO
	await _until(func() -> bool: return main.view == "prize", 6.0)
	await _wait(1.0)
	await _shot("prize")
	main._take()
	await _wait(1.2)
	main._leave_machine()
	await _wait(0.2)
	Save.data.owned["cat"] = 2
	Save.data.owned["whale"] = 1
	main.shelf.refresh()
	main._enter_inspect("shelf")
	await _wait(1.2)
	await _shot("shelf")
	main._set_mode("walk")
	main.player.global_position = Vector3(-1.6, 0, 1.6)
	main.yaw = deg_to_rad(90)
	main.pitch = -0.1
	await _wait(1.0)
	await _shot("changer")
	main._pause()
	await _wait(0.3)
	await _shot("menu")
	main.hud.show_menu("help")
	await _wait(0.2)
	await _shot("help")
	main._unpause()


func lineup() -> void:
	var root := Node3D.new()
	root.position = Vector3(0, 0, 8)
	main.add_child(root)
	Mk.box(root, Vector3(3, 0.02, 1.2), Vector3(0, 0.99, 0), Mk.mat(Color("#e9e5dd"), 0.9))
	Mk.box(root, Vector3(3, 1.2, 0.02), Vector3(0, 1.5, -0.4), Mk.mat(Color("#e9e5dd"), 0.9))
	var lt := OmniLight3D.new()
	lt.position = Vector3(0.3, 1.8, 0.9)
	lt.omni_range = 4.0
	lt.light_energy = 0.8
	root.add_child(lt)
	for i in Plush.TYPES.size():
		var tp: Dictionary = Plush.TYPES[i]
		var v := Plush.visual(tp)
		root.add_child(v)
		var row := int(i / 5.0)
		v.position = Vector3(-0.56 + (i % 5) * 0.28, 1.0 - Plush.bottom(tp), -0.05 + row * 0.3)
		v.rotation_degrees = Vector3(0, 18 if tp.id != "whale" else 35, 0)
	main.mode = "intro"
	main.cam.fov = 50.0
	main.cam.global_position = root.global_position + Vector3(0, 1.32, 1.15)
	main.cam.look_at(root.global_position + Vector3(0, 1.06, 0.1))
	await _wait(0.6)
	await _shot("lineup")
	main.mode = "walk"


func sim(count: int) -> void:
	var mc: Machine = main.machine
	main._start_walk()
	main._enter_machine()
	await _wait(3.0)
	var wins := 0
	var grabs := 0
	var slips := {}
	var qsum := 0.0
	var fails := 0
	var t0 := Time.get_ticks_msec()
	for i in count:
		Save.data.coins = 10
		Save.data.miss = 0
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
		await _until(func() -> bool: return mc.state == Machine.S.RETURN or mc.state == Machine.S.IDLE, 30.0)
		var hb: RigidBody3D = mc.held
		await _until(func() -> bool: return mc.state == Machine.S.RELEASE or mc.state == Machine.S.IDLE, 30.0)
		var at_rel := Vector3.ZERO
		if is_instance_valid(hb):
			at_rel = hb.global_position
		var ok := await _until(func() -> bool: return mc.state == Machine.S.IDLE, 30.0)
		if is_instance_valid(hb):
			print("   held %s at release %s -> now %s claw %s" % [hb.get_meta("type"), at_rel, hb.global_position, mc.car])
		if not ok:
			fails += 1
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
		var p: Vector3 = (b as RigidBody3D).global_position
		if p.y < 0.95 or absf(p.x) > 0.46 or absf(p.z) > 0.46:
			bad += 1
	print("SIM plays=%d wins=%d grabs=%d avg_q=%.2f slips=%s stuck=%d out_of_bounds=%d plush=%d secs=%.1f" % [count, wins, grabs, qsum / maxf(1.0, count), slips, fails, bad, mc.plushes.size(), (Time.get_ticks_msec() - t0) / 1000.0])
