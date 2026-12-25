extends "res://game/world/interactables/destructible.gd"
## Objetos de primeiro plano: cobertura, vidro, monitor e bateria de emergência.
## Reusa o protocolo/LOS/explosão do prop base; as peças projetadas são só visuais.
@export_enum("archive", "glass", "power", "monitor") var display_kind: String = "archive"
var serial: int = 1
var _maximum: float = 45.0
var _burst_direction := Vector2.RIGHT
var _remains_created: bool = false
var _screen_clock: float = 0.0
var _screen_elapsed: float = 0.0

class SettledRemains:
	extends Node2D
	# Resíduos são cosméticos, não reentram no protocolo de dano nem nos raios.
	var debris_kind: String = "archive"
	var serial: int = 0
	var reduced_effects: bool = false:
		set(value):
			reduced_effects = value
			# Desligar o efeito ao vivo limpa também o último quadro de fumaça.
			# Reativar efeitos não ressuscita uma pluma que já foi dispensada.
			if value: age = 2.4
			if is_inside_tree():
				set_process(debris_kind in ["power", "monitor"] and not value and age < 2.4)
				queue_redraw()
	var age: float = 0.0
	func _ready() -> void:
		add_to_group("corridor_remains")
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Papel/vidro e efeitos reduzidos já nascem pousados, sem loop por quadro.
		set_process(debris_kind in ["power", "monitor"] and not reduced_effects)
	func _process(delta: float) -> void:
		age += delta
		queue_redraw()
		if age >= 2.4 or reduced_effects: set_process(false)
	func _draw() -> void:
		# Manchas curtas e fragmentos pousados preservam a leitura do piso livre.
		draw_rect(Rect2(-11.25, -0.1875, 22.5, 0.75), Color(0.05,0.06,0.06,0.45))
		for fragment: int in range(7):
			var x: float = -10.5 + float((fragment * 13 + serial * 3) % 56) * 0.375
			var y: float = -0.9375 + float(fragment % 3) * 0.375
			if debris_kind == "archive":
				draw_rect(Rect2(x,y,2.625 + (fragment % 2)*0.75,0.5625),Color("c6bda2"))
				draw_rect(Rect2(x+0.5625,y,1.125,0.1875),Color("827c67"))
			elif debris_kind == "glass":
				draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+1.875,y-0.5625),Vector2(x+1.125,y+0.375)]),Color("839c9d"))
			else:
				draw_rect(Rect2(x,y,1.5,0.75),Color("5b616c"))
				draw_rect(Rect2(x,y,1.125,0.1875),Color("a29b84"))
		if debris_kind in ["power","monitor"] and age < 2.4 and not reduced_effects:
			var alpha: float = (1.0 - age / 2.4) * 0.3
			for puff: int in range(3):
				var rise: float = fposmod(age * 7.5 + puff * 5.0,18.0)
				var at := Vector2(sin(age*2+puff)*1.5,-1.5-rise).snapped(Vector2(0.1875,0.1875))
				var size: float = 1.5 + rise * 0.13
				draw_rect(Rect2(at-Vector2.ONE*size*0.5,Vector2.ONE*size),Color(0.36,0.37,0.34,alpha))

func _ready() -> void:
	super._ready()
	if display_kind == "monitor": set_process(true)

func _process(delta: float) -> void:
	# Dano e destruição mantêm seus relógios reais; só esses estados pedem o
	# redesenho contínuo da base. Um monitor intacto atualiza a tela a12Hz.
	if is_dead or _flash > 0.0 or not _wobble.is_zero_approx():
		super._process(delta)
		if not is_dead and display_kind == "monitor": set_process(true)
		return
	if display_kind != "monitor":
		set_process(false)
		return
	# O loop barato permite reativar a opção ao vivo sem setter na classe base.
	if reduced_effects: return
	_screen_clock += delta
	_screen_elapsed += delta
	if _screen_elapsed < 1.0 / 12.0: return
	_screen_elapsed = fposmod(_screen_elapsed,1.0 / 12.0)
	# A fase continua fora da câmera, porém não reconstruímos seus40+draws.
	var screen_position: Vector2 = get_global_transform_with_canvas().origin
	if get_viewport().get_visible_rect().grow(160.0).has_point(screen_position):
		queue_redraw()

