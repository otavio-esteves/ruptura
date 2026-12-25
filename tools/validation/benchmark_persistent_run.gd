extends SceneTree
## Carga gráfica curta do corredor real. Imunidade só na fixture mantém dois NPCs ativos.
class BenchmarkMain:
	extends "res://game/core/main.gd"
	func _write_probe() -> void: pass
	func _notification(_what: int) -> void: pass

func _initialize() -> void: call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Benchmark requer renderização gráfica.")
		quit(1)
		return
	var profile: String = "user://corridor_benchmark_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(profile)
	var main := BenchmarkMain.new()
	main.pause_on_focus_loss = false
	main.store.settings_path = profile+"/settings.json"
	main.store.mission_path = profile+"/cinzas.json"
	main.store.checkpoint_path = profile+"/checkpoint.json"
	root.add_child(main)
	main.sound_bank.volume = 0.0
	main.call("_open_corridor")
	main.director.preview_start_encounter(1)
	main.player.set_process_input(false)
	main.player.input_device = "gamepad"
	main.player.independent_aim = true
	for action: String in ["move_left","move_right","fire","reload","aim_right"]: InputMap.action_erase_events(action)
	Input.action_press("aim_right")
	main.overlay.begin_capture(12.0)
	var start: int = Time.get_ticks_msec()
	var cpu_ms: float = 0.0
	var physics_ms: float = 0.0
	var draw_calls: float = 0.0
	var sampled_frames: int = 0
	while main.overlay.collecting:
		await process_frame
		var elapsed: float = float(Time.get_ticks_msec()-start)/1000.0
		if main.overlay.warmup <= 0.0:
			cpu_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			sampled_frames += 1
		main.player.set("_has_focus",true)
		main.player.weapon_controller.set("_has_focus",true)
		main.player.health.invulnerability_remaining = 100.0
		for enemy: Node in get_nodes_in_group("enemies"): enemy.health.invulnerability_remaining = 100.0
		var moving_right: bool = fmod(elapsed,2.0) < 1.0
		Input.action_press("move_right" if moving_right else "move_left")
		Input.action_release("move_left" if moving_right else "move_right")
		if fmod(elapsed,5.0) < 3.0:
			Input.action_release("reload")
			Input.action_press("fire")
		else:
			Input.action_release("fire")
			Input.action_press("reload")
	var version: String = str(ProjectSettings.get_setting("application/config/version"))
	var tag: String = version.get_slice("-",0).replace(".","")
	DirAccess.make_dir_recursive_absolute("res://reports/persistent-run")
	var path: String = "res://reports/persistent-run/performance.csv"
	assert(main.overlay.elapsed >= 12.0 and main.overlay.samples.size() > 1, "Benchmark was interrupted before completing its sampling window")
	var csv := FileAccess.open(path,FileAccess.WRITE)
	assert(csv != null)
	csv.store_line("frame_ms")
	for sample: float in main.overlay.samples: csv.store_line("%.6f" % sample)
	csv.close()
	var metadata := FileAccess.open(path+".json",FileAccess.WRITE)
	metadata.store_string(JSON.stringify({"version":version,"gpu":RenderingServer.get_video_adapter_name(), "display":DisplayServer.get_name(),
		"window":str(DisplayServer.window_get_size()), "max_fps":Engine.max_fps, "enemies":get_nodes_in_group("enemies").size(),
		"cpu_process_ms_mean":cpu_ms/maxi(1,sampled_frames), "physics_ms_mean":physics_ms/maxi(1,sampled_frames),
		"draw_calls_mean":draw_calls/maxi(1,sampled_frames), "fixture_invulnerable":true, "warmup_seconds":2,"sample_seconds":12},"\t"))
	metadata.close()
	print("CORRIDOR_BENCHMARK frames=",main.overlay.samples.size()," enemies=",get_nodes_in_group("enemies").size()," gpu=",RenderingServer.get_video_adapter_name())
	for action: String in ["move_left","move_right","fire","reload","aim_right"]: Input.action_release(action)
	main.queue_free()
	await process_frame
	await process_frame
	paused = false
	var directory := DirAccess.open(profile)
	for filename: String in directory.get_files(): directory.remove(filename)
	DirAccess.remove_absolute(profile)
	await process_frame # Flush chained deferred cleanup before closing the fixture.
	quit()
