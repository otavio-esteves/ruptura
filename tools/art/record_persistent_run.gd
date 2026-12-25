extends SceneTree
## Controlador real em recorte640×360 a1:1. --fixed-fps 60 -- --capture-fps=60 [--sprint|--backpedal|--reload-review]
var fps: int = 30
var backpedal: bool = false
var reload_review: bool = false
var sprinting: bool = false
var fire_review: bool = false
var leftward: bool = false
var diagonal: bool = false
class Backdrop:
	extends Node2D
	var texture: Texture2D = preload("res://assets/art/reference/office-corridor.png")
	func _draw() -> void:
		draw_rect(Rect2(-500,-200,4000,600),Color("111820"))
		var size: Vector2 = texture.get_size()*0.1875
		for panel: int in range(8): draw_texture_rect(texture,Rect2(Vector2(panel*size.x-500,30.5),size),false)
func _initialize() -> void:
	sprinting = "--sprint" in OS.get_cmdline_user_args()
	backpedal = "--backpedal" in OS.get_cmdline_user_args()
	reload_review = "--reload-review" in OS.get_cmdline_user_args()
	leftward = "--left" in OS.get_cmdline_user_args()
	diagonal = "--diagonal-review" in OS.get_cmdline_user_args()
	fire_review = "--fire-review" in OS.get_cmdline_user_args() or diagonal
	if "--capture-fps=60" in OS.get_cmdline_user_args(): fps = 60
	call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("A gravação requer renderização gráfica.")
		quit(1)
		return
	await process_frame
	await process_frame
	assert(is_equal_approx(root.get_process_delta_time(),1.0/fps),"Use --fixed-fps igual ao FPS da captura")
	var mode: String = "diagonal" if diagonal else ("left" if leftward else ("fire" if fire_review else ("backpedal" if backpedal else ("reload" if reload_review else ("sprint" if sprinting else "jog")))))
	var path: String = "res://reports/persistent-run/"+mode+"-%d/" % fps
	DirAccess.make_dir_recursive_absolute(path)
	load("res://game/core/input_setup.gd").install()
	var actions: Array[String] = ["move_left","move_right","move_aim_left","move_aim_right","aim_up","aim_right","jump","crouch","sprint","dodge","fire","reload"]
	for action: String in actions:
		InputMap.action_erase_events(action)
		Input.action_release(action)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640,360)
	root.size = Vector2i(640,360)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	viewport.add_child(Backdrop.new())
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(1200,150)
	floor_body.collision_layer = 1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(4000,20)
	collision.shape = shape
	floor_body.add_child(collision)
	viewport.add_child(floor_body)
	var player: CharacterBody2D = load("res://game/actor/player/player.tscn").instantiate()
	viewport.add_child(player)
	player.reset_to(Vector2(200,140))
	player.set_process_input(false)
	player.input_device = "gamepad"
	var weapons: Node2D = load("res://game/combat/weapons/weapon_controller.gd").new()
	player.add_child(weapons)
	player.weapon_controller = weapons
	weapons.setup(player)
	var camera := Camera2D.new()
	camera.position = Vector2(200,120)
	camera.zoom = Vector2.ONE*(16.0/3.0)
	viewport.add_child(camera)
	var layer := CanvasLayer.new()
	viewport.add_child(layer)
	var caption := Label.new()
	caption.position = Vector2(20,18)
	caption.text = "RUPTURA · "+mode.to_upper()+" · controlador real / %dFPS" % fps
	caption.add_theme_font_size_override("font_size",18)
	layer.add_child(caption)
	for tick: int in range(8):
		player.set("_has_focus",true)
		await physics_frame
	var movement: String = "move_left" if backpedal or leftward else "move_right"
	Input.action_press(movement)
	if backpedal or reload_review or diagonal:
		player.independent_aim = true
		Input.action_press("aim_right")
		if diagonal: Input.action_press("aim_up")
	else: Input.action_press("move_aim_left" if leftward else "move_aim_right")
	if sprinting: Input.action_press("sprint")
	var frame_count: int = roundi(fps*2.4)
	var start_x: float = player.position.x
	var moving_reload_frames: int = 0
	var samples: Dictionary = {}
	var trace := FileAccess.open(path+"controller.csv",FileAccess.WRITE)
	assert(trace != null)
	trace.store_line("frame,x,y,vx,state,cycle,aim_x,ammo,reloading,fire_pose")
	for frame: int in range(frame_count):
		if frame == roundi(fps*2.0):
			Input.action_release(movement)
			Input.action_release("move_aim_right")
			Input.action_release("move_aim_left")
		if fire_review:
			if frame == roundi(fps*0.4): Input.action_press("fire")
			if frame == roundi(fps*1.4): Input.action_release("fire")
		if reload_review:
			if frame == 0: Input.action_press("fire")
			if frame == roundi(fps*0.4): Input.action_release("fire")
			if frame == roundi(fps*0.6): Input.action_press("reload")
			if frame == roundi(fps*0.7): Input.action_release("reload")
		player.set("_has_focus",true)
		weapons.set("_has_focus",true)
		await process_frame
		camera.position = Vector2(player.position.x,player.position.y-20.0).snapped(Vector2.ONE*0.1875)
		var pose: Dictionary = player.call("_animation_pose")
		var loadout: Dictionary = weapons.snapshot()
		if pose.state == "run":
			var gait = preload("res://game/visuals/reference_run.gd")
			assert(is_equal_approx(float(pose.stride_length),gait.STRIDE), "Stride timer and displayed locomotion mode disagree")
			samples[gait.frame(pose)] = true
		if pose.state == "run" and loadout.reloading: moving_reload_frames += 1
		trace.store_line("%d,%.4f,%.4f,%.4f,%s,%.5f,%.5f,%d,%s,%.4f" % [frame,player.position.x,player.position.y,player.velocity.x,pose.state,pose.cycle,player.aim_direction.x,loadout.ammo,str(loadout.reloading),float(pose.fire_pose)])
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png(path+"frame_%03d.png" % frame)==OK)
	trace.close()
	var displacement: float = player.position.x-start_x
	assert(displacement < -250 if backpedal or leftward else displacement > 250, "Review did not exercise actual movement")
	assert(player.aim_direction.x < -0.95 if leftward else (player.aim_direction.x>0.6 and player.aim_direction.y < -0.6 if diagonal else player.aim_direction.x > 0.95), "Review lost its intended aim")
	assert(absf(player.velocity.x) < 0.1, "Review did not include the stop transition")
	if reload_review: assert(moving_reload_frames > fps/2 and weapons.snapshot().ammo == 12, "Moving reload did not complete under real controller input")
	for action: String in actions: Input.action_release(action)
	print("CONTROLLER_REVIEW displacement=",displacement," samples=",samples.size()," moving_reload_frames=",moving_reload_frames)
	print("LOCOMOTION_CAPTURE frames=",frame_count," fps=",fps," seconds=",float(frame_count)/fps," sprint=",sprinting," path=",ProjectSettings.globalize_path(path))
	quit()
