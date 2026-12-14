class_name Goods
extends RefCounted
## Products for 골목 슈퍼: snack bags puffed between crimped seals, printed boxes, cup noodles,
## bottles and cans turned on a lathe, gable-top milk cartons, 삼각김밥 and sandwiches, lunch boxes,
## ice creams. Each one stands on its base at y 0, centred on x and z, its front toward +z.

static var _mesh: Dictionary = {}

## [main colour, print colour] of the made-up brands.
const BRANDS := [
	["#d8453f", "#f6d24a"], ["#f2c04a", "#c8323d"], ["#3f8fd0", "#f4f1ea"], ["#5fb36b", "#fff6dc"],
	["#f28a3a", "#3a2a1a"], ["#8a5ab8", "#f6d24a"], ["#2f3a5a", "#f28a3a"], ["#e85a8a", "#fff6dc"],
	["#c8262b", "#f4f1ea"], ["#f4f1ea", "#2f6fd0"], ["#2f7d3a", "#f6d24a"], ["#5a3320", "#f2c04a"],
]

## Drinks: [what you see through the bottle, label, cap].
const DRINKS := [
	["#e4f1f8", "#3f8fd0", "#2f6fd0"], ["#3a1f17", "#c8262b", "#c8262b"], ["#e2f2dc", "#2f9a52", "#2f9a52"],
	["#f2a33a", "#f6d24a", "#e87a1c"], ["#c98a3a", "#2f7d3a", "#f4f1ea"], ["#cfe8f6", "#2f6fd0", "#f4f1ea"],
	["#f3d2dc", "#e85a8a", "#f4f1ea"], ["#d9b27a", "#5a3320", "#5a3320"],
]

## Size (width, height, depth) of each kind.
const SIZE := {
	"bag": Vector3(0.17, 0.24, 0.075), "bag_s": Vector3(0.12, 0.17, 0.05), "bag_w": Vector3(0.3, 0.2, 0.09),
	"box": Vector3(0.15, 0.1, 0.06), "box_t": Vector3(0.12, 0.2, 0.05), "tube": Vector3(0.075, 0.23, 0.075),
	"cup": Vector3(0.1, 0.106, 0.1), "bowl": Vector3(0.142, 0.077, 0.142), "rice": Vector3(0.136, 0.124, 0.116),
	"tuna": Vector3(0.085, 0.078, 0.085), "choco": Vector3(0.09, 0.15, 0.014), "gum": Vector3(0.054, 0.092, 0.054),
	"tissue": Vector3(0.23, 0.09, 0.115), "paste": Vector3(0.2, 0.046, 0.046), "shampoo": Vector3(0.08, 0.235, 0.056),
	"pet": Vector3(0.066, 0.214, 0.066), "pet_l": Vector3(0.09, 0.305, 0.09), "can": Vector3(0.066, 0.123, 0.066),
	"can_s": Vector3(0.053, 0.111, 0.053), "milk": Vector3(0.07, 0.235, 0.07), "milk_s": Vector3(0.055, 0.126, 0.055),
	"yakult5": Vector3(0.2, 0.079, 0.04), "cupdrink": Vector3(0.08, 0.145, 0.08),
	"kimbap": Vector3(0.094, 0.08, 0.038), "sandwich": Vector3(0.13, 0.077, 0.056), "dosirak": Vector3(0.19, 0.066, 0.14),
	"ice_bar": Vector3(0.07, 0.17, 0.026), "ice_cone": Vector3(0.068, 0.165, 0.068), "ice_cup": Vector3(0.092, 0.056, 0.092),
}

## Kinds that can stand one on another.
const STACKS := ["box", "cup", "bowl", "tuna", "can", "tissue", "paste"]
const DRINK_KINDS := ["pet", "pet_l", "can", "can_s"]


