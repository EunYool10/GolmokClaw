extends Node
## Coins, collection and settings. Saved to user://save.json.

signal changed

const MAX_COINS := 10
const COIN_CAP := 99
const REGEN := 30.0
const LAMPS := 5
const SET_BONUS := 10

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


func mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")


func defaults() -> Dictionary:
	return {
		"v": 2, "coins": MAX_COINS, "coin_t": now(), "owned": {}, "plays": 0, "wins": 0,
		"miss": {"land": 0, "egg": 0, "eggs": 0, "sea": 0}, "done": [], "sens": 1, "bgm": 6, "sfx": 8,
		"full": false, "quality": 0 if mobile() else 2,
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
	var o: Variant = d.get("owned", {})
	if o is Dictionary:
		for k in (o as Dictionary):
			if k is String and Plush.has_id(k):
				data.owned[k] = clampi(int(_num(o[k], 0)), 0, 99999)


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


## Clears the game record but keeps the player's settings.
func reset() -> void:
	var keep := {}
	for k in ["sens", "bgm", "sfx", "full", "quality"]:
		keep[k] = data.get(k)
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


## Returns the set id when this win completes a set for the first time, else "".
func add_win(id: String) -> String:
	data.owned[id] = int(data.owned.get(id, 0)) + 1
	data.wins = int(data.wins) + 1
	var s := Plush.set_of(Plush.by_id(id))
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
