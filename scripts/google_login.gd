class_name GoogleLogin
extends Node
## Google sign-in through the browser. The game listens on 127.0.0.1, the page
## (docs/login.html) signs in with Google and sends the ID token back here, and the token is
## checked with Google before its e-mail address is trusted.

signal finished(ok: bool, email: String, err: String)

const PAGE := "https://eunyool10.github.io/GolmokClaw/login.html"
## Public web key of the Firebase project that signs players in (the page has it too).
const API_KEY := "AIzaSyBimoVJqLWAE8o_QkvV-vmI0_ns17qwq5A"
const LOOKUP := "https://identitytoolkit.googleapis.com/v1/accounts:lookup?key="
const PORTS := [47811, 47833, 47857, 48203, 48471, 49155, 49377, 50511]
## 기다리는 시간. 휴대폰에서 게임이 뒤에 가 있던 시간도 세도록 실제 시각으로 잰다 (1.24.1).
const WAIT := 600.0
## 1.24.1: 로그인 페이지가 로그인 정보를 이 로그인에서만 쓰는 열쇠로 잠가 같이 놀기 서버에 잠깐 맡기고,
## 게임이 찾아간다. 브라우저가 게임으로 바로 넘기지 못하거나, 휴대폰이 그사이 게임을 꺼 버려도 로그인이 이어진다.
## 열쇠(_state)는 게임과 로그인 페이지만 알고, 서버에는 열쇠에서 만든 해시(자리 이름)와 잠근 글만 간다.
const RELAY := "https://golmok-claw-net.onrender.com/login/"
## 긴급 수정이라 1.24.1을 낸 날(2026-12-23 0시, 한국 시각)부터 바로 쓴다 (개인정보 처리방침에 적음).
const RELAY_FROM := 1797951600.0
const POLL := 2.0

var busy := false
var port := 0
## Tests: do not open the browser.
var no_browser := false
## Tests: another server, and the server way before RELAY_FROM.
var relay_url := RELAY
static var force_relay := false
## From the last sign-in: the account's id and the token that keeps it signed in.
var last_uid := ""
var last_rt := ""
var _server: TCPServer
var _state := ""
var _peers: Array = []
var _until := 0.0
var _poll := 0.0
var _poll_http: HTTPRequest


static func relay_on() -> bool:
	return force_relay or Time.get_unix_time_from_system() >= RELAY_FROM


## Opens the sign-in page. False when no local port could be used.
## agree: 이번 로그인에서 동의를 마쳤는지 (게임이 꺼졌다 켜져도 이어 가려고 같이 적어 둔다)
func start(agree := false) -> bool:
	cancel()
	_server = TCPServer.new()
	port = 0
	for p in PORTS:
		if _server.listen(p, "127.0.0.1") == OK:
			port = p
			break
	if port == 0:
		_server = null
		# 1.28.0: 이 컴퓨터의 포트를 하나도 못 쓰면 서버로만 넘겨받는다
		if not relay_on():
			return false
	_state = Crypto.new().generate_random_bytes(16).hex_encode()
	busy = true
	_until = Time.get_unix_time_from_system() + WAIT
	_poll = POLL
	Save.data.login_wait = {"s": _state, "u": _until, "a": agree}
	Save.save()
	if not no_browser:
		reopen()
	return true


## 게임이 꺼졌다 켜졌을 때: 적어 둔 로그인을 서버에서 이어서 찾는다. 시간이 지났거나 쓸 수 없으면 false.
func resume(state: String, until: float) -> bool:
	if not relay_on() or until <= Time.get_unix_time_from_system() or not RegEx.create_from_string("^[0-9a-f]{32}$").search(state):
		return false
	cancel(false)
	port = 0
	_state = state
	_until = until
	_poll = 0.0
	busy = true
	return true


## r=1: 이 게임은 서버에 맡긴 로그인을 찾아갈 수 있다 (예전 게임은 바로 넘기는 길만 쓴다).
func page_url() -> String:
	return PAGE + "#p=%d&s=%s&r=1" % [port if port > 0 else int(PORTS[0]), _state]


func reopen() -> void:
	if busy and _state != "":
		OS.shell_open(page_url())


func state() -> String:
	return _state