func configure(type: String) -> void:
	if type in ["archive", "glass", "power", "monitor"]: display_kind = type
	var base_kind: String = {"archive": "crate", "glass": "glass", "power": "barrel", "monitor": "crate"}[display_kind]
	super.configure(base_kind)
	match display_kind:
		"monitor":
			health = 16.0
			_dimensions = Vector2(16, 22)
		"power":
			health = 25.0
			_dimensions = Vector2(20, 27)
		_:
			pass
	_maximum = health
	if is_instance_valid(_collision):
		var shape := RectangleShape2D.new()
		shape.size = _dimensions
		_collision.shape = shape
		_collision.position = Vector2(0, -_dimensions.y * 0.5)
	queue_redraw()

func receive_damage(amount: float, impulse: Vector2, source: Node = null) -> bool:
	if not is_dead and impulse.length_squared() > 0.1: _burst_direction = impulse.normalized()
	var accepted: bool = super.receive_damage(amount, impulse, source)
	if accepted and is_dead and not _remains_created:
		_remains_created = true
		var remains := SettledRemains.new()
		remains.name = "SettledDebris%d" % serial
		remains.debris_kind = display_kind
		remains.serial = serial
		remains.reduced_effects = reduced_effects
		remains.position = position
		get_parent().add_child(remains)
	return accepted

func get_impact_material() -> String:
	return {"archive": "paper", "glass": "glass", "power": "metal", "monitor": "glass"}[display_kind]

func _draw() -> void:
	if is_dead:
		_draw_break_effect()
		return
	if display_kind == "glass":
		super._draw()
		return
	draw_set_transform(_wobble.snapped(Vector2(0.1875, 0.1875)))
	if display_kind == "monitor": _draw_monitor()
	elif display_kind == "archive": _draw_archive_details()
	else: _draw_backup_power()
	draw_set_transform(Vector2.ZERO)