## One product into p, its base centre at `at`, turned yaw degrees; b picks the brand (or the drink).
## back: a row behind the front one, no print (nobody sees it). on_top: nothing stands on it (a tissue box
## shows its pulled-up sheet only then).
static func make(p: Node3D, kind: String, at: Vector3, b: int, yaw := 0.0, back := false, on_top := true) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	n.set_meta("goods", true)
	n.set_meta("kind", kind)
	p.add_child(n)
	var br: Array = BRANDS[b % BRANDS.size()]
	var c1 := Color(str(br[0]))
	var c2 := Color(str(br[1]))
	var m1 := Mk.mat(c1, 0.45)
	var m2 := Mk.mat(c2, 0.5)
	var wh := Mk.mat(Color("#f6f4ee"), 0.55)
	var dark := Mk.mat(Color("#1d1f23"), 0.5)
	var s: Vector3 = SIZE[kind]
	if back and PROXY.has(kind):
		_proxy(n, kind, s, c1, b)
		return
	match kind:
		"bag", "bag_s", "bag_w", "ice_bar":
			Mk.part(n, bag_mesh(s.x, s.y, s.z), Vector3(0, s.y / 2.0, 0), Mk.mat(c1, 0.3, 0.25))
			var crimp := Mk.mat(c1.darkened(0.18), 0.5, 0.2)
			for sg in [0.0, 1.0]:
				Mk.box(n, Vector3(s.x * 0.995, s.y * 0.065, 0.003), Vector3(0, s.y * (0.034 + sg * 0.932), 0), crimp)
			if not back:
				Mk.part(n, bag_patch(s.x, s.y, s.z), Vector3(0, s.y / 2.0, 0), m2)
				var lz := bag_pt(s.x, s.y, s.z, 0.0, 0.42, 1.0).z
				Mk.sph(n, s.x * 0.2, Vector3(0, s.y * 0.71, lz), wh, Vector3(1.0, 0.5, 0.1), 8)
				if kind == "bag":
					# a few chips in the picture
					for k in 3:
						var cz := bag_pt(s.x, s.y, s.z, -0.2 + k * 0.2, -0.16, 1.0).z
						Mk.sph(n, 0.018, Vector3(-0.034 + k * 0.034, s.y * 0.42 - (k % 2) * 0.012, cz + 0.002), Mk.mat(Color("#f2cf6a"), 0.6), Vector3(1.0, 0.75, 0.12), 8)
		"gum":
			# 1.14.3: a gum bottle like the ones by every till: printed body, a flip cap in the print colour
			Mk.part(n, lathe(GUM, 16), Vector3.ZERO, Mk.mat(c1, 0.3, 0.1))
			Mk.cyl(n, 0.0272, 0.02, Vector3(0, 0.082, 0), m2, Vector3.ZERO, -1.0, 16)
			Mk.cyl(n, 0.0276, 0.003, Vector3(0, 0.0745, 0), Mk.mat(c2.darkened(0.25), 0.5), Vector3.ZERO, -1.0, 16)
			if not back:
				Mk.part(n, lathe([Vector2(0.0264, 0.022), Vector2(0.0264, 0.05)], 16), Vector3.ZERO, wh)
				Mk.box(n, Vector3(0.03, 0.008, 0.002), Vector3(0, 0.036, 0.0268), m1)
		"box", "box_t", "tissue", "paste":
			Mk.box(n, s, Vector3(0, s.y / 2.0, 0), m1)
			if not back:
				var fz := s.z / 2.0 + 0.0011
				# 1.14.3: a printed window, a brand plate (white, rounded) with a coloured mark, small print lines
				Mk.box(n, Vector3(s.x * 0.88, s.y * 0.4, 0.002), Vector3(0, s.y * 0.42, fz), m2)
				Mk.soft(n, Vector3(s.x * 0.46, s.y * 0.15, 0.0022), Vector3(-s.x * 0.18, s.y * 0.8, fz), wh, 0.003)
				Mk.box(n, Vector3(s.x * 0.3, s.y * 0.05, 0.0025), Vector3(-s.x * 0.18, s.y * 0.8, fz + 0.0003), m1)
				Mk.box(n, Vector3(s.x * 0.22, s.y * 0.1, 0.0022), Vector3(s.x * 0.3, s.y * 0.13, fz), Mk.mat(Color("#d9232e") if b % 2 == 0 else Color("#f6d24a"), 0.6))
				match kind:
					"box":
						var ck := Mk.mat(Color("#b9773e"), 0.7)
						var ck2 := Mk.mat(Color("#5a3320"), 0.6)
						for k in 3:
							var cx := s.x * (-0.25 + k * 0.25)
							Mk.cyl(n, s.y * 0.15, 0.002, Vector3(cx, s.y * 0.42, fz + 0.0015), ck, Vector3(90, 0, 0), -1.0, 14)
							Mk.cyl(n, s.y * 0.06, 0.002, Vector3(cx + 0.006, s.y * 0.44, fz + 0.0025), ck2, Vector3(90, 0, 0), -1.0, 10)
					"box_t":
						Mk.cyl(n, s.x * 0.3, 0.002, Vector3(0, s.y * 0.4, fz + 0.0015), Mk.mat(Color("#f4f4f0"), 0.5), Vector3(90, 0, 0), -1.0, 18)
						for k in 5:
							Mk.sph(n, s.x * 0.05, Vector3(s.x * (-0.12 + (k % 3) * 0.12), s.y * (0.42 + (k / 3) * 0.04), fz + 0.003), Mk.mat(Color("#e8b04a"), 0.7), Vector3(1, 0.8, 0.2), 6)
					"tissue":
						Mk.box(n, Vector3(0.11, 0.002, 0.026), Vector3(0, s.y + 0.0011, 0), dark)
						if on_top:
							Mk.soft(n, Vector3(0.07, 0.045, 0.01), Vector3(0, s.y + 0.02, 0), wh, 0.004, Vector3(0, 0, 6))
		"choco":
			# 1.14.3: a chocolate bar in its wrapper: foil showing at both ends, the brand band, a picture of
			# the squares, a white name plate
			Mk.box(n, Vector3(s.x, s.y - 0.016, s.z), Vector3(0, s.y / 2.0, 0), m1)
			var foil := Mk.mat(Color("#c9ccd0"), 0.25, 0.85)
			for fy in [0.004, s.y - 0.004]:
				Mk.box(n, Vector3(s.x * 0.97, 0.008, s.z * 0.8), Vector3(0, fy, 0), foil)
			if not back:
				var fz := s.z / 2.0 + 0.0011
				Mk.box(n, Vector3(s.x, s.y * 0.2, 0.002), Vector3(0, s.y * 0.7, fz), m2)
				Mk.soft(n, Vector3(s.x * 0.6, s.y * 0.1, 0.0022), Vector3(0, s.y * 0.7, fz + 0.0004), wh, 0.003)
				var sq := Mk.mat(Color("#4a2a1a"), 0.5)
				for k in 6:
					Mk.box(n, Vector3(s.x * 0.17, s.y * 0.1, 0.002), Vector3(s.x * (-0.19 + (k % 3) * 0.19), s.y * (0.4 - (k / 3) * 0.12), fz), sq)
		"tube":
			Mk.cyl(n, 0.036, 0.214, Vector3(0, 0.107, 0), Mk.mat(c1, 0.35, 0.3), Vector3.ZERO, -1.0, 16)
			Mk.cyl(n, 0.0375, 0.016, Vector3(0, 0.222, 0), m2, Vector3.ZERO, -1.0, 16)
			if not back:
				Mk.part(n, lathe([Vector2(0.0366, 0.07), Vector2(0.0366, 0.13)], 16), Vector3.ZERO, m2)
				Mk.soft(n, Vector3(0.04, 0.018, 0.004), Vector3(0, 0.165, 0.0352), wh, 0.003)
				for k in 3:
					Mk.sph(n, 0.009, Vector3(-0.012 + k * 0.012, 0.1, 0.0372), Mk.mat(Color("#f2cf6a"), 0.6), Vector3(1.3, 0.8, 0.3), 6)
		"cup", "bowl", "ice_cup":
			var prof: Array = CUP if kind == "cup" else (BOWL if kind == "bowl" else ICE_CUP)
			Mk.part(n, lathe(prof, 16), Vector3.ZERO, wh if kind == "cup" else m1)
			var top: Vector2 = prof[prof.size() - 1]
			var rim: Vector2 = prof[prof.size() - 3]
			Mk.cyl(n, rim.x - 0.002, 0.002, Vector3(0, top.y + 0.001, 0), Mk.mat(Color("#dfe2e4"), 0.35, 0.6) if kind != "ice_cup" else m2, Vector3.ZERO, -1.0, 18)
			if not back:
				var y0 := top.y * 0.3
				var y1 := top.y * 0.72
				Mk.part(n, lathe([Vector2(_r_at(prof, y0) + 0.0009, y0), Vector2(_r_at(prof, y1) + 0.0009, y1)], 18), Vector3.ZERO, m1 if kind == "cup" else m2)
				Mk.cyl(n, rim.x * 0.45, 0.002, Vector3(0, top.y + 0.0025, 0), m1, Vector3.ZERO, -1.0, 14)
		"rice":
			for k in 3:
				var y := k * 0.041
				Mk.box(n, Vector3(0.128, 0.034, 0.108), Vector3(0, y + 0.017, 0), wh)
				Mk.box(n, Vector3(0.136, 0.004, 0.116), Vector3(0, y + 0.036, 0), wh)
				if not back:
					Mk.box(n, Vector3(0.09, 0.018, 0.002), Vector3(0, y + 0.018, 0.0551), m1)
		"tuna":
			for k in 2:
				var y := k * 0.039
				Mk.cyl(n, 0.042, 0.037, Vector3(0, y + 0.0185, 0), Mk.chrome(), Vector3.ZERO, -1.0, 18)
				Mk.part(n, lathe([Vector2(0.0428, y + 0.006), Vector2(0.0428, y + 0.031)], 18), Vector3.ZERO, m1)
		"pet", "pet_l":
			var dr: Array = DRINKS[b % DRINKS.size()]
			var sc := Vector3.ONE if kind == "pet" else Vector3(1.36, 1.44, 1.36)
			Mk.part(n, lathe(PET, 12), Vector3.ZERO, Mk.mat(Color(str(dr[0])), 0.12), Vector3.ZERO, sc)
			Mk.cyl(n, 0.0145 * sc.x, 0.016, Vector3(0, 0.198 * sc.y + 0.008, 0), Mk.mat(Color(str(dr[2])), 0.4), Vector3.ZERO, -1.0, 10)
			if not back:
				Mk.part(n, lathe([Vector2(0.0338, 0.062), Vector2(0.0338, 0.118)], 12), Vector3.ZERO, Mk.mat(Color(str(dr[1])), 0.5), Vector3.ZERO, sc)
				Mk.soft(n, Vector3(0.028 * sc.x, 0.014 * sc.y, 0.003), Vector3(0, 0.09 * sc.y, 0.0338 * sc.x), wh, 0.002)
		"can", "can_s":
			var dr: Array = DRINKS[b % DRINKS.size()]
			var sc := Vector3.ONE if kind == "can" else Vector3(0.8, 0.9, 0.8)
			var body := Mk.mat(Color(str(dr[1])), 0.3, 0.45)
			Mk.part(n, lathe(CAN, 12), Vector3.ZERO, body, Vector3.ZERO, sc)
			Mk.part(n, lathe(CAN_TOP, 12), Vector3.ZERO, Mk.mat(Color("#c9ccd0"), 0.25, 0.85), Vector3.ZERO, sc)
			if not back:
				Mk.part(n, lathe([Vector2(0.0334, 0.045), Vector2(0.0334, 0.075)], 12), Vector3.ZERO, Mk.mat(Color(str(dr[0])) if dr[0] != "#e4f1f8" else Color("#f4f1ea"), 0.4, 0.2), Vector3.ZERO, sc)
		"milk", "milk_s":
			var small := kind == "milk_s"
			var w := s.x
			var hb := 0.19 if not small else 0.095
			var hr := 0.032 if not small else 0.022
			Mk.part(n, extrude(PackedVector2Array([Vector2(-w / 2.0, 0), Vector2(w / 2.0, 0), Vector2(w / 2.0, hb), Vector2(0, hb + hr), Vector2(-w / 2.0, hb)]), w), Vector3.ZERO, wh, Vector3(0, 90, 0))
			Mk.box(n, Vector3(w, 0.012, 0.004), Vector3(0, hb + hr + 0.005, 0), wh)
			if not back:
				Mk.box(n, Vector3(w * 0.9, hb * 0.5, 0.002), Vector3(0, hb * 0.38, w / 2.0 + 0.0011), m1 if b % 3 != 0 else Mk.mat(Color("#2f6fd0"), 0.5))
				Mk.soft(n, Vector3(w * 0.6, hb * 0.14, 0.0022), Vector3(0, hb * 0.78, w / 2.0 + 0.0011), m2, 0.003)
		"yakult5":
			for k in 5:
				var bx := -0.08 + k * 0.04
				Mk.part(n, lathe(YAKULT, 10), Vector3(bx, 0, 0), Mk.mat(Color("#f3e4d2"), 0.3))
				Mk.cyl(n, 0.0155, 0.002, Vector3(bx, 0.0755, 0), Mk.mat(c1, 0.3, 0.6), Vector3.ZERO, -1.0, 10)
			if not back:
				Mk.box(n, Vector3(0.2, 0.016, 0.042), Vector3(0, 0.03, 0), Mk.glass(Color(0.95, 0.97, 1.0, 0.3)))
		"cupdrink":
			Mk.part(n, lathe(CUPDRINK, 16), Vector3.ZERO, Mk.mat(Color("#cfa57a"), 0.3))
			Mk.cyl(n, 0.041, 0.006, Vector3(0, 0.111, 0), m2, Vector3.ZERO, -1.0, 16)
			Mk.cyl(n, 0.0035, 0.03, Vector3(0.012, 0.128, 0.0), wh, Vector3(0, 0, 8), -1.0, 6)
			if not back:
				Mk.part(n, lathe([Vector2(_r_at(CUPDRINK, 0.035) + 0.0009, 0.035), Vector2(_r_at(CUPDRINK, 0.08) + 0.0009, 0.08)], 16), Vector3.ZERO, m1)
		"shampoo":
			Mk.part(n, lathe(SHAMPOO, 16), Vector3.ZERO, Mk.mat(c1.lerp(Color.WHITE, 0.35), 0.3), Vector3.ZERO, Vector3(1, 1, 0.66))
			Mk.cyl(n, 0.011, 0.03, Vector3(0, 0.2, 0), wh, Vector3.ZERO, -1.0, 10)
			Mk.box(n, Vector3(0.024, 0.014, 0.02), Vector3(0, 0.222, 0), wh)
			Mk.cyl(n, 0.004, 0.03, Vector3(0, 0.226, 0.022), wh, Vector3(90, 0, 0), -1.0, 6)
			if not back:
				Mk.box(n, Vector3(0.05, 0.07, 0.002), Vector3(0, 0.09, 0.0266), wh)
				Mk.box(n, Vector3(0.05, 0.014, 0.0015), Vector3(0, 0.11, 0.0278), m1)
		"kimbap":
			_kimbap(n, c1, back)
		"sandwich":
			_sandwich(n, c1, back)
		"dosirak":
			_dosirak(n, c1, back)
		"ice_cone":
			Mk.part(n, lathe(ICE_CONE, 16), Vector3.ZERO, m1)
			if not back:
				Mk.part(n, lathe([Vector2(_r_at(ICE_CONE, 0.06) + 0.0009, 0.06), Vector2(_r_at(ICE_CONE, 0.1) + 0.0009, 0.1)], 16), Vector3.ZERO, m2)


