extends Node
## Coins, collection and settings. Saved to user://save.json.

signal changed

const MAX_COINS := 10
const COIN_CAP := 99
const REGEN := 30.0
const LAMPS := 5
const SET_BONUS := 10
const DAILY := 5
const DEV_GIFT := 20
## How many kinds you need in your collection to get past each door behind the STAFF door.
const GATES := {"staff": 8, "down": 15, "up": 25, "dev": 40}
const SETTINGS := ["sens", "bgm", "sfx", "full", "quality", "frame"]
const CODE_HEAD := "GOLMOK-"

var path := "user://save.json"
var data: Dictionary = {}
var _tick_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			path = "user://save_test.json"
	load_data()


func now() -> float:
	return Time.get_unix_time_from_system()


## Days since 1970 in local time.
func today() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return floori((now() + bias * 60.0) / 86400.0)


func date_of(day: int) -> String:
	var d := Time.get_date_dict_from_unix_time(day * 86400)
	return "%04d.%02d.%02d" % [d.year, d.month, d.day]


func mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")


func defaults() -> Dictionary:
	var miss := {}
	for k in Plush.SETS:
		miss[k] = 0
	return {
		"v": 3, "coins": MAX_COINS, "coin_t": now(), "owned": {}, "plays": 0, "wins": 0,
		"miss": miss, "done": [], "sens": 1, "bgm": 6, "sfx": 8,
		"full": false, "quality": 0 if mobile() else 2, "frame": 0, "practice": false,
		"first": {}, "stats": {}, "streak": 0, "best": 0, "day": 0, "days": 0, "opened": [], "dev": false,
	}


func _num(v: Variant, def: float) -> float:
	if v is float or v is int:
		return float(v)
	return def


func load_data() -> void:
	Plush.ensure_eggs()
	data = defaults()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if j is Dictionary:
				_read(j)
	tick()


func _read(d: Dictionary) -> void:
	data.coins = clampi(int(_num(d.get("coins"), MAX_COINS)), 0, COIN_CAP)
	data.coin_t = _num(d.get("coin_t"), now())
	data.plays = maxi(0, int(_num(d.get("plays"), 0)))
	data.wins = maxi(0, int(_num(d.get("wins"), 0)))
	var m: Variant = d.get("miss", 0)
	if m is Dictionary:
		for k in Plush.SETS:
			data.miss[k] = clampi(int(_num((m as Dictionary).get(k), 0)), 0, LAMPS)
	else:
		data.miss.land = clampi(int(_num(m, 0)), 0, LAMPS)
	var dn: Variant = d.get("done", [])
	if dn is Array:
		for k in (dn as Array):
			if k is String and Plush.SETS.has(k) and not data.done.has(k):
				data.done.append(k)
	data.sens = clampi(int(_num(d.get("sens"), 1)), 0, 2)
	data.bgm = clampi(int(_num(d.get("bgm"), 6)), 0, 10)
	data.sfx = clampi(int(_num(d.get("sfx"), 8)), 0, 10)
	data.full = bool(d.get("full", false))
	data.quality = clampi(int(_num(d.get("quality"), data.quality)), 0, 2)
	data.frame = clampi(int(_num(d.get("frame"), 0)), 0, 3)
	data.practice = bool(d.get("practice", false))
	var o: Variant = d.get("owned", {})
	if o is Dictionary:
		for k in (o as Dictionary):
			if k is String and Plush.has_id(k):
				data.owned[k] = clampi(int(_num(o[k], 0)), 0, 99999)
	var fs: Variant = d.get("first", {})
	if fs is Dictionary:
		var re := RegEx.create_from_string("^\\d{4}\\.\\d{2}\\.\\d{2}$")
		for k in (fs as Dictionary):
			if k is String and Plush.has_id(k) and fs[k] is String and re.search(str(fs[k])) != null:
				data.first[k] = str(fs[k])
	var st: Variant = d.get("stats", {})
	if st is Dictionary:
		for k in (st as Dictionary):
			var v: Variant = st[k]
			if k is String and Plush.SETS.has(k) and v is Array and (v as Array).size() == 2:
				data.stats[k] = [maxi(0, int(_num(v[0], 0))), maxi(0, int(_num(v[1], 0)))]
	data.streak = maxi(0, int(_num(d.get("streak"), 0)))
	data.best = maxi(int(data.streak), int(_num(d.get("best"), 0)))
	data.day = maxi(0, int(_num(d.get("day"), 0)))
	data.days = maxi(0, int(_num(d.get("days"), 0)))
	var op: Variant = d.get("opened", [])
	if op is Array:
		for k in (op as Array):
			if k is String and GATES.has(k) and not data.opened.has(k):
				data.opened.append(k)
	data.dev = bool(d.get("dev", false))


func save() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(tmp, path)


func _keep_settings() -> Dictionary:
	var keep := {}
	for k in SETTINGS:
		keep[k] = data.get(k)
	return keep


## Clears the game record but keeps the player's settings.
func reset() -> void:
	var keep := _keep_settings()
	data = defaults()
	for k in keep:
		if keep[k] != null:
			data[k] = keep[k]
	save()
	changed.emit()


func _process(delta: float) -> void:
	_tick_t += delta
	if _tick_t >= 1.0:
		_tick_t = 0.0
		tick()


## Adds the coins that grew back while time passed. Bonus coins above 10 are kept.
func tick() -> void:
	var t := now()
	if int(data.coins) >= MAX_COINS:
		data.coin_t = t
		return
	var el: float = t - float(data.coin_t)
	if el < 0.0:
		data.coin_t = t
		return
	var n := int(el / REGEN)
	if n > 0:
		data.coins = mini(MAX_COINS, int(data.coins) + n)
		data.coin_t = float(data.coin_t) + n * REGEN
		if int(data.coins) >= MAX_COINS:
			data.coin_t = t
		save()
		changed.emit()


