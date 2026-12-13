class_name Arcade
extends Node
## 2층 놀이방 and 쉼터: the punch and rhythm machines, the photo booth, the prize counter,
## the drink and snack machine, the water cooler and the lockers. main.gd hands uses and keys over here.

const DRINKS := [
	["barley", "보리차", Color("#c99a4f"), "구수하고 깔끔해요"],
	["apple", "사과 주스", Color("#e5483f"), "새콤달콤해요"],
	["berry", "딸기 우유", Color("#f39ab4"), "부드럽고 달콤해요"],
	["choco", "초코 우유", Color("#7a4a2f"), "진하고 달아요"],
	["soda", "탄산수", Color("#7fc8e8"), "톡 쏘고 시원해요"],
	["rice", "식혜", Color("#e9d7a6"), "밥알이 동동 떠 있어요"],
]
## 1.14.3: snacks in the same machine (음식 도감 · 골목 슈퍼와 같은 것)
const SNACKS := ["food_chips", "food_cookie", "food_kimbap"]
## Where each stands in the machine's window (upstairs.gd): shelf and column, as on its yellow tag
const SLOT := {"food_barley": 11, "food_soda": 14, "food_apple": 21, "food_rice": 24, "food_berry": 31, "food_choco": 34,
	"food_chips": 41, "food_cookie": 43, "food_kimbap": 51}
const LOCKER_NOTE := [
	"내 사물함이에요. 앞치마와 모자가 걸려 있어요",
	"점장님 사물함이에요. 우산과 서류 가방이 있어요",
	"주말 알바 사물함이에요. 후드티와 가방이 있어요",
	"청소 도구가 들어 있어요",
	"집게 부품과 공구 상자가 있어요",
	"비어 있는 사물함이에요",
]
const PUNCH_PRICE := 1
const RHYTHM_PRICE := 1
const BOOTH_PRICE := 2
const NEW_COST := 3
const BIG_COST := 10
const LOCKER_GIFT := 2
const BEAT := 0.5
const LEAD := 2.0
const HIT_Y := 262.0
const SPEED := 260.0
const NOTE_HZ := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25, 783.99]
const LANE_COL := ["#ff7aa8", "#ffd65a", "#7fd0ff"]
const LANE_X := [110.0, 200.0, 290.0]

var main: Node
var up: Upstairs
var busy := false
var game := ""
var auto := false
var _rng := RandomNumberGenerator.new()

var _p_state := ""
var _p_t := 0.0
var _p_v := 0.0
var last_punch := 0

var notes: Array = []
var r_on := false
var r_t0 := 0
var r_time := 0.0
var r_beat := -99
var r_judge := ""
var r_judge_t := 0.0
var r_res := ""
var r_combo := 0
var last_rhythm := -1
var _hot := [0.0, 0.0, 0.0]
var sv: SubViewport
var screen: Control

var _booth_plush: Node3D
var _bg := -1
var last_photo := ""
var count_l: Label


class Screen:
	extends Control
	var a: Arcade

	func _draw() -> void:
		a.draw_screen(self)


func _ready() -> void:
	_rng.randomize()
	sv = SubViewport.new()
	sv.size = Vector2i(400, 322)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	screen = Screen.new()
	screen.a = self
	screen.size = Vector2(400, 322)
	sv.add_child(screen)
	up.rhythm_mat.albedo_color = Color.WHITE
	up.rhythm_mat.albedo_texture = sv.get_texture()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	count_l = Label.new()
	count_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	count_l.offset_top = 40.0
	count_l.add_theme_font_override("font", Mk.ui_b if Mk.ui_b != null else Mk.ui)
	count_l.add_theme_font_size_override("font_size", 150)
	count_l.add_theme_color_override("font_color", Color("#fff7ea"))
	count_l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05, 0.9))
	count_l.add_theme_constant_override("outline_size", 18)
	count_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(count_l)


