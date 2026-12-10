# GameState.gd
# Estado centralizado de la partida para Transformers Tactical Skirmish.
#
# Esta clase NO hereda de Node y no depende del render 3D ni de ninguna escena.
# Es la fuente única de verdad: visual, UI e IA solo LEEN este estado, nunca lo duplican.
#
# Diseñado para funcionar primero en modo Single Player (jugador vs máquina)
# y estar preparado para futuro modo Online (sin añadir red todavía).
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name GameState
extends RefCounted

# ----------------------------------------------------------------
# Enums y constantes
# ----------------------------------------------------------------

enum UnitStatus { RESERVA, DESPLEGADA, DERROTADA }

const PLAYER_A: int = 0   # Lado morado (Jugador / Humano en single player)
const PLAYER_B: int = 1   # Lado rojo (IA en single player / Jugador 2 en futuro online)

const NUM_PLAYERS: int = 2
const UNITS_PER_PLAYER: int = 3
const TIMELINE_SPACES: int = 10
const NUM_PHASES: int = 2
const MAX_REDEPLOY_COUNT: int = 3  # Máximo de veces que una unidad puede redeployar

# ----------------------------------------------------------------
# Estructuras de datos (diccionarios planos, serializables)
# ----------------------------------------------------------------

# Datos de una unidad en el tablero
var unit_data: Dictionary = {
	"id": "",
	"name": "",
	"player_id": PLAYER_A,        # 0 = Jugador A, 1 = Jugador B
	"faction": "",                # ej. "Autobot", "Decepticon" (placeholders)
	"hp": 0,
	"max_hp": 0,
	"vp": 0,
	"tl_initial": 0,
	"tl_current": 0,
	"movement": 3,                # hexes de Advance base
	"shield": 0,                  # shields activos
	"status": UnitStatus.RESERVA,
	"position": Vector2i(-1, -1), # coordenada axial (q, r); (-1,-1) = en reserva
	"energy": 0,
	"weapons": [],                # Array de diccionarios de arma
	"abilities": [],              # Array de IDs de habilidad
	"defeated_this_activation": false
}

# Datos de un arma (definido en datos de unidad)
var weapon_data_template: Dictionary = {
	"name": "",
	"type": "ranged",             # "ranged" o "melee"
	"tl_cost": 0,
	"range": 1,                   # hexes
	"strength": 1,                # dados de ataque
	"effect_normal": "",
	"effect_critical": ""
}

# Estado de un jugador
var player_data_template: Dictionary = {
	"id": 0,
	"side_color": "",             # "purple" o "red"
	"vp_total": 0,
	"units": [],                  # Array de unit_data
	"timeline_tokens": {}         # { "unit_id": position_en_timeline (0-9) }
}

# Estado de un objetivo del mapa
var objective_data_template: Dictionary = {
	"id": "",
	"position": Vector2i(-1, -1), # coordenada axial
	"controller": -1,             # -1 = neutral, 0 = PLAYER_A, 1 = PLAYER_B
	"contested_by": []            # Array de unit_ids disputando este turno
}

# ----------------------------------------------------------------
# Estado de la partida
# ----------------------------------------------------------------

var current_phase: int = 1              # 1 o 2
var current_timeline_space: int = 0     # 0-9 dentro de la phase actual
var active_player_id: int = PLAYER_A    # quién tiene el control (en single player, el humano)
var active_unit_id: String = ""         # ID de la unidad que está activándose ahora
var turn_phase: String = "setup"        # "setup", "movement", "action", "resolved"

var players: Array[Dictionary] = []
var objectives: Array[Dictionary] = []
var all_units: Dictionary = {}          # { "unit_id": unit_data } acceso rápido
var game_over: bool = false
var winner_id: int = -1

# Registro de quién actuó por último en cada espacio de Timeline por jugador (para desempates)
# Estructura: { "espacio_jugador": unit_id_que_actuó_más_recientemente }
# Ejemplo: "3_A" = espacio 3, jugador A
var last_actor_by_space: Dictionary = {}