func _draw_archive_details() -> void:
	# Arquivo móvel de aço pintado: tampo, frente, retorno lateral e pés distintos.
	var ink := Color("171b25")
	var light := Color("a79a84") if _flash <= 0 else Color("f4dab1")
	draw_rect(Rect2(-14, -1.125, 28, 1.125), Color(0.03,0.04,0.05,0.65))
	draw_colored_polygon(PackedVector2Array([Vector2(-14,-27.75),Vector2(-12.5,-30),Vector2(10.5,-30),Vector2(14,-27.75),Vector2(14,-2),Vector2(12,-0.75),Vector2(-12.5,-0.75),Vector2(-14,-2.25)]),ink)
	# O corte superior revela chapa dobrada e espessura de metal, sem bloco liso.
	draw_colored_polygon(PackedVector2Array([Vector2(-13.25,-27.75),Vector2(-12,-29.25),Vector2(9.75,-29.25),Vector2(12.75,-27.75)]),Color("74716d"))
	draw_rect(Rect2(-11.625,-29.25,20.625,0.1875),light)
	draw_rect(Rect2(-13.25,-27.375,21.375,24.375),Color("4b4b53"))
	draw_rect(Rect2(8.25,-27.375,4.875,24.375),Color("2c333d"))
	draw_rect(Rect2(8.25,-27.375,0.375,24.375),Color("77746d"))
	draw_rect(Rect2(12.375,-26.625,0.375,22.875),Color("1f2832"))
	# Duas gavetas recuadas: borda iluminada, rebaixo e sombra sob o puxador.
	for drawer: int in range(2):
		var y: float = -26.25 + drawer * 11.25
		draw_rect(Rect2(-12.125,y,19.125,10.3125),ink)
		draw_rect(Rect2(-11.75,y+0.375,18.375,9.1875),Color("57565c") if drawer == 0 else Color("494b54"))
		draw_rect(Rect2(-11.375,y+0.375,17.625,0.1875),Color("999080"))
		draw_rect(Rect2(-11.75,y+0.75,0.375,8.4375),Color("68666b"))
		draw_rect(Rect2(6.0625,y+0.75,0.5625,8.625),Color("30363e"))
		draw_rect(Rect2(-11.375,y+9.1875,17.625,0.375),Color("292f3a"))
		# Porta-etiqueta: papel gasto, aro escovado, código e carimbo de arquivo.
		draw_rect(Rect2(-8.625,y+1.3125,9,3.1875),Color("242b35"))
		draw_rect(Rect2(-8.25,y+1.5,8.25,2.625),Color("b5aa8f"))
		draw_rect(Rect2(-7.875,y+1.6875,7.5,0.1875),Color("dfccb0"))
		for row: int in range(3):
			draw_rect(Rect2(-7.5,y+2.0625+row*0.5625,4.875-row*0.9375,0.1875),Color("55585a"))
		draw_rect(Rect2(-1.875,y+3.1875,1.125,0.375),Color("855a50"))
		# Pega com extremidades presas; reflexão curta evita o aspecto vetorial.
		draw_rect(Rect2(-7.125,y+5.625,6.375,2.625),Color("272f38"))
		draw_rect(Rect2(-6.75,y+5.8125,5.625,0.375),Color("a49b86"))
		draw_rect(Rect2(-6.75,y+6.1875,0.5625,1.125),Color("6a7071"))
		draw_rect(Rect2(-1.6875,y+6.1875,0.5625,1.125),Color("6a7071"))
		draw_rect(Rect2(-6.1875,y+6.375,4.5,0.5625),Color("40474e"))
		draw_rect(Rect2(-6.1875,y+7.125,4.5,0.375),Color("171e29"))
		# Uma fechadura e três riscos agrupados no canto de abertura.
		draw_rect(Rect2(3.1875,y+2.0625,1.5,1.5),Color("8c8b80"))
		draw_rect(Rect2(3.75,y+2.4375,0.375,0.75),Color("242b35"))
		for scratch: int in range(3):
			draw_rect(Rect2(2.25+scratch*0.75,y+7.875+scratch*0.375,1.5,0.1875),Color("898173"))
	# Retorno lateral rebaixado, ferragens e desgaste apenas onde há contato.
	draw_rect(Rect2(9.375,-23.625,2.25,17.625),Color("343b45"))
	draw_rect(Rect2(9.375,-23.625,0.1875,17.625),Color("555961"))
	for y: float in [-25.875,-15.1875,-4.5]:
		draw_rect(Rect2(10.125,y,1.3125,0.5625),Color("646970"))
		draw_rect(Rect2(10.3125,y,0.5625,0.1875),Color("b0a28b"))
	for rivet: Vector2 in [Vector2(-12.75,-27),Vector2(12,-27),Vector2(-12.75,-3),Vector2(12,-3)]:
		_fastener(rivet)
	for chip: int in range(14):
		var x: float = -12.0 + float((chip * 11 + serial * 3) % 43) * 0.5625
		var y: float = -28.5 if chip < 7 else -3.1875
		draw_rect(Rect2(x,y,0.75+float(chip%3)*0.375,0.1875),Color("a08b70") if chip%2==0 else Color("323943"))
	draw_rect(Rect2(-12.375,-2.625,24.75,1.125),Color("252d37"))
	draw_rect(Rect2(-11.625,-2.625,22.875,0.1875),Color("78756e"))
	for x: float in [-11.25,9.0]:
		draw_rect(Rect2(x,-1.5,2.25,1.5),ink)
		draw_rect(Rect2(x+0.375,-1.5,1.3125,0.375),Color("6a6b67"))
	# Documentação deixada em cima: pilha de folhas com quinas desalinhadas.
	draw_rect(Rect2(-6.1875,-30.9375,9.375,1.5),Color("272b34"))
	for paper: int in range(3):
		draw_rect(Rect2(-5.8125+float(paper%2)*0.375,-31.3125+paper*0.375,8.25,0.1875),Color("c9bca0"))
	draw_rect(Rect2(-5.25,-31.5,5.0625,0.1875),Color("e0ccb0"))
	if health < _maximum:
		draw_polyline(PackedVector2Array([Vector2(2.25,-23.25),Vector2(1.125,-21.75),Vector2(3,-19.875),Vector2(2.625,-17.625)]),Color("252b36"),0.375)
		draw_rect(Rect2(1.875,-22.875,0.75,0.1875),Color("ab9981"))

