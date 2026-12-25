extends RefCounted
## Molas estritamente visuais; não alteram juntas físicas, mira ou velocidades do ator.
static var _actors: Dictionary = {}

static func sample(canvas: CanvasItem, pose: Dictionary) -> Dictionary:
	var id: int = canvas.get_instance_id()
	var time: float = float(pose.get("animation_time", Time.get_ticks_msec() * 0.001))
	var speed: float = float(pose.get("movement_speed", 0.0))
	var facing: float = -1.0 if float(pose.get("facing", 1.0)) < 0.0 else 1.0
	var velocity: Vector2 = pose.get("velocity", Vector2(facing * speed, 0))
	var state: String = str(pose.get("state", "idle"))
	var cycle: float = float(pose.get("cycle", 0.0))
	var weight: float = clampf(absf(speed) / 220.0, 0.0, 1.0)
	var local_speed: float = velocity.x * facing
	var target: float = -clampf(local_speed / 220.0, -1.0, 1.0) * 4.2
	target += sin(time * 6.0 + 0.7) * (0.4 + weight * 0.8)
	if state == "jump": target -= 1.5
	elif state == "fall": target += 0.8
	elif state == "dodge": target -= 2.0
	if not _actors.has(id):
		_actors[id] = {"ref": weakref(canvas), "time": time, "hair": target, "hair_velocity": 0.0,
			"cloth": target * 0.8, "cloth_velocity": 0.0, "state": state, "landing": 0.0,
			"velocity": velocity, "facing": facing, "recoil": 0.0}
	var data: Dictionary = _actors[id]
	# A reset/preview may rewind the actor clock; never carry a previous life
	# into a fresh pose, and never integrate a giant offscreen step.
	if time < float(data.time) or time - float(data.time) > 0.5:
		data.hair = target; data.hair_velocity = 0.0
		data.cloth = target * 0.8; data.cloth_velocity = 0.0
		data.velocity = velocity; data.facing = facing; data.landing = 0.0
		data.recoil = clampf(float(pose.get("recoil", 0.0)), 0.0, 1.0)
	var delta: float = clampf(time - float(data.time), 0.0, 0.15)
	var recoil: float = clampf(float(pose.get("recoil", 0.0)), 0.0, 1.0)
	if delta > 0.0:
		# Acceleration, reversals and a fresh shot each excite the same damped
		# springs. Constant movement settles instead of wobbling the whole head.
		var previous_velocity: Vector2 = data.velocity
		var acceleration_impulse: float = clampf((velocity.x - previous_velocity.x) * facing * -0.035, -7.0, 7.0)
		var shot_impulse: float = maxf(0.0, recoil - float(data.recoil)) * 8.0
		data.hair_velocity = float(data.hair_velocity) + acceleration_impulse + shot_impulse
		data.cloth_velocity = float(data.cloth_velocity) + acceleration_impulse * 1.5 + shot_impulse * 0.45
	if state == "land" and str(data.state) != "land": data.landing = 2.4
	var steps: int = maxi(1, ceili(delta / 0.025))
	var dt: float = delta / steps
	for index: int in range(steps):
		data.hair_velocity = float(data.hair_velocity) + ((target - float(data.hair)) * 110.0 - float(data.hair_velocity) * 17.0) * dt
		data.hair = float(data.hair) + float(data.hair_velocity) * dt
		var cloth_target: float = target * 1.15 + sin(time * 8.0 - 0.9) * (0.35 + weight * 1.8)
		data.cloth_velocity = float(data.cloth_velocity) + ((cloth_target - float(data.cloth)) * 65.0 - float(data.cloth_velocity) * 12.0) * dt
		data.cloth = float(data.cloth) + float(data.cloth_velocity) * dt
		data.landing = move_toward(float(data.landing), 0.0, dt * 12.0)
	data.time = time
	data.state = state
	data.velocity = velocity
	data.facing = facing
	data.recoil = recoil
	if _actors.size() > 64:
		for key: int in _actors.keys():
			if (_actors[key]["ref"] as WeakRef).get_ref() == null: _actors.erase(key)
	return {"hair": float(data.hair), "hair_y": sin(time * 7.0 - 0.4) * weight * 0.9 + float(data.landing),
		"cloth": float(data.cloth), "elbow": sin(cycle * TAU + 0.4) * weight * 4.0 + sin(time * 2.7) * (1.0 - weight) * 0.65}

static func draw_flexible(canvas: CanvasItem, texture: Texture2D, source: Rect2, at: Vector2, scale: float,
		bend: float, lift: float, root_at_bottom: bool, tint: Color = Color.WHITE, columns: int = 4) -> void:
	if source.size.x <= 0.0 or source.size.y <= 0.0: return
	var texture_size: Vector2 = texture.get_size()
	# One textured perimeter replaces twelve separate cell draw calls. The
	# boundary follows the same cubic bend, so roots/tips retain their exact
	# positions; triangulation interpolates the interior of this tiny accessory.
	const ROWS: int = 3
	var perimeter := PackedVector2Array()
	for column: int in range(columns):
		perimeter.append(Vector2(float(column) / columns, 0.0))
	for row: int in range(ROWS):
		perimeter.append(Vector2(1.0, float(row) / ROWS))
	for column: int in range(columns, 0, -1):
		perimeter.append(Vector2(float(column) / columns, 1.0))
	for row: int in range(ROWS, 0, -1):
		perimeter.append(Vector2(0.0, float(row) / ROWS))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for fraction: Vector2 in perimeter:
		var along: float = 1.0 - fraction.y if root_at_bottom else fraction.y
		var flexibility: float = along * along * (3.0 - 2.0 * along)
		var lock: float = 0.78 + sin(fraction.x * PI) * 0.22
		var delta := Vector2(bend * lock, lift * sin(fraction.x * PI)) * flexibility
		var pixel: Vector2 = fraction * source.size
		points.append(at + (pixel + delta) * scale)
		uvs.append((source.position + pixel) / texture_size)
	canvas.draw_polygon(points, PackedColorArray([tint]), uvs, texture)
