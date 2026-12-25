extends SceneTree
## Capturas do corredor real, cinco encontros e poses. Perfis temporários isolados.
class ReviewMain:
	extends "res://game/core/main.gd"
	func _write_probe() -> void: pass
	func _notification(_what: int) -> void: pass
class HeroPose:
	extends Node2D
	var pose: Dictionary
	func _draw() -> void:
		preload("res://game/visuals/pixel_actor.gd").draw_actor(self, pose)
const OUT: String = "res://reports/corridor-review/"
var profile: String
var main: Node
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A captura requer renderização gráfica.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	profile = "user://corridor_review_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(profile)
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	main = ReviewMain.new()
	main.pause_on_focus_loss = false
	main.store.settings_path = profile + "/settings.json"
	main.store.mission_path = profile + "/cinzas.json"
	main.store.checkpoint_path = profile + "/checkpoint.json"
	root.add_child(main)
	main.sound_bank.volume = 0.0
	main.call("_open_corridor")
	for action: String in ["move_left","move_right","jump","crouch","dodge","sprint","fire","reload"]:
		InputMap.action_erase_events(action)
		Input.action_release(action)
	main.director.set_physics_process(false)
	main.player.set_process_input(false)
	main.player.input_device = "gamepad"
	main.camera.position_smoothing_enabled = false
	await settle(main.arena.spawn_position)
	await capture("entrance")
	for index: int in range(main.director.encounter_count()):
		main.director.preview_start_encounter(index)
		await settle(main.player.position)
		for enemy: Node in get_nodes_in_group("enemies"):
			enemy.set_physics_process(false)
			if index > 0:
				enemy.receive_damage(12.0, Vector2.ZERO, main.player)
				enemy.set("_hit_flash",0.0)
		if index == 3:
			main.player.receive_damage(43.0,Vector2.ZERO)
			main.player.set("_hurt_flash",0.0)
			main.player.set("_hurt_control_remaining",0.0)
		if index == 4:
			main.settings.reduced_effects = true
			main.call("_apply_live_settings")
		await capture("zone-%02d" % (index+1))
		if index == 2: await capture("middle")
	for index: int in range(main.arena.gates.size()): main.arena.set_gate_open(index,true)
	await settle(Vector2(main.director.encounter_layout(main.director.encounter_count()-1).exit_position) - Vector2(20,0))
	await capture("exit")
	main.queue_free()
	await process_frame
	await process_frame
	paused = false
	var sheet := Node2D.new()
	root.add_child(sheet)
	var states: Array[String] = ["idle","run","crouch","jump","dodge","hurt","dead"]
	for index: int in range(states.size()):
		var actor := HeroPose.new()
		actor.pose = {"kind":"spectre","state":states[index],"cycle":0.35,"facing":1.0,"aim":Vector2.RIGHT,"animation_time":0.4,"movement_speed":220.0 if states[index]=="run" else 0.0,"velocity":Vector2(220,0),"sprint":true,"grounded":states[index] != "jump","stride_length":72.0}
		actor.position = Vector2(85+index*180,245)
		actor.scale = Vector2(4,4)
		sheet.add_child(actor)
	for index: int in range(8):
		var actor := HeroPose.new()
		var aim := Vector2.from_angle(index*TAU/8.0)
		actor.pose = {"kind":"spectre","state":"idle","cycle":0.0,"facing":-1.0 if aim.x<0 else 1.0,"aim":aim,"animation_time":0.4}
		actor.position = Vector2(75+index*160,465)
		actor.scale = Vector2(4,4)
		sheet.add_child(actor)
	for index: int in range(5):
		var actor := HeroPose.new()
		actor.pose = {"kind":"spectre","state":["idle","idle","idle","crouch","run"][index],"cycle":0.25,"facing":1.0,"aim":Vector2.RIGHT,"action":"reload","action_progress":[0.1,0.4,0.7,0.4,0.7][index],"animation_time":0.5,"movement_speed":150.0 if index==4 else 0.0,"velocity":Vector2(150,0),"stride_length":56.0}
		actor.position = Vector2(110+index*250,705)
		actor.scale = Vector2(4,4)
		sheet.add_child(actor)
	await capture("hero-poses")
	for actor: HeroPose in sheet.get_children():
		actor.pose["weapon"] = "shotgun"
		actor.queue_redraw()
	await capture("hero-shotgun-poses")
	sheet.queue_free()
	await process_frame
	await process_frame # Flush chained deferred cleanup before shutting down the fixture.
	cleanup()
	quit()
func settle(at: Vector2) -> void:
	main.player.set_physics_process(true)
	main.player.position = at
	main.player.velocity = Vector2.ZERO
	main.player.aim_direction = Vector2.RIGHT
	for tick: int in range(10):
		main.player.set("_has_focus",true)
		await physics_frame
	main.player.set_physics_process(false)
	main.player.set("_land_remaining",0.0)
	main.player.set("_idle_cycle",0.0)
	main.player.queue_redraw()
	main.camera.reset_smoothing()
func capture(title: String) -> void:
	for tick: int in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var path: String = OUT+title+".png"
	assert(root.get_texture().get_image().save_png(path)==OK)
	print("CORRIDOR_REVIEW=",ProjectSettings.globalize_path(path))
func cleanup() -> void:
	var directory := DirAccess.open(profile)
	for filename: String in directory.get_files(): directory.remove(filename)
	DirAccess.remove_absolute(profile)