## What a hidden back-row product is drawn as: a plain block or a low round shape in its colour.
const PROXY := {"bag": "box", "bag_s": "box", "bag_w": "box", "ice_bar": "box", "milk": "white", "milk_s": "white",
	"yakult5": "white", "rice": "white", "shampoo": "box", "pet": "drink", "pet_l": "drink", "can": "can", "can_s": "can",
	"cup": "round", "bowl": "round", "ice_cup": "round", "tube": "round", "cupdrink": "round", "tuna": "round"}


static func _proxy(n: Node3D, kind: String, s: Vector3, c1: Color, b: int) -> void:
	var dr: Array = DRINKS[b % DRINKS.size()]
	match str(PROXY[kind]):
		"box":
			Mk.box(n, Vector3(s.x * 0.94, s.y * 0.92, s.z * 0.75), Vector3(0, s.y * 0.46, 0), Mk.mat(c1, 0.3, 0.25))
		"white":
			Mk.box(n, s * 0.95, Vector3(0, s.y * 0.475, 0), Mk.mat(Color("#f6f4ee"), 0.55))
		_:
			var c := c1
			match str(PROXY[kind]):
				"drink":
					c = Color(str(dr[0]))
				"can":
					c = Color(str(dr[1]))
				_:
					if kind == "cup":
						c = Color("#f6f4ee")
			Mk.cyl(n, s.x * 0.47, s.y * 0.95, Vector3(0, s.y * 0.475, 0), Mk.mat(c, 0.35), Vector3.ZERO, -1.0, 8)


