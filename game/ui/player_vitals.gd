extends Control
## Vida ligada ao componente real: valor numérico, medidor e perda recente legível.
var current: float = 100.0
var maximum: float = 100.0
var reduced_effects: bool = false
var _health: Node
var _trailing: float = 100.0
var _hold: float = 0.0
var _flash: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(250, 52)

func bind_health(component: Node) -> void:
	if is_instance_valid(_health) and _health.changed.is_connected(_changed):
		_health.changed.disconnect(_changed)
	_health = component
	maximum = maxf(1.0, float(_health.max_health))
	current = clampf(float(_health.current_health), 0.0, maximum)
	_trailing = current
	_hold = 0.0
	_flash = 0.0
	_health.changed.connect(_changed)
	set_process(false)
	queue_redraw()

func _changed(value: float, limit: float) -> void:
	if value < current:
		_hold = 0.24
		_flash = 0.16
	maximum = maxf(1.0, limit)
	current = clampf(value, 0.0, maximum)
	if current > _trailing: _trailing = current
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_hold = maxf(0.0, _hold - delta)
	_flash = maxf(0.0, _flash - delta)
	if _hold <= 0.0: _trailing = move_toward(_trailing, current, maximum * delta * 0.9)
	queue_redraw()
	if _hold <= 0.0 and _flash <= 0.0 and is_equal_approx(_trailing, current): set_process(false)

func _draw() -> void:
	var ink := Color("10151b")
	var light := Color("ead8ba")
	var fill := Color("acbd86") if current / maximum > 0.30 else Color("df715f")
	var icon_at := Vector2(3, 12)
	var heart := PackedVector2Array([Vector2(0,3),Vector2(3,0),Vector2(8,0),Vector2(11,3),Vector2(14,0),Vector2(19,0),Vector2(22,3),Vector2(22,10),Vector2(11,21),Vector2(0,10)])
	for index: int in range(heart.size()): heart[index] += icon_at
	draw_colored_polygon(heart, Color("d88970") if current > 0 else Color("625552"))
	draw_polyline(PackedVector2Array([icon_at+Vector2(2,8),icon_at+Vector2(7,8),icon_at+Vector2(9,5),icon_at+Vector2(12,13),icon_at+Vector2(15,8),icon_at+Vector2(20,8)]), ink, 2.0)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(36, 13), "VIDA · ESPECTRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, light)
	draw_string(font, Vector2(168, 13), "%03d / %03d" % [ceili(current), ceili(maximum)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, light)
	var bar := Rect2(36, 22, 208, 14)
	draw_rect(bar, ink)
	draw_rect(bar, Color("eee0bc") if _flash > 0.0 and not reduced_effects else Color("786954"), false, 1.0)
	draw_rect(Rect2(bar.position+Vector2(2,2),Vector2(floorf(204*_trailing/maximum),10)), Color("b88458"))
	draw_rect(Rect2(bar.position+Vector2(2,2),Vector2(floorf(204*current/maximum),10)), fill)
	draw_rect(Rect2(bar.position+Vector2(2,2),Vector2(floorf(204*current/maximum),2)), fill.lightened(0.16))
	for mark: int in range(1,4):
		draw_rect(Rect2(bar.position+Vector2(mark*51+1,2),Vector2(1,10)), Color(0.04,0.06,0.08,0.6))
