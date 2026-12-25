extends Node2D
## Clarão em duas poses, estojo com rebote e fumaça; a bala é uma entidade separada.
var melee_center: Vector2 = Vector2.ZERO
var melee_direction: Vector2 = Vector2.RIGHT
var is_melee: bool = false
var muzzle: Vector2 = Vector2.INF
var muzzle_direction: Vector2 = Vector2.RIGHT
var lifetime: float = 1.2
var reduced_effects: bool = false
var casing_floor_y: float = INF
var _remaining: float = 1.2
var _elapsed: float = 0.0

func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 20
	_remaining = lifetime
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	_remaining -= delta
	if _remaining <= 0.0: queue_free()
	else: queue_redraw()

func _draw() -> void:
	if muzzle.is_finite():
		var direction: Vector2 = muzzle_direction.normalized()
		if direction.is_zero_approx(): direction = Vector2.RIGHT
		_draw_muzzle(direction)
		if not reduced_effects:
			_draw_casing(direction)
			_draw_smoke(direction)
	if is_melee:
		var angle: float = melee_direction.angle()
		var alpha: float = clampf(_remaining / maxf(0.001,lifetime),0.0,1.0)
		for index: int in range(3):
			var start: float = angle - 0.6 + index * 0.3
			draw_arc(melee_center,24.0 + index * 2.0,start,start + 0.18,2,Color(0.78,0.84,0.77,alpha),0.5)

func _draw_muzzle(direction: Vector2) -> void:
	if _elapsed >= (0.025 if reduced_effects else 0.065): return
	var side := Vector2(-direction.y, direction.x)
	var opening: bool = _elapsed < 0.025
	var expansion: float = 1.0 if opening else 0.65
	var points := PackedVector2Array()
	for point: Vector2 in [Vector2(-0.5,0),Vector2(1,-1.2),Vector2(3,-0.8),Vector2(2,0),Vector2(4,0.5),Vector2(1.5,1.5),Vector2(0.5,0.7)]:
		points.append(((muzzle + direction * point.x * expansion + side * point.y * expansion) * 2.0).round() * 0.5)
	draw_colored_polygon(points, Color("e3a15b") if opening else Color("ac693f"))
	if opening:
		draw_rect(Rect2(muzzle - Vector2(0.25,0.25), Vector2(1,0.5)), Color("f7dd9c"))

func _draw_casing(direction: Vector2) -> void:
	var handed: float = 1.0 if direction.x >= 0.0 else -1.0
	var port: Vector2 = muzzle - direction * 5.0
	var casing: Vector2 = port + Vector2(-handed * 16.0 * _elapsed, -33.0 * _elapsed + 100.0 * _elapsed * _elapsed)
	var spin: float = _elapsed * 18.0 * handed
	if is_finite(casing_floor_y):
		var drop: float = maxf(0.0, casing_floor_y - 0.5 - port.y)
		var contact_time: float = (33.0 + sqrt(33.0 * 33.0 + 400.0 * drop)) / 200.0
		if _elapsed > contact_time:
			var settled: float = _elapsed - contact_time
			# Primeiro salto curto, depois repouso; não atravessar o piso desenhado.
			casing.y = casing_floor_y - 0.5 - absf(sin(minf(settled,0.22) / 0.22 * PI)) * 1.4
			casing.x = port.x - handed * (16.0 * contact_time + minf(settled,0.22) * 7.0)
			spin = (contact_time + minf(settled,0.22)) * 18.0 * handed
	casing = (casing * 2.0).round() * 0.5
	draw_set_transform(casing, spin)
	var fade: float = clampf(_remaining / 0.18,0.0,1.0)
	draw_rect(Rect2(-0.7,-0.3,1.4,0.6), Color(0.25,0.21,0.15,fade))
	draw_rect(Rect2(-0.5,-0.2,1.0,0.4), Color(0.78,0.65,0.41,fade))
	draw_set_transform(Vector2.ZERO)

func _draw_smoke(direction: Vector2) -> void:
	var smoke_time: float = _elapsed - 0.025
	if smoke_time < 0.0 or smoke_time > 0.42: return
	var fade: float = (1.0 - smoke_time / 0.42) * 0.28
	for index: int in range(3):
		var curl: float = sin(smoke_time * 12.0 + float(index)) * smoke_time * 1.8
		var smoke: Vector2 = muzzle + direction * (0.5 + index * 0.8 + smoke_time * 3.0) + Vector2(curl,-smoke_time * (6.0 + index * 2.0))
		var extent: float = 0.5 + smoke_time * (2.0 + float(index) * 0.5)
		draw_rect(Rect2((smoke * 2.0).round() * 0.5,Vector2(extent,extent)), Color(0.53,0.51,0.46,fade))
