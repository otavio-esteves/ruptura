extends "res://game/world/levels/combat_director.gd"
## Cinco confrontos curtos; todo estado da abertura fica apenas em memória.
signal archive_requested
signal encounter_changed(index: int, title: String)
const CORRIDOR_PROP = preload("res://game/world/interactables/corridor_prop.tscn")
const EXIT := Vector2(2019, 620)
const START := Vector2(36, 620)
const ENCOUNTERS: Array[Dictionary] = [
	{"title": "RECEPÇÃO", "trigger_x": 175.0, "gate_x": 365.0, "reward_x": 382.0, "enemies": [{"kind":"recruit","x":263.0}]},
	{"title": "OPERAÇÕES", "trigger_x": 560.0, "gate_x": 775.0, "reward_x": 794.0, "enemies": [{"kind":"scout","x":640.0},{"kind":"recruit","x":678.0}]},
	{"title": "ARQUIVO", "trigger_x": 970.0, "gate_x": 1180.0, "reward_x": 1203.0, "enemies": [{"kind":"recruit","x":1045.0},{"kind":"scout","x":1108.0}]},
	{"title": "LOUNGE EXECUTIVO", "trigger_x": 1375.0, "gate_x": 1587.0, "reward_x": 1606.0, "enemies": [{"kind":"scout","x":1455.0},{"kind":"recruit","x":1493.0}]},
	{"title": "SEGURANÇA", "trigger_x": 1770.0, "gate_x": 1988.0, "reward_x": 2005.0, "enemies": [{"kind":"recruit","x":1857.0},{"kind":"scout","x":1890.0}]},
]
var _exit_requested: bool = false
var _seen_zones: Dictionary = {}
var _dropped_rewards: Dictionary = {}
var _arena: Node2D

func setup(actor: CharacterBody2D, _checkpoint: Dictionary, audio: Node, easier: bool) -> void:
	player = actor
	sound_bank = audio
	assisted = easier
	player.assisted = easier
	player.reset_to(START)
	_arena = get_parent() as Node2D
	_spawn_props()
	_spawn_pickups()
	if _arena.has_method("reset_gates"): _arena.call("reset_gates")
	_set_radio("LIA: Saia do elevador. Os arquivos móveis protegem o corpo; o que está no fundo é cenário.", 5.0)
	_update_objective()

func encounter_count() -> int:
	return ENCOUNTERS.size()

func encounter_layout(index: int) -> Dictionary:
	var value: Dictionary = ENCOUNTERS[clampi(index,0,ENCOUNTERS.size()-1)].duplicate(true)
	value["spawn"] = Vector2(float(value.trigger_x), 620)
	value["approach_spawn"] = Vector2(float(value.trigger_x) - 42.0, 620)
	value["exit_position"] = EXIT
	return value

func zone_title_at(x: float) -> String:
	if is_instance_valid(_arena) and _arena.has_method("zone_title_at"):
		return str(_arena.call("zone_title_at",x))
	return "CORREDOR"

func preview_start_encounter(index: int) -> void:
	# API de revisão: não é um comando do jogador e nunca toca persistência.
	for child: Node in get_children():
		if child.is_in_group("enemies"):
			remove_child(child)
			child.queue_free()
	stage = clampi(index,0,ENCOUNTERS.size()-1)
	active_enemies = 0
	encounter_started = false
	transition_remaining = -1.0
	_exit_requested = false
	if is_instance_valid(_arena) and _arena.has_method("reset_gates"):
		_arena.call("reset_gates",stage)
	player.reset_to(encounter_layout(stage).spawn)
	player.weapon_controller.reset_loadout()
	if stage >= 3: player.weapon_controller.unlock_shotgun()
	_begin_encounter()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player): return
	elapsed += delta
	radio_remaining = maxf(0.0,radio_remaining-delta)
	if player.is_dead: return
	var zone_index: int = clampi(int(player.position.x / 407.25),0,4)
	if not _seen_zones.has(zone_index):
		_seen_zones[zone_index] = true
		if not encounter_started: _update_objective()
	if stage < ENCOUNTERS.size() and not encounter_started and player.position.x >= float(ENCOUNTERS[stage].trigger_x):
		_begin_encounter()
	if stage == ENCOUNTERS.size() and not _exit_requested and player.position.distance_to(EXIT) < 24.0 and Input.is_action_just_pressed("interact"):
		_exit_requested = true
		archive_requested.emit()