func _fastener(at: Vector2) -> void:
	draw_rect(Rect2(at,Vector2(0.9375,0.9375)),Color("222a33"))
	draw_rect(Rect2(at+Vector2(0.1875,0.1875),Vector2(0.5625,0.375)),Color("a59a87"))
	draw_rect(Rect2(at+Vector2(0.375,0.1875),Vector2(0.1875,0.5625)),Color("565d61"))

func _draw_monitor() -> void:
	var ink := Color("171a1e")
	var highlight := Color("beb7a3") if _flash <= 0 else Color("f4dab1")
	draw_rect(Rect2(-7.5, -22, 14.25, 17.25), ink)
	draw_rect(Rect2(-6.75, -21.25, 12.75, 15.75), Color("65616a"))
	draw_rect(Rect2(-6.375, -21, 11.625, 0.375), highlight)
	draw_rect(Rect2(4.875, -20.625, 1.125, 14.25), Color("353b49"))
	draw_rect(Rect2(-6, -20.125, 10.125, 11.625), Color("292e31"))
	draw_rect(Rect2(-5.25, -19.375, 8.625, 10.125), Color("29464a"))
	draw_rect(Rect2(-4.875, -19, 7.875, 0.375), Color("5d7673"))
	for row: int in range(4):
		var width: float = 3.0 + float((serial + row + int(_screen_clock * 1.5)) % 4) * 0.75
		draw_rect(Rect2(-4.5, -17.5 + row * 1.875, width, 0.375), Color("a0b18a") if row == 0 else Color("6b9290"))
	# Atualização de texto em degraus, nunca um clarão de toda a tela.
	var cursor_x: float = -4.5 + float(int(_screen_clock * 3.0) % 7) * 0.75
	draw_rect(Rect2(cursor_x, -10.0, 0.5625, 0.5625), Color("b8c49d"))
	if health < _maximum:
		# O primeiro impacto deixa uma estrela no vidro e uma linha de sinal
		# interrompida; o objeto continua fornecendo a proteção física restante.
		var crack := PackedVector2Array([Vector2(-2.625,-19),Vector2(-1.125,-16.875),Vector2(-2.25,-15.75),Vector2(0,-13.875),Vector2(-0.75,-9.75)])
		draw_polyline(crack,ink,0.375)
		draw_line(Vector2(-1.125,-16.875),Vector2(1.5,-17.625),Color("a6b4a4"),0.1875)
		draw_line(Vector2(-2.25,-15.75),Vector2(-4.5,-14.625),Color("a6b4a4"),0.1875)
		draw_rect(Rect2(-4.875,-12.75,3.75,0.375),Color("657e76"))
	draw_rect(Rect2(-5.625, -7.75, 9.375, 1.5), Color("585c67"))
	draw_rect(Rect2(2.25, -7.375, 0.75, 0.375), Color("8eae76"))
	draw_rect(Rect2(-1.875, -5.625, 3.375, 3.375), ink)
	draw_rect(Rect2(-1.5, -5.25, 1.875, 2.625), Color("797b7b"))
	draw_rect(Rect2(-5.25, -2.25, 9.75, 1.5), ink)
	draw_rect(Rect2(-4.5, -2.25, 7.875, 0.375), highlight)
	draw_rect(Rect2(-7.5, -0.75, 14.25, 0.75), Color(0.03,0.04,0.04,0.5))
	# Cabo enrolado na faixa de chão: decoração, não obstáculo adicional.
	draw_polyline(PackedVector2Array([Vector2(5.25,-5.625),Vector2(8.25,-4.125),Vector2(8.625,-1.125),Vector2(5.625,-0.375),Vector2(3.75,-1.125)]), ink, 0.375)

