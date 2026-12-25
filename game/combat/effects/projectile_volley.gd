extends Node2D
## Uma salva física: cada bala percorre o espaço e varre apenas o trecho deste tick.
## Agrupar contatos da salva evita cinco empurrões/invulnerabilidades na espingarda.
signal hit_accepted(position: Vector2)
const PLAYER_SPEED: float = 680.0
const ENEMY_SPEED: float = 320.0
const MAX_GLOBAL_VOLLEYS: int = 48
const MAX_PELLETS: int = 5
const IMPACT_DURATION: float = 0.32
const MAX_IMPACTS: int = 8
var reduced_effects: bool = false
var collision_mask: int = 31
var enemy_round: bool = false
var _shooter: WeakRef
var _excluded: Array[RID] = []
var _bullets: Array[Dictionary] = []
var _impacts: Array[Dictionary] = []
var _age: float = 0.0
var _max_age: float = 2.0
var _damage: float = 24.0
var _impulse: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _impulsed_targets: Dictionary = {}

func configure(shooter: CollisionObject2D, origin: Vector2, direction: Vector2, damage: float, speed: float, distance: float, pellets: int = 1, mask: int = 31, impulse: float = 65.0, reduced: bool = false, hostile: bool = false) -> void:
	_shooter = weakref(shooter)
	_excluded = [shooter.get_rid()]
	# A equipe faz parte do projétil, não depende de cada emissor lembrar a máscara.
	# Um recruta nunca bloqueia nem recebe uma bala de outro recruta.
	collision_mask = (mask & ~4) if hostile else mask
	reduced_effects = reduced
	enemy_round = hostile
	_damage = damage
	_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	_impulse = _direction * impulse
	_max_age = distance / maxf(speed, 1.0) + 0.5
	_bullets.clear()
	_impacts.clear()
	_impulsed_targets.clear()
	_age = 0.0
	var pellet_count: int = clampi(pellets, 1, MAX_PELLETS)
	for index: int in range(pellet_count):
		var angle: float = (float(index) - float(pellet_count - 1) * 0.5) * 0.065
		var ray_direction: Vector2 = _direction.rotated(angle)
		# Mesmo avanço axial: os balins chegam juntos a uma superfície frontal.
		var velocity: Vector2 = ray_direction * (speed / maxf(0.9, cos(angle)))
		_bullets.append({"position": origin, "previous": origin, "velocity": velocity, "remaining": distance, "alive": distance > 0.0})

func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 18
	add_to_group("projectile_volleys")
	queue_redraw()

func _physics_process(delta: float) -> void:
	_age += delta
	for impact: Dictionary in _impacts: impact.age = float(impact.age) + delta
	var pending: Dictionary = {}
	for bullet: Dictionary in _bullets:
		if not bool(bullet.alive): continue
		var start: Vector2 = bullet.position
		var velocity: Vector2 = bullet.velocity
		var travel: float = minf(velocity.length() * delta, float(bullet.remaining))
		var finish: Vector2 = start + velocity.normalized() * travel
		var query := PhysicsRayQueryParameters2D.create(start, finish, collision_mask, _excluded)
		query.hit_from_inside = true
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		bullet.previous = start
		bullet.remaining = float(bullet.remaining) - travel
		if hit.is_empty():
			bullet.position = finish
			bullet.alive = float(bullet.remaining) > 0.001 and _age < _max_age
		else:
			bullet.position = hit.position
			bullet.alive = false
			var collider: Node = hit.collider as Node
			add_impact(hit.position, hit.get("normal", -_direction), impact_material(collider))
			if is_instance_valid(collider) and collider.has_method("receive_damage"):
				var id: int = collider.get_instance_id()
				if pending.has(id): pending[id].damage = float(pending[id].damage) + _damage
				else: pending[id] = {"target": weakref(collider), "damage": _damage, "position": hit.position}
	for id: int in pending:
		var entry: Dictionary = pending[id]
		var victim: Node = entry.target.get_ref()
		var shooter: Node = _shooter.get_ref() if _shooter != null else null
		var impulse: Vector2 = Vector2.ZERO if _impulsed_targets.has(id) else _impulse
		if is_instance_valid(victim) and bool(victim.call("receive_damage", float(entry.damage), impulse, shooter)):
			_impulsed_targets[id] = true
			hit_accepted.emit(entry.position)
	var active_impacts: Array[Dictionary] = []
	for impact: Dictionary in _impacts:
		if float(impact.age) < IMPACT_DURATION: active_impacts.append(impact)
	_impacts = active_impacts
	if active_bullet_count() == 0 and _impacts.is_empty():
		queue_free()
	else:
		queue_redraw()

func active_bullet_count() -> int:
	var count: int = 0
	for bullet: Dictionary in _bullets:
		if bool(bullet.alive): count += 1
	return count

func debug_positions() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for bullet: Dictionary in _bullets:
		if bool(bullet.alive): points.append(bullet.position)
	return points

func add_impact(at: Vector2, normal: Vector2, material: String = "stone") -> void:
	if _impacts.size() >= MAX_IMPACTS: return
	var outward: Vector2 = normal.normalized() if not normal.is_zero_approx() else -_direction
	_impacts.append({"position": at, "normal": outward, "material": material, "age": 0.0})

