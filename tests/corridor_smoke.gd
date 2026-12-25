extends SceneTree
## Corredor real: física, cinco encontros, objetos, portas e saves isolados.
class TestMain:
	extends "res://game/core/main.gd"
	func _write_probe() -> void: pass
	func _notification(_what: int) -> void: pass

class BlastTarget:
	extends StaticBody2D
	var hits: int = 0
	var damage_received: float = 0.0
	func _ready() -> void:
		collision_layer = 4
		collision_mask = 0
		add_to_group("damageable")
		var shape := RectangleShape2D.new()
		shape.size = Vector2(8,24)
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = Vector2(0,-12)
		add_child(collision)
	func receive_damage(amount: float, _impulse: Vector2, _source: Node = null) -> bool:
		hits += 1
		damage_received += amount
		return true
	func _blast_center() -> Vector2:
		return global_position + Vector2(0,-12)

const PROP_SCENE = preload("res://game/world/interactables/corridor_prop.tscn")
var failures: int = 0
var main: Node

func _initialize() -> void: call_deferred("run")
func run() -> void:
	var directory: String = "user://corridor_tests_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(directory)
	main = TestMain.new()
	main.store.settings_path = directory + "/settings.json"
	main.store.mission_path = directory + "/cinzas.json"
	main.store.checkpoint_path = directory + "/checkpoint.json"
	check(main.store.save_mission({"stage":2,"evidence":false,"completed":false,"boss_defeated":false,"shotgun_unlocked":true,"secrets":[],"deaths":3}),"corridor creates isolated existing mission fixture")
	check(main.store.save_checkpoint(1,false,false),"corridor creates isolated laboratory fixture")
	var before: String = FileAccess.get_file_as_string(main.store.mission_path)
	var lab_before: String = FileAccess.get_file_as_string(main.store.checkpoint_path)
	root.add_child(main)
	await process_frame
	main.sound_bank.volume = 0.0
	check(main.play_button.text.to_lower().contains("corredor"),"corridor remains accessible from first menu button")
	main.call("_open_corridor")
	await frames(8)
	check(main.mission_mode == "corridor" and main.player != null,"menu opens playable extended corridor")
	check(main.camera.zoom.x > 2.0,"corridor retains its close presentation camera")
	check(main.arena.world_bounds.size.x == 2036.25 and main.arena.world_bounds.size.x == 407.25 * 5.0,"corridor length is exactly five times the original")
	check(main.arena.navigation_links.is_empty(),"corridor remains an authored horizontal route")
	check(main.arena.gates.size() == 5 and main.director.encounter_count() == 5,"five access controls correspond to five authored encounters")
	check(main.player.is_on_floor() and absf(main.player.position.y - 620.0) < 0.2,"painted floor agrees with actual foot contact")
	check(FileAccess.get_file_as_string(main.store.mission_path) == before and FileAccess.get_file_as_string(main.store.checkpoint_path) == lab_before,"opening extended corridor preserves mission and laboratory saves")
	main.player.velocity = Vector2(-200,0)
	main.player.position.x = 5
	await frames(4)
	check(main.player.position.x >= 5.0,"corridor west wall blocks actual player body")
	main.call("_retry")
	await frames(8)
	check(main.mission_mode == "corridor" and absf(main.player.position.x - 36.0) < 0.2,"corridor retry restores entrance")
	check(main.director.active_enemies == 0 and not main.director.encounter_started,"retry starts without duplicate guards")
	check(get_nodes_in_group("corridor_gates").size() == 5,"retry replaces all gates without duplicate bodies")
	check(get_nodes_in_group("corridor_remains").is_empty(),"retry starts with a clean cosmetic debris layer")
	await test_objects()
	await test_gate_geometry()
	await test_jump_clearance()
	await test_preview_api(before,lab_before)
	# Um reset completo apaga os objetos transitórios de teste, sem tocar no save.
	main.call("_retry")
	await frames(8)
	var requested: Array[bool] = [false]
	main.director.archive_requested.connect(func() -> void: requested[0] = true)
	for index: int in range(main.director.encounter_count()):
		var layout: Dictionary = main.director.encounter_layout(index)
		main.player.position = Vector2(float(layout.trigger_x)+1,620)
		main.director.call("_physics_process",1.0/60.0)
		var count: int = layout.enemies.size()
		check(main.director.active_enemies == count and count <= 2,"encounter %d starts its authored group with at most two enemies" % (index+1))
		main.director.call("_physics_process",1.0/60.0)
		check(main.director.active_enemies == count,"encounter %d trigger cannot duplicate its actors" % (index+1))
		for enemy: Node in live_enemies():
			enemy.set_physics_process(false)
			check(bool(enemy.get("require_visible_engagement")) and enemy.get("preferred_range_override") == Vector2(72,110),"corridor guard uses visible close-range engagement")
		if index == 0:
			main.player.position = Vector2(float(layout.gate_x)-12.0,620)
			Input.action_press("move_right")
			await frames(8)
			Input.action_release("move_right")
			check(main.player.position.x <= float(layout.gate_x)-7.5,"closed control blocks sprinting past the active encounter")
			main.player.position = Vector2(2019,620)
			Input.action_press("interact")
			main.director.call("_physics_process",1.0/60.0)
			Input.action_release("interact")
			check(not requested[0],"exit cannot bypass an uncleared encounter")
		for enemy: Node in live_enemies(): enemy.receive_damage(1000.0,Vector2.ZERO,main.player)
		check(main.director.stage == index+1 and main.director.active_enemies == 0,"encounter %d clears once and advances in memory" % (index+1))
		check(main.arena.gates[index].is_open,"clearing encounter %d starts physical gate opening" % (index+1))
		check(FileAccess.get_file_as_string(main.store.mission_path) == before,"clearing encounter %d preserves mission checkpoint" % (index+1))
		await frames(26)
		var gate: StaticBody2D = main.arena.gates[index]
		check(gate.open_progress >= 1.0 and gate.get_node("CollisionShape2D").disabled,"opened control finishes retracting and releases its real body")
	check(main.director.objective.contains("E / ↑"),"all five clearances expose the final door interaction")
	check(get_nodes_in_group("destructibles").any(func(prop: Node) -> bool: return not prop.is_dead),"exit does not require destroying scenery or optional cover")
	main.player.position = Vector2(2019,620)
	Input.action_press("interact")
	main.director.call("_physics_process",1.0/60.0)
	await process_frame
	Input.action_release("interact")
	await process_frame
	check(main.mission_mode == "cinzas" and main.director.stage == 2,"final exit resumes existing Cinzas checkpoint")
	check(main.arena.sector_index == 1 and main.director.deaths == 3,"corridor exit retains prior sector and mission statistics")
	check(FileAccess.get_file_as_string(main.store.mission_path) == before,"entering existing mission preserves saved progress")
	main.call("_open_corridor")
	await frames(4)
	main.call("_new_run")
	await frames(4)
	check(main.mission_mode == "corridor" and main.director.stage == 0 and FileAccess.get_file_as_string(main.store.mission_path) == before,"starting corridor again rebuilds all five encounters while preserving mission save")
	check(FileAccess.get_file_as_string(main.store.checkpoint_path) == lab_before,"full extended run never overwrites laboratory progress")
	main.queue_free()
	await process_frame
	await process_frame
	paused = false
	var dir := DirAccess.open(directory)
	for file: String in dir.get_files(): dir.remove(file)
	DirAccess.remove_absolute(directory)
	print("CORRIDOR_SMOKE failures=",failures)
	quit(0 if failures == 0 else 1)