## forget: 적어 둔 기다리는 로그인도 지운다
func cancel(forget := true) -> void:
	busy = false
	if _poll_http != null:
		_poll_http.queue_free()
		_poll_http = null
	if forget and not (Save.data.get("login_wait", {}) as Dictionary).is_empty():
		Save.data.login_wait = {}
		Save.save()
	for pr in _peers:
		(pr[0] as StreamPeerTCP).disconnect_from_host()
	_peers.clear()
	if _server != null:
		_server.stop()
		_server = null


## 메뉴에서 로그인할 때는 게임이 멈춰 있다. 그동안에도 브라우저의 대답을 받아야 한다 (1.19.0 수정).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(dt: float) -> void:
	if not busy:
		return
	if Time.get_unix_time_from_system() > _until:
		cancel()
		finished.emit(false, "", "로그인 시간이 지났어요. 다시 해 주세요")
		return
	_poll -= dt
	if _poll <= 0.0 and _poll_http == null and relay_on():
		_poll = POLL
		_poll_relay()
	if _server == null:
		return
	while _server.is_connection_available():
		_peers.append([_server.take_connection(), PackedByteArray(), 0.0])
	for pr in _peers.duplicate():
		var c: StreamPeerTCP = pr[0]
		c.poll()
		pr[2] = float(pr[2]) + dt
		if c.get_status() != StreamPeerTCP.STATUS_CONNECTED or float(pr[2]) > 15.0:
			c.disconnect_from_host()
			_peers.erase(pr)
			continue
		var n := c.get_available_bytes()
		if n > 0:
			var got: Array = c.get_partial_data(n)
			if int(got[0]) == OK:
				pr[1] = (pr[1] as PackedByteArray) + (got[1] as PackedByteArray)
		var buf: PackedByteArray = pr[1]
		if buf.size() > 16384:
			_peers.erase(pr)
			_reply(c, 400, "")
			continue
		var text := buf.get_string_from_ascii()
		if text.contains("\r\n\r\n") or text.contains("\n\n"):
			_peers.erase(pr)
			_handle(c, text.get_slice("\n", 0).strip_edges())
			if _server == null:
				return


## Request line: GET /cb?s=<state>&t=<ID token> HTTP/1.1
func _handle(c: StreamPeerTCP, line: String) -> void:
	var parts := line.split(" ")
	if parts.size() < 2 or parts[0] != "GET" or not parts[1].begins_with("/cb?"):
		_reply(c, 404, "")
		return
	var q := {}
	for kv in parts[1].substr(4).split("&"):
		var i := kv.find("=")
		if i > 0:
			q[kv.substr(0, i)] = kv.substr(i + 1).uri_decode()
	if _state == "" or str(q.get("s", "")) != _state:
		_reply(c, 403, "로그인 요청이 맞지 않아요. 게임에서 로그인 버튼을 다시 눌러 주세요.")
		return
	var token := str(q.get("t", ""))
	var rt := str(q.get("r", ""))
	if token.length() < 100 or token.length() > 4096 or rt.length() > 4096:
		_reply(c, 400, "로그인 정보를 받지 못했어요. 게임에서 다시 해 주세요.")
		return
	_reply(c, 200, "로그인했어요. 이 창을 닫고 게임으로 돌아가세요.")
	var slot := _slot()
	cancel()
	_drain(slot)
	_verify(token, rt)


func _slot() -> String:
	return ("golmok-login-slot:" + _state).sha256_text()


func _poll_relay() -> void:
	_poll_http = HTTPRequest.new()
	_poll_http.timeout = 10.0
	add_child(_poll_http)
	_poll_http.request_completed.connect(_on_poll)
	if _poll_http.request(relay_url + _slot()) != OK:
		_poll_http.queue_free()
		_poll_http = null