# Unidades que ya activaron en el espacio actual de Timeline (para evitar que actúen dos veces)
# Estructura: { "espacio": [unit_id_1, unit_id_2, ...] }
var units_used_this_space: Dictionary = {}

# ----------------------------------------------------------------
# Inicialización
# ----------------------------------------------------------------

func _init() -> void:
	# Inicializar estructura vacía; se llena con setup_mission()
	pass

# Crea el estado inicial de una partida con 2 jugadores y 3 unidades cada uno.
# Los datos de unidad se esperan como entrada (vendrán de core/data/ placeholders).
func setup_game(player_a_units: Array[Dictionary], player_b_units: Array[Dictionary], mission_objectives: Array[Dictionary]) -> void:
	players = []
	objectives = []
	all_units = {}
	current_phase = 1
	current_timeline_space = 0
	active_player_id = PLAYER_A
	active_unit_id = ""
	turn_phase = "setup"
	game_over = false
	winner_id = -1
	units_used_this_space = {}

	# Jugador A (morado)
	var p_a := player_data_template.duplicate()
	p_a["id"] = PLAYER_A
	p_a["side_color"] = "purple"
	p_a["vp_total"] = 0
	p_a["units"] = player_a_units
	players.append(p_a)

	# Jugador B (rojo)
	var p_b := player_data_template.duplicate()
	p_b["id"] = PLAYER_B
	p_b["side_color"] = "red"
	p_b["vp_total"] = 0
	p_b["units"] = player_b_units
	players.append(p_b)

	# Registrar todas las unidades en all_units y colocar tokens en Timeline
	for p in players:
		for u_data in p["units"]:
			u_data["status"] = UnitStatus.RESERVA
			u_data["position"] = Vector2i(-1, -1)
			u_data["hp"] = u_data["max_hp"]
			u_data["shield"] = 0
			u_data["energy"] = 0
			u_data["redeploy_count"] = 0  # Contador de re-despiegues
			all_units[u_data["id"]] = u_data
			p["timeline_tokens"][u_data["id"]] = u_data["tl_initial"]

	# Objetivos (empiezan neutrales)
	for obj in mission_objectives:
		var o := objective_data_template.duplicate()
		o["id"] = obj["id"] if obj.has("id") else ""
		o["position"] = obj["position"] if obj.has("position") else Vector2i(-1, -1)
		o["controller"] = -1
		o["contested_by"] = []
		objectives.append(o)

# Devuelve el diccionario de unidad por su ID.
func get_unit(unit_id: String) -> Dictionary:
	if all_units.has(unit_id):
		return all_units[unit_id]
	return {}

# Devuelve el diccionario del jugador por su ID (0 o 1).
func get_player(player_id: int) -> Dictionary:
	for p in players:
		if p["id"] == player_id:
			return p
	return {}

# Devuelve las unidades de un jugador.
func get_player_units(player_id: int) -> Array[Dictionary]:
	var p := get_player(player_id)
	if p.has("units"):
		return p["units"]
	return []

# Devuelve las unidades desplegadas de un jugador (en el tablero, no en reserva ni derrotadas).
func get_deployed_units(player_id: int) -> Array[Dictionary]:
	var result := []
	for u in get_player_units(player_id):
		if u["status"] == UnitStatus.DESPLEGADA:
			result.append(u)
	return result

# Devuelve las unidades en reserva de un jugador.
func get_reserve_units(player_id: int) -> Array[Dictionary]:
	var result := []
	for u in get_player_units(player_id):
		if u["status"] == UnitStatus.RESERVA:
			result.append(u)
	return result

# Devuelve las unidades derrotadas de un jugador.
func get_defeated_units(player_id: int) -> Array[Dictionary]:
	var result := []
	for u in get_player_units(player_id):
		if u["status"] == UnitStatus.DERROTADA:
			result.append(u)
	return result

# ----------------------------------------------------------------
# Timeline
# ----------------------------------------------------------------

# Devuelve el valor actual de Timeline de una unidad.
func get_unit_tl(unit_id: String) -> int:
	var p := _find_player_of_unit(unit_id)
	if p == null:
		return -1
	var tokens: Dictionary = p["timeline_tokens"]
	if tokens.has(unit_id):
		return int(tokens[unit_id])
	return -1

