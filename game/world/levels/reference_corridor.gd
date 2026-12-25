extends Node2D
## Cinco recintos corporativos contínuos; arte recortada atrás da faixa de circulação.
## O mobiliário pintado permanece recuado. Só props instanciados e portões colidem.
const ART: Texture2D = preload("res://assets/art/reference/office-corridor.png")
const OPERATIONS: Texture2D = preload("res://assets/art/environments/operations-floor-v1.png")
const ARCHIVE: Texture2D = preload("res://assets/art/environments/archive-lobby-v1.png")
const BOARDROOM: Texture2D = preload("res://assets/art/environments/boardroom-floor-v1.png")
const GATE = preload("res://game/world/interactables/corridor_gate.gd")
const ART_SCALE: float = 0.1875
const FLOOR_Y: float = 620.0
const ART_FLOOR_Y: float = 584.0
const ORIGINAL_WIDTH: float = 407.25
const WIDTH: float = ORIGINAL_WIDTH * 5.0
const CEILING_Y: float = 539.0
const ZONE_TITLES: Array[String] = ["RECEPÇÃO", "OPERAÇÕES", "ARQUIVO", "LOUNGE EXECUTIVO", "SEGURANÇA / SAÍDA"]
const GATE_POSITIONS: Array[float] = [365.0, 775.0, 1180.0, 1587.0, 1988.0]
var world_bounds := Rect2(0, 0, WIDTH, 720)
var spawn_position := Vector2(36, FLOOR_Y)
var navigation_links: Array[Dictionary] = []
var gates: Array[StaticBody2D] = []
var _panels: Array[Dictionary] = []
var reduced_effects: bool = false:
	set(value):
		reduced_effects = value
		if is_instance_valid(_atmosphere): _atmosphere.reduced_effects = value
		if is_inside_tree():
			for remains: Node in get_tree().get_nodes_in_group("corridor_remains"):
				remains.set("reduced_effects", value)
var _atmosphere: OfficeAtmosphere

