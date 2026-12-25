extends StaticBody2D
## Divisória de acesso que sobe ao limpar o encontro: o bloqueio tem corpo visível.
var gate_number: int = 1
var is_open: bool = false
var open_progress: float = 0.0
var _collision: CollisionShape2D
const PANEL_HEIGHT: float = 97.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(4, PANEL_HEIGHT)
	_collision = CollisionShape2D.new()
	_collision.name = "CollisionShape2D"
	_collision.shape = shape
	_collision.position = Vector2(0, -PANEL_HEIGHT * 0.5)
	add_child(_collision)
	add_to_group("corridor_gates")
	set_process(false)
	queue_redraw()

func set_open(value: bool, immediate: bool = false) -> void:
	is_open = value
	if immediate or not value:
		open_progress = 1.0 if value else 0.0
		_sync_collision()
		set_process(false)
	else:
		set_process(true)
	queue_redraw()

func get_impact_material() -> String:
	return "metal"

func _process(delta: float) -> void:
	open_progress = minf(1.0, open_progress + delta * 2.6)
	_sync_collision()
	if open_progress >= 1.0: set_process(false)
	queue_redraw()

func _sync_collision() -> void:
	if not is_instance_valid(_collision): return
	# O vidro restante continua sólido no alto; uma abertura baixa permite
	# passar agachado antes de liberar o corpo inteiro, inclusive durante saltos.
	var height: float = PANEL_HEIGHT * (1.0 - open_progress)
	var shape: RectangleShape2D = _collision.shape as RectangleShape2D
	shape.set_deferred("size", Vector2(4.0, maxf(0.01, height)))
	_collision.set_deferred("position", Vector2(0, -PANEL_HEIGHT + height * 0.5))
	_collision.set_deferred("disabled", height <= 0.01)

func _draw() -> void:
	var ink := Color("171e23")
	var edge := Color("757f7c")
	var indicator := Color("80ad94") if is_open else Color("c89b69")
	# Trilho e caixa de recolhimento, conectados ao teto do recinto.
	draw_rect(Rect2(-12, -102, 24, 5), ink)
	draw_rect(Rect2(-11.5, -101.5, 23, 0.375), Color("aaa18c"))
	draw_rect(Rect2(-11, -100.5, 22, 2), Color("41494a"))
	for x: float in [-10.0, 8.5]:
		draw_rect(Rect2(x, -100.5, 1.5, 2), Color("8a8e83"))
	draw_rect(Rect2(-3, -97, 1.125, 97), ink)
	draw_rect(Rect2(-2.625, -96.5, 0.375, 96.5), edge)
	draw_rect(Rect2(2.25, -97, 0.75, 97), Color("343f43"))
	var height: float = PANEL_HEIGHT * (1.0 - open_progress)
	if height > 0.0:
		draw_rect(Rect2(-1.875, -97, 4.125, height), Color(0.26, 0.38, 0.43, 0.38))
		draw_rect(Rect2(-1.5, -96.5, 0.375, maxf(0.0, height - 1)), Color(0.68, 0.78, 0.76, 0.62))
		for index: int in range(8):
			var y: float = -93 + index * 12.0
			if y > -97 + height - 5: break
			draw_line(Vector2(-0.75, y), Vector2(1.5, y + 5), Color(0.60, 0.72, 0.74, 0.45), 0.375)
		draw_rect(Rect2(-2.25, -97 + height - 1.5, 4.875, 1.5), Color("7e8278"))
	# Leitor de acesso no plano do portão: estado curto e legível, sem feixe luminoso.
	draw_rect(Rect2(4.5, -40, 4.5, 10.5), ink)
	draw_rect(Rect2(4.875, -39.625, 3.75, 9.75), Color("424c4d"))
	draw_rect(Rect2(5.625, -38.5, 2.25, 1.125), indicator)
	draw_rect(Rect2(5.625, -35.875, 2.25, 3.75), Color("263337"))
	if is_open:
		draw_polyline(PackedVector2Array([Vector2(5.75,-34.5),Vector2(6.375,-33.75),Vector2(7.625,-35.25)]), indicator, 0.375)
	else:
		draw_rect(Rect2(6, -35.5, 1.5, 2.25), indicator)
	draw_rect(Rect2(-4, -0.75, 8, 0.75), Color("7a766b"))