## The same product lying on its back (front up), its middle at `at`: ice creams in the freezer.
static func lay(p: Node3D, kind: String, at: Vector3, b: int, yaw := 0.0) -> void:
	var w := Node3D.new()
	w.position = at
	w.rotation_degrees = Vector3(-90, yaw, 0)
	p.add_child(w)
	var s: Vector3 = SIZE[kind]
	make(w, kind, Vector3(0, -s.y / 2.0, 0), b)


## A shelf from x0 to x1 (local x) at height y, fronts lined up at zf (the shelf runs toward -z behind
## it): facings of two to four of a product, another row behind where there is room, stacks where
## they fit, a price tag on the rail under each product at zf + tag (0: no tags).
static func shelf(p: Node3D, rng: RandomNumberGenerator, kinds: Array, x0: float, x1: float, y: float, zf: float, hmax: float, dmax: float, tag := 0.0) -> void:
	var fits: Array = []
	for k in kinds:
		var sz: Vector3 = SIZE[k]
		if sz.y <= hmax and sz.z <= dmax:
			fits.append(k)
	if fits.is_empty():
		return
	var x := x0
	var last := ""
	while true:
		var k: String = fits[rng.randi() % fits.size()]
		if k == last and fits.size() > 1:
			k = fits[(fits.find(k) + 1) % fits.size()]
		last = k
		var s: Vector3 = SIZE[k]
		var face := rng.randi_range(2, 4)
		var b := rng.randi() % (DRINKS.size() if k in DRINK_KINDS else BRANDS.size())
		var stack := clampi(int((hmax - 0.01) / s.y), 1, 2) if k in STACKS else 1
		var rows := clampi(int(dmax / (s.z + 0.012)), 1, 2)
		var placed := 0
		for f in face:
			if x + s.x > x1:
				break
			var cx := x + s.x / 2.0
			for r in rows:
				for t in stack:
					make(p, k, Vector3(cx, y + t * (s.y + 0.001), zf - s.z / 2.0 - r * (s.z + 0.012)), b, 0.0, r > 0, t == stack - 1)
			x += s.x + 0.006
			placed += 1
		if placed == 0:
			return
		if tag > 0.0:
			var tx := x - (s.x + 0.006) * placed / 2.0 - 0.003
			Mk.box(p, Vector3(0.042, 0.024, 0.002), Vector3(tx, y - 0.012, zf + tag), Mk.mat(Color("#fbfaf6"), 0.8))
			Mk.box(p, Vector3(0.018, 0.009, 0.0015), Vector3(tx + 0.008, y - 0.015, zf + tag + 0.0016), Mk.mat(Color("#c8323d"), 0.6))
		x += 0.012


