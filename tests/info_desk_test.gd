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
	check(aud.cams.size() == 11 and crew.rigs.size() == 8, "eleven cameras and eight operators")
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
	for piece in ["piano", "quartet", "elise", "mozart"]:
		aud._select_piece(piece)
		check(aud._music.stream != null and aud._music.stream.get_length() > 1.0, "score loaded " + piece)
	aud._select_piece("piano")
	aud.next_piece()
	check(aud._piece == aud.PIECES.elise[0], "next piano piece")
	aud._select_piece("quartet")
	aud.next_piece()
	check(aud._piece == aud.PIECES.mozart[0], "next strings piece")
	shows.set_process(false)
	aud.show_in(true)
	game.player.global_position = Vector3(160, 1.0, -6.0)
	shows._apply_big(shows.SHOWS[3], "show", "", false)
	check(shows._pianist.visible and aud._piece == aud.PIECES.piano[0], "piano show selects canon")
	check(aud._music.playing, "canon starts during show")
	check(aud._music.attenuation_model == AudioStreamPlayer3D.ATTENUATION_DISABLED, "audible stage mix")
	await get_tree().create_timer(0.6).timeout
	check(aud._music.get_playback_position() > 0.0, "canon playback advances")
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
