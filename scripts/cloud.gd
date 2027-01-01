class_name Cloud
extends Node
## Keeps the record the same on every device signed in with the same Google account
## (Firestore golmok/{uid} in the sign-in project). The newer record wins, and the
## collection of the other one is merged in, so no plush is lost.

signal pulled
signal state_changed(text: String)

const DOC := "https://firestore.googleapis.com/v1/projects/egggame-eunyool/databases/(default)/documents/golmok/"
const TOKEN := "https://securetoken.googleapis.com/v1/token?key="
const DEBOUNCE := 10.0
const GAP := 30.0

var version := ""
var last := ""
var busy := false
var dirty := false
var _id_token := ""
var _id_until := 0.0
var _wait := 0.0
var _since := 999.0
var _sig := ""
var _applying := false
var _after: Array = []
## 1.28.0: 이번에 온라인 기록을 한 번이라도 확인했는지. 확인하기 전에는 올리지 않는다 (이 기기의 빈 기록이 계정 기록을 덮어쓰지 않게)
var _seen := false
var _retry := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 메뉴를 보는 동안에도 기록을 맞춘다
	_sig = _signature()
	Save.changed.connect(_on_changed)


## Signed in with Google on this device (so the record can be kept in the cloud).
func on() -> bool:
	return str(Save.data.uid) != "" and str(Save.data.rt) != "" and Save.agreed()


func forget() -> void:
	_id_token = ""
	_id_until = 0.0
	dirty = false
	_seen = false
	_retry = 0.0
	last = ""


## Only real progress counts (coins coming back over time do not).
func _signature() -> String:
	var d: Dictionary = Save.data
	var n := 0
	for k in d.owned:
		n += int(d.owned[k])
	return JSON.stringify([d.plays, d.wins, n, (d.first as Dictionary).size(), d.cards, (d.bought as Array).size(), (d.mile as Array).size(),
		(d.opened as Array).size(), (d.gifts_in as Array).size(), d.hour_t, d.day, d.style, d.room, d.card, d.dev, d.complete])


func _on_changed() -> void:
	if _applying:
		return
	var s := _signature()
	if s == _sig:
		return
	_sig = s
	Save.data.t = Save.now()
	Save.save()
	if on():
		dirty = true
		_wait = DEBOUNCE


func _process(dt: float) -> void:
	_since += dt
	# 로그인했는데 아직 온라인 기록을 못 봤으면 (인터넷이 끊긴 때) 30초마다 다시 본다
	if not _seen and not busy and on():
		_retry -= dt
		if _retry <= 0.0:
			pull()
		return
	if dirty and not busy and on():
		_wait -= dt
		if _wait <= 0.0 and _since >= GAP:
			push()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if dirty and on() and not busy:
			push()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if on() and not busy:
			pull()


## Sends what is left, then calls cb (at most a few seconds later).
func flush_then(cb: Callable) -> void:
	if not (dirty and on()):
		cb.call()
		return
	_after.append(cb)
	get_tree().create_timer(4.0).timeout.connect(_run_after)
	if not busy:
		push()


func _run_after() -> void:
	var list := _after.duplicate()
	_after.clear()
	for cb in list:
		(cb as Callable).call()


func _status(text: String) -> void:
	last = text
	state_changed.emit(text)


func _request(url: String, headers: Array, method: int, body: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		http.queue_free()
		var j: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS:
			j = JSON.parse_string(b.get_string_from_utf8())
		done.call(result == HTTPRequest.RESULT_SUCCESS, code, j))
	var ph := PackedStringArray(headers)
	ph.append("Referer: https://eunyool10.github.io/")
	if http.request(url, ph, method, body) != OK:
		http.queue_free()
		done.call(false, 0, null)