# --- shapes -------------------------------------------------------------------------------

## Lathe profiles (radius, height), from the middle of the base round to the middle of the top. A point
## given twice is a sharp edge.
const CUP := [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.047, 0.097), Vector2(0.047, 0.097),
	Vector2(0.05, 0.098), Vector2(0.05, 0.104), Vector2(0.05, 0.104), Vector2(0, 0.104)]
const BOWL := [Vector2(0, 0), Vector2(0.052, 0), Vector2(0.052, 0), Vector2(0.056, 0.006), Vector2(0.068, 0.068), Vector2(0.068, 0.068),
	Vector2(0.071, 0.069), Vector2(0.071, 0.075), Vector2(0.071, 0.075), Vector2(0, 0.075)]
const ICE_CUP := [Vector2(0, 0), Vector2(0.038, 0), Vector2(0.038, 0), Vector2(0.044, 0.048), Vector2(0.044, 0.048),
	Vector2(0.046, 0.049), Vector2(0.046, 0.054), Vector2(0.046, 0.054), Vector2(0, 0.054)]
const PET := [Vector2(0, 0.003), Vector2(0.024, 0), Vector2(0.031, 0.005), Vector2(0.033, 0.014), Vector2(0.033, 0.03),
	Vector2(0.031, 0.036), Vector2(0.033, 0.042), Vector2(0.033, 0.128), Vector2(0.031, 0.146), Vector2(0.024, 0.168),
	Vector2(0.016, 0.184), Vector2(0.0135, 0.19), Vector2(0.0135, 0.198), Vector2(0, 0.198)]
const GUM := [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.0264, 0.004), Vector2(0.0264, 0.072), Vector2(0.025, 0.074)]
const CAN := [Vector2(0, 0.005), Vector2(0.022, 0), Vector2(0.028, 0.002), Vector2(0.033, 0.012), Vector2(0.033, 0.108)]
const CAN_TOP := [Vector2(0.033, 0.108), Vector2(0.029, 0.118), Vector2(0.0272, 0.1228), Vector2(0.0255, 0.1228),
	Vector2(0.0255, 0.1195), Vector2(0, 0.1195)]
const YAKULT := [Vector2(0, 0), Vector2(0.016, 0), Vector2(0.019, 0.004), Vector2(0.0195, 0.02), Vector2(0.016, 0.034),
	Vector2(0.0145, 0.042), Vector2(0.0185, 0.06), Vector2(0.0185, 0.068), Vector2(0.0158, 0.0745), Vector2(0, 0.0745)]
const CUPDRINK := [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0), Vector2(0.032, 0.004), Vector2(0.039, 0.108),
	Vector2(0.039, 0.108), Vector2(0, 0.108)]
const SHAMPOO := [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.04, 0.008), Vector2(0.04, 0.15), Vector2(0.034, 0.176),
	Vector2(0.016, 0.186), Vector2(0, 0.188)]
const ICE_CONE := [Vector2(0, 0), Vector2(0.006, 0.006), Vector2(0.03, 0.115), Vector2(0.034, 0.12), Vector2(0.034, 0.145),
	Vector2(0.026, 0.16), Vector2(0, 0.165)]


## Radius of a lathe profile at height y (on its outer wall).
static func _r_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[i + 1]
		if c.y > a.y and y >= a.y and y <= c.y:
			return lerpf(a.x, c.x, (y - a.y) / (c.y - a.y))
	return 0.0


