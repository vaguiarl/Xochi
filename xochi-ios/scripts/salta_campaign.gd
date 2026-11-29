extends RefCounted

const STAGES := ["Salta", "Las corrientes", "Los faroles altos", "El espejo", "Fiesta de Xochi"]
const SCENES := ["res://salta.tscn", "res://corrientes.tscn", "res://faroles.tscn", "res://espejo.tscn", "res://fiesta.tscn"]
const FLOWER_LIMIT_MS := 32_000
static var save_path := "user://salta-campaign-v1.json"
var highest_unlocked := 0
var cleared := false
var flower_best_ms := 0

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
		var completed = record.get("cleared")
		cleared = cleared or (int(index) == SCENES.size() - 1 and completed is bool and completed)
		var best = record.get("flower_best_ms", 0)
		if (best is int or best is float) and best == floor(best) and best > 0 and best <= FLOWER_LIMIT_MS:
			if flower_best_ms == 0 or best < flower_best_ms:
				flower_best_ms = int(best)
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
	if not preload("res://scripts/progress.gd").write_atomic_json(save_path, {"version": 1, "unlocked": highest_unlocked, "cleared": cleared, "flower_best_ms": flower_best_ms}):
		push_warning("Could not save the unlocked canal stages.")
