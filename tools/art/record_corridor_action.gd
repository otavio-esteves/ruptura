extends SceneTree
## Revisão gráfica com atores, entrada, armas e objetos reais. Perfil descartável.
## --fixed-fps 60 --script tools/art/record_corridor_action.gd
class ReviewMain:
	extends "res://game/core/main.gd"
	func _write_probe() -> void: pass
	func _notification(_what: int) -> void: pass

const OUT := "res://reports/corridor-action-frames/"
var main: Node
var profile: String
var only_zone: int = -1

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only-zone="): only_zone = clampi(int(argument.get_slice("=",1)),0,4)
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A revisão requer renderização gráfica.")
		quit(1)
		return
	await process_frame
	await process_frame
	if not is_equal_approx(root.get_process_delta_time(), 1.0 / 60.0):
		push_error("Use --fixed-fps 60 para capturar física a60Hz e imagens a12FPS.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	var frames_directory := DirAccess.open(OUT)
	if only_zone <= 0:
		for filename: String in frames_directory.get_files():
			if filename.begins_with("frame_") and filename.ends_with(".png"): frames_directory.remove(filename)
	profile = "user://corridor_action_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(profile)
	root.size = Vector2i(1280,720)
	main = ReviewMain.new()
	main.pause_on_focus_loss = false
	main.store.settings_path = profile+"/settings.json"
	main.store.mission_path = profile+"/cinzas.json"
	main.store.checkpoint_path = profile+"/checkpoint.json"
	root.add_child(main)
	main.sound_bank.volume = 0.0
	main.call("_open_corridor")
	for action: String in ["move_left","move_right","jump","crouch","dodge","sprint","fire","reload","aim_right"]:
		InputMap.action_erase_events(action)
	main.player.set_process_input(false)
	main.player.input_device = "gamepad"
	main.player.independent_aim = true
	Input.action_press("aim_right")
	var capture_index: int = 0
	for zone: int in range(main.director.encounter_count()):
		if only_zone >= 0 and only_zone != zone: continue
		capture_index = zone * 48
		for action: String in ["move_left","move_right","jump","crouch","dodge","sprint","fire","reload"]: Input.action_release(action)
		main.director.preview_start_encounter(zone)
		main.camera.reset_smoothing()
		for tick: int in range(240):
			main.player.set("_has_focus",true)
			main.player.weapon_controller.set("_has_focus",true)
			hold("move_right", tick < 18 or (tick >= 180 and tick < 210))
			hold("move_left", tick >= 150 and tick < 175)
			hold("fire", tick >= 24 and tick < 136 or tick >= 205)
			hold("crouch", tick >= 85 and tick < 120)
			hold("reload", tick >= 140 and tick < 144)
			hold("jump", tick >= 185 and tick < 197)
			hold("dodge", tick >= 158 and tick < 160)
			await process_frame
			assert(not paused and not main.menu.visible, "Action capture interrupted by menu/pause")
			if tick % 5 == 0:
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(OUT+"frame_%03d.png" % capture_index) == OK)
				capture_index += 1
		print("ACTION_ZONE=",zone+1," health=",main.player.health.current_health," living=",main.director.active_enemies)
	for action: String in ["move_left","move_right","jump","crouch","dodge","sprint","fire","reload","aim_right"]: Input.action_release(action)
	main.queue_free()
	await process_frame
	await process_frame
	paused = false
	var directory := DirAccess.open(profile)
	for filename: String in directory.get_files(): directory.remove(filename)
	DirAccess.remove_absolute(profile)
	print("CORRIDOR_ACTION last_frame=",capture_index-1," fps=12 simulation_hz=60 zone=",only_zone)
	quit()

func hold(action: String, pressed: bool) -> void:
	if pressed and not Input.is_action_pressed(action): Input.action_press(action)
	elif not pressed and Input.is_action_pressed(action): Input.action_release(action)
