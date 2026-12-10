# StatusEffects.gd
# Sistema de estados alterados para Transformers Tactical Skirmish.
#
# Estados implementados (según reglamento Gundam Assemble):
#   - Disarm: re-tirar dados de impacto, no críticos (después de After Attack Roll)
#   - Fracture: próximo ataque de 3+ daño recibe +3 adicional (se elimina después)
#   - Slow: Advance = 0 para la próxima activación (no afecta Dash)
#   - Push/Pull: ignoran modificadores de movimiento, pueden causar daño de colisión (2 puntos)
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name StatusEffects
extends RefCounted

# ----------------------------------------------------------------
# Tipos de estado
# ----------------------------------------------------------------

enum EffectType {
    NONE,
    DISARM,
    FRACTURE,
    SLOW,
    PUSH,
    PULL
}

# ----------------------------------------------------------------
# Estructura de un estado activo
# ----------------------------------------------------------------

# {
#   "type": int (EffectType),
#   "source": String (ID de quien lo aplicó),
#   "target_unit_id": String,
#   "turns_remaining": int,  # cuántas activaciones dura
#   "data": Dictionary  # datos específicos del estado
# }

var active_effects: Array[Dictionary] = []  # todos los efectos activos en el juego

# ----------------------------------------------------------------
# Aplicar estados
# ----------------------------------------------------------------

# Aplica un estado a una unidad.
func apply_effect(unit_id: String, effect_type: int, source_unit_id: String = "", data: Dictionary = {}) -> void:
	# Verificar que no exista ya el mismo efecto en la unidad (una instancia por tipo por unidad)
	var existing := _get_effect(unit_id, effect_type)
	if existing != {}:
		# Actualizar datos si es necesario
		existing["data"] = data
		return

	var effect := {
		"type": effect_type,
		"source": source_unit_id,
		"target_unit_id": unit_id,
		"turns_remaining": 1,  # por defecto dura hasta el final de la activación actual
		"data": data
	}
	active_effects.append(effect)

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Devuelve el efecto activo de un tipo en una unidad, o {} si no existe.
func _get_effect(target_unit_id: String, effect_type: int) -> Dictionary:
	for effect in active_effects:
		if effect["target_unit_id"] == target_unit_id and effect["type"] == effect_type:
			return effect
	return {}

# Devuelve true si la unidad tiene el efecto activo.
func has_effect(target_unit_id: String, effect_type: int) -> bool:
	return _get_effect(target_unit_id, effect_type) != {}

# Devuelve todos los efectos activos de una unidad.
func get_effects_on_unit(target_unit_id: String) -> Array[Dictionary]:
	var result := []
	for effect in active_effects:
		if effect["target_unit_id"] == target_unit_id:
			result.append(effect)
	return result

# ----------------------------------------------------------------
# Resolución de efectos en combate
# ----------------------------------------------------------------

# Disarm: re-tirar dados de impacto, no críticos. Se resuelve después de After Attack Roll.
# Retorna los nuevos resultados de dados y si hay críticos.
func apply_disarm(target_unit_id: String, original_dice: Array[int]) -> Dictionary:
	var result := {
		"dice_results": original_dice.duplicate(),
		"rerolled": [],
		"criticals": 0,
		"hits": 0
	}

	for i in range(original_dice.size()):
		var roll := original_dice[i]
		if roll >= 4 and roll <= 8:  # impacto normal, no crítico
			var new_roll := randi_range(1, 10)
			result["dice_results"][i] = new_roll
			result["rerolled"].append(new_roll)
			if new_roll >= 9:
				result["criticals"] += 1
				result["hits"] += 1
			elif new_roll >= 4:
				result["hits"] += 1
		elif roll >= 9:
			# crítico se mantiene
			result["criticals"] += 1
			result["hits"] += 1

	return result

# Fracture: si el daño es >= 3, añadir +3 daño adicional.
func apply_fracture(target_unit_id: String, incoming_damage: int) -> int:
	if has_effect(target_unit_id, EffectType.FRACTURE):
		if incoming_damage >= 3:
			return incoming_damage + 3
	return incoming_damage

# Slow: Advance = 0 para la próxima activación.
func apply_slow(target_unit_id: String) -> bool:
	return has_effect(target_unit_id, EffectType.SLOW)

# Push/Pull: ignorar modificadores de movimiento, distancia indicada.
# Retorna true si se puede aplicar Push/Pull.
func can_push_pull(target_unit_id: String) -> bool:
	return true  # Push/Pull siempre se pueden aplicar (ignorar Engagement y terreno)

# Daño de colisión: 2 puntos a las partes involucradas.
func get_collision_damage() -> int:
	return 2

# ----------------------------------------------------------------
# Limpieza al final de activación
# ----------------------------------------------------------------

# Elimina efectos que duran una sola activación.
func clear_activation_effects() -> void:
	var remaining := []
	for effect in active_effects:
		effect["turns_remaining"] -= 1
		if effect["turns_remaining"] > 0:
			remaining.append(effect)
	active_effects = remaining

# Elimina todos los efectos de una unidad (al ser derrotada o redeployar).
func clear_unit_effects(target_unit_id: String) -> void:
	var remaining := []
	for effect in active_effects:
		if effect["target_unit_id"] != target_unit_id:
			remaining.append(effect)
	active_effects = remaining