class OfficeAtmosphere:
	extends Node2D
	# Camada pequena independente: animações nunca redesenham os panoramas bitmap.
	var reduced_effects: bool = false:
		set(value):
			reduced_effects = value
			set_process(not value)
			queue_redraw()
	var clock: float = 0.0
	var _draw_clock: float = 0.0
	func _process(delta: float) -> void:
		clock += delta
		_draw_clock += delta
		if _draw_clock >= 1.0 / 12.0:
			_draw_clock = 0.0
			queue_redraw()
	func _draw() -> void:
		for zone: int in range(5):
			var x: float = float(zone) * 407.25
			_draw_vent(Vector2(x + 139.5, 550.5), zone)
			_draw_zone_activity(x, zone)
			# Sinal de circuito do andar: discreto e estável com efeitos reduzidos.
			var status := Color("769786")
			if not reduced_effects and int(clock * 2.0 + zone) % 6 == 0: status = Color("a9b28a")
			draw_rect(Rect2(x + 219, 552, 5.25, 3.375), Color("202a2e"))
			draw_rect(Rect2(x + 220.125, 552.9375, 0.75, 0.75), status)
			draw_rect(Rect2(x + 222, 552.9375, 1.3125, 0.375), Color("58716a"))
			if reduced_effects: continue
			# Uma única folha por recinto; cai do arquivo e pousa na pedra.
			var phase: float = fposmod(clock * 0.11 + float(zone) * 0.173, 1.0)
			if phase < 0.62:
				var descent: float = phase / 0.62
				var flutter: float = sin(descent * TAU * 2.0 + zone)
				var at := Vector2(x + 292.5 + flutter * 2.25, 588 + descent * 31)
				at = at.snapped(Vector2(0.1875, 0.1875))
				draw_rect(Rect2(at, Vector2(1.5 + absf(flutter) * 1.5, 0.5625)), Color("b9b29a"))
				draw_rect(Rect2(at + Vector2(0.375, 0.1875), Vector2(0.75, 0.1875)), Color("807e6d"))
	func _draw_zone_activity(x: float, zone: int) -> void:
		var phase: float = 0.0 if reduced_effects else clock
		var ink := Color("20272c")
		var edge := Color("949486")
		match zone:
			0:
				# Relógio da recepção: o ponteiro avança em segundos inteiros.
				var center := Vector2(x + 313.5, 559.5)
				draw_rect(Rect2(center - Vector2.ONE * 4.5, Vector2.ONE * 9.0), ink)
				draw_rect(Rect2(center - Vector2.ONE * 3.75, Vector2.ONE * 7.5), Color("aa9f87"))
				for tick: int in range(4):
					var mark: Vector2 = center + Vector2.from_angle(tick * PI * 0.5) * 2.8125
					draw_rect(Rect2(mark.snapped(Vector2.ONE * 0.1875), Vector2.ONE * 0.5625), ink)
				draw_line(center,center + Vector2(-1.5,-1.875),ink,0.5625)
				draw_line(center,center + Vector2.from_angle(floorf(phase) * TAU / 60.0 - PI * 0.5) * 2.8125,Color("795b4c"),0.375)
			1:
				# Impressora de parede: uma folha avança pela bandeja e é recolhida.
				var at := Vector2(x + 316.5, 586.5)
				draw_rect(Rect2(at, Vector2(13.5, 9)), ink)
				draw_rect(Rect2(at + Vector2(0.75,0.75),Vector2(11.625,6.375)),Color("66696b"))
				draw_rect(Rect2(at + Vector2(1.125,0.75),Vector2(10.875,0.375)),edge)
				draw_rect(Rect2(at + Vector2(2.25,4.125),Vector2(8.25,1.125)),ink)
				var feed: float = 1.125 if reduced_effects else minf(fposmod(phase * 0.65, 5.0),3.0)
				draw_rect(Rect2(at + Vector2(3,4.875),Vector2(6.75,feed)),Color("c9bea4"))
				draw_rect(Rect2(at + Vector2(3.75,5.0625),Vector2(4.125,minf(feed,0.1875))),Color("77786d"))
			2:
				# Identificação dos armários: nenhum clarão sobre as ameaças.
				for cabinet: int in range(3):
					var at := Vector2(x + 312 + cabinet * 9, 566.25)
					draw_rect(Rect2(at,Vector2(6.75,3)),ink)
					draw_rect(Rect2(at + Vector2(0.5625,0.5625),Vector2(4.5,0.375)),edge)
					var active: bool = cabinet == int(phase * 0.35) % 3
					draw_rect(Rect2(at + Vector2(5.25,1.5),Vector2.ONE * 0.5625),Color("809984") if active else Color("45554e"))
			3:
				# Persiana: cordão e peso oscilam com o ar, com raiz imóvel.
				var root := Vector2(x + 328.5, 558)
				var tip: Vector2 = root + Vector2(sin(phase * 1.15) * 0.9375,18.75)
				tip = tip.snapped(Vector2.ONE * 0.1875)
				draw_line(root,tip,Color("8e8b7c"),0.1875)
				draw_rect(Rect2(tip - Vector2(0.375,0),Vector2(0.9375,1.875)),ink)
				draw_rect(Rect2(tip,Vector2(0.375,1.5)),edge)
			4:
				# Câmera decorativa move o cabeçote lentamente; não é um sensor.
				var at := Vector2(x + 322.5, 554.25)
				draw_rect(Rect2(at + Vector2(1.875,-2.25),Vector2(1.125,3.375)),ink)
				var pan: float = snappedf(sin(phase * 0.5) * 0.16,0.04)
				draw_set_transform(at,pan)
				draw_rect(Rect2(-5.25,0,9.75,3.75),ink)
				draw_rect(Rect2(-4.875,0.375,8.625,2.625),Color("626b68"))
				draw_rect(Rect2(-4.5,0.375,7.875,0.375),edge)
				draw_rect(Rect2(-5.25,0.9375,1.125,1.875),Color("17252a"))
				draw_rect(Rect2(2.8125,1.875,0.5625,0.5625),Color("829c80"))
				draw_set_transform(Vector2.ZERO)
	func _draw_vent(at: Vector2, zone: int) -> void:
		draw_rect(Rect2(at - Vector2(4.5, 4.5), Vector2(9, 9)), Color("1e272b"))
		draw_rect(Rect2(at - Vector2(4.125, 4.125), Vector2(8.25, 0.375)), Color("7b8177"))
		draw_rect(Rect2(at - Vector2(3.375, 3.375), Vector2(6.75, 6.75)), Color("363e3e"))
		var angle: float = (0.4 if reduced_effects else clock * 1.7) + zone * 0.7
		for blade: int in range(3):
			var direction := Vector2.from_angle(angle + float(blade) * TAU / 3.0)
			var tip: Vector2 = (at + direction * 2.8125).snapped(Vector2(0.1875,0.1875))
			draw_line(at, tip, Color("777e72"), 0.9375)
		# A grade fixa passa à frente das pás.
		for row: int in range(4):
			draw_rect(Rect2(at.x - 3.375, at.y - 2.8125 + row * 1.875, 6.75, 0.375), Color("263035"))
		draw_rect(Rect2(at - Vector2(0.5625,0.5625), Vector2(1.125,1.125)), Color("a19b85"))

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface("Floor", Rect2(0, FLOOR_Y, WIDTH, 100))
	_surface("West", Rect2(-16, 0, 16, 720))
	_surface("East", Rect2(WIDTH, 0, 16, 720))
	_surface("Ceiling", Rect2(0, 0, WIDTH, CEILING_Y))
	_compose_panorama()
	_atmosphere = OfficeAtmosphere.new()
	_atmosphere.name = "OfficeAtmosphere"
	_atmosphere.reduced_effects = reduced_effects
	add_child(_atmosphere)
	for index: int in range(GATE_POSITIONS.size()):
		var gate: StaticBody2D = GATE.new()
		gate.name = "SecurityGate%d" % (index + 1)
		gate.position = Vector2(GATE_POSITIONS[index], FLOOR_Y)
		gate.set("gate_number", index + 1)
		add_child(gate)
		gates.append(gate)
	queue_redraw()