func live_enemies() -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in main.director.get_children():
		if child.is_in_group("enemies") and not child.is_dead: result.append(child)
	return result

func test_preview_api(mission_before: String,lab_before: String) -> void:
	main.call("_retry")
	await frames(8)
	# O congelamento aqui permite verificar a API antes que a física altere o spawn.
	main.director.set_physics_process(false)
	main.player.set_physics_process(false)
	for index: int in range(main.director.encounter_count()):
		var layout: Dictionary = main.director.encounter_layout(index)
		main.director.preview_start_encounter(index)
		check(main.director.stage == index and main.player.position == layout.spawn,"preview %d agrees with public encounter spawn" % (index+1))
		check(live_enemies().size() == layout.enemies.size(),"preview %d replaces previous actors without accumulating encounters" % (index+1))
		for gate_index: int in range(main.arena.gates.size()):
			check(main.arena.gates[gate_index].is_open == (gate_index < index),"preview reconstructs only earlier access clearances")
		# A cópia é independente: ferramentas não podem mudar a definição de jogo.
		layout.enemies.clear()
		check(not main.director.encounter_layout(index).enemies.is_empty(),"preview layout is a deep copy of gameplay encounter")
	check(FileAccess.get_file_as_string(main.store.mission_path) == mission_before and FileAccess.get_file_as_string(main.store.checkpoint_path) == lab_before,"all preview encounters preserve mission and laboratory files")

