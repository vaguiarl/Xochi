extends RefCounted

const STAGES := ["Salta", "Las corrientes", "Los faroles altos", "El espejo", "Fiesta de Xochi"]
const SCENES := ["res://salta.tscn", "res://corrientes.tscn", "res://faroles.tscn", "res://espejo.tscn", "res://fiesta.tscn"]
const DELIVERY_SCENES := ["res://flower_run.tscn", "res://market_canal.tscn", "res://lantern_canal.tscn", "res://trenza_canal.tscn"]
const DELIVERY_TITLES := ["Reparto de flores", "Mercado flotante", "Noche de faroles", "La trenza del canal"]
# Stable delivery IDs keep local records and old stage links valid.
const DELIVERY_ORDER := [0, 3, 1, 2]
const FLOWER_LIMIT_MS := 32_000
static var save_path := "user://salta-campaign-v1.json"
var highest_unlocked := 0
var cleared := false
var flower_best_ms := 0
var other_delivery_bests := {}
var button_controls := false

func next_delivery(index: int) -> int:
	var slot := DELIVERY_ORDER.find(index)
	if slot < 0 or slot + 1 >= DELIVERY_ORDER.size(): return -1
	return DELIVERY_ORDER[slot + 1]

func best_for_delivery(index: int) -> int:
	if index == 0: return flower_best_ms
	return other_delivery_bests.get(DELIVERY_SCENES[index].get_file().get_basename(), 0)

func read_save() -> void:
	for path: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path): continue
		var reader := JSON.new()
		if reader.parse(FileAccess.get_file_as_string(path)) != OK: continue
		var record = reader.data
		if not record is Dictionary or record.get("version") != 1: continue
		var index = record.get("unlocked")
		if not (index is int or index is float) or index != floor(index) or index < 0 or index >= SCENES.size(): continue
		highest_unlocked = maxi(highest_unlocked, int(index))
		var buttons = record.get("button_controls", false)
		button_controls = buttons is bool and buttons
		var completed = record.get("cleared")
		cleared = cleared or (int(index) == SCENES.size() - 1 and completed is bool and completed)
		var best = record.get("flower_best_ms", 0)
		if (best is int or best is float) and best == floor(best) and best > 0 and best <= FLOWER_LIMIT_MS:
			if flower_best_ms == 0 or best < flower_best_ms:
				flower_best_ms = int(best)
		var others = record.get("delivery_bests", {})
		if others is Dictionary:
			for i in range(1, DELIVERY_SCENES.size()):
				var key: String = DELIVERY_SCENES[i].get_file().get_basename()
				var ms = others.get(key, 0)
				if (ms is int or ms is float) and ms > 0 and ms == floor(ms) and (best_for_delivery(i) == 0 or ms < best_for_delivery(i)):
					other_delivery_bests[key] = int(ms)
		return

func complete(index: int, flower_time_ms := 0) -> void:
	read_save()
	var unlocked := mini(index + 1, SCENES.size() - 1)
	var at_end := index == SCENES.size() - 1
	var personal_best := index == 0 and flower_time_ms > 0 and flower_time_ms <= FLOWER_LIMIT_MS \
			and (flower_best_ms == 0 or flower_time_ms < flower_best_ms)
	if highest_unlocked >= unlocked and (not at_end or cleared) and not personal_best: return
	if personal_best: flower_best_ms = flower_time_ms
	highest_unlocked = maxi(highest_unlocked, unlocked)
	cleared = cleared or at_end
	_write_save()

func complete_delivery(index: int, time_ms: int) -> void:
	if index < 0 or index >= DELIVERY_SCENES.size() or time_ms <= 0: return
	if index == 0:
		complete(0, time_ms)
		return
	read_save()
	var previous := best_for_delivery(index)
	if previous > 0 and previous <= time_ms: return
	other_delivery_bests[DELIVERY_SCENES[index].get_file().get_basename()] = time_ms
	_write_save()

func set_button_controls(enabled: bool) -> void:
	read_save()
	button_controls = enabled
	_write_save()

func _write_save() -> void:
	if not preload("res://scripts/progress.gd").write_atomic_json(save_path, {
			"version": 1, "unlocked": highest_unlocked, "cleared": cleared,
			"flower_best_ms": flower_best_ms, "delivery_bests": other_delivery_bests,
			"button_controls": button_controls}):
		push_warning("Could not save canal progress.")