## A surface of revolution round +y; smooth round the axis and along the profile, sharp at doubled points.
static func lathe(prof: Array, seg: int) -> ArrayMesh:
	var key := "L%d%s" % [seg, str(prof)]
	if _mesh.has(key):
		return _mesh[key]
	var n := prof.size()
	var sn: Array = []
	for i in n - 1:
		var d: Vector2 = (prof[i + 1] as Vector2) - (prof[i] as Vector2)
		sn.append(Vector2(d.y, -d.x).normalized() if d.length() > 0.00001 else Vector2.ZERO)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a: Vector2 = sn[i - 1] if i > 0 else Vector2.ZERO
		var c: Vector2 = sn[i] if i < n - 1 else Vector2.ZERO
		var vn := a + c
		vn = vn.normalized() if vn.length() > 0.00001 else Vector2(0, 1)
		var pt: Vector2 = prof[i]
		for j in seg + 1:
			var t := TAU * j / seg
			st.set_normal(Vector3(cos(t) * vn.x, vn.y, sin(t) * vn.x))
			st.set_uv(Vector2(float(j) / seg, float(i) / (n - 1)))
			st.add_vertex(Vector3(cos(t) * pt.x, pt.y, sin(t) * pt.x))
	for i in n - 1:
		if (sn[i] as Vector2) == Vector2.ZERO:
			continue
		for j in seg:
			var a0 := i * (seg + 1) + j
			var b0 := a0 + 1
			var c0 := a0 + seg + 1
			var d0 := c0 + 1
			for idx in [a0, b0, c0, b0, d0, c0]:
				st.add_index(idx)
	st.generate_tangents()
	var mesh := st.commit()
	_mesh[key] = mesh
	return mesh


## A prism: the polygon (x, y, counter-clockwise, convex) pushed out from z -d/2 to d/2, flat-shaded.
static func extrude(poly: PackedVector2Array, d: float) -> ArrayMesh:
	var key := "E%.4f%s" % [d, str(poly)]
	if _mesh.has(key):
		return _mesh[key]
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	if area < 0.0:
		poly = poly.duplicate()
		poly.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	var hz := d / 2.0
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= n
	for sg in [1.0, -1.0]:
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			_tri(st, Vector3(c.x, c.y, sg * hz), Vector3(a.x, a.y, sg * hz), Vector3(b.x, b.y, sg * hz), Vector3(0, 0, sg))
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var e := b - a
		var nn := Vector3(e.y, -e.x, 0).normalized()
		_tri(st, Vector3(a.x, a.y, hz), Vector3(b.x, b.y, hz), Vector3(b.x, b.y, -hz), nn)
		_tri(st, Vector3(a.x, a.y, hz), Vector3(b.x, b.y, -hz), Vector3(a.x, a.y, -hz), nn)
	st.generate_tangents()
	var mesh := st.commit()
	_mesh[key] = mesh
	return mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var ps := [a, b, c]
	if (b - a).cross(c - a).dot(n) > 0.0:
		ps = [a, c, b]
	for q in ps:
		var v: Vector3 = q
		st.set_normal(n)
		st.set_uv(Vector2(v.x + v.z, v.y) * 8.0)
		st.add_vertex(v)


## A snack bag w wide, h high, t thick at the middle: two faces puffed round between flat seals at the
## top and bottom, the sides pulled in a little where it is fullest. Samples crowd toward the seams.
const BAG_U := [-1.0, -0.93, -0.76, -0.45, 0.0, 0.45, 0.76, 0.93, 1.0]
const BAG_V := [-1.0, -0.86, -0.74, -0.55, -0.28, 0.0, 0.28, 0.55, 0.74, 0.86, 1.0]


static func bag_pt(w: float, h: float, t: float, u: float, v: float, s := 1.0) -> Vector3:
	var body := clampf((0.86 - absf(v)) / 0.34, 0.0, 1.0)
	body = sin(body * PI / 2.0)
	var side := pow(maxf(0.0, 1.0 - u * u), 0.55)
	var x := w * 0.5 * u * (1.0 - 0.06 * body)
	var y := h * 0.5 * v * (1.0 - 0.035 * body * (1.0 - u * u))
	return Vector3(x, y, s * t * 0.5 * body * side)