func test_objects() -> void:
	var debris_before: int = get_nodes_in_group("corridor_remains").size()
	var glass: StaticBody2D = PROP_SCENE.instantiate()
	glass.set("display_kind","glass")
	glass.position = Vector2(100,620)
	main.arena.add_child(glass)
	await frames(3)
	check(ray(Vector2(80,600),Vector2(115,600),8).get("collider") == glass,"foreground glass blocks actual shot ray before destruction")
	check(glass.receive_damage(7,Vector2.RIGHT*20,main.player) and not glass.is_dead,"glass accepts a partial hit without prematurely losing collision")
	check(glass.receive_damage(1,Vector2.RIGHT*20,main.player) and glass.is_dead,"glass shatters at its real health threshold")
	check(get_nodes_in_group("corridor_remains").size() == debris_before + 1,"shattering leaves one persistent cosmetic debris patch")
	glass.receive_damage(100,Vector2.RIGHT,main.player)
	check(get_nodes_in_group("corridor_remains").size() == debris_before + 1,"repeated damage cannot duplicate settled fragments")
	for remains: Node in get_nodes_in_group("corridor_remains"):
		check(not remains is CollisionObject2D and not remains.is_in_group("damageable"),"settled fragments cannot block shots or receive repeated destruction damage")
	await frames(3)
	check(ray(Vector2(80,600),Vector2(115,600),8).is_empty(),"shattered glass no longer blocks shots")
	var cover: StaticBody2D = PROP_SCENE.instantiate()
	cover.set("display_kind","archive")
	cover.position = Vector2(100,620)
	main.arena.add_child(cover)
	await frames(3)
	check(cover.receive_damage(24,Vector2.RIGHT*65,main.player) and not cover.is_dead,"archive cover withstands one pistol hit")
	check(ray(Vector2(80,600),Vector2(115,600),8).get("collider") == cover,"damaged archive cover still supplies real protection")
	var destroyed: Array[int] = [0]
	cover.destroyed.connect(func(_prop: Node) -> void: destroyed[0] += 1)
	cover.receive_damage(24,Vector2.RIGHT*65,main.player)
	check(cover.is_dead and destroyed[0] == 1 and not cover.receive_damage(24,Vector2.ZERO,main.player),"archive destruction emits once and rejects repeated damage")
	await frames(3)
	check(ray(Vector2(80,600),Vector2(115,600),8).is_empty(),"destroyed cover opens a true shot passage")
	var power: StaticBody2D = PROP_SCENE.instantiate()
	power.set("display_kind","power")
	power.position = Vector2(50,620)
	main.arena.add_child(power)
	var protected := BlastTarget.new()
	protected.position = Vector2(85,620)
	main.arena.add_child(protected)
	var exposed := BlastTarget.new()
	exposed.position = Vector2(20,620)
	main.arena.add_child(exposed)
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.position = Vector2(68,600)
	var wall_shape := RectangleShape2D.new()
	wall_shape.size = Vector2(4,40)
	var wall_collision := CollisionShape2D.new()
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	main.arena.add_child(wall)
	await frames(3)
	power.receive_damage(1000,Vector2.ZERO,main.player)
	await frames(4)
	check(exposed.hits == 1 and exposed.damage_received > 0,"backup power explosion damages exposed entity once")
	check(protected.hits == 0,"solid wall protects entity from backup power explosion")
	power.call("_explode")
	check(exposed.hits == 1,"backup power explosion cannot repeat damage")
	var smoking_remains: Node
	for remains: Node in get_nodes_in_group("corridor_remains"):
		if remains.get("debris_kind") == "power": smoking_remains = remains
	check(is_instance_valid(smoking_remains) and smoking_remains.is_processing(),"destroyed power unit starts its short cosmetic smoke plume")
	main.arena.reduced_effects = true
	check(is_instance_valid(smoking_remains) and bool(smoking_remains.get("reduced_effects")) and not smoking_remains.is_processing(),"reduced effects immediately stops existing debris smoke")
	main.arena.reduced_effects = false
	check(is_instance_valid(smoking_remains) and not smoking_remains.is_processing(),"restoring effects cannot resurrect discarded debris smoke")

