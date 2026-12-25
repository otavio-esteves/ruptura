extends SceneTree
## Saúde real -> HUD persistente, incluindo reset e desconexão da instância anterior.
class FixtureMain:
	extends "res://game/core/main.gd"
	func _write_probe() -> void: pass
	func _notification(_what: int) -> void: pass
var failures: int = 0
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var path: String = "user://vitals_test_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(path)
	var main := FixtureMain.new()
	main.mission_mode = "laboratory"
	main.store.checkpoint_path = path + "/checkpoint.json"
	main.store.settings_path = path + "/settings.json"
	main.store.mission_path = path + "/cinzas.json"
	root.add_child(main)
	main.sound_bank.volume = 0.0
	main.call("_start")
	await process_frame
	var meter: Control = main.hud.vitals
	check(meter.current == 100.0 and meter.maximum == 100.0 and meter.visible, "protagonist health meter is present at full health")
	main.player.health.invulnerability_remaining = 0.0
	check(main.player.receive_damage(26.0, Vector2.ZERO), "real protagonist accepts HUD fixture damage")
	check(meter.current == 74.0, "health meter immediately follows actual damage")
	check(float(meter.get("_trailing")) > meter.current, "recent damage remains legible as a delayed chip")
	main.player.heal(20.0)
	check(meter.current == 94.0, "health meter follows actual healing")
	meter.call("_process", 1.0)
	check(is_equal_approx(float(meter.get("_trailing")), 94.0), "damage chip settles to real health")
	main.player.health.invulnerability_remaining = 0.0
	main.player.receive_damage(1000.0, Vector2.ZERO)
	check(meter.current == 0.0 and main.player.is_dead, "lethal damage empties protagonist meter")
	var old_health: Node = main.player.health
	main.call("_retry")
	check(main.hud.vitals == meter and meter.current == 100.0, "retry preserves HUD and binds new full-health actor")
	old_health.changed.emit(0.0, 100.0)
	check(meter.current == 100.0, "old actor cannot overwrite health meter after retry")
	main.player.receive_damage(10.0, Vector2.ZERO)
	check(meter.current == 90.0, "new actor still drives meter after reattachment")
	main.call("_open_corridor")
	await process_frame
	check(main.hud.vitals == meter and meter.current == 100.0 and main.hud.visible, "corridor binds the persistent HUD to its actual protagonist")
	main.settings.reduced_effects = true
	main.call("_apply_live_settings")
	check(main.arena.reduced_effects and main.player.reduced_effects, "live reduced effects setting reaches corridor atmosphere and player")
	for prop: Node in get_nodes_in_group("destructibles"):
		check(prop.reduced_effects, "live reduced effects setting reaches interactive corridor object")
	main.player.receive_damage(31.0, Vector2.ZERO)
	check(meter.current == 69.0, "corridor health meter tracks real damage")
	main.queue_free()
	await process_frame
	await process_frame
	paused = false
	var directory := DirAccess.open(path)
	for file: String in directory.get_files(): directory.remove(file)
	DirAccess.remove_absolute(path)
	print("VITALS_SMOKE failures=", failures)
	quit(0 if failures == 0 else 1)
func check(value: bool, message: String) -> void:
	if value: print("PASS ", message)
	else:
		failures += 1
		push_error(message)