func _draw_backup_power() -> void:
	var ink := Color("161d29")
	var edge := Color("a99c83") if _flash <= 0 else Color("f4dab1")
	draw_rect(Rect2(-10,-0.375,20,0.75),Color(0.03,0.04,0.06,0.6))
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-25.875),Vector2(-8.875,-27),Vector2(7.5,-27),Vector2(10,-25.5),Vector2(10,-1.125),Vector2(-10,-1.125)]),ink)
	# Frente de aço cinza e lateral escura, com tampa biselada e moldura interna.
	draw_colored_polygon(PackedVector2Array([Vector2(-9.25,-25.875),Vector2(-8.5,-26.4375),Vector2(7.125,-26.4375),Vector2(8.625,-25.875)]),Color("77756e"))
	draw_rect(Rect2(-8.5,-26.4375,15,0.1875),edge)
	draw_rect(Rect2(-9.25,-25.5,15.9375,23.4375),Color("4e5058"))
	draw_rect(Rect2(-8.875,-25.5,0.375,22.875),Color("858078"))
	draw_rect(Rect2(6.875,-25.5,2.4375,23.4375),Color("2d3641"))
	draw_rect(Rect2(7.0625,-25.3125,0.1875,22.5),Color("777974"))
	draw_rect(Rect2(-8.125,-24.5625,13.6875,21.1875),Color("272f3a"))
	draw_rect(Rect2(-7.75,-24.1875,12.9375,20.25),Color("55565a"))
	draw_rect(Rect2(-7.75,-24.1875,12.5625,0.1875),Color("928b7d"))
	# Console com display, três teclas e chave: risco elétrico tem etiqueta própria.
	draw_rect(Rect2(-6.8125,-23.0625,10.875,5.8125),Color("192530"))
	draw_rect(Rect2(-6.4375,-22.6875,7.125,2.0625),Color("394b4f"))
	draw_rect(Rect2(-6.25,-22.6875,6.75,0.1875),Color("71827b"))
	for digit: int in range(4):
		var x: float = -5.625 + digit*1.3125
		draw_rect(Rect2(x,-22.125,0.75,0.1875),Color("afbb9b"))
		draw_rect(Rect2(x+0.5625,-21.9375,0.1875,0.5625),Color("afbb9b"))
		draw_rect(Rect2(x,-21.375,0.75,0.1875),Color("afbb9b"))
	for button: int in range(3):
		draw_rect(Rect2(-5.8125+button*1.6875,-19.6875,0.9375,0.9375),Color("8e8778") if button!=2 else Color("a27a5c"))
		draw_rect(Rect2(-5.625+button*1.6875,-19.5,0.375,0.1875),Color("c8b599"))
	draw_rect(Rect2(2.0625,-22.3125,0.9375,3),Color("5a6263"))
	draw_rect(Rect2(2.4375,-21.75,0.375,1.6875),Color("b0a58d"))
	# Venezianas recuadas, com lábio claro e sombra profunda por fileira.
	for row: int in range(5):
		var y: float = -15.75 + row*1.875
		draw_rect(Rect2(-6.5625,y,10.125,1.3125),Color("222c38"))
		draw_rect(Rect2(-6.375,y,9.75,0.1875),Color("a09580"))
		draw_rect(Rect2(-6.1875,y+0.375,9.375,0.375),Color("596068"))
		draw_rect(Rect2(-5.8125,y+0.9375,8.8125,0.1875),Color("151e2c"))
	# Papel adesivo gasto com pictograma e traços de identificação, 1 pixel fino.
	draw_rect(Rect2(0.5625,-6.375,3.9375,2.8125),Color("342e2a"))
	draw_rect(Rect2(0.75,-6.1875,3.375,2.25),Color("bea06c"))
	draw_colored_polygon(PackedVector2Array([Vector2(1.875,-6),Vector2(1.3125,-4.875),Vector2(2.0625,-4.875),Vector2(1.6875,-4.125),Vector2(3,-5.25),Vector2(2.25,-5.25)]),Color("323334"))
	draw_rect(Rect2(-6.5625,-5.625,5.25,1.125),Color("b3ac96"))
	for line: int in range(3):
		draw_rect(Rect2(-6.1875,-5.4375+line*0.375,3.75-line*0.75,0.1875),Color("5c5b55"))
	for rivet: Vector2 in [Vector2(-8.625,-24.9375),Vector2(4.875,-24.9375),Vector2(-8.625,-3),Vector2(4.875,-3)]:
		_fastener(rivet)
	# Iluminação quente da recepção rebate só no bordo; sujeira segue as juntas.
	for chip: int in range(10):
		var x: float = -7.875 + float((chip*7+serial)%29)*0.375
		var y: float = -25.125 if chip<5 else -2.625
		draw_rect(Rect2(x,y,0.9375,0.1875),Color("91816c") if chip%2==0 else Color("323944"))
	for row: int in range(5):
		draw_rect(Rect2(7.875,-20.625+row*3.375,0.5625,1.875),Color("182330"))
	for x: float in [-7.875,5.0625]:
		draw_rect(Rect2(x,-1.875,2.4375,1.875),ink)
		draw_rect(Rect2(x+0.375,-1.875,1.5,0.375),Color("767871"))
	if health < _maximum:
		draw_polyline(PackedVector2Array([Vector2(7.5,-19.5),Vector2(8.4375,-18),Vector2(7.875,-15.75)]),Color("bd9e77"),0.375)