static func impact_material(collider: Node) -> String:
	if not is_instance_valid(collider): return "stone"
	if collider.has_method("get_impact_material"): return str(collider.call("get_impact_material"))
	if collider.is_in_group("enemies") or collider.is_in_group("player"): return "cloth"
	var kind: String = str(collider.get("kind"))
	if kind == "glass": return "glass"
	if kind == "crate": return "wood"
	if kind == "barrel": return "metal"
	return "stone"

func _draw() -> void:
	for bullet: Dictionary in _bullets:
		if not bool(bullet.alive): continue
		var at: Vector2 = (Vector2(bullet.position) * 2.0).round() * 0.5
		var direction: Vector2 = Vector2(bullet.velocity).normalized()
		var side := Vector2(-direction.y, direction.x)
		# Jaqueta, nariz e sombra formam uma bala compacta, nunca um raio até o alvo.
		var outline := PackedVector2Array([at - direction * 2.2 - side * 0.7, at + direction * 1.1 - side * 0.7, at + direction * 2.1, at + direction * 1.1 + side * 0.7, at - direction * 2.2 + side * 0.7])
		draw_colored_polygon(outline, Color("241b19"))
		var jacket := PackedVector2Array([at - direction * 1.5 - side * 0.35, at + direction * 0.8 - side * 0.35, at + direction * 1.5, at + direction * 0.8 + side * 0.35, at - direction * 1.5 + side * 0.35])
		draw_colored_polygon(jacket, Color("e3ad69") if not enemy_round else Color("e99471"))
		draw_rect(Rect2(at + direction * 0.75 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), Color("f6e5bd"))
	for impact: Dictionary in _impacts:
		_draw_impact(impact)

func _draw_impact(impact: Dictionary) -> void:
	var age: float = impact.age
	var normal: Vector2 = impact.normal
	var side := Vector2(-normal.y, normal.x)
	var material: String = impact.material
	var color := Color("a89c88")
	if material == "glass": color = Color("a5d4d7")
	elif material == "metal": color = Color("e4b875")
	elif material == "wood": color = Color("aa7b53")
	elif material == "paper": color = Color("c4baa1")
	elif material == "cloth": color = Color("a17467")
	var fade: float = clampf(1.0 - age / IMPACT_DURATION, 0.0, 1.0)
	color.a = fade
	var at: Vector2 = impact.position
	# O contato estoura em clusters; não desenhar uma linha da arma ao impacto.
	if age < 0.055:
		var contact: Vector2 = (at * 2.0).round() * 0.5
		draw_rect(Rect2(contact - Vector2(0.5,0.5), Vector2(1.5,1.5)), color)
		if material == "metal" and not reduced_effects:
			draw_rect(Rect2(contact - Vector2(0.25,0.25), Vector2(0.5,0.5)), Color("f8dfae"))
	var count: int = 2 if reduced_effects else 5
	for index: int in range(count):
		var spread: float = float(index) - float(count - 1) * 0.5
		var speed: float = 14.0 + float(index % 3) * 6.0
		var velocity: Vector2 = normal * speed + side * spread * 10.0
		var gravity: float = 80.0
		if material == "paper": gravity = 14.0
		elif material == "metal": velocity *= 1.6
		var point: Vector2 = at + velocity * age + Vector2(0, gravity * age * age)
		point = (point * 2.0).round() * 0.5
		var size := Vector2(1.0 if index % 2 == 0 else 0.5, 0.5)
		if material == "glass":
			# Lasca triangular alterna face clara/escura enquanto gira.
			var shard_color: Color = color.lightened(0.2) if sin(age * 30.0 + index) > 0.0 else color.darkened(0.25)
			shard_color.a = fade
			draw_colored_polygon(PackedVector2Array([point,point + Vector2(0.5,-1.0),point + Vector2(1.0,0.5)]), shard_color)
		elif material == "paper":
			point.x += sin(age * 25.0 + index) * age * 3.0
			draw_rect(Rect2(point, Vector2(1.5,0.5 if index % 2 == 0 else 1.0)), color)
		else:
			draw_rect(Rect2(point, size), color)
			if material == "metal" and age < 0.12:
				draw_rect(Rect2(point, Vector2(0.5,0.5)), Color(0.97,0.85,0.62,fade))
	if not reduced_effects and material != "glass" and material != "paper":
		# Poeira se expande e sobe depois das lascas, com duas massas separadas.
		var smoke_color := Color(0.43,0.40,0.35,fade * 0.35)
		if material == "cloth": smoke_color = Color(0.39,0.31,0.29,fade * 0.25)
		for index: int in range(2):
			var center: Vector2 = at + normal * age * (7.0 + index * 3.0) + side * (float(index) - 0.5) * age * 8.0 - Vector2(0,age * 9.0)
			var extent: float = 0.5 + age * 4.0
			draw_rect(Rect2((center * 2.0).round() * 0.5 - Vector2(extent,extent) * 0.5, Vector2(extent,extent)), smoke_color)