static func bag_mesh(w: float, h: float, t: float) -> ArrayMesh:
	var key := "B%.4f,%.4f,%.4f" % [w, h, t]
	if _mesh.has(key):
		return _mesh[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := BAG_U.size() - 1
	var ny := BAG_V.size() - 1
	for s in [1.0, -1.0]:
		var start: int = 0 if s > 0.0 else (nx + 1) * (ny + 1)
		for j in ny + 1:
			for i in nx + 1:
				var p := bag_pt(w, h, t, BAG_U[i], BAG_V[j], s)
				st.set_uv(Vector2(p.x, p.y) * 4.0)
				st.add_vertex(p)
		_grid(st, start, nx, ny, s)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	_mesh[key] = mesh
	return mesh


## The printed band across the front of a bag, lifted just off its surface along the surface normal.
static func bag_patch(w: float, h: float, t: float) -> ArrayMesh:
	var key := "P%.4f,%.4f,%.4f" % [w, h, t]
	if _mesh.has(key):
		return _mesh[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 8
	var ny := 4
	for j in ny + 1:
		for i in nx + 1:
			var u := lerpf(-0.84, 0.84, float(i) / nx)
			var v := lerpf(-0.5, 0.12, float(j) / ny)
			var p := bag_pt(w, h, t, u, v)
			var nn := (bag_pt(w, h, t, u + 0.01, v) - bag_pt(w, h, t, u - 0.01, v)).cross(bag_pt(w, h, t, u, v + 0.01) - bag_pt(w, h, t, u, v - 0.01)).normalized()
			if nn.z < 0.0:
				nn = -nn
			p += nn * 0.0012
			st.set_uv(Vector2(p.x, p.y) * 4.0)
			st.add_vertex(p)
	_grid(st, 0, nx, ny, 1.0)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	_mesh[key] = mesh
	return mesh


static func _grid(st: SurfaceTool, start: int, nx: int, ny: int, s: float) -> void:
	for j in ny:
		for i in nx:
			var a0 := start + j * (nx + 1) + i
			for tr in [[a0, a0 + 1, a0 + nx + 2], [a0, a0 + nx + 2, a0 + nx + 1]]:
				st.add_index(tr[0])
				st.add_index(tr[2] if s > 0.0 else tr[1])
				st.add_index(tr[1] if s > 0.0 else tr[2])


## A triangle with round corners (r), standing on its base: 삼각김밥 and sandwiches.
static func round_tri(w: float, h: float, r: float) -> PackedVector2Array:
	var pts := [Vector2(-w / 2.0, 0), Vector2(w / 2.0, 0), Vector2(0, h)]
	var out := PackedVector2Array()
	for i in 3:
		var a: Vector2 = pts[(i + 2) % 3]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % 3]
		var e0 := b - a
		var e1 := c - b
		var n0 := Vector2(e0.y, -e0.x).normalized()
		var n1 := Vector2(e1.y, -e1.x).normalized()
		# the centre of the corner round: r in from both edges
		var bis := (-(n0 + n1)).normalized()
		var half := acos(clampf(-e0.normalized().dot(e1.normalized()), -1.0, 1.0)) / 2.0
		var cc := b + bis * (r / sin(half))
		var a0 := n0.angle()
		var a1 := n1.angle()
		if a1 < a0:
			a1 += TAU
		for k in 5:
			out.append(cc + Vector2.from_angle(lerpf(a0, a1, k / 4.0)) * r)
	return out


## 삼각김밥: rice in a round-cornered triangle, the 김 round its lower half, a red pull strip and a label
## on the film.
static func _kimbap(n: Node3D, c1: Color, back: bool) -> void:
	var tri := round_tri(0.094, 0.08, 0.01)
	Mk.part(n, extrude(tri, 0.036), Vector3.ZERO, Mk.mat(Color("#f6f3ea"), 0.6))
	var low := Geometry2D.intersect_polygons(tri, PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 0.034), Vector2(-1, 0.034)]))
	if not low.is_empty():
		var nori := PackedVector2Array()
		for q in (low[0] as PackedVector2Array):
			nori.append(Vector2(q.x * 1.025, q.y * 1.02))
		Mk.part(n, extrude(nori, 0.038), Vector3.ZERO, Mk.mat(Color("#1d2a20"), 0.45))
	if back:
		return
	# the red tear strip from the tip down, a printed sticker low on the 김
	Mk.box(n, Vector3(0.007, 0.066, 0.0015), Vector3(0, 0.038, 0.0201), Mk.mat(Color("#d8453f"), 0.5))
	Mk.box(n, Vector3(0.05, 0.016, 0.0015), Vector3(0.0, 0.015, 0.0206), Mk.mat(c1, 0.5))
	Mk.box(n, Vector3(0.03, 0.005, 0.0012), Vector3(0.0, 0.017, 0.0218), Mk.mat(Color("#f6f4ee"), 0.6))


## A sandwich in its triangle pack: crust round a white bread face, a label on the film.
static func _sandwich(n: Node3D, c1: Color, back: bool) -> void:
	Mk.part(n, extrude(round_tri(0.13, 0.077, 0.008), 0.054), Vector3.ZERO, Mk.mat(Color("#c9955a"), 0.7))
	if back:
		return
	var face := PackedVector2Array()
	for q in round_tri(0.112, 0.066, 0.006):
		face.append(q + Vector2(0, 0.004))
	Mk.part(n, extrude(face, 0.002), Vector3(0, 0, 0.0275), Mk.mat(Color("#f6efdc"), 0.75))
	# the filling shows through the cut face
	for f in [[0.014, Color("#6fae4a")], [0.026, Color("#f3d04a")], [0.038, Color("#e89a9a")]]:
		var y: float = f[0]
		var wdt := 0.112 * (1.0 - (y + 0.004) / 0.07) - 0.012
		if wdt > 0.01:
			Mk.box(n, Vector3(wdt, 0.007, 0.0015), Vector3(0, y, 0.0295), Mk.mat(f[1], 0.6))
	Mk.box(n, Vector3(0.03, 0.016, 0.0015), Vector3(-0.026, 0.056, 0.0305), Mk.mat(c1, 0.5), Vector3(0, 0, 50))