func _draw_break_effect() -> void:
	var progress: float = clampf(_effect_age / EFFECT_LIFETIME, 0.0, 1.0)
	var amount: int = 4 if reduced_effects else 12
	var alpha: float = (1.0 - progress) * (0.6 if reduced_effects else 1.0)
	var center := Vector2(0, -_dimensions.y * 0.5)
	if display_kind == "power":
		# Peças radiais e fumaça em volumes curtos, não uma linha ou flash de tela.
		for lobe: int in range(5 if not reduced_effects else 2):
			var at: Vector2 = center + Vector2((lobe - 2) * 4.5, -3 - (lobe % 3) * 4.5) * progress
			var size: float = 5.0 + progress * 12.0
			draw_rect(Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(0.29,0.26,0.23,alpha * 0.65))
	for index: int in range(amount):
		var angle: float = -PI + float(index) * TAU / float(amount)
		var direction := Vector2.from_angle(angle)
		var speed: float = 15.0 + float((index * 7 + serial) % 17)
		var at: Vector2 = center + (direction * speed + _burst_direction * 8.0) * progress + Vector2(0, progress * progress * 18.0)
		var rotation: float = float(index) * 0.7 + progress * (3.0 if index % 2 == 0 else -4.0)
		draw_set_transform(at.snapped(Vector2(0.1875,0.1875)), rotation)
		if display_kind == "glass":
			draw_colored_polygon(PackedVector2Array([Vector2(-1.5,-2.25),Vector2(1.875,-0.375),Vector2(-0.375,2.25)]),Color(0.58,0.72,0.75,alpha))
			draw_line(Vector2(-1.5,-2.25),Vector2(1.875,-0.375),Color(0.83,0.88,0.82,alpha),0.1875)
		elif display_kind == "archive":
			draw_rect(Rect2(-2.25,-1.5,4.5,3), Color(0.81,0.76,0.62,alpha))
			draw_rect(Rect2(-1.5,-0.75,2.625,0.1875),Color(0.39,0.41,0.35,alpha))
			draw_rect(Rect2(-1.5,0,1.875,0.1875),Color(0.39,0.41,0.35,alpha))
		else:
			draw_rect(Rect2(-1.125,-1.5,2.25,3), Color(0.47,0.49,0.54,alpha))
			draw_rect(Rect2(-0.9375,-1.3125,1.5,0.375),Color(0.84,0.77,0.58,alpha))
		draw_set_transform(Vector2.ZERO)
