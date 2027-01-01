extends Node3D
## 1.26.4: 대강당 카메라 기사 여덟 (1층 넷. 1.28.0: 2층 넷은 바닥 앞 가장자리에 단 미니 카메라)과 그들이 잡는 카메라 (스위처의 CAM 4~11),
## 부조종실 직원과 오토 모드, 무대 효과 조명 (바닥의 움직이는 머리 여덟 · 앞 조명 봉의 번쩍이 둘).
## 좌표는 auditorium과 같이 O 기준이다 (이 노드는 auditorium 아래 제자리).
##
## 기사는 맡은 앵글 가운데 지금 공연 단계에 맞는 것을 골라 천천히 잡는다 (문 열 때는 객석 · 무대 전체, 공연 중에는
## 연주자, 인사할 때는 무대 앞). 자기 카메라가 나가는 화면(PGM)이면 거의 움직이지 않고, 콘솔에서 그 카메라를
## 돌리면 20초 동안 그 앵글을 지킨다.
## 오토 모드: 부조종실 직원이 공연 단계에 맞춰 준비된 카메라로 화면을 바꾸고 (CUT · AUTO), 로비 TV와 효과 조명도 맞춘다.
## 콘솔에서 손으로 화면을 바꾸면 직원은 15초 동안 기다린다.

const STAGE := 1.0
const L := 2.25
const BF := 6.5
const M := 6.65
## 인형이 보는 쪽: Plush 몸은 +z를 본다 (피아니스트가 rotation.y = PI/2로 건반 쪽 +x를 보는 것과 같다)
const FACE := PI
const O := Vector3(160.0, 0.0, 0.0)

