extends SceneTree
func _initialize() -> void: call_deferred("run")
var player: CharacterBody2D
func block(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position=at
	body.collision_layer=1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size=size
	collision.shape=shape
	body.add_child(collision)
	root.add_child(body)
func ticks(count: int) -> void:
	for i: int in range(count):
		player.set("_has_focus",true)
		await physics_frame
	await process_frame
func run() -> void:
	load("res://game/core/input_setup.gd").install()
	for action: String in ["move_right","move_left","move_aim_right","move_aim_left"]: InputMap.action_erase_events(action)
	block(Vector2(1000,110),Vector2(4000,20))
	player=load("res://game/actor/player/player.tscn").instantiate()
	root.add_child(player)
	player.reset_to(Vector2(200,100))
	player.input_device="gamepad"
	player.set_process_input(false)
	await ticks(8)
	Input.action_press("move_right"); Input.action_press("move_aim_right")
	await ticks(20)
	assert(player.call("_animation_pose").state=="run")
	Input.action_release("move_right"); Input.action_release("move_aim_right")
	await ticks(12)
	assert(is_zero_approx(player.velocity.x))
	player.set("_walk_cycle",0.7)
	Input.action_press("move_right"); Input.action_press("move_aim_right")
	await ticks(1)
	assert(preload("res://game/visuals/reference_run.gd").frame(player.call("_animation_pose"))==0,"Restart inherited a flight pose")
	block(player.position+Vector2(12,-25),Vector2(4,50))
	await ticks(20)
	var phase: float=player.get("_walk_cycle")
	var x: float=player.position.x
	await ticks(8)
	assert(is_equal_approx(phase,float(player.get("_walk_cycle"))) and is_equal_approx(x,player.position.x),"Run kept playing against the wall")
	Input.action_release("move_right"); Input.action_release("move_aim_right")
	Input.action_press("move_left"); Input.action_press("move_aim_left")
	await ticks(2)
	assert(player.call("_animation_pose").facing<0 and player.velocity.x<0)
	for action: String in ["move_right","move_left","move_aim_right","move_aim_left"]: Input.action_release(action)
	print("REFERENCE_RUN_FLOW_OK actual_input=true restart_contact=true wall_phase_frozen=true left_facing=true")
	quit()
