extends SceneTree
## Dano, morte única e tiro condicionado à cobertura. Executar após importação central.

class TestTarget extends CharacterBody2D:
	var is_dead: bool = false
	var damage_received: float = 0.0

	func receive_damage(amount: float, _impulse: Vector2, _source: Node = null) -> bool:
		if is_dead:
			return false
		damage_received += amount
		return true

var _failures: int = 0
var _deaths: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world: Node2D = Node2D.new()
	root.add_child(world)
	_make_block(world, Vector2(250.0, 110.0), Vector2(600.0, 20.0))
	var victim: TestTarget = TestTarget.new()
	victim.position = Vector2(260.0, 100.0)
	victim.collision_layer = 2
	victim.collision_mask = 0
	var victim_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(12.0, 24.0)
	victim_shape.shape = rectangle
	victim_shape.position.y = -12.0
	victim.add_child(victim_shape)
	world.add_child(victim)
	var scene: PackedScene = load("res://game/actor/enemies/enemy.tscn") as PackedScene
	var enemy: CharacterBody2D = scene.instantiate() as CharacterBody2D
	enemy.position = Vector2(100.0, 100.0)
	enemy.call("configure", "recruit", victim)
	world.add_child(enemy)
	enemy.connect("died", _on_died)
	await _frames(10)
	_check(victim.damage_received == 0.0, "recruit warns before firing")
	var cover: StaticBody2D = _make_block(world, Vector2(180.0, 60.0), Vector2(20.0, 100.0))
	await _frames(90)
	_check(victim.damage_received == 0.0, "new cover cancels prepared attack and blocks shots")
	cover.queue_free()
	await _frames(130)
	_check(victim.damage_received > 0.0, "recruit resumes attacks after cover is removed")
	victim.is_dead = true
	var previous_damage: float = victim.damage_received
	await _frames(100)
	_check(victim.damage_received == previous_damage, "dead target receives no further attacks")
	_check(bool(enemy.call("receive_damage", 10.0, Vector2(140.0, -40.0))), "enemy accepts damage and impulse")
	await _frames(15)
	_check(int(enemy.get("state")) != 3, "stagger recovers without a stuck attack state")
	_check(bool(enemy.call("receive_damage", 100.0, Vector2.ZERO)), "lethal hit accepted")
	_check(bool(enemy.get("is_dead")) and _deaths == 1, "death signal emitted once")
	_check(not bool(enemy.call("receive_damage", 100.0, Vector2.ZERO)) and _deaths == 1, "dead enemy rejects repeated damage")
	await _frames(40)
	_check(not is_instance_valid(enemy), "dead enemy is removed after bounded feedback")
	var scout: CharacterBody2D = scene.instantiate() as CharacterBody2D
	scout.call("configure", "scout", victim)
	world.add_child(scout)
	scout.set_physics_process(false)
	_check(float(scout.get("health").get("max_health")) == 40.0, "scout has separate health configuration")
	victim.is_dead = false
	scout.position = Vector2(100.0, 100.0)
	victim.position = Vector2(126.0, 100.0)
	await _frames(2)
	scout.call("_start_attack")
	# Ainda dentro dos38px e no semiplano frontal, porém fora do arco anunciado.
	victim.position = Vector2(110.0, 76.0)
	await _frames(2)
	previous_damage = victim.damage_received
	scout.call("_execute_attack")
	_check(victim.damage_received == previous_damage, "moving outside scout's locked warning cone avoids melee damage")
	victim.position = Vector2(126.0, 100.0)
	await _frames(2)
	scout.call("_start_attack")
	scout.call("_execute_attack")
	_check(victim.damage_received == previous_damage + 18.0, "scout still hits target inside warning cone")
	scout.call("_execute_attack")
	_check(victim.damage_received == previous_damage + 18.0, "scout warning cone resolves only one damage packet")
	# O aviso prepara uma trajetória; após o disparo a vítima ainda pode sair dela.
	var gunner: CharacterBody2D = scene.instantiate() as CharacterBody2D
	gunner.position = Vector2(100,100)
	victim.position = Vector2(260,100)
	gunner.call("configure", "recruit", victim)
	world.add_child(gunner)
	gunner.set_physics_process(false)
	await _frames(2)
	previous_damage = victim.damage_received
	gunner.call("_start_attack")
	gunner.call("_execute_attack")
	_check(victim.damage_received == previous_damage, "recruit bullet does not deal damage at discharge")
	await _frames(6)
	_check(victim.damage_received == previous_damage, "recruit bullet remains avoidable while travelling")
	victim.position.y = 55
	await _frames(32)
	_check(victim.damage_received == previous_damage, "leaving locked bullet path after discharge avoids recruit shot")
	victim.position = Vector2(260,100)
	await _frames(2)
	gunner.call("_start_attack")
	gunner.call("_execute_attack")
	await _frames(32)
	_check(victim.damage_received == previous_damage + 12.0, "recruit bullet damages once when physical path meets target")
	gunner.call("_execute_attack")
	await _frames(4)
	_check(victim.damage_received == previous_damage + 12.0, "resolved recruit attack cannot emit a duplicate projectile")
	gunner.call("_start_attack")
	var open_warning: float = gunner.call("_warning_distance")
	var warning_cover: StaticBody2D = _make_block(world, Vector2(155, 80), Vector2(10,60))
	await _frames(2)
	var covered_warning: float = gunner.call("_warning_distance")
	_check(covered_warning > 0.0 and covered_warning < 55.0 and covered_warning < open_warning, "recruit warning ends on actual cover instead of drawing through it")
	gunner.reduced_effects = true
	_check(is_equal_approx(float(gunner.call("_warning_distance")), covered_warning), "reduced effects preserves the warning's physical reach")
	warning_cover.queue_free()
	await _frames(2)
	_check(float(gunner.call("_warning_distance")) > covered_warning, "removing cover restores warning reach")
	var camera := Camera2D.new()
	camera.zoom = Vector2(16.0/3.0,16.0/3.0)
	camera.position = Vector2(500,65)
	world.add_child(camera)
	camera.make_current()
	camera.force_update_scroll()
	await _frames(2)
	gunner.require_visible_engagement = true
	gunner.state = 0
	victim.position = Vector2(190,100)
	gunner.call("_physics_process",1.0/60.0)
	_check(gunner.state != 1, "corridor guard does not begin a telegraph outside current camera")
	camera.position.x = 150
	camera.force_update_scroll()
	await _frames(2)
	gunner.call("_physics_process",1.0/60.0)
	_check(gunner.state == 1, "corridor guard starts a readable attack after entering current camera")
	gunner.require_visible_engagement = false
	gunner.state = 2
	gunner.set("_timer",0.5)
	var retreat: float = gunner.call("_reposition_speed")
	gunner.preferred_range_override = Vector2(72,110)
	_check(retreat < 0.0 and is_zero_approx(float(gunner.call("_reposition_speed"))), "corridor preferred range retains close fight while default still repositions")
	print("ENEMIES_SMOKE failures=", _failures)
	quit(0 if _failures == 0 else 1)


func _on_died(_enemy: Node) -> void:
	_deaths += 1


func _make_block(parent: Node2D, center: Vector2, size: Vector2) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body


func _frames(count: int) -> void:
	for index: int in range(count):
		await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
