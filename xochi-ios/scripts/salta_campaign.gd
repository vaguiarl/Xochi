extends RefCounted

const STAGES := ["Salta", "Las corrientes", "Los faroles altos", "El espejo", "Fiesta de Xochi"]
const SCENES := ["res://salta.tscn", "res://corrientes.tscn", "res://faroles.tscn", "res://espejo.tscn", "res://fiesta.tscn"]
static var save_path := "user://salta-campaign-v1.json"
var highest_unlocked := 0
var cleared := false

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
		return

func complete(index: int) -> void:
	read_save()
	var unlocked := mini(index + 1, SCENES.size() - 1)
	var at_end := index == SCENES.size() - 1
	if highest_unlocked >= unlocked and (not at_end or cleared): return
	highest_unlocked = maxi(highest_unlocked, unlocked)
	cleared = cleared or at_end
	if not preload("res://scripts/progress.gd").write_atomic_json(save_path, {"version": 1, "unlocked": highest_unlocked, "cleared": cleared}):
		push_warning("Could not save the unlocked canal stages.")
