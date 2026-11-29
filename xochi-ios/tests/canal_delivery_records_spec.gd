extends "res://tests/salta_route_spec.gd"
## A player upgrading from the original timed run can race a different canal
## without losing a personal best or changing their classic stage progress.
const Campaign := preload("res://scripts/salta_campaign.gd")

func run() -> void:
	var old_save := {"version": 1, "unlocked": 3, "cleared": false, "flower_best_ms": 14500}
	if not check(preload("res://scripts/progress.gd").write_atomic_json(Campaign.save_path, old_save), "Seed old delivery record"): return
	var campaign := Campaign.new()
	campaign.read_save()
	if not check(not campaign.button_controls, "Older records open with one-hand controls"): return
	if not check(campaign.best_for_delivery(0) == 14500 and campaign.best_for_delivery(1) == 0 and campaign.best_for_delivery(2) == 0, "Read original Flower Run time"): return
	campaign.complete_delivery(1, 16100)
	campaign.complete_delivery(2, 12850)
	campaign.complete_delivery(1, 15600)
	campaign.complete_delivery(2, 14200)
	campaign.complete_delivery(0, 14930)
	if not check(campaign.best_for_delivery(3) == 0, "Existing records leave the new route unplayed"): return
	campaign.complete_delivery(3, 20750)
	campaign.set_button_controls(true)
	var reopened := Campaign.new()
	reopened.read_save()
	if not check(reopened.button_controls, "A chosen button layout survives relaunch"): return
	if not check(reopened.highest_unlocked == 3 and not reopened.cleared, "Deliveries retain classic progress"): return
	reopened.complete(4)
	reopened.set_button_controls(false)
	var finished := Campaign.new()
	finished.read_save()
	var times := [finished.best_for_delivery(0), finished.best_for_delivery(1), finished.best_for_delivery(2), finished.best_for_delivery(3)]
	if not check(times == [14500, 15600, 12850, 20750] and finished.cleared and not finished.button_controls,
			"Restore one-hand controls and keep four records after the classic finale and relaunch"): return
	print("[CanalDeliveries] PASS old record, faster and slower runs, classic clear and four persisted personal bests.")
	quit()
