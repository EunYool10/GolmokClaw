extends SceneTree
## Makes the surface textures in assets/tex (wallpaper, wood floor, furniture wood, wear).
## Run: godot --headless --path . --script res://tools/make_textures.gd
## Only the herringbone floor of 내 방: add  -- --herring
## Only the terrazzo floor of the 1층 shop (1.25.0): add  -- --terrazzo
## All of them tile without seams. Sizes: paper 1.6 m, floor 1.6 m, furniture wood 0.8 m.

const OUT := "res://assets/tex/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if "--terrazzo" in OS.get_cmdline_user_args():
		_terrazzo()
		print("terrazzo done")
		quit()
		return
	if "--herring" in OS.get_cmdline_user_args():
		_herring()
		print("herring done")
		quit()
		return
	var fib := _fibres(512, 11, 2600)
	_paper(fib)
	_dots(fib)
	_save(_normal(fib, 512, 2.2), "paper_n")
	_floor()
	_wood()
	_grime()
	print("textures done")
	quit()


func _save(img: Image, name: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


## Seamless smooth noise, 0..1. period in pixels.
func _noise(px: int, period: float, seed_n: int, oct := 3) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.seed = seed_n
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0 / period
	n.fractal_octaves = oct
	var img := n.get_seamless_image(px, px, false, false, 0.1, true)
	var out := PackedFloat32Array()
	out.resize(px * px)
	for y in px:
		for x in px:
			out[y * px + x] = img.get_pixel(x, y).r
	return out


## Paper fibres: many short soft strokes, as a height field around 0.5.
func _fibres(px: int, seed_n: int, count: int) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	h.resize(px * px)
	h.fill(0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for k in count:
		var x := rng.randf() * px
		var y := rng.randf() * px
		var a := rng.randf() * TAU
		var l := rng.randf_range(3.0, 14.0)
		var v := rng.randf_range(-0.22, 0.22)
		for s in int(l):
			h[posmod(int(y + sin(a) * s), px) * px + posmod(int(x + cos(a) * s), px)] += v
	for i in px * px:
		h[i] += rng.randf_range(-0.05, 0.05)
	return _blur(h, px)


func _blur(h: PackedFloat32Array, px: int) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(px * px)
	for y in px:
		for x in px:
			var s := 0.0
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					s += h[posmod(y + dy, px) * px + posmod(x + dx, px)]
			o[y * px + x] = s / 9.0
	return o


## Tangent-space normal map (OpenGL style) from a tiling height field.
func _normal(h: PackedFloat32Array, px: int, strength: float) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	for y in px:
		for x in px:
			var dx := h[y * px + (x + 1) % px] - h[y * px + (x - 1 + px) % px]
			var dy := h[((y + 1) % px) * px + x] - h[((y - 1 + px) % px) * px + x]
			var n := Vector3(-dx * strength, dy * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return img


func _shade(c: Color, k: float) -> Color:
	# darker spots also turn a little yellow, like old paper
	return Color(c.r * (1.0 + k), c.g * (1.0 + k), c.b * (1.0 + k * 1.35))


## Cream wallpaper with thin stripes (period 0.1 m), uneven print and soft stains.
func _paper(fib: PackedFloat32Array) -> void:
	var px := 512
	var low := _noise(px, 170.0, 3, 2)
	var mid := _noise(px, 22.0, 7, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var base := Color("#ede4d0")
	var stripe := Color("#e2d6bc")
	for y in px:
		for x in px:
			var i := y * px + x
			var sx := x % 32
			var c := base
			if sx < 6:
				c = stripe.lerp(base, 0.15 * mid[i])
			elif sx == 6:
				c = stripe.lerp(base, 0.6)
			elif sx == 18:
				c = base.darkened(0.022 + 0.01 * mid[i])
			var k := (low[i] - 0.5) * 0.055 + (mid[i] - 0.5) * 0.016 + (fib[i] - 0.5) * 0.05 + rng.randf_range(-0.005, 0.005)
			img.set_pixel(x, y, _shade(c, k))
	_save(img, "wall_paper")


## Off-white wallpaper with blue and green dots, a little off the grid like real print.
func _dots(fib: PackedFloat32Array) -> void:
	var px := 512
	var low := _noise(px, 170.0, 13, 2)
	var mid := _noise(px, 9.0, 17, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var base := Color("#f1f1ea")
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	for y in px:
		for x in px:
			var i := y * px + x
			img.set_pixel(x, y, _shade(base, (low[i] - 0.5) * 0.05 + (fib[i] - 0.5) * 0.05))
	var cols := [Color("#7fb2dc"), Color("#8ccaa0")]
	for row in 16:
		for col in 16:
			var cx := col * 32 + (16 if row % 2 == 1 else 0) + 8 + rng.randf_range(-1.2, 1.2)
			var cy := row * 32 + 8 + rng.randf_range(-1.2, 1.2)
			var r := 5.5 + rng.randf_range(-0.5, 0.4)
			var dc: Color = (cols[(row + col) % 2] as Color).lightened(rng.randf_range(-0.03, 0.04))
			for yy in range(int(cy - 8), int(cy + 9)):
				for xx in range(int(cx - 8), int(cx + 9)):
					var d := Vector2(xx + 0.5 - cx, yy + 0.5 - cy).length()
					var a := clampf(r + 0.5 - d, 0.0, 1.0)
					if a <= 0.0:
						continue
					var p := Vector2i(posmod(xx, px), posmod(yy, px))
					var ink := dc.darkened((mid[p.y * px + p.x] - 0.5) * 0.12)
					img.set_pixelv(p, img.get_pixelv(p).lerp(ink, a * 0.96))
	_save(img, "wall_dots")


## Wood grain value at a point of a board: 0 light .. 1 dark (latewood lines).
## t: across the board 0..1, u: along it 0..1, s: board seed.
func _grain(t: float, u: float, s: int, fr: float, wob := 0.0) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = s * 7919 + 13
	var w1 := r.randf_range(0.6, 1.6)
	var p1 := r.randf() * TAU
	var w2 := r.randf_range(2.0, 4.0)
	var p2 := r.randf() * TAU
	var arch := r.randf_range(-1.6, 1.6)
	var m := r.randf_range(0.25, 0.75)
	var sharp := r.randf_range(3.0, 7.0)
	var ph := wob + t * fr + 0.35 * sin(TAU * u * w1 + p1) + 0.08 * sin(TAU * u * w2 + p2) + arch * (u - m) * (u - m) * fr * 0.5
	var w := 0.5 + 0.5 * sin(ph * TAU)
	return 0.75 * pow(w, sharp) + 0.25 * w * w


## Oak-coloured wood floor: 0.2 m boards (128 px) of mixed lengths, small gaps, a few knots,
## slightly worn. Albedo 1024, normal and roughness 512.
func _floor() -> void:
	var px := 1024
	var rows := 8
	var bw := px / rows
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var lens: Array = []
	var offs: Array = []
	for r in rows:
		lens.append([1024.0, 512.0, 512.0, 341.3333][rng.randi() % 4])
		offs.append(rng.randf() * 1024.0)
	var tints: Array = []
	var frs: Array = []
	var knots: Array = []
	for k in 64:
		var c := Color("#b48a5f").lerp(Color("#c99f70") if rng.randf() < 0.5 else Color("#a07448"), rng.randf_range(0.0, 0.8))
		c = c.lerp(Color("#a89580"), rng.randf_range(0.0, 0.18))
		tints.append(c)
		frs.append(rng.randf_range(11.0, 18.0))
		knots.append(Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.25, 0.75)) if rng.randf() < 0.22 else Vector2(-1, -1))
	var low := _noise(px, 260.0, 31, 2)
	var wob := _noise(px, 80.0, 37, 3)
	var streak := PackedFloat32Array()
	streak.resize(4096)
	for i in 4096:
		streak[i] = rng.randf_range(-1.0, 1.0)
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var hgt := PackedFloat32Array()
	hgt.resize(px * px)
	var rough := Image.create(px, px, false, Image.FORMAT_L8)
	var gap := Color("#4a3526")
	for y in px:
		var r := y / bw
		var ty := float(y % bw)
		var t := ty / bw
		var L: float = lens[r]
		for x in px:
			var u := fposmod(x - float(offs[r]), 1024.0)
			var k := int(u / L)
			var lu := u - k * L
			var sd := (r * 13 + k * 7 + 1) % 64
			var g := _grain(t, lu / L, sd, frs[sd], (wob[y * px + x] - 0.5) * 2.0)
			var s := (streak[(y * 3 + sd * 37) % 4096] + streak[(y * 3 + 1 + sd * 37) % 4096]) * 0.5
			var c: Color = tints[sd]
			var kn: Vector2 = knots[sd]
			var knot := 0.0
			if kn.x >= 0.0:
				var d := Vector2((lu / L - kn.x) * L / 1.7, (t - kn.y) * bw).length()
				knot = clampf(1.0 - d / 6.0, 0.0, 1.0)
				g = maxf(g, pow(0.5 + 0.5 * sin(d * 0.9), 4.0) * clampf(1.0 - d / 18.0, 0.0, 1.0))
			var i := y * px + x
			var shade := 1.0 - 0.11 * g - 0.05 * s + (low[i] - 0.5) * 0.06
			c = Color(c.r * shade, c.g * shade, c.b * shade * 0.98).lerp(Color("#5b3b22"), knot * 0.85)
			var h := 0.62 - 0.05 * g - 0.015 * s
			var rv := 0.4 + 0.1 * g + (0.5 - low[i]) * 0.12
			# rounded board edges, gaps and end joints
			var e := minf(minf(ty, bw - 1 - ty), minf(lu, L - lu))
			if e < 0.9:
				c = c.lerp(gap, 0.6)
				h = 0.0
				rv = 0.9
			elif e < 3.5:
				var f := (e - 0.9) / 2.6
				c = c.darkened(0.06 * (1.0 - f))
				h = lerpf(0.25, h, f)
			img.set_pixel(x, y, c)
			hgt[i] = h
			rough.set_pixel(x, y, Color(rv, rv, rv))
	_save(img, "floor_wood")
	var n := _normal(hgt, px, 3.0)
	n.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(n, "floor_wood_n")
	rough.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(rough, "floor_wood_r")


## 내 방 floor: oak herringbone, boards 0.5 × 0.1 m laid at 45°. The pattern repeats every
## 0.5·√2 m along both axes; the picture holds two of those (1.414 m), 1024 px.
func _herring() -> void:
	var px := 1024
	const L := 0.5
	const W := 0.1
	const K := 2
	var tile := K * L * sqrt(2.0)
	var ppm := px / tile
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var tints: Array = []
	var frs: Array = []
	for k in 64:
		var c := Color("#a9784c").lerp(Color("#c69a6a") if rng.randf() < 0.55 else Color("#8f6340"), rng.randf_range(0.0, 0.75))
		tints.append(c.lerp(Color("#9c8a76"), rng.randf_range(0.0, 0.12)))
		frs.append(rng.randf_range(10.0, 16.0))
	var order: Array = []
	for k in 64:
		order.append(k)
	for k in range(63, 0, -1):
		var j := rng.randi() % (k + 1)
		var tmp: int = order[k]
		order[k] = order[j]
		order[j] = tmp
	var low := _noise(px, 300.0, 53, 2)
	var wob := _noise(px, 70.0, 59, 3)
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var hgt := PackedFloat32Array()
	hgt.resize(px * px)
	var rough := Image.create(px, px, false, Image.FORMAT_L8)
	var gap := Color("#3f2c1f")
	var miss := 0
	for y in px:
		for x in px:
			var u := (x + 0.5) / ppm
			var v := (y + 0.5) / ppm
			var a := (u + v) / sqrt(2.0)
			var b := (v - u) / sqrt(2.0)
			var s0 := floori((a - b) / (2.0 * L))
			var found := false
			var along := 0.0
			var across := 0.0
			var id := 0
			for ds in [0, 1, -1, 2]:
				var st: int = s0 + ds
				var a2 := a - st * L
				var b2 := b + st * L
				var n := floori(b2 / W)
				if a2 >= n * W and a2 < n * W + L:
					along = a2 - n * W
					across = b2 - n * W
					id = posmod(st, K) * 5 * K + posmod(n, 5 * K)
					found = true
					break
				n = floori(a2 / W)
				if b2 >= n * W + W and b2 < n * W + W + L:
					along = b2 - n * W - W
					across = a2 - n * W
					id = 5 * K * K + posmod(st, K) * 5 * K + posmod(n, 5 * K)
					found = true
					break
			if not found:
				miss += 1
			var sd: int = order[id % 64]
			var i := y * px + x
			var g := _grain(across / W, along / L, sd + 100, frs[sd], (wob[i] - 0.5) * 2.0)
			var c: Color = tints[sd]
			var shade := 1.0 - 0.12 * g + (low[i] - 0.5) * 0.05
			c = Color(c.r * shade, c.g * shade, c.b * shade * 0.97)
			var h := 0.62 - 0.05 * g
			var rv := 0.3 + 0.08 * g + (0.5 - low[i]) * 0.08
			# small bevel on every board, a thin dark joint
			var e := minf(minf(across, W - across), minf(along, L - along)) * ppm
			if e < 0.8:
				c = c.lerp(gap, 0.65)
				h = 0.0
				rv = 0.85
			elif e < 3.0:
				var f := (e - 0.8) / 2.2
				c = c.darkened(0.07 * (1.0 - f))
				h = lerpf(0.25, h, f)
			img.set_pixel(x, y, c)
			hgt[i] = h
			rough.set_pixel(x, y, Color(rv, rv, rv))
	print("herring gaps: ", miss)
	_save(img, "floor_herring")
	var nm := _normal(hgt, px, 3.0)
	nm.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(nm, "floor_herring_n")
	rough.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(rough, "floor_herring_r")


## 1.25.0 1층 floor: polished terrazzo, one 1.2 m panel per tile with a brass divider strip on its edges.
## Cream matrix, marble chips of six colours (white, warm grey, green, terracotta, charcoal, pale gold).
func _terrazzo() -> void:
	var px := 1024
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var low := _noise(px, 260.0, 73, 2)
	var fine := _noise(px, 9.0, 79, 2)
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rough := PackedFloat32Array()
	rough.resize(px * px)
	var hgt := PackedFloat32Array()
	hgt.resize(px * px)
	for y in px:
		for x in px:
			var i := y * px + x
			var k := (low[i] - 0.5) * 0.06 + (fine[i] - 0.5) * 0.03
			img.set_pixel(x, y, Color(0.925 + k, 0.895 + k, 0.835 + k * 0.9))
			rough[i] = 0.2 + (0.5 - low[i]) * 0.08
			hgt[i] = 0.5 + (fine[i] - 0.5) * 0.04
	var cols := [[Color("#f6f2ea"), 40], [Color("#c4bcaf"), 20], [Color("#4c6a5d"), 9], [Color("#bf8466"), 9], [Color("#3b3a37"), 4], [Color("#d9c294"), 12]]
	var bag: Array = []
	for c: Array in cols:
		for n in int(c[1]):
			bag.append(c[0])
	for pass_i in 3:
		var count: int = [480, 3600, 12000][pass_i]
		var r0: float = [7.0, 2.6, 0.9][pass_i]
		var r1: float = [12.0, 6.5, 2.0][pass_i]
		for n in count:
			var cx := rng.randf() * px
			var cy := rng.randf() * px
			var r := rng.randf_range(r0, r1)
			var asp := rng.randf_range(0.6, 1.0)
			var rot := rng.randf() * TAU
			var p1 := rng.randf() * TAU
			var p2 := rng.randf() * TAU
			var base: Color = bag[rng.randi() % bag.size()]
			var c := base.lerp(Color.WHITE if rng.randf() < 0.5 else Color.BLACK, rng.randf_range(0.0, 0.12))
			var vein := rng.randf() < 0.3
			var ri := int(ceil(r)) + 1
			for dy in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					var lx := dx * cos(rot) + dy * sin(rot)
					var ly := (-dx * sin(rot) + dy * cos(rot)) / asp
					var d := sqrt(lx * lx + ly * ly)
					var t := atan2(ly, lx)
					var edge := r * (1.0 + 0.22 * sin(3.0 * t + p1) + 0.12 * sin(5.0 * t + p2))
					if d > edge:
						continue
					var xx := posmod(int(cx) + dx, px)
					var yy := posmod(int(cy) + dy, px)
					var j := yy * px + xx
					var cc := c
					if vein and absf(sin(lx * 0.9 + ly * 0.4 + p1)) < 0.12:
						cc = cc.darkened(0.18)
					if d > edge - 0.8:
						cc = cc.darkened(0.08)
					img.set_pixel(xx, yy, cc)
					rough[j] = 0.16 + rng.randf() * 0.04
					hgt[j] = 0.5
	# brass divider strip on the panel edges (3 px of 1.2 m, about 3.5 mm), a hair of dark joint either side
	for y in px:
		for x in px:
			var e := mini(mini(x, px - 1 - x), mini(y, px - 1 - y))
			if e <= 1:
				var g := 0.5 + 0.5 * sin((x + y) * 0.21)
				img.set_pixel(x, y, Color("#b48f4c").lerp(Color("#d9b86e"), g * 0.6))
				rough[y * px + x] = 0.14
				hgt[y * px + x] = 0.52
			elif e == 2:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.25))
				hgt[y * px + x] = 0.47
	_save(img, "floor_terrazzo")
	var nm := _normal(hgt, px, 2.0)
	nm.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(nm, "floor_terrazzo_n")
	var rimg := Image.create(px, px, false, Image.FORMAT_L8)
	for i in px * px:
		rimg.set_pixel(i % px, i / px, Color(rough[i], rough[i], rough[i]))
	rimg.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	_save(rimg, "floor_terrazzo_r")


## Light oak furniture board (edge-glued 0.1 m strips, no gaps), 512 px for 0.8 m.
func _wood() -> void:
	var px := 512
	var bw := 64
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var tints: Array = []
	var frs: Array = []
	for k in 8:
		tints.append(Color("#dccaa9").lerp(Color("#cfb894") if rng.randf() < 0.5 else Color("#e6d8bf"), rng.randf_range(0.0, 0.7)))
		frs.append(rng.randf_range(9.0, 14.0))
	var low := _noise(px, 150.0, 47, 2)
	var wob := _noise(px, 50.0, 49, 3)
	var streak := PackedFloat32Array()
	streak.resize(2048)
	for i in 2048:
		streak[i] = rng.randf_range(-1.0, 1.0)
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var hgt := PackedFloat32Array()
	hgt.resize(px * px)
	for y in px:
		var r := y / bw
		var t := float(y % bw) / bw
		for x in px:
			var g := _grain(t, float(x) / px, r + 100, frs[r], (wob[y * px + x] - 0.5) * 0.9)
			var s := streak[(y * 5 + r * 53) % 2048]
			var i := y * px + x
			var shade := 1.0 - 0.16 * g - 0.04 * s + (low[i] - 0.5) * 0.05
			var c: Color = tints[r]
			img.set_pixel(x, y, Color(c.r * shade, c.g * shade, c.b * shade))
			hgt[i] = 0.5 - 0.06 * g - 0.02 * s
	_save(img, "wood")
	_save(_normal(hgt, px, 2.0), "wood_n")


## Wear for roughness maps: mostly near 1 with soft smudges, rubbed spots and specks (0.62..1).
func _grime() -> void:
	var px := 256
	var a := _noise(px, 60.0, 61, 3)
	var b := _noise(px, 9.0, 67, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var img := Image.create(px, px, false, Image.FORMAT_L8)
	for y in px:
		for x in px:
			var i := y * px + x
			var v := 0.9 + (a[i] - 0.5) * 0.3 + (b[i] - 0.5) * 0.08 + rng.randf_range(-0.02, 0.02)
			img.set_pixel(x, y, Color(clampf(v, 0.62, 1.0), 0, 0))
	_save(img, "grime")