func _begin_encounter() -> void:
	if encounter_started or stage >= ENCOUNTERS.size(): return
	encounter_started = true
	var definition: Dictionary = ENCOUNTERS[stage]
	for enemy: Dictionary in definition.enemies:
		_spawn_enemy(str(enemy.kind),Vector2(float(enemy.x),620))
	_set_radio([
		"LIA: Um guarda. Use o aviso para escolher entre agachar, avançar ou abrir a cobertura.",
		"LIA: Vidro à frente. Quebre a divisória ou salte; o batedor vai tentar encurtar a distância.",
		"LIA: Bateria de emergência entre os guardas. A etiqueta marca o risco da explosão.",
		"LIA: Espaço estreito, duas ameaças. Use os arquivos antes que o batedor chegue.",
		"LIA: Último controle de acesso. Limpe a passagem; a porta está logo depois."
	][stage],5.0)
	encounter_changed.emit(stage,str(definition.title))
	_update_objective()

func _spawn_enemy(kind: String, location: Vector2) -> void:
	var enemy: CharacterBody2D = ENEMY.instantiate()
	enemy.position = location
	enemy.configure(kind,player,assisted)
	enemy.navigation_links = _links()
	enemy.set("require_visible_engagement",true)
	enemy.set("preferred_range_override",Vector2(72,110))
	enemy.set_meta("corridor_encounter",stage)
	add_child(enemy)
	active_enemies += 1
	enemy.died.connect(_on_enemy_died)
	enemy.feedback.connect(func(kind: String, where: Vector2) -> void:
		if is_instance_valid(sound_bank): sound_bank.play(kind,where)
	)

func _on_enemy_died(enemy: Node) -> void:
	if int(enemy.get_meta("corridor_encounter",-1)) != stage: return
	active_enemies = maxi(0,active_enemies-1)
	enemies_defeated += 1
	if active_enemies > 0:
		_update_objective()
		return
	var cleared: int = stage
	stage += 1
	encounter_started = false
	if is_instance_valid(_arena) and _arena.has_method("set_gate_open"):
		_arena.call("set_gate_open",cleared,true)
	# Recuperação parcial dá um respiro sem apagar o custo de cada troca de tiros.
	player.heal(15.0)
	player.weapon_controller.add_ammo(10)
	if not _dropped_rewards.has(cleared):
		_dropped_rewards[cleared] = true
		if cleared == 1: _pickup("health",Vector2(float(ENCOUNTERS[cleared].reward_x),620))
		elif cleared == 2: _pickup("shotgun",Vector2(1248,620))
	_set_radio("LIA: Caminho livre. O controle de acesso está recolhendo." if stage < ENCOUNTERS.size() else "LIA: Saída liberada. E / ↑ junto à porta para retomar o Arquivo Morto.",4.5)
	if is_instance_valid(sound_bank): sound_bank.play("clear")
	_update_objective()

func _spawn_props() -> void:
	var definitions: Array[Array] = [
		["monitor",125.0,""], ["archive",224.0,"ammo"],
		["archive",586.0,""], ["glass",620.0,""], ["monitor",733.0,"ammo"],
		["archive",1014.0,""], ["power",1090.0,""], ["glass",1147.0,""],
		["archive",1420.0,"ammo"], ["monitor",1535.0,""],
		["glass",1815.0,""], ["archive",1940.0,""],
	]
	for index: int in range(definitions.size()):
		var entry: Array = definitions[index]
		var prop: StaticBody2D = CORRIDOR_PROP.instantiate()
		prop.set("display_kind",str(entry[0]))
		prop.set("serial",index+1)
		prop.position = Vector2(float(entry[1]),620)
		prop.set_meta("drop_kind",str(entry[2]))
		prop.reduced_effects = bool(player.get("reduced_effects"))
		add_child(prop)
		prop.destroyed.connect(_on_prop_destroyed)

func _on_prop_destroyed(prop: Node) -> void:
	var drop: String = str(prop.get_meta("drop_kind",""))
	if not drop.is_empty() and not bool(prop.get_meta("loot_released",false)):
		prop.set_meta("loot_released",true)
		_pickup(drop,(prop as Node2D).position + Vector2(0,-2))
	if prop.get("kind") == "barrel" and is_instance_valid(sound_bank): sound_bank.play("explosion")

func _spawn_pickups() -> void:
	_pickup("ammo",Vector2(431,620))
	_pickup("health",Vector2(879,620))
	_pickup("ammo",Vector2(1667,620))

func _links() -> Array[Dictionary]:
	return []

func _update_objective() -> void:
	if stage >= ENCOUNTERS.size():
		objective = "SAÍDA · E / ↑ junto à porta para retomar Cinzas"
	elif encounter_started:
		objective = "%s · %d ameaça(s) · controle %d/5" % [str(ENCOUNTERS[stage].title),active_enemies,stage+1]
	else:
		objective = "%s · siga para leste · %d/5 controles liberados" % [zone_title_at(player.position.x) if is_instance_valid(player) else "RECEPÇÃO",stage]
	message_changed.emit(objective)

func _draw() -> void:
	# O transmissor do laboratório herdado não pertence a este corredor.
	pass
