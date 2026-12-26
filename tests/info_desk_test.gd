extends Node

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
	else:
		print("PASS: ", label)

func _ready() -> void:
	var game = load("res://main.tscn").instantiate()
	add_child(game)
	var desk = game.floors.aud.desk
	check(desk != null, "desk created")
	if desk == null:
		get_tree().quit(1)
		return
	check(game.floors.fx.get("idesk") == desk, "interaction registered")
	check(desk.mats.size() == 2, "two monitor materials")
	check(game.floors.usables.has("fx:idesk:mon:0") and game.floors.usables.has("fx:idesk:mon:1"), "both monitors usable")
	for i in 12:
		var prop := "fx:idesk:prop:%d" % i
		check(game.floors.usables.has(prop) and not game.floors.fx_prompt(prop).is_empty(), "desk prop %d" % i)
	check(desk.task_lamp != null, "desk lamp created")
	game.floors.fx_use("fx:idesk:prop:6")
	check(desk.task_lamp.visible, "desk lamp on")
	game.floors.fx_use("fx:idesk:prop:6")
	check(not desk.task_lamp.visible, "desk lamp off")
	check(game.floors.aud.shows.H.size() == 2, "both halls available")
	check(Tel.EXT.size() == 15, "extension directory")
	check(game.tel.places.has(13) and game.tel.places.has(14), "new phones installed")
	for ext in [11, 12, 13, 14]:
		check(not game.tel.talk.hi(ext)[1].is_empty(), "staff greeting %d" % ext)
	for k in 2:
		var id := "fx:idesk:mon:%d" % k
		var count: int = desk.PROGS[k].size()
		check(not game.floors.fx_prompt(id).is_empty(), "prompt %d" % k)
		for i in count:
			game.floors.fx_use(id)
			check(int(desk.prog[k]) == (i + 1) % count, "monitor %d step %d" % [k, i])
		check(int(desk.prog[k]) == 0, "monitor %d wraps" % k)
	var aud = game.floors.aud
	var crew = aud.crew
	check(aud.cams.size() == 41 and crew.rigs.size() == 23, "41 cameras and 23 movable rigs")
	var staffed := 0
	var remote := 0
	for rig: Dictionary in crew.rigs:
		if rig.op != null:
			staffed += 1
		elif bool(aud.cams[int(rig.i)].get("remote", false)):
			remote += 1
	check(staffed == 8 and remote == 15, "8 original operators and 15 remote cameras")
	aud.pick_cam(11)
	check(not bool(aud.cams[11].get("fixed", false)), "remote camera remains adjustable")
	aud.pick_cam(0)
	var fixed := 0
	for cam: Dictionary in aud.cams:
		if bool(cam.get("fixed", false)):
			fixed += 1
	check(fixed == 15, "15 fixed cameras")
	check(not game.floors.usables.has("fx:venue:0") and game.floors.usables.has("fx:venue:32"), "stage panels removed and hall controls retained")
	check(game.floors.fx.has("booth") and aud.BOOTH_EQ.size() >= 15, "booth equipment controls registered")
	for i in aud.BOOTH_EQ.size():
		var eq_id := "fx:booth:%d" % i
		check(game.floors.usables.has(eq_id) and not game.floors.fx_prompt(eq_id).is_empty(), "booth control %d available" % i)
		check(game.floors.fx_use(eq_id).contains("실행했어요"), "booth control %d works" % i)
	check(game.cam.far >= 120.0, "hall visitors remain inside camera range")
	aud.pick_cam(40)
	var fixed_angle: Array = aud.angle(40)
	aud.goto_home()
	aud.goto_preset(0)
	check(aud.angle(40) == fixed_angle, "fixed camera stays fixed")
	aud.pick_cam(0)
	check(aud.in_booth(Vector3(151.0, 6.8, 14.5)), "west booth wing")
	check(aud.in_booth(Vector3(169.0, 6.8, 14.5)), "east booth wing")
	check(game.floors.usables.has("intercom:aud:-6.4") and game.floors.usables.has("intercom:aud:6.4"), "wing intercoms registered")
	aud.intercom_call(1)
	check(aud.ic_channel == 1 and not aud.ic_log.is_empty(), "intercom channel response")
	var venue = game.floors.fx.get("venue")
	check(venue != null and venue.devices.size() == 200, "200 venue controls")
	if venue != null:
		for i in 200:
			var id := "fx:venue:%d" % i
			check(not game.floors.fx_prompt(id).is_empty(), "venue prompt %d" % i)
			game.floors.fx_use(id)
			check(bool(venue.devices[i].on), "venue on %d" % i)
			game.floors.fx_use(id)
			check(not bool(venue.devices[i].on), "venue off %d" % i)
	for page in 5:
		desk.ui_page = page
		check(not desk.ui_lines().is_empty(), "desk page %d" % page)
		check(not desk.ui_actions().is_empty(), "desk actions %d" % page)
		desk.ui_row = 0
		desk.ui_action(0)
	crew.set_auto(false)
	check(not crew.auto_dir, "manual direction")
	crew.set_auto(true)
	check(crew.auto_dir, "automatic direction")
	for mode in 5:
		crew.set_fx(mode)
		check(crew.fx_mode == mode, "effect mode %d" % mode)
	crew.set_fx(0)
	# 카메라가 다른 강당을 보더라도 객석이 플레이어 위치 때문에 사라지지 않는다.
	var shows = aud.shows
	shows._zone()
	check(shows._roots[0].visible and shows._roots[1].visible, "both audience roots visible")
	# 공연 조명에서 객석 등을 꺼도 무대의 간접광으로 손님이 보인다.
	aud.lv.house = 0.0
	aud.lv.stage = 0.9
	aud.lv.gm = 1.0
	aud.bo = false
	# 공연 곡은 콘솔에서 바꿀 수 있고 무대에서도 재생된다.
	for piece in ["piano", "canon", "quartet", "guitar", "trio", "orchestra"]:
		aud._select_piece(piece)
		check(aud._music.stream != null and aud._music.stream.get_length() > 1.0, "score loaded " + piece)
	aud._select_piece("piano")
	aud.next_piece()
	check(aud._piece == aud.PIECES.canon[0], "next piano piece")
	aud._select_piece("quartet")
	aud.next_piece()
	check(aud._piece == aud.PIECES.guitar[0], "next strings piece")
	shows.set_process(false)
	aud.show_in(true)
	game.player.global_position = Vector3(160, 1.0, -6.0)
	shows._apply_big(shows.SHOWS[3], "show", "", false)
	check(shows._pianist.visible and aud._piece == aud.PIECES.piano[0], "piano show selects piano")
	check(aud._music.playing, "music starts during show")
	check(aud._music.attenuation_model == AudioStreamPlayer3D.ATTENUATION_DISABLED, "audible stage mix")
	await get_tree().create_timer(0.6).timeout
	check(aud._music.get_playback_position() > 0.0, "music playback advances")
	aud.play_bgm(false)
	check(not aud._music.playing, "music stops")
	aud.lv.house = 0.0
	aud.lv.stage = 0.9
	aud.lv.gm = 1.0
	aud._lights()
	check(aud._house[0][0].visible and aud._house[0][0].light_energy > 0.0, "audience fill during show")
	aud.bo = true
	aud._lights()
	check(not aud._house[0][0].visible, "blackout disables audience fill")
	aud.bo = false
	game.hud.menu.visible = true
	game.hud.page = "tel"
	var tel = game.tel
	for pair in [[13, 0], [0, 13], [14, 11], [0, 14]]:
		tel.me = pair[0]
		tel.st = "dial"
		tel.digits = str(Tel.EXT[pair[1]][0])
		tel._call()
		check(tel.other == pair[1] and tel.st == "out", "dial %d to %d" % pair)
		if pair[1] != 0:
			tel._process(10.0)
			check(tel.st == "talk", "staff answers %d" % pair[1])
		tel.hang()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
