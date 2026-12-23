class_name Updater
extends Node
## Updates the game from inside the game.
## version.json on the download page names the newest version and, for each platform,
## the file to fetch with its size and SHA-256. The file is checked before it is used.
##   Windows: the portable zip; GolmokClaw.exe inside it replaces the running exe
##            (a running exe may be renamed on Windows), then the game starts again.
##   Android: the APK; the system installer opens and updates the app in place.
## Anything else (or anything that goes wrong) falls back to opening the download page.

signal changed

const RELEASES := "https://github.com/EunYool10/GolmokClaw/releases/download/"
const UNKEY := "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\GolmokClaw"

var current := ""
var state := "idle"          # idle, found, downloading, ready, error
var ver := ""
var notes := ""
var file := {}               # {url, sha256, size}
var error := ""
var path := ""
var http: HTTPRequest
## Tests only: a local server ("http://127.0.0.1:…" or the emulator's "http://10.0.2.2:…").
var test_base := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func platform() -> String:
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("windows"):
		return "windows"
	return ""


func can_self_update() -> bool:
	if not file.has("url"):
		return false
	if platform() == "windows":
		return OS.has_feature("template")
	return platform() == "android"


func _allowed(url: String) -> bool:
	if url.begins_with(RELEASES):
		return true
	return test_base != "" and url.begins_with(test_base)


## Reads version.json. Returns true when it names a newer version.
func offer(j: Dictionary) -> bool:
	ver = str(j.get("version", ""))
	notes = str(j.get("notes", ""))
	var files: Variant = j.get("files", {})
	file = {}
	if files is Dictionary and (files as Dictionary).get(platform()) is Dictionary:
		var f: Dictionary = files[platform()]
		var sha := str(f.get("sha256", "")).to_lower()
		if _allowed(str(f.get("url", ""))) and sha.length() == 64 and int(f.get("size", 0)) > 0:
			file = {"url": str(f.url), "sha256": sha, "size": int(f.size)}
	state = "found"
	changed.emit()
	return true


func size_mb() -> String:
	return "%.1fMB" % (float(file.get("size", 0)) / 1048576.0)


var test_got := -1           # 테스트에서 받은 크기를 흉내 낼 때만 씀


func got_bytes() -> int:
	if test_got >= 0:
		return test_got
	if state == "ready":
		return int(file.get("size", 0))
	return http.get_downloaded_bytes() if state == "downloading" and http != null else 0


func progress() -> float:
	if test_got >= 0:
		return clampf(float(test_got) / maxi(1, int(file.get("size", 1))), 0.0, 1.0)
	if state != "downloading" or http == null:
		return 1.0 if state == "ready" else 0.0
	var total := maxi(1, int(file.get("size", 1)))
	return clampf(float(http.get_downloaded_bytes()) / total, 0.0, 1.0)


func _dir() -> String:
	return OS.get_user_data_dir().path_join("update")


func start() -> void:
	if state == "downloading" or not can_self_update():
		return
	DirAccess.make_dir_recursive_absolute(_dir())
	path = _dir().path_join(str(file.url).get_file())
	if FileAccess.file_exists(path) and FileAccess.get_sha256(path) == file.sha256:
		state = "ready"
		changed.emit()
		return
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.use_threads = true
	http.download_file = path
	http.timeout = 0.0
	http.max_redirects = 10
	add_child(http)
	http.request_completed.connect(_on_done)
	var err := http.request(str(file.url))
	if err != OK:
		_fail("내려받기를 시작하지 못했어요")
		return
	state = "downloading"
	error = ""
	changed.emit()


func cancel() -> void:
	if http != null:
		http.cancel_request()
		http.queue_free()
		http = null
	DirAccess.remove_absolute(path)
	state = "found"
	changed.emit()


func _fail(msg: String) -> void:
	error = msg
	state = "error"
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	changed.emit()


func _on_done(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	http.queue_free()
	http = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("인터넷 연결을 확인하고 다시 해 주세요 (%d)" % (code if code != 0 else result))
		return
	if _size(path) != int(file.size):
		_fail("받은 파일 크기가 맞지 않아요")
		return
	if FileAccess.get_sha256(path) != file.sha256:
		_fail("받은 파일이 올바르지 않아요")
		return
	state = "ready"
	changed.emit()


func _size(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return -1
	var n := f.get_length()
	f.close()
	return n


## Uses the downloaded file. Returns "" when the game is about to restart or the installer opened.
func apply(relaunch_args: PackedStringArray = PackedStringArray()) -> String:
	if state != "ready":
		return "아직 다 받지 않았어요"
	if platform() == "android":
		var err := OS.shell_open(path)
		return "" if err == OK else "설치 화면을 열지 못했어요"
	return _swap_windows(relaunch_args)


func _swap_windows(relaunch_args: PackedStringArray) -> String:
	var exe := OS.get_executable_path()
	var dir := exe.get_base_dir()
	var zr := ZIPReader.new()
	if zr.open(path) != OK:
		return "받은 파일을 열지 못했어요"
	var files := zr.get_files()
	var exe_name := ""
	for f in files:
		if f.get_file().to_lower() == "golmokclaw.exe":
			exe_name = f
	if exe_name == "":
		zr.close()
		return "받은 파일에 게임이 없어요"
	var fresh := dir.path_join("GolmokClaw.new.exe")
	var out := FileAccess.open(fresh, FileAccess.WRITE)
	if out == null:
		zr.close()
		return "게임 폴더에 쓸 수 없어요. 내려받기 페이지에서 받아 주세요"
	out.store_buffer(zr.read_file(exe_name))
	out.close()
	# the licence texts that come with the game
	for f in files:
		if f == exe_name or f.ends_with("/"):
			continue
		var o := FileAccess.open(dir.path_join(f.get_file()), FileAccess.WRITE)
		if o != null:
			o.store_buffer(zr.read_file(f))
			o.close()
	zr.close()
	var old := dir.path_join("GolmokClaw.old.exe")
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	if DirAccess.rename_absolute(exe, old) != OK:
		DirAccess.remove_absolute(fresh)
		return "게임 파일을 바꾸지 못했어요"
	if DirAccess.rename_absolute(fresh, exe) != OK:
		DirAccess.rename_absolute(old, exe)
		return "게임 파일을 바꾸지 못했어요"
	if FileAccess.file_exists(dir.path_join("uninstall.exe")):
		OS.execute("reg", ["add", UNKEY, "/v", "DisplayVersion", "/d", ver, "/f"])
	DirAccess.remove_absolute(path)
	OS.create_process(exe, relaunch_args)
	return ""


## On start: remove what an earlier update left behind. Returns true when the old exe is gone (or never was).
func cleanup() -> bool:
	var gone := true
	if platform() == "windows" and OS.has_feature("template"):
		var old := OS.get_executable_path().get_base_dir().path_join("GolmokClaw.old.exe")
		if FileAccess.file_exists(old):
			gone = DirAccess.remove_absolute(old) == OK
	# keep a download that is still newer than this game (the player may install it later)
	var d := DirAccess.open(_dir())
	if d != null:
		var re := RegEx.create_from_string("([0-9]+[.][0-9]+[.][0-9]+)")
		for f in d.get_files():
			var m := re.search(f)
			if m == null or not newer(m.get_string(1), current):
				DirAccess.remove_absolute(_dir().path_join(f))
	return gone


static func newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in 3:
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false