func _surface(title: String, rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.name = title
	body.position = rect.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _compose_panorama() -> void:
	_panels.clear()
	# Só a entrada contém elevador; o recorte com a saída é reservado ao final.
	_panel(ART, 0, 1610, ART_FLOOR_Y)
	_panel(OPERATIONS, 1440, 562, 600)
	_panel(OPERATIONS, 0, 2172, 600)
	# Bancos de arquivo com conjuntos diferentes: sem repetir o balcão de recepção.
	_panel(ARCHIVE, 1000, 820, 600)
	_panel(OPERATIONS, 0, 760, 600)
	_panel(ARCHIVE, 1200, 592, 600)
	_panel(BOARDROOM, 0, 2172, 600)
	_panel(OPERATIONS, 520, 1520, 600)
	_panel(ART, 1520, 652, ART_FLOOR_Y)
	assert(is_equal_approx(float(_panels.back().x) + float(_panels.back().width), WIDTH))

func _panel(texture: Texture2D, source_x: int, source_width: int, floor_source: float) -> void:
	var at: float = 0.0 if _panels.is_empty() else float(_panels.back().x) + float(_panels.back().width)
	_panels.append({"texture": texture, "source_x": source_x, "source_width": source_width, "floor_source": floor_source, "x": at, "width": source_width * ART_SCALE})

func zone_title_at(x: float) -> String:
	return ZONE_TITLES[clampi(int(x / ORIGINAL_WIDTH), 0, ZONE_TITLES.size() - 1)]

func set_gate_open(index: int, opened: bool) -> void:
	if index < 0 or index >= gates.size(): return
	gates[index].call("set_open", opened)

func reset_gates(cleared_count: int = 0) -> void:
	for index: int in range(gates.size()):
		gates[index].call("set_open", index < cleared_count, true)

func _draw() -> void:
	draw_rect(world_bounds, Color.BLACK)
	for panel: Dictionary in _panels:
		var texture: Texture2D = panel.texture
		var height: float = float(panel.floor_source) * ART_SCALE
		var destination := Rect2(float(panel.x), FLOOR_Y - height, float(panel.width), height)
		var region := Rect2(float(panel.source_x), 0, float(panel.source_width), float(panel.floor_source))
		draw_texture_rect_region(texture, destination, region)
	# Uma única pedra na circulação mantém o apoio e a linha de frente inequívocos.
	for index: int in range(5):
		var at: float = index * ORIGINAL_WIDTH
		draw_texture_rect_region(ART, Rect2(at, FLOOR_Y, ORIGINAL_WIDTH, 26.25), Rect2(0, ART_FLOOR_Y, 2172, 140))
	# Pilares pintados escondem cortes arquitetônicos, nunca criam plataformas.
	for index: int in range(1, _panels.size()):
		var x: float = float(_panels[index].x)
		draw_texture_rect_region(ARCHIVE, Rect2(x - 4.875, 518.0, 9.75, 102.0), Rect2(0, 56, 52, 544))
		# Contato na pedra, sem aresta superior que prometa um piso no fundo.
		draw_rect(Rect2(x - 4.875, FLOOR_Y, 9.75, 0.375), Color("3b3533"))
	_draw_wayfinding()

func _draw_wayfinding() -> void:
	for index: int in range(ZONE_TITLES.size()):
		var x: float = index * ORIGINAL_WIDTH + 20.0
		var short_name: String = ["01 / RECEPÇÃO", "02 / OPERAÇÕES", "03 / ARQUIVO", "04 / DIRETORIA", "05 / SEGURANÇA"][index]
		var width: float = 70.0 if index != 3 else 77.0
		draw_rect(Rect2(x, 547, width, 8), Color("202126"))
		draw_rect(Rect2(x + 0.375, 547.375, width - 0.75, 0.375), Color("8d7961"))
		draw_rect(Rect2(x + 1, 548, 1.125, 6), Color("aa8960"))
		draw_string(ThemeDB.fallback_font, Vector2(x + 4, 553), short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color("bfb59c"))
