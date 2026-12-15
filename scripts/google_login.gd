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
const WAIT := 300.0

var busy := false
var port := 0
## Tests: do not open the browser.
var no_browser := false
## From the last sign-in: the account's id and the token that keeps it signed in.
var last_uid := ""
var last_rt := ""
var _server: TCPServer
var _state := ""
var _peers: Array = []
var _left := 0.0


## Opens the sign-in page. False when no local port could be used.
func start() -> bool:
	cancel()
	_server = TCPServer.new()
	port = 0
	for p in PORTS:
		if _server.listen(p, "127.0.0.1") == OK:
			port = p
			break
	if port == 0:
		_server = null
		return false
	_state = Crypto.new().generate_random_bytes(16).hex_encode()
	busy = true
	_left = WAIT
	if not no_browser:
		reopen()
	return true


func page_url() -> String:
	return PAGE + "#p=%d&s=%s" % [port, _state]


func reopen() -> void:
	if busy:
		OS.shell_open(page_url())


func state() -> String:
	return _state


func cancel() -> void:
	busy = false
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
	if _server == null:
		return
	_left -= dt
	if _left <= 0.0:
		cancel()
		finished.emit(false, "", "로그인 시간이 지났어요. 다시 해 주세요")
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
	cancel()
	_verify(token, rt)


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