## 사람이 잡는 카메라: [자리 이름, 받침 바닥, 받침대 높이, 맡은 앵글, 기사 인형, 몸 색, 배 색]
const STAFFED_COUNT := 4
## 조정실 콘솔이 앞으로 옮겨진 만큼 (z 13.2 → 11.35): 직원과 손도 함께
const DESK_DZ := -1.85
const RIGS := [
	# 1.27.1: 무대가 앞으로 나오면서 맨 앞 통로를 막고, 무대 앞 스피커에 화면이 가렸다 → 무대 앞 양 끝
	["무대 앞 왼쪽", Vector3(-6.45, 1.0, -2.95), 0.0, ["piano", "hands", "q_k", "aud", "bow"], "bear", Color("#8a5a3b"), Color("#e2c19c")],
	["무대 앞 오른쪽", Vector3(6.45, 1.0, -2.95), 0.0, ["piano", "q_all", "q_k", "aud", "bow"], "cat", Color("#efa04e"), Color("#fff4e4")],
	["1층 뒤 왼쪽", Vector3(-9.48, 1.6875, 10.9), 0.3, ["wide", "stage", "piano", "curtain"], "penguin", Color("#33425f"), Color("#f7f6f1")],
	["1층 뒤 오른쪽", Vector3(9.48, 1.6875, 10.9), 0.3, ["stage", "q_all", "hands", "piano"], "rabbit", Color("#f3f0ec"), Color("#f2b8c0")],
	# 1.27.1: 2층이 조정실로 넓어지면서 콘솔 뒤에 남아 있었다 → 앞 유리 바로 뒤, 렌즈가 모니터 사이로 나가는 자리
	["2층 앞 왼쪽 끝", Vector3(-8.5, M - 0.13, BF - 0.34), 0.0, ["wide", "bow", "stage", "curtain"], "pig", Color("#f6aab9"), Color("#fde3e8")],
	["2층 앞 왼쪽", Vector3(-4.9, M - 0.13, BF - 0.34), 0.0, ["stage", "piano", "q_all", "bow"], "panda", Color("#f6f5f1"), Color("#2a2a2e")],
	["2층 앞 오른쪽", Vector3(4.9, M - 0.13, BF - 0.34), 0.0, ["stage", "q_k", "hands", "bow"], "frog", Color("#7cc35a"), Color("#edf6cf")],
	["2층 앞 오른쪽 끝", Vector3(8.5, M - 0.13, BF - 0.34), 0.0, ["wide", "bow", "curtain", "stage"], "dog", Color("#d9b27c"), Color("#f6ead6")],
	["원격 1", Vector3(-7.75, 1, -10.6), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 2", Vector3(7.75, 1, -10.6), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 3", Vector3(-8.7, 1, -8.66), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 4", Vector3(8.7, 1, -8.1), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 5", Vector3(-8.85, 1, -5.95), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 6", Vector3(8.7, 1, -5.8), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 7", Vector3(-9.4, 3.2, -2.6), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 8", Vector3(9.4, 3.2, -2.6), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 9", Vector3(-9.45, 3.0, -0.5), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 10", Vector3(-9.45, 3.3, 2), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 11", Vector3(-9.45, 3.6, 4.5), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 12", Vector3(9.45, 3.0, -0.5), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 13", Vector3(9.45, 3.3, 2), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 14", Vector3(9.45, 3.6, 4.5), 0.0, ["stage", "piano", "q_all", "aud", "bow"]],
	["원격 15", Vector3(0, 5.9, 7.2), 0.0, ["stage", "piano", "q_all", "aud", "bow"]]
]
## RIGS에서 여기부터는 매단 카메라 (자리 = 카메라 머리): 원격 7~14는 옆벽 받침, 15는 2층 바닥 밑.
## 전에는 무대 계단 위를 막거나 객석 단 속에 묻혀 있었다
const MOUNTED := 14
## 앵글 이름 (멀티뷰 · 콘솔에 나온다)
const SHOT_NAME := {"wide": "무대 전체", "stage": "무대", "curtain": "막", "piano": "피아노", "hands": "건반 손",
	"q_all": "사중주", "q_k": "연주자", "bow": "인사", "aud": "객석"}
## 공연 단계마다 잡을 만한 앵글
const PHASE_SHOTS := {"": ["wide", "stage", "curtain"], "doors": ["aud", "wide", "curtain"], "call": ["aud", "wide", "curtain"],
	"dim": ["curtain", "wide", "stage"], "show": ["piano", "hands", "q_all", "q_k", "stage", "wide"],
	"bow": ["bow", "stage", "aud"], "out": ["aud", "wide", "curtain"]}
const FX_NAMES := ["끄기", "차례로", "번쩍", "숨쉬기", "색 돌기"]
const FX_SPEEDS := ["느리게", "보통", "빠르게"]

var a  # auditorium.gd
var fl: Floors
var first := 0             # CAM 4의 번호 (cams 안에서)
var rigs: Array = []       # {i, op (Node3D), at (받침 바닥 + 높이), lift, bob}
var auto_dir := true       # 오토 모드 (부조종실 직원이 화면을 고른다)
var _dir_t := 3.0
var _wait_t := 0.0         # 손으로 바꾼 뒤 기다리는 시간
var _ph := "?"
## 부조종실 직원
var staff: Node3D
var _paw: Node3D
var _paw_t := 0.0
var _paw_to := Vector3.ZERO
var _look := 0.0
var _t := 0.0
## 효과 조명
var fx_mode := 0
var fx_spd := 1
var _movers: Array = []    # {yoke, head, lens (재질), beam (재질), x}
var _fx_l: Array = []      # SpotLight3D 셋 (뒤에서 무대를 비춘다)
var _strobe_m: Array = []
var _strobe_l: OmniLight3D
var _fx_t := 0.0
var _fx_auto := ""
var _cyc: Array = []


# --- 만들기 -----------------------------------------------------------------------------------------

## auditorium._cameras 뒤에 (스위처 소스를 만들기 전에)
func build_cams() -> void:
	first = a.cams.size()
	for k in RIGS.size():
		_rig(k)
	for k in 15:
		_fixed(k)


## 부조종실 · 무대가 다 지어진 뒤에
func build_rest() -> void:
	fl.fx["crew"] = self
	_cyc = (a.get_script() as Script).get_script_constant_map()["CYC_COLS"]
	_staff()
	_effects()


func _rig(k: int) -> void:
	if k >= STAFFED_COUNT and k < 8:
		_mini_rig(k)
		return
	var rg: Array = RIGS[k]
	var base: Vector3 = rg[1]
	var rise := float(rg[2])
	var at := base + Vector3(0, rise, 0)
	var r := Node3D.new()
	add_child(r)
	r.set_meta("rig", k)
	var blk := Mk.mat(Color("#17181b"), 0.5)
	var steel := Mk.mat(Color("#3a3d42"), 0.4, 0.6)
	var alu := Mk.mat(Color("#9a9ea4"), 0.35, 0.7)
	# 받침대 (2층 · 1층 뒤): 검은 앞판, 회색 카펫 윗면, 알루미늄 모서리, 2층은 옆 · 뒤 난간과 뒤 발판
	if rise > 0.0:
		# 1층 뒤는 옆 통로 끝 (폭 1 m)이라 좁게
		var w := 0.9 if base.y > 4.0 else 0.8
		var d := 0.95 if base.y < 4.0 else 0.65
		var oz := 0.1 if base.y < 4.0 else 0.05
		var c := at + Vector3(0, -rise / 2.0, oz)
		Mk.box(r, Vector3(w, rise - 0.02, d), c - Vector3(0, 0.01, 0), blk)
		Mk.box(r, Vector3(w, 0.02, d), at + Vector3(0, -0.01, oz), Mk.fabric(Color("#3a3c40")))
		for sx: float in [-1.0, 1.0]:
			Mk.box(r, Vector3(0.025, 0.025, d), at + Vector3(sx * w / 2.0, -0.012, oz), alu)
		Mk.box(r, Vector3(w, 0.025, 0.025), at + Vector3(0, -0.012, oz - d / 2.0), alu)
		a._blk(Vector3(w, rise, d), c)
		# 뒤의 계단 (한 단 0.3 m), 옆 · 앞 난간 (뒤는 오르는 자리라 비운다)
		var ns := maxi(1, ceili(rise / 0.3 - 0.01) - 1)
		for s in ns:
			var sh := rise * (s + 1) / (ns + 1)
			var sz := oz + d / 2.0 + 0.15 + (ns - 1 - s) * 0.28
			Mk.box(r, Vector3(0.56, sh, 0.28), base + Vector3(0, sh / 2.0, sz), blk)
			Mk.box(r, Vector3(0.56, 0.012, 0.28), base + Vector3(0, sh + 0.006, sz), Mk.fabric(Color("#3a3c40")))
			Mk.box(r, Vector3(0.56, 0.02, 0.02), base + Vector3(0, sh - 0.002, sz - 0.13), alu)
		for sx: float in [-1.0, 1.0]:
			var x := sx * (w / 2.0 - 0.03)
			Mk.tube(r, [at + Vector3(x, 0, oz - d / 2.0 + 0.05), at + Vector3(x, 0.95, oz - d / 2.0 + 0.05), at + Vector3(x, 0.95, oz + d / 2.0 - 0.05), at + Vector3(x, 0, oz + d / 2.0 - 0.05)], 0.018, alu)
			Mk.tube(r, [at + Vector3(x, 0.5, oz - d / 2.0 + 0.05), at + Vector3(x, 0.5, oz + d / 2.0 - 0.05)], 0.012, alu)
		Mk.tube(r, [at + Vector3(-w / 2.0 + 0.03, 0.95, oz - d / 2.0 + 0.05), at + Vector3(w / 2.0 - 0.03, 0.95, oz - d / 2.0 + 0.05)], 0.018, alu)
	var op: Node3D
	var pivot := at + Vector3(0, 1.35, 0)
	if k < STAFFED_COUNT:
		# 기사 인형 (키에 맞춰 카메라 높이를 정한다)
		var who := {"id": "crew_%d" % k, "set": "staff", "base": str(rg[4]), "s": 1.0, "c": rg[5], "c2": rg[6]}
		var pm: ArrayMesh = Plush.mesh(who)
		var bb := pm.get_aabb()
		var sc := 1.42 / maxf(bb.size.y, 0.01)
		op = Node3D.new()
		op.set_meta("rig", k)
		add_child(op)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.set_meta("keep_distance", true)
		mi.scale = Vector3.ONE * sc
		mi.position.y = -bb.position.y * sc
		op.add_child(mi)
		# 헤드셋: 머리 위 띠, 양쪽 귀덮개, 입 앞 마이크
		var hy := (bb.end.y - bb.size.y * 0.2) * sc - bb.position.y * sc
		var hw := bb.size.x * sc * 0.36
		var hz := (bb.position.z + bb.size.z * 0.5) * sc
		var hs := Mk.mat(Color("#1b1c1f"), 0.45)
		var pts: Array = []
		for s in 9:
			var an := PI * s / 8.0
			pts.append(Vector3(cos(an) * hw * 1.02, hy + sin(an) * hw * 0.95, hz))
		Mk.tube(op, pts, 0.012, hs)
		for sx: float in [-1.0, 1.0]:
			Mk.cyl(op, 0.045, 0.035, Vector3(sx * hw * 1.04, hy, hz), hs, Vector3(0, 0, 90), -1.0, 14)
		Mk.tube(op, [Vector3(hw * 1.06, hy - 0.02, hz), Vector3(hw * 0.8, hy - 0.12, hz + hw * 0.7), Vector3(hw * 0.3, hy - 0.16, hz + hw * 1.05)], 0.006, hs)
		Mk.sph(op, 0.016, Vector3(hw * 0.3, hy - 0.16, hz + hw * 1.05), hs, Vector3.ONE, 8)
		pivot = at + Vector3(0, minf(hy - 0.08, 1.45), 0)
	if k >= MOUNTED:
		# 벽 받침 (팔과 받침판) 또는 2층 바닥 밑의 짧은 봉
		pivot = base
		if absf(base.x) > 5.0:
			var sx := signf(base.x)
			# 1.29.0: 어두운 벽에서 카메라만 떠 보였다 → 밝은 회색의 벽판, 팔과 버팀대, 카메라 받침, 벽을 타고 오는 전선관
			var gm := Mk.mat(Color("#c6cacd"), 0.55, 0.2)
			var ax := absf(base.x)
			Mk.soft(r, Vector3(0.06, 0.34, 0.2), Vector3(sx * 9.965, base.y - 0.24, base.z), gm, 0.008)
			for sy: float in [-0.37, -0.11]:
				for sz: float in [-0.07, 0.07]:
					Mk.cyl(r, 0.009, 0.008, Vector3(sx * 9.932, base.y + sy, base.z + sz), steel, Vector3(0, 0, 90), -1.0, 6)
			Mk.soft(r, Vector3(9.95 - ax + 0.09, 0.045, 0.085), Vector3(sx * (9.95 + ax - 0.09) / 2.0, base.y - 0.165, base.z), gm, 0.008)
			Mk.tube(r, [Vector3(sx * 9.94, base.y - 0.36, base.z), Vector3(sx * (ax + 0.1), base.y - 0.185, base.z)], 0.014, gm)
			Mk.cyl(r, 0.08, 0.016, base + Vector3(0, -0.135, 0), gm, Vector3.ZERO, -1.0, 24)
			Mk.tube(r, [base + Vector3(sx * 0.06, -0.12, 0.03), base + Vector3(sx * 0.2, -0.125, 0.055), Vector3(sx * 9.94, base.y - 0.13, base.z + 0.05)], 0.006, blk)
			Mk.soft(r, Vector3(0.07, 0.11, 0.11), Vector3(sx * 9.955, base.y + 0.0, base.z + 0.02), gm, 0.006)
			Mk.cyl(r, 0.011, 1.1, Vector3(sx * 9.945, base.y + 0.6, base.z + 0.02), gm, Vector3.ZERO, -1.0, 12)
		else:
			Mk.cyl(r, 0.022, M - 0.26 - base.y - 0.12, Vector3(base.x, (M - 0.26 + base.y + 0.12) / 2.0, base.z), steel, Vector3.ZERO, -1.0, 12)
			Mk.cyl(r, 0.08, 0.02, Vector3(base.x, M - 0.27, base.z), steel, Vector3.ZERO, -1.0, 16)
	# 삼각대: 다리 셋 (바퀴 달린 받침 위), 가운데 기둥, 다리 사이 고정대, 바닥으로 내려가는 선
	for i in (3 if k < MOUNTED else 0):
		var dv := Vector3(sin(i * TAU / 3.0 + 0.5), 0, cos(i * TAU / 3.0 + 0.5))
		var foot := at + dv * 0.42
		Mk.tube(r, [foot + Vector3(0, 0.06, 0), pivot + Vector3(0, -0.16, 0) + dv * 0.05], 0.016, blk)
		Mk.tube(r, [foot + Vector3(0, 0.06, 0) - dv * 0.2, foot + Vector3(0, 0.06, 0) + dv * 0.04], 0.012, steel)
		Mk.cyl(r, 0.035, 0.03, foot + Vector3(0, 0.035, 0), Mk.mat(Color("#2a2b2e"), 0.8), Vector3(90, rad_to_deg(atan2(dv.x, dv.z)) + 90.0, 0), -1.0, 12)
	if k < MOUNTED:
		Mk.cyl(r, 0.028, pivot.y - at.y - 0.3, at + Vector3(0, (pivot.y - at.y - 0.3) / 2.0 + 0.12, 0), steel, Vector3.ZERO, -1.0, 12)
		Mk.cyl(r, 0.05, 0.05, pivot + Vector3(0, -0.15, 0), blk, Vector3.ZERO, -1.0, 16)
		Mk.tube(r, [pivot + Vector3(0.05, -0.15, 0.05), at + Vector3(0.12, 0.3, 0.12), at + Vector3(0.25, 0.01, 0.35), at + Vector3(0.6, 0.01, 0.6)], 0.008, blk)
		a._blk(Vector3(0.75, 1.5, 0.75), at + Vector3(0, 0.75, 0))
	if k >= STAFFED_COUNT:
		Mk.cyl(r, 0.066, 0.045, pivot + Vector3(0, -0.108, 0), Mk.mat(Color("#dfe1e0"), 0.5, 0.1), Vector3.ZERO, 0.058, 24)
	Mk.merge(r)
	if k >= STAFFED_COUNT:
		_ptz_rig(k, pivot, at)
		return
	# 머리 (함께 돈다): 유압 머리, 몸체, 렌즈와 후드, 뷰파인더 (뒤를 보는 화면), 손잡이, 앞뒤 탤리, 팬 막대 둘과 줌 · 초점 손잡이
	var h := Node3D.new()
	add_child(h)
	var tally: StandardMaterial3D = a._lamp_m()
	var body := Mk.mat(Color("#25272b"), 0.45, 0.2)
	Mk.box(h, Vector3(0.13, 0.08, 0.14), Vector3(0, -0.09, 0.02), blk)
	Mk.soft(h, Vector3(0.15, 0.19, 0.36), Vector3(0, 0.03, 0.04), body, 0.02)
	Mk.cyl(h, 0.068, 0.3, Vector3(0, 0.03, -0.28), Mk.mat(Color("#101113"), 0.3), Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(h, 0.072, 0.02, Vector3(0, 0.03, -0.2), Mk.mat(Color("#c8323d"), 0.4), Vector3(90, 0, 0), -1.0, 18)
	Mk.box(h, Vector3(0.18, 0.15, 0.08), Vector3(0, 0.03, -0.46), Mk.mat(Color("#0d0e10"), 0.5))
	Mk.cyl(h, 0.06, 0.004, Vector3(0, 0.03, -0.425), Mk.glass(Color(0.3, 0.45, 0.6, 0.6)), Vector3(90, 0, 0), -1.0, 18)
	Mk.box(h, Vector3(0.03, 0.015, 0.02), Vector3(0, 0.115, -0.46), tally)
	var vf := Node3D.new()
	vf.position = Vector3(-0.1, 0.16, 0.1)
	vf.rotation_degrees.x = -8.0
	h.add_child(vf)
	Mk.soft(vf, Vector3(0.15, 0.11, 0.1), Vector3.ZERO, body, 0.012)
	Mk.box(vf, Vector3(0.13, 0.085, 0.004), Vector3(0, 0, 0.051), Mk.glow(Color("#8fb4d8"), 0.7))
	Mk.box(vf, Vector3(0.02, 0.012, 0.01), Vector3(0.05, 0.062, 0.03), tally)
	Mk.tube(h, [Vector3(0.0, 0.125, -0.1), Vector3(0.0, 0.19, -0.06), Vector3(0.0, 0.19, 0.1), Vector3(0.0, 0.125, 0.14)], 0.01, blk)
	for sx: float in [-1.0, 1.0]:
		Mk.tube(h, [Vector3(sx * 0.07, -0.08, 0.1), Vector3(sx * 0.16, -0.14, 0.32), Vector3(sx * 0.22, -0.19, 0.55)], 0.013, steel)
		Mk.cyl(h, 0.022, 0.09, Vector3(sx * 0.22, -0.19, 0.58), Mk.mat(Color("#2a2b2e"), 0.8), Vector3(70, 0, 0), -1.0, 12)
	Mk.box(h, Vector3(0.05, 0.04, 0.07), Vector3(0.22, -0.15, 0.52), Mk.mat(Color("#3a3d42"), 0.5))
	Mk.box(h, Vector3(0.05, 0.04, 0.07), Vector3(-0.22, -0.15, 0.52), Mk.mat(Color("#3a3d42"), 0.5))
	a._lbl(h, "%d" % (first + k + 1), Vector3(0.0761, 0.05, 0.05), 0.1, 0.08, Color("#f3f1ea"), 90.0)
	a._add_cam(pivot, h, Vector3(0, 0.03, -0.5), tally)
	var i: int = a.cams.size() - 1
	var c: Dictionary = a.cams[i]
	c.man = k < STAFFED_COUNT
	c.remote = k >= STAFFED_COUNT
	c.shot = "wide"
	c.hold = 0.0
	c.next = randf_range(1.0, 5.0)
	c.home = a.aim_at(i, Vector3(0, 3.6, -7.0), 17.0)
	a.set_angle(i, c.home)
	rigs.append({"i": i, "op": op, "at": at, "jobs": rg[3], "bob": randf() * TAU, "back": 0.5 if rise == 0.0 else (0.26 if base.y > 4.0 else 0.56)})
	_place_op(rigs[rigs.size() - 1])


## 1.28.0: 2층 바닥 앞 가장자리에 다는 미니 카메라. 유리보다 아래에 있어 부조종실에서 무대를 보는 눈을 가리지 않는다.
## 받침은 p에, 도는 머리는 돌려준다. at은 도는 축
static func mini_cam(p: Node3D, at: Vector3, tally: StandardMaterial3D) -> Node3D:
	var m := Mk.mat(Color("#272b30"), 0.4, 0.4)
	var z1: float = BF - 0.14
	Mk.box(p, Vector3(0.1, 0.13, 0.012), Vector3(at.x, at.y - 0.03, z1 - 0.006), m)
	Mk.box(p, Vector3(0.03, 0.02, z1 - at.z), Vector3(at.x, at.y - 0.08, (z1 + at.z) / 2.0), m)
	Mk.cyl(p, 0.022, 0.03, at + Vector3(0, -0.06, 0), m, Vector3.ZERO, -1.0, 14)
	var h := Node3D.new()
	p.add_child(h)
	Mk.soft(h, Vector3(0.085, 0.08, 0.12), Vector3.ZERO, m, 0.014)
	Mk.cyl(h, 0.03, 0.05, Vector3(0, 0, -0.08), Mk.mat(Color("#0d0d0f"), 0.2), Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(h, 0.033, 0.01, Vector3(0, 0, -0.07), Mk.mat(Color("#9a9ea4"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(h, Vector3(0.016, 0.01, 0.016), Vector3(0, 0.044, -0.03), tally)
	return h


## 1.29.0: 원격 카메라의 머리: 사람이 잡는 팬 막대 없이, 둥근 목 위에서 도는 작은 회전 카메라 (옆 팔 둘, 둥근 몸통, 렌즈와 유리, 불, 번호)
func _ptz_rig(k: int, pivot: Vector3, at: Vector3) -> void:
	var rg: Array = RIGS[k]
	var h := Node3D.new()
	add_child(h)
	var shell := Mk.mat(Color("#e3e5e4"), 0.5, 0.1)
	var blk := Mk.mat(Color("#101114"), 0.35)
	var tally: StandardMaterial3D = a._lamp_m()
	Mk.sph(h, 0.055, Vector3(0, -0.07, 0), blk, Vector3(1, 0.7, 1), 18)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(h, Vector3(0.022, 0.13, 0.085), Vector3(sx * 0.093, -0.02, 0.01), shell, 0.009)
	Mk.soft(h, Vector3(0.166, 0.13, 0.17), Vector3.ZERO, shell, 0.045)
	Mk.cyl(h, 0.05, 0.05, Vector3(0, 0, -0.095), blk, Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(h, 0.053, 0.008, Vector3(0, 0, -0.118), Mk.mat(Color("#7f8488"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(h, 0.038, 0.002, Vector3(0, 0, -0.1215), Mk.mat(Color("#1a2a44"), 0.08, 0.3), Vector3(90, 0, 0), -1.0, 22)
	Mk.box(h, Vector3(0.05, 0.008, 0.012), Vector3(0, 0.061, -0.05), tally)
	a._lbl(h, "%d" % (first + k + 1), Vector3(0.1045, -0.01, 0.01), 0.06, 0.045, Color("#24282d"), 90.0)
	a._add_cam(pivot, h, Vector3(0, 0, -0.16), tally)
	var i: int = a.cams.size() - 1
	var c: Dictionary = a.cams[i]
	c.man = false
	c.remote = true
	c.shot = "wide"
	c.hold = 0.0
	c.next = randf_range(1.0, 5.0)
	c.home = a.aim_at(i, Vector3(0, 3.6, -7.0), 17.0)
	a.set_angle(i, c.home)
	rigs.append({"i": i, "op": null, "at": at, "jobs": rg[3], "bob": 0.0, "back": 0.0})


func _mini_rig(k: int) -> void:
	var rg: Array = RIGS[k]
	var at: Vector3 = rg[1]
	var tally: StandardMaterial3D = a._lamp_m()
	a._add_cam(at, mini_cam(self, at, tally), Vector3(0, 0, -0.12), tally)
	var i: int = a.cams.size() - 1
	var c: Dictionary = a.cams[i]
	c.man = false
	c.remote = true
	c.shot = "wide"
	c.hold = 0.0
	c.next = randf_range(1.0, 5.0)
	c.home = a.aim_at(i, Vector3(0, 3.6, -7.0), 17.0)
	a.set_angle(i, c.home)
	rigs.append({"i": i, "op": null, "at": at, "jobs": rg[3], "bob": 0.0, "back": 0.0})


func _fixed(k: int) -> void:
	var x := -7.5 + (k % 5) * 3.75
	# 1.27.1: 마지막 다섯은 조정실 천장이 되어 바닥만 찍었다 → 무대 틀 위 벽에서 객석을 본다
	var z: float = [-1.7, 6.9, -3.55][k / 5]
	var y: float = [9.7, 10.0, 9.0][k / 5]
	var h := Node3D.new()
	add_child(h)
	var m := Mk.mat(Color("#272b30"), 0.4, 0.4)
	Mk.soft(h, Vector3(0.2, 0.17, 0.3), Vector3.ZERO, m, 0.025)
	Mk.cyl(h, 0.065, 0.12, Vector3(0, 0, -0.17), m, Vector3(90, 0, 0), -1.0, 14)
	var tally: StandardMaterial3D = a._lamp_m()
	Mk.box(h, Vector3(0.03, 0.02, 0.03), Vector3(0, 0.09, -0.1), tally)
	a._add_cam(Vector3(x, y, z), h, Vector3(0, 0, -0.24), tally)
	var i: int = a.cams.size() - 1
	a.set_angle(i, a.aim_at(i, Vector3(x * 0.4, 1.8, -6.5) if k < 10 else Vector3(x * 0.9, 1.4, 5.0), 8.0))
	a.cams[i].fixed = true

## 기사는 카메라 뒤, 팬 막대를 쥔 자리에서 카메라와 함께 돈다
func _place_op(rd: Dictionary) -> void:
	if rd.op == null:
		return
	var c: Dictionary = a.cams[int(rd.i)]
	var yaw := float(c.yaw)
	var op: Node3D = rd.op
	var bob := sin(_t * 1.3 + float(rd.bob)) * 0.006
	op.position = (rd.at as Vector3) + Basis(Vector3.UP, yaw) * Vector3(0.06, 0, float(rd.back)) + Vector3(0, bob, 0)
	# 1.28.0: 1층 뒤 기사가 옆 벽에 묻히지 않게
	if absf((rd.at as Vector3).x) > 9.4:
		op.position.x = clampf(op.position.x, -9.5, 9.5)
	op.rotation = Vector3(-0.06 if c.has("to") else 0.0, yaw + FACE, 0)


# --- 매 프레임 -----------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if not a.visible:
		return
	_t += dt
	var ph := _phase()
	if ph != _ph:
		_ph = ph
		_fx_phase(ph)
	for rd: Dictionary in rigs:
		_operate(rd, dt, ph)
		_place_op(rd)
	_direct(dt, ph)
	_tick_staff(dt)
	_tick_fx(dt)


## 대강당 공연 단계 ("", doors, call, dim, show, bow, out)와 공연 종류
func _phase() -> String:
	if a.shows == null:
		return ""
	return str((a.shows.get("H") as Array)[0].ph).get_slice(":", 1)


func _kind() -> String:
	if a.shows == null:
		return ""
	return str(((a.shows.get("H") as Array)[0].show as Dictionary).get("kind", ""))


## 앵글 이름 → [바라볼 곳, 화면에 담을 너비]
func _target(key: String) -> Array:
	var solo := _kind() != "quartet"
	var pn := Vector3(-1.69, STAGE + 0.75, -6.7) if solo else Vector3(-4.94, STAGE + 0.75, -6.9)
	match key:
		"stage":
			return [Vector3(randf_range(-1.0, 1.0), 2.1, -6.6), 9.0]
		"curtain":
			return [Vector3(0, 4.2, -4.6), 15.0]
		"piano":
			return [pn + Vector3(0.6, -0.1, 0), 3.2]
		"hands":
			return [pn + Vector3(0.48, -0.3, 0), 1.3]
		"q_all":
			if solo:
				return [pn + Vector3(0.6, 0.0, 0), 4.5]
			return [Vector3(2.2, 2.0, -6.4), 5.2]
		"q_k":
			if solo:
				return [pn + Vector3(0.2, 0.05, 0), 1.6]
			var q := randi() % 4
			return [Vector3(0.55 + q * 1.1, STAGE + 0.85, -6.55 + absf(q - 1.5) * 0.22), 1.7]
		"bow":
			return [Vector3(randf_range(-1.5, 1.5), 2.0, -5.2), 7.5]
		"aud":
			return [Vector3(randf_range(-4.0, 4.0), 1.5, randf_range(3.0, 9.0)), 9.0]
	return [Vector3(0, 3.6, -7.0), 17.0]


## 기사 한 명: 기다렸다가 다음 앵글을 골라 천천히 잡는다 (나가는 중이면 아주 조금만)
func _operate(rd: Dictionary, dt: float, ph: String) -> void:
	var i := int(rd.i)
	var c: Dictionary = a.cams[i]
	if i == a.sel_cam and (a.ptz != Vector3.ZERO or a.store):
		c.hold = 20.0
	c.hold = maxf(0.0, float(c.hold) - dt)
	c.next = float(c.next) - dt
	if float(c.hold) > 0.0 or float(c.next) > 0.0 or c.has("to"):
		return
	var live: bool = i == a.pgm or (a.mix > 0.0 and i == a.pvw)
	if live:
		# 나가는 중: 같은 것을 아주 천천히 조금 고쳐 잡는다
		var tg := _target(str(c.shot))
		var aim: Array = a.aim_at(i, tg[0], float(tg[1]) * randf_range(0.92, 1.05))
		c.to = [lerp_angle(float(c.yaw), float(aim[0]), 0.25), lerpf(float(c.pitch), float(aim[1]), 0.25), lerpf(float(c.fov), float(aim[2]), 0.3)]
		c.spd = 0.45
		c.next = randf_range(6.0, 11.0)
		return
	var want: Array = PHASE_SHOTS.get(ph, PHASE_SHOTS[""])
	var pool: Array = []
	for j: String in rd.jobs:
		if j in want:
			pool.append(j)
	if pool.is_empty():
		pool = ["wide"]
	var key: String = pool[randi() % pool.size()]
	if pool.size() > 1 and key == str(c.shot) and randf() < 0.6:
		key = pool[(pool.find(key) + 1) % pool.size()]
	var tg2 := _target(key)
	c.shot = key
	c.to = a.aim_at(i, tg2[0], float(tg2[1]))
	c.spd = 1.5
	c.next = randf_range(7.0, 14.0)


## 기사가 지금 잡는 것 (콘솔 · 멀티뷰)
func shot_of(i: int) -> String:
	if i < first or i >= a.cams.size():
		return ""
	var c: Dictionary = a.cams[i]
	if float(c.get("hold", 0.0)) > 0.0:
		return "콘솔이 잡는 앵글"
	return ("원격 · " if bool(c.get("remote", false)) else "") + ("잡는 중 · " if c.has("to") else "") + str(SHOT_NAME.get(str(c.get("shot", "")), ""))


# --- 오토 모드 (부조종실 직원) ----------------------------------------------------------------------------

func set_auto(on: bool) -> void:
	auto_dir = on
	_dir_t = 1.0
	_wait_t = 0.0
	_fx_auto = ""
	if on:
		a.set_aux(0)
		_fx_phase(_ph)


## 콘솔에서 손으로 화면을 바꿨다: 직원은 15초 기다린다
func manual() -> void:
	if auto_dir:
		_wait_t = 15.0


func waiting() -> float:
	return _wait_t


func _direct(dt: float, ph: String) -> void:
	_wait_t = maxf(0.0, _wait_t - dt)
	if not auto_dir or _wait_t > 0.0:
		return
	_dir_t -= dt
	if _dir_t > 0.0 or a.auto_on or a.mix > 0.0:
		return
	var info: int = a.cams.size()
	var pool: Array = []
	match ph:
		"", "out":
			pool = [info, info, info, 0]
		"doors", "call":
			pool = [info, 0, 1]
		"dim":
			pool = [0, 1, 2]
		_:
			pool = [0, 1, 2] if ph == "bow" else [0, 2]
	var want: Array = PHASE_SHOTS.get(ph, PHASE_SHOTS[""])
	for rd: Dictionary in rigs:
		var c: Dictionary = a.cams[int(rd.i)]
		if not c.has("to") and str(c.shot) in want:
			pool.append(int(rd.i))
			if ph == "show" and str(c.shot) in ["piano", "hands", "q_k", "q_all"]:
				pool.append(int(rd.i))
	var cand: Array = []
	for s: int in pool:
		if s != a.pgm:
			cand.append(s)
	if cand.is_empty():
		_dir_t = 1.0
		return
	var pick: int = cand[randi() % cand.size()]
	a.preview(pick)
	if ph in ["show", "dim", "doors", "call"] and randf() < 0.55:
		a.rate = 1.0 if ph == "show" else 2.0
		a.auto()
	else:
		a.cut()
	_press_paw(pick)
	match ph:
		"show":
			_dir_t = randf_range(6.0, 10.0)
		"bow":
			_dir_t = randf_range(3.0, 5.0)
		"", "out":
			_dir_t = randf_range(14.0, 22.0)
		_:
			_dir_t = randf_range(7.0, 12.0)


## 부조종실 직원: 서쪽 의자에 앉아 스위처를 다룬다 (오토 모드일 때 화면을 바꿀 때마다 손을 뻗는다)
func _staff() -> void:
	var y0 := M
	staff = Node3D.new()
	add_child(staff)
	var who := {"id": "crew_booth", "set": "staff", "base": "chick", "s": 1.0, "c": Color("#ffd75a"), "c2": Color("#fff4cf")}
	var pm: ArrayMesh = Plush.mesh(who)
	var bb := pm.get_aabb()
	var sc := 1.05 / maxf(bb.size.y, 0.01)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.scale = Vector3.ONE * sc
	mi.position.y = -bb.position.y * sc
	staff.add_child(mi)
	var hy := (bb.end.y - bb.size.y * 0.22) * sc - bb.position.y * sc
	var hw := bb.size.x * sc * 0.36
	var hz := (bb.position.z + bb.size.z * 0.5) * sc
	var hs := Mk.mat(Color("#1b1c1f"), 0.45)
	var pts: Array = []
	for s in 9:
		var an := PI * s / 8.0
		pts.append(Vector3(cos(an) * hw * 1.02, hy + sin(an) * hw * 0.95, hz))
	Mk.tube(staff, pts, 0.011, hs)
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(staff, 0.04, 0.03, Vector3(sx * hw * 1.04, hy, hz), hs, Vector3(0, 0, 90), -1.0, 14)
	staff.position = Vector3(-1.1, y0 + 0.47, 14.6 + DESK_DZ)
	staff.rotation.y = FACE
	_paw = Node3D.new()
	add_child(_paw)
	Mk.sph(_paw, 0.055, Vector3.ZERO, Mk.fabric(Color("#ffd75a")), Vector3(1.0, 0.8, 1.2), 12)
	_paw.position = _paw_rest()
	fl._usable("fx:crew:staff", Vector3(0.6, 1.0, 0.6), O + Vector3(-1.1, y0 + 0.9, 14.8 + DESK_DZ))


func _paw_rest() -> Vector3:
	return Vector3(-0.88, M + 0.8, 14.32 + DESK_DZ)


## 스위처 버튼 자리 (auditorium._booth의 sw: 가운데 (-1.3, M + 0.81, 13.7), 8° 기울기)
func _press_paw(src: int) -> void:
	var row := 0
	var kx := -0.62 + mini(src, 12) * 0.095
	_paw_to = Vector3(-1.3 + kx, M + 0.86, 13.7 + DESK_DZ - 0.16 + row * 0.12 + 0.02)
	_paw_t = 0.7


func _tick_staff(dt: float) -> void:
	if staff == null:
		return
	_paw_t = maxf(0.0, _paw_t - dt)
	var rest := _paw_rest()
	if _paw_t > 0.0:
		var k := sin((0.7 - _paw_t) / 0.7 * PI)
		_paw.position = rest.lerp(_paw_to, k)
	else:
		_paw.position = rest + Vector3(0, sin(_t * 1.7) * 0.004, 0)
	# 오토 모드면 앞으로 기대어 모니터와 무대를 번갈아 보고, 아니면 등을 기대고 쉰다
	var want := 0.0
	if auto_dir:
		want = 0.25 * sin(_t * 0.37) + (0.18 if _paw_t > 0.0 else 0.0)
	_look = lerpf(_look, want, 1.0 - exp(-2.5 * dt))
	staff.rotation = Vector3(-0.1 if auto_dir else 0.12, FACE + _look, 0)
	staff.position.z = (14.55 if auto_dir else 14.64) + DESK_DZ


func fx_prompt(id: String) -> String:
	if id == "fx:crew:staff":
		return "부조종실 직원 · " + ("오토 모드 끄기 (직접 하기)" if auto_dir else "오토 모드 켜기 (맡기기)")
	return ""


func fx_use(id: String) -> String:
	if id == "fx:crew:staff":
		set_auto(not auto_dir)
		return "직원: 제가 화면이랑 효과 조명을 알아서 볼게요." if auto_dir else "직원: 이제 직접 하세요. 저는 옆에서 볼게요."
	return ""


## 1.28.0: 기사에게 부탁해 다음 장면을 바로 잡는다 (k: 기사 번호)
func ask_shot(k: int) -> String:
	var rd: Dictionary = rigs[k]
	var i := int(rd.i)
	var c: Dictionary = a.cams[i]
	if i == a.pgm or (a.mix > 0.0 and i == a.pvw):
		return "기사: 지금 나가는 중이라 그대로 잡고 있을게요."
	var pool: Array = rd.jobs
	var key: String = pool[(pool.find(str(c.shot)) + 1) % pool.size()]
	var tg := _target(key)
	c.shot = key
	c.to = a.aim_at(i, tg[0], float(tg[1]))
	c.spd = 1.8
	c.hold = 0.0
	c.next = 20.0
	return "기사: 네, %s 화면으로 잡을게요." % shot_of(i).get_slice(" · ", 1)


# --- 효과 조명 -------------------------------------------------------------------------------------------

## 무대 뒤쪽 바닥의 움직이는 머리 여덟 (빛줄기가 보인다), 뒤에서 비추는 빛 셋, 앞 조명 봉의 번쩍이 둘
func _effects() -> void:
	var r := Node3D.new()
	add_child(r)
	var blk := Mk.mat(Color("#141518"), 0.45, 0.3)
	var grey := Mk.mat(Color("#2b2d31"), 0.4, 0.4)
	for k in 8:
		var x := -5.6 + k * 1.6
		var at := Vector3(x, STAGE, -9.55 if k % 2 == 0 else -4.15)
		Mk.box(r, Vector3(0.38, 0.13, 0.3), at + Vector3(0, 0.065, 0), blk)
		Mk.box(r, Vector3(0.12, 0.03, 0.004), at + Vector3(0, 0.08, 0.151), Mk.glow(Color("#3d8cff"), 1.2))
		var yoke := Node3D.new()
		yoke.position = at + Vector3(0, 0.14, 0)
		add_child(yoke)
		Mk.cyl(yoke, 0.09, 0.03, Vector3(0, 0.015, 0), grey, Vector3.ZERO, -1.0, 16)
		for sx: float in [-1.0, 1.0]:
			Mk.box(yoke, Vector3(0.03, 0.3, 0.08), Vector3(sx * 0.15, 0.16, 0), grey)
		var head := Node3D.new()
		head.position = Vector3(0, 0.25, 0)
		yoke.add_child(head)
		Mk.cyl(head, 0.11, 0.26, Vector3.ZERO, blk, Vector3.ZERO, 0.09, 18)
		var lens := StandardMaterial3D.new()
		lens.emission_enabled = true
		lens.albedo_color = Color("#1a1b1e")
		lens.emission = Color.BLACK
		Mk.cyl(head, 0.085, 0.01, Vector3(0, 0.131, 0), lens, Vector3.ZERO, -1.0, 18)
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.no_depth_test = false
		bm.albedo_color = Color(0, 0, 0, 0)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.75
		cm.bottom_radius = 0.07
		cm.height = 9.0
		cm.radial_segments = 16
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		var beam := MeshInstance3D.new()
		beam.mesh = cm
		beam.material_override = bm
		beam.position = Vector3(0, 0.13 + 4.5, 0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(beam)
		beam.visible = false
		_movers.append({"yoke": yoke, "head": head, "lens": lens, "beam": bm, "bi": beam, "x": x, "k": k})
	Mk.merge(r)
	for k in 3:
		var s := SpotLight3D.new()
		add_child(s)
		s.position = Vector3(-4.0 + k * 4.0, STAGE + 0.4, -9.3)
		s.spot_range = 13.0
		s.spot_angle = 32.0
		s.light_energy = 0.0
		s.visible = false
		s.look_at(O + Vector3(-2.0 + k * 2.0, STAGE + 1.2, -4.5), Vector3.UP)
		_fx_l.append(s)
	# 번쩍이: 앞 조명 봉 (y 8.05, z -5.4)의 빈 자리 x ±3.2
	var sr := Node3D.new()
	add_child(sr)
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(3.2 * sx, 7.9, -5.4)
		Mk.box(sr, Vector3(0.52, 0.14, 0.2), at, blk)
		Mk.box(sr, Vector3(0.04, 0.12, 0.04), at + Vector3(0, 0.12, 0), grey)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("#2a2c30")
		sm.emission_enabled = true
		sm.emission = Color.BLACK
		Mk.box(self, Vector3(0.46, 0.09, 0.006), at + Vector3(0, -0.01, 0.101), sm)
		_strobe_m.append(sm)
	Mk.merge(sr)
	_strobe_l = OmniLight3D.new()
	add_child(_strobe_l)
	_strobe_l.position = Vector3(0, 7.0, -4.2)
	_strobe_l.omni_range = 16.0
	_strobe_l.light_energy = 0.0
	_strobe_l.visible = false


func set_fx(mode: int) -> void:
	fx_mode = clampi(mode, 0, FX_NAMES.size() - 1)
	if fx_mode == 0:
		_fx_off()


func _fx_off() -> void:
	for mv: Dictionary in _movers:
		(mv.beam as StandardMaterial3D).albedo_color = Color(0, 0, 0, 0)
		(mv.bi as MeshInstance3D).visible = false
		(mv.lens as StandardMaterial3D).emission = Color.BLACK
	for s: SpotLight3D in _fx_l:
		s.visible = false
	for m: StandardMaterial3D in _strobe_m:
		m.emission = Color.BLACK
	_strobe_l.visible = false


## 오토 모드: 공연 단계가 바뀌면 효과 조명을 맞춘다 (연주 중엔 천천히 숨쉬기, 인사할 때는 차례로)
func _fx_phase(ph: String) -> void:
	if not auto_dir or _movers.is_empty() or _fx_auto == ph:
		return
	_fx_auto = ph
	match ph:
		"show":
			fx_spd = 0
			set_fx(3)
		"bow":
			fx_spd = 1
			set_fx(1)
		_:
			set_fx(0)


func _fx_color(k: int, t: float) -> Color:
	if fx_mode == 4:
		return Color.from_hsv(fmod(t * 0.08 + k / 8.0, 1.0), 0.85, 1.0)
	if fx_mode == 2:
		return Color(1, 1, 1)
	var cs: Array = _cyc[a.cyc_col][1]
	var c := Color(str(cs[2]))
	return Color.from_hsv(c.h, clampf(c.s * 1.4 + 0.25, 0.0, 1.0), 1.0)


func _tick_fx(dt: float) -> void:
	if _movers.is_empty() or fx_mode == 0:
		return
	var sp: float = [0.5, 1.0, 1.8][fx_spd]
	_fx_t += dt * sp
	var t := _fx_t
	var g := 0.0 if a.bo else float(a.lv.gm)
	var sum := Color(0, 0, 0)
	var strobe := 0.0
	for mv: Dictionary in _movers:
		var k := int(mv.k)
		var lvl := 0.0
		var pan := 0.0
		var tilt := 0.35
		match fx_mode:
			1:  # 차례로: 하나씩 켜지며 지나가고, 머리는 부채꼴로 쓸어 간다
				var ph2 := fposmod(t * 1.6 - k * 0.5, 4.0)
				lvl = clampf(1.0 - absf(ph2 - 0.5) * 1.4, 0.0, 1.0)
				pan = sin(t * 0.9 + k * 0.6) * 0.5
				tilt = 0.45 + sin(t * 1.3 + k) * 0.18
			2:  # 번쩍: 머리는 고정된 부채꼴, 빛은 짧게 번쩍인다 (초당 최대 4번)
				var hz: float = [1.5, 2.5, 4.0][fx_spd]
				var f := fmod(_t * hz, 1.0)
				lvl = 1.0 if f < 0.18 else 0.0
				strobe = lvl
				pan = (k - 3.5) * 0.12
				tilt = 0.5
			3:  # 숨쉬기: 다 같이 천천히 밝아졌다 어두워진다
				lvl = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 1.2))
				pan = sin(t * 0.35 + k * 0.4) * 0.25
				tilt = 0.38 + sin(t * 0.5) * 0.08
			4:  # 색 돌기: 색이 흐르고 머리가 물결처럼
				lvl = 0.85
				pan = sin(t * 0.8 + k * 0.8) * 0.6
				tilt = 0.42 + sin(t * 1.1 + k * 0.8) * 0.22
		lvl *= g
		var col := _fx_color(k, t)
		var yoke: Node3D = mv.yoke
		var head: Node3D = mv.head
		yoke.rotation.y = pan + (float(mv.x) * -0.04)
		head.rotation.x = tilt
		(mv.lens as StandardMaterial3D).emission = col * lvl * 3.0
		(mv.beam as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.16 * lvl)
		(mv.bi as MeshInstance3D).visible = lvl > 0.01
		sum += col * lvl
	sum /= 8.0
	for k2 in _fx_l.size():
		var s: SpotLight3D = _fx_l[k2]
		var e := (sum.r + sum.g + sum.b) / 3.0
		s.visible = e > 0.01
		s.light_color = Color(sum.r, sum.g, sum.b).lightened(0.1) if e > 0.01 else Color.WHITE
		s.light_energy = 14.0 * e
	for m: StandardMaterial3D in _strobe_m:
		m.emission = Color(1, 1, 1) * strobe * g * 6.0
	_strobe_l.visible = strobe * g > 0.01
	_strobe_l.light_energy = 6.0 * strobe * g