## A fresh ID token from the saved sign-in ("" when it could not be had).
func _with_token(cb: Callable) -> void:
	if _id_token != "" and Time.get_unix_time_from_system() < _id_until - 120.0:
		cb.call(_id_token)
		return
	var body := "grant_type=refresh_token&refresh_token=" + str(Save.data.rt).uri_encode()
	_request(TOKEN + GoogleLogin.API_KEY, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, body,
		func(ok: bool, code: int, j: Variant) -> void:
			if ok and code == 200 and j is Dictionary and str((j as Dictionary).get("id_token", "")) != "":
				var d: Dictionary = j
				_id_token = str(d.id_token)
				_id_until = Time.get_unix_time_from_system() + float(str(d.get("expires_in", "3600")))
				var nrt := str(d.get("refresh_token", ""))
				if nrt != "" and nrt != str(Save.data.rt):
					Save.data.rt = nrt
					Save.save()
				cb.call(_id_token)
				return
			if ok and code == 400:
				# the sign-in ended (password change, account removed...): sign in again
				Save.data.uid = ""
				Save.data.rt = ""
				Save.save()
				_status("로그인이 끝났어요. 다시 로그인하면 이어서 동기화해요")
			else:
				_status("동기화하지 못했어요. 인터넷 연결을 확인해 주세요")
			cb.call(""))


## Fetches the cloud record and settles which one to keep.
func pull() -> void:
	if busy or not on():
		return
	busy = true
	_retry = 30.0
	_with_token(func(tok: String) -> void:
		if tok == "":
			busy = false
			return
		_request(DOC + str(Save.data.uid), ["Authorization: Bearer " + tok], HTTPClient.METHOD_GET, "",
			func(ok: bool, code: int, j: Variant) -> void:
				busy = false
				if ok and code == 404:
					_seen = true
					_mine()
					push()
					return
				if not ok or code != 200 or not (j is Dictionary):
					_status("동기화하지 못했어요. 인터넷 연결을 확인해 주세요")
					return
				_seen = true
				var fields: Variant = (j as Dictionary).get("fields")
				var code_s := ""
				if fields is Dictionary and (fields as Dictionary).get("save") is Dictionary:
					code_s = str(((fields as Dictionary).save as Dictionary).get("stringValue", ""))
				var rec := Save.parse_code(code_s)
				if rec.is_empty():
					_mine()
					push()
					return
				_settle(rec)))


## 이제 이 기록은 지금 로그인한 계정의 것이다
func _mine() -> void:
	if str(Save.data.owner) != str(Save.data.uid):
		Save.data.owner = Save.data.uid
		Save.save()


func _settle(rec: Dictionary) -> void:
	# 1.28.0: 이 계정으로 처음 로그인한 기기: 게스트로 켠 시각이 더 늦어도 계정 기록이 바탕이다.
	# 전에는 방금 켠 빈 기록이 더 새것으로 여겨져 계정의 코인 · 판 수 · 이름 · 캐릭터가 적용되지 않았다
	if str(Save.data.owner) != str(Save.data.uid):
		_adopt(rec)
		return
	var cloud_newer := float(rec.get("t", 0.0)) > float(Save.data.t) + 1.0
	var local_newer := float(Save.data.t) > float(rec.get("t", 0.0)) + 1.0
	var res: Array
	if cloud_newer:
		res = merge(rec, Save.data)
	else:
		res = merge(Save.data, rec)
	var m: Dictionary = res[0]
	var extra: bool = res[1]
	if cloud_newer or extra:
		_applying = true
		Save.apply_record(m)
		if extra:
			Save.data.t = Save.now()
			Save.save()
		_applying = false
		_sig = _signature()
		pulled.emit()
	if cloud_newer and not extra:
		_status("다른 기기의 기록을 받아왔어요")
	elif local_newer or extra:
		push()
	else:
		_status("동기화됨")


func _adopt(rec: Dictionary) -> void:
	var m: Dictionary = merge(rec, Save.data)[0]
	for k in ["coins", "plays", "wins", "best", "cards", "days"]:
		m[k] = maxi(int(m.get(k, 0)), int(Save.data.get(k, 0)))
	for k in ["nick", "look"]:
		if str(m.get(k, "")) == "":
			m[k] = Save.data.get(k, "")
	_applying = true
	Save.apply_record(m)
	Save.data.t = Save.now()
	_mine()
	Save.save()
	_applying = false
	_sig = _signature()
	pulled.emit()
	push()


