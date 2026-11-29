extends Node
## Coins, collection and settings. Saved to user://save.json.

signal changed

const MAX_COINS := 10
const REGEN := 30.0
const LAMPS := 5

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


func defaults() -> Dictionary:
	return {"v": 1, "coins": MAX_COINS, "coin_t": now(), "owned": {}, "plays": 0, "wins": 0, "miss": 0, "sound": true, "sens": 1}


func _num(v: Variant, def: float) -> float:
	if v is float or v is int:
		return float(v)
	return def


func load_data() -> void:
	data = defaults()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if j is Dictionary:
				var d: Dictionary = j
				data.coins = clampi(int(_num(d.get("coins"), MAX_COINS)), 0, MAX_COINS)
				data.coin_t = _num(d.get("coin_t"), now())
				data.plays = maxi(0, int(_num(d.get("plays"), 0)))
				data.wins = maxi(0, int(_num(d.get("wins"), 0)))
				data.miss = clampi(int(_num(d.get("miss"), 0)), 0, LAMPS)
				data.sound = bool(d.get("sound", true))
				data.sens = clampi(int(_num(d.get("sens"), 1)), 0, 2)
				var o: Variant = d.get("owned", {})
				if o is Dictionary:
					for k in (o as Dictionary):
						if k is String and Plush.has_id(k):
							data.owned[k] = clampi(int(_num(o[k], 0)), 0, 99999)
	tick()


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


func reset() -> void:
	var keep_sound: bool = data.get("sound", true)
	var keep_sens: int = int(data.get("sens", 1))
	data = defaults()
	data.sound = keep_sound
	data.sens = keep_sens
	save()
	changed.emit()


func _process(delta: float) -> void:
	_tick_t += delta
	if _tick_t >= 1.0:
		_tick_t = 0.0
		tick()


## Adds the coins that grew back while time passed.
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
	if int(data.coins) >= MAX_COINS:
		data.coin_t = now()
	data.coins = int(data.coins) - 1
	data.plays = int(data.plays) + 1
	save()
	changed.emit()
	return true


func add_win(id: String) -> void:
	data.owned[id] = int(data.owned.get(id, 0)) + 1
	data.wins = int(data.wins) + 1
	data.miss = 0
	save()
	changed.emit()


func add_miss() -> void:
	data.miss = mini(LAMPS, int(data.miss) + 1)
	save()
	changed.emit()


func clear_miss() -> void:
	data.miss = 0
	save()
	changed.emit()


func kinds() -> int:
	var n := 0
	for k in data.owned:
		if int(data.owned[k]) > 0:
			n += 1
	return n
