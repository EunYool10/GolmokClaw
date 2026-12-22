class_name Alert
extends Control
## 1.16.0: 화면 위에 뜨는 시스템 경고. 발신기를 누르면 붉은 세모 느낌표와 붉은 테를 두른 흰 판에 무슨 일이 일어나는지 적고,
## 복구하면 같은 자리에 초록 표시로 알려 준다.
## 1.23: 화장실 비상벨은 따로 생긴 알림이 뜬다: 붉은 판에 눌린 둥근 벨 단추, 단추에서 퍼져 나가는 소리, 흰 칸에 어느 칸인지.

const RED := Color("#d92b2b")
const GREEN := Color("#2c8a55")
const W := 560.0
const H := 124.0

var danger := true
var bell := false
var title := ""
var text := ""
var small := ""
var t := 0.0
var dur := 0.0
var _box := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W, H)
	visible = false


func show_it(bad: bool, a: String, b: String, c := "", secs := 7.0) -> void:
	danger = bad
	bell = false
	title = a
	text = b
	small = c
	t = 0.0
	dur = secs
	queue_redraw()


## 화장실 비상벨: 누르면 ring, 끄면 초록 판으로. where: "1층 여자 화장실", stall: 칸 번호
func show_bell(ring: bool, where: String, stall: int) -> void:
	show_it(ring, "비상벨이 울려요" if ring else "비상벨을 껐어요", where, "상황실에서 이 층 화장실 전화로 걸어요. 안 받으면 사람이 와요" if ring else "상황실의 비상벨 표시도 꺼졌어요", 7.5 if ring else 4.0)
	bell = true
	_stall = stall


var _stall := 1


func on() -> bool:
	return t < dur


func _process(dt: float) -> void:
	if not on():
		visible = false
		return
	t += dt
	visible = not (get_parent().get_parent().menu_open() if get_parent().get_parent().has_method("menu_open") else false)
	var par := get_parent() as Control
	var k := minf(1.0, (par.size.x - 24.0) / W)
	scale = Vector2(k, k)
	var s := 1.0 - pow(1.0 - clampf(t / 0.28, 0.0, 1.0), 3.0)
	position = Vector2((par.size.x - W * k) / 2.0, lerpf(-40.0, 22.0, s))
	modulate.a = s * clampf((dur - t) / 0.4, 0.0, 1.0)
	queue_redraw()


## A triangle with round corners, its middle at c.
static func tri(c: Vector2, w: float, r: float) -> PackedVector2Array:
	var h := w * 0.87
	var p := [Vector2(0, -h * 0.58), Vector2(w / 2.0, h * 0.42), Vector2(-w / 2.0, h * 0.42)]
	var out := PackedVector2Array()
	for i in 3:
		var a: Vector2 = p[i]
		var d0 := ((p[(i + 2) % 3] as Vector2) - a).normalized()
		var d1 := ((p[(i + 1) % 3] as Vector2) - a).normalized()
		# the corner's circle touches both sides
		var m := a + (d0 + d1).normalized() * r * 2.0
		var n0 := Vector2(-d0.y, d0.x)
		if n0.dot(a - m) < 0.0:
			n0 = -n0
		var n1 := Vector2(-d1.y, d1.x)
		if n1.dot(a - m) < 0.0:
			n1 = -n1
		var a0 := n0.angle()
		var da := wrapf(n1.angle() - a0, -PI, PI)
		for k in 9:
			out.append(c + m + Vector2.from_angle(a0 + da * k / 8.0) * r)
	return out