## A lunch box: black tray, rice on one side, four side dishes, a clear lid with a label.
static func _dosirak(n: Node3D, c1: Color, back: bool) -> void:
	Mk.box(n, Vector3(0.19, 0.032, 0.14), Vector3(0, 0.016, 0), Mk.mat(Color("#1b1c1f"), 0.5))
	if not back:
		Mk.soft(n, Vector3(0.082, 0.016, 0.122), Vector3(-0.045, 0.036, 0), Mk.mat(Color("#f6f3ea"), 0.8), 0.006)
		Mk.sph(n, 0.007, Vector3(-0.045, 0.045, 0.0), Mk.mat(Color("#c8323d"), 0.5), Vector3.ONE, 8)
		Mk.soft(n, Vector3(0.04, 0.014, 0.05), Vector3(0.028, 0.035, -0.032), Mk.mat(Color("#c84a2a"), 0.6), 0.006)
		for k in 2:
			Mk.cyl(n, 0.012, 0.016, Vector3(0.068, 0.036, -0.044 + k * 0.026), Mk.mat(Color("#f2cf4a"), 0.6), Vector3(90, 0, 0), -1.0, 12)
		Mk.cap(n, 0.008, 0.05, Vector3(0.04, 0.036, 0.03), Mk.mat(Color("#d9776a"), 0.5), Vector3(0, 0, 90))
		Mk.sph(n, 0.013, Vector3(0.068, 0.04, 0.04), Mk.mat(Color("#4f8f3a"), 0.8), Vector3(1, 0.8, 1), 10)
	Mk.box(n, Vector3(0.19, 0.034, 0.14), Vector3(0, 0.049, 0), Mk.glass(Color(0.94, 0.96, 1.0, 0.22)))
	Mk.box(n, Vector3(0.07, 0.002, 0.03), Vector3(0.05, 0.067, 0.04), Mk.mat(c1, 0.5))


# --- baking -------------------------------------------------------------------------------

## Called with every base just before its products are baked into one mesh (the tests measure them here).
static var before_bake := Callable()
static var _tint: Dictionary = {}
static var _vc: Dictionary = {}


## Every product under base (anything Goods.make put there) becomes one mesh: its colours go into the
## vertices, so a shop full of brands draws as a few surfaces (plastic, metal, see-through film)
## instead of one per colour. The products' own nodes are freed.
static func bake_into(base: Node3D) -> MeshInstance3D:
	if before_bake.is_valid():
		before_bake.call(base)
	var items: Array = []
	var done: Array = []
	_find(base, Transform3D.IDENTITY, items, done, false)
	if items.is_empty():
		return null
	var groups := {}
	var mats := {}
	for it in items:
		var mi: MeshInstance3D = it[0]
		var xf: Transform3D = it[1]
		var sm := mi.material_override as StandardMaterial3D
		var mesh: Mesh = mi.mesh
		var key := ""
		var m: Material = mi.material_override
		if sm != null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not sm.emission_enabled and sm.albedo_texture == null:
			key = "metal" if sm.metallic >= 0.3 else "plain"
			m = _vc_mat(key)
			mesh = _tinted(mesh, sm.albedo_color)
		else:
			key = "own%d" % mi.material_override.get_instance_id()
		key += ":%d" % mesh.surface_get_format(0)
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = st
			mats[key] = m
		(groups[key] as SurfaceTool).append_from(mesh, 0, xf)
	if Mk.recording:
		var w := Mk.world_of(base)
		var boxes := {}
		var dset := {}
		for nd in done:
			dset[nd] = true
		for it in items:
			var mi: MeshInstance3D = it[0]
			var top: Node = mi
			while top != null and not dset.has(top):
				top = top.get_parent()
			if top == null:
				continue
			var bb := (w * (it[1] as Transform3D)) * mi.get_aabb()
			boxes[top] = (boxes[top] as AABB).merge(bb) if boxes.has(top) else bb
		for nd in boxes:
			Mk.rec.append([boxes[nd], "goods", str((nd as Node).get_meta("kind", "?")), true])
	for nd in done:
		(nd as Node).get_parent().remove_child(nd)
		(nd as Node).free()
	var am := ArrayMesh.new()
	for key in groups:
		(groups[key] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mats[key])
	var out := MeshInstance3D.new()
	out.mesh = am
	out.name = "Goods"
	base.add_child(out)
	return out


static func _find(nd: Node, xf: Transform3D, items: Array, done: Array, inside: bool) -> void:
	for c in nd.get_children():
		if not (c is Node3D) or c is Label3D:
			continue
		var cx := xf * (c as Node3D).transform
		var g := inside or c.has_meta("goods")
		if g and c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
			items.append([c, cx])
		_find(c, cx, items, done, g)
		if g and not inside:
			done.append(c)


## A copy of the mesh with every vertex painted c (cached per mesh and colour).
static func _tinted(mesh: Mesh, c: Color) -> ArrayMesh:
	var key := "%d:%s" % [mesh.get_instance_id(), c.to_html()]
	if _tint.has(key):
		return _tint[key]
	var arr := mesh.surface_get_arrays(0)
	var cs := PackedColorArray()
	cs.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cs.fill(c)
	arr[Mesh.ARRAY_COLOR] = cs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if mesh is ArrayMesh and _cacheable(mesh):
		_tint[key] = am
	return am


## Only the shared, cached shapes are worth remembering; one-off boxes and spheres are not.
static func _cacheable(mesh: Mesh) -> bool:
	return _mesh.values().has(mesh) or Mk._bev.values().has(mesh)


static func _vc_mat(kind: String) -> StandardMaterial3D:
	if _vc.has(kind):
		return _vc[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42 if kind == "plain" else 0.3
	m.metallic = 0.0 if kind == "plain" else 0.5
	if kind == "plain":
		m.clearcoat_enabled = true
		m.clearcoat = 0.3
		m.clearcoat_roughness = 0.2
	_vc[kind] = m
	return m
