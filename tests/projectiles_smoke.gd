extends SceneTree
## Viagem física, varredura, pausa, equipes e ciclo de vida; não testa desenho de pixels.
const Volley = preload("res://game/combat/effects/projectile_volley.gd")
const EnemyScene = preload("res://game/actor/enemies/enemy.tscn")
class Shooter extends CharacterBody2D:
	var is_dead: bool = false
class Target extends StaticBody2D:
	var damage: float = 0.0
	var calls: int = 0
	var impulses: int = 0
	var last_source: Node
	func receive_damage(amount: float, impulse: Vector2, source: Node = null) -> bool:
		damage += amount
		calls += 1
		if not impulse.is_zero_approx(): impulses += 1
		last_source = source
		return true
var failures: int = 0

func _initialize() -> void: call_deferred("run")
func run() -> void:
	var world := _world()
	var shooter := _shooter(world)
	var target := _target(world, Vector2(120,0))
	var shot := _shot(world, shooter)
	check(target.damage == 0.0, "projectile causes no remote damage on spawn")
	await frames(4)
	check(target.damage == 0.0 and shot.active_bullet_count() == 1, "distant target is unharmed while bullet is still travelling")
	var positions: Array[Vector2] = shot.debug_positions()
	check(positions[0].x > 0.0 and positions[0].x < 116.0, "bullet physically advances between muzzle and target")
	await frames(14)
	check(target.damage == 24.0 and target.calls == 1, "travelling bullet damages exactly once on contact")
	await clean(world)

	# Mira radial: varrer também eixos negativos/verticais, sem dano remoto.
	for direction: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2(1,-1).normalized()]:
		world = _world(); shooter = _shooter(world)
		target = _target(world, direction * 120.0)
		shot = Volley.new()
		shot.configure(shooter, Vector2.ZERO, direction, 24.0, 680.0, 240.0)
		world.add_child(shot)
		await frames(4)
		check(target.damage == 0.0, "radial shot has travel time for direction %s" % direction)
		await frames(14)
		check(target.damage == 24.0 and target.calls == 1, "radial shot reaches target once for direction %s" % direction)
		await frames(25)
		check(target.calls == 1 and not is_instance_valid(shot), "impact animation expires without repeating damage")
		await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(140,0))
	shot = _shot(world, shooter)
	await frames(3)
	_block(world, Vector2(70,0), Vector2(2,40))
	await frames(20)
	check(target.damage == 0.0, "cover entering bullet path after discharge intercepts it")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(200,0))
	_block(world, Vector2(80,0), Vector2(0.5,40))
	await frames(1)
	shot = _shot(world, shooter, 10000.0)
	await frames(2)
	check(target.damage == 0.0 and shot.active_bullet_count() == 0, "segment sweep prevents high-speed tunnelling through thin cover")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(110,0))
	shot = _shot(world, shooter)
	await frames(3)
	target.position.y = -35
	await frames(18)
	check(target.damage == 0.0, "target can evade a bullet after discharge by leaving its trajectory")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(120,0))
	shot = _shot(world, shooter)
	await frames(3)
	var before: Vector2 = shot.debug_positions()[0]
	paused = true
	await frames(5)
	check(shot.debug_positions()[0] == before and target.damage == 0.0, "pause stops projectile movement and contact damage")
	paused = false
	await frames(16)
	check(target.damage == 24.0, "unpause resumes projectile flight")
	await clean(world)

	world = _world(); shooter = _shooter(world)
	shooter.collision_layer = 4
	var ally := _target(world, Vector2(40,0), 4)
	target = _target(world, Vector2(100,0), 2)
	shot = _shot(world, shooter, 320.0, 420.0, 1, 27, 12.0)
	await frames(24)
	check(ally.damage == 0.0 and target.damage == 12.0, "enemy bullets ignore allies but hit the player layer")
	await clean(world)

	world = _world(); shooter = _shooter(world)
	shooter.collision_layer = 4
	ally = _target(world, Vector2(40,0), 4)
	target = _target(world, Vector2(100,0), 2)
	shot = Volley.new()
	shot.configure(shooter, Vector2.ZERO, Vector2.RIGHT, 12.0, 320.0, 420.0, 1, 31, 70.0, false, true)
	world.add_child(shot)
	await frames(24)
	check(ally.damage == 0.0 and target.damage == 12.0, "hostile projectile enforces no friendly fire even with a broad caller mask")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(120,0))
	shot = _shot(world, shooter)
	shooter.queue_free()
	await frames(16)
	check(target.damage == 24.0 and target.last_source == null, "bullet survives shooter removal and handles expired source safely")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(80,0))
	shot = _shot(world, shooter, 680.0, 30.0)
	await frames(10)
	check(not is_instance_valid(shot) and target.damage == 0.0, "range budget removes projectile before distant target")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(120,0), 4, Vector2(12,90))
	shot = _shot(world, shooter, 680.0, 420.0, 5, 31, 10.0)
	await frames(16)
	check(target.damage == 50.0 and target.calls == 1 and target.impulses == 1, "five physical pellets aggregate one damage packet and one impulse on frontal target")
	await clean(world)

	world = _world(); shooter = _shooter(world); target = _target(world, Vector2(120,0))
	shot = _shot(world, shooter, 680.0, 800.0, 1, 31, 24.0, true)
	await frames(3)
	check(shot.active_bullet_count() == 1, "reduced effects retains the travelling bullet instead of shortening its lifetime")
	await frames(14)
	check(target.damage == 24.0, "reduced effects preserves projectile damage and collision")
	await clean(world)

	world = _world(); shooter = _shooter(world)
	shot = _shot(world, shooter)
	var reference: WeakRef = weakref(shot)
	await clean(world)
	check(reference.get_ref() == null and get_nodes_in_group("projectile_volleys").is_empty(), "removing arena clears all projectiles and prevents retry leaks")
	# Usa a cena e o protocolo reais: a cabeça desenhada deve aceitar o mesmo
	# dano do corpo, sem estender a caixa para o ar acima da silhueta.
	for height: float in [-27.0, -15.0, -6.0, -33.0]:
		world = _world()
		shooter = _shooter(world)
		var guard: CharacterBody2D = EnemyScene.instantiate()
		guard.position = Vector2(120, 100)
		world.add_child(guard)
		guard.configure("recruit", shooter)
		guard.set_physics_process(false)
		await frames(1)
		var aimed_shot: Node2D = Volley.new()
		aimed_shot.configure(shooter, Vector2(0, 100 + height), Vector2.RIGHT, 24.0, 680.0, 240.0)
		world.add_child(aimed_shot)
		check(guard.health.current_health == 55.0, "actual enemy takes no damage before bullet arrives at height %s" % height)
		await frames(16)
		var expected: float = 55.0 if height < -30.0 else 31.0
		check(guard.health.current_health == expected, "actual enemy head/body contact and above-head miss at height %s" % height)
		await clean(world)
	print("PROJECTILES_SMOKE failures=", failures)
	quit(0 if failures == 0 else 1)