func _draw_bell() -> void:
	var main_c := Color("#c81f1f") if danger else GREEN
	_box.bg_color = Color("#fffdfb")
	_box.set_corner_radius_all(12)
	_box.set_border_width_all(0)
	_box.corner_detail = 10
	_box.shadow_color = Color(0, 0, 0, 0.4)
	_box.shadow_size = 12
	_box.shadow_offset = Vector2(0, 4)
	draw_style_box(_box, Rect2(0, 0, W, H))
	# 왼쪽: 벽의 비상벨을 그대로 그린 붉은 판
	_box.bg_color = main_c
	_box.shadow_size = 0
	_box.corner_radius_top_right = 0
	_box.corner_radius_bottom_right = 0
	draw_style_box(_box, Rect2(0, 0, 150, H))
	var c := Vector2(75, 62)
	if danger:
		# 단추에서 양옆으로 퍼지는 소리 세 겹, 차례로 밝아진다
		for k in 3:
			var a := clampf(1.0 - absf(fmod(t * 3.0, 3.6) - float(k)) * 0.8, 0.16, 1.0)
			for s: float in [0.0, PI]:
				draw_arc(c, 42.0 + k * 11.0, s - 0.62, s + 0.62, 16, Color(1, 1, 1, a), 4.5, true)
	draw_circle(c, 34.0, Color.WHITE)
	draw_circle(c, 29.0, main_c.darkened(0.28))
	var push := 2.0 if danger and fmod(t, 0.9) < 0.45 else 0.0
	draw_circle(c + Vector2(0, push - 1.5), 25.0, main_c.lightened(0.12))
	if danger:
		# 종
		var b := c + Vector2(0, push - 2.0)
		var p := PackedVector2Array()
		for q: Array in [[-13, 8], [-9.5, 3], [-9, -4], [-6.4, -10], [0, -12.6], [6.4, -10], [9, -4], [9.5, 3], [13, 8]]:
			p.append(b + Vector2(q[0], q[1]))
		draw_colored_polygon(p, Color.WHITE)
		draw_circle(b + Vector2(0, 10.5), 3.4, Color.WHITE)
	else:
		draw_polyline(PackedVector2Array([c + Vector2(-11, -2), c + Vector2(-3, 7), c + Vector2(12, -11)]), Color.WHITE, 6.0, true)
	# 오른쪽: 어디 몇 번 칸인지 크게
	var x := 174.0
	_line(Vector2(x, 31), title, 21, main_c)
	var f := Mk.font_b
	draw_string(f, Vector2(x, 75), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#1f2226"))
	var tx := x + f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 14.0
	var lab := "%d번 칸" % _stall
	var lw := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	_box.bg_color = main_c
	_box.set_corner_radius_all(6)
	draw_style_box(_box, Rect2(tx, 49, lw + 22.0, 35))
	draw_string(f, Vector2(tx + 11.0, 75), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
	_line(Vector2(x, 102), small, 16, Color("#6b6f74"))


func _draw() -> void:
	if bell:
		_draw_bell()
		return
	var main_c := RED if danger else GREEN
	# the edge flashes three times, then stays
	var lit := not danger or t > 1.5 or fmod(t, 0.5) < 0.3
	_box.bg_color = Color("#fffdfb")
	_box.set_corner_radius_all(12)
	_box.set_border_width_all(6)
	_box.border_color = main_c if lit else Color("#f0a7a2")
	_box.corner_detail = 10
	_box.shadow_color = Color(0, 0, 0, 0.4)
	_box.shadow_size = 12
	_box.shadow_offset = Vector2(0, 4)
	draw_style_box(_box, Rect2(0, 0, W, H))
	var c := Vector2(76, 66)
	if danger:
		draw_colored_polygon(tri(c, 100.0, 9.0), RED)
		draw_colored_polygon(tri(c + Vector2(0, 2.5), 66.0, 4.0), Color.WHITE)
		var ex := PackedVector2Array([c + Vector2(-5.2, -20), c + Vector2(5.2, -20), c + Vector2(3.0, 7), c + Vector2(-3.0, 7)])
		draw_colored_polygon(ex, RED)
		draw_circle(c + Vector2(0, -20), 5.2, RED)
		draw_circle(c + Vector2(0, 16), 5.0, RED)
	else:
		draw_circle(c + Vector2(0, -4), 36.0, GREEN)
		draw_polyline(PackedVector2Array([c + Vector2(-16, -4), c + Vector2(-4, 8), c + Vector2(17, -17)]), Color.WHITE, 8.0, true)
	var x := 146.0
	_line(Vector2(x, 34), title, 27, main_c)
	_line(Vector2(x, 69), text, 21, Color("#26282b"))
	if small != "":
		_line(Vector2(x, 98), small, 16, Color("#6b6f74"))


func _line(p: Vector2, s: String, px: int, col: Color) -> void:
	var f := Mk.font_b
	while px > 11 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > W - p.x - 18.0:
		px -= 1
	draw_string(f, Vector2(p.x, p.y + (f.get_ascent(px) - f.get_descent(px)) * 0.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