## base plus the collection of other: [record, whether other added anything].
static func merge(base: Dictionary, other: Dictionary) -> Array:
	var d := base.duplicate(true)
	var extra := false
	var oo: Dictionary = other.get("owned", {})
	for id in oo:
		if int(oo[id]) > int(d.owned.get(id, 0)):
			d.owned[id] = int(oo[id])
			extra = true
	var ofd: Variant = other.get("food", {})
	if ofd is Dictionary:
		if not (d.get("food") is Dictionary):
			d["food"] = {}
		for id in (ofd as Dictionary):
			if Food.has(str(id)) and int(ofd[id]) > int(d.food.get(id, 0)):
				d.food[id] = int(ofd[id])
				extra = true
	var og: Variant = other.get("staff_got", {})
	if og is Dictionary:
		if not (d.get("staff_got") is Dictionary):
			d["staff_got"] = {}
		for id in (og as Dictionary):
			if int(og[id]) > int(d.staff_got.get(id, 0)):
				d.staff_got[id] = int(og[id])
				extra = true
	var of: Dictionary = other.get("first", {})
	for id in of:
		if not d.first.has(id):
			d.first[id] = of[id]
	for k in ["done", "mile", "opened", "gifts_in", "bought", "big", "drinks", "food_mile"]:
		var ol: Variant = other.get(k, [])
		if not (d.get(k) is Array):
			d[k] = []
		if ol is Array:
			for v in (ol as Array):
				if not (d[k] as Array).has(v):
					(d[k] as Array).append(v)
					extra = true
	for k in ["punch", "rhythm"]:
		if int(other.get(k, 0)) > int(d.get(k, 0)):
			d[k] = int(other.get(k, 0))
			extra = true
	for k in ["complete", "dev", "free"]:
		if bool(other.get(k, false)) and not bool(d.get(k, false)):
			d[k] = true
			extra = true
	return [d, extra]


## 온라인에 저장된 기록을 지운다 (탈퇴). 끝나면 cb("" 또는 안 된 까닭).
func erase(cb: Callable) -> void:
	if str(Save.data.uid) == "" or str(Save.data.rt) == "":
		cb.call("로그인이 끝나 있어요. 로그아웃한 뒤 다시 로그인하면 지울 수 있어요")
		return
	var left := 100
	while busy and left > 0:
		left -= 1
		await get_tree().create_timer(0.2, true, false, true).timeout
	busy = true
	dirty = false
	_with_token(func(tok: String) -> void:
		if tok == "":
			busy = false
			cb.call("지우지 못했어요. 인터넷 연결을 확인하고 다시 해 주세요")
			return
		_request(DOC + str(Save.data.uid), ["Authorization: Bearer " + tok], HTTPClient.METHOD_DELETE, "",
			func(ok: bool, code: int, _j: Variant) -> void:
				busy = false
				cb.call("" if ok and code in [200, 404] else "지우지 못했어요. 잠시 뒤 다시 해 주세요")))


func push() -> void:
	if busy or not on():
		return
	if not _seen:
		pull()
		return
	busy = true
	dirty = false
	_since = 0.0
	_with_token(func(tok: String) -> void:
		if tok == "":
			busy = false
			dirty = on()
			_wait = 60.0
			_run_after()
			return
		var doc := {"fields": {"save": {"stringValue": Save.export_code()}, "t": {"doubleValue": float(Save.data.t)}, "ver": {"stringValue": version}}}
		_request(DOC + str(Save.data.uid), ["Authorization: Bearer " + tok, "Content-Type: application/json"], HTTPClient.METHOD_PATCH, JSON.stringify(doc),
			func(ok: bool, code: int, _j: Variant) -> void:
				busy = false
				if ok and code == 200:
					_status("동기화됨")
				else:
					dirty = true
					_wait = 60.0
					_status("동기화하지 못했어요. 잠시 뒤 다시 해요")
				_run_after()))