func _world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	return world
func _shooter(world: Node2D) -> Shooter:
	var actor := Shooter.new()
	actor.collision_layer = 2
	actor.collision_mask = 0
	_shape(actor, Vector2(12,24))
	world.add_child(actor)
	return actor
func _target(world: Node2D, at: Vector2, layer: int = 4, size: Vector2 = Vector2(8,24)) -> Target:
	var target := Target.new()
	target.position = at
	target.collision_layer = layer
	target.collision_mask = 0
	_shape(target,size)
	world.add_child(target)
	return target
func _block(world: Node2D, at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 1
	_shape(body,size)
	world.add_child(body)
func _shape(body: CollisionObject2D, size: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
func _shot(world: Node2D, shooter: Shooter, speed: float = 680.0, distance: float = 800.0, pellets: int = 1, mask: int = 31, damage: float = 24.0, reduced: bool = false) -> Node2D:
	var packet: Node2D = Volley.new()
	packet.configure(shooter, Vector2.ZERO, Vector2.RIGHT, damage, speed, distance, pellets, mask, 65.0, reduced, mask == 27)
	world.add_child(packet)
	return packet
func frames(count: int) -> void:
	for index: int in range(count): await physics_frame
	await process_frame
func clean(world: Node2D) -> void:
	paused = false
	world.queue_free()
	await process_frame
	await process_frame
func check(value: bool, message: String) -> void:
	if value: print("PASS ", message)
	else:
		failures += 1
		push_error(message)