# Avanza el token de Timeline de una unidad por 'cost' espacios.
# Si supera 9, se envuelve a 0 (continúa en siguiente phase).
func advance_unit_tl(unit_id: String, cost: int) -> void:
	var p := _find_player_of_unit(unit_id)
	if p == null:
		return
	var tokens: Dictionary = p["timeline_tokens"]
	var current: int = int(tokens[unit_id]) if tokens.has(unit_id) else 0
	var new_tl: int = (current + cost) % TIMELINE_SPACES
	tokens[unit_id] = new_tl
	all_units[unit_id]["tl_current"] = new_tl

# Registra que una unidad actuó en su espacio de Timeline (para desempates por jugador).
func record_activation(unit_id: String) -> void:
	var tl := get_unit_tl(unit_id)
	var p := _find_player_of_unit(unit_id)
	if tl >= 0 and p != null:
		var space_key := "%d_%d" % [tl, p["id"]]
		last_actor_by_space[space_key] = unit_id

# Devuelve las IDs de unidades en un espacio de Timeline para un jugador dado.
func _get_units_at_space(player_id: int, space_index: int) -> Array[String]:
	var result := []
	var p := get_player(player_id)
	if p == null:
		return result
	var tokens: Dictionary = p["timeline_tokens"]
	for unit_id in tokens.keys():
		if int(tokens[unit_id]) == space_index:
			result.append(unit_id)
	return result

# Devuelve el ID de la unidad que debe activarse ahora según el Timeline.
# Lógica de alternancia entre jugadores:
# 1. Busca unidades en el current_timeline_space del active_player_id que NO hayan activado aún este espacio.
# 2. Si hay, devuelve la que esté "más arriba" (último colocado en preparación).
# 3. Si no hay unidades en ese espacio para el jugador activo, cambia al otro jugador.
# 4. Si ningún jugador tiene unidades en este espacio, retorna "" (el juego debe avanzar el espacio).
func get_next_activatable_unit() -> String:
	# Buscar en el espacio actual del jugador activo
	var candidate_ids := _get_units_at_space(active_player_id, current_timeline_space)
	# Filtrar unidades que ya activaron en este espacio
	candidate_ids = _filter_used_this_space(candidate_ids)

	if candidate_ids.is_empty():
		# Probar con el otro jugador en el mismo espacio
		var other_player_id: int = 1 - active_player_id
		candidate_ids = _get_units_at_space(other_player_id, current_timeline_space)
		candidate_ids = _filter_used_this_space(candidate_ids)
		if not candidate_ids.is_empty():
			active_player_id = other_player_id

	if candidate_ids.is_empty():
		return ""

	if candidate_ids.size() == 1:
		return candidate_ids[0]

	# Empate en el mismo espacio y mismo jugador: el que actuó más recientemente actúa último.
	var space_key := "%d_%d" % [current_timeline_space, active_player_id]
	var last_actor := ""
	if last_actor_by_space.has(space_key):
		last_actor = last_actor_by_space[space_key]
	for unit_id in candidate_ids:
		if unit_id != last_actor:
			return unit_id

	return candidate_ids[0]

# Filtra unidades que ya activaron en el espacio actual de Timeline.
func _filter_used_this_space(candidate_ids: Array[String]) -> Array[String]:
	var result: Array[String] = []
	var space_key := str(current_timeline_space)
	var used: Array[String] = []
	if units_used_this_space.has(space_key):
		used = units_used_this_space[space_key]
	for unit_id in candidate_ids:
		if not used.has(unit_id):
			result.append(unit_id)
	return result

# Marca una unidad como ya activada en el espacio actual de Timeline.
func mark_unit_used_this_space(unit_id: String) -> void:
	var space_key := str(current_timeline_space)
	if not units_used_this_space.has(space_key):
		units_used_this_space[space_key] = []
	if not units_used_this_space[space_key].has(unit_id):
		units_used_this_space[space_key].append(unit_id)