func _process(dt: float) -> void:
	if _p_state == "aim":
		_p_t += dt
		_p_v = 0.5 - 0.5 * cos(_p_t * (3.4 + _p_t * 0.5))
		up.gauge.scale.x = maxf(0.02, _p_v)
		if _p_t > 9.0:
			hit()
	if r_on:
		r_time = (Time.get_ticks_usec() - r_t0) / 1000000.0 - LEAD
		var bi := floori(r_time / BEAT)
		if bi != r_beat:
			r_beat = bi
			if r_time < float(notes[-1][0]) + 0.2:
				if bi % 4 == 0:
					Sfx.play("thud", -14.0, 1.3)
				else:
					Sfx.play("tick", -18.0, 1.5)
		for n in notes:
			if int(n[3]) == 0:
				if auto and absf(float(n[0]) - r_time) < 0.02:
					lane(int(n[1]))
				elif r_time - float(n[0]) > 0.16:
					n[3] = 3
					r_combo = 0
					_judge("놓쳤어요")
		if r_time > float(notes[-1][0]) + 1.0:
			_rhythm_end()
	for i in 3:
		_hot[i] = maxf(0.0, _hot[i] - dt)
	if r_judge_t > 0.0:
		r_judge_t -= dt
	if r_on or r_judge_t > -0.2:
		screen.queue_redraw()


# --- keys -------------------------------------------------------------------------------

func is_game(view: String) -> bool:
	return view == "punch" or view == "rhythm" or view == "booth"


func keys(pad: bool) -> Array:
	var bk: Array = [["B"] if pad else ["Q"], "돌아가기", "back"]
	var go: Array = ["A"] if pad else ["E"]
	match str(main.inspect):
		"punch":
			if _p_state == "aim":
				return [[go, "펀치", "hit"]]
			if busy:
				return []
			return [[go, "시작 · 코인 1개", "hit"], bk]
		"rhythm":
			if r_on:
				return [[["←", "↓", "→"], "두드리기", ""], [["B"] if pad else ["Q"], "그만하기", "back"]]
			return [[go, "시작 · 코인 1개", "hit"], bk]
		"booth":
			return []
	return [bk]


func touch_buttons() -> Array:
	match str(main.inspect):
		"punch":
			if _p_state == "aim":
				return [["hit", "펀치"]]
			if busy:
				return []
			return [["hit", "시작"], ["back", "돌아가기"]]
		"rhythm":
			if r_on:
				return [["lane0", "◀"], ["lane1", "▼"], ["lane2", "▶"], ["back", "그만"]]
			return [["hit", "시작"], ["back", "돌아가기"]]
	return []


## Keys while looking at one of the games. True when the key was used here.
func input(e: InputEvent) -> bool:
	if main.mode != "inspect":
		return false
	match str(main.inspect):
		"punch":
			if e.is_action_pressed("use") or e.is_action_pressed("drop"):
				hit()
				return true
			if busy and (e.is_action_pressed("leave") or e.is_action_pressed("menu")):
				return true
		"rhythm":
			if r_on:
				if e.is_action_pressed("m_left"):
					lane(0)
					return true
				if e.is_action_pressed("m_back") or e.is_action_pressed("m_fwd"):
					lane(1)
					return true
				if e.is_action_pressed("m_right"):
					lane(2)
					return true
				if e.is_action_pressed("use") or e.is_action_pressed("drop"):
					return true
			elif e.is_action_pressed("use") or e.is_action_pressed("drop"):
				hit()
				return true
		"booth":
			if busy:
				return true
	return false


func hit() -> void:
	match str(main.inspect):
		"punch":
			if _p_state == "aim":
				_punch()
			elif not busy:
				punch_use()
		"rhythm":
			if not r_on:
				rhythm_use()


## Leaving a game's view stops it.
func on_mode(m: String) -> void:
	if m == "inspect" and is_game(str(main.inspect)):
		return
	if _p_state == "aim":
		_p_state = ""
		_fold()
	if r_on:
		r_on = false
		r_res = ""
		busy = false
		game = ""
		_redraw_once()
	if game == "booth" and not busy:
		game = ""
	count_l.text = ""


func _pay(n: int, what: String) -> bool:
	if Save.pay(n):
		return true
	Sfx.play("fail")
	main.hud.toast_msg("%s 코인 %d개가 필요해요" % [what, n], 3.0)
	return false


# --- 펀치 세기 -----------------------------------------------------------------------------

