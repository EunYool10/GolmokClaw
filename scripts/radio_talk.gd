class_name RadioTalk
extends RefCounted
## 1.17.0: 무전기에 적은 말에 상황실이 대답한다. 내선 전화의 Talk을 그대로 쓰고 (상황실 = 0번), 대답은
## 전화 대신 무전으로 나간다: 운영진 곰(남자)과 운영진 토끼(여자)가 번갈아 받는다.
## Talk이 쓰는 것만 Tel처럼 갖고 있다: other, me, log, fl, out_calls, answer(), come().

## 무전에서는 이렇게 말한다 (같은 뜻의 전화 대답 → 무전 대답)
const SWAP := {"tel_c_thx_0": "r_thx", "tel_c_bored_0": "r_bored", "tel_c_scared_0": "r_scared", "tel_c_love_0": "r_love",
	"tel_c_hello_0": "r_who", "tel_hi_0": "r_who", "tel_bye_0": "r_bye"}

var other := 0
var me := 0
var log: Array = []
var fl: Floors
var out_calls := 0
var talk: Talk
var cm: Comms
var main: Node
var _t := -999.0
var _said := ""


func _init(comms: Comms) -> void:
	cm = comms
	main = comms.main
	fl = main.floors
	talk = Talk.new(self)


## 무전으로 들어온 말. who: 대답할 운영진 (0 곰, 1 토끼)
func hear(text: String, who: int) -> void:
	# 지금 있는 층의 전화처럼 (Talk._here가 이 번호로 층을 안다)
	var f := Comms.floor_of(Comms.zone_of((main.player as Node3D).global_position))
	me = [1, 2, 0, 3][f]
	talk.fem = who == 1
	_said = text
	# 오래 지나면 하던 이야기는 잊는다
	if Comms._now() - _t > 60.0:
		talk.begin()
	_t = Comms._now()
	talk.understand(text)


func answer(clip: String, words: String, _hang_up := false, job := Callable()) -> void:
	var k := 1 if talk.fem else 0
	var base := clip
	for key in SWAP:
		if clip.begins_with(key):
			base = ""
			var r: String = SWAP[key]
			var lines: Array = Comms.R_SAY[r]
			var j := randi() % lines.size()
			words = lines[j]
			clip = r + Comms.SUF[j] + ("_f" if k == 1 else "_m")
	if base != "" and k == 1 and Comms.clip("f_" + clip) != null:
		clip = "f_" + clip
	elif base != "" and k == 1 and clip.ends_with("_m"):
		clip = clip.trim_suffix("_m") + "_f"
	var tree := cm.get_tree()
	tree.create_timer(1.8).timeout.connect(func() -> void:
		cm._rd_show(Crew.NAMES[k], words, clip)
		if job.is_valid():
			var note := str(job.call())
			if note != "":
				cm._rd_note("상황실", note))


## 와 달라는 말: 대답한 사람이 걸어온다 (바쁘면 다른 사람). 둘 다 못 오면 그렇게 말한다.
func come(to := Vector3.INF) -> void:
	var cr: Crew = main.get("crew")
	if cr == null:
		return
	if to == Vector3.INF:
		to = (main.player as Node3D).global_position
	if _said != "":
		var pk := cr.pick_in(_said)
		if pk >= 2 and pk < Crew.G0 and cr.send(to, pk) >= 0:
			return
	if cr.send(to, 1 if talk.fem else 0) < 0:
		cm.get_tree().create_timer(4.5).timeout.connect(cm.crew_say.bind(1 if talk.fem else 0, "r_out2"))