# Avanza al siguiente espacio de Timeline. Si se acaba la phase 10, pasa a la siguiente phase.
# Retorna true si se inició una nueva phase.
func advance_timeline_space() -> bool:
	current_timeline_space += 1
	var new_phase := false

	if current_timeline_space >= TIMELINE_SPACES:
		current_timeline_space = 0
		current_phase += 1
		new_phase = true

		if current_phase > NUM_PHASES:
			current_phase = NUM_PHASES
			_game_over_check()

	# Limpiar unidades usadas del espacio anterior al avanzar
	units_used_this_space = {}

	return new_phase

# Avanza al siguiente espacio si no hay unidades activables en el espacio actual para ningún jugador.
# Retorna true si se avanzó el espacio.
func advance_space_if_no_units() -> bool:
	if not get_next_activatable_unit().is_empty():
		return false
	advance_timeline_space()
	return true

# ----------------------------------------------------------------
# Activación y movimiento
# ----------------------------------------------------------------

# Marca una unidad como desplegada en una posición del tablero.
func deploy_unit(unit_id: String, q: int, r: int) -> void:
	if not all_units.has(unit_id):
		return
	all_units[unit_id]["status"] = UnitStatus.DESPLEGADA
	all_units[unit_id]["position"] = Vector2i(q, r)

# Mueve una unidad desplegada a una nueva posición.
func move_unit(unit_id: String, q: int, r: int) -> void:
	if not all_units.has(unit_id):
		return
	all_units[unit_id]["position"] = Vector2i(q, r)

# Retira una unidad del tablero a reserva (derrota temporal).
func return_unit_to_reserve(unit_id: String) -> void:
	if not all_units.has(unit_id):
		return
	all_units[unit_id]["status"] = UnitStatus.RESERVA
	all_units[unit_id]["position"] = Vector2i(-1, -1)

# Marca una unidad como derrotada.
func defeat_unit(unit_id: String, victor_player_id: int) -> void:
	if not all_units.has(unit_id):
		return
	all_units[unit_id]["status"] = UnitStatus.DERROTADA
	all_units[unit_id]["hp"] = 0
	all_units[unit_id]["defeated_this_activation"] = true

	# El rival gana VP igual al valor de la unidad
	var u: Dictionary = all_units[unit_id]
	var vp_gain: int = int(u["vp"]) if u.has("vp") else 0
	var victor := get_player(victor_player_id)
	if victor != {}:
		victor["vp_total"] = victor["vp_total"] + vp_gain

# Resetea una unidad derrotada para redeployar (HP al máximo, quita estados, avanza Timeline 2 espacios).
# Si la unidad ya se ha re-despiegado MAX_REDEPLOY_COUNT veces, no puede volver a desplegarse.
func prepare_redeploy(unit_id: String) -> bool:
	if not all_units.has(unit_id):
		return false

	var u: Dictionary = all_units[unit_id]
	var redeploy_count: int = int(u["redeploy_count"]) if u.has("redeploy_count") else 0

	if redeploy_count >= MAX_REDEPLOY_COUNT:
		# La unidad ha alcanzado el límite de re-despiegues, queda derrotada permanentemente
		u["status"] = UnitStatus.DERROTADA
		print("game_state: %s ha alcanzado el límite de re-despiegues (%d)" % [unit_id, redeploy_count])
		return false

	u["hp"] = u["max_hp"]
	u["shield"] = 0
	u["energy"] = 0
	u["status"] = UnitStatus.RESERVA
	u["position"] = Vector2i(-1, -1)
	u["defeated_this_activation"] = false
	u["redeploy_count"] = redeploy_count + 1
	# Penalidad de Timeline: +2 espacios
	advance_unit_tl(unit_id, 2)
	return true

# ----------------------------------------------------------------
# Combate y daño
# ----------------------------------------------------------------

