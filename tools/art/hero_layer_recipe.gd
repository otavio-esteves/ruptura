extends RefCounted
## Separação de acessórios e pernas usa somente os pixels da folha fornecida.
const SECONDARY_CELL := Vector2i(160, 96)

static func extract(frame: Image, arms: Image, index: int, origin: Vector2i) -> Dictionary:
	var size: Vector2i = frame.get_size()
	var hair := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var tie: Image = hair.duplicate()
	var legs: Image = hair.duplicate()
	hair.fill(Color.TRANSPARENT); tie.fill(Color.TRANSPARENT); legs.fill(Color.TRANSPARENT)
	var moving_legs: bool = index <= 20
	if not index in [23, 24, 25, 26, 35, 36]:
		_extract_hair(frame, hair)
		_extract_tie(frame, tie, origin)
	var leg_top: int = roundi(size.y * (0.63 if index in [14, 15] else 0.61))
	if moving_legs:
		for y: int in range(leg_top, size.y):
			var depth: float = float(y - leg_top) / maxf(1.0, size.y - leg_top)
			var half_width: float = 27.0 + depth * 66.0
			for x: int in range(size.x):
				if absf(x - origin.x) > half_width or arms.get_pixel(x, y).a > 0.1: continue
				legs.set_pixel(x, y, frame.get_pixel(x, y))
	return {"hair": hair, "tie": tie, "legs": legs, "leg_top": leg_top,
		"left_foot": _foot(legs, origin, false), "right_foot": _foot(legs, origin, true)}

static func remove_layers(base: Image, frame: Image, layers: Dictionary) -> void:
	var hair: Image = layers.hair
	var tie: Image = layers.tie
	var legs: Image = layers.legs
	for y: int in range(base.get_height()):
		for x: int in range(base.get_width()):
			if hair.get_pixel(x, y).a > 0.0 or legs.get_pixel(x, y).a > 0.0:
				base.set_pixel(x, y, Color.TRANSPARENT)
			elif tie.get_pixel(x, y).a > 0.0 and base.get_pixel(x, y).a > 0.0:
				base.set_pixel(x, y, _shirt_under(frame, x, y))

static func remove_accessories_from_arms(arms: Image, layers: Dictionary) -> void:
	var tie: Image = layers.tie
	for y: int in range(arms.get_height()):
		for x: int in range(arms.get_width()):
			if tie.get_pixel(x, y).a > 0.0: arms.set_pixel(x, y, Color.TRANSPARENT)

static func _extract_hair(frame: Image, target: Image) -> void:
	var width: int = frame.get_width()
	var height: int = mini(frame.get_height(), maxi(18, roundi(frame.get_height() * 0.18)))
	var candidates := PackedByteArray()
	candidates.resize(width * height)
	for y: int in range(height):
		for x: int in range(width):
			var c: Color = frame.get_pixel(x, y)
			if c.a > 0.04 and c.r < 0.58 and c.g < 0.48 and c.b < 0.52 and c.b >= c.g * 0.8:
				candidates[y * width + x] = 1
	var visited := PackedByteArray()
	visited.resize(candidates.size())
	var best := PackedInt32Array()
	for start: int in range(candidates.size()):
		if visited[start] != 0 or candidates[start] == 0: continue
		var component := PackedInt32Array([start])
		visited[start] = 1
		var cursor: int = 0
		while cursor < component.size():
			var pixel: int = component[cursor]
			cursor += 1
			var px: int = pixel % width
			var py: int = pixel / width
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var nx: int = px + dx
					var ny: int = py + dy
					if nx < 0 or nx >= width or ny < 0 or ny >= height: continue
					var next: int = ny * width + nx
					if visited[next] != 0 or candidates[next] == 0: continue
					visited[next] = 1
					component.append(next)
		if component.size() > best.size(): best = component
	for pixel: int in best:
		var point := Vector2i(pixel % width, pixel / width)
		target.set_pixelv(point, frame.get_pixelv(point))

static func _extract_tie(frame: Image, target: Image, origin: Vector2i) -> void:
	for y: int in range(roundi(frame.get_height() * 0.31), mini(frame.get_height(), roundi(frame.get_height() * 0.73))):
		for x: int in range(maxi(0, origin.x - 17), mini(frame.get_width(), origin.x + 19)):
			var c: Color = frame.get_pixel(x, y)
			if c.a > 0.03 and c.r > 0.20 and c.r > c.g * 1.65 and c.r > c.b * 1.25:
				target.set_pixel(x, y, c)

static func _shirt_under(frame: Image, x: int, y: int) -> Color:
	for distance: int in range(1, 17):
		for direction: int in [-1, 1]:
			var sx: int = clampi(x + direction * distance, 0, frame.get_width() - 1)
			var c: Color = frame.get_pixel(sx, y)
			if c.a > 0.5 and minf(c.r, minf(c.g, c.b)) > 0.47 and c.r - c.b < 0.43:
				return c
	return frame.get_pixel(clampi(x - 4, 0, frame.get_width() - 1), y)

static func _foot(legs: Image, origin: Vector2i, right: bool) -> Array[float]:
	var start: int = clampi(origin.x, 0, legs.get_width()) if right else 0
	var stop: int = legs.get_width() if right else clampi(origin.x, 0, legs.get_width())
	var bottom: int = -1
	for y: int in range(legs.get_height() - 1, -1, -1):
		for x: int in range(start, stop):
			if legs.get_pixel(x, y).a > 0.25:
				bottom = y
				break
		if bottom >= 0: break
	if bottom < 0: return [35.0 if right else -35.0, 0.0]
	var sum_x: float = 0.0
	var count: int = 0
	for y: int in range(maxi(0, bottom - 3), bottom + 1):
		for x: int in range(start, stop):
			if legs.get_pixel(x, y).a > 0.25:
				sum_x += x
				count += 1
	return [sum_x / maxf(1, count) - origin.x, float(bottom - origin.y)]