func test_jump_clearance() -> void:
	main.call("_retry")
	await frames(8)
	var glass: StaticBody2D = PROP_SCENE.instantiate()
	glass.set("display_kind","glass")
	glass.position = Vector2(92,620)
	main.arena.add_child(glass)
	main.player.reset_to(Vector2(60,620))
	await frames(2)
	var minimum_y: float = 620.0
	var crossed: bool = false
	var touched_ceiling: bool = false
	Input.action_press("move_right")
	Input.action_press("jump")
	for tick: int in range(48):
		await frames(1)
		minimum_y = minf(minimum_y,main.player.position.y)
		if main.player.position.x > 102.0 and main.player.position.y < 581.0: crossed = true
		for index: int in range(main.player.get_slide_collision_count()):
			if main.player.get_slide_collision(index).get_normal().y > 0.5: touched_ceiling = true
	Input.action_release("jump")
	Input.action_release("move_right")
	check(touched_ceiling and minimum_y >= main.arena.CEILING_Y+23.5,"authored corridor ceiling stops actual jump before body crosses it")
	check(crossed and main.player.position.x > 120.0,"full jump clears forty-unit foreground glass with margin")

func test_gate_geometry() -> void:
	var gate: StaticBody2D = load("res://game/world/interactables/corridor_gate.gd").new()
	gate.position = Vector2(90,620)
	main.arena.add_child(gate)
	gate.set_open(true)
	gate.set_process(false)
	gate.call("_process",0.2)
	await frames(2)
	check(not ray(Vector2(80,560),Vector2(100,560),1).is_empty(),"half-open gate keeps remaining upper glass solid")
	check(ray(Vector2(80,600),Vector2(100,600),1).is_empty(),"half-open gate exposes its visible lower opening")
	gate.set_open(false,true)
	await frames(2)
	check(not ray(Vector2(80,600),Vector2(100,600),1).is_empty(),"resetting gate restores full physical barrier")
	gate.queue_free()
	await frames(2)

func ray(from: Vector2,to: Vector2,mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from,to,mask)
	return main.arena.get_world_2d().direct_space_state.intersect_ray(query)

func frames(count: int) -> void:
	for index: int in range(count):
		if is_instance_valid(main) and is_instance_valid(main.player): main.player.set("_has_focus",true)
		await physics_frame

func check(condition: bool,message: String) -> void:
	if condition: print("PASS ",message)
	else:
		failures += 1
		push_error(message)