# Aplica daño a una unidad, considerando shields.
# Devuelve el daño real aplicado a HP.
func apply_damage(unit_id: String, damage: int) -> int:
	if not all_units.has(unit_id):
		return 0
	var u: Dictionary = all_units[unit_id]
	var remaining: int = damage

	# Primero escudos
	var shield: int = int(u["shield"]) if u.has("shield") else 0
	if shield > 0:
		var absorbed: int = min(shield, remaining)
		u["shield"] = shield - absorbed
		remaining -= absorbed

	# Luego HP
	if remaining > 0:
		u["hp"] = max(0, u["hp"] - remaining)

	if u["hp"] <= 0:
		u["hp"] = 0

	return damage - remaining

# Otorga un shield a una unidad (si tiene capacidad).
func grant_shield(unit_id: String, amount: int) -> void:
	if not all_units.has(unit_id):
		return
	var current: int = int(all_units[unit_id]["shield"]) if all_units[unit_id].has("shield") else 0
	all_units[unit_id]["shield"] = current + amount

# ----------------------------------------------------------------
# Objetivos
# ----------------------------------------------------------------

# Devuelve el objetivo en una posición dada, si existe.
func get_objective_at(q: int, r: int) -> Dictionary:
	for o in objectives:
		if o["position"] == Vector2i(q, r):
			return o
	return {}

# Registra que una unidad disputa un objetivo al terminar su activación.
func contest_objective(unit_id: String, q: int, r: int) -> void:
	var obj := get_objective_at(q, r)
	if obj == {}:
		return
	var u: Dictionary = all_units[unit_id] if all_units.has(unit_id) else {}
	if u == {}:
		return
	var player_id: int = int(u["player_id"])
	if not obj["contested_by"].has(unit_id):
		obj["contested_by"].append(unit_id)

# Resuelve todas las disputas de objetivos al final de una activation o phase.
# Una unidad disputa si está sobre el objetivo O ADYACENTE (distancia <= 1).
func resolve_objectives() -> void:
	var hex_grid := HexGrid.new()

	for obj in objectives:
		var pos: Vector2i = obj["position"]
		var count_a := 0
		var count_b := 0

		for unit_id in obj["contested_by"]:
			var u: Dictionary = all_units[unit_id] if all_units.has(unit_id) else {}
			if u != {} and u["status"] == UnitStatus.DESPLEGADA:
				var dist := hex_grid.hex_distance(u["position"], pos)
				if dist <= 1:  # Sobre el objetivo o adyacente
					if u["player_id"] == PLAYER_A:
						count_a += 1
					elif u["player_id"] == PLAYER_B:
						count_b += 1

		if count_a > count_b:
			obj["controller"] = PLAYER_A
		elif count_b > count_a:
			obj["controller"] = PLAYER_B
		# Empate: se mantiene el controlador actual (o neutral si no había).

		obj["contested_by"] = []

# ----------------------------------------------------------------
# Victoria
# ----------------------------------------------------------------

func _game_over_check() -> void:
	# Victoria por VP más alto al final de la Phase 2
	if current_phase > NUM_PHASES:
		game_over = true
		var p_a := get_player(PLAYER_A)
		var p_b := get_player(PLAYER_B)
		var vp_a: int = int(p_a["vp_total"]) if p_a.has("vp_total") else 0
		var vp_b: int = int(p_b["vp_total"]) if p_b.has("vp_total") else 0
		if vp_a > vp_b:
			winner_id = PLAYER_A
		elif vp_b > vp_a:
			winner_id = PLAYER_B
		else:
			# Empate: gana quien actuó en último lugar (regla del reglamento)
			winner_id = active_player_id

# Devuelve true si la partida ha terminado.
func is_game_over() -> bool:
	return game_over

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

func _find_player_of_unit(unit_id: String) -> Dictionary:
	for p in players:
		if p.has("units"):
			for u in p["units"]:
				if u["id"] == unit_id:
					return p
	return {}

# Devuelve un resumen legible del estado (para registro de combate / debug).
func get_state_summary() -> String:
	var summary := "Phase %d | Espacio TL %d | Jugador activo: %d\n" % [current_phase, current_timeline_space, active_player_id]
	for p in players:
		summary += "  Jugador %d (%s): VP=%d, Unidades=%d\n" % [p["id"], p["side_color"], p["vp_total"], p["units"].size()]
	return summary