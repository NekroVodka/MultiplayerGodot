# Timeline.gd
# Sistema de Timeline para Transformers Tactical Skirmish.
#
# Implementa la regla real de Gundam Assemble:
#   - Pista de 10 espacios, 2 lados (uno por jugador: morado PLAYER_A, rojo PLAYER_B)
#   - 2 Phases de 10 rondas cada una
#   - Las unidades se activan seg├║n su posici├│n en el Timeline
#   - Las acciones con coste TL avanzan el token de la unidad
#   - Si el avance supera el espacio 9, contin├║a desde el espacio 0
#
# Esta clase NO hereda de Node y no depende del render 3D.
# Puede usarse en modo headless para pruebas de fairness.
#
# Estado: v0.1 ÔÇö placeholder, sujeto a pruebas de fairness.

class_name Timeline
extends RefCounted

const TIMELINE_SPACES: int = 10  # 0 a 9
const NUM_PHASES: int = 2        # 2 rondas/phases

# Lados del Timeline (uno por jugador)
const SIDE_PLAYER_A: int = 0  # Morado
const SIDE_PLAYER_B: int = 1  # Rojo

# Estado del Timeline
var current_phase: int = 1
var current_space: int = 0  # 0-9 dentro de la phase actual

# Tokens de Timeline por lado y unidad
# Estructura: { side: { unit_id: position (0-9) } }
var timeline_tokens: Dictionary = {
	SIDE_PLAYER_A: {},
	SIDE_PLAYER_B: {}
}

# Registro de qui├®n actu├│ por ├║ltimo en cada espacio (para resolver empates)
# Estructura: { side: { space: last_unit_id_that_acted } }
var last_actor_by_space: Dictionary = {
	SIDE_PLAYER_A: {},
	SIDE_PLAYER_B: {}
}

# ----------------------------------------------------------------
# Inicializaci├│n
# ----------------------------------------------------------------

func _init() -> void:
	reset()

func reset() -> void:
	current_phase = 1
	current_space = 0
	timeline_tokens = {
		SIDE_PLAYER_A: {},
		SIDE_PLAYER_B: {}
	}
	last_actor_by_space = {
		SIDE_PLAYER_A: {},
		SIDE_PLAYER_B: {}
	}

# Coloca el token de una unidad en una posici├│n inicial del Timeline.
func place_token(side: int, unit_id: String, position: int) -> void:
	var clamped := clamp(position, 0, TIMELINE_SPACES - 1)
	timeline_tokens[side][unit_id] = clamped

# Avanza el token de una unidad por 'cost' espacios.
# Si supera 9, se envuelve a 0 (contin├║a en siguiente phase).
func advance_token(side: int, unit_id: String, cost: int) -> int:
	var current := timeline_tokens[side].has(unit_id) ? timeline_tokens[side][unit_id] : 0
	var new_pos := (current + cost) % TIMELINE_SPACES
	timeline_tokens[side][unit_id] = new_pos
	return new_pos

# Devuelve la posici├│n actual del token de una unidad.
func get_token_position(side: int, unit_id: String) -> int:
	return timeline_tokens[side].has(unit_id) ? timeline_tokens[side][unit_id] : -1

# ----------------------------------------------------------------
# Activaci├│n
# ----------------------------------------------------------------

# Devuelve el ID de la siguiente unidad que debe activarse.
# Busca la unidad con el menor valor de Timeline en el espacio actual o el pr├│ximo espacio disponible.
# Si hay empate en el mismo espacio, act├║a primero quien actu├│ m├ís recientemente (├║ltimo en pila).
func get_next_unit(side: int) -> String:
	var tokens := timeline_tokens[side]
	if tokens.is_empty():
		return ""

	# Buscar el menor TL entre las unidades de este lado
	var min_tl := TIMELINE_SPACES + 1
	var candidate_ids := []

	for unit_id in tokens.keys():
		var tl := tokens[unit_id]
		if tl < min_tl:
			min_tl = tl
			candidate_ids = [unit_id]
		elif tl == min_tl:
			candidate_ids.append(unit_id)

	if candidate_ids.size() == 1:
		return candidate_ids[0]

	# Empate en el mismo espacio: el que actu├│ m├ís recientemente act├║a ├║ltimo.
	# Por tanto, devolvemos el que NO actu├│ m├ís recientemente (o el primero si no hay registro).
	var last_actor := last_actor_by_space[side].has(str(min_tl)) ? last_actor_by_space[side][str(min_tl)] : ""
	for unit_id in candidate_ids:
		if unit_id != last_actor:
			return unit_id

	return candidate_ids[0]

# Registra que una unidad actu├│ en su espacio de Timeline.
func record_activation(side: int, unit_id: String) -> void:
	var tl := get_token_position(side, unit_id)
	if tl >= 0:
		last_actor_by_space[side][str(tl)] = unit_id

# Avanza al siguiente espacio de Timeline.
# Retorna true si se inici├│ una nueva phase.
func advance_space() -> bool:
	current_space += 1
	var new_phase := false

	if current_space >= TIMELINE_SPACES:
		current_space = 0
		current_phase += 1
		new_phase = true

	return new_phase

# Devuelve true si la partida ha terminado (despu├®s de la Phase 2).
func is_game_over() -> bool:
	return current_phase > NUM_PHASES

# Devuelve un resumen legible del Timeline.
func get_summary() -> String:
	var summary := "Phase %d | Espacio %d\n" % [current_phase, current_space]
	for side in [SIDE_PLAYER_A, SIDE_PLAYER_B]:
		var side_name := side == SIDE_PLAYER_A ? "Jugador A (Morado)" : "Jugador B (Rojo)"
		summary += "  %s: " % [side_name]
		var tokens := timeline_tokens[side]
		if tokens.is_empty():
			summary += "(sin unidades)\n"
		else:
			var parts := []
			for unit_id in tokens.keys():
				parts.append("%s:%d" % [unit_id, tokens[unit_id]])
			summary += parts.join(", ") + "\n"
	return summary