func next_coin() -> float:
	if int(data.coins) >= MAX_COINS:
		return 0.0
	return maxf(0.0, REGEN - (now() - float(data.coin_t)))


func spend() -> bool:
	tick()
	if int(data.coins) <= 0:
		return false
	if int(data.coins) == MAX_COINS:
		data.coin_t = now()
	data.coins = int(data.coins) - 1
	data.plays = int(data.plays) + 1
	save()
	changed.emit()
	return true


func give_coins(n: int) -> void:
	data.coins = mini(COIN_CAP, int(data.coins) + n)
	save()
	changed.emit()


## The first visit of the day gives a few coins. Returns true when it did.
func daily() -> bool:
	var t := today()
	if int(data.day) == t:
		return false
	data.day = t
	data.days = int(data.days) + 1
	data.coins = mini(COIN_CAP, int(data.coins) + DAILY)
	save()
	changed.emit()
	return true


func _stat(s: String) -> Array:
	if not data.stats.has(s):
		data.stats[s] = [0, 0]
	return data.stats[s]


## One real (not practice) play on a machine of set s has finished.
func add_result(s: String, win: bool) -> void:
	var st := _stat(s)
	st[0] = int(st[0]) + 1
	if win:
		data.streak = int(data.streak) + 1
		data.best = maxi(int(data.best), int(data.streak))
	else:
		data.streak = 0
	save()


## Returns the set id when this win completes a set for the first time, else "".
func add_win(id: String) -> String:
	data.owned[id] = int(data.owned.get(id, 0)) + 1
	data.wins = int(data.wins) + 1
	if not data.first.has(id):
		data.first[id] = date_of(today())
	var s := Plush.set_of(Plush.by_id(id))
	var st := _stat(s)
	st[1] = int(st[1]) + 1
	data.miss[s] = 0
	var done := ""
	if not data.done.has(s) and kinds(s) == Plush.in_set(s).size():
		data.done.append(s)
		data.coins = mini(COIN_CAP, int(data.coins) + SET_BONUS)
		done = s
	save()
	changed.emit()
	return done


func miss(s: String) -> int:
	return int(data.miss.get(s, 0))


func add_miss(s: String) -> void:
	data.miss[s] = mini(LAMPS, miss(s) + 1)
	save()
	changed.emit()


func clear_miss(s: String) -> void:
	data.miss[s] = 0
	save()
	changed.emit()


func kinds(s := "") -> int:
	var n := 0
	for k in data.owned:
		if int(data.owned[k]) > 0 and (s == "" or Plush.set_of(Plush.by_id(k)) == s):
			n += 1
	return n


func gate_open(g: String) -> bool:
	return kinds() >= int(GATES[g])


## Doors that opened since we last looked; each is reported once.
func new_gates() -> Array:
	var out: Array = []
	for g in GATES:
		if gate_open(g) and not data.opened.has(g):
			data.opened.append(g)
			out.append(g)
	if out.size() > 0:
		save()
	return out


# --- duplicates ------------------------------------------------------------------

## [extra plushes, coins they are worth]. A rare one is worth 3 coins, the rest 1.
func dupes() -> Array:
	var n := 0
	var c := 0
	for k in data.owned:
		var extra := int(data.owned[k]) - 1
		if extra > 0:
			n += extra
			c += extra * (3 if Plush.rare(Plush.by_id(k)) else 1)
	return [n, c]


## Trades every duplicate for coins and keeps one of each. Returns [plushes, coins given].
func exchange() -> Array:
	var d := dupes()
	if int(d[0]) <= 0:
		return [0, 0]
	for k in data.owned:
		if int(data.owned[k]) > 1:
			data.owned[k] = 1
	var before := int(data.coins)
	data.coins = mini(COIN_CAP, before + int(d[1]))
	save()
	changed.emit()
	return [d[0], int(data.coins) - before]


# --- moving a record between devices ---------------------------------------------------

func export_code() -> String:
	var d := data.duplicate(true)
	for k in SETTINGS:
		d.erase(k)
	d.erase("practice")
	var raw := JSON.stringify(d).to_utf8_buffer()
	var z := raw.compress(FileAccess.COMPRESSION_GZIP)
	var b := Marshalls.raw_to_base64(z)
	return CODE_HEAD + b + "-" + b.sha256_text().substr(0, 8)


## Reads a code made by export_code. Returns the record it holds, or {} when the code is broken.
func parse_code(code: String) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not c.begins_with(CODE_HEAD):
		return {}
	c = c.substr(CODE_HEAD.length())
	var cut := c.rfind("-")
	if cut <= 0:
		return {}
	var b := c.substr(0, cut)
	if b.sha256_text().substr(0, 8) != c.substr(cut + 1):
		return {}
	var z := Marshalls.base64_to_raw(b)
	if z.is_empty():
		return {}
	var raw := z.decompress_dynamic(4 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return {}
	var j: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not (j is Dictionary):
		return {}
	var keep := data
	data = defaults()
	_read(j)
	var out := data
	data = keep
	return out


## Replaces the record with one read by parse_code, keeping this device's settings.
func apply_record(rec: Dictionary) -> void:
	var keep := _keep_settings()
	data = rec.duplicate(true)
	for k in keep:
		if keep[k] != null:
			data[k] = keep[k]
	data.practice = false
	save()
	changed.emit()