func punch_use() -> void:
	if busy or not _pay(PUNCH_PRICE, "펀치 세기는"):
		return
	busy = true
	game = "punch"
	main._todo("punch")
	if main.mode != "inspect" or main.inspect != "punch":
		main._enter_inspect("punch")
	Sfx.play("coin")
	up.punch_l.text = "000"
	var tw := create_tween()
	tw.tween_property(up.bag, "rotation_degrees:x", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if game != "punch":
		return
	_p_t = 0.0
	_p_state = "aim"
	main.hud.toast_msg("게이지가 가득 찼을 때 누르세요", 2.5)


func _punch() -> void:
	_p_state = "hit"
	var power := _p_v
	var score := clampi(int(round(pow(power, 1.7) * 980.0)) + _rng.randi_range(0, 19), 0, 999)
	last_punch = score
	Sfx.play("punch")
	var tw := create_tween()
	tw.tween_property(up.bag, "rotation_degrees:x", 55.0, 0.07)
	tw.tween_property(up.bag, "rotation_degrees:x", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tc := create_tween()
	tc.tween_method(func(v: float) -> void: up.punch_l.text = "%03d" % int(v), 0.0, float(score), 0.9)
	await tc.finished
	var best := score > int(Save.data.get("punch", 0))
	if best:
		Save.data.punch = score
		Save.save()
		up.set_punch_best()
	var msg := "살짝 톡 쳤어요" if score < 300 else ("괜찮은 펀치예요" if score < 600 else ("아주 센 펀치예요" if score < 900 else "엄청난 펀치예요! 코인 1개를 돌려받아요"))
	if score >= 900:
		Save.give_coins(1)
		Sfx.play("win")
	elif best:
		Sfx.play("chime")
	main.hud.toast_msg("%d점 · %s" % [score, msg] + (" · 새 최고 기록!" if best else ""), 3.5)
	await get_tree().create_timer(1.2).timeout
	_fold()
	_p_state = ""
	busy = false
	game = ""


func _fold() -> void:
	var tw := create_tween()
	tw.tween_property(up.bag, "rotation_degrees:x", -190.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(up.gauge, "scale:x", 0.02, 0.5)


# --- 박자 맞추기 ---------------------------------------------------------------------------

func rhythm_use() -> void:
	if busy or not _pay(RHYTHM_PRICE, "박자 맞추기는"):
		return
	busy = true
	game = "rhythm"
	main._todo("rhythm")
	if main.mode != "inspect" or main.inspect != "rhythm":
		main._enter_inspect("rhythm")
	Sfx.play("coin")
	_chart()
	r_res = ""
	r_judge = ""
	r_combo = 0
	r_beat = -99
	r_t0 = Time.get_ticks_usec()
	r_time = -LEAD
	r_on = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Today's song: about 16 seconds at 120 beats a minute, a short rest at the end of each bar of 8.
func _chart() -> void:
	notes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = Save.today() * 31 + 7
	var ln := 1
	var pi := 4
	for b in 32:
		if b % 8 == 7:
			continue
		var subs: Array = [0.0] if rng.randf() < 0.62 else [0.0, 0.5]
		for s in subs:
			if rng.randf() < 0.75:
				ln = clampi(ln + rng.randi_range(-1, 1), 0, 2)
			else:
				ln = rng.randi_range(0, 2)
			pi = clampi(pi + (ln - 1) * rng.randi_range(1, 2) + rng.randi_range(-1, 1), 0, NOTE_HZ.size() - 1)
			notes.append([(b + float(s)) * BEAT, ln, float(NOTE_HZ[pi]) / 523.25, 0])


func lane(i: int) -> void:
	if not r_on:
		return
	_hot[i] = 0.14
	up.press_btn(i)
	var best := -1
	var bd := 0.16
	for k in notes.size():
		var n: Array = notes[k]
		if int(n[3]) == 0 and int(n[1]) == i and absf(float(n[0]) - r_time) <= bd:
			bd = absf(float(n[0]) - r_time)
			best = k
	if best < 0:
		Sfx.play("click", -14.0)
		return
	var nb: Array = notes[best]
	nb[3] = 1 if bd <= 0.07 else 2
	r_combo += 1
	Sfx.play("note", -4.0, float(nb[2]))
	_judge("정확해요!" if bd <= 0.07 else "좋아요")


func _judge(t: String) -> void:
	r_judge = t
	r_judge_t = 0.6


func _rhythm_end() -> void:
	r_on = false
	var c := [0, 0, 0, 0]
	for n in notes:
		c[int(n[3])] += 1
	var score := int(round((c[1] * 2 + c[2]) * 100.0 / (2.0 * notes.size())))
	last_rhythm = score
	var best := score > int(Save.data.get("rhythm", 0))
	if best:
		Save.data.rhythm = score
		Save.save()
	r_res = "정확 %d · 좋아요 %d · 놓침 %d" % [c[1], c[2], c[3]]
	r_judge = "%d점" % score
	r_judge_t = 0.0
	if score >= 90:
		Save.give_coins(1)
		Sfx.play("win")
		main.hud.toast_msg("%d점! 90점을 넘어서 코인 1개를 돌려받아요" % score + (" · 새 최고 기록!" if best else ""), 4.0)
	else:
		Sfx.play("chime" if best else "click")
		main.hud.toast_msg("%d점 · 90점이 넘으면 코인을 돌려받아요" % score + (" · 새 최고 기록!" if best else ""), 4.0)
	busy = false
	game = ""
	_redraw_once()


func _redraw_once() -> void:
	screen.queue_redraw()
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE


func draw_screen(c: Control) -> void:
	var f: Font = Mk.ui_b if Mk.ui_b != null else Mk.ui
	c.draw_rect(Rect2(0, 0, 400, 322), Color("#14183a"))
	for i in 3:
		var lc := Color(LANE_COL[i])
		c.draw_rect(Rect2(LANE_X[i] - 40.0, 0, 80, 322), Color(lc, 0.1 + _hot[i] * 2.0))
		c.draw_arc(Vector2(LANE_X[i], HIT_Y), 24.0, 0, TAU, 32, Color(lc, 0.9), 3.0)
	c.draw_line(Vector2(60, HIT_Y), Vector2(340, HIT_Y), Color(1, 1, 1, 0.25), 2.0)
	if r_on:
		for n in notes:
			if int(n[3]) != 0:
				continue
			var y := HIT_Y - (float(n[0]) - r_time) * SPEED
			if y < -30.0 or y > 340.0:
				continue
			var p := Vector2(LANE_X[int(n[1])], y)
			c.draw_circle(p, 21.0, Color(LANE_COL[int(n[1])]))
			c.draw_circle(p, 9.0, Color(1, 1, 1, 0.85))
		if r_time < 0.0:
			c.draw_string(f, Vector2(0, 150), str(ceili(-r_time)), HORIZONTAL_ALIGNMENT_CENTER, 400, 64, Color("#fff7ea"))
		var hits := 0
		for n in notes:
			if int(n[3]) == 1:
				hits += 2
			elif int(n[3]) == 2:
				hits += 1
		c.draw_string(f, Vector2(12, 30), "%d점" % int(round(hits * 100.0 / (2.0 * notes.size()))), HORIZONTAL_ALIGNMENT_LEFT, 180, 24, Color("#fff7ea"))
		if r_combo >= 3:
			c.draw_string(f, Vector2(208, 30), "%d번 연속" % r_combo, HORIZONTAL_ALIGNMENT_RIGHT, 180, 24, Color("#ffd65a"))
		if r_judge_t > 0.0:
			c.draw_string(f, Vector2(0, 120), r_judge, HORIZONTAL_ALIGNMENT_CENTER, 400, 34, Color(1, 1, 1, clampf(r_judge_t * 3.0, 0, 1)))
	elif r_res != "":
		c.draw_string(f, Vector2(0, 110), r_judge, HORIZONTAL_ALIGNMENT_CENTER, 400, 60, Color("#ffd65a"))
		c.draw_string(f, Vector2(0, 160), r_res, HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Color("#fff7ea"))
		c.draw_string(f, Vector2(0, 200), "최고 %d점" % int(Save.data.get("rhythm", 0)), HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Color("#c9cff0"))
	else:
		c.draw_string(f, Vector2(0, 92), "박자 맞추기", HORIZONTAL_ALIGNMENT_CENTER, 400, 46, Color("#fff7ea"))
		c.draw_string(f, Vector2(0, 136), "코인 1개를 넣으면 시작해요", HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Color("#c9cff0"))
		c.draw_string(f, Vector2(0, 168), "최고 %d점" % int(Save.data.get("rhythm", 0)), HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Color("#ffd65a"))


# --- 사진 부스 ------------------------------------------------------------------------------

func booth_use() -> void:
	if busy:
		return
	if not bool(Save.data.free) and int(Save.data.coins) < BOOTH_PRICE:
		Sfx.play("fail")
		main.hud.toast_msg("사진 부스는 코인 %d개가 필요해요" % BOOTH_PRICE, 3.0)
		return
	main._pick_open("booth")


## Sits the plush on the stool, counts down, takes the picture and prints it with a border.
func booth_shoot(t: Dictionary) -> void:
	if busy or not _pay(BOOTH_PRICE, "사진 부스는"):
		return
	busy = true
	game = "booth"
	_bg = (_bg + 1) % Upstairs.BOOTH_BG.size()
	up.set_backdrop(_bg)
	var d := Time.get_date_dict_from_system()
	up.booth_date.text = "골목 뽑기방 · %04d.%02d.%02d" % [d.year, d.month, d.day]
	up.booth_date.modulate = Color("#fff7ea") if _bg == 3 else Color("#2b2723")
	_clear_plush()
	var v := Plush.visual(t)
	up.add_child(v)
	v.rotation_degrees.y = 90.0
	var tb := Transform3D(v.basis.orthonormalized(), Vector3.ZERO) * v.get_aabb()
	var k := minf(1.0, 0.24 / maxf(tb.size.y, 0.001))
	v.scale = Vector3.ONE * k
	var cc := tb.get_center()
	v.position = up.stool_top + Vector3(-cc.x * k, -tb.position.y * k + 0.001, -cc.z * k)
	_booth_plush = v
	Sfx.play("coin")
	main._enter_inspect("booth")
	await get_tree().create_timer(1.1).timeout
	for n in [3, 2, 1]:
		if main.mode != "inspect" or main.inspect != "booth":
			_booth_abort()
			return
		count_l.text = str(n)
		Sfx.play("tick", -2.0, 1.2)
		await get_tree().create_timer(0.75).timeout
	count_l.text = ""
	if main.mode != "inspect" or main.inspect != "booth":
		_booth_abort()
		return
	main.hud.root.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	main.hud.root.visible = true
	Sfx.play("shutter")
	var card := _compose(img, _bg)
	var dir: String = main._photo_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var tm := Time.get_datetime_dict_from_system()
	var fname := "골목뽑기방_%04d%02d%02d_%02d%02d%02d.png" % [tm.year, tm.month, tm.day, tm.hour, tm.minute, tm.second]
	last_photo = dir.path_join(fname)
	var err := card.save_png(last_photo)
	main.hud.photo_flash(card)
	up.show_print(card)
	if err == OK:
		main.hud.toast_msg("사진이 나왔어요. 사진첩에 넣었고, 내 방 액자에도 걸 수 있어요", 4.0)
		main._card("photo")
	else:
		main.hud.toast_msg("사진을 저장하지 못했어요", 3.0)
	await get_tree().create_timer(1.8).timeout
	_clear_plush()
	busy = false
	game = ""
	if main.mode == "inspect" and main.inspect == "booth":
		main._set_mode("walk")


func _booth_abort() -> void:
	count_l.text = ""
	_clear_plush()
	busy = false
	game = ""


func _clear_plush() -> void:
	if _booth_plush != null and is_instance_valid(_booth_plush):
		_booth_plush.queue_free()
	_booth_plush = null


## The middle of the shot, in a frame the colour of the backdrop, with dots along the bottom.
static func _compose(img: Image, bg: int) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var cw := mini(w, int(h * 0.82))
	var src := img.get_region(Rect2i(int((w - cw) / 2.0), 0, cw, h))
	src.convert(Image.FORMAT_RGBA8)
	src.resize(656, 800, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(736, 960, false, Image.FORMAT_RGBA8)
	out.fill(Color(Upstairs.BOOTH_BG[bg][2]))
	out.blit_rect(src, Rect2i(0, 0, 656, 800), Vector2i(40, 40))
	var dots := ["#ff7aa8", "#ffd65a", "#7fd0ff", "#7fe08a", "#c9b3f0"]
	for i in 5:
		Upstairs._disc(out, Vector2i(208 + i * 80, 900), 13, Color(dots[i]))
	return out


# --- 경품 교환소 ------------------------------------------------------------------------------

func prize_new() -> void:
	var pool: Array = []
	for s in ["land", "sea", "egg"]:
		for t in Plush.in_set(s):
			if int(Save.data.owned.get(t.id, 0)) <= 0:
				pool.append(t)
	if pool.is_empty():
		main.hud.page_note = "골목 친구들, 바다 친구들, 계란이를 모두 모았어요. 큰 인형으로 바꿔 보세요."
		main.hud.show_menu("prize")
		return
	if int(Save.dupes()[0]) < NEW_COST:
		Sfx.play("fail")
		main.hud.page_note = "겹친 인형이 %d개 있어야 해요. (지금 %d개)" % [NEW_COST, int(Save.dupes()[0])]
		main.hud.show_menu("prize")
		return
	Save.spend_dupes(NEW_COST)
	var t: Dictionary = pool[_rng.randi() % pool.size()]
	var done := Save.add_item(t.id)
	main._unpause()
	Sfx.play("win")
	main._detail_list = [t]
	main._detail_i = 0
	if not main.testing and not main.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.hud.viewer.show_plush(t, int(Save.data.owned.get(t.id, 0)), str(Save.data.first.get(t.id, "")), 0, 1, "경품으로 받았어요! 처음 보는 인형이에요")
	main._card("new_kind")
	main._after_gain(done, 1.0)


func prize_big() -> void:
	if int(Save.dupes()[0]) < BIG_COST:
		Sfx.play("fail")
		main.hud.page_note = "겹친 인형이 %d개 있어야 해요. (지금 %d개)" % [BIG_COST, int(Save.dupes()[0])]
		main.hud.show_menu("prize")
		return
	main._unpause()
	main._pick_open("big")


func make_big(t: Dictionary) -> bool:
	if not Save.spend_dupes(BIG_COST):
		Sfx.play("fail")
		main.hud.toast_msg("겹친 인형이 %d개 있어야 해요" % BIG_COST, 3.0)
		return false
	var list: Array = Save.data.get("big", [])
	list.append(t.id)
	Save.data.big = list
	Save.save()
	up.refresh_big()
	Sfx.play("win")
	main.hud.toast_msg("큰 %s 받았어요. 경품 교환소 선반에 올려 두었어요" % main._josa(str(t.name)), 4.0)
	return true


# --- 쉼터 ---------------------------------------------------------------------------------

func drink(i: int) -> void:
	if i < 0 or i >= DRINKS.size():
		return
	if not Save.pay(1):
		Sfx.play("fail")
		main.hud.page_note = "코인이 모자라요."
		main.hud.show_menu("vend", "", "drink:%d" % i)
		return
	main._unpause()
	var d: Array = DRINKS[i]
	Sfx.play("coin")
	up.vend_drop("food_" + str(d[0]))
	await get_tree().create_timer(0.3).timeout
	Sfx.play("clunk", -4.0, 1.3)
	Food.eat("food_" + str(d[0]))
	main._after_eat("food_" + str(d[0]))
	var tried: Array = Save.data.get("drinks", [])
	var fresh := not tried.has(d[0])
	if fresh:
		tried.append(d[0])
		Save.data.drinks = tried
		Save.save()
	var msg := "%s 마셨어요. %s" % [main._josa(str(d[1])), d[3]]
	if fresh and tried.size() == DRINKS.size():
		msg += " · 자판기 음료를 모두 마셔 봤어요!"
		Sfx.play("chime")
	main.hud.toast_msg(msg, 3.5)


func snack(id: String) -> void:
	var t := Food.by_id(id)
	if t.is_empty() or not SNACKS.has(id):
		return
	var price := int(t.price)
	if not Save.pay(price):
		Sfx.play("fail")
		main.hud.page_note = "코인이 모자라요."
		main.hud.show_menu("vend", "", "snack:" + id)
		return
	main._unpause()
	Sfx.play("coin")
	up.vend_drop(id)
	await get_tree().create_timer(0.3).timeout
	Sfx.play("clunk", -4.0, 1.3)
	Food.eat(id)
	main._after_eat(id)
	main.hud.toast_msg("%s 먹었어요. %s" % [main._josa(str(t.name)), str(t.get("taste", ""))], 3.5)


func water() -> void:
	Sfx.play("tick", -6.0, 0.5)
	main.hud.toast_msg("정수기에서 시원한 물을 한 잔 마셨어요", 3.0)


# --- 사물함 -------------------------------------------------------------------------------

func locker_open(i: int) -> bool:
	return i >= 0 and i < up.lockers.size() and bool(up.lockers[i].open)


func locker(i: int) -> void:
	if i < 0 or i >= up.lockers.size():
		return
	var l: Dictionary = up.lockers[i]
	l.open = not bool(l.open)
	var tw := create_tween()
	tw.tween_property(l.door, "rotation_degrees:y", -105.0 if l.open else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	Sfx.play("door" if l.open else "clunk", -6.0, 1.4)
	if not l.open:
		return
	if i == up.locker_lucky() and int(Save.data.get("locker", 0)) != Save.today():
		Save.data.locker = Save.today()
		Save.give_coins(LOCKER_GIFT)
		Sfx.play("coin")
		main.hud.toast_msg("사물함 안에 동전 봉투가 있었어요. 코인 %d개를 받았어요" % LOCKER_GIFT, 3.5)
		get_tree().create_timer(0.6).timeout.connect(func() -> void: (l.env as Node3D).visible = false)
	else:
		main.hud.toast_msg(LOCKER_NOTE[i], 2.5)