func _on_poll(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if _poll_http != null:
		_poll_http.queue_free()
		_poll_http = null
	if not busy or result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var got := open_handoff(body.get_string_from_ascii(), _state)
	if got.is_empty():
		return
	cancel()
	_verify(str(got.t), str(got.get("r", "")))


## 바로 넘겨받았을 때: 페이지가 서버에도 맡겼을 수 있으니 찾아가서 지운다 (조금 늦게 맡겨지는 경우를 위해 한 번 더).
func _drain(slot: String) -> void:
	if not relay_on():
		return
	_drain_once(slot)
	get_tree().create_timer(6.0, true, false, true).timeout.connect(_drain_once.bind(slot))


func _drain_once(slot: String) -> void:
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	h.request_completed.connect(func(_r: int, _c: int, _hh: PackedStringArray, _b: PackedByteArray) -> void: h.queue_free())
	if h.request(relay_url + slot) != OK:
		h.queue_free()


## 서버에 맡겨 둔 글을 연다: base64(iv 16 + AES-256-CBC 암호문 + HMAC-SHA256 32). 열쇠가 다르거나 고쳐진 글이면 {}.
static func open_handoff(msg: String, state: String) -> Dictionary:
	var raw := Marshalls.base64_to_raw(msg.strip_edges())
	if raw.size() < 64 or (raw.size() - 48) % 16 != 0:
		return {}
	var c := Crypto.new()
	var signed := raw.slice(0, raw.size() - 32)
	var tag := c.hmac_digest(HashingContext.HASH_SHA256, ("golmok-login-mac:" + state).sha256_buffer(), signed)
	if not c.constant_time_compare(tag, raw.slice(raw.size() - 32)):
		return {}
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, ("golmok-login-enc:" + state).sha256_buffer(), raw.slice(0, 16)) != OK:
		return {}
	var pt := aes.update(raw.slice(16, raw.size() - 32))
	aes.finish()
	if pt.is_empty():
		return {}
	var pad := int(pt[pt.size() - 1])
	if pad < 1 or pad > 16 or pad > pt.size():
		return {}
	var j: Variant = JSON.parse_string(pt.slice(0, pt.size() - pad).get_string_from_utf8())
	if j is Dictionary and str((j as Dictionary).get("t", "")).length() >= 100 and str((j as Dictionary).get("t", "")).length() <= 4096 and str((j as Dictionary).get("r", "")).length() <= 4096:
		return j
	return {}


func _reply(c: StreamPeerTCP, code: int, msg: String) -> void:
	var status: String = {200: "OK", 400: "Bad Request", 403: "Forbidden", 404: "Not Found"}.get(code, "OK")
	var body := ("<!doctype html><html lang=ko><meta charset=utf-8><meta name=viewport content=\"width=device-width\"><title>골목 뽑기방</title>"
		+ "<body style=\"margin:0;background:#f4efe3;color:#2b2723;font:17px/1.6 sans-serif\"><main style=\"max-width:440px;margin:0 auto;padding:56px 22px\">"
		+ "<p style=\"color:#c8323d;font-weight:700;font-size:14px;margin:0\">골목 뽑기방</p><p>%s</p></main>%s</body></html>" % [msg, "<script>setTimeout(function(){window.close()},900)</script>" if code == 200 else ""]).to_utf8_buffer()
	var head := ("HTTP/1.1 %d %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [code, status, body.size()]).to_utf8_buffer()
	c.put_data(head + body)
	c.disconnect_from_host()


## Asks Google whose token this is; only a verified e-mail is used.
func _verify(token: String, rt := "") -> void:
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var j: Variant = JSON.parse_string(body.get_string_from_utf8())
			if j is Dictionary and (j as Dictionary).get("users") is Array and not ((j as Dictionary).users as Array).is_empty():
				var u: Dictionary = (j as Dictionary).users[0]
				var email := str(u.get("email", "")).strip_edges().to_lower()
				var uid := str(u.get("localId", ""))
				if email != "" and bool(u.get("emailVerified", false)):
					last_uid = uid if RegEx.create_from_string("^[A-Za-z0-9]{1,128}$").search(uid) != null else ""
					last_rt = rt if last_uid != "" else ""
					finished.emit(true, email, "")
					return
		finished.emit(false, "", "Google 로그인을 확인하지 못했어요. 다시 해 주세요" if result == HTTPRequest.RESULT_SUCCESS else "Google 로그인을 확인하지 못했어요. 인터넷 연결을 확인하고 다시 해 주세요"))
	var err := http.request(LOOKUP + API_KEY, ["Content-Type: application/json", "Referer: https://eunyool10.github.io/"], HTTPClient.METHOD_POST, JSON.stringify({"idToken": token}))
	if err != OK:
		http.queue_free()
		finished.emit(false, "", "Google 로그인을 확인하지 못했어요")